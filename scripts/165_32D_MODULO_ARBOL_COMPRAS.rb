# VERSIÓN 0.1.0 | 2026-12-03 | ETAPA 3: compra de nodos, puntos y reinicio del árbol (sin pantalla)
#==============================================================================
# ■ 32D_MODULO_ARBOL_COMPRAS  (ETAPA 3 de 5)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# QUÉ HACE
#   Le da a cada monstruo (Game_Actor) su árbol de pasivas: qué nodos compró,
#   cuántos puntos tiene y las reglas de compra. Se guarda con la partida.
#   NO aplica todavía las estadísticas ni los talentos al combate (etapa 4):
#   por ahora solo se compra, se guarda y se reinicia.
#
# PUNTOS
#   El primer punto llega a Nv. 10 y después uno cada 2 niveles (45 a Nv. 98/99).
#   Cada nodo cuesta 1 punto. (NIVEL_PRIMER_PUNTO y NIVELES_POR_PUNTO, abajo.)
#
# REGLAS DE COMPRA (todas se comprueban en arbol_puede_comprar?)
#   - Hay que tener puntos libres.
#   - El nodo tiene que estar conectado con el centro o con un nodo ya comprado.
#   - Máximo 30 puntos por cuadrante (los puentes no cuentan en ninguno).
#   - Máximo 2 notables en todo el árbol y 1 keystone en todo el árbol.
#   - Máximo 2 especiales por cuadrante.
#   - Una sola opción por compuerta (de las 3 que se ofrecen).
#
# MÉTODOS DE Game_Actor (para usar en scripts y eventos)
#   arbol_nodos                  lista de ids comprados
#   arbol_puntos_totales / arbol_puntos_gastados / arbol_puntos_disponibles
#   arbol_comprado?(id)          arbol_puede_comprar?(id)  -> [true/false, "motivo"]
#   arbol_comprar(id)            arbol_reiniciar  (devuelve los puntos gastados)
#
# REINICIAR EL ÁRBOL
#   - Por script (evento "Llamar Script"):
#       reiniciar_arbol(0)        el monstruo en la posición 0 del grupo
#       reiniciar_arbol_todos     todos los del grupo
#   - Con un OBJETO: ponele <reinicio_arbol> en las notas del ítem. Alcance:
#     "1 aliado". Al usarlo en un monstruo con nodos comprados, el árbol se
#     reinicia y se devuelven los puntos.
#
# DÓNDE PEGARLO: debajo de 32B_MODULO_ARBOL_DE_PASIVAS.
#==============================================================================

module Sigil_Arbol
  NIVEL_PRIMER_PUNTO = 10     # nivel en el que llega el primer punto
  NIVELES_POR_PUNTO  = 2      # después, un punto cada tantos niveles
  TAG_REINICIO       = /<reinicio_arbol>/i

  # Puntos totales que corresponden a un nivel (tope: PUNTOS_TOTALES).
  def self.puntos_para_nivel(nivel)
    return 0 if nivel < NIVEL_PRIMER_PUNTO
    [(nivel - NIVEL_PRIMER_PUNTO) / NIVELES_POR_PUNTO + 1, PUNTOS_TOTALES].min
  end

  # ¿Este objeto reinicia el árbol? (lleva <reinicio_arbol> en las notas)
  def self.item_reinicio?(item)
    return false unless item.is_a?(RPG::UsableItem)
    (item.note =~ TAG_REINICIO) ? true : false
  end
end

#==============================================================================
# Game_Actor: nodos comprados, puntos y reglas (se guarda con la partida)
#==============================================================================
class Game_Actor < Game_Battler
  # Ids de los nodos comprados. Los que ya no existan en el árbol (si lo
  # editás) se descartan solos y sus puntos se devuelven.
  def arbol_nodos
    @arbol_nodos ||= []
    @arbol_nodos.delete_if { |i| !Sigil_Arbol.nodo(i) }
    @arbol_nodos
  end

  def arbol_comprado?(id)
    arbol_nodos.include?(id)
  end

  def arbol_puntos_totales
    Sigil_Arbol.puntos_para_nivel(level)
  end

  def arbol_puntos_gastados
    arbol_nodos.size
  end

  def arbol_puntos_disponibles
    [arbol_puntos_totales - arbol_puntos_gastados, 0].max
  end

  # Cuántos nodos de un tipo (:notable, :keystone, ...) compró.
  def arbol_contar(tipo)
    arbol_nodos.select { |i| Sigil_Arbol.tipo_de(i) == tipo }.size
  end

  # Cuántos nodos compró en un cuadrante (:atk, :mat, :def, :mdf).
  def arbol_contar_cuadrante(q)
    arbol_nodos.select { |i| Sigil_Arbol.nodo(i)[:q] == q }.size
  end

  def arbol_contar_especiales(q)
    arbol_nodos.select do |i|
      n = Sigil_Arbol.nodo(i)
      n[:q] == q && n[:tipo] == :especial
    end.size
  end

  # ¿Toca el centro o algún nodo ya comprado?
  def arbol_conectado?(id)
    Sigil_Arbol.vecinos_de(id).any? { |v| v == Sigil_Arbol::CENTRO || arbol_comprado?(v) }
  end

  # Devuelve [true, nil] si se puede comprar, o [false, "motivo"].
  def arbol_puede_comprar?(id)
    n = Sigil_Arbol.nodo(id)
    return [false, "Ese nodo no existe."] unless n
    return [false, "Ya lo compraste."] if arbol_comprado?(id)
    if arbol_puntos_disponibles <= 0
      return [false, "No tenés puntos libres."]
    end
    unless arbol_conectado?(id)
      return [false, "Tiene que estar conectado con un nodo que ya compraste."]
    end
    if n[:q] && arbol_contar_cuadrante(n[:q]) >= Sigil_Arbol::PUNTOS_POR_CUADRANTE
      return [false, "Tope de #{Sigil_Arbol::PUNTOS_POR_CUADRANTE} puntos en este cuadrante."]
    end
    if n[:grupo] && arbol_nodos.any? { |i| Sigil_Arbol.nodo(i)[:grupo] == n[:grupo] }
      return [false, "Ya elegiste una opción de esta compuerta."]
    end
    case n[:tipo]
    when :notable
      if arbol_contar(:notable) >= Sigil_Arbol::LIMITE_NOTABLES
        return [false, "Ya tenés #{Sigil_Arbol::LIMITE_NOTABLES} notables (el máximo)."]
      end
    when :keystone
      if arbol_contar(:keystone) >= Sigil_Arbol::LIMITE_KEYSTONES
        return [false, "Ya tenés una keystone (el máximo)."]
      end
    when :especial
      if arbol_contar_especiales(n[:q]) >= Sigil_Arbol::LIMITE_ESPECIALES_POR_CUADRANTE
        return [false, "Máximo #{Sigil_Arbol::LIMITE_ESPECIALES_POR_CUADRANTE} especiales en este cuadrante."]
      end
    end
    [true, nil]
  end

  # Compra un nodo. Devuelve true si se pudo.
  def arbol_comprar(id)
    ok, _motivo = arbol_puede_comprar?(id)
    return false unless ok
    arbol_nodos << id
    refresh
    true
  end

  # Reinicia el árbol y devuelve la cantidad de puntos devueltos.
  def arbol_reiniciar
    devueltos = arbol_nodos.size
    @arbol_nodos = []
    refresh
    devueltos
  end

  # Estado de un nodo para dibujarlo:
  #   :comprado   ya lo tiene
  #   :disponible se puede comprar ahora
  #   :regla      está conectado pero algo lo impide (puntos o límites)
  #   :lejano     todavía no está conectado
  def arbol_estado(id)
    return :comprado if arbol_comprado?(id)
    ok, _motivo = arbol_puede_comprar?(id)
    return :disponible if ok
    arbol_conectado?(id) ? :regla : :lejano
  end
end

#==============================================================================
# Objetos de reinicio: <reinicio_arbol> en las notas del ítem
#==============================================================================
class Game_Battler < Game_BattlerBase
  # El objeto se puede usar si el monstruo tiene algún nodo comprado.
  alias arbol_item_test item_test
  def item_test(user, item)
    return arbol_item_test(user, item) unless Sigil_Arbol.item_reinicio?(item)
    actor? && !arbol_nodos.empty?
  end

  alias arbol_item_apply item_apply
  def item_apply(user, item)
    arbol_item_apply(user, item)
    if Sigil_Arbol.item_reinicio?(item) && actor? && !arbol_nodos.empty?
      arbol_reiniciar
      @result.success = true
    end
  end
end

#==============================================================================
# Comandos para eventos ("Llamar Script")
#==============================================================================
class Game_Interpreter
  # Reinicia el árbol del monstruo en esa posición del grupo (0 = el primero).
  def reiniciar_arbol(indice = 0)
    a = $game_party.members[indice]
    a.arbol_reiniciar if a
  end

  def reiniciar_arbol_todos
    $game_party.members.each { |a| a.arbol_reiniciar }
  end
end
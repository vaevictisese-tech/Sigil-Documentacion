# VERSIÓN 1.0 | 2026-10-03 | historial en REGISTRO_DE_CAMBIOS.txt
#==============================================================================
# ■ MODULO_RANGOS_Y_ETAPAS
#------------------------------------------------------------------------------
# Script INDEPENDIENTE. Reemplaza a las evoluciones: cada monstruo tiene una
# ETAPA (inicial, intermedio, adulto o mitico) y puede subir de RANGO (0 a 3)
# gastando materiales que se consiguen en las Catacumbas del Vacio.
#
# ETIQUETAS (en la base de datos)
#     Actor:    [etapa:inicial]   [etapa:intermedio]   [etapa:adulto]   [etapa:mitico]
#               (tambien se aceptan intermedia, media, adulta y mitica, con o sin tilde)
#     Enemigo:  [rango:2]         el enemigo sale con ese rango (0 a 3), para jefes y elites
#
# QUE HACE CADA RANGO
#     Suma RangoConfig::BONUS_BST al BST y RangoConfig::BONUS_PV a los PV por cada
#     rango, y deja grabar una RUNA (inscripcion) que sube una estadistica.
#     El rango maximo depende de la etapa (TOPE_POR_ETAPA): los iniciales llegan
#     mas lejos, asi alcanzan a los mas avanzados sin necesitar arte de evolucion.
#     Subir de rango pide un nivel minimo (NIVEL_REQUERIDO) y materiales (COSTO_*).
#
# COMO SE USA POR AHORA (desde eventos, con el comando Script)
#     RangoSystem.informe(actor)                 muestra etapa, rango y costo
#     RangoSystem.forjar(actor, :fuerza)         sube un rango y graba la runa
#     RangoSystem.fijar(actor, 2, [:fuerza])     fija un rango sin costo (para probar)
#  Ejemplo con el primer monstruo del equipo:
#     RangoSystem.forjar($game_party.members[0], :temple)
#  Si el texto no espera a que lo leas, escribi en la linea de abajo: wait_for_message
#
# Runas disponibles (clave de la runa): fuerza, mente, temple, resguardo, presteza, azar.
#
# NECESITA: 00 BASE_ETIQUETAS, MODULO_CORE_MONSTRUOS (escalado de estadisticas).
# Los indicadores en pantalla viven en MODULO_UI. Va ANTES del modulo UI.
#==============================================================================

module RangoConfig
  #--------------------------------------------------------------------------
  # AJUSTES
  #--------------------------------------------------------------------------
  ETAPAS = [:inicial, :intermedio, :adulto, :mitico]

  NOMBRES_ETAPA = { :inicial => "Inicial", :intermedio => "Intermedio",
                    :adulto => "Adulto", :mitico => "Mítico" }

  # Nombres aceptados en [etapa:X] (en minuscula y sin tildes)
  SINONIMOS = { "inicial" => :inicial,
                "intermedio" => :intermedio, "intermedia" => :intermedio,
                "medio" => :intermedio, "media" => :intermedio,
                "adulto" => :adulto, "adulta" => :adulto,
                "mitico" => :mitico, "mitica" => :mitico }

  # Rango maximo que puede alcanzar cada etapa
  TOPE_POR_ETAPA = { :inicial => 3, :intermedio => 2, :adulto => 1, :mitico => 0 }
  TOPE_SIN_ETAPA = 0          # monstruo sin [etapa:X]: no puede subir de rango

  # Requisitos y costos para llegar al rango 1, 2 y 3
  NIVEL_REQUERIDO  = [15, 30, 50]
  COSTO_FRAGMENTOS = [3, 6, 10]
  ID_FRAGMENTO     = 26        # ID del objeto "Fragmento del Vacio" en tu base de datos
  ID_ESQUIRLA      = 27        # ID de un objeto extra para el rango 3 (0 = no se pide)
  COSTO_ESQUIRLA   = 1

  # Bonus por rango
  BONUS_BST = 0.10            # 10 por ciento de BST por rango
  BONUS_PV  = 0.05            # 5 por ciento de PV maximos por rango

  NOMBRES_RANGO = ["Sin rango", "Marcado", "Encadenado", "Forjado"]
  ROMANOS       = ["", "I", "II", "III"]

  # Runas: cada una sube una estadistica (2 Ataque, 3 Defensa, 4 Atq.Esp.,
  # 5 Def.Esp., 6 Velocidad, 7 Suerte). Un monstruo no repite la misma runa.
  INSCRIPCIONES = {
    :fuerza    => { :nombre => "Runa de Fuerza",    :corto => "Fuerza",    :param => 2, :mult => 1.08 },
    :mente     => { :nombre => "Runa de Mente",     :corto => "Mente",     :param => 4, :mult => 1.08 },
    :temple    => { :nombre => "Runa de Temple",    :corto => "Temple",    :param => 3, :mult => 1.08 },
    :resguardo => { :nombre => "Runa de Resguardo", :corto => "Resguardo", :param => 5, :mult => 1.08 },
    :presteza  => { :nombre => "Runa de Presteza",  :corto => "Presteza",  :param => 6, :mult => 1.08 },
    :azar      => { :nombre => "Runa de Azar",      :corto => "Azar",      :param => 7, :mult => 1.08 }
  }

  #--------------------------------------------------------------------------
  # Utilidades
  #--------------------------------------------------------------------------
  ACENTOS = { "á" => "a", "é" => "e", "í" => "i", "ó" => "o", "ú" => "u", "ü" => "u", "ñ" => "n",
              "Á" => "a", "É" => "e", "Í" => "i", "Ó" => "o", "Ú" => "u", "Ü" => "u", "Ñ" => "n" }

  def self.sin_acentos(texto)
    texto.to_s.downcase.each_char.map { |c| ACENTOS[c] || c }.join.strip
  end

  # Lee [etapa:X] de una nota y devuelve el simbolo de la etapa, o nil
  def self.parse_etapa(nota)
    t = Etiquetas.leer(nota, "etapa")
    return nil if t.nil? || t.empty?
    SINONIMOS[sin_acentos(t)]
  end

  def self.tope(battler)
    TOPE_POR_ETAPA[battler.etapa] || TOPE_SIN_ETAPA
  end

  def self.nombre_rango(n)
    NOMBRES_RANGO[n] || "Rango #{n}"
  end

  def self.romano(n)
    ROMANOS[n] || n.to_s
  end
end

#==============================================================================
# ■ Game_Battler: valores por defecto (para que el resto pueda preguntar siempre)
#==============================================================================
class Game_Battler < Game_BattlerBase
  def etapa
    nil
  end

  def rango
    0
  end
end

#==============================================================================
# ■ Game_Actor: etapa, rango, runas y su efecto en las estadisticas
#==============================================================================
class Game_Actor < Game_Battler
  attr_writer :rango

  def rango
    @rango ||= 0
  end

  # Runas grabadas, en el orden en que se eligieron
  def inscripciones
    @inscripciones ||= []
  end

  # Etapa de la especie: sale de la nota del actor base
  def etapa
    base_id = @base_actor_id || @actor_id || id
    datos = $data_actors[base_id]
    RangoConfig.parse_etapa(datos ? datos.note : "")
  end

  # El BST sube un porcentaje por rango (se aplica antes del escalado por nivel)
  alias rangos_bst_tag bst_tag
  def bst_tag
    (rangos_bst_tag * (1.0 + RangoConfig::BONUS_BST * rango)).to_i
  end

  # Los PV suben un porcentaje por rango, y cada runa sube su estadistica
  alias rangos_param_rate param_rate
  def param_rate(param_id)
    rate = rangos_param_rate(param_id)
    rate *= (1.0 + RangoConfig::BONUS_PV * rango) if param_id == 0
    inscripciones.each do |clave|
      d = RangoConfig::INSCRIPCIONES[clave]
      rate *= d[:mult] if d && d[:param] == param_id
    end
    rate
  end
end

#==============================================================================
# ■ Game_Enemy: la etapa y el rango salen del actor temporal que calcula sus stats.
#   El rango del enemigo se pone con [rango:N] en su nota.
#==============================================================================
class Game_Enemy < Game_Battler
  alias rangos_dynamic_actor dynamic_actor
  def dynamic_actor
    nuevo = @dynamic_actor.nil?
    actor = rangos_dynamic_actor
    if nuevo && enemy
      n = Etiquetas.leer_int(enemy.note, "rango")
      actor.rango = [[n, 0].max, 3].min if n
    end
    actor
  end

  def etapa
    dynamic_actor.etapa
  end

  def rango
    dynamic_actor.rango
  end
end

#==============================================================================
# ■ RangoSystem: forja, informes y pruebas
#==============================================================================
module RangoSystem
  def self.item_fragmento
    id = RangoConfig::ID_FRAGMENTO
    id > 0 ? $data_items[id] : nil
  end

  def self.item_esquirla
    id = RangoConfig::ID_ESQUIRLA
    id > 0 ? $data_items[id] : nil
  end

  # Lista de [objeto, cantidad] que cuesta el SIGUIENTE rango del monstruo
  def self.costo(actor)
    siguiente = actor.rango + 1
    lista = []
    frag = item_fragmento
    cant = RangoConfig::COSTO_FRAGMENTOS[siguiente - 1]
    lista.push([frag, cant]) if frag && cant
    esq = item_esquirla
    lista.push([esq, RangoConfig::COSTO_ESQUIRLA]) if esq && siguiente == 3
    lista
  end

  # Devuelve nil si se puede forjar, o el texto del motivo si no
  def self.motivo_bloqueo(actor, clave = nil)
    return "Eso no es un monstruo." unless actor.is_a?(Game_Actor)
    return "#{actor.name} no tiene etapa definida." unless actor.etapa
    return "Falta configurar el objeto Fragmento del Vacío." if item_fragmento.nil?
    tope = RangoConfig.tope(actor)
    if actor.rango >= tope
      return "#{actor.name} ya alcanzó el rango máximo de su etapa."
    end
    siguiente = actor.rango + 1
    req = RangoConfig::NIVEL_REQUERIDO[siguiente - 1]
    if req && actor.level < req
      return "#{actor.name} necesita nivel #{req} para el rango #{RangoConfig.romano(siguiente)}."
    end
    costo(actor).each do |obj, cant|
      tengo = $game_party.item_number(obj)
      return "Faltan #{cant - tengo} #{obj.name}." if tengo < cant
    end
    if clave
      return "Esa runa no existe." unless RangoConfig::INSCRIPCIONES[clave]
      return "#{actor.name} ya tiene esa runa." if actor.inscripciones.include?(clave)
    end
    nil
  end

  # Sube un rango: cobra los materiales y graba la runa. Avisa por el cuadro de texto.
  def self.forjar(actor, clave)
    motivo = motivo_bloqueo(actor, clave)
    if motivo
      $game_message.add(motivo)
      return false
    end
    costo(actor).each { |obj, cant| $game_party.lose_item(obj, cant) }
    actor.rango = actor.rango + 1
    actor.inscripciones.push(clave)
    actor.refresh
    nombre = RangoConfig.nombre_rango(actor.rango)
    $game_message.add("¡#{actor.name} alcanzó el rango #{RangoConfig.romano(actor.rango)}: #{nombre}!")
    $game_message.add("Runa grabada: #{RangoConfig::INSCRIPCIONES[clave][:nombre]}.")
    true
  end

  # Muestra etapa, rango y lo que cuesta el siguiente
  def self.informe(actor)
    unless actor.is_a?(Game_Actor)
      $game_message.add("Eso no es un monstruo.")
      return
    end
    etapa = actor.etapa
    nombre_etapa = etapa ? RangoConfig::NOMBRES_ETAPA[etapa] : "sin definir"
    $game_message.add("#{actor.name}: etapa #{nombre_etapa}, rango #{actor.rango} de #{RangoConfig.tope(actor)}.")
    if actor.rango >= RangoConfig.tope(actor)
      $game_message.add("No puede subir más de rango.")
      return
    end
    partes = costo(actor).map { |obj, cant| "#{cant} #{obj.name}" }
    siguiente = actor.rango + 1
    req = RangoConfig::NIVEL_REQUERIDO[siguiente - 1]
    $game_message.add("Siguiente rango: nivel #{req}" + (partes.empty? ? "." : " y " + partes.join(", ") + "."))
  end

  # Runas que el monstruo todavia no tiene
  def self.runas_disponibles(actor)
    RangoConfig::INSCRIPCIONES.keys - actor.inscripciones
  end

  # Para pruebas: fija el rango y las runas sin cobrar nada
  def self.fijar(actor, rango, runas = [])
    return unless actor.is_a?(Game_Actor)
    actor.rango = [[rango, 0].max, 3].min
    actor.inscripciones.clear
    runas.each { |r| actor.inscripciones.push(r) if RangoConfig::INSCRIPCIONES[r] }
    actor.refresh
  end
end

#==============================================================================
# ■ Expansión RangoSystem: Interfaz Sincronizada para Eventos de Forja
#==============================================================================
module RangoSystem
  def self.abrir_forja_evento
    if $game_party.members.empty?
      $game_message.add("No llevas ningún monstruo en tu grupo.")
      Fiber.yield while $game_message.busy?
      return
    end

    # --- PASO 1: Elegir Monstruo ---
    $game_message.add("◆ YUNQUE DE LAS CATACUMBAS ◆")
    $game_message.add("¿A qué monstruo deseas someter al fuego del Vacío?")
    
    nombres = $game_party.members.map(&:name)
    nombres.push("Cancelar")
    
    eleccion_actor = -1
    $game_message.choices.concat(nombres)
    $game_message.choice_proc = Proc.new { |idx| eleccion_actor = idx }
    
    # Pausa el evento hasta que el jugador elija en pantalla:
    Fiber.yield while $game_message.busy?

    # Si eligió Cancelar o cerró la ventana:
    return if eleccion_actor < 0 || eleccion_actor >= $game_party.members.size

    actor = $game_party.members[eleccion_actor]
    return unless actor

    # --- PASO 2: Comprobar Requisitos de Nivel, Etapa y Fragmentos ---
    motivo = motivo_bloqueo(actor)
    if motivo
      informe(actor)
      $game_message.add(sprintf("\\C[2]%s\\C[0]", motivo))
      Fiber.yield while $game_message.busy?
      return
    end

    # Muestra informe de costo actual
    informe(actor)
    Fiber.yield while $game_message.busy?

    # --- PASO 3: Selección de Runa ---
    runas = runas_disponibles(actor)
    if runas.empty?
      $game_message.add("#{actor.name} ya posee todas las runas posibles.")
      Fiber.yield while $game_message.busy?
      return
    end

    $game_message.add(sprintf("¿Qué Runa deseas grabar en el alma de %s?", actor.name))
    nombres_runas = runas.map { |k| RangoConfig::INSCRIPCIONES[k][:nombre] }
    nombres_runas.push("Cancelar")

    eleccion_runa = -1
    $game_message.choices.concat(nombres_runas)
    $game_message.choice_proc = Proc.new { |r_idx| eleccion_runa = r_idx }

    # Pausa hasta que elija la runa:
    Fiber.yield while $game_message.busy?

    return if eleccion_runa < 0 || eleccion_runa >= runas.size

    # --- PASO 4: Forja, Consumo de Materiales y Grabado ---
    clave_elegida = runas[eleccion_runa]
    if forjar(actor, clave_elegida)
      Sound.play_recovery rescue nil
      Fiber.yield while $game_message.busy?
    end
  end
end
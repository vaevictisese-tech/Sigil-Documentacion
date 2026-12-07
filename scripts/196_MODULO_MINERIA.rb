#==============================================================================
# MODULO_MINERIA  v1.1  (2026-11-24)
#------------------------------------------------------------------------------
# Minería para RPG Maker VX Ace (RGSS3 / Ruby 1.9.2). Solo minería.
#
# NOVEDADES v1.1
#   - Las zonas se configuran con NOTAS DEL MAPA ([mineria_rango1] ... y
#     [mineria_max: N]) en lugar de una tabla dentro del script.
#   - Gráficos de las menas recortados de un Tileset (Dungeon_B).
#   - Gemas con doble roll y cantidades extra (minerales, gemas, piedras).
#
# QUÉ HACE
#   - Menas fijas (eventos del mapa): se minan una sola vez y no vuelven.
#   - Menas de zona: aparecen solas en los tiles con la Región configurada
#     (por defecto la 1). Si no las minás, quedan ahí. Si las minás, tardan
#     1 mes (15 días) en reaparecer, y solo si hay cupo en el mapa.
#   - Minijuego de barra de 3 etapas (más difícil según la mena).
#   - 8 menas de mineral y 8 gemas con drops propios.
#
# NOTAS DEL MAPA (Propiedades del mapa > Nota)
#   [mineria_rango1]   -> pueden salir las menas 1 y 2
#   [mineria_rango2]   -> menas 1 a 4
#   [mineria_rango3]   -> menas 1 a 6
#   [mineria_rango4]   -> menas 1 a 8 (la 7 y la 8 salen poco: ~20% entre ambas)
#   [mineria_max: 6]       -> cupo fijo de 6 menas a la vez en el mapa
#   [mineria_max: 4..8]    -> el cupo se sortea una vez entre 4 y 8 y queda fijo
#   Un mapa sin [mineria_rangoN] NO es zona de minería.
#   Si no ponés [mineria_max], se usa MAX_POR_DEFECTO.
#
# ETIQUETAS DE ÍTEMS (cajas de Notas de la base de datos)
#   <rubro: ores>    en los 8 minerales  (los compra el mercader)
#   <rubro: gemas>   en las 8 gemas
#
# DEPENDENCIAS
#   - $game_system.dias_totales  (módulo 17: 15 días/mes, 6 meses/año)
#   - Graphics/Tilesets/Dungeon_B.png (el del RTP sirve; si tu proyecto
#     usa RTP no hace falta copiarlo)
#   - Resolución 640x480 (usa Graphics.width/height, se centra solo).
#
# DÓNDE PEGARLO
#   Debajo de tus otros módulos y arriba de "Main".
#
# USO RÁPIDO
#   1) Creá en la base de datos: un Pico, una Piedra común, 8 minerales y
#      8 gemas. Poné sus IDs en la CONFIGURACIÓN de abajo.
#   2) MENA FIJA: evento con Activación "Botón de acción", y en el evento
#      un "Llamar Script" con:   minar(1)      (1 a 8 = qué mena es)
#      Agregá una 2.ª página SIN gráfico, con condición
#      "Interruptor local A = ON". Así desaparece para siempre al minarla.
#   3) ZONA: ponele al mapa la nota [mineria_rangoN] (y [mineria_max: ...])
#      y pintá la Región 1 en los tiles donde pueden aparecer menas
#      (tiles donde el jugador pueda pararse al lado).
#
# DATOS GUARDADOS (en $game_system, se conservan al guardar/cargar):
#   $game_system.mineria_datos  -> perfil (exp/nivel/puntos), menas, timers
#   Mineria.perfil[:exp] / [:nivel] / [:puntos]  (base para futuras mejoras)
#==============================================================================

module Mineria

  #============================================================================
  # CONFIGURACIÓN GENERAL
  #============================================================================
  PICO_ID      = 78    # ID del ítem Pico (obligatorio para minar)
  PIEDRA_ID    = 79    # ID de la piedra común que queda si fallás

  # Calendario (módulo 17): 15 días por mes, 6 meses por año.
  DIAS_POR_MES   = 15
  MESES_POR_ANIO = 6
  RESPAWN_MESES  = 1                          # meses para reaparecer
  DIAS_RESPAWN   = RESPAWN_MESES * DIAS_POR_MES
  # (Para probar rápido poné RESPAWN_MESES = 0: reaparecen al revisar el mapa)

  # Zonas de explotación
  REGION_MENAS    = 1   # Región donde pueden aparecer menas de zona
  MAX_POR_DEFECTO = 6   # cupo si el mapa no tiene [mineria_max: ...]

  # Gráficos de las menas (Graphics/Tilesets/NOMBRE.png)
  TILESET_MENAS = "Dungeon_B"

  # Minijuego
  ETAPAS       = 3      # etapas por mena
  ESCALA_VEL   = 0.12   # cada etapa sube la velocidad un 12%
  ESCALA_ZONA  = 0.10   # cada etapa achica la zona un 10%
  ZONA_MIN     = 0.06   # la zona nunca baja de este ancho (6% de la barra)
  PAUSA_ETAPA  = 45     # frames de pausa entre etapas (60 = 1 segundo)
  NOMBRES_ETAPA = ["Mena completa", "Mena partida", "Esquirlas"]

  # Cantidades extra (porcentajes y máximos; el extra es de 1 a MAX)
  EXTRA_MINERAL_PROB = 5    # % de +1..3 minerales extra (al completar)
  EXTRA_MINERAL_MAX  = 3
  EXTRA_GEMA_PROB    = 2    # % de +1..3 gemas extra (solo si salió gema)
  EXTRA_GEMA_MAX     = 3
  FALLO_PIEDRA_BASE       = 1    # piedras que SIEMPRE quedan al fallar
  FALLO_PIEDRA_EXTRA_PROB = 50   # % de piedras extra al fallar
  FALLO_PIEDRA_EXTRA_MAX  = 3    # extra: de 1 a 3 piedras

  # IDs de ítems de la base de datos (cambialos por los tuyos).
  # Ordenados de menor a mayor valor.
  MINERALES = { 1 => 81, 2 => 82, 3 => 83, 4 => 84,
                5 => 85, 6 => 86, 7 => 87, 8 => 88 }
  GEMAS     = { 1 => 90, 2 => 91, 3 => 92, 4 => 93,
                5 => 94, 6 => 95, 7 => 96, 8 => 97 }

  #============================================================================
  # RANGOS (notas del mapa): qué menas salen y con qué peso.
  #   { rango => { número_de_mena => peso } }
  # Los rangos son acumulativos. Las menas de menor valor pesan más.
  # En el rango 4 las menas 7 y 8 suman 20 de 100 (~20% entre ambas).
  #============================================================================
  RANGOS_PESOS = {
    1 => { 1 => 60, 2 => 40 },
    2 => { 1 => 35, 2 => 30, 3 => 20, 4 => 15 },
    3 => { 1 => 28, 2 => 24, 3 => 20, 4 => 14, 5 => 8, 6 => 6 },
    4 => { 1 => 22, 2 => 19, 3 => 16, 4 => 12, 5 => 7, 6 => 4,
           7 => 12, 8 => 8 },
  }

  #============================================================================
  # LAS 8 MENAS (de menor a mayor valor/dificultad)
  #   :nombre     nombre que se ve en el minijuego
  #   :vel        velocidad del marcador (recorridos de la barra por segundo)
  #   :zona       ancho de la zona de acierto (0.30 = 30% de la barra)
  #   :color      color de la roca dibujada en el minijuego
  #   :exp        EXP de minería al completarla (se acumula, sin niveles aún)
  #   :minerales  lista de [número_mineral, prob %, mín, máx]. La PRIMERA fila
  #               es el mineral principal (el que recibe la cantidad extra).
  #   :gema_prob  % de que la mena suelte gema (1.er roll)
  #   :gemas      { número_gema => peso }: gemas permitidas para esa mena
  #               (2.º roll). Las gemas caras no están en las menas bajas.
  #   :gema_cant  (opcional) [mín, máx] de gemas; por defecto [1, 1]
  #
  #   GRÁFICO EN EL MAPA (para las menas de zona), en orden de prioridad:
  #   :rect   [x, y, ancho, alto]   recorte en píxeles del tileset
  #   :tile   [columna, fila]       tile de 32x32 (se cuenta desde 0)
  #           [columna, fila, ancho_tiles, alto_tiles]  para recortes más grandes
  #   :char   ["NombreGráfico", índice]  gráfico de personaje (opcional)
  #   :icono  número de ícono del Iconset (opcional)
  #
  #   En Dungeon_B las 8 menas de 1 tile están en la fila 7, columnas 0 a 7.
  #   Las versiones altas (32x64) están en la fila 8: usá [col, 8, 1, 2].
  #============================================================================
  MENAS = {
    1 => { :nombre => "Cobre", :vel => 0.70, :zona => 0.30,
           :tile => [0, 7], :color => Color.new(140, 100, 60), :exp => 5,
           :minerales => [ [1, 100, 2, 4] ],
           :gema_prob => 8,  :gemas => { 1 => 100 } },
    2 => { :nombre => "Estaño", :vel => 0.85, :zona => 0.26,
           :tile => [1, 7], :color => Color.new(130, 130, 135), :exp => 8,
           :minerales => [ [2, 100, 2, 3], [1, 30, 1, 2] ],
           :gema_prob => 10, :gemas => { 1 => 70, 2 => 30 } },
    3 => { :nombre => "Hierro", :vel => 1.00, :zona => 0.23,
           :tile => [2, 7], :color => Color.new(60, 55, 60), :exp => 12,
           :minerales => [ [3, 100, 1, 3], [2, 25, 1, 2] ],
           :gema_prob => 12, :gemas => { 1 => 45, 2 => 40, 3 => 15 } },
    4 => { :nombre => "Plata", :vel => 1.15, :zona => 0.20,
           :tile => [3, 7], :color => Color.new(215, 220, 225), :exp => 18,
           :minerales => [ [4, 100, 1, 3], [3, 25, 1, 2] ],
           :gema_prob => 12, :gemas => { 2 => 40, 3 => 40, 4 => 20 } },
    5 => { :nombre => "Malaquita", :vel => 1.30, :zona => 0.18,
           :tile => [4, 7], :color => Color.new(80, 160, 70), :exp => 26,
           :minerales => [ [5, 100, 1, 2], [4, 25, 1, 2] ],
           :gema_prob => 12, :gemas => { 3 => 40, 4 => 40, 5 => 20 } },
    6 => { :nombre => "Mithril", :vel => 1.45, :zona => 0.16,
           :tile => [5, 7], :color => Color.new(110, 140, 230), :exp => 38,
           :minerales => [ [6, 100, 1, 2], [5, 25, 1, 1] ],
           :gema_prob => 12, :gemas => { 4 => 40, 5 => 40, 6 => 20 } },
    7 => { :nombre => "Magmita", :vel => 1.60, :zona => 0.14,
           :tile => [6, 7], :color => Color.new(230, 110, 40), :exp => 55,
           :minerales => [ [7, 100, 1, 2], [6, 20, 1, 1] ],
           :gema_prob => 14, :gemas => { 5 => 45, 6 => 40, 7 => 15 } },
    8 => { :nombre => "Aetherita", :vel => 1.75, :zona => 0.12,
           :tile => [7, 7], :color => Color.new(150, 80, 200), :exp => 80,
           :minerales => [ [8, 100, 1, 2], [7, 20, 1, 1] ],
           :gema_prob => 15, :gemas => { 6 => 40, 7 => 40, 8 => 20 } },
  }

  #============================================================================
  # Estado interno (no se guarda; se reconstruye solo)
  #============================================================================
  @indice       = nil
  @indice_firma = nil
  @tiles        = {}
  @cfg_cache    = {}
  @tick         = 0
  @dia_visto    = nil

  #============================================================================
  # Utilidades generales
  #============================================================================
  def self.dia_actual
    $game_system.respond_to?(:dias_totales) ? $game_system.dias_totales.to_i : 0
  end

  def self.datos
    $game_system.mineria_datos
  end

  # Perfil de minería: base para futuro EXP, nivel y puntos de mejora.
  def self.perfil
    datos[:perfil]
  end

  # Suma EXP de minería. (FUTURO: acá se puede calcular la subida de nivel
  # y dar puntos de mejora. Por ahora solo se acumula.)
  def self.ganar_exp(cant)
    perfil[:exp] += cant.to_i
  end

  def self.nuevo_uid
    datos[:uid] += 1
  end

  def self.tiene_pico?
    item = $data_items[PICO_ID]
    !!(item && $game_party.item_number(item) > 0)
  end

  # Prepara el pedido que lee Scene_Mineria.
  def self.pedir(tipo, mena, extra)
    $game_temp.mineria_req = { :tipo => tipo, :mena => mena }.merge(extra)
  end

  # Elige una clave de un hash { clave => peso } según su peso.
  def self.elegir_peso(pesos)
    return nil if pesos.nil? || pesos.empty?
    total  = pesos.values.inject(0) { |s, v| s + v }
    tirada = rand * total
    acum = 0
    pesos.each do |clave, peso|
      acum += peso
      return clave if tirada < acum
    end
    pesos.keys.last
  end

  #============================================================================
  # Notas del mapa
  #============================================================================
  # Configuración de minería del mapa ACTUAL (nil si no es zona).
  # Devuelve { :rango => 1..4, :max_fijo => N o nil, :max_rango => [A,B] o nil }
  def self.cfg_mapa
    return nil unless $game_map
    id = $game_map.map_id
    unless @cfg_cache.has_key?(id)
      @cfg_cache[id] = leer_notas($game_map.instance_variable_get(:@map))
    end
    @cfg_cache[id]
  end

  def self.leer_notas(mapa_rpg)
    return nil unless mapa_rpg
    nota = mapa_rpg.note.to_s
    return nil unless nota =~ /\[mineria_rango\s*([1-4])\s*\]/i
    cfg = { :rango => $1.to_i, :max_fijo => nil, :max_rango => nil }
    if nota =~ /\[mineria_max\s*:\s*(\d+)\s*(?:\.\.\s*(\d+)\s*)?\]/i
      a = $1.to_i
      b = $2 ? $2.to_i : nil
      if b
        a, b = b, a if b < a
        cfg[:max_rango] = [a, b]
      else
        cfg[:max_fijo] = a
      end
    end
    cfg
  end

  # Cupo máximo del mapa. Si es un rango A..B se sortea UNA vez (sin
  # rand(Range), que Ruby 1.9.2 no acepta) y queda guardado en la partida.
  def self.maximo_mapa(d, cfg)
    if cfg[:max_fijo]
      cfg[:max_fijo]
    elsif cfg[:max_rango]
      a, b = cfg[:max_rango]
      if d[:max_rango] != [a, b] || d[:max_valor].nil?
        d[:max_rango] = [a, b]
        d[:max_valor] = a + rand(b - a + 1)
      end
      d[:max_valor]
    else
      MAX_POR_DEFECTO
    end
  end

  #============================================================================
  # Datos por mapa (menas de zona + timers de reaparición)
  #============================================================================
  def self.datos_mapa(mapa)
    datos[:mapas][mapa] ||= { :nodos => [], :timers => [], :init => false }
  end

  # Menas de zona del mapa actual ([] si no es zona).
  def self.nodos_actuales
    return [] unless $game_system && $game_map && cfg_mapa
    datos_mapa($game_map.map_id)[:nodos]
  end

  # Índice rápido [x,y] => mena, para el mapa actual.
  def self.indice
    return {} unless $game_system && $game_map && cfg_mapa
    mapa  = $game_map.map_id
    nodos = datos_mapa(mapa)[:nodos]
    firma = [mapa, nodos.object_id, nodos.size]
    if @indice_firma != firma
      @indice = {}
      nodos.each { |n| @indice[[n[:x], n[:y]]] = n }
      @indice_firma = firma
    end
    @indice
  end

  def self.nodo_en(x, y)
    indice[[x, y]]
  end

  def self.nodo_en?(x, y)
    !nodo_en(x, y).nil?
  end

  #============================================================================
  # Aparición y reposición de menas de zona
  #============================================================================
  # Se llama al entrar al mapa y cada vez que cambia el día.
  def self.actualizar_mapa
    return unless $game_system && $game_map
    cfg = cfg_mapa
    return unless cfg
    d = datos_mapa($game_map.map_id)
    unless d[:init]
      d[:init] = true
      # Primera visita: llena el mapa hasta el cupo máximo.
      while generar_nodo(d, cfg)
      end
    end
    procesar_timers(d, cfg)
  end

  # Reaparecen las menas cuyo timer venció, mientras haya cupo.
  def self.procesar_timers(d, cfg)
    hoy = dia_actual
    pendientes = d[:timers].select { |t| t[:ready] <= hoy }
    pendientes = pendientes.sort_by { |t| t[:ready] }
    pendientes.each do |t|
      if generar_nodo(d, cfg)
        d[:timers].delete_if { |x| x.equal?(t) }
      else
        break   # sin cupo: esperan
      end
    end
  end

  # Crea una mena nueva. Devuelve true si pudo, false si no hay cupo/lugar.
  # Siempre respeta el cupo máximo y no toca las menas ya existentes.
  def self.generar_nodo(d, cfg)
    return false if d[:nodos].size >= maximo_mapa(d, cfg)
    libres = tiles_libres(d)
    return false if libres.empty?
    mena = elegir_peso(RANGOS_PESOS[cfg[:rango]])
    return false unless mena
    pos = libres[rand(libres.size)]
    d[:nodos] << { :uid => nuevo_uid, :mena => mena,
                   :x => pos[0], :y => pos[1], :region => REGION_MENAS }
    @indice_firma = nil
    true
  end

  # Tiles del mapa actual con la Región configurada (se calcula una vez).
  def self.tiles_region
    id = $game_map.map_id
    unless @tiles[id]
      lista = []
      $game_map.width.times do |x|
        $game_map.height.times do |y|
          lista << [x, y] if $game_map.region_id(x, y) == REGION_MENAS
        end
      end
      @tiles[id] = lista
    end
    @tiles[id]
  end

  # Tiles de la región sin mena, sin eventos y lejos del jugador.
  def self.tiles_libres(d)
    ocupados = {}
    d[:nodos].each { |n| ocupados[[n[:x], n[:y]]] = true }
    tiles_region.select do |pos|
      x, y = pos
      next false if ocupados[pos]
      next false unless $game_map.events_xy(x, y).empty?
      if $game_player
        next false if ($game_player.x - x).abs + ($game_player.y - y).abs < 2
      end
      true
    end
  end

  # Revisa el cambio de día mientras el jugador está en el mapa.
  def self.tick
    @tick += 1
    return if @tick < 60
    @tick = 0
    hoy = dia_actual
    return if hoy == @dia_visto
    @dia_visto = hoy
    actualizar_mapa
  end

  #============================================================================
  # Acción del jugador: minar la mena que tiene enfrente
  #============================================================================
  def self.accion_jugador
    return false if $game_message.busy?
    return false unless cfg_mapa
    d  = $game_player.direction
    x2 = $game_map.round_x_with_direction($game_player.x, d)
    y2 = $game_map.round_y_with_direction($game_player.y, d)
    n  = nodo_en(x2, y2)
    return false unless n
    pedir(:zona, n[:mena], :mapa => $game_map.map_id, :uid => n[:uid])
    SceneManager.call(Scene_Mineria)
    true
  end

  #============================================================================
  # Drops
  #============================================================================
  def self.sumar(res, id, cant)
    res[id] = (res[id] || 0) + cant
  end

  # Devuelve [[id_item, cantidad], ...] al completar una mena.
  #   1) Minerales (tabla de la mena) + 5% de extra sobre el principal.
  #   2) Gemas con DOBLE ROLL: primero si suelta gema, después cuál gema
  #      (solo entre las permitidas de esa mena) + 2% de gemas extra.
  def self.tirar_drops(mena)
    res = {}
    principal = nil
    (mena[:minerales] || []).each do |fila|
      num, prob, cmin, cmax = fila
      id = MINERALES[num]
      next unless id && id > 0
      principal ||= id
      next unless rand * 100.0 < prob
      sumar(res, id, cmin + rand(cmax - cmin + 1))
    end
    if principal && rand * 100.0 < EXTRA_MINERAL_PROB
      sumar(res, principal, 1 + rand(EXTRA_MINERAL_MAX))
    end
    # 1.er roll: ¿suelta gema?
    if mena[:gemas] && !mena[:gemas].empty? &&
       rand * 100.0 < (mena[:gema_prob] || 0)
      # 2.º roll: ¿cuál gema? (solo las permitidas para esta mena)
      num = elegir_peso(mena[:gemas])
      id  = GEMAS[num]
      if id && id > 0
        gmin, gmax = (mena[:gema_cant] || [1, 1])
        cant = gmin + rand(gmax - gmin + 1)
        cant += 1 + rand(EXTRA_GEMA_MAX) if rand * 100.0 < EXTRA_GEMA_PROB
        sumar(res, id, cant)
      end
    end
    if res.empty? && principal   # seguridad: siempre da algo
      sumar(res, principal, 1)
    end
    res.to_a
  end

  # Piedras al fallar: siempre la base, y 50% de 1 a 3 extra.
  def self.piedras_por_fallo
    return [] unless PIEDRA_ID > 0
    cant = FALLO_PIEDRA_BASE
    if rand * 100.0 < FALLO_PIEDRA_EXTRA_PROB
      cant += 1 + rand(FALLO_PIEDRA_EXTRA_MAX)
    end
    [[PIEDRA_ID, cant]]
  end

  #============================================================================
  # Consumir la mena después de minarla (éxito o fallo)
  #============================================================================
  def self.consumir(req)
    case req[:tipo]
    when :evento
      # Mena fija: se apaga el Interruptor local y no vuelve nunca.
      sw = req[:interruptor] || "A"
      $game_self_switches[[req[:mapa], req[:evento], sw]] = true
    when :zona
      d = datos_mapa(req[:mapa])
      n = d[:nodos].find { |x| x[:uid] == req[:uid] }
      if n
        d[:nodos].delete_if { |x| x.equal?(n) }
        d[:timers] << { :ready => dia_actual + DIAS_RESPAWN }
        @indice_firma = nil
      end
    end
  end

  # Para pruebas: borra todo el estado de zona de un mapa (se regenera).
  def self.reiniciar_mapa(mapa)
    datos[:mapas].delete(mapa)
    @indice_firma = nil
  end

  # Al cambiar de mapa se descarta lo calculado.
  def self.al_cambiar_mapa
    @indice_firma = nil
    @dia_visto = nil
    actualizar_mapa
  end

end

#==============================================================================
# Game_Temp: pedido de minería en curso (no se guarda)
#==============================================================================
class Game_Temp
  attr_accessor :mineria_req
end

#==============================================================================
# Game_System: datos persistentes de minería
#==============================================================================
class Game_System
  def mineria_datos
    @mineria_datos ||= {
      :perfil => { :exp => 0, :nivel => 1, :puntos => 0 },
      :mapas  => {},   # mapa_id => { :nodos, :timers, :init, :max_valor... }
      :uid    => 0
    }
  end
end

#==============================================================================
# Game_Interpreter: comando para menas fijas (Llamar Script)
#   minar(mena)               -> usa el Interruptor local A
#   minar(mena, "B")          -> usa otro interruptor local
#==============================================================================
class Game_Interpreter
  def minar(mena, interruptor = "A")
    return if $game_party.in_battle
    Mineria.pedir(:evento, mena, :mapa => @map_id, :evento => @event_id,
                  :interruptor => interruptor)
    SceneManager.call(Scene_Mineria)
    Fiber.yield
  end
end

#==============================================================================
# Hooks de mapa
#==============================================================================
class Game_Player
  # Al transferirse de mapa: genera/repone menas del mapa nuevo.
  alias mineria_perform_transfer perform_transfer
  def perform_transfer
    mineria_perform_transfer
    Mineria.al_cambiar_mapa
  end

  # Presionar C frente a una mena de zona.
  alias mineria_check_action_event check_action_event
  def check_action_event
    return true if mineria_check_action_event
    Mineria.accion_jugador
  end
end

class Game_CharacterBase
  # Las menas de zona bloquean el paso (como una roca).
  alias mineria_passable? passable?
  def passable?(x, y, d)
    unless @through
      x2 = $game_map.round_x_with_direction(x, d)
      y2 = $game_map.round_y_with_direction(y, d)
      return false if Mineria.nodo_en?(x2, y2)
    end
    mineria_passable?(x, y, d)
  end
end

class Scene_Map
  alias mineria_scene_start start
  def start
    Mineria.al_cambiar_mapa
    mineria_scene_start
  end

  alias mineria_scene_update update
  def update
    mineria_scene_update
    Mineria.tick
  end
end

#==============================================================================
# Sprite_MineriaNodo: dibuja una mena de zona en el mapa
#==============================================================================
class Sprite_MineriaNodo < Sprite
  def initialize(viewport, nodo)
    super(viewport)
    @nodo = nodo
    cargar_grafico
    self.z = 100
    actualizar
  end

  # Prioridad: :rect > :tile > :char > :icono
  def cargar_grafico
    cfg = Mineria::MENAS[@nodo[:mena]] || {}
    if cfg[:rect]
      x, y, w, h = cfg[:rect]
      recortar(Cache.tileset(Mineria::TILESET_MENAS), x, y, w, h)
    elsif cfg[:tile]
      col, fila, tw, th = cfg[:tile]
      recortar(Cache.tileset(Mineria::TILESET_MENAS), col * 32, fila * 32,
               (tw || 1) * 32, (th || 1) * 32)
    elsif cfg[:char]
      nombre, idx = cfg[:char]
      bmp  = Cache.character(nombre)
      sign = nombre[/^[\!\$]./]
      grande = sign && sign.include?('$')
      cw = bmp.width  / (grande ? 3 : 12)
      ch = bmp.height / (grande ? 4 : 8)
      n  = grande ? 0 : idx.to_i
      recortar(bmp, (n % 4 * 3 + 1) * cw, (n / 4 * 4) * ch, cw, ch)
    else
      i = cfg[:icono] || 0
      self.bitmap = Cache.system("Iconset")
      self.src_rect.set(i % 16 * 24, i / 16 * 24, 24, 24)
      self.ox = 12
      self.oy = 28   # centrado en el tile
    end
  end

  # Muestra un recorte del bitmap, apoyado en la base del tile.
  def recortar(bmp, x, y, w, h)
    self.bitmap = bmp
    self.src_rect.set(x, y, w, h)
    self.ox = w / 2
    self.oy = h
  end

  def actualizar
    self.x = $game_map.adjust_x(@nodo[:x]) * 32 + 16
    self.y = $game_map.adjust_y(@nodo[:y]) * 32 + 32
  end
end

class Spriteset_Map
  alias mineria_create_characters create_characters
  def create_characters
    mineria_create_characters
    @mineria_sprites = {}
  end

  alias mineria_update_characters update_characters
  def update_characters
    mineria_update_characters
    mineria_sincronizar
  end

  alias mineria_dispose_characters dispose_characters
  def dispose_characters
    mineria_dispose_characters
    if @mineria_sprites
      @mineria_sprites.values.each { |s| s.dispose }
      @mineria_sprites = {}
    end
  end

  # Crea/elimina/mueve los sprites según las menas del mapa actual.
  def mineria_sincronizar
    return unless @mineria_sprites
    vivos = {}
    Mineria.nodos_actuales.each do |n|
      vivos[n[:uid]] = true
      @mineria_sprites[n[:uid]] ||= Sprite_MineriaNodo.new(@viewport1, n)
      @mineria_sprites[n[:uid]].actualizar
    end
    @mineria_sprites.keys.each do |uid|
      next if vivos[uid]
      @mineria_sprites[uid].dispose
      @mineria_sprites.delete(uid)
    end
  end
end

#==============================================================================
# Window_MineriaJuego: ventana centrada del minijuego (480x340)
#==============================================================================
class Window_MineriaJuego < Window_Base
  BARRA_W = 400
  BARRA_H = 28
  BARRA_Y = 196

  attr_accessor :fase, :etapa, :zona, :marcador, :titulo, :subtitulo,
                :estado_txt, :ayuda_txt, :lineas, :recompensas, :color

  def initialize
    w = 480
    h = 340
    super((Graphics.width - w) / 2, (Graphics.height - h) / 2, w, h)
    @fase = :aviso
    @etapa = 0
    @zona = 0.2
    @marcador = 0.5
    @titulo = ""
    @subtitulo = ""
    @estado_txt = ""
    @ayuda_txt = ""
    @lineas = []
    @recompensas = []
    @color = Color.new(150, 150, 150)
    refresh
  end

  def barra_x
    (contents_width - BARRA_W) / 2
  end

  # Redibuja todo (se usa al cambiar de fase/etapa).
  def refresh
    contents.clear
    cw = contents_width
    change_color(system_color)
    draw_text(0, 0, cw, line_height, @titulo, 1)
    change_color(normal_color)
    draw_text(0, line_height, cw, line_height, @subtitulo, 1)
    case @fase
    when :listo, :juego, :pausa
      dibujar_arte
      dibujar_barra
    else
      dibujar_resultado
    end
    change_color(normal_color)
    draw_text(0, 244, cw, line_height, @estado_txt, 1)
    change_color(system_color)
    draw_text(0, 276, cw, line_height, @ayuda_txt, 1)
    change_color(normal_color)
  end

  # Solo la barra (se llama cada frame mientras se juega).
  def refresh_barra
    dibujar_barra
  end

  def dibujar_barra
    bx = barra_x
    by = BARRA_Y
    contents.clear_rect(bx - 4, by - 10, BARRA_W + 8, BARRA_H + 20)
    return unless [:listo, :juego, :pausa].include?(@fase)
    contents.fill_rect(bx - 2, by - 2, BARRA_W + 4, BARRA_H + 4, Color.new(0, 0, 0, 220))
    contents.fill_rect(bx, by, BARRA_W, BARRA_H, Color.new(55, 55, 70))
    zw = (BARRA_W * @zona).to_i
    zx = bx + (BARRA_W - zw) / 2
    contents.fill_rect(zx, by, zw, BARRA_H, Color.new(60, 170, 70))
    contents.fill_rect(bx + BARRA_W / 2 - 1, by, 2, BARRA_H, Color.new(255, 215, 0))
    mx = bx + (@marcador * (BARRA_W - 6)).to_i
    contents.fill_rect(mx - 1, by - 6, 8, BARRA_H + 12, Color.new(0, 0, 0))
    contents.fill_rect(mx, by - 5, 6, BARRA_H + 10, Color.new(255, 255, 255))
  end

  # Tono de la roca (f = factor de brillo).
  def tono(f)
    Color.new([@color.red * f, 255].min,
              [@color.green * f, 255].min,
              [@color.blue * f, 255].min)
  end

  def roca(x, y, w, h)
    contents.fill_rect(x, y, w, h, tono(0.4))
    contents.fill_rect(x + 2, y + 2, w - 4, h - 4, tono(1.0))
    contents.fill_rect(x + 4, y + 4, [w / 3, 2].max, [h / 4, 2].max, tono(1.35))
  end

  # Dibuja la mena según la etapa: completa, partida, esquirlas.
  def dibujar_arte
    cx = contents_width / 2
    cy = 120
    case @etapa
    when 0
      roca(cx - 56, cy - 40, 112, 80)
    when 1
      roca(cx - 80, cy - 16, 72, 56)
      roca(cx + 12, cy - 34, 64, 68)
    when 2
      [[-70, 18, 24, 18], [-36, 28, 18, 14], [-4, 22, 26, 16],
       [34, 26, 20, 14], [60, 14, 22, 18], [-18, 0, 14, 10],
       [24, 4, 12, 10]].each do |dx, dy, rw, rh|
        roca(cx + dx, cy + dy - 10, rw, rh)
      end
    end
  end

  # Mensajes y recompensas (pantalla de aviso / final).
  def dibujar_resultado
    cw = contents_width
    y = 56
    @lineas.each do |l|
      draw_text(0, y, cw, line_height, l, 1)
      y += line_height
    end
    y += 8
    @recompensas.each do |id, cant|
      item = $data_items[id]
      next unless item
      draw_item_name(item, 90, y, true, 220)
      draw_text(316, y, 60, line_height, "x#{cant}")
      y += line_height
    end
  end
end

#==============================================================================
# Scene_Mineria: minijuego de barra de 3 etapas
#==============================================================================
class Scene_Mineria < Scene_MenuBase
  def start
    super
    @req = $game_temp.mineria_req || {}
    $game_temp.mineria_req = nil
    @mena   = Mineria::MENAS[@req[:mena]]
    @etapa  = 0
    @espera = 0
    @fase   = :aviso
    @ventana = Window_MineriaJuego.new
    @ventana.titulo = "Minería"
    if @mena.nil?
      mostrar_aviso("Mena inexistente (ID #{@req[:mena].inspect}).",
                    "Revisá MENAS en MODULO_MINERIA.")
    elsif !Mineria.tiene_pico?
      pico = $data_items[Mineria::PICO_ID]
      nombre = pico ? pico.name : "Pico"
      mostrar_aviso("Necesitás un #{nombre} para minar.",
                    "Conseguilo con un mercader.")
    else
      @ventana.titulo = "Minería - #{@mena[:nombre]}"
      @ventana.color  = @mena[:color]
      @dificultad = @req[:mena]
      preparar_etapa
      cambiar_fase(:listo)
    end
  end

  def terminate
    super
    @ventana.dispose if @ventana && !@ventana.disposed?
  end

  #--------------------------------------------------------------------------
  # Fases: :aviso, :listo, :juego, :pausa, :fin
  #--------------------------------------------------------------------------
  def update
    super
    case @fase
    when :aviso
      return_scene if Input.trigger?(:C) || Input.trigger?(:B)
    when :listo
      if Input.trigger?(:C)
        iniciar_etapa
      elsif Input.trigger?(:B)
        return_scene   # cancelar sin costo: la mena queda intacta
      end
    when :juego
      mover_marcador
      golpear if Input.trigger?(:C)
    when :pausa
      @espera -= 1
      continuar if @espera <= 0
    when :fin
      @espera -= 1 if @espera > 0
      if @espera <= 0 && (Input.trigger?(:C) || Input.trigger?(:B))
        return_scene
      end
    end
  end

  def mostrar_aviso(l1, l2)
    @ventana.lineas = [l1, l2]
    @ventana.ayuda_txt = "C: cerrar"
    cambiar_fase(:aviso)
  end

  def cambiar_fase(fase)
    @fase = fase
    @ventana.fase = fase
    actualizar_textos
    @ventana.refresh
  end

  def actualizar_textos
    @ventana.etapa = @etapa
    if @etapa >= Mineria::ETAPAS
      etapa_txt = "¡Mena desmoronada!"
    else
      etapa_txt = "Etapa #{@etapa + 1}/#{Mineria::ETAPAS}: " +
                  "#{Mineria::NOMBRES_ETAPA[@etapa]}"
    end
    if @mena && @dificultad
      @ventana.subtitulo = "Dificultad #{@dificultad}/8  -  #{etapa_txt}"
    end
    case @fase
    when :listo
      @ventana.estado_txt = "Preparate para golpear."
      @ventana.ayuda_txt  = "C: empezar     B: irme"
    when :juego
      @ventana.estado_txt = "¡Golpeá cuando el marcador esté en la zona verde!"
      @ventana.ayuda_txt  = "C: golpear"
    when :fin
      @ventana.estado_txt = ""
      @ventana.ayuda_txt  = "C: salir"
    end
  end

  #--------------------------------------------------------------------------
  # Etapas
  #--------------------------------------------------------------------------
  # Calcula velocidad y zona de la etapa actual.
  def preparar_etapa
    k = @etapa
    @vel  = @mena[:vel] * (1.0 + Mineria::ESCALA_VEL * k)
    zona  = @mena[:zona] * (1.0 - Mineria::ESCALA_ZONA * k)
    @ventana.zona = [zona, Mineria::ZONA_MIN].max
    @zona = @ventana.zona
    @marcador = rand
    @dir = rand(2) == 0 ? 1 : -1
    @ventana.marcador = @marcador
  end

  def iniciar_etapa
    preparar_etapa
    cambiar_fase(:juego)
  end

  def mover_marcador
    @marcador += @dir * @vel / 60.0
    if @marcador >= 1.0
      @marcador = 1.0
      @dir = -1
    elsif @marcador <= 0.0
      @marcador = 0.0
      @dir = 1
    end
    @ventana.marcador = @marcador
    @ventana.refresh_barra
  end

  def acierto?
    w = Window_MineriaJuego::BARRA_W
    centro = @marcador * (w - 6) + 3
    (centro - w / 2.0).abs <= w * @zona / 2.0
  end

  def golpear
    if acierto?
      @etapa += 1
      Sound.play_ok
      if @etapa >= Mineria::ETAPAS
        @siguiente = :exito
        @ventana.estado_txt = "¡La mena se desmorona!"
      else
        @siguiente = :etapa
        @ventana.estado_txt = "¡Buen golpe!"
      end
    else
      Sound.play_buzzer
      @siguiente = :fallo
      @ventana.estado_txt = "¡Fallaste el golpe!"
    end
    @fase = :pausa
    @ventana.fase = :pausa
    @ventana.etapa = @etapa
    @ventana.ayuda_txt = ""
    @espera = Mineria::PAUSA_ETAPA
    @ventana.refresh
  end

  def continuar
    case @siguiente
    when :etapa then iniciar_etapa
    when :exito then terminar(true)
    when :fallo then terminar(false)
    end
  end

  #--------------------------------------------------------------------------
  # Final: entrega de recompensa, consumo de la mena, EXP
  #--------------------------------------------------------------------------
  def terminar(exito)
    if exito
      Sound.play_recovery
      recompensas = Mineria.tirar_drops(@mena)
      Mineria.ganar_exp(@mena[:exp] || 0)
      @ventana.lineas = ["¡Mena completada!"]
    else
      recompensas = Mineria.piedras_por_fallo
      @ventana.lineas = ["¡La extracción falló!", "La mena quedó agotada."]
    end
    recompensas.each do |id, cant|
      item = $data_items[id]
      $game_party.gain_item(item, cant) if item
    end
    @ventana.recompensas = recompensas
    Mineria.consumir(@req)
    @espera = 25   # evita cerrar sin querer si venías apretando C
    cambiar_fase(:fin)
  end
end
# VERSIÓN 1.4 | 2026-11-26 | Detección del fin del combate a prueba de otros módulos + pausa tras derrota
#==============================================================================
# ■ 46_MODULO_ENCUENTROS_ROAMING
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# REGISTRO DE CAMBIOS
# v1.4:
# - FIX respawn: el fin del combate ahora se detecta de dos maneras (el gancho de
#   BattleManager.battle_end y una revisión al volver al mapa que no depende de
#   ningún otro módulo). Así la derrota/captura siempre queda registrada y el
#   monstruo espera los días de [respawn: N].
# - FIX santuario: mientras tu equipo está caído, hay un mensaje en pantalla o
#   corre un evento, los roaming NO inician combate ni persiguen. Tras una
#   derrota quedan en pausa GRACIA_TRAS_DERROTA frames.
# - Un roaming en espera de respawn se vuelve a borrar si algo lo reaparece.
# - El log (LOG_DEBUG) muestra ahora todo el recorrido de cada combate.
# v1.3:
# - FIX monstruos fantasma: un roaming derrotado (borrado) seguía ejecutando su
#   IA sin verse: hacía el sonido y el globo de alerta. Ahora deja de actuar al
#   borrarse.
# - FIX derrota: el combate se iniciaba con "puede perder" activado, por eso al
#   caer todo el equipo se volvía al mapa junto al monstruo. Ahora el combate
#   es normal (derrota = Game Over / tu sistema de santuario). Se controla con
#   RoamingConfig::PUEDE_PERDER.
# - Respawn: el registro de la derrota ya no depende solo de BattleManager
#   .battle_end; si otro módulo lo reemplaza, se registra igual al volver al
#   mapa (respaldo). Opción LOG_DEBUG para generar un archivo de diagnóstico.
# v1.2:
# - FIX: la pool de la nota del mapa no se leía (el módulo usaba $data_map, que
#   no existe en VX Ace) y siempre salía la TROPA_DEFAULT. Ahora se lee la nota
#   del mapa actual correctamente.
# - Respawn configurable POR MAPA (y por evento) con [respawn: N] en la nota.
# - Los monstruos derrotados reaparecen aunque no salgas del mapa (cuando pasan
#   los días) y vuelven a su punto de origen.
# - Pools con pesos ([pool_salvaje: 31:5, 32:3, 33:1]) y pools con nombre
#   reutilizables (RoamingConfig::POOLS).
# - Conductas de patrulla: normal, agresivo, cauto, emboscada, huidizo.
# - Radio de patrulla: no se alejan demasiado de su punto de origen.
# - Aviso en modo prueba si el mapa no tiene una pool válida.
# v1.1: fix de Game_Interpreter (self) y respawn por días ($game_system.dias_totales).
#
# =============================================================================
# ■ GUÍA DE ETIQUETAS
# =============================================================================
# 1) EN LAS PROPIEDADES DEL MAPA (casilla "Nota"):
#    [pool_salvaje: 31, 32, 33]    tropas que pueden aparecer en el mapa
#    [pool_salvaje: 31:5, 32:3]    con pesos (31 sale 5 veces más que 32 en 8)
#    [pool_salvaje: bosque]        usa una pool con nombre (ver POOLS abajo)
#    [pool_salvaje: bosque, 40:1]  se pueden mezclar nombres e IDs
#    [respawn: 2]                  los derrotados reaparecen a los 2 días
#    [respawn: 1m]                 ... a 1 mes (1m = 15 días)
#    [respawn: 0]                  reaparecen al salir y volver a entrar al mapa
#    [conducta: cauto]             conducta de TODOS los roaming del mapa
#    [radio: 8]                    radio de patrulla de todos los roaming del mapa
#
# 2) EN EL EVENTO DEL MAPA (en el Nombre o en un Comentario):
#    [roaming] o [salvaje]         activa la IA de patrulla y persecución
#    [pool: 31, 32]                pool propia de ese bicho (pisa la del mapa)
#    [respawn: N]                  respawn propio (pisa el del mapa)
#    [conducta: emboscada]         conducta propia (pisa la del mapa)
#    [radio: N]                    radio de patrulla propio
#
#    Prioridad: evento > mapa > valores de RoamingConfig.
#
# =============================================================================
# ■ COMANDO EN EL EVENTO
# =============================================================================
#   Llamar Script: RoamingSystem.iniciar_combate
#   (También vale con 'self': RoamingSystem.iniciar_combate(self))
#==============================================================================

module RoamingConfig
  # Calendario del juego: 15 días por mes (para [respawn: 1m])
  DIAS_POR_MES          = 15

  # Días que tardan en reaparecer si ni el mapa ni el evento dicen [respawn: N]
  # (1 = al día siguiente; 0 = reaparecen al salir y entrar al mapa)
  DIAS_RESPAWN          = 1

  # Radio de patrulla (casillas alrededor del punto de origen; 0 = sin límite)
  RADIO_PATRULLA        = 6
  # Al perseguir, si se alejan más de RADIO + este extra de su origen, se rinden
  RADIO_PERSECUCION_EXTRA = 4

  # Distancias en casillas (valores de la conducta :normal)
  DISTANCIA_ALERTA      = 3    # Casillas para detectarte y empezar a perseguir
  DISTANCIA_ESCAPE      = 5    # Casillas para perderte el rastro y calmarse

  # Efectos sensoriales de alerta
  SE_ALERTA             = "Monster3" # Sonido al entrar en alerta
  VOLUMEN_SE            = 80
  PITCH_SE              = 95
  BALLOON_ALERTA        = 1    # ID del globo de exclamación (!) en RPG Maker

  # Velocidades de movimiento (valores de la conducta :normal)
  VELOCIDAD_PATRULLA    = 3    # 3 = x2 Más despacio (patrulla relajada)
  FRECUENCIA_PATRULLA   = 3    # Normal
  VELOCIDAD_PERSECUCION = 4    # 4 = Normal (paso vivo persiguiendo al jugador)
  FRECUENCIA_PERSECUCION= 5    # Muy alta (persigue sin pausas)

  # Tregua tras huida
  FRAMES_TREGUA_HUIDA   = 180  # 3 segundos (60 frames = 1 seg)

  # Tropa de respaldo si el mapa no tiene notas de pool
  TROPA_DEFAULT         = 1

  # En modo prueba (F12 desde el editor) avisa si el mapa no tiene pool válida
  AVISAR_ERRORES        = true

  # false = si todo tu equipo cae, pasa lo mismo que en cualquier combate
  # (Game Over / tu sistema de santuario). true = el combate permite "perder"
  # y vuelve al mapa junto al monstruo (como "Continuar si pierde").
  PUEDE_PERDER          = false

  # Frames de pausa de todos los roaming tras una derrota (60 frames = 1 seg)
  GRACIA_TRAS_DERROTA   = 300

  # true = escribe "Roaming_debug.txt" (en la carpeta del juego) con lo que pasa
  # al empezar/terminar cada combate y al cargar el mapa. Solo para diagnóstico.
  LOG_DEBUG             = false

  #----------------------------------------------------------------------------
  # CONDUCTAS (se eligen con [conducta: nombre] en el evento o en el mapa)
  #   :alerta          casillas a las que te detecta
  #   :escape          casillas a las que te pierde el rastro
  #   :prob_mover      % de moverse en cada paso de patrulla (0 = quieto)
  #   :vel_patrulla / :frec_patrulla / :vel_persecucion / :frec_persecucion
  #   :huye            true = en vez de perseguirte se aleja de vos
  #----------------------------------------------------------------------------
  CONDUCTA_DEFECTO = :normal
  CONDUCTAS = {
    # El comportamiento de siempre.
    :normal    => { :alerta => DISTANCIA_ALERTA, :escape => DISTANCIA_ESCAPE,
                    :prob_mover => 40,
                    :vel_patrulla => VELOCIDAD_PATRULLA, :frec_patrulla => FRECUENCIA_PATRULLA,
                    :vel_persecucion => VELOCIDAD_PERSECUCION,
                    :frec_persecucion => FRECUENCIA_PERSECUCION, :huye => false },
    # Te detecta de lejos y te persigue rápido.
    :agresivo  => { :alerta => 5, :escape => 8, :prob_mover => 50,
                    :vel_patrulla => 3, :frec_patrulla => 4,
                    :vel_persecucion => 5, :frec_persecucion => 5, :huye => false },
    # Solo te ve de muy cerca y se rinde pronto.
    :cauto     => { :alerta => 2, :escape => 4, :prob_mover => 30,
                    :vel_patrulla => 3, :frec_patrulla => 2,
                    :vel_persecucion => 4, :frec_persecucion => 4, :huye => false },
    # Quieto hasta que te acercás; entonces salta sobre vos.
    :emboscada => { :alerta => 2, :escape => 6, :prob_mover => 0,
                    :vel_patrulla => 3, :frec_patrulla => 1,
                    :vel_persecucion => 5, :frec_persecucion => 5, :huye => false },
    # Se aleja de vos al verte (hay que acorralarlo).
    :huidizo   => { :alerta => 4, :escape => 7, :prob_mover => 45,
                    :vel_patrulla => 3, :frec_patrulla => 3,
                    :vel_persecucion => 4, :frec_persecucion => 5, :huye => true },
  }

  #----------------------------------------------------------------------------
  # POOLS CON NOMBRE (reutilizables en cualquier mapa con [pool_salvaje: nombre])
  #   Cada entrada: ID de tropa, o "ID:peso" (más peso = sale más seguido).
  #----------------------------------------------------------------------------
  POOLS = {
    "bosque" => [31, 32, 33],
    "cueva"  => ["40:5", "41:3", "42:1"],
  }
end

#==============================================================================
# ■ Game_Temp: Referencia del evento en combate
#==============================================================================
class Game_Temp
  attr_accessor :evento_combate_actual
end

#==============================================================================
# ■ Game_System: Memoria de Respawn por Días
#   Guarda [día_de_derrota, días_de_espera] por cada [mapa, evento].
#   (las partidas viejas guardaban solo el día: se siguen entendiendo)
#==============================================================================
class Game_System
  def memoria_roaming_derrotas
    @memoria_roaming_derrotas ||= {}
    @memoria_roaming_derrotas
  end

  def registrar_derrota_roaming(map_id, event_id, dias = nil)
    dias = RoamingConfig::DIAS_RESPAWN if dias.nil?
    return if dias <= 0
    dia_actual = respond_to?(:dias_totales) ? dias_totales.to_i : 1
    memoria_roaming_derrotas[[map_id, event_id]] = [dia_actual, dias]
    RoamingSystem.log("registrar_derrota_roaming: mapa=#{map_id} evento=#{event_id} " +
                      "día=#{dia_actual} espera=#{dias}")
  end

  def roaming_en_espera?(map_id, event_id)
    reg = memoria_roaming_derrotas[[map_id, event_id]]
    return false unless reg
    if reg.is_a?(Array)
      dia_derrota, dias = reg
    else
      dia_derrota = reg
      dias = RoamingConfig::DIAS_RESPAWN
    end
    return false if dias <= 0

    hoy = respond_to?(:dias_totales) ? dias_totales.to_i : 1
    if (hoy - dia_derrota) >= dias
      memoria_roaming_derrotas.delete([map_id, event_id])
      return false
    end
    true
  end
end

#==============================================================================
# ■ RoamingSystem: Lógica de Pools, Etiquetas y Resolución Segura de Evento
#==============================================================================
module RoamingSystem
  @avisados = {}

  def self.resolver_evento(target)
    if target.is_a?(Game_Event)
      return target
    elsif target.is_a?(Game_Interpreter)
      return target.get_character(0)
    elsif $game_map && $game_map.interpreter
      return $game_map.interpreter.get_character(0)
    end
    nil
  end

  # Texto de la casilla "Nota" del mapa actual.
  # (VX Ace guarda el mapa en @map de Game_Map; $data_map no existe de fábrica.)
  def self.nota_mapa
    return "" unless $game_map
    mapa = $game_map.instance_variable_get(:@map)
    return mapa.note.to_s if mapa && mapa.respond_to?(:note)
    if defined?($data_map) && $data_map && $data_map.respond_to?(:note)
      return $data_map.note.to_s
    end
    ""
  end

  #--------------------------------------------------------------------------
  # Pools: "31, 32:3, bosque" -> array de IDs (los pesos repiten el ID)
  #--------------------------------------------------------------------------
  def self.parsear_pool(texto, prof = 0)
    ids = []
    return ids if prof > 3   # evita pools que se nombran a sí mismas
    texto.to_s.split(",").each do |tok|
      tok = tok.strip
      next if tok.empty?
      if tok =~ /\A(\d+)(?::(\d+))?\z/
        id   = $1.to_i
        peso = $2 ? [$2.to_i, 1].max : 1
        peso = [peso, 20].min
        ids.concat([id] * peso) if id > 0
      else
        nombre = tok.downcase
        RoamingConfig::POOLS.each do |clave, lista|
          next unless clave.to_s.downcase == nombre
          lista.each { |e| ids.concat(parsear_pool(e.to_s, prof + 1)) }
        end
      end
    end
    ids
  end

  def self.obtener_pool_mapa
    return [] unless $game_map
    if nota_mapa =~ /\[(?:pool_salvaje|pool_monstruos):\s*([^\]]+)\]/i
      return parsear_pool($1)
    end
    []
  end

  def self.obtener_pool_evento(event)
    return nil unless event && event.respond_to?(:texto_notas_evento)
    if event.texto_notas_evento =~ /\[pool:\s*([^\]]+)\]/i
      pool = parsear_pool($1)
      return pool unless pool.empty?
    end
    nil
  end

  def self.elegir_tropa(event)
    [obtener_pool_evento(event), obtener_pool_mapa].each do |pool|
      next if pool.nil? || pool.empty?
      validas = pool.select { |id| $data_troops[id] }
      return validas[rand(validas.size)] unless validas.empty?
    end
    avisar_sin_pool
    RoamingConfig::TROPA_DEFAULT
  end

  # En modo prueba avisa (una vez por mapa) que se está usando la tropa de respaldo.
  def self.avisar_sin_pool
    return unless RoamingConfig::AVISAR_ERRORES && $TEST && $game_map
    id = $game_map.map_id
    return if @avisados[id]
    @avisados[id] = true
    msgbox("ROAMING: el mapa #{id} no tiene un [pool_salvaje: ...] válido en su " +
           "nota (o esas tropas no existen). Se usa la tropa #{RoamingConfig::TROPA_DEFAULT}.")
  end

  #--------------------------------------------------------------------------
  # Etiquetas con prioridad evento > mapa > configuración
  #--------------------------------------------------------------------------
  def self.textos(event)
    [event ? event.texto_notas_evento : "", nota_mapa]
  end

  # Días de respawn: [respawn: 3] (días) o [respawn: 1m] (meses de 15 días).
  def self.dias_respawn(event = nil)
    textos(event).each do |txt|
      if txt =~ /\[(?:respawn|roaming_respawn):\s*(\d+)\s*([^\]\s]*)\s*\]/i
        n = $1.to_i
        unidad = $2.to_s.downcase
        return(unidad =~ /\Am/ ? n * RoamingConfig::DIAS_POR_MES : n)
      end
    end
    RoamingConfig::DIAS_RESPAWN
  end

  def self.conducta_de(event)
    textos(event).each do |txt|
      if txt =~ /\[conducta:\s*([^\]\s]+)\s*\]/i
        c = $1.downcase.to_sym
        return c if RoamingConfig::CONDUCTAS.has_key?(c)
      end
    end
    RoamingConfig::CONDUCTA_DEFECTO
  end

  def self.radio_de(event)
    textos(event).each do |txt|
      return $1.to_i if txt =~ /\[radio:\s*(\d+)\s*\]/i
    end
    RoamingConfig::RADIO_PATRULLA
  end

  #--------------------------------------------------------------------------
  # Inicio del combate
  #--------------------------------------------------------------------------
  #--------------------------------------------------------------------------
  # Bloqueos: con el equipo caído (santuario), un mensaje en pantalla o un
  # evento en marcha, los roaming no atacan ni persiguen.
  #--------------------------------------------------------------------------
  @pausa_hasta = 0
  @pendiente   = nil   # combate roaming en curso: { :mapa, :evento, :frame }

  def self.pendiente
    @pendiente
  end

  def self.pausar(frames)
    @pausa_hasta = Graphics.frame_count + frames
  end

  def self.en_pausa?
    Graphics.frame_count < @pausa_hasta
  end

  # Para empezar un combate.
  def self.bloqueado_combate?
    return true if $game_party.all_dead?
    return true if $game_message.busy?
    en_pausa?
  end

  # Para la IA y el contacto (también se congelan mientras corre un evento).
  def self.bloqueado_ia?
    return true if bloqueado_combate?
    $game_map && $game_map.interpreter.running?
  end

  #--------------------------------------------------------------------------
  # Inicio del combate
  #--------------------------------------------------------------------------
  def self.iniciar_combate(target = nil)
    event = resolver_evento(target)
    return unless event

    return if event.respond_to?(:cooldown_huida) && event.cooldown_huida && event.cooldown_huida > 0
    return if $game_party.in_battle
    if bloqueado_combate?
      log("iniciar_combate BLOQUEADO (equipo caído / mensaje / pausa): evento=#{event.id}")
      return
    end

    tropa_id = elegir_tropa(event)
    return unless $data_troops[tropa_id]

    log("iniciar_combate: mapa=#{$game_map.map_id} evento=#{event.id} tropa=#{tropa_id}")
    $game_temp.evento_combate_actual = event
    @pendiente = { :mapa => $game_map.map_id, :evento => event.id,
                   :frame => Graphics.frame_count }
    BattleManager.setup(tropa_id, true, RoamingConfig::PUEDE_PERDER)
    SceneManager.call(Scene_Battle)
  end

  #--------------------------------------------------------------------------
  # Fin del combate: resultado 0 = victoria/captura, 1 = huida, 2 = derrota.
  # Lo llaman BattleManager.battle_end y, de respaldo, revisar_pendiente.
  #--------------------------------------------------------------------------
  def self.fin_combate(result, origen = "battle_end")
    pend = @pendiente
    ev = $game_temp ? $game_temp.evento_combate_actual : nil
    if ev.nil? && pend && $game_map && pend[:mapa] == $game_map.map_id
      ev = $game_map.events[pend[:evento]]
    end
    return unless ev || pend          # no era un combate roaming
    @pendiente = nil
    $game_temp.evento_combate_actual = nil if $game_temp
    log("fin_combate (#{origen}): resultado=#{result} evento=#{ev ? ev.id : 'nil'}")

    pausar(RoamingConfig::GRACIA_TRAS_DERROTA) if result == 2
    return unless ev
    # Si ya estás en otro mapa (te llevaron al santuario), no se toca el evento.
    mapa_ev = ev.instance_variable_get(:@map_id)
    return if mapa_ev && $game_map && mapa_ev != $game_map.map_id

    if result == 0 # Victoria / Captura
      # Guarda la derrota ligada al día del calendario, con el respawn del
      # mapa o del evento ([respawn: N]).
      dias = dias_respawn(ev)
      if $game_system && $game_map
        $game_system.registrar_derrota_roaming($game_map.map_id, ev.id, dias)
        ev.roaming_espera = true if ev.respond_to?(:roaming_espera=) && dias > 0
      end
      log("  respawn=#{dias} día(s), día actual=#{dia_log}")
      ev.erase
    elsif result == 1 # Huida
      ev.aplicar_aturdimiento_huida if ev.respond_to?(:aplicar_aturdimiento_huida)
    end
  end

  # Respaldo: si el combate terminó y nadie avisó (otro módulo reemplazó
  # BattleManager.battle_end), se deduce el resultado al volver al mapa.
  def self.revisar_pendiente
    pend = @pendiente
    return unless pend
    return if $game_party.in_battle
    return if Graphics.frame_count - pend[:frame] < 10
    return unless SceneManager.scene_is?(Scene_Map)
    resultado = if $game_party.all_dead?   then 2
                elsif $game_troop.all_dead? then 0
                else 1
                end
    fin_combate(resultado, "respaldo al volver al mapa")
  end

  # Día del calendario (solo para el log).
  def self.dia_log
    if $game_system && $game_system.respond_to?(:dias_totales)
      $game_system.dias_totales.to_s
    else
      "?"
    end
  end

  # Diagnóstico: escribe en Roaming_debug.txt si RoamingConfig::LOG_DEBUG.
  def self.log(msg)
    return unless RoamingConfig::LOG_DEBUG
    File.open("Roaming_debug.txt", "a") { |f| f.puts("[día #{dia_log}] #{msg}") }
  rescue
    nil
  end
end

#==============================================================================
# ■ Game_Event: IA de Patrulla, Detección y Respawn
#==============================================================================
class Game_Event < Game_Character
  attr_accessor :cooldown_huida
  attr_accessor :estado_roaming
  attr_accessor :roaming_espera   # true mientras espera para reaparecer

  alias roaming_setup_page_settings setup_page_settings
  def setup_page_settings
    roaming_setup_page_settings
    @cooldown_huida = 0
    @estado_roaming = :patrulla
    @roaming_activo = tag_roaming?
    if @roaming_activo
      RoamingSystem.log("setup: mapa #{$game_map.map_id} evento #{self.id} -> registro=" +
                        "#{$game_system.memoria_roaming_derrotas[[$game_map.map_id, self.id]].inspect} " +
                        "día=#{RoamingSystem.dia_log}")
    end

    # Comprobación de Respawn por Días al cargar el mapa
    if @roaming_activo && $game_system && $game_system.roaming_en_espera?($game_map.map_id, self.id)
      @roaming_espera = true
      RoamingSystem.log("mapa #{$game_map.map_id}: evento #{self.id} en espera de respawn")
      erase
      return
    end

    if @roaming_activo
      @home_x         = @event.x
      @home_y         = @event.y
      @conducta       = RoamingSystem.conducta_de(self)
      @radio_patrulla = RoamingSystem.radio_de(self)
      c = datos_conducta
      @move_speed     = c[:vel_patrulla]
      @move_frequency = c[:frec_patrulla]
    end
  end

  # Al borrarse (derrota/captura/espera) deja de ser un roaming activo.
  alias roaming_erase erase
  def erase
    @roaming_activo = false
    roaming_erase
  end

  def texto_notas_evento
    txt = @event ? @event.name.to_s : ""
    if @page && @page.list
      @page.list.each do |cmd|
        txt += " " + cmd.parameters[0].to_s if cmd.code == 108 || cmd.code == 408
      end
    end
    txt
  end

  def tag_roaming?
    texto_notas_evento =~ /\[(?:roaming|salvaje)\]/i ? true : false
  end

  def datos_conducta
    RoamingConfig::CONDUCTAS[@conducta] || RoamingConfig::CONDUCTAS[:normal]
  end

  def distancia_al_jugador
    dx = (@x - $game_player.x).abs
    dy = (@y - $game_player.y).abs
    [dx, dy].max
  end

  def distancia_a_origen
    return 0 unless @home_x
    [(@x - @home_x).abs, (@y - @home_y).abs].max
  end

  alias roaming_update_self_movement update_self_movement
  def update_self_movement
    # Solo actúa si está vivo: un evento borrado no debe tener IA (monstruo fantasma).
    if @roaming_activo && !@erased && @page
      actualizar_ia_roaming
      return
    end
    roaming_update_self_movement
  end

  def actualizar_ia_roaming
    return if @stop_count < stop_count_threshold
    return if RoamingSystem.bloqueado_ia?   # equipo caído / mensaje / evento

    if @cooldown_huida && @cooldown_huida > 0
      move_random if rand(100) < 30
      return
    end

    c    = datos_conducta
    dist = distancia_al_jugador

    case @estado_roaming
    when :patrulla
      if dist <= c[:alerta]
        entrar_en_alerta
      else
        patrullar(c)
      end

    when :persecucion
      if dist > c[:escape] || fuera_de_zona?
        calmarse_a_patrulla
      elsif c[:huye]
        move_away_from_player
      else
        move_toward_player
      end
    end
  end

  # Patrulla: se mueve al azar sin alejarse más del radio de su origen.
  def patrullar(c)
    if @radio_patrulla && @radio_patrulla > 0 && distancia_a_origen > @radio_patrulla
      mover_hacia(@home_x, @home_y)
    elsif c[:prob_mover] > 0 && rand(100) < c[:prob_mover]
      move_random
    end
  end

  # Persiguiendo se rinde si se aleja demasiado de su zona.
  def fuera_de_zona?
    return false unless @radio_patrulla && @radio_patrulla > 0
    distancia_a_origen > @radio_patrulla + RoamingConfig::RADIO_PERSECUCION_EXTRA
  end

  # Un paso hacia unas coordenadas del mapa.
  def mover_hacia(xd, yd)
    sx = distance_x_from(xd)
    sy = distance_y_from(yd)
    if sx.abs > sy.abs
      move_straight(sx > 0 ? 4 : 6)
      move_straight(sy > 0 ? 8 : 2) if !@move_succeed && sy != 0
    elsif sy != 0
      move_straight(sy > 0 ? 8 : 2)
      move_straight(sx > 0 ? 4 : 6) if !@move_succeed && sx != 0
    end
  end

  def entrar_en_alerta
    c = datos_conducta
    @estado_roaming = :persecucion
    @move_speed     = c[:vel_persecucion]
    @move_frequency = c[:frec_persecucion]

    @balloon_id = RoamingConfig::BALLOON_ALERTA
    RPG::SE.new(RoamingConfig::SE_ALERTA, RoamingConfig::VOLUMEN_SE, RoamingConfig::PITCH_SE).play rescue nil
  end

  def calmarse_a_patrulla
    c = datos_conducta
    @estado_roaming = :patrulla
    @move_speed     = c[:vel_patrulla]
    @move_frequency = c[:frec_patrulla]
  end

  alias roaming_update update
  def update
    if @cooldown_huida && @cooldown_huida > 0
      @cooldown_huida -= 1
      @opacity = (@cooldown_huida % 8 < 4) ? 120 : 255
      @opacity = 255 if @cooldown_huida == 0
    end
    revisar_reaparicion
    roaming_update
  end

  # Cada segundo revisa su estado de respawn:
  #  - si todavía debe esperar y algo lo reapareció, lo vuelve a borrar;
  #  - si ya pasaron los días, vuelve a su punto de origen (aunque el jugador
  #    no haya salido del mapa).
  def revisar_reaparicion
    return unless @roaming_espera || @roaming_activo
    @roaming_tick = (@roaming_tick || 0) + 1
    return if @roaming_tick < 60
    @roaming_tick = 0
    esperando = $game_system.roaming_en_espera?($game_map.map_id, self.id)
    if esperando
      if !@erased
        RoamingSystem.log("evento #{self.id}: debía esperar y estaba visible; se borra de nuevo")
        @roaming_espera = true
        erase
      end
      return
    end
    return unless @roaming_espera
    # No aparece encima del jugador: espera a que se aleje.
    return if (@event.x - $game_player.x).abs <= RoamingConfig::DISTANCIA_ALERTA &&
              (@event.y - $game_player.y).abs <= RoamingConfig::DISTANCIA_ALERTA
    RoamingSystem.log("evento #{self.id}: reaparece en su origen")
    @roaming_espera = false
    @erased = false
    moveto(@event.x, @event.y)
    refresh
  end

  def aplicar_aturdimiento_huida
    @cooldown_huida = RoamingConfig::FRAMES_TREGUA_HUIDA
    calmarse_a_patrulla

    if @x == $game_player.x && @y == $game_player.y
      move_straight(10 - $game_player.direction) rescue nil
    end
    2.times { move_away_from_character($game_player) rescue nil }
  end

  alias roaming_check_event_trigger_touch check_event_trigger_touch
  def check_event_trigger_touch(x, y)
    return if @cooldown_huida && @cooldown_huida > 0
    return if @roaming_activo && RoamingSystem.bloqueado_ia?
    roaming_check_event_trigger_touch(x, y)
  end
end

#==============================================================================
# ■ BattleManager: Registro de Derrota por Días o Huida
#==============================================================================
class << BattleManager
  unless method_defined?(:roaming_sys_battle_end)
    alias roaming_sys_battle_end battle_end
  end
  def battle_end(result)
    roaming_sys_battle_end(result)
    RoamingSystem.fin_combate(result, "battle_end")
  end
end

#==============================================================================
# ■ Game_Map: respaldo del fin de combate (no depende de otros módulos)
#==============================================================================
class Game_Map
  alias roaming_gm_update update
  def update(main = false)
    roaming_gm_update(main)
    RoamingSystem.revisar_pendiente if RoamingSystem.pendiente
  end
end
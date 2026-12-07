#==============================================================================
# ■ 37_MODULO_PASILLOS_DINAMICOS (v3.0 - Level Design Modular & Luces HD)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# REGISTRO DE CAMBIOS (v3.0):
# - Separación limpia en 3 roles dedicados: [slot_antorcha], [slot_cadaver]
#   y [slot_sombra]. Fin de fogatas en el piso y esqueletos repetitivos.
# - Pebeteros de hierro gótico (!Other2): arden con fuego animado y quedan
#   en cenizas al consumirse (o pueden aparecer ya apagados).
# - Integración 100% nativa con la iluminación v16.1 (el pebetero emite luz).
# - Cadáveres variados usando toda la plantilla de caídos de Damage1.
# - Fix de huida de sombra integrado (retroceso + 3 seg de tregua visual).
#==============================================================================

module PasillosConfig
  # --- PROBABILIDADES DE APARICIÓN EN PASILLO (%) ---
  CHANCE_PEBETERO_SPAWN     = 50  # 50% de que haya un pebetero en ese punto de la pared
  CHANCE_PEBETERO_ENCENDIDO = 70  # 70% prendido (da luz) / 30% apagado (cenizas)
  
  CHANCE_CADAVER_SPAWN      = 35  # 35% de que haya un caído en esa esquina
  CHANCE_SOMBRA_SPAWN       = 30  # 30% de que aceche una sombra en ese tramo

  # --- TRAMPAS POR REGIÓN 5 ---
  REGION_TRAMPA             = 5   
  CHANCE_BASE_TRAMPA        = 15  
  TRAMPA_DANO_PV_PCT        = 10  
  TRAMPA_DRENAJE_LUZ        = 8   
  SE_TRAMPA_GOLPE           = "Blow1"
  SE_TRAMPA_ESQUIVA         = "Flash2"

  # --- GRÁFICOS Y CONSTANTES ---
  CHARSET_PEBETERO          = "!Other2"
  INDEX_PEBETERO            = 7   # Columna superior derecha de !Other2
  DIR_PEBETERO_PRENDIDO     = 6   # Fuego ámbar ardiendo
  DIR_PEBETERO_APAGADO      = 8   # Copa vacía con cenizas frías

  CHARSET_CADAVERES         = "Damage1"
  CHARSET_SOMBRA            = ["Monster1", 0]

  FRAMES_TREGUA_HUIDA       = 180 # 3 segundos de tregua tras huir de la sombra
end

#==============================================================================
# ■ Parche de Usabilidad para el Aceite de Mazmorra
#==============================================================================
class Game_BattlerBase
  alias pasillos_v30_item_conditions_met? item_conditions_met?
  def item_conditions_met?(item)
    if item.is_a?(RPG::Item) && item.note =~ /\[aceite:\s*(\d+)\]/i
      return false unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
      return false if defined?(CandilInquisidor) && CandilInquisidor.combustible >= 100
      return true
    end
    pasillos_v30_item_conditions_met?(item)
  end

  alias pasillos_v30_usable? usable?
  def usable?(item)
    if item.is_a?(RPG::Item) && item.note =~ /\[aceite:\s*(\d+)\]/i
      return false unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
      return false if defined?(CandilInquisidor) && CandilInquisidor.combustible >= 100
      return true
    end
    pasillos_v30_usable?(item)
  end
end

class Game_Battler < Game_BattlerBase
  alias pasillos_v30_item_test item_test
  def item_test(user, item)
    if item.is_a?(RPG::Item) && item.note =~ /\[aceite:\s*(\d+)\]/i
      return true if defined?(CandilInquisidor) && CandilInquisidor.combustible < 100
    end
    pasillos_v30_item_test(user, item)
  end
end

class Game_Party < Game_Unit
  alias pasillos_v30_consume_item consume_item
  def consume_item(item)
    pasillos_v30_consume_item(item)
    if item.is_a?(RPG::Item) && item.note =~ /\[aceite:\s*(\d+)\]/i
      cant = $1.to_i
      if defined?(CandilInquisidor)
        CandilInquisidor.dar_combustible(cant)
        $game_message.add(sprintf("¡Viertes el aceite en el candil! (+%d%% Luz)", cant))
      end
    end
  end
end

#==============================================================================
# ■ Trampas de Suelo por Región
#==============================================================================
class Game_Player < Game_Character
  alias pasillos_v30_move_straight move_straight
  def move_straight(d, turn_ok = true)
    pasillos_v30_move_straight(d, turn_ok)
    comprobar_trampa_region if @move_succeed
  end

  def comprobar_trampa_region
    return unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
    hallway = DungeonManager.current_hallway
    return unless hallway
    return if hallway.instance_variable_get(:@trampa_desarmada)

    if $game_map.region_id(@x, @y) == PasillosConfig::REGION_TRAMPA
      fase = defined?(CandilInquisidor) ? CandilInquisidor.fase_luz : :tenue

      mod_luz = case fase
                when :radiante  then -7
                when :tenue     then  0
                when :penumbra  then 10
                when :oscuridad then 20
                else 0 end

      chance_final = [[PasillosConfig::CHANCE_BASE_TRAMPA + mod_luz, 8].max, 50].min

      if rand(100) < chance_final
        hallway.instance_variable_set(:@trampa_desarmada, true)
        ejecutar_trampa_region(fase)
      end
    end
  end

  def ejecutar_trampa_region(fase)
    lider = $game_party.battle_members.first
    return unless lider

    mod_esquiva_luz = case fase
                      when :radiante  then  15
                      when :tenue     then   0
                      when :penumbra  then -10
                      when :oscuridad then -25
                      else 0 end

    prob_esquiva = [[(lider.agi * 1.5).round + 25 + mod_esquiva_luz, 10].max, 85].min
    esquivado = rand(100) < prob_esquiva

    if esquivado
      RPG::SE.new(PasillosConfig::SE_TRAMPA_ESQUIVA, 85, 120).play rescue nil
      $game_map.screen.start_flash(Color.new(255, 255, 255, 140), 10)
      lider.tp = [lider.tp + 10, 100].min if lider.respond_to?(:tp)
    else
      RPG::SE.new(PasillosConfig::SE_TRAMPA_GOLPE, 85, 80).play rescue nil
      $game_party.all_members.each do |actor|
        dano = [(actor.mhp * (PasillosConfig::TRAMPA_DANO_PV_PCT / 100.0)).round, 1].max
        actor.hp = [actor.hp - dano, 1].max
      end
      if defined?(CandilInquisidor)
        CandilInquisidor.combustible -= PasillosConfig::TRAMPA_DRENAJE_LUZ
      end
      $game_message.add("¡Cuchillas ocultas emergen del suelo!")
      $game_message.add(sprintf("El grupo sufre heridas y el viento debilita tu candil (-%d%% Luz).", PasillosConfig::TRAMPA_DRENAJE_LUZ))
    end
  end
end

#==============================================================================
# ■ Persistencia en DungeonHallway
#==============================================================================
class DungeonHallway
  attr_accessor :memoria_antorchas
  attr_accessor :memoria_cadaveres
  attr_accessor :memoria_sombras

  alias pasillos_v30_init initialize
  def initialize(*args)
    pasillos_v30_init(*args)
    @memoria_antorchas = {}
    @memoria_cadaveres = {}
    @memoria_sombras   = {}
    @trampa_desarmada  = false
  end
end

#==============================================================================
# ■ Game_Event (Pebeteros de Hierro, Cadáveres y Sombras)
#==============================================================================
class Game_Event < Game_Character
  attr_accessor :rol_pasillo
  attr_accessor :cooldown_huida

  alias pasillos_v30_setup_page_settings setup_page_settings
  def setup_page_settings
    pasillos_v30_setup_page_settings
    @cooldown_huida = 0
    configurar_evento_modular_pasillo
  end

  # Detección limpia de etiquetas individuales
  def tag_slot_antorcha?; dungeon_event_text =~ /\[(?:slot_antorcha|antorcha_pasillo)\]/i; end
  def tag_slot_cadaver?;  dungeon_event_text =~ /\[(?:slot_cadaver|cadaver_pasillo)\]/i;   end
  def tag_slot_sombra?;   dungeon_event_text =~ /\[(?:slot_sombra|sombra_pasillo)\]/i;     end

  def configurar_evento_modular_pasillo
    return unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
    hallway = DungeonManager.current_hallway
    return unless hallway

    if tag_slot_antorcha?
      aplicar_pebetero(hallway)
    elsif tag_slot_cadaver?
      aplicar_cadaver(hallway)
    elsif tag_slot_sombra?
      aplicar_sombra(hallway)
    end
  end

  # --- 1. PEBETERO DE HIERRO GÓTICO ---
  def aplicar_pebetero(hallway)
    @rol_pasillo = :antorcha

    if hallway.memoria_antorchas[self.id].nil?
      # Tirada de 50% de spawn
      spawnea = rand(100) < PasillosConfig::CHANCE_PEBETERO_SPAWN
      encendido = spawnea ? (rand(100) < PasillosConfig::CHANCE_PEBETERO_ENCENDIDO) : false
      hallway.memoria_antorchas[self.id] = { :spawnea => spawnea, :encendido => encendido }
    end

    datos = hallway.memoria_antorchas[self.id]
    unless datos[:spawnea]
      erase
      return
    end

    set_graphic(PasillosConfig::CHARSET_PEBETERO, PasillosConfig::INDEX_PEBETERO)
    @priority_type = 1 # Bloquea el paso (mismo nivel de personaje)
    @through = false
    @direction_fix = true

    if datos[:encendido]
      @direction = PasillosConfig::DIR_PEBETERO_PRENDIDO
      @step_anime = true
    else
      @direction = PasillosConfig::DIR_PEBETERO_APAGADO
      @step_anime = false
    end
  end

  # --- 2. CADÁVER PROFANADO ---
  def aplicar_cadaver(hallway)
    @rol_pasillo = :cadaver

    if hallway.memoria_cadaveres[self.id].nil?
      spawnea = rand(100) < PasillosConfig::CHANCE_CADAVER_SPAWN
      idx = rand(8)              # 8 personajes caídos diferentes
      dirs = [2, 4, 6, 8]
      dir = dirs[rand(4)]        # Postura aleatoria
      hallway.memoria_cadaveres[self.id] = { :spawnea => spawnea, :index => idx, :dir => dir, :saqueado => false }
    end

    datos = hallway.memoria_cadaveres[self.id]
    unless datos[:spawnea]
      erase
      return
    end

    set_graphic(PasillosConfig::CHARSET_CADAVERES, datos[:index])
    @direction = datos[:dir]
    @direction_fix = true
    @priority_type = 1 # Inspeccionable con Botón de Acción
    @trigger = 0
    @move_type = 0
  end

  # --- 3. SOMBRA ACECHANTE ---
  def aplicar_sombra(hallway)
    @rol_pasillo = :sombra

    if hallway.memoria_sombras[self.id].nil?
      spawnea = rand(100) < PasillosConfig::CHANCE_SOMBRA_SPAWN
      hallway.memoria_sombras[self.id] = { :spawnea => spawnea, :derrotada => false }
    end

    datos = hallway.memoria_sombras[self.id]
    if !datos[:spawnea] || datos[:derrotada]
      erase
      return
    end

    cfg = PasillosConfig::CHARSET_SOMBRA
    set_graphic(cfg[0], cfg[1])
    @trigger = 2        # Ataca por contacto de evento
    @priority_type = 1
    @move_type = 2      # Se mueve hacia el jugador
    @move_speed = 3.6
    @move_frequency = 5
  end

  # Enlace dinámico con el motor de iluminación v16.1:
  # El pebetero encendido ilumina la escena automáticamente sin tags manuales
  alias pasillos_v30_datos_luz datos_luz_comentario rescue nil
  def datos_luz_comentario
    if @rol_pasillo == :antorcha
      hallway = defined?(DungeonManager) ? DungeonManager.current_hallway : nil
      if hallway && hallway.memoria_antorchas[self.id] && hallway.memoria_antorchas[self.id][:encendido]
        return [105, :fuego, :llama]
      end
      return [0, :fuego, :llama]
    end
    pasillos_v30_datos_luz ? pasillos_v30_datos_luz : [0, :fuego, :llama]
  end

  # Gestión de tregua visual de la sombra
  alias pasillos_v30_update update
  def update
    if @cooldown_huida && @cooldown_huida > 0
      @cooldown_huida -= 1
      @opacity = (@cooldown_huida % 8 < 4) ? 130 : 255
      @opacity = 255 if @cooldown_huida == 0
    end
    pasillos_v30_update
  end

  alias pasillos_v30_move_toward_player move_toward_player
  def move_toward_player
    return if @cooldown_huida && @cooldown_huida > 0
    pasillos_v30_move_toward_player
  end

  alias pasillos_v30_start start
  def start
    if @rol_pasillo
      ejecutar_interaccion_rol
      return
    end
    pasillos_v30_start
  end

  def ejecutar_interaccion_rol
    hallway = DungeonManager.current_hallway
    return unless hallway

    case @rol_pasillo
    when :antorcha
      datos = hallway.memoria_antorchas[self.id]
      return unless datos

      if !datos[:encendido]
        $game_message.add("Las brasas del pebetero están totalmente extintas.")
        return
      end

      # Consumir el pebetero
      datos[:encendido] = false
      @direction = PasillosConfig::DIR_PEBETERO_APAGADO
      @step_anime = false

      # Apagar su luz en el mapa
      @datos_luz_cache = [0, :fuego, :llama]
      $game_map.need_refresh = true if $game_map

      recarga = defined?(CandilConfig::RECARGA_ANTORCHA_PARED) ? CandilConfig::RECARGA_ANTORCHA_PARED : 20
      if defined?(CandilInquisidor)
        CandilInquisidor.dar_combustible(recarga)
        $game_message.add("Tomas las últimas llamas del pebetero para tu candil.")
        $game_message.add(sprintf("Recuperas +%d%% de combustible de luz.", recarga))
      end

    when :cadaver
      datos = hallway.memoria_cadaveres[self.id]
      return unless datos

      if datos[:saqueado]
        $game_message.add("Solo quedan vestiduras desgarradas. El cuerpo ya fue despojado.")
        return
      end

      datos[:saqueado] = true
      procesar_ruleta_cadaver if respond_to?(:procesar_ruleta_cadaver)

    when :sombra
      datos = hallway.memoria_sombras[self.id]
      return if !datos || datos[:derrotada]
      return if @cooldown_huida && @cooldown_huida > 0

      RPG::SE.new("Monster3", 80, 90).play rescue nil
      $game_message.add("¡Una sombra espectral emerge de las tinieblas!")

      tropas = defined?(CandilConfig::TROPAS_CADAVER) ? CandilConfig::TROPAS_CADAVER : [1]
      tropa_id = tropas.empty? ? 1 : tropas.sample
      BattleManager.setup(tropa_id, true, false)

      $game_temp.evento_combate_actual = self
      SceneManager.call(Scene_Battle)
    end
  end

  def aplicar_aturdimiento_huida
    @cooldown_huida = PasillosConfig::FRAMES_TREGUA_HUIDA
    if @x == $game_player.x && @y == $game_player.y
      move_straight(10 - $game_player.direction) rescue nil
    end
    2.times { move_away_from_character($game_player) }
  end
end

#==============================================================================
# ■ BattleManager: Victoria o Huida contra la Sombra
#==============================================================================
class << BattleManager
  alias pasillo_modular_battle_end battle_end rescue nil
  def battle_end(result)
    pasillo_modular_battle_end(result) if respond_to?(:pasillo_modular_battle_end)
    if $game_temp && $game_temp.evento_combate_actual
      ev = $game_temp.evento_combate_actual
      $game_temp.evento_combate_actual = nil
      if result == 0 # Victoria
        hallway = defined?(DungeonManager) ? DungeonManager.current_hallway : nil
        if hallway && hallway.memoria_sombras[ev.id]
          hallway.memoria_sombras[ev.id][:derrotada] = true
        end
        ev.erase
      elsif result == 1 # Huida
        ev.aplicar_aturdimiento_huida
      end
    end
  end
end
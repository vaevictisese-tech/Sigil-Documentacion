#==============================================================================
# ■ 38_MODULO_EL_EJECUTOR (v4.2 - Escalado por Estrato & Ritmo de Luz)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# REGISTRO DE MEJORAS (v4.2):
# - Escalado por Estratos: 120 pasos (I), 180 pasos (II) y 240 pasos (III).
# - Ritmo de la Luz:
#     * Luz >= 75%: cada 3 pasos reales descuenta 1 en el contador.
#     * Luz 1% a 74%: cada paso descuenta 1.
#     * Luz 0%: cada paso descuenta 4 (caída en picada).
# - Contador unificado: las recompensas (+50, +100, +150, +250) suman directo
#   al mismo número en pantalla para verificarlo en tiempo real.
# - Zonas seguras congelan el contador sin restar pasos.
#==============================================================================

module EjecutorConfig
  # --- CONTADOR EN PANTALLA (Para testear) ---
  MOSTRAR_CONTADOR_DEBUG = true    # Cambia a false cuando quieras ocultarlo

  # --- COORDENADAS POR DEFECTO EN SU SALA PROPIA ---
  MAPA_ID_SALA           = 36
  SPAWN_DEFECTO_X        = 9
  SPAWN_DEFECTO_Y        = 7

  # --- PASOS BASE SEGÚN EL ESTRATO (Tamaño de mazmorra) ---
  PASOS_BASE_ESTRATO = {
    1 => 120,   # Estrato I: 9 a 12 salas
    2 => 180,   # Estrato II: 13 a 16 salas
    3 => 240    # Estrato III: 17 a 21 salas
  }

  # --- RECOMPENSAS DE PASOS QUE SE SUMAN DIRECTO AL CONTADOR ---
  SUMA_VICTORIA_VERDUGO  = 250    # Pasos al vencer al Verdugo
  SUMA_HUIDA_VERDUGO     = 90     # Pasos al huir de su combate
  SUMA_COMBATE_SALA      = 50     # Pasos por cada combate común de sala ganado
  SUMA_ALTAR_USADO       = 100    # Pasos por consagrar un Altar
  SUMA_ELITE_DERROTADO   = 150    # Pasos por purgar a un Élite

  # --- GRÁFICO NATIVO DEL CABALLERO ---
  CHARSET_NOMBRE         = "$BigMonster1"
  DIRECCION_CABALLERO    = 4      # Dirección 4 = Fila 2 (Caballero de Armadura)

  # --- LUCES DEL SISTEMA DINÁMICO ---
  ID_LUZ_EJECUTOR        = 9999   
  RADIO_AURA_DORMIDO     = 55     # Aura violeta inerte
  TIPO_AURA_DORMIDO      = :magia 
  RADIO_LUZ_ACTIVO       = 120    # Fuego carmesí al acechar
  TIPO_LUZ_ACTIVO        = :rojo  

  # --- VELOCIDADES EQUILIBRADAS ---
  VEL_CON_LUZ            = 3.2    
  VEL_PENUMBRA           = 3.8    
  VEL_OSCURIDAD_TOTAL    = 4.4    # Misma velocidad que el jugador con Shift

  # --- SONIDOS Y COMBATE ---
  SE_DESPERTAR           = "Bell1"
  SE_PASO_PESADO         = "Monster1"
  TROPA_COMBATE_ID       = 53     
end

#==============================================================================
# ■ Game_Temp
#==============================================================================
class Game_Temp
  attr_accessor :combate_ejecutor
  attr_accessor :pedir_aviso_ejecutor
end

#==============================================================================
# ■ EjecutorManager (Controlador Unificado)
#==============================================================================
module EjecutorManager
  @pasos_restantes = 120
  @acumulador_luz_alta = 0
  @activo = false

  @ubicacion_fisica_id = nil
  @pos_x = EjecutorConfig::SPAWN_DEFECTO_X
  @pos_y = EjecutorConfig::SPAWN_DEFECTO_Y

  def self.pasos_restantes; @pasos_restantes ||= 120; end
  def self.pasos_restantes=(val); @pasos_restantes = [val, 0].max; end
  def self.activo?; @activo ||= false; end
  def self.activo=(val); @activo = val; end
  def self.ubicacion_fisica_id; @ubicacion_fisica_id; end
  def self.ubicacion_fisica_id=(val); @ubicacion_fisica_id = val; end
  def self.pos_x; @pos_x ||= EjecutorConfig::SPAWN_DEFECTO_X; end
  def self.pos_x=(val); @pos_x = val; end
  def self.pos_y; @pos_y ||= EjecutorConfig::SPAWN_DEFECTO_Y; end
  def self.pos_y=(val); @pos_y = val; end

  def self.pasos_base_actual
    tier = (defined?(DungeonManager) && DungeonManager.respond_to?(:nivel_actual)) ? DungeonManager.nivel_actual : 1
    EjecutorConfig::PASOS_BASE_ESTRATO[tier] || 120
  end

  def self.iniciar_nueva_expedicion
    @activo = false
    @acumulador_luz_alta = 0
    @pasos_restantes = pasos_base_actual
    @ubicacion_fisica_id = nil
    @pos_x = EjecutorConfig::SPAWN_DEFECTO_X
    @pos_y = EjecutorConfig::SPAWN_DEFECTO_Y
  end

  def self.dar_tregua(pasos)
    self.pasos_restantes += pasos
  end

  def self.reset_total(pasos_respiro)
    @activo = false
    @acumulador_luz_alta = 0
    self.pasos_restantes = pasos_base_actual + pasos_respiro
    if $game_map && $game_map.ejecutor_evento
      $game_map.ejecutor_evento.desactivar_completamente!
    end
  end

  def self.asegurar_guarida_inicial
    return if @ubicacion_fisica_id
    if defined?(DungeonManager) && DungeonManager.graph
      sala = DungeonManager.graph.rooms.find { |r| r.tipo == :ejecutor }
      if sala
        @ubicacion_fisica_id = "SALA_#{sala.id_str}"
      else
        @ubicacion_fisica_id = "SALA_DEFAULT_36"
      end
      @pos_x = EjecutorConfig::SPAWN_DEFECTO_X
      @pos_y = EjecutorConfig::SPAWN_DEFECTO_Y
    end
  end

  def self.clave_ubicacion_actual
    return nil unless defined?(DungeonManager)
    if DungeonManager.current_room
      "SALA_#{DungeonManager.current_room.id_str}"
    elsif DungeonManager.current_hallway
      h = DungeonManager.current_hallway
      ra = h.sala_oeste || h.sala_norte
      rb = h.sala_este  || h.sala_sur
      ka = ra ? ra.id_str : "A"
      kb = rb ? rb.id_str : "B"
      "PASILLO_#{ka}_#{kb}"
    else
      nil
    end
  end

  def self.zona_segura_actual?
    return false unless defined?(DungeonManager) && DungeonManager.current_room
    room = DungeonManager.current_room
    return true if (room.tipo == :elite || room.tipo == :boss) && !room.limpia
    return true if room.tipo == :altar && !room.altar_usado
    return true if room.tipo == :inicio
    false
  end

  def self.debe_estar_en_este_mapa?
    return false unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
    return false unless $game_map
    return false if zona_segura_actual?

    return true if @activo

    asegurar_guarida_inicial
    clave_actual = clave_ubicacion_actual
    return false unless clave_actual && @ubicacion_fisica_id
    clave_actual == @ubicacion_fisica_id
  end

  # --- CÁLCULO DE PASOS Y RITMO DE LUZ ---
  def self.acumular_paso
    return unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
    return if @activo
    return if zona_segura_actual?

    fase = defined?(CandilInquisidor) ? CandilInquisidor.fase_luz : :tenue

    case fase
    when :radiante
      # Con luz alta (>= 75%): cada 3 pasos resta solo 1
      @acumulador_luz_alta ||= 0
      @acumulador_luz_alta += 1
      if @acumulador_luz_alta >= 3
        @acumulador_luz_alta = 0
        self.pasos_restantes -= 1
      end

    when :tenue, :penumbra
      # Luz intermedia: 1 paso = 1 resta
      @acumulador_luz_alta = 0
      self.pasos_restantes -= 1

    when :oscuridad
      # Oscuridad total (0%): caída en picada (1 paso = 4 restas)
      @acumulador_luz_alta = 0
      self.pasos_restantes -= 4
    end

    if self.pasos_restantes <= 0
      self.pasos_restantes = 0
      despertar_verdugo!
    end
  end

  def self.despertar_verdugo!
    return if zona_segura_actual?
    @activo = true
    return unless $game_map

    evento = $game_map.ejecutor_evento
    if evento
      RPG::SE.new(EjecutorConfig::SE_DESPERTAR, 95, 60).play rescue nil
      $game_map.screen.start_shake(4, 4, 30)
      $game_temp.pedir_aviso_ejecutor = true

      if clave_ubicacion_actual == @ubicacion_fisica_id
        evento.despertar_en_sitio!
      else
        evento.aparecer_en_puerta_lejana!
      end
    end
  end

  def self.procesar_fin_combate(resultado)
    @activo = false
    @acumulador_luz_alta = 0
    
    @ubicacion_fisica_id = clave_ubicacion_actual
    @pos_x = $game_player.x
    @pos_y = $game_player.y

    if $game_map && $game_map.ejecutor_evento
      $game_map.ejecutor_evento.dormir_en_posicion!(@pos_x, @pos_y)
    end

    if resultado == 0
      self.pasos_restantes = pasos_base_actual + EjecutorConfig::SUMA_VICTORIA_VERDUGO
      $game_message.add("\\C[2]¡El Verdugo ha sido aplacado!\\C[0]")
      $game_message.add("Su armadura colapsa inerte en este suelo. Tienes un largo respiro.")
    elsif resultado == 1
      self.pasos_restantes = pasos_base_actual + EjecutorConfig::SUMA_HUIDA_VERDUGO
      $game_message.add("¡Lograste zafarte de sus cadenas!")
      $game_message.add("Ganas unos instantes de ventaja antes de que vuelva a rastrearte...")
    end
  end
end

# Recompensas automáticas
module DungeonManager
  class << self
    alias ejecutor_v42_limpiar_sala limpiar_sala rescue nil
    def limpiar_sala
      ejecutor_v42_limpiar_sala if respond_to?(:ejecutor_v42_limpiar_sala)
      EjecutorManager.dar_tregua(EjecutorConfig::SUMA_COMBATE_SALA)
    end

    alias ejecutor_v42_derrotar_elite derrotar_elite rescue nil
    def derrotar_elite
      ejecutor_v42_derrotar_elite if respond_to?(:ejecutor_v42_derrotar_elite)
      EjecutorManager.reset_total(EjecutorConfig::SUMA_ELITE_DERROTADO)
    end

    alias ejecutor_v42_iniciar_expedicion iniciar_expedicion rescue nil
    def iniciar_expedicion(nivel = 1)
      EjecutorManager.iniciar_nueva_expedicion
      ejecutor_v42_iniciar_expedicion(nivel) if respond_to?(:ejecutor_v42_iniciar_expedicion)
    end
  end
end

#==============================================================================
# ■ Sprite_EjecutorContador (Chip de Pasos Unificado)
#==============================================================================
class Sprite_EjecutorContador < Sprite
  def initialize(viewport = nil)
    super(viewport)
    self.z = 210
    @w = 160
    @h = 24
    self.x = 8
    self.y = 66
    self.bitmap = Bitmap.new(@w, @h)
    @last_text = ""
    @last_color = nil
  end

  def update
    super
    return unless EjecutorConfig::MOSTRAR_CONTADOR_DEBUG
    en_m = defined?(DungeonManager) && DungeonManager.en_mazmorra?
    self.visible = en_m
    return unless en_m

    refrescar_contador
  end

  def refrescar_contador
    restantes = EjecutorManager.pasos_restantes
    base = EjecutorManager.pasos_base_actual

    if EjecutorManager.activo?
      texto = "¡EN CACERÍA!"
      c_texto = Color.new(255, 60, 60)
    elsif EjecutorManager.zona_segura_actual?
      texto = "[ZONA SEGURA]"
      c_texto = Color.new(120, 200, 255)
    elsif restantes > base
      texto = sprintf("Tregua: %d pasos", restantes)
      c_texto = Color.new(130, 235, 140)
    else
      texto = sprintf("Acecho en: %d", restantes)
      c_texto = restantes <= 35 ? Color.new(255, 120, 60) : Color.new(245, 215, 90)
    end

    return if @last_text == texto && @last_color == c_texto
    @last_text = texto
    @last_color = c_texto

    self.bitmap.clear
    self.bitmap.fill_rect(0, 0, @w, @h, Color.new(10, 12, 16, 230))
    self.bitmap.fill_rect(0, 0, @w, 1, Color.new(45, 52, 64, 255))
    self.bitmap.fill_rect(0, @h - 1, @w, 1, Color.new(45, 52, 64, 255))
    self.bitmap.fill_rect(0, 0, 1, @h, Color.new(45, 52, 64, 255))
    self.bitmap.fill_rect(@w - 1, 0, 1, @h, Color.new(45, 52, 64, 255))

    self.bitmap.font.size      = 11
    self.bitmap.font.bold      = true
    self.bitmap.font.shadow    = true
    self.bitmap.font.outline   = true
    self.bitmap.font.out_color = Color.new(0, 0, 0, 255)
    self.bitmap.font.color     = c_texto
    self.bitmap.draw_text(0, 2, @w, 20, texto, 1)
  end

  def dispose
    self.bitmap.dispose if self.bitmap
    super
  end
end

#==============================================================================
# ■ Sprite_EjecutorAviso (Cartel Cinematográfico Nítido)
#==============================================================================
class Sprite_EjecutorAviso < Sprite
  def initialize(viewport = nil)
    super(viewport)
    self.z = 320
    self.bitmap = Bitmap.new(Graphics.width, 48)
    @timer = 0
    self.visible = false
  end

  def mostrar_aviso
    @timer = 150
    self.x = 0
    self.y = 96
    self.opacity = 0
    self.visible = true

    self.bitmap.clear
    w = Graphics.width
    h = 48

    self.bitmap.fill_rect(0, 0, w, h, Color.new(12, 14, 18, 240))
    self.bitmap.fill_rect(0, 0, w, 2, Color.new(205, 45, 55, 255))
    self.bitmap.fill_rect(0, h - 2, w, 2, Color.new(205, 45, 55, 255))

    self.bitmap.font.outline   = true
    self.bitmap.font.out_color = Color.new(0, 0, 0, 255)
    self.bitmap.font.shadow    = true

    self.bitmap.font.size  = 14
    self.bitmap.font.bold  = true
    self.bitmap.font.color = Color.new(255, 95, 95)
    self.bitmap.draw_text(0, 4, w, 20, "-- EL VERDUGO DEL CADALSO HA DESCENDIDO --", 1)

    self.bitmap.font.size  = 12
    self.bitmap.font.bold  = false
    self.bitmap.font.color = Color.new(230, 215, 195)
    self.bitmap.draw_text(0, 24, w, 18, "Un estruendo de hierro sacude las catacumbas... ¡Huye o enfréntalo!", 1)
  end

  def update
    super
    return unless visible
    if @timer > 120
      self.opacity = [self.opacity + 25, 255].min
    elsif @timer <= 30
      self.opacity = [self.opacity - 10, 0].max
      self.visible = false if self.opacity <= 0
    end
    @timer -= 1
  end

  def dispose
    self.bitmap.dispose if self.bitmap
    super
  end
end

#==============================================================================
# ■ Game_Ejecutor (Navegación Fluida)
#==============================================================================
class Game_Ejecutor < Game_Character
  attr_accessor :activo, :custom_tone

  def initialize
    super
    @activo = false
    @character_name = EjecutorConfig::CHARSET_NOMBRE
    @character_index = 0
    @direction = EjecutorConfig::DIRECCION_CABALLERO
    @direction_fix = true
    @walk_anime = false
    @step_anime = false
    @through = false
    @move_speed = EjecutorConfig::VEL_CON_LUZ
    @move_frequency = 5
    @timer_paso = 0
    @contador_traba = 0
    @delay_arranque = 0
    @custom_tone = Tone.new(-110, -110, -90, 90)
    desactivar_completamente!
  end

  def desactivar_completamente!
    @activo = false
    @transparent = true
    @through = false
    moveto(-10, -10)
  end

  def actualizar_presencia_en_sala!
    unless EjecutorManager.debe_estar_en_este_mapa?
      desactivar_completamente!
      sincronizar_luz
      return
    end

    if EjecutorManager.activo?
      aparecer_en_puerta_lejana!
      return
    end

    posicionar_dormido!(EjecutorManager.pos_x, EjecutorManager.pos_y)
  end

  def posicionar_dormido!(gx, gy)
    @activo = false
    @transparent = false
    @through = false
    @direction = EjecutorConfig::DIRECCION_CABALLERO
    @direction_fix = true
    @walk_anime = false
    @step_anime = false
    @custom_tone = Tone.new(-110, -110, -90, 90)
    moveto(gx, gy)
    sincronizar_luz
  end

  def despertar_en_sitio!
    @activo = true
    @step_anime = true
    @walk_anime = true
    @through = false
    @delay_arranque = 45
    @custom_tone = Tone.new(35, -15, -15, 0)
    sincronizar_luz
  end

  def aparecer_en_puerta_lejana!
    @activo = true
    @transparent = false
    @step_anime = true
    @walk_anime = true
    @direction = EjecutorConfig::DIRECCION_CABALLERO
    @direction_fix = true
    @through = false
    @delay_arranque = 45
    @custom_tone = Tone.new(35, -15, -15, 0)

    puertas = [[9, 2], [9, 12], [2, 7], [17, 7]]
    puertas.select! { |px, py| $game_map.passable?(px, py, 2) }
    puerta_lejana = puertas.max_by do |px, py|
      (px - $game_player.x).abs + (py - $game_player.y).abs
    end

    pos = puerta_lejana || [9, 2]
    moveto(pos[0], pos[1])
    sincronizar_luz
  end

  def dormir_en_posicion!(px, py)
    @activo = false
    @step_anime = false
    @walk_anime = false
    @through = false
    @custom_tone = Tone.new(-110, -110, -90, 90)
    moveto(px, py)
    sincronizar_luz
  end

  def sincronizar_luz(spriteset = nil)
    spriteset ||= (SceneManager.scene.instance_variable_get(:@spriteset) rescue nil)
    return unless spriteset && spriteset.respond_to?(:registrar_luz)

    if @transparent || !defined?(DungeonManager) || !DungeonManager.en_mazmorra?
      if spriteset.instance_variable_get(:@luces)
        luces = spriteset.instance_variable_get(:@luces)
        if luces[EjecutorConfig::ID_LUZ_EJECUTOR]
          luces[EjecutorConfig::ID_LUZ_EJECUTOR].dispose
          luces.delete(EjecutorConfig::ID_LUZ_EJECUTOR)
        end
      end
      return
    end

    if @activo
      spriteset.registrar_luz(EjecutorConfig::ID_LUZ_EJECUTOR, self,
                              EjecutorConfig::RADIO_LUZ_ACTIVO,
                              EjecutorConfig::TIPO_LUZ_ACTIVO, :llama)
    else
      spriteset.registrar_luz(EjecutorConfig::ID_LUZ_EJECUTOR, self,
                              EjecutorConfig::RADIO_AURA_DORMIDO,
                              EjecutorConfig::TIPO_AURA_DORMIDO, :pulso)
    end
  end

  def update
    super
    sincronizar_luz if Graphics.frame_count % 30 == 0

    return unless @activo

    if EjecutorManager.zona_segura_actual?
      desactivar_completamente!
      sincronizar_luz
      return
    end

    return if $game_message.busy?

    if @delay_arranque > 0
      @delay_arranque -= 1
      return
    end

    ajustar_velocidad_segun_luz
    
    @timer_paso += 1
    if @timer_paso >= 70
      @timer_paso = 0
      dist = (@x - $game_player.x).abs + (@y - $game_player.y).abs
      if dist <= 5
        RPG::SE.new(EjecutorConfig::SE_PASO_PESADO, 70, 75).play rescue nil
      end
    end

    actualizar_paso_inteligente unless moving?

    if (@x == $game_player.x && @y == $game_player.y)
      ejecutar_captura_jugador
    end
  end

  def actualizar_paso_inteligente
    move_toward_character($game_player)
    
    if @move_succeed
      @contador_traba = 0
      @through = false
    else
      @contador_traba += 1
      if @contador_traba >= 8
        dirs = [2, 4, 6, 8].shuffle
        dirs.each do |d|
          move_straight(d)
          break if @move_succeed
        end
      end
      if @contador_traba >= 20
        @through = true
        move_toward_character($game_player)
        @contador_traba = 0
      end
    end
  end

  def ajustar_velocidad_segun_luz
    fase = defined?(CandilInquisidor) ? CandilInquisidor.fase_luz : :tenue
    @move_speed = case fase
                  when :radiante  then EjecutorConfig::VEL_CON_LUZ
                  when :tenue     then EjecutorConfig::VEL_CON_LUZ
                  when :penumbra  then EjecutorConfig::VEL_PENUMBRA
                  when :oscuridad then EjecutorConfig::VEL_OSCURIDAD_TOTAL
                  else EjecutorConfig::VEL_CON_LUZ end
  end

  def ejecutar_captura_jugador
    $game_temp.combate_ejecutor = true
    $game_map.screen.start_flash(Color.new(255, 30, 30, 200), 45)
    RPG::SE.new("Thunder1", 90, 80).play rescue nil
    $game_message.add("\\C[2]¡La cuchilla del Verdugo cae sobre tu cuello!\\C[0]")
    
    tropa = EjecutorConfig::TROPA_COMBATE_ID
    BattleManager.setup(tropa, true, false)
    SceneManager.call(Scene_Battle)
  end
end

#==============================================================================
# ■ Sprite_Character (Tinte visual)
#==============================================================================
class Sprite_Character < Sprite_Base
  alias ejecutor_update_other update_other
  def update_other
    ejecutor_update_other
    if @character.respond_to?(:custom_tone)
      self.tone = @character.custom_tone || Tone.new(0, 0, 0, 0)
    end
  end
end

#==============================================================================
# ■ Game_Player (Interacción atmosférica)
#==============================================================================
class Game_Player < Game_Character
  alias ejecutor_check_action_event check_action_event
  def check_action_event
    res = ejecutor_check_action_event
    return true if res
    comprobar_inspeccion_ejecutor
  end

  def comprobar_inspeccion_ejecutor
    return false unless $game_map && $game_map.ejecutor_evento
    verdugo = $game_map.ejecutor_evento
    return false if verdugo.activo || verdugo.transparent

    fx = $game_map.round_x_with_direction(@x, @direction)
    fy = $game_map.round_y_with_direction(@y, @direction)

    if verdugo.x == fx && verdugo.y == fy
      RPG::SE.new("Wind1", 60, 60).play rescue nil
      $game_message.add("Una colosal armadura de hierro sellada con cadenas.")
      $game_message.add("Permanece inerte... pero las losas a sus pies irradian un frío sepulcral.")
      return true
    end
    false
  end
end

#==============================================================================
# ■ Captura de fin de combate
#==============================================================================
class << BattleManager
  alias ejecutor_battle_end battle_end
  def battle_end(result)
    ejecutor_battle_end(result)
    if $game_temp && $game_temp.combate_ejecutor
      $game_temp.combate_ejecutor = false
      EjecutorManager.procesar_fin_combate(result)
    end
  end
end

#==============================================================================
# ■ Integración con Game_Map y Scene_Map
#==============================================================================
class Game_Map
  attr_reader :ejecutor_evento

  alias ejecutor_setup setup
  def setup(map_id)
    ejecutor_setup(map_id)
    @ejecutor_evento = Game_Ejecutor.new
    @ejecutor_evento.actualizar_presencia_en_sala!
  end

  alias ejecutor_update update
  def update(*args)
    ejecutor_update(*args)
    @ejecutor_evento.update if @ejecutor_evento
  end
end

class Spriteset_Map
  alias ejecutor_create_characters create_characters
  def create_characters
    ejecutor_create_characters
    if $game_map && $game_map.ejecutor_evento
      @character_sprites.push(Sprite_Character.new(@viewport1, $game_map.ejecutor_evento))
    end
  end

  alias ejecutor_refrescar_luces refrescar_luces
  def refrescar_luces
    ejecutor_refrescar_luces
    if $game_map && $game_map.ejecutor_evento
      $game_map.ejecutor_evento.sincronizar_luz(self)
    end
  end
end

class Scene_Map < Scene_Base
  alias ejecutor_aviso_create_all_windows create_all_windows
  def create_all_windows
    ejecutor_aviso_create_all_windows
    create_ejecutor_aviso_sprite
    create_ejecutor_contador_sprite
  end

  def create_ejecutor_aviso_sprite
    @ejecutor_aviso_sprite = Sprite_EjecutorAviso.new
  end

  def create_ejecutor_contador_sprite
    @ejecutor_contador_sprite = Sprite_EjecutorContador.new
  end

  alias ejecutor_aviso_update update
  def update
    ejecutor_aviso_update
    if $game_temp && $game_temp.pedir_aviso_ejecutor
      $game_temp.pedir_aviso_ejecutor = false
      @ejecutor_aviso_sprite.mostrar_aviso if @ejecutor_aviso_sprite
    end
    @ejecutor_aviso_sprite.update if @ejecutor_aviso_sprite
    @ejecutor_contador_sprite.update if @ejecutor_contador_sprite
  end

  alias ejecutor_aviso_terminate terminate
  def terminate
    if @ejecutor_aviso_sprite
      @ejecutor_aviso_sprite.dispose
      @ejecutor_aviso_sprite = nil
    end
    if @ejecutor_contador_sprite
      @ejecutor_contador_sprite.dispose
      @ejecutor_contador_sprite = nil
    end
    ejecutor_aviso_terminate
  end
end

class Game_Player < Game_Character
  alias ejecutor_increase_steps increase_steps
  def increase_steps
    ejecutor_increase_steps
    EjecutorManager.acumular_paso
  end
end
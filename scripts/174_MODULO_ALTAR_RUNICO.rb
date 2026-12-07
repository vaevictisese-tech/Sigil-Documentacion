#==============================================================================
# ■ MODULO_ALTAR_RUNICO (v6.0 - Multialtares Independientes por Sala)
#------------------------------------------------------------------------------
# Fecha de actualización: 30/10/2026
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9)
# Resolución: 640 x 480
#
# REGISTRO DE CAMBIOS (v6.0):
# - Soporte total para múltiples altares por expedición: cada sala de altar tiene
#   su propio tipo sorteado, su propio color luminoso y su propio estado de uso.
#   (Gastar un altar ya no apaga los otros altares de la mazmorra).
# - Mantiene la compatibilidad de pruebas rápidas con DungeonAltar.forzar_tipo(:...).
# - 10 Altares temáticos calibrados, con eliminación de mensajes de combate trabados.
#==============================================================================
# ■ GUÍA DE COMANDOS DE PRUEBA RÁPIDA (En eventos de test):
#------------------------------------------------------------------------------
#   DungeonAltar.forzar_tipo(:balsamo)        # 18% Cura 100% PV (Verde)
#   DungeonAltar.forzar_tipo(:despertar)      # 18% PH 100% Turno 1 (Celeste)
#   DungeonAltar.forzar_tipo(:sacrificio)     # 14% -1 Sello por Habilidad (Rojo)
#   DungeonAltar.forzar_tipo(:bendicion)      # 12% Buff +2 ATQ/MAT (Ámbar)
#   DungeonAltar.forzar_tipo(:vacio)          # 12% -25% PV por Reliquia/Oro (Púrpura)
#   DungeonAltar.forzar_tipo(:inerte)         # 10% Sin efecto (Gris)
#   DungeonAltar.forzar_tipo(:maldicion_atk)  #  6% Debuff -2 ATQ/MAT (Rojo Óxido)
#   DungeonAltar.forzar_tipo(:maldicion_def)  #  6% Debuff -2 DEF/MDF (Verde Moho)
#   DungeonAltar.forzar_tipo(:reroll)         #  3% Reroll Naturaleza (Blanco)
#   DungeonAltar.forzar_tipo(:sagrado)        #  1% Milagro +1 Sello (Dorado)
#==============================================================================

module AltarConfig
  CHANCES = {
    :balsamo        => 18,
    :despertar      => 18,
    :sacrificio     => 14,
    :bendicion      => 12,
    :vacio          => 12,
    :inerte         => 10,
    :maldicion_atk  => 6,
    :maldicion_def  => 6,
    :reroll         => 3,
    :sagrado        => 1
  }

  RELIQUIAS_ARMAS     = [1, 2]
  RELIQUIAS_ARMADURAS = [1, 2, 3]
  ITEM_FRAGMENTO_ID   = 0

  ORO_VACIO_MIN       = 200
  ORO_VACIO_MAX       = 400
  FRAG_VACIO_MIN      = 2
  FRAG_VACIO_MAX      = 5

  COLORES_AURA = {
    :balsamo        => Color.new(45,  225, 110, 160), # Verde Esmeralda
    :despertar      => Color.new(65,  190, 255, 160), # Celeste Místico
    :sacrificio     => Color.new(245,  45,  55, 160), # Rojo Carmesí
    :bendicion      => Color.new(255, 165,  40, 160), # Ámbar Ígneo
    :vacio          => Color.new(190,  55, 245, 160), # Púrpura Abisal
    :inerte         => Color.new(75,   80,  90,  70), # Gris Apagado
    :maldicion_atk  => Color.new(180,  40,  60, 160), # Rojo Óxido
    :maldicion_def  => Color.new(120, 140,  40, 160), # Verde Moho
    :reroll         => Color.new(240, 230, 255, 160), # Blanco Espectral
    :sagrado        => Color.new(255, 220,  60, 200)  # Dorado Radiante
  }
end

#==============================================================================
# ■ Extensión de DungeonRoom para Altares Individuales
#==============================================================================
class DungeonRoom
  attr_accessor :altar_tipo
  attr_accessor :altar_usado

  def altar_activo?
    @tipo == :altar && !@altar_usado
  end
end

#==============================================================================
# ■ DungeonAltar (Controlador con Soporte de Múltiples Altares)
#==============================================================================
module DungeonAltar
  @tipo_test = :balsamo
  @usado_test = false
  @buff_combates = 0
  @debuff_atk_combates = 0
  @debuff_def_combates = 0
  @ph_cargado = false

  def self.buff_combates; @buff_combates ||= 0; end
  def self.debuff_atk_combates; @debuff_atk_combates ||= 0; end
  def self.debuff_def_combates; @debuff_def_combates ||= 0; end
  def self.ph_cargado?; @ph_cargado ||= false; end

  def self.reset_expedicion
    @buff_combates = 0
    @debuff_atk_combates = 0
    @debuff_def_combates = 0
    @ph_cargado = false
    @tipo_test = :balsamo
    @usado_test = false
  end

  # Sorteo de probabilidad
  def self.sortear_tipo_aleatorio
    tirada = rand(100) + 1
    acumulado = 0
    AltarConfig::CHANCES.each do |tipo, chance|
      acumulado += chance
      return tipo if tirada <= acumulado
    end
    :balsamo
  end

  # Detecta qué altar corresponde a la sala actual del jugador
  def self.tipo_actual
    sala = DungeonManager.current_room rescue nil
    if sala && sala.tipo == :altar
      sala.altar_tipo ||= sortear_tipo_aleatorio
    else
      @tipo_test
    end
  end

  def self.usado?
    sala = DungeonManager.current_room rescue nil
    if sala && sala.tipo == :altar
      sala.altar_usado ||= false
    else
      @usado_test
    end
  end

  def self.marcar_usado
    sala = DungeonManager.current_room rescue nil
    if sala && sala.tipo == :altar
      sala.altar_usado = true
    else
      @usado_test = true
    end
  end

  # Debug en caliente
  def self.forzar_tipo(tipo, abrir_menu = true)
    sala = DungeonManager.current_room rescue nil
    if sala && sala.tipo == :altar
      sala.altar_tipo = tipo.to_sym
      sala.altar_usado = false
    else
      @tipo_test = tipo.to_sym
      @usado_test = false
    end
    recargar_luz_en_mapa
    interactuar if abrir_menu
  end

  def self.recargar_luz_en_mapa
    return unless SceneManager.scene_is?(Scene_Map)
    spriteset = SceneManager.scene.instance_variable_get(:@spriteset)
    return unless spriteset
    sprites = spriteset.instance_variable_get(:@character_sprites)
    return unless sprites
    sprites.each do |s|
      if s.instance_variable_get(:@altar_glow_sprite)
        s.instance_variable_get(:@altar_glow_sprite).dispose rescue nil
        s.instance_variable_set(:@altar_glow_sprite, nil)
      end
    end
  end

  def self.consumir_buff_combate; @buff_combates = [@buff_combates - 1, 0].max; end
  def self.consumir_debuff_atk; @debuff_atk_combates = [@debuff_atk_combates - 1, 0].max; end
  def self.consumir_debuff_def; @debuff_def_combates = [@debuff_def_combates - 1, 0].max; end
  def self.consumir_ph_cargado; @ph_cargado = false; end

  def self.interactuar
    if usado?
      $game_message.add("Las runas del altar yacen inertes y frías.")
      $game_message.add("Su fulgor se ha extinguido.")
      return
    end

    case tipo_actual
    when :balsamo        then ejecutar_balsamo
    when :despertar      then ejecutar_despertar
    when :sacrificio     then SceneManager.call(Scene_AltarSacrificio)
    when :bendicion      then ejecutar_bendicion
    when :vacio          then ejecutar_vacio
    when :inerte         then ejecutar_inerte
    when :maldicion_atk  then ejecutar_maldicion_atk
    when :maldicion_def  then ejecutar_maldicion_def
    when :reroll         then SceneManager.call(Scene_AltarReroll)
    when :sagrado        then SceneManager.call(Scene_AltarSagrado)
    end
  end

  def self.ejecutar_balsamo
    Sound.play_recovery rescue nil
    $game_party.all_members.compact.each do |m|
      m.hp = m.mhp
      m.clear_states rescue nil
    end
    marcar_usado
    $game_message.add("¡Un rocío esmeralda baña a tus monstruos!")
    $game_message.add("La vitalidad de todo el equipo ha sido restaurada por completo.")
  end

  def self.ejecutar_despertar
    Sound.play_recovery rescue nil
    @ph_cargado = true
    $game_party.all_members.compact.each { |m| m.tp = 100 }
    marcar_usado
    $game_message.add("¡Un fulgor celeste penetra en los sellos rúnicos!")
    $game_message.add("El Despertar (PH al 100%) está cargado para tu próximo combate.")
  end

  def self.ejecutar_bendicion
    Sound.play_recovery rescue nil
    @buff_combates = 3
    marcar_usado
    $game_message.add("¡Las runas de ámbar bendicen a tu Inquisidor!")
    $game_message.add("El líder comenzará los próximos 3 combates con +2 etapas en ATQ y MAT.")
  end

# 5. VACÍO (El botín va directamente a la Bolsa del Cadalso)
  def self.ejecutar_vacio
    $game_message.add("El Altar del Vacío exige un tributo de sangre.")
    $game_message.add("¿Ofrendar 25% de PV del grupo por riquezas abisales?")

    $game_message.choices.clear
    $game_message.choices.push("Aceptar el pacto de sangre")
    $game_message.choices.push("Rechazar y marcharse")
    $game_message.choice_cancel_type = 2

    $game_message.choice_proc = Proc.new do |n|
      if n == 0
        $game_party.all_members.compact.each do |m|
          dano = [(m.hp * 0.25).to_i, 1].max
          m.hp = [m.hp - dano, 1].max
        end

        oro = rand(AltarConfig::ORO_VACIO_MAX - AltarConfig::ORO_VACIO_MIN + 1) + AltarConfig::ORO_VACIO_MIN
        frags = rand(AltarConfig::FRAG_VACIO_MAX - AltarConfig::FRAG_VACIO_MIN + 1) + AltarConfig::FRAG_VACIO_MIN

        pool_reliquias = []
        AltarConfig::RELIQUIAS_ARMAS.each { |id| pool_reliquias << $data_weapons[id] if $data_weapons[id] }
        AltarConfig::RELIQUIAS_ARMADURAS.each { |id| pool_reliquias << $data_armors[id] if $data_armors[id] }
        reliquia = pool_reliquias.compact.sample

        # Guardar en la Bolsa de la Expedición
        if defined?(DungeonManager) && DungeonManager.en_mazmorra?
          DungeonManager.agregar_oro_bolsa(oro)
          DungeonManager.agregar_fragmentos_bolsa(frags)
          DungeonManager.agregar_item_bolsa(reliquia, 1) if reliquia
        else
          # Si estás en mapa de pruebas exterior
          $game_party.gain_gold(oro)
          $game_party.gain_item(reliquia, 1) if reliquia
        end

        Sound.play_actor_damage rescue nil
        marcar_usado

        $game_message.clear
        $game_message.add("¡La efigie bebe vuestra sangre y arroja tesoros a tu bolsa!")
        $game_message.add("Guardado en la bolsa: [#{reliquia.name}] y +#{oro}$.") if reliquia
        $game_message.add("(Solo podrás extraer el botín si derrotas al Jefe final).")
      else
        $game_message.add("Te apartas de la efigie oscura. El altar sigue activo.")
      end
    end
  end

  def self.ejecutar_inerte
    Sound.play_buzzer rescue nil
    marcar_usado
    $game_message.add("Examinas la efigie de piedra...")
    $game_message.add("Las runas están rotas y erosionadas. El altar está inerte.")
  end

  def self.ejecutar_maldicion_atk
    Sound.play_actor_damage rescue nil
    @debuff_atk_combates = 3
    marcar_usado
    $game_message.add("¡Una miasma funesta brota de la piedra carcomida!")
    $game_message.add("Maldición de Debilidad: El líder sufrirá -2 en ATQ y MAT durante 3 combates.")
  end

  def self.ejecutar_maldicion_def
    Sound.play_actor_damage rescue nil
    @debuff_def_combates = 3
    marcar_usado
    $game_message.add("¡La efigie exhala un viento pestilente que quiebra vuestras defensas!")
    $game_message.add("Maldición de Fragilidad: El líder sufrirá -2 en DEF y MDF durante 3 combates.")
  end

  def self.generar_habilidades_para(actor)
    SkillPool.build_cache rescue nil
    pool_info = SkillPool.instance_variable_get(:@info) || {}
    lvl = actor.level

    potencias_validas = []
    if defined?(SkillGrowthConfig::POWER_LEVEL_RANGE)
      SkillGrowthConfig::POWER_LEVEL_RANGE.each do |power, lvl_range|
        potencias_validas << power if lvl_range.include?(lvl)
      end
    end
    potencias_validas = [14, 18, 35] if potencias_validas.empty?

    cat_afin = (actor.mat > actor.atk) ? :magical : :physical
    actor_types = if actor.respond_to?(:monster_types) && actor.monster_types
                    actor.monster_types.map { |t| (MonsterTypes.canon(t) rescue t) }
                  else
                    ["Normal"]
                  end

    pool_stab_afin = []; pool_stab_otro = []
    pool_estado    = []
    pool_cob_afin  = []; pool_cob_otro  = []

    pool_info.each do |skill_id, data|
      skill = $data_skills[skill_id]
      next unless skill
      next if actor.skill_learn?(skill)
      next if data[:ultimate]

      if data[:state]
        pool_estado << skill
      elsif data[:has_power] && potencias_validas.include?(data[:power])
        es_afin = data[cat_afin]
        if actor_types.include?(data[:type])
          es_afin ? pool_stab_afin << skill : pool_stab_otro << skill
        else
          es_afin ? pool_cob_afin << skill : pool_cob_otro << skill
        end
      end
    end

    pool_stab = pool_stab_afin.any? ? pool_stab_afin : pool_stab_otro
    if pool_stab.empty?
      pool_stab = pool_info.select do |id, d| 
        s = $data_skills[id]
        s && !actor.skill_learn?(s) && !d[:ultimate] && d[:has_power] && actor_types.include?(d[:type])
      end.map { |id, _| $data_skills[id] }
    end

    pool_cobertura = pool_cob_afin.size >= 2 ? pool_cob_afin : (pool_cob_afin + pool_cob_otro)
    if pool_cobertura.empty?
      pool_cobertura = pool_info.select do |id, d| 
        s = $data_skills[id]
        s && !actor.skill_learn?(s) && !d[:ultimate] && d[:has_power] && !actor_types.include?(d[:type])
      end.map { |id, _| $data_skills[id] }
    end

    resultado = []
    resultado << pool_stab.sample      if pool_stab.any?
    resultado << pool_estado.sample    if pool_estado.any?
    resultado.concat(pool_cobertura.shuffle.first(2))
    resultado.compact.uniq
  end
end

#==============================================================================
# ■ Inyección en BattleManager (Silenciosa)
#==============================================================================
class << BattleManager
  alias altar_v60_battle_start battle_start rescue nil
  def battle_start
    altar_v60_battle_start if respond_to?(:altar_v60_battle_start)

    if DungeonAltar.ph_cargado?
      $game_party.all_members.compact.each { |m| m.tp = 100 }
      DungeonAltar.consumir_ph_cargado
    end

    lead = $game_party.battle_members[0]
    return unless lead && lead.alive?

    if DungeonAltar.buff_combates > 0
      2.times { lead.add_buff(2, 5) }
      2.times { lead.add_buff(4, 5) }
      DungeonAltar.consumir_buff_combate
    end

    if DungeonAltar.debuff_atk_combates > 0
      2.times { lead.add_debuff(2, 5) }
      2.times { lead.add_debuff(4, 5) }
      DungeonAltar.consumir_debuff_atk
    end

    if DungeonAltar.debuff_def_combates > 0
      2.times { lead.add_debuff(3, 5) }
      2.times { lead.add_debuff(5, 5) }
      DungeonAltar.consumir_debuff_def
    end
  end
end

#==============================================================================
# ■ Sprite_AltarGlow (Aura en Tiempo Real según la Sala)
#==============================================================================
class Sprite_Character < Sprite_Base
  alias altar_glow_update update
  def update
    altar_glow_update
    update_altar_glow
  end

  def update_altar_glow
    return unless @character.is_a?(Game_Event)
    return unless @character.respond_to?(:altar_tag_detectada?) && @character.altar_tag_detectada?

    if @altar_glow_sprite.nil?
      crear_altar_glow_sprite
    end

    if DungeonAltar.usado?
      @altar_glow_sprite.visible = false
    else
      @altar_glow_sprite.visible = true
      p_alpha = (Math.sin(Graphics.frame_count * 0.08) * 35 + 130).to_i
      @altar_glow_sprite.opacity = p_alpha
      @altar_glow_sprite.x = self.x
      @altar_glow_sprite.y = self.y - 12
    end
  end

  def crear_altar_glow_sprite
    @altar_glow_sprite = Sprite.new(self.viewport)
    @altar_glow_sprite.z = self.z - 1
    w = 48; h = 28
    bmp = Bitmap.new(w, h)

    color_aura = AltarConfig::COLORES_AURA[DungeonAltar.tipo_actual] || Color.new(200, 200, 200, 100)
    cx = w / 2.0; cy = h / 2.0
    rx = w / 2.0 - 2; ry = h / 2.0 - 2
    (-ry.to_i..ry.to_i).each do |dy|
      (-rx.to_i..rx.to_i).each do |dx|
        dist = ((dx.to_f / rx)**2 + (dy.to_f / ry)**2)
        next if dist >= 1.0
        alpha = ((1.0 - dist) ** 1.2) * color_aura.alpha
        bmp.set_pixel(cx + dx, cy + dy, Color.new(color_aura.red, color_aura.green, color_aura.blue, alpha.to_i))
      end
    end

    @altar_glow_sprite.bitmap = bmp
    @altar_glow_sprite.ox = w / 2
    @altar_glow_sprite.oy = h / 2
    @altar_glow_sprite.blend_type = 1
  end

  alias altar_glow_dispose dispose
  def dispose
    if @altar_glow_sprite
      @altar_glow_sprite.bitmap.dispose if @altar_glow_sprite.bitmap
      @altar_glow_sprite.dispose
      @altar_glow_sprite = nil
    end
    altar_glow_dispose
  end
end

#==============================================================================
# ■ Game_Event (Lectura de Etiqueta [altar])
#==============================================================================
class Game_Event < Game_Character
  def altar_tag_detectada?
    texto = ""
    texto << @event.name.to_s if @event && @event.name
    if @page && @page.list
      @page.list.each do |cmd|
        texto << " " << cmd.parameters[0].to_s if cmd.code == 108 || cmd.code == 408
      end
    end
    texto =~ /\[altar(?:_runico)?\]/i
  end

  alias altar_v60_start start
  def start
    if altar_tag_detectada?
      DungeonAltar.interactuar
      return
    end
    altar_v60_start
  end
end

if defined?(DungeonManager)
  class << DungeonManager
    alias altar_v60_iniciar_expedicion iniciar_expedicion rescue nil
    def iniciar_expedicion(nivel = 1)
      DungeonAltar.reset_expedicion
      altar_v60_iniciar_expedicion(nivel) if respond_to?(:altar_v60_iniciar_expedicion)
    end
  end
end

#==============================================================================
# ■ Scene_AltarReroll (Altar de la Esencia)
#==============================================================================
class Scene_AltarReroll < Scene_MenuBase
  def start
    super
    create_gothic_background
    create_party_window
  end

  def create_gothic_background
    @bg_sprite = Sprite.new
    @bg_sprite.z = 400
    @bg_sprite.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    bmp = @bg_sprite.bitmap
    w = Graphics.width; h = Graphics.height

    bmp.fill_rect(0, 0, w, h, Color.new(12, 14, 18, 255))
    c_plat = Color.new(210, 220, 240, 255)
    bmp.fill_rect(0, 0, w, 3, c_plat)
    bmp.fill_rect(0, h - 3, w, 3, c_plat)
    bmp.fill_rect(0, 0, 3, h, c_plat)
    bmp.fill_rect(w - 3, 0, 3, h, c_plat)

    bmp.font.size = 15; bmp.font.bold = true
    bmp.font.color = Color.new(230, 235, 255)
    bmp.draw_text(0, 12, w, 22, "◈  ALTAR DE LA ESENCIA  ◈", 1)

    bmp.font.size = 12; bmp.font.bold = false
    bmp.font.color = Color.new(175, 185, 210)
    bmp.draw_text(0, 32, w, 20, "Re-sortea la Naturaleza de un monstruo para alterar su potencial.", 1)

    bmp.fill_rect(24, 56, w - 48, 1, Color.new(90, 100, 125, 255))
    bmp.fill_rect(12, h - 30, w - 24, 22, Color.new(18, 22, 28, 255))
    bmp.font.size = 11
    bmp.font.color = Color.new(180, 165, 135)
    bmp.draw_text(0, h - 30, w, 22, "[ENTER / C] Re-sortear   |   [ESC / X] Cancelar", 1)
  end

  def create_party_window
    @party_window = Window_AltarParty.new(16, 64, Graphics.width - 32, Graphics.height - 102)
    @party_window.set_handler(:ok,     method(:on_monster_ok))
    @party_window.set_handler(:cancel, method(:return_scene))
  end

  def on_monster_ok
    actor = @party_window.current_actor
    return unless actor

    if actor.respond_to?(:reroll_nature)
      actor.reroll_nature
      DungeonAltar.marcar_usado
      Sound.play_recovery rescue nil
      $game_message.add("¡La esencia de #{actor.name} ha mutado ante la piedra!")
      $game_message.add("Su Naturaleza e inclinación de estadísticas han cambiado.")
      return_scene
    else
      @party_window.activate
    end
  end

  def terminate
    super
    if @bg_sprite
      @bg_sprite.bitmap.dispose if @bg_sprite.bitmap
      @bg_sprite.dispose
      @bg_sprite = nil
    end
  end
end

#==============================================================================
# ■ Scene_AltarSacrificio (Escena Gótica HD con Bloqueo Anti-Reroll)
#==============================================================================
class Scene_AltarSacrificio < Scene_MenuBase
  def start
    super
    create_gothic_background
    create_party_window
  end

  def create_gothic_background
    @bg_sprite = Sprite.new
    @bg_sprite.z = 400
    @bg_sprite.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    bmp = @bg_sprite.bitmap
    w = Graphics.width; h = Graphics.height

    bmp.fill_rect(0, 0, w, h, Color.new(12, 14, 18, 255))
    c_iron = Color.new(45, 50, 60, 255)
    c_gold = Color.new(190, 150, 65, 255)
    c_rivet = Color.new(240, 205, 90, 255)

    bmp.fill_rect(0, 0, w, 3, c_iron)
    bmp.fill_rect(0, h - 3, w, 3, c_iron)
    bmp.fill_rect(0, 0, 3, h, c_iron)
    bmp.fill_rect(w - 3, 0, 3, h, c_iron)

    bmp.fill_rect(5, 5, w - 10, 1, c_gold)
    bmp.fill_rect(5, h - 6, w - 10, 1, c_gold)
    bmp.fill_rect(5, 5, 1, h - 10, c_gold)
    bmp.fill_rect(w - 6, 5, 1, h - 10, c_gold)

    [[7, 7], [w - 11, 7], [7, h - 11], [w - 11, h - 11]].each do |rx, ry|
      bmp.fill_rect(rx, ry, 4, 4, c_rivet)
      bmp.fill_rect(rx + 1, ry + 1, 2, 2, Color.new(255, 255, 255))
    end

    bmp.font.size = 15; bmp.font.bold = true
    bmp.font.color = Color.new(225, 195, 115)
    bmp.draw_text(0, 12, w, 22, "■  ALTAR DEL SACRIFICIO  ■", 1)

    bmp.font.size = 12; bmp.font.bold = false
    bmp.font.color = Color.new(165, 175, 190)
    bmp.draw_text(0, 32, w, 20, "Sacrifica 1 Sello de vida para grabar un Arte Prohibida en el alma.", 1)

    bmp.fill_rect(24, 56, w - 48, 1, Color.new(85, 70, 50, 255))
    bmp.fill_rect(12, h - 30, w - 24, 22, Color.new(18, 22, 28, 255))
    bmp.font.size = 11
    bmp.font.color = Color.new(180, 165, 135)
    bmp.draw_text(0, h - 30, w, 22, "[ENTER / C] Seleccionar   |   [ESC / X] Regresar", 1)
  end

  def create_party_window
    @party_window = Window_AltarParty.new(16, 64, Graphics.width - 32, Graphics.height - 102)
    @party_window.set_handler(:ok,     method(:on_monster_ok))
    @party_window.set_handler(:cancel, method(:return_scene))
  end

  def on_monster_ok
    actor = @party_window.current_actor
    return unless actor

    sellos = actor.respond_to?(:sellos_actuales) ? actor.sellos_actuales : 3
    if sellos < 2
      Sound.play_buzzer
      @party_window.activate
      return
    end

    skills = DungeonAltar.generar_habilidades_para(actor)
    if skills.nil? || skills.empty?
      Sound.play_buzzer
      @party_window.activate
      return
    end

    @actor_elegido = actor
    @party_window.deactivate
    @party_window.visible = false
    create_skill_choice_window(skills)
  end

  def create_skill_choice_window(skills)
    @skill_window = Window_AltarSkillPool.new(16, 64, Graphics.width - 32, Graphics.height - 102, skills)
    @skill_window.set_handler(:ok,     method(:on_skill_ok))
    @skill_window.set_handler(:cancel, method(:on_skill_cancel))
  end

  def on_skill_cancel
    @skill_window.dispose if @skill_window
    @skill_window = nil
    DungeonAltar.marcar_usado
    Sound.play_buzzer
    $game_message.add("Has rechazado el pacto de sangre.")
    $game_message.add("El poder del altar se desvanece en las catacumbas.")
    return_scene
  end

  def on_skill_ok
    @nueva_skill = @skill_window.current_skill
    if @nueva_skill == :cancelar
      on_skill_cancel
      return
    end

    @skill_window.deactivate
    @skill_window.visible = false

    max_s = defined?(SkillGrowthConfig::MAX_SKILLS) ? SkillGrowthConfig::MAX_SKILLS : 5
    if @actor_elegido.skills.size >= max_s
      create_forget_window
    else
      aplicar_pacto(nil)
    end
  end

  def create_forget_window
    @forget_window = Window_AltarForgetSkill.new(16, 64, Graphics.width - 32, Graphics.height - 102, @actor_elegido)
    @forget_window.set_handler(:ok,     method(:on_forget_ok))
    @forget_window.set_handler(:cancel, method(:on_forget_cancel))
  end

  def on_forget_cancel
    @forget_window.dispose if @forget_window
    @forget_window = nil
    @skill_window.visible = true
    @skill_window.activate
  end

  def on_forget_ok
    olvidar = @forget_window.current_skill
    aplicar_pacto(olvidar)
  end

  def aplicar_pacto(olvidar)
    @actor_elegido.forget_skill(olvidar.id) if olvidar
    @actor_elegido.learn_skill(@nueva_skill.id)

    if @actor_elegido.respond_to?(:perder_sello!)
      @actor_elegido.perder_sello!
    end
    DungeonAltar.marcar_usado

    restantes = @actor_elegido.respond_to?(:sellos_actuales) ? @actor_elegido.sellos_actuales : 2
    Sound.play_recovery rescue nil
    $game_message.add("¡El pacto se ha grabado en sangre!")
    $game_message.add("#{@actor_elegido.name} entregó 1 Sello de vida (#{restantes} restantes).")
    if olvidar
      $game_message.add("Olvidó [#{olvidar.name}] y despertó [#{@nueva_skill.name}].")
    else
      $game_message.add("Ha despertado [#{@nueva_skill.name}].")
    end
    return_scene
  end

  def terminate
    super
    if @bg_sprite
      @bg_sprite.bitmap.dispose if @bg_sprite.bitmap
      @bg_sprite.dispose
      @bg_sprite = nil
    end
  end
end

#==============================================================================
# ■ Scene_AltarSagrado (Escena Shiny 1% Milagrosa)
#==============================================================================
class Scene_AltarSagrado < Scene_MenuBase
  def start
    super
    create_gothic_background
    create_party_window
  end

  def create_gothic_background
    @bg_sprite = Sprite.new
    @bg_sprite.z = 400
    @bg_sprite.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    bmp = @bg_sprite.bitmap
    w = Graphics.width; h = Graphics.height

    bmp.fill_rect(0, 0, w, h, Color.new(12, 14, 18, 255))
    c_gold = Color.new(220, 180, 75, 255)
    bmp.fill_rect(0, 0, w, 3, c_gold)
    bmp.fill_rect(0, h - 3, w, 3, c_gold)
    bmp.fill_rect(0, 0, 3, h, c_gold)
    bmp.fill_rect(w - 3, 0, 3, h, c_gold)

    bmp.font.size = 15; bmp.font.bold = true
    bmp.font.color = Color.new(255, 230, 130)
    bmp.draw_text(0, 12, w, 22, "★  ALTAR PRIMIGENIO BENDITO  ★", 1)

    bmp.font.size = 12; bmp.font.bold = false
    bmp.font.color = Color.new(200, 225, 240)
    bmp.draw_text(0, 32, w, 20, "El milagro del santuario restaurará 1 Sello de Condena perdido.", 1)

    bmp.fill_rect(24, 56, w - 48, 1, Color.new(140, 115, 50, 255))
    bmp.fill_rect(12, h - 30, w - 24, 22, Color.new(20, 24, 32, 255))
    bmp.font.size = 11
    bmp.font.color = Color.new(215, 195, 145)
    bmp.draw_text(0, h - 30, w, 22, "[ENTER / C] Purificar   |   [ESC / X] Regresar", 1)
  end

  def create_party_window
    @party_window = Window_AltarParty.new(16, 64, Graphics.width - 32, Graphics.height - 102)
    @party_window.set_handler(:ok,     method(:on_monster_ok))
    @party_window.set_handler(:cancel, method(:return_scene))
  end

  def on_monster_ok
    actor = @party_window.current_actor
    return unless actor

    s_act = actor.respond_to?(:sellos_actuales) ? actor.sellos_actuales : 3
    s_max = actor.respond_to?(:sellos_max) ? actor.sellos_max : 3

    if s_act >= s_max
      Sound.play_buzzer
      @party_window.activate
      return
    end

    if actor.respond_to?(:restaurar_sello)
      actor.restaurar_sello(1)
    end
    DungeonAltar.marcar_usado
    Sound.play_recovery rescue nil
    $game_message.add("¡Una luz milagrosa purifica el alma de #{actor.name}!")
    $game_message.add("Ha recuperado 1 Sello de Condena (#{actor.sellos_actuales}/#{actor.sellos_max} Sellos).")
    return_scene
  end

  def terminate
    super
    if @bg_sprite
      @bg_sprite.bitmap.dispose if @bg_sprite.bitmap
      @bg_sprite.dispose
      @bg_sprite = nil
    end
  end
end

#==============================================================================
# ■ Window_AltarParty (Piedra Gótica - Z: 450)
#==============================================================================
class Window_AltarParty < Window_Selectable
  def initialize(x, y, w, h)
    @data = $game_party ? $game_party.all_members.compact : []
    super(x, y, w, h)
    self.z = 450
    self.opacity = 0
    select(0)
    activate
    refresh
  end

  def item_max; @data ? @data.size : 0; end
  def item_height; 72; end
  def current_actor; @data[index]; end

  def draw_item(index)
    actor = @data[index]
    return unless actor
    rect = item_rect(index)

    c_card_bg = Color.new(20, 24, 30, 255)
    c_card_border = (self.index == index) ? Color.new(215, 175, 60, 255) : Color.new(45, 52, 64, 255)

    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, rect.height - 4, c_card_bg)
    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, 1, c_card_border)
    contents.fill_rect(rect.x + 2, rect.y + rect.height - 3, rect.width - 4, 1, c_card_border)
    contents.fill_rect(rect.x + 2, rect.y + 2, 1, rect.height - 4, c_card_border)
    contents.fill_rect(rect.x + rect.width - 3, rect.y + 2, 1, rect.height - 4, c_card_border)

    mx = rect.x + 8; my = rect.y + 8; mw = 54; mh = 54
    contents.fill_rect(mx - 1, my - 1, mw + 2, mh + 2, Color.new(7, 9, 12))
    contents.fill_rect(mx, my, mw, mh, Color.new(18, 22, 28))
    begin
      face = Cache.face(actor.face_name)
      src_rect = Rect.new((actor.face_index % 4) * 96, (actor.face_index / 4) * 96, 96, 96)
      dest_rect = Rect.new(mx, my, mw, mh)
      contents.stretch_blt(dest_rect, face, src_rect)
    rescue
    end

    change_color(Color.new(240, 240, 240))
    contents.font.bold = true
    contents.font.size = 14
    draw_text(rect.x + 72, rect.y + 12, 160, 22, actor.name)

    contents.font.bold = false
    contents.font.size = 12
    change_color(Color.new(90, 205, 235))
    draw_text(rect.x + 72, rect.y + 36, 120, 20, "Nivel #{actor.level}")

    s_act = actor.respond_to?(:sellos_actuales) ? actor.sellos_actuales : 3
    s_max = actor.respond_to?(:sellos_max) ? actor.sellos_max : 3
    glifos = ""
    s_max.times { |i| glifos << (i < s_act ? "◆ " : "◇ ") }

    color_sello = (s_act >= 2) ? Color.new(235, 195, 65) : Color.new(230, 60, 60)
    change_color(color_sello)
    contents.font.bold = true
    contents.font.size = 15
    draw_text(rect.x + 230, rect.y + 22, 160, 26, glifos.strip)

    contents.font.bold = true
    contents.font.size = 11
    if s_act >= 2
      change_color(Color.new(75, 215, 125))
      draw_text(rect.x + rect.width - 165, rect.y + 24, 150, 24, "[APTO PARA PACTO]", 2)
    else
      change_color(Color.new(235, 65, 65))
      draw_text(rect.x + rect.width - 165, rect.y + 24, 150, 24, "[ALMA EN CADALSO]", 2)
    end
  end
end

#==============================================================================
# ■ Window_AltarSkillPool (Habilidades Físicas/Mágicas - Z: 450)
#==============================================================================
class Window_AltarSkillPool < Window_Selectable
  def initialize(x, y, w, h, skills)
    @skills = skills || []
    super(x, y, w, h)
    self.z = 450
    self.opacity = 0
    select(0)
    activate
    refresh
  end

  def item_max
    (@skills ? @skills.size : 0) + 1
  end

  def item_height
    62
  end

  def current_skill
    return :cancelar if @skills.nil? || index >= @skills.size
    @skills[index]
  end

  def draw_item(index)
    rect = item_rect(index)
    c_card_bg = Color.new(20, 24, 30, 255)
    c_border = (self.index == index) ? Color.new(215, 175, 60, 255) : Color.new(45, 52, 64, 255)

    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, rect.height - 4, c_card_bg)
    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, 1, c_border)
    contents.fill_rect(rect.x + 2, rect.y + rect.height - 3, rect.width - 4, 1, c_border)
    contents.fill_rect(rect.x + 2, rect.y + 2, 1, rect.height - 4, c_border)
    contents.fill_rect(rect.x + rect.width - 3, rect.y + 2, 1, rect.height - 4, c_border)

    if index == (@skills ? @skills.size : 0)
      contents.font.size = 13
      contents.font.bold = true
      change_color(Color.new(235, 80, 80))
      draw_text(rect.x, rect.y + 18, rect.width, 24, "◄ Cancelar Pacto (El Altar se extinguirá sin costo de vida)", 1)
      return
    end

    skill = @skills[index]
    return unless skill

    info = (SkillPool.respond_to?(:info) ? SkillPool.info(skill.id) : nil) ||
           (SkillPool.instance_variable_get(:@info) ? SkillPool.instance_variable_get(:@info)[skill.id] : nil) || {}

    tipo = info[:type] || "Normal"
    pot  = info[:power] || 0
    es_estado = info[:state]
    es_fisico = info[:physical]

    contents.font.size = 13
    contents.font.bold = true
    draw_item_name(skill, rect.x + 8, rect.y + 6, true, 210)

    c_tipo = (defined?(BattleHUD) && BattleHUD.respond_to?(:type_color)) ? BattleHUD.type_color(tipo) : Color.new(180, 190, 210)
    change_color(c_tipo)
    contents.font.size = 11
    draw_text(rect.x + 230, rect.y + 6, 90, 20, "[#{tipo.upcase}]")

    change_color(Color.new(240, 210, 110))
    txt_cat = es_estado ? "ARTE DE ESTADO" : (es_fisico ? "FÍSICO (POT: #{pot})" : "MÁGICO (POT: #{pot})")
    draw_text(rect.x + 325, rect.y + 6, 150, 20, txt_cat)

    coste = skill.mp_cost > 0 ? "#{skill.mp_cost} PM" : (skill.tp_cost > 0 ? "#{skill.tp_cost} PH" : "0 PM")
    change_color(Color.new(110, 190, 240))
    draw_text(rect.x + 480, rect.y + 6, 75, 20, coste)

    contents.font.size = 11
    contents.font.bold = false
    change_color(Color.new(165, 175, 185))
    draw_text(rect.x + 10, rect.y + 32, rect.width - 20, 20, skill.description)
  end
end

#==============================================================================
# ■ Window_AltarForgetSkill (Elegir qué olvidar - Z: 450)
#==============================================================================
class Window_AltarForgetSkill < Window_Selectable
  def initialize(x, y, w, h, actor)
    @actor = actor
    @data = actor ? actor.skills : []
    super(x, y, w, h)
    self.z = 450
    self.opacity = 0
    select(0)
    activate
    refresh
  end

  def item_max; @data ? @data.size : 0; end
  def item_height; 54; end
  def current_skill; @data[index]; end

  def draw_item(index)
    skill = @data[index]
    return unless skill
    rect = item_rect(index)

    c_card_bg = Color.new(20, 24, 30, 255)
    c_border = (self.index == index) ? Color.new(220, 75, 75, 255) : Color.new(45, 52, 64, 255)

    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, rect.height - 4, c_card_bg)
    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, 1, c_border)
    contents.fill_rect(rect.x + 2, rect.y + rect.height - 3, rect.width - 4, 1, c_border)
    contents.fill_rect(rect.x + 2, rect.y + 2, 1, rect.height - 4, c_border)
    contents.fill_rect(rect.x + rect.width - 3, rect.y + 2, 1, rect.height - 4, c_border)

    contents.font.size = 13
    contents.font.bold = true
    draw_item_name(skill, rect.x + 8, rect.y + 6, true, 220)

    contents.font.size = 11
    contents.font.bold = false
    change_color(Color.new(165, 175, 185))
    draw_text(rect.x + 240, rect.y + 6, rect.width - 250, 20, skill.description)

    change_color(Color.new(220, 80, 80))
    draw_text(rect.x + 8, rect.y + 28, 200, 20, "[PULSA ENTER PARA OLVIDAR]")
  end
end
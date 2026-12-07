# VERSIÓN 2.1 | 2026-11-23 | Fix Crítico: Lectura Fase 1, Delegación passive_ability y Blindaje de Multi-hit
#==============================================================================
# ■ 44 - MODULO_SISTEMAS_DE_JEFES
#------------------------------------------------------------------------------
# Sistema avanzado para Jefes y Élites en RPG Maker VX Ace (RGSS3 / Ruby 1.9.2).
#
# =============================================================================
# ■ GUÍA DE ETIQUETAS EN LA CASILLA "NOTAS" (Base de Datos -> Enemigos)
# =============================================================================
# 1) ACTIVAR SISTEMA DE JEFES / FASES:
#    [boss] o [elite]                  -> Activa el control de fases y sellos múltiples.
#    [fases_vida: N]                   -> Cantidad libre de sellos (ej: 1, 2, 3, 4, 20, 40).
#
# 2) PASIVAS:
#    [pasiva_fija: NombrePasiva]       -> Pasiva activa todo el combate (salvo que una fase
#                                         defina su propia pasiva).
#    [pasiva_fase_1: NombrePasiva]     -> Pasiva exclusiva de la Fase 1.
#    [pasiva_fase_2: NombrePasiva]     -> Pasiva exclusiva de la Fase 2.
#    [pasiva_fase_3: NombrePasiva]     -> Pasiva exclusiva de la Fase 3.
#
#    * REGLA DE PRIORIDAD:
#      - Si la fase actual tiene [pasiva_fase_N], se usa esa.
#      - Si no tiene, pero hay [pasiva_fija], se usa la fija.
#      - Si no hay ninguna de las dos, se sortea una al azar del pool general.
#==============================================================================

module BossSystemConfig
  ANIM_ROMPER_SELLO = 1         # ID de animación genérica al romper un sello
  SONIDO_GRITO      = "Damage1" # Sonido por defecto en VX Ace
  VOLUMEN_SONIDO    = 100
  PITCH_SONIDO      = 80
end

#==============================================================================
# ■ Game_Enemy: Gestión de Sellos N, Pasiva Real y Anti-Bug Multi-hit
#==============================================================================
class Game_Enemy < Game_Battler
  attr_accessor :fases_max
  attr_accessor :fase_actual
  attr_accessor :pasiva_fija
  attr_accessor :pasivas_por_fase
  attr_accessor :procesando_transicion_boss

  alias boss_sys_v21_init initialize
  def initialize(index, enemy_id)
    boss_sys_v21_init(index, enemy_id)
    inicializar_sistema_jefe
  end

  def boss?
    return true if @es_boss
    return false unless enemy && enemy.note
    note = enemy.note.to_s
    note =~ /\[(?:boss|elite)\]/i ? true : false
  end

  def inicializar_sistema_jefe
    return unless enemy && enemy.note
    note = enemy.note.to_s

    if boss?
      @es_boss = true
      @fases_max = (note =~ /\[fases_vida:\s*(\d+)\]/i) ? $1.to_i : 3
      @fase_actual = 1
      @pasiva_fija = nil
      @pasivas_por_fase = {}
      @procesando_transicion_boss = false
      @pasiva_boss_activa = nil

      # 1. Leer Pasiva Fija [pasiva_fija: Nombre]
      if note =~ /\[pasiva_fija:\s*([^\]]+)\]/i
        p_fija = $1.strip
        @pasiva_fija = p_fija if defined?(PassiveManager) && PassiveManager::REGISTRO.key?(p_fija)
      end

      # 2. Leer Pasivas por Fase desde la 1 en adelante [pasiva_fase_N: Nombre]
      note.scan(/\[pasiva_fase_(\d+):\s*([^\]]+)\]/i) do |f_num, p_nom|
        fase_idx = f_num.to_i
        nombre_limpio = p_nom.strip
        if defined?(PassiveManager) && PassiveManager::REGISTRO.key?(nombre_limpio)
          @pasivas_por_fase[fase_idx] = nombre_limpio
        end
      end

      # 3. Configurar sellos en el actor dinámico
      if dynamic_actor.respond_to?(:sellos_max=)
        dynamic_actor.sellos_max = @fases_max
        dynamic_actor.sellos_actuales = @fases_max
      end

      # 4. Asignar la pasiva inicial de la Fase 1
      actualizar_pasiva_boss!
    end
  end

  # Resuelve la pasiva activa según las reglas estrictas
  def actualizar_pasiva_boss!
    candidata = @pasivas_por_fase[@fase_actual] || @pasiva_fija
    
    if candidata.nil? && @fase_actual == 1
      candidata = PassiveManager.sortear if defined?(PassiveManager)
    end

    @pasiva_boss_activa = candidata

    # Sincronizamos también con dynamic_actor por si algún módulo externo lo consulta
    if dynamic_actor && dynamic_actor.respond_to?(:passive_ability=)
      dynamic_actor.passive_ability = @pasiva_boss_activa
    end
  end

  # Sobrescribimos para que SIEMPRE devuelva la pasiva del Boss sin pasar por el random de dynamic_actor
  alias boss_v21_orig_passive_ability passive_ability rescue nil
  def passive_ability
    if boss?
      @pasiva_boss_activa || (@pasivas_por_fase ? @pasivas_por_fase[@fase_actual] : nil) || @pasiva_fija
    else
      boss_v21_orig_passive_ability
    end
  end

  def sellos_max
    @fases_max || (nature_rare? ? 4 : 3)
  end

  def sellos_actuales
    if dynamic_actor.respond_to?(:sellos_actuales)
      dynamic_actor.sellos_actuales
    else
      @fases_max || 3
    end
  end

  def alma_quebrada?
    sellos_actuales <= 0
  end

  def perder_sello_jefe!
    return if alma_quebrada?
    if dynamic_actor.respond_to?(:perder_sello!)
      dynamic_actor.perder_sello!
    end
  end

  def avanzar_fase_jefe!
    @fase_actual ||= 1
    @fase_actual += 1
    actualizar_pasiva_boss!
  end

  # Interceptor anti-bug multi-hit
  alias boss_v21_execute_damage execute_damage
  def execute_damage(user)
    boss_v21_execute_damage(user)
    
    # Si llegó a 0 PV y aún le quedan sellos de reserva (sellos_actuales > 1)
    if boss? && dead? && sellos_actuales > 1 && !@procesando_transicion_boss
      @procesando_transicion_boss = true
      
      perder_sello_jefe!
      avanzar_fase_jefe!
      
      # Restauración completa inmediata
      self.hp = mhp
      remove_states_battle rescue nil
      
      # Limpiar flag de muerte en RGSS3
      remove_state(death_state_id)
      
      if SceneManager.scene_is?(Scene_Battle)
        SceneManager.scene.ejecutar_transicion_fase_boss(self)
      end
      
      @procesando_transicion_boss = false
    end
  end
end

#==============================================================================
# ■ Scene_Battle: Anuncios y Efectos de Fase
#==============================================================================
class Scene_Battle < Scene_Base
  def ejecutar_transicion_fase_boss(boss)
    try_play_boss_transition_fx(boss)

    if @log_window
      @log_window.add_text("¡#{boss.name} ruge y un Sello de Condena se hace añicos! (Sellos: #{boss.sellos_actuales})")
      @log_window.add_text("¡Entra en la FASE #{boss.fase_actual}! PV restaurados por completo.")
      @log_window.wait if @log_window.respond_to?(:wait)
      @log_window.clear if @log_window.respond_to?(:clear)
    end

    refresh_status
  end

  def try_play_boss_transition_fx(boss)
    begin
      RPG::SE.new(BossSystemConfig::SONIDO_GRITO, BossSystemConfig::VOLUMEN_SONIDO, BossSystemConfig::PITCH_SONIDO).play
    rescue
    end

    begin
      $game_troop.screen.start_flash(Color.new(180, 40, 40, 180), 30)
    rescue
    end

    if BossSystemConfig::ANIM_ROMPER_SELLO > 0 && $data_animations[BossSystemConfig::ANIM_ROMPER_SELLO]
      show_animation([boss], BossSystemConfig::ANIM_ROMPER_SELLO)
    end
  end
end

#==============================================================================
# ■ HUD / Interfaz de Combate: Visualización de Sellos del Jefe en Pantalla
#==============================================================================
class Sprite_BattlePanel
  alias boss_v21_draw_bar draw_bar unless method_defined?(:boss_v21_draw_bar)
  def draw_bar(bmp, y)
    boss_v21_draw_bar(bmp, y)
    
    if @battler.is_a?(Game_Enemy) && @battler.boss?
      draw_sellos_jefe_hud(bmp, y)
    end
  end

  def draw_sellos_jefe_hud(bmp, y)
    bx = 8
    by = y - 14
    max_s = @battler.sellos_max
    act_s = @battler.sellos_actuales

    bmp.font.size   = 12
    bmp.font.bold   = true
    bmp.font.shadow = true

    # Si tiene muchos sellos (ej. 20 o 40), formato compacto numérico
    if max_s > 8
      glifos = "◆ #{act_s}/#{max_s}"
    else
      glifos = ""
      max_s.times { |i| glifos << (i < act_s ? "◆ " : "◇ ") }
      glifos.strip!
    end

    c_glifo = act_s > 1 ? Color.new(245, 215, 60) : Color.new(255, 75, 75)
    bmp.font.color = c_glifo
    bmp.draw_text(bx, by, bmp.width - 16, 16, "Fase #{@battler.fase_actual} [#{glifos}]", 2)
    bmp.font.color = Color.new(255, 255, 255)
  end
end
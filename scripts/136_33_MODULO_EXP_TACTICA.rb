#==============================================================================
# ■ 33_MODULO_EXP_TACTICA (v3.1 - Blindaje Total contra nil en BattleManager)
#------------------------------------------------------------------------------
# Fecha de actualización: 21/11/2026
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
# Resolución: 640 x 480
#
# REGISTRO DE CAMBIOS:
# - v3.0: HUD centrado táctico y soporte de pausa manual.
# - v3.1: Blindaje anti-crash en BattleManager.battle_start ($game_system.battle_count ||= 0).
#==============================================================================

module ExpTacticaConfig
  PORCENTAJE_RESERVA      = 50
  PORCENTAJE_PC           = 25
  DIFERENCIA_MAX_PC       = 10
  MAX_SUBIDAS_POR_BATALLA = 2

  CATCHUP_BONUS_POR_NIVEL = 0.15
  CATCHUP_BONUS_MAXIMO    = 1.50

  EXP_BASE_POR_NIVEL      = 16
  MULT_JEFE               = 3.5
  MULT_ELITE              = 1.8

  VARIABLE_LEVEL_CAP      = 20
  DEFAULT_GLOBAL_CAP      = 110
end

#==============================================================================
# ■ Módulo de Gestión de Level Cap
#==============================================================================
module LevelCap
  def self.actual
    var_id = ExpTacticaConfig::VARIABLE_LEVEL_CAP
    if var_id > 0 && $game_variables && $game_variables[var_id] > 0
      return $game_variables[var_id]
    end

    if $game_map && $game_map.map_id > 0
      note = ""
      if $data_map && $data_map.respond_to?(:note) && !$data_map.note.to_s.empty?
        note = $data_map.note.to_s
      elsif defined?(ZonaEscalado)
        note = ZonaEscalado.map_note
      end

      if note =~ /\[(?:level_cap|max_nivel):\s*(\d+)\]/i
        return $1.to_i
      end
    end

    ExpTacticaConfig::DEFAULT_GLOBAL_CAP
  end
end

#==============================================================================
# ■ Game_Enemy (Cálculo Dinámico de EXP)
#==============================================================================
class Game_Enemy < Game_Battler
  alias exp_dinamica_base_exp exp
  def exp
    return 0 unless enemy

    note = enemy.note.to_s.gsub(/\r\n|\r|\n/, " ")
    return $1.to_i if note =~ Etiquetas.re("exp", Etiquetas::NUM)

    val_bd = exp_dinamica_base_exp
    return val_bd if val_bd > 0

    lvl = respond_to?(:level) ? level : 1
    factor_base = ExpTacticaConfig::EXP_BASE_POR_NIVEL

    es_jefe = (note =~ /\[(?:boss|jefe)\]/i)
    es_elite = (note =~ /\[elite\]/i) || (respond_to?(:nature_rare?) && nature_rare?)

    mult_rol = es_jefe ? ExpTacticaConfig::MULT_JEFE : (es_elite ? ExpTacticaConfig::MULT_ELITE : 1.0)

    bst = 300
    if note =~ Etiquetas.re("bst", Etiquetas::NUM)
      bst = $1.to_i
    elsif respond_to?(:dynamic_actor) && dynamic_actor.respond_to?(:bst_tag)
      bst = dynamic_actor.bst_tag
    end
    factor_bst = bst.to_f / 300.0

    exp_calculada = (lvl * factor_base * mult_rol * factor_bst).round
    if note =~ /\[exp_mult:\s*(\d+(?:\.\d+)?)\]/i
      exp_calculada = (exp_calculada * $1.to_f).round
    end

    [exp_calculada, 1].max
  end
end

#==============================================================================
# ■ COLA GLOBAL DE NOTIFICACIONES (Banner Superior + Stats Centradas)
#==============================================================================
module Sigil_LevelUpNotice
  @cola = []

  def self.push(datos)
    @cola << datos
  end

  def self.pop
    @cola.shift
  end

  def self.any?
    !@cola.empty?
  end

  def self.clear
    @cola.clear
  end
end

#==============================================================================
# ■ Game_Actor (Captura de Instantánea de Stats)
#==============================================================================
class Game_Actor < Game_Battler
  alias exp_tactica_v31_change_exp change_exp
  def change_exp(exp, show)
    last_level = @level
    old_stats = {}
    [0, 2, 3, 4, 5, 6, 7].each { |pid| old_stats[pid] = param(pid) }
    pts_antes = respond_to?(:puntos_talento_totales) ? puntos_talento_totales : 0

    exp_tactica_v31_change_exp(exp, false)

    delta_lvl = @level - last_level
    return unless delta_lvl > 0

    new_stats = {}
    [0, 2, 3, 4, 5, 6, 7].each { |pid| new_stats[pid] = param(pid) }
    pts_despues = respond_to?(:puntos_talento_totales) ? puntos_talento_totales : 0
    delta_pts = [pts_despues - pts_antes, 0].max

    return if $bloqueo_toast_subida

    if $game_party && $game_party.all_members.include?(self)
      if SceneManager.scene_is?(Scene_Battle)
        log = SceneManager.scene.instance_variable_get(:@log_window)
        if log
          txt_lvl = delta_lvl > 1 ? " (+#{delta_lvl} Nv.)" : ""
          log.add_text("▲ ¡#{name} alcanzó el Nivel #{level}#{txt_lvl}!")
          if delta_pts > 0
            t_p = delta_pts == 1 ? "+1 Punto de Sendero obtenido" : "+#{delta_pts} Puntos de Sendero obtenidos"
            log.add_text("★ ¡#{t_p}!")
          end
        end
      end

      Sigil_LevelUpNotice.push({
        :actor     => self,
        :old_lvl   => last_level,
        :new_lvl   => @level,
        :delta_lvl => delta_lvl,
        :old_stats => old_stats,
        :new_stats => new_stats,
        :delta_pts => delta_pts
      })
    end
  end

  def gain_exp_limitado(exp_amount)
    return if exp_amount <= 0
    cap_actual = LevelCap.actual
    return if level >= cap_actual

    lvl_actual = level
    lvl_max_permitido = [lvl_actual + ExpTacticaConfig::MAX_SUBIDAS_POR_BATALLA, cap_actual, max_level].min
    return if lvl_actual >= lvl_max_permitido

    exp_tope = exp_for_level(lvl_max_permitido)
    exp_filtrada = (self.exp + exp_amount >= exp_tope) ? (exp_tope - self.exp) : exp_amount

    change_exp(self.exp + exp_filtrada, true) if exp_filtrada > 0
  end

  def gain_exp_limitado_pc(exp_amount, tope_pc)
    return if exp_amount <= 0
    cap_actual = [tope_pc, LevelCap.actual].min
    return if level >= cap_actual

    lvl_actual = level
    lvl_max_permitido = [lvl_actual + ExpTacticaConfig::MAX_SUBIDAS_POR_BATALLA, cap_actual, max_level].min
    return if lvl_actual >= lvl_max_permitido

    exp_tope = exp_for_level(lvl_max_permitido)
    exp_filtrada = (self.exp + exp_amount >= exp_tope) ? (exp_tope - self.exp) : exp_amount

    change_exp(self.exp + exp_filtrada, false) if exp_filtrada > 0
  end

  def display_level_up(new_skills)
  end
end

#==============================================================================
# ■ BattleManager (Reparto Global & Salvaguarda Anti-Crash)
#==============================================================================
class << BattleManager
  alias exp_tactica_v31_battle_start battle_start
  def battle_start
    # Salvaguarda absoluta contra nil en battle_count
    if $game_system
      $game_system.battle_count ||= 0
    end

    @participantes_batalla = []
    if $game_party && $game_party.battle_members && $game_party.battle_members[0]
      registrar_participante($game_party.battle_members[0])
    end
    exp_tactica_v31_battle_start
  end

  def registrar_participante(actor)
    return unless actor && actor.is_a?(Game_Actor)
    @participantes_batalla ||= []
    @participantes_batalla << actor.id unless @participantes_batalla.include?(actor.id)
  end

  alias exp_tactica_v31_gain_exp gain_exp
  def gain_exp
    exp_base = $game_troop.exp_total
    return if exp_base <= 0

    repartir_exp_equipo(exp_base)
    repartir_exp_pc(exp_base)
  end

  def repartir_exp_equipo(exp_base)
    miembros = $game_party.all_members.compact.select(&:alive?)
    return if miembros.empty?

    suma_niveles = miembros.inject(0) { |sum, m| sum + m.level }
    nivel_promedio = [ (suma_niveles.to_f / miembros.size).round, 1 ].max

    miembros.each do |actor|
      next if actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?

      peleo = @participantes_batalla ? @participantes_batalla.include?(actor.id) : false
      tasa_base = peleo ? 1.0 : (ExpTacticaConfig::PORCENTAJE_RESERVA / 100.0)

      mult_catchup = 1.0
      if actor.level < nivel_promedio
        brecha = nivel_promedio - actor.level
        bonus = [brecha * ExpTacticaConfig::CATCHUP_BONUS_POR_NIVEL, ExpTacticaConfig::CATCHUP_BONUS_MAXIMO].min
        mult_catchup += bonus
      end

      exp_final = (exp_base * tasa_base * mult_catchup).round
      actor.gain_exp_limitado(exp_final) if exp_final > 0
    end
  end

  def repartir_exp_pc(exp_base)
    return unless $game_monster_box && !$game_monster_box.empty?
    return unless $game_party

    miembros = $game_party.all_members.compact
    return if miembros.empty?

    nivel_max_equipo = miembros.map(&:level).max || 1
    tope_nivel_pc = [nivel_max_equipo - ExpTacticaConfig::DIFERENCIA_MAX_PC, 1].max
    return if nivel_max_equipo <= ExpTacticaConfig::DIFERENCIA_MAX_PC

    tasa_pc = ExpTacticaConfig::PORCENTAJE_PC / 100.0

    $game_monster_box.compact.uniq.each do |actor_id|
      actor = $game_actors[actor_id]
      next unless actor
      next if actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?
      next if actor.level >= tope_nivel_pc

      mult_catchup = 1.0
      if actor.level < tope_nivel_pc
        brecha = tope_nivel_pc - actor.level
        bonus = [brecha * ExpTacticaConfig::CATCHUP_BONUS_POR_NIVEL, ExpTacticaConfig::CATCHUP_BONUS_MAXIMO].min
        mult_catchup += bonus
      end

      exp_pc = (exp_base * tasa_pc * mult_catchup).round
      actor.gain_exp_limitado_pc(exp_pc, tope_nivel_pc) if exp_pc > 0
    end
  end
end

#==============================================================================
# ■ 1. AVISO SUPERIOR (Window_SigilLevelNotice)
#==============================================================================
class Window_SigilLevelNotice < Window_Base
  attr_accessor :timer

  def initialize
    w = 430
    h = 64
    x = (Graphics.width - w) / 2
    y = 12
    super(x, y, w, h)
    self.z = 999
    self.opacity = 0
    self.contents_opacity = 0
    self.visible = false
    @timer = 0
    @dato_actual = nil
  end

  def standard_padding
    6
  end

  def update
    super
    if @timer > 0
      @timer -= 1
      if @timer > 125
        self.contents_opacity = [self.contents_opacity + 35, 255].min
      elsif @timer < 25
        self.contents_opacity = [self.contents_opacity - 12, 0].max
      end

      if @timer == 0
        cerrar
      end
    end
  end

  def mostrar(dato, duracion = 150)
    return unless dato
    @dato_actual = dato
    @timer = duracion
    self.contents_opacity = 0
    self.visible = true
    refresh
    Sound.play_recovery rescue nil
  end

  def cerrar
    self.visible = false
    self.contents_opacity = 0
    @timer = 0
    @dato_actual = nil
  end

  def refresh
    contents.clear
    return unless @dato_actual
    actor = @dato_actual[:actor]
    return unless actor

    w = contents_width
    h = contents_height

    contents.fill_rect(0, 0, w, h, Color.new(10, 12, 16, 240))
    contents.fill_rect(0, 0, w, 1, Color.new(212, 175, 55))
    contents.fill_rect(0, h - 1, w, 1, Color.new(212, 175, 55))
    contents.fill_rect(0, 0, 1, h, Color.new(212, 175, 55))
    contents.fill_rect(w - 1, 0, 1, h, Color.new(212, 175, 55))

    draw_cameo(actor, 6, 6)

    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 225, 90))

    delta_txt = @dato_actual[:delta_lvl] > 1 ? " (+#{@dato_actual[:delta_lvl]} Nv.)" : ""
    draw_text(60, 4, w - 66, 22, "▲ ¡#{actor.name} subió al Nivel #{actor.level}#{delta_txt}!")

    if @dato_actual[:delta_pts] > 0
      pts = @dato_actual[:delta_pts]
      t_pts = pts == 1 ? "+1 Punto de Sendero obtenido" : "+#{pts} Puntos de Sendero obtenidos"
      contents.font.size = 13
      change_color(Color.new(205, 125, 255))
      draw_text(60, 26, w - 66, 18, "★ #{t_pts}")
    else
      contents.font.size = 12
      change_color(Color.new(165, 180, 205))
      draw_text(60, 26, w - 66, 18, "Poder del alma y atributos incrementados")
    end
    change_color(normal_color)
  end

  def draw_cameo(actor, x, y)
    size = 40
    contents.fill_rect(x - 1, y - 1, size + 2, size + 2, Color.new(212, 175, 55))
    contents.fill_rect(x, y, size, size, Color.new(18, 22, 28))
    begin
      face = Cache.face(actor.face_name)
      src_rect = Rect.new((actor.face_index % 4) * 96, (actor.face_index / 4) * 96, 96, 96)
      dest_rect = Rect.new(x, y, size, size)
      contents.stretch_blt(dest_rect, face, src_rect)
    rescue
    end
  end
end

#==============================================================================
# ■ 2. CAJA DE ATRIBUTOS CENTRADA DEBAJO DEL BANNER (X: 160, Y: 82)
#==============================================================================
class Window_SigilSideStats < Window_Base
  attr_accessor :timer

  def initialize
    w = 320
    h = 250
    x = (Graphics.width - w) / 2
    y = 82
    super(x, y, w, h)
    self.z = 998
    self.opacity = 0
    self.contents_opacity = 0
    self.visible = false
    @timer = 0
    @dato_actual = nil
  end

  def standard_padding
    8
  end

  def update
    super
    if @timer > 0
      @timer -= 1
      if @timer > 125
        self.contents_opacity = [self.contents_opacity + 35, 255].min
      elsif @timer < 25
        self.contents_opacity = [self.contents_opacity - 12, 0].max
      end

      if @timer == 0
        cerrar
      end
    end
  end

  def mostrar(dato, duracion = 150)
    return unless dato
    @dato_actual = dato
    @timer = duracion
    self.contents_opacity = 0
    self.visible = true
    refresh
  end

  def cerrar
    self.visible = false
    self.contents_opacity = 0
    @timer = 0
    @dato_actual = nil
  end

  def refresh
    contents.clear
    return unless @dato_actual
    actor = @dato_actual[:actor]
    return unless actor

    w = contents_width
    h = contents_height

    contents.fill_rect(0, 0, w, h, Color.new(10, 12, 16, 235))
    contents.fill_rect(0, 0, w, 1, Color.new(70, 82, 98, 220))
    contents.fill_rect(0, h - 1, w, 1, Color.new(70, 82, 98, 220))
    contents.fill_rect(0, 0, 1, h, Color.new(70, 82, 98, 220))
    contents.fill_rect(w - 1, 0, 1, h, Color.new(70, 82, 98, 220))

    contents.font.size   = 13
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(225, 195, 115))
    draw_text(6, 2, w - 12, 18, "Atributos Desarrollados", 1)
    contents.fill_rect(4, 22, w - 8, 1, Color.new(70, 82, 98, 180))

    stats = [
      [0, "Salud (PV)"],
      [2, "Ataque"],
      [3, "Defensa"],
      [4, "Atq. Mág."],
      [5, "Def. Mág."],
      [6, "Velocidad"],
      [7, "Suerte"]
    ]

    stats.each_with_index do |data, i|
      param_id, label = data
      y_pos = 26 + (i * 20)

      val_act = @dato_actual[:new_stats][param_id] || actor.param(param_id)
      val_ant = @dato_actual[:old_stats][param_id] || val_act
      diff    = val_act - val_ant

      contents.font.size   = 12
      contents.font.bold   = true
      change_color(system_color)
      draw_text(6, y_pos, 95, 18, label)

      change_color(normal_color)
      contents.font.size = 13
      draw_text(125, y_pos, 45, 18, val_act.to_s, 2)

      if diff > 0
        col_gain = (param_id == 0) ? Color.new(120, 240, 140) : Color.new(255, 215, 80)
        change_color(col_gain)
        draw_text(w - 55, y_pos, 45, 18, "+#{diff}", 2)
      end
    end

    contents.fill_rect(4, h - 22, w - 8, 1, Color.new(70, 82, 98, 180))
    contents.font.size = 10
    contents.font.bold = false
    change_color(Color.new(155, 165, 175))

    es_manual = $game_system && $game_system.respond_to?(:sigil_opt_nivel_manual) && $game_system.sigil_opt_nivel_manual
    txt_pie = es_manual ? "[ENTER / C] Continuar" : "Auto-cierre activo"
    draw_text(4, h - 20, w - 8, 18, txt_pie, 1)
    change_color(normal_color)
  end
end

#==============================================================================
# ■ Integración en Scene_Map (Coexistencia Centrada & Control Manual/Fluido)
#==============================================================================
class Scene_Map < Scene_Base
  alias sigil_v31_notice_start start
  def start
    sigil_v31_notice_start
    @sigil_top_toast  = Window_SigilLevelNotice.new
    @sigil_side_stats = Window_SigilSideStats.new
    @espera_tecla_manual = 0
  end

  alias sigil_v31_notice_update update
  def update
    sigil_v31_notice_update

    es_manual = $game_system && $game_system.respond_to?(:sigil_opt_nivel_manual) && $game_system.sigil_opt_nivel_manual

    if @sigil_top_toast && @sigil_top_toast.visible && es_manual
      @espera_tecla_manual += 1 if @espera_tecla_manual < 10
      if @espera_tecla_manual >= 10 && (Input.trigger?(:C) || Input.trigger?(:B) || Input.trigger?(:A))
        Sound.play_ok
        @sigil_top_toast.cerrar
        @sigil_side_stats.cerrar
      end
      return
    end

    if @sigil_top_toast && !@sigil_top_toast.visible && Sigil_LevelUpNotice.any?
      dato = Sigil_LevelUpNotice.pop
      @espera_tecla_manual = 0
      duracion = es_manual ? 0 : 150
      @sigil_top_toast.mostrar(dato, duracion)
      @sigil_side_stats.mostrar(dato, duracion)
      if es_manual
        @sigil_top_toast.contents_opacity  = 255
        @sigil_side_stats.contents_opacity = 255
      end
    end
  end

  alias sigil_v31_notice_terminate terminate
  def terminate
    @sigil_top_toast.dispose if @sigil_top_toast
    @sigil_side_stats.dispose if @sigil_side_stats
    sigil_v31_notice_terminate
  end
end
# VERSIÓN 2.3 | 2026-10-14 | Sellos del Alma (Vidas), Insignia Élite ★ y Clonación Fiel
#==============================================================================
# ■ MODULO_CORE_MONSTRUOS
#------------------------------------------------------------------------------
# Scripts originales que agrupa:
#   0 Fijar Grafico Jugador    1 Clonar Monstruos      4 Enemigos Dinamicos
#   13 Naturalezas             14 IVs y Reroll         15 EVs
#   18 Sistema Hibrido de Escalado
#
# ORDEN EN EL EDITOR: Después de 00 BASE_ETIQUETAS.
#==============================================================================
#==============================================================================
# ETIQUETAS QUE USA (casilla NOTAS de la base de datos)
#   ENEMIGOS
#     [actor:N]          ID del actor (especie) del que toma estadísticas, tipos y habilidades
#     [nivel:N]          nivel fijo del enemigo        [nivel:A-B]  nivel al azar entre A y B
#     [clase_base:N]     ID de la clase base que se usa para el escalado de estadísticas
#     [ev_pv:N] [ev_ataque:N] [ev_defensa:N] [ev_atq_especial:N] [ev_def_especial:N]
#     [ev_velocidad:N]   EVs que entrega al ser derrotado
#   ACTORES (ESPECIES) Y ENEMIGOS
#     [bst:N]            BST del monstruo (sin etiqueta: DEFAULT_BST, 300)
#     [arquetipo:nombre] reparto de estadísticas (lista de nombres en ARQUETIPOS, más abajo)
#   OBJETOS
#     [reroll_naturaleza]   vuelve a sortear la naturaleza del monstruo
# El BALANCE de estadísticas y daño está en el módulo 19.


#=============================================================================
# ■■■  SECCION: 0 - Fijar Grafico Jugador
#=============================================================================
class Game_Player < Game_Character
  ID_ACTOR_JUGADOR = 1

  def refresh
    return unless ID_ACTOR_JUGADOR && $game_actors
    trainer = $game_actors[ID_ACTOR_JUGADOR]
    return unless trainer
    return if trainer.character_name.to_s.empty?
    @character_name  = trainer.character_name
    @character_index = trainer.character_index
  end

  def fijar_grafico(nombre, indice = 0)
    @character_name  = nombre
    @character_index = indice
  end
end

#=============================================================================
# ■■■  SECCION: 1 - Clonar Monstruos y Sellos de Condena (Vidas)
#=============================================================================
class Game_Actor < Game_Battler
  attr_accessor :passive_ability
  attr_accessor :random_skills
  attr_writer   :sellos_max
  attr_writer   :sellos_actuales

  alias passive_ability_setup setup
  def setup(actor_id)
    passive_ability_setup(actor_id)
    @passive_ability ||= assign_random_passive
    @random_skills   ||= assign_random_skill_pool
    init_sellos_alma
  end

  def init_sellos_alma
    @sellos_max = nature_rare? ? 4 : 3
    @sellos_actuales = @sellos_max
  end

  def sellos_max
    @sellos_max ||= (nature_rare? ? 4 : 3)
  end

  def sellos_actuales
    @sellos_actuales ||= sellos_max
  end

  def alma_quebrada?
    sellos_actuales <= 0
  end

  def perder_sello!
    return if alma_quebrada?
    @sellos_actuales = [sellos_actuales - 1, 0].max
  end

  def restaurar_sello(cant = 1)
    @sellos_actuales = [sellos_actuales + cant, sellos_max].min
  end

  def purificar_alma!
    @sellos_actuales = sellos_max
  end

  def assign_random_passive
    PassiveManager.sortear
  end
end

module MonsterCloner
  MAX_PARTY_SIZE = 4

  def self.rebuild_data_actors
    return unless $game_actors
    $game_actors.instance_variable_get(:@data).compact.each do |actor|
      next unless actor
      actor_id = actor.id
      unless $data_actors[actor_id]
        base_actor_id = actor.instance_variable_get(:@base_actor_id) || 1
        $data_actors[actor_id] = $data_actors[base_actor_id]
      end
    end
  end

  def self.capturar
    enemy = $game_troop.members.find { |e| e.alive? }
    return unless enemy

    actor_base_id = Etiquetas.leer_int(enemy.enemy.note, "actor") || 1
    base_class_id = enemy.respond_to?(:base_class_id) ? enemy.base_class_id : 1
    enemy_level   = enemy.respond_to?(:level) ? enemy.level : 1
    hp_rate       = enemy.mhp > 0 ? enemy.hp.to_f / enemy.mhp : 1.0

    passive = enemy.respond_to?(:passive_ability) ? enemy.passive_ability : nil
    nature  = enemy.respond_to?(:nature) ? enemy.nature : nil
    ivs     = enemy.respond_to?(:ivs) ? enemy.ivs : nil

    skills = nil
    if enemy.respond_to?(:dynamic_actor) && enemy.dynamic_actor
      skills = enemy.dynamic_actor.skills.map(&:id)
    elsif enemy.respond_to?(:skills)
      skills = enemy.skills.map(&:id)
    end

    rango          = enemy.respond_to?(:rango) ? enemy.rango : 0
    inscripciones  = (enemy.respond_to?(:dynamic_actor) && enemy.dynamic_actor.respond_to?(:inscripciones)) ? enemy.dynamic_actor.inscripciones.dup : []
    despertar_tipo = enemy.respond_to?(:despertar_type) ? enemy.despertar_type : nil

    clone_and_add(actor_base_id, enemy_level, base_class_id, enemy.enemy.name, hp_rate, passive, nature, ivs, skills, rango, inscripciones, despertar_tipo)
  end
  
  def self.clone_and_add(base_actor_id, level = nil, class_id = nil, custom_name = nil, hp_rate = nil, passive = nil, nature = nil, ivs = nil, skills = nil, rango = nil, inscripciones = nil, despertar_tipo = nil)
    base_actor = $data_actors[base_actor_id]
    return if base_actor.nil?

    $game_monster_box ||= []
    new_id = $data_actors.size + $game_party.all_members.size + $game_monster_box.size + 1
    $data_actors[new_id] = base_actor

    actor = Game_Actor.new(base_actor_id)
    actor.instance_variable_set(:@actor_id, new_id)
    actor.instance_variable_set(:@base_actor_id, base_actor_id)

    actor.name = custom_name if custom_name
    actor.change_class(class_id) if class_id && actor.respond_to?(:change_class)

    actor.passive_ability = passive || actor.assign_random_passive
    actor.nature = nature.dup if nature && actor.respond_to?(:nature=)
    actor.ivs = ivs.dup if ivs && actor.respond_to?(:ivs=)

    actor.rango = rango if rango && actor.respond_to?(:rango=)
    if inscripciones && actor.respond_to?(:inscripciones)
      actor.inscripciones.clear
      inscripciones.each { |ins| actor.inscripciones.push(ins) }
    end

    actor.despertar_type = despertar_tipo if despertar_tipo && actor.respond_to?(:despertar_type=)
    actor.change_level(level, false) if level

    # Inicialización limpia de Sellos de Alma
    actor.init_sellos_alma

    if hp_rate
      actor.hp = [(actor.mhp * hp_rate).round, 1].max
    else
      actor.recover_all
    end

    # Habilidades clonadas fielmente
    if skills && !skills.empty?
      actor.skills.dup.each { |s| actor.forget_skill(s.id) }
      skills.each { |skill_id| actor.learn_skill(skill_id) }
      actor.instance_variable_set(:@random_skills, skills.dup)
      actor.pending_skill_choices.clear if actor.respond_to?(:pending_skill_choices)
    else
      actor.assign_random_skill_pool(true)
    end

    $game_actors.instance_variable_get(:@data)[new_id] = actor

    if $game_party.all_members.size < MAX_PARTY_SIZE
      $game_party.instance_variable_get(:@actors).push(new_id)
      $game_player.refresh
      return 1
    else
      $game_monster_box.push(new_id)
      return 0
    end
  end

  def self.box_count
    $game_monster_box ||= []
    $game_monster_box.size
  end

  def self.deposit(party_index)
    return if $game_party.all_members.size <= 1
    return if party_index >= $game_party.all_members.size

    actor = $game_party.all_members[party_index]
    return if actor.nil?

    $game_monster_box ||= []
    $game_monster_box.push(actor.id)
    $game_party.remove_actor(actor.id)
    $game_player.refresh
  end

  def self.withdraw_first
    $game_monster_box ||= []
    return if $game_monster_box.empty?
    return if $game_party.all_members.size >= MAX_PARTY_SIZE

    actor_id = $game_monster_box.shift
    $game_party.instance_variable_get(:@actors).push(actor_id)
    $game_player.refresh
  end
end

class << DataManager
  alias monster_cloner_create_game_objects create_game_objects
  def create_game_objects
    monster_cloner_create_game_objects
    $game_monster_box = []
  end

  alias monster_cloner_make_save_contents make_save_contents
  def make_save_contents
    contents = monster_cloner_make_save_contents
    contents[:monster_box] = $game_monster_box || []
    contents
  end

  alias monster_cloner_load_game extract_save_contents
  def extract_save_contents(contents)
    monster_cloner_load_game(contents)
    $game_monster_box = contents[:monster_box] || []
    MonsterCloner.rebuild_data_actors
  end
end

#=============================================================================
# ■■■  SECCION: 4 - Enemigos Dinamicos
#=============================================================================
class Game_Enemy < Game_Battler
  attr_reader :dynamic_level

  alias dynamic_enemy_initialize initialize
  def initialize(index, enemy_id)
    dynamic_enemy_initialize(index, enemy_id)
    calculate_dynamic_level
    @dynamic_actor = nil
    @hp = mhp
    @mp = mmp
  end

  def level
    @dynamic_level || 1
  end

  def calculate_dynamic_level
    @dynamic_level = 1
    return unless enemy && enemy.note
    
    raw_note = enemy.note.to_s.gsub(/\r\n|\r|\n/, " ")
    if raw_note =~ Etiquetas.re("nivel", '(\d+)\s*(?:\.\.|-)\s*(\d+)')
      min_lvl = $1.to_i
      max_lvl = $2.to_i
      min_lvl, max_lvl = max_lvl, min_lvl if min_lvl > max_lvl
      @dynamic_level = rand(max_lvl - min_lvl + 1) + min_lvl
    elsif raw_note =~ Etiquetas.re("nivel", Etiquetas::NUM)
      lvl = $1.to_i
      @dynamic_level = lvl if lvl > 0
    end
  end

  def base_class_id
    return @base_class_id if @base_class_id
    @base_class_id = 1
    if enemy && enemy.note
      raw_note = enemy.note.to_s.gsub(/\r\n|\r|\n/, " ")
      if raw_note =~ Etiquetas.re("clase_base", Etiquetas::NUM)
        id = $1.to_i
        @base_class_id = id if $data_classes[id]
      end
    end
    @base_class_id
  end

  def actor_base_id
    return @actor_base_id if @actor_base_id
    @actor_base_id = 1
    if enemy && enemy.note
      raw_note = enemy.note.to_s.gsub(/\r\n|\r|\n/, " ")
      if raw_note =~ Etiquetas.re("actor", Etiquetas::NUM)
        id = $1.to_i
        @actor_base_id = id if $data_actors[id]
      end
    end
    @actor_base_id
  end

  def dynamic_actor
    return @dynamic_actor if @dynamic_actor
    actor = Game_Actor.new(actor_base_id)
    actor.change_class(base_class_id)
    actor.change_level(level, true)
    actor.assign_random_skill_pool(true) if actor.respond_to?(:assign_random_skill_pool)
    @dynamic_actor = actor
  end

  def passive_ability
    dynamic_actor.passive_ability
  end

  def param_base(param_id)
    return 0 unless param_id
    dynamic_actor.param(param_id)
  end

  def mhp; dynamic_actor.mhp; end
  def mmp; dynamic_actor.mmp; end

  # Insignia de estrella para enemigos Shiny / Élite en combate
  alias dynamic_enemy_name name
  def name
    n = dynamic_enemy_name
    nature_rare? ? "★ #{n}" : n
  end
end

#=============================================================================
# ■■■  SECCION: 13 - Naturalezas
#=============================================================================
module NaturalezaConfig
  STATS            = [2, 3, 4, 5, 6]
  MIN_PERCENT      = 10
  MAX_PERCENT      = 20
  MISMO_PORCENTAJE = false

  RARO_CHANCE      = 1.0
  RARO_PV          = 15      # +15% de salud máxima
  RARO_TINTE       = 60      # Desplazamiento en la rueda de color (1 a 359)

  COLOR_SUBE = Color.new(110, 180, 255)
  COLOR_BAJA = Color.new(255, 110, 110)
  COLOR_SELLOS = Color.new(245, 215, 60)
  COLOR_ROTO   = Color.new(160, 60, 60)
end

class Game_Actor < Game_Battler
  attr_writer :nature

  def nature
    @nature ||= roll_nature
  end

  def roll_nature
    cfg  = NaturalezaConfig
    up   = cfg::STATS.sample
    down = (cfg::STATS - [up]).sample || up
    span = [cfg::MAX_PERCENT - cfg::MIN_PERCENT, 0].max
    up_pct   = cfg::MIN_PERCENT + rand(span + 1)
    down_pct = cfg::MISMO_PORCENTAJE ? up_pct : cfg::MIN_PERCENT + rand(span + 1)
    rare     = (rand * 100) < cfg::RARO_CHANCE
    { :up => up,     :up_rate => up_pct / 100.0,
      :down => down, :down_rate => down_pct / 100.0,
      :rare => rare }
  end

  def nature_rare?
    nature[:rare] ? true : false
  end

  alias shiny_actor_name name
  def name
    n = shiny_actor_name
    (nature_rare? && !n.start_with?("★")) ? "★ #{n}" : n
  end

  def nature_direction(param_id)
    n = nature
    return :up   if param_id == n[:up]
    return :down if param_id == n[:down]
    nil
  end

  def nature_rate(param_id)
    n = nature
    rate = 1.0
    rate += n[:up_rate]   if param_id == n[:up]
    rate -= n[:down_rate] if param_id == n[:down]
    rate += NaturalezaConfig::RARO_PV / 100.0 if n[:rare] && param_id == 0
    rate
  end

  alias nature_param_rate param_rate
  def param_rate(param_id)
    nature_param_rate(param_id) * nature_rate(param_id)
  end
end

class Game_Enemy < Game_Battler
  def nature
    dynamic_actor.nature
  end

  def nature_rare?
    dynamic_actor.nature_rare?
  end

  def battler_hue
    hue   = @battler_hue.to_i
    shift = NaturalezaConfig::RARO_TINTE
    hue = (hue + shift) % 360 if shift != 0 && nature_rare?
    hue
  end
end

class Window_Base < Window
  def nature_stat_color(actor, param_id)
    dir = actor.respond_to?(:nature_direction) ? actor.nature_direction(param_id) : nil
    case dir
    when :up   then NaturalezaConfig::COLOR_SUBE
    when :down then NaturalezaConfig::COLOR_BAJA
    else normal_color
    end
  end
end

class Window_Status < Window_Selectable
  def draw_parameters(x, y)
    6.times do |i|
      param_id = i + 2
      yy = y + line_height * i
      change_color(system_color)
      draw_text(x, yy, 120, line_height, Vocab::param(param_id))
      change_color(nature_stat_color(@actor, param_id))
      draw_text(x + 120, yy, 36, line_height, @actor.param(param_id), 2)
    end
    
    yy = y + line_height * 6
    if @actor.respond_to?(:sellos_actuales)
      change_color(system_color)
      draw_text(x, yy, 100, line_height, "Sellos:")
      
      # Dibuja glifos ◆ (activos) y ◇ (rotos)
      glifos = ""
      @actor.sellos_max.times do |idx|
        glifos << (idx < @actor.sellos_actuales ? "◆ " : "◇ ")
      end
      
      color_glifos = @actor.alma_quebrada? ? NaturalezaConfig::COLOR_ROTO : NaturalezaConfig::COLOR_SELLOS
      change_color(color_glifos)
      draw_text(x + 85, yy, 90, line_height, glifos.strip)
    end
    
    change_color(normal_color)
  end
end

#=============================================================================
# ■■■  SECCION: 14 - IVs y Reroll
#=============================================================================
module IVConfig
  IV_MAX             = 31
  MAX_BONUS          = 5
  STATS              = [0, 2, 3, 4, 5, 6]
  RARO_PERFECTOS     = 3
  MOSTRAR_PORCENTAJE = false

  NIVELES = [
    [100, "Perfecto",  Color.new(255, 110, 255)],
    [ 80, "Excelente", Color.new(255, 215,   0)],
    [ 70, "Muy bueno", Color.new(110, 180, 255)],
    [ 60, "Bueno",     Color.new(120, 220, 120)],
    [ 40, "Normal",    Color.new(255, 255, 255)],
    [  0, "Flojo",     Color.new(160, 160, 160)]
  ]

  REROLL_TAG = Etiquetas.flag_re("reroll_naturaleza")
end

class Game_Actor < Game_Battler
  attr_writer :ivs

  def ivs
    @ivs ||= roll_ivs
  end

  def roll_ivs
    cfg = IVConfig
    values = {}
    cfg::STATS.each { |id| values[id] = rand(cfg::IV_MAX + 1) }
    if respond_to?(:nature_rare?) && nature_rare?
      cfg::STATS.sample(cfg::RARO_PERFECTOS).each { |id| values[id] = cfg::IV_MAX }
    end
    values
  end

  def iv_rate(param_id)
    v = ivs[param_id]
    return 1.0 unless v
    1.0 + (v.to_f / IVConfig::IV_MAX) * IVConfig::MAX_BONUS / 100.0
  end

  def iv_percent
    cfg = IVConfig
    total = 0
    cfg::STATS.each { |id| total += (ivs[id] || 0) }
    total * 100.0 / (cfg::IV_MAX * cfg::STATS.size)
  end

  def iv_rating(with_pct = IVConfig::MOSTRAR_PORCENTAJE)
    pct = iv_percent
    IVConfig::NIVELES.each do |min, nombre, color|
      if pct >= min
        texto = nombre
        texto = texto + " (#{pct.round}%)" if with_pct
        return [texto, color]
      end
    end
    ["Normal", Color.new(255, 255, 255)]
  end

  alias iv_param_rate param_rate
  def param_rate(param_id)
    iv_param_rate(param_id) * iv_rate(param_id)
  end

  def reroll_item?(item)
    (item.is_a?(RPG::Item) && item.note =~ IVConfig::REROLL_TAG) ? true : false
  end

  def reroll_nature
    old  = nature
    rare = old[:rare]
    nueva = old
    10.times do
      nueva = roll_nature
      break unless nueva[:up] == old[:up] && nueva[:down] == old[:down]
    end
    nueva[:rare] = rare
    @nature = nueva
    refresh
  end

  alias reroll_item_test item_test
  def item_test(user, item)
    return alive? if reroll_item?(item)
    reroll_item_test(user, item)
  end

  alias reroll_item_apply item_apply
  def item_apply(user, item)
    if reroll_item?(item)
      reroll_nature
    else
      reroll_item_apply(user, item)
    end
  end
end

class Game_Enemy < Game_Battler
  def ivs
    dynamic_actor.ivs
  end
end

class Window_Base < Window
  def draw_iv_rating(actor, x, y, label = "Potencial:", label_w = 100, value_w = 170, with_pct = nil)
    return unless actor && actor.respond_to?(:iv_rating)
    with_pct = IVConfig::MOSTRAR_PORCENTAJE if with_pct.nil?
    texto, color = actor.iv_rating(with_pct)
    change_color(system_color)
    draw_text(x, y, label_w, line_height, label)
    change_color(color)
    draw_text(x + label_w, y, value_w, line_height, texto)
    change_color(normal_color)
  end
end

class Window_RerollMessage < Window_Base
  def initialize
    w = 400
    super((Graphics.width - w) / 2, 96, w, fitting_height(3))
    self.z = 400
    self.visible = false
  end

  def show_confirm(actor)
    contents.clear
    name = actor ? actor.name : ""
    change_color(system_color)
    draw_text(0, 0, contents_width, line_height, "¿Re-sortear la naturaleza de", 1)
    change_color(normal_color)
    draw_text(0, line_height, contents_width, line_height, "#{name}?", 1)
    change_color(NaturalezaConfig::COLOR_BAJA)
    draw_text(0, line_height * 2, contents_width, line_height, "No se puede deshacer.", 1)
    change_color(normal_color)
    show
  end

  def show_result(actor)
    contents.clear
    n = actor.nature
    change_color(system_color)
    draw_text(0, 0, contents_width, line_height, "Nueva naturaleza de #{actor.name}:", 1)
    change_color(NaturalezaConfig::COLOR_SUBE)
    up_text = "#{Vocab::param(n[:up])}  +#{(n[:up_rate] * 100).round}%"
    draw_text(0, line_height, contents_width, line_height, up_text, 1)
    change_color(NaturalezaConfig::COLOR_BAJA)
    down_text = "#{Vocab::param(n[:down])}  -#{(n[:down_rate] * 100).round}%"
    draw_text(0, line_height * 2, contents_width, line_height, down_text, 1)
    change_color(normal_color)
    show
  end
end

class Window_RerollConfirm < Window_Command
  def initialize(y)
    super(0, y)
    self.x = (Graphics.width - width) / 2
    self.z = 400
    self.visible = false
    deactivate
  end

  def window_width
    400
  end

  def make_command_list
    add_command("Sí, re-sortear", :ok)
    add_command("No, cancelar",   :cancel)
  end
end

class Scene_ItemBase < Scene_MenuBase
  alias reroll_on_actor_ok on_actor_ok
  def on_actor_ok
    if reroll_confirm_needed?
      open_reroll_confirm
    else
      reroll_on_actor_ok
    end
  end

  def reroll_confirm_needed?
    it = item
    return false unless it.is_a?(RPG::Item) && it.note =~ IVConfig::REROLL_TAG
    item_usable?
  end

  def create_reroll_windows
    @reroll_msg_window     = Window_RerollMessage.new
    @reroll_confirm_window = Window_RerollConfirm.new(@reroll_msg_window.y + @reroll_msg_window.height)
    @reroll_confirm_window.set_handler(:ok,     method(:on_reroll_yes))
    @reroll_confirm_window.set_handler(:cancel, method(:on_reroll_no))
  end

  def open_reroll_confirm
    create_reroll_windows unless @reroll_confirm_window
    @reroll_result_timer = 0
    @reroll_target = $game_party.members[@actor_window.index]
    @reroll_msg_window.show_confirm(@reroll_target)
    @reroll_confirm_window.show
    @reroll_confirm_window.activate
    @reroll_confirm_window.select(0)
  end

  def close_reroll_confirm
    @reroll_confirm_window.hide
    @reroll_confirm_window.deactivate
    @reroll_msg_window.hide
  end

  def on_reroll_no
    close_reroll_confirm
    @actor_window.activate
  end

  def on_reroll_yes
    close_reroll_confirm
    actor = @reroll_target
    antes = actor ? actor.nature.dup : nil

    reroll_on_actor_ok

    if actor && antes && actor.nature == antes && actor.alive?
      Sound.play_use_item
      $game_party.consume_item(item)
      actor.reroll_nature
      @actor_window.refresh
      @item_window.redraw_current_item if @item_window
    end

    if actor && antes && actor.nature != antes
      @reroll_msg_window.show_result(actor)
      @reroll_result_timer = 150
    end

    if @actor_window.visible && !@actor_window.active && !(@item_window && @item_window.active)
      @actor_window.activate
    end
  end

  alias reroll_scene_update update
  def update
    reroll_scene_update
    if @reroll_result_timer && @reroll_result_timer > 0
      @reroll_result_timer -= 1
      @reroll_msg_window.hide if @reroll_result_timer == 0
    end
  end
end

#=============================================================================
# ■■■  SECCION: 15 - EVs
#=============================================================================
module EVConfig
  EV_MAX_STAT  = 100
  EV_MAX_TOTAL = 300
  MAX_BONUS    = 8

  DEFAULT_EV_ON_ANY_KILL = true
  DEFAULT_EV_MIN = 1
  DEFAULT_EV_MAX = 2

  TAG_MAP = {
    "ev_pv"           => 0,
    "ev_ataque"       => 2,
    "ev_defensa"      => 3,
    "ev_atq_especial" => 4,
    "ev_def_especial" => 5,
    "ev_velocidad"    => 6
  }
end

class Game_Actor < Game_Battler
  attr_writer :evs

  def evs
    @evs ||= {}
    EVConfig::TAG_MAP.each_value { |id| @evs[id] ||= 0 }
    @evs
  end

  def ev_total
    evs.values.inject(0) { |sum, v| sum + v }
  end

  def gain_ev(param_id, amount)
    return unless amount && amount > 0
    return unless evs.key?(param_id)
    room_stat  = EVConfig::EV_MAX_STAT - evs[param_id]
    room_total = EVConfig::EV_MAX_TOTAL - ev_total
    add = [amount, room_stat, room_total].min
    return if add <= 0
    evs[param_id] += add
  end

  def ev_rate(param_id)
    v = evs[param_id] || 0
    1.0 + (v.to_f / EVConfig::EV_MAX_STAT) * EVConfig::MAX_BONUS / 100.0
  end

  alias ev_param_rate param_rate
  def param_rate(param_id)
    ev_param_rate(param_id) * ev_rate(param_id)
  end
end

module EVSystem
  def self.award(enemy)
    return unless enemy && enemy.enemy && enemy.enemy.note
    target = $game_party.battle_members[0]
    return unless target.is_a?(Game_Actor) && target.alive?

    note = enemy.enemy.note.to_s
    encontro_etiqueta = false
    EVConfig::TAG_MAP.each do |tag, param_id|
      if note =~ Etiquetas.re(tag, Etiquetas::NUM)
        target.gain_ev(param_id, $1.to_i)
        encontro_etiqueta = true
      end
    end

    if !encontro_etiqueta && EVConfig::DEFAULT_EV_ON_ANY_KILL
      cantidad = EVConfig::DEFAULT_EV_MIN +
                 rand(EVConfig::DEFAULT_EV_MAX - EVConfig::DEFAULT_EV_MIN + 1)
      param_id = EVConfig::TAG_MAP.values.sample
      target.gain_ev(param_id, cantidad)
    end
  end
end

class Game_Enemy < Game_Battler
  alias ev_award_die die
  def die
    ev_award_die
    EVSystem.award(self)
  end
end

class Window_Status < Window_Selectable
  alias ev_draw_parameters draw_parameters
  def draw_parameters(x, y)
    ev_draw_parameters(x, y)
    return unless @actor.respond_to?(:evs)
    6.times do |i|
      param_id = i + 2
      yy = y + line_height * i
      change_color(system_color)
      draw_text(x + 160, yy, 76, line_height, "EV #{@actor.evs[param_id]}", 2)
    end
    change_color(normal_color)
  end
end

#=============================================================================
# ■■■  SECCION: 18 - Sistema Hibrido de Escalado
#=============================================================================
class Game_Actor < Game_Battler
  ARCHETYPES = {
    "tanque"                => [1.5, 0.8, 1.4, 0.7, 1.3, 0.7, 1.0],
    "glass_cannon"          => [0.8, 1.4, 0.7, 1.3, 0.7, 1.3, 0.9],
    "blissey"               => [1.8, 0.5, 0.4, 0.7, 1.5, 0.7, 1.0],
    "muro_fisico"           => [1.6, 0.5, 2.4, 0.5, 1.0, 0.5, 1.0],
    "muro_magico"           => [1.6, 0.5, 1.0, 0.5, 2.4, 0.5, 1.0],
    "resistente"            => [2.6, 0.9, 1.3, 0.9, 1.3, 0.3, 1.0],
    "coloso"                => [2.4, 1.7, 1.7, 0.4, 0.9, 0.2, 0.6],
    "defensor_contraataque" => [1.8, 1.3, 1.9, 0.4, 1.1, 0.5, 1.0],
    "berserker"             => [1.0, 1.5, 0.6, 0.6, 0.6, 1.1, 0.8],
    "mago_ofensivo"         => [0.9, 0.3, 0.6, 2.6, 0.6, 1.2, 0.8],
    "hibrido_ofensivo"      => [1.0, 1.6, 0.7, 1.6, 0.7, 1.1, 0.8],
    "asesino"               => [0.8, 1.3, 0.7, 0.6, 0.7, 1.4, 1.4],
    "fragil_certero"        => [0.7, 1.0, 0.6, 1.0, 0.6, 1.2, 1.6],
    "mago_de_batalla"       => [1.2, 0.6, 1.1, 1.5, 1.2, 0.9, 1.0],
    "brujo"                 => [1.5, 0.5, 1.0, 1.6, 1.4, 0.6, 1.0],
    "sabio"                 => [1.0, 0.4, 0.7, 1.4, 1.3, 1.4, 1.0],
    "luchador"              => [1.2, 1.4, 1.1, 0.5, 0.9, 1.0, 1.0],
    "espadachin"            => [1.0, 1.2, 0.9, 0.5, 0.9, 1.5, 1.2],
    "monje"                 => [1.1, 1.4, 0.7, 0.6, 1.5, 1.3, 1.0],
    "vanguardia"            => [1.2, 1.2, 1.3, 0.5, 0.8, 1.1, 1.0],
    "caballero_magico"      => [1.3, 1.1, 1.3, 1.1, 1.3, 0.8, 1.0],
    "velocista"             => [0.8, 1.3, 0.6, 0.8, 0.6, 2.4, 1.0],
    "cazador_de_velocidad"  => [0.6, 0.9, 0.4, 0.6, 0.4, 3.0, 1.6],
    "explorador"            => [0.8, 1.1, 0.6, 0.6, 0.6, 1.9, 1.5],
    "acrobata"              => [1.0, 0.9, 1.0, 0.8, 1.0, 1.6, 1.4],
    "hostigador"            => [1.1, 1.1, 1.0, 0.6, 1.0, 1.4, 1.2],
    "soporte"               => [1.2, 0.5, 1.2, 0.8, 1.4, 1.3, 1.6],
    "espectro"              => [1.0, 0.5, 0.9, 0.7, 1.6, 1.5, 1.9],
    "equilibrado"           => [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
    "todo_terreno"          => [1.1, 1.1, 1.1, 1.1, 1.1, 1.1, 1.1]
  }

  DEFAULT_ARCHETYPE = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
  DEFAULT_BST = 300

  CREC_BASE  = 0.55
  CREC_NIVEL = 0.20

  STAT_BASE_FLOOR = 5
  HP_FLOOR        = 120

  def archetype_note_text
    base_id = @base_actor_id || @actor_id || id
    base_data = $data_actors[base_id]
    base_data ? base_data.note.to_s : note.to_s
  end

  def bst_tag
    archetype_note_text =~ Etiquetas.re("bst", Etiquetas::NUM) ? $1.to_i : DEFAULT_BST
  end

  def archetype_tag
    archetype_note_text =~ Etiquetas.re("arquetipo", '([^\]>]+?)') ? $1.strip : nil
  end

  def archetype_multipliers
    ARCHETYPES[archetype_tag] || DEFAULT_ARCHETYPE
  end

  alias archetype_orig_param_base param_base
  def param_base(param_id)
    return archetype_orig_param_base(param_id) if param_id == 1

    idx = (param_id == 0) ? 0 : param_id - 1
    pesos = archetype_multipliers
    return archetype_orig_param_base(param_id) if idx < 0 || idx >= pesos.size

    peso = pesos[idx] || 1.0
    promedio_pesos = pesos.inject(0.0) { |suma, w| suma + w } / pesos.size
    promedio_pesos = 1.0 if promedio_pesos <= 0

    base_efectiva = bst_tag.to_f * (peso / promedio_pesos) / pesos.size

    multiplicador_nivel = CREC_BASE + CREC_NIVEL * level
    piso = (param_id == 0) ? HP_FLOOR : STAT_BASE_FLOOR

    (base_efectiva * multiplicador_nivel + piso).round
  end
end

#==============================================================================
# ■ Parche de Tinte Shiny para Monstruos Aliados
#==============================================================================
class Game_Actor < Game_Battler
  def battler_hue
    hue = (@battler_hue || 0).to_i
    shift = NaturalezaConfig::RARO_TINTE
    hue = (hue + shift) % 360 if shift != 0 && nature_rare?
    hue
  end
end
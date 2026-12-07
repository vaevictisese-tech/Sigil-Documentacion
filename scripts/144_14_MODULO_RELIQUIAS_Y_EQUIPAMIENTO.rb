# VERSIÓN 2.5 | 2026-10-15 | Versión Definitiva: Jefes por Pestañas, Exclusión OP y Anuncio
#==============================================================================
# ■ 14_MODULO_RELIQUIAS_Y_EQUIPAMIENTO
#------------------------------------------------------------------------------
# GUÍA RÁPIDA DE ETIQUETAS PARA LA CASILLA "NOTAS":
#------------------------------------------------------------------------------
# PARA OBJETOS (Armas / Armaduras en la Base de Datos):
#   [mod_atk:X], [mod_def:X], [mod_mat:X], [mod_mdf:X], [mod_agi:X], [mod_luk:X], [mod_hp:X]
#   [dano_infligido:X], [dano_recibido:X], [drenaje_turno:X], [cura_turno:X], [prioridad_turno1]
#   [exclusivo_jefe] o [no_aleatorio] -> Impide que este objeto salga por azar en monstruos normales
#
# PARA ENEMIGOS (En la Base de Datos - Jefes o Fijos):
#   [reliquia_arma:ID]     -> Fuerza al enemigo a portar el ARMA con ese ID exacto
#   [reliquia_armadura:ID] -> Fuerza al enemigo a portar la ARMADURA o TALISMAN con ese ID exacto
#   [jefe] o [boss]        -> Oculta el anuncio de reliquias al iniciar combate
#   [sin_reliquias]        -> Impide generación aleatoria
#==============================================================================

module ReliquiasConfig
  NOMBRES_RANURAS = ["Tormento", "Mortaja", "Talismán"]
  ETYPES_RANURAS  = [0, 3, 4]

  CHANCE_ENEMIGO_COMUN = 100 # Probabilidad de reliquia en monstruos normales
  CHANCE_ENEMIGO_RARO  = 100 # Probabilidad en Élites (★)

  COLOR_SUBE = Color.new(90, 205, 255)
  COLOR_BAJA = Color.new(255, 95, 95)
end

#==============================================================================
# ■ POOL Y SORTEO AUTOMÁTICO DE RELIQUIAS
#==============================================================================
module ReliquiaPool
  def self.reliquia?(item)
    return false unless item && item.note
    note_down = item.note.downcase
    note_down.include?("mod_") || note_down.include?("dano_") || 
    note_down.include?("drenaje_") || note_down.include?("cura_") || 
    note_down.include?("prioridad_")
  end

  def self.armas_reliquia
    lista = []
    return lista unless $data_weapons
    $data_weapons.each do |w|
      next if w && w.note && w.note =~ /\[(?:exclusivo_jefe|no_aleatorio)\]/i
      lista.push(w) if w && reliquia?(w)
    end
    lista
  end

  def self.mortajas_reliquia
    lista = []
    return lista unless $data_armors
    $data_armors.each do |a|
      next if a && a.note && a.note =~ /\[(?:exclusivo_jefe|no_aleatorio)\]/i
      if a && (a.etype_id == 1 || a.etype_id == 3) && reliquia?(a)
        lista.push(a)
      end
    end
    lista
  end

  def self.talismanes_reliquia
    lista = []
    return lista unless $data_armors
    $data_armors.each do |a|
      next if a && a.note && a.note =~ /\[(?:exclusivo_jefe|no_aleatorio)\]/i
      if a && a.etype_id == 4 && reliquia?(a)
        lista.push(a)
      end
    end
    lista
  end

  def self.equipar_enemigo(enemy)
    return if enemy.enemy.note =~ /\[sin_reliquias\]/i
    actor = enemy.dynamic_actor
    return unless actor

    equipado_manualmente = false

    # 1. Asignación manual de Armas [reliquia_arma:ID]
    enemy.enemy.note.scan(/\[reliquia_arma:\s*(\d+)\]/i) do |match|
      id = match[0].to_i
      item = $data_weapons[id]
      if item
        actor.force_change_equip(0, item)
        equipado_manualmente = true
      end
    end

    # 2. Asignación manual de Armaduras / Talismanes [reliquia_armadura:ID]
    enemy.enemy.note.scan(/\[reliquia_armadura:\s*(\d+)\]/i) do |match|
      id = match[0].to_i
      item = $data_armors[id]
      if item
        slot = (item.etype_id == 4) ? 2 : 1 # Slot 1 = Mortaja, Slot 2 = Talismán
        actor.force_change_equip(slot, item)
        equipado_manualmente = true
      end
    end

    return if equipado_manualmente

    # 3. Sorteo por probabilidad para monstruos normales / élites
    chance = enemy.nature_rare? ? ReliquiasConfig::CHANCE_ENEMIGO_RARO : ReliquiasConfig::CHANCE_ENEMIGO_COMUN
    return unless rand(100) < chance

    cantidad = enemy.nature_rare? ? (rand(100) < 40 ? 2 : 1) : 1
    slots_disponibles = [0, 1, 2].shuffle

    cantidad.times do
      slot = slots_disponibles.pop
      break unless slot
      item = pick_reliquia_para_slot(slot)
      actor.force_change_equip(slot, item) if item
    end

    actor.refresh
  end

  def self.pick_reliquia_para_slot(slot)
    case slot
    when 0 then armas_reliquia.sample
    when 1 then mortajas_reliquia.sample
    when 2 then talismanes_reliquia.sample
    else nil end
  end
end

#==============================================================================
# ■ LÓGICA DE ATRIBUTOS EN GAME_ACTOR
#==============================================================================
class Game_Actor < Game_Battler
  def equip_slots
    ReliquiasConfig::ETYPES_RANURAS
  end

  def equip_wtype_ok?(wtype_id); true; end
  def equip_atype_ok?(atype_id); true; end

  alias reliquias_change_equip change_equip unless method_defined?(:reliquias_change_equip)
  def change_equip(slot_id, item)
    if slot_id == 1 && item && (item.etype_id == 1 || item.etype_id == 3)
      return unless trade_item_with_party(item, equips[slot_id])
      @equips[slot_id].object = item
      refresh
      return
    end
    reliquias_change_equip(slot_id, item)
  end

  def reliquias_activas
    equips.compact
  end

  def reliquia_stat_mult(param_id)
    tag = case param_id
          when 0 then "mod_hp"
          when 2 then "mod_atk"
          when 3 then "mod_def"
          when 4 then "mod_mat"
          when 5 then "mod_mdf"
          when 6 then "mod_agi"
          when 7 then "mod_luk"
          else nil end
    return 1.0 unless tag

    mult = 1.0
    reliquias_activas.each do |item|
      next unless item && item.note
      if item.note =~ Etiquetas.re(tag, '([\d\.]+)')
        mult *= $1.to_f
      end
    end
    mult
  end

  alias reliquias_orig_param_rate param_rate unless method_defined?(:reliquias_orig_param_rate)
  def param_rate(param_id)
    reliquias_orig_param_rate(param_id) * reliquia_stat_mult(param_id)
  end

  def reliquia_dano_infligido_mult
    mult = 1.0
    reliquias_activas.each { |item| mult *= $1.to_f if item.note =~ Etiquetas.re("dano_infligido", '([\d\.]+)') }
    mult
  end

  def reliquia_dano_recibido_mult
    mult = 1.0
    reliquias_activas.each { |item| mult *= $1.to_f if item.note =~ Etiquetas.re("dano_recibido", '([\d\.]+)') }
    mult
  end

  def reliquia_prioridad_turno1?
    return false unless $game_troop && $game_troop.turn_count <= 1
    reliquias_activas.any? { |it| Etiquetas.flag?(it.note, "prioridad_turno1") }
  end
end

#==============================================================================
# ■ PROCESO DE DESGASTE Y CURACIÓN POR TURNO
#==============================================================================
class Game_Battler < Game_BattlerBase
  def procesar_efectos_turno_reliquias
    return unless alive?
    return unless respond_to?(:reliquias_activas)
    
    scene = SceneManager.scene_is?(Scene_Battle) ? SceneManager.scene : nil
    log = scene ? scene.instance_variable_get(:@log_window) : nil

    reliquias_activas.each do |it|
      next unless it && it.note
      
      if it.note =~ Etiquetas.re("drenaje_turno", Etiquetas::NUM)
        pct = $1.to_i / 100.0
        dano = [(mhp * pct).round, 1].max
        self.hp = [self.hp - dano, 1].max
        if log
          log.add_text("¡El sacrificio de #{it.name} hiere a #{name} en #{dano} PV!")
          log.wait if log.respond_to?(:wait)
          log.clear if log.respond_to?(:clear)
        end
        scene.refresh_status if scene && scene.respond_to?(:refresh_status)
      end

      if it.note =~ Etiquetas.re("cura_turno", Etiquetas::NUM)
        pct = $1.to_i / 100.0
        cura = [(mhp * pct).round, 1].max
        self.hp = [self.hp + cura, mhp].min
        if log
          log.add_text("¡#{it.name} restaura #{cura} PV a #{name}!")
          log.wait if log.respond_to?(:wait)
          log.clear if log.respond_to?(:clear)
        end
        scene.refresh_status if scene && scene.respond_to?(:refresh_status)
      end
    end
  end
end

#==============================================================================
# ■ PARIDAD ENEMIGA
#==============================================================================
class Game_Enemy < Game_Battler
  alias reliquias_enemy_initialize initialize
  def initialize(index, enemy_id)
    reliquias_enemy_initialize(index, enemy_id)
    if dynamic_actor && !@reliquias_generadas
      @reliquias_generadas = true
      ReliquiaPool.equipar_enemigo(self)
    end
  end

  def reliquias_activas
    dynamic_actor ? dynamic_actor.reliquias_activas : []
  end

  def reliquia_dano_infligido_mult
    dynamic_actor ? dynamic_actor.reliquia_dano_infligido_mult : 1.0
  end

  def reliquia_dano_recibido_mult
    dynamic_actor ? dynamic_actor.reliquia_dano_recibido_mult : 1.0
  end

  def reliquia_prioridad_turno1?
    dynamic_actor ? dynamic_actor.reliquia_prioridad_turno1? : false
  end

  def reliquias_secretas?
    return true if nature_rare?
    return true if enemy.note =~ /\[(?:jefe|boss)\]/i
    return true if enemy.note =~ /\[captura:\s*0\]/i
    false
  end
end

#==============================================================================
# ■ INTEGRACIÓN EN COMBATE Y ANUNCIO VISIBLE
#==============================================================================
class Game_Battler < Game_BattlerBase
  alias reliquias_item_element_rate item_element_rate unless method_defined?(:reliquias_item_element_rate)
  def item_element_rate(user, item)
    rate = reliquias_item_element_rate(user, item)
    rate *= user.reliquia_dano_infligido_mult if user.respond_to?(:reliquia_dano_infligido_mult)
    rate *= reliquia_dano_recibido_mult if respond_to?(:reliquia_dano_recibido_mult)
    rate
  end
end

class Scene_Battle < Scene_Base
  alias reliquias_scene_turn_start turn_start unless method_defined?(:reliquias_scene_turn_start)
  def turn_start
    if $game_troop.turn_count == 0
      anunciar_reliquias_combate_seguro
    end
    reliquias_scene_turn_start
  end

  def anunciar_reliquias_combate_seguro
    return unless @log_window
    $game_troop.members.each do |enemy|
      next unless enemy.alive?
      next if enemy.reliquias_secretas?
      
      reliquias = enemy.reliquias_activas
      if reliquias && !reliquias.empty?
        nombres = reliquias.map(&:name).join(", ")
        @log_window.add_text("¡#{enemy.name} porta #{nombres}!")
        @log_window.wait if @log_window.respond_to?(:wait)
      end
    end
  end
end

class << BattleManager
  alias reliquias_turn_end turn_end unless method_defined?(:reliquias_turn_end)
  def turn_end
    reliquias_turn_end
    $game_party.battle_members.each { |a| a.procesar_efectos_turno_reliquias if a.is_a?(Game_Actor) }
    $game_troop.members.each { |e| e.procesar_efectos_turno_reliquias if e.alive? }
  end

  alias reliquias_make_action_orders make_action_orders unless method_defined?(:reliquias_make_action_orders)
  def make_action_orders
    reliquias_make_action_orders
    return unless @action_battlers
    @action_battlers.sort! do |a, b|
      pa = (a.respond_to?(:reliquia_prioridad_turno1?) && a.reliquia_prioridad_turno1?) ? 1 : 0
      pb = (b.respond_to?(:reliquia_prioridad_turno1?) && b.reliquia_prioridad_turno1?) ? 1 : 0
      next(pb <=> pa) if pa != pb
      b.agi <=> a.agi
    end
  end
end

#==============================================================================
# ■ CANDADO DE CAPTURA
#==============================================================================
module MonsterCloner
  class << self
    alias reliquias_clean_clone_and_add clone_and_add unless method_defined?(:reliquias_clean_clone_and_add)
    def clone_and_add(*args)
      res = reliquias_clean_clone_and_add(*args)
      actor = $game_party.all_members.last
      if actor && actor.is_a?(Game_Actor)
        actor.equip_slots.size.times { |i| actor.equips[i].object = nil if actor.equips[i] }
        actor.refresh
      end
      res
    end
  end
end

#==============================================================================
# ■ REDISEÑO DE LA INTERFAZ DE EQUIPAMIENTO (Scene_Equip Dark Fantasy)
#==============================================================================
class Window_EquipItem < Window_ItemList
  alias reliquias_slot_include? include? unless method_defined?(:reliquias_slot_include?)
  def include?(item)
    return true if item == nil
    return false unless item.is_a?(RPG::EquipItem)
    return false if @slot_id < 0
    if @slot_id == 1 && item.is_a?(RPG::Armor)
      return (item.etype_id == 1 || item.etype_id == 3) && @actor.equippable?(item)
    end
    reliquias_slot_include?(item)
  end
end

class Window_EquipSlot < Window_Selectable
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  def item_max
    @actor ? @actor.equip_slots.size : 0
  end

  def item_height
    30
  end

  def draw_item(index)
    return unless @actor
    rect = item_rect_for_text(index)
    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true

    slot_nombre = ReliquiasConfig::NOMBRES_RANURAS[index] || "Reliquia"
    change_color(system_color)
    draw_text(rect.x + 4, rect.y, 85, rect.height, slot_nombre)

    item = @actor.equips[index]
    draw_item_name(item, rect.x + 90, rect.y, enable?(index), rect.width - 94)
    change_color(normal_color)
  end
end

class Window_EquipStatus < Window_Base
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  def window_width
    230
  end

  def refresh
    contents.clear
    return unless @actor
    contents.font.size   = 17
    contents.font.bold   = true
    contents.font.shadow = true
    draw_actor_name(@actor, 4, 0)
    
    6.times do |i|
      param_id = i + 2
      draw_item(4, 28 + (i * 24), param_id)
    end
  end

  def draw_item(x, y, param_id)
    contents.font.size   = 14
    contents.font.bold   = true
    contents.font.shadow = true

    label = case param_id
            when 2 then "Ataque"
            when 3 then "Defensa"
            when 4 then "Atq. Mág."
            when 5 then "Def. Mág."
            when 6 then "Velocidad"
            when 7 then "Suerte"
            else Vocab::param(param_id)
            end

    change_color(system_color)
    draw_text(x, y, 76, line_height, label)

    change_color(normal_color)
    draw_text(x + 78, y, 34, line_height, @actor.param(param_id), 2)

    change_color(Color.new(160, 170, 185))
    draw_text(x + 114, y, 16, line_height, "→", 1)

    if @temp_actor
      new_val = @temp_actor.param(param_id)
      diff = new_val - @actor.param(param_id)
      
      if diff > 0
        change_color(ReliquiasConfig::COLOR_SUBE)
      elsif diff < 0
        change_color(ReliquiasConfig::COLOR_BAJA)
      else
        change_color(normal_color)
      end
      draw_text(x + 132, y, 36, line_height, new_val, 2)
    end
    change_color(normal_color)
  end
end

class Window_EquipCommand < Window_HorzCommand
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  def make_command_list
    add_command("Equipar",     :equip)
    add_command("Quitar Todo", :clear)
  end

  def item_height
    28
  end

  def window_width
    Graphics.width - 200
  end
end
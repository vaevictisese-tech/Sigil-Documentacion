# VERSIÓN 3.2 | 2026-11-22 | Sincronización Dinámica de Awakening con Transmutación Rúnica
#==============================================================================
# ■ MODULO_DESPERTAR
#------------------------------------------------------------------------------
# Agrega el comando "Despertar" (tecla [R] al 100% de PH) y la pantalla "Estado".
# Al activarse emite un destello dorado, sonido arcano y detalla su efecto real.
# Muestra flechas tácticas ▲ / ▼ de buffs en combate sin delay de refresco.
# Tipografía nítida estilizada en las 3 columnas y caja de ayuda superior.
#
# REGISTRO DE CAMBIOS (v3.2):
# - despertar_type en Game_Actor y Game_Enemy ahora responde dinámicamente a la
#   variable @tipo_transmutado de la pasiva Transmutación Rúnica.
# - Al cambiar de tipo, el efecto de Despertar cambia inmediatamente al del
#   nuevo elemento (ej: Fuego -> Furia Ígnea; Viento -> Ráfaga).
#
# ORDEN EN EL EDITOR: Después de 08 UI_DARK_FANTASY_GLOBAL y 09 SISTEMA_PC.
#==============================================================================
#==============================================================================
# ETIQUETAS QUE USA (casilla NOTAS de la base de datos)
#   ACTORES (ESPECIES)
#     [tipo:Fuego]         tipo del monstruo; define su Awakening nativo
#==============================================================================

module DespertarConfig
  EFECTOS = {
    "Fuego" => {
      :nombre => "Furia Ígnea",
      :descripcion => "+30% de daño infligido por 3 turnos",
      :duracion => 3,
      :on_activate => lambda { |a| a.add_despertar_buff(:dano_mult, 1.3, 3) }
    },
    "Tierra" => {
      :nombre => "Piel de Roca",
      :descripcion => "+30% de reducción de daño recibido por 3 turnos",
      :duracion => 3,
      :on_activate => lambda { |a| a.add_despertar_buff(:reduccion, 0.3, 3) }
    },
    "Agua" => {
      :nombre => "Marea Vital",
      :descripcion => "Cura 40% de su HP máximo, al instante",
      :duracion => nil,
      :on_activate => lambda { |a| a.hp = [a.hp + (a.mhp * 0.4).round, a.mhp].min }
    },
    "Viento" => {
      :nombre => "Ráfaga",
      :descripcion => "Actúa siempre primero por 3 turnos",
      :duracion => 3,
      :on_activate => lambda { |a| a.add_despertar_buff(:prioridad, true, 3) }
    },
    "Luz" => {
      :nombre => "Bendición",
      :descripcion => "Cura estados dañinos + inmunidad a estados por 3 turnos",
      :duracion => 3,
      :on_activate => lambda { |a|
        st = a.states.find { |s| DespertarEffects.estado_danino?(s, a) }
        a.remove_state(st.id) if st
        a.add_despertar_buff(:inmune_estados, true, 3)
      }
    },
    "Oscuridad" => {
      :nombre => "Velo de Sombras",
      :descripcion => "-30% de precisión general del rival por 3 turnos",
      :duracion => 3,
      :on_activate => lambda { |a| DespertarEffects.cegar_rival(a, 0.3, 3) }
    },
    "Vacío" => {
      :nombre => "Barrera Nula",
      :descripcion => "Anula el próximo golpe que reciba (hasta 3 turnos)",
      :duracion => 3,
      :on_activate => lambda { |a| a.add_despertar_buff(:escudo, true, 3) }
    },
    "Psíquico" => {
      :nombre => "Sobrecarga Psíquica",
      :descripcion => "+35% daño mágico y drena 25% del daño como PV por 3 turnos",
      :duracion => 3,
      :on_activate => lambda { |a|
        a.add_despertar_buff(:dano_magico_mult, 1.35, 3)
        a.add_despertar_buff(:drenaje_psiquico, 0.25, 3)
      }
    },
    "Normal" => {
      :nombre => "Segundo Aire",
      :descripcion => "+15% a todas las estadísticas por 3 turnos",
      :duracion => 3,
      :on_activate => lambda { |a| a.add_despertar_buff(:todas_stats, 1.15, 3) }
    },
    "Espectro" => {
      :nombre => "Terror",
      :descripcion => "Aplica Miedo al rival: puede no actuar durante 3 turnos",
      :duracion => 3,
      :on_activate => lambda { |a| DespertarEffects.aplicar_miedo(a) }
    }
  }

  def self.for_type(tipo)
    EFECTOS[tipo]
  end
end

module Despertar
  def self.ph_value(battler)
    battler.respond_to?(:tp) ? battler.tp : 0
  end

  def self.ph_max(battler)
    battler.respond_to?(:max_tp) ? battler.max_tp : 100
  end

  def self.ph_full?(battler)
    ph_max(battler) > 0 && ph_value(battler) >= ph_max(battler)
  end

  def self.ph_consume_all!(battler)
    battler.tp = 0 if battler.respond_to?(:tp=)
  end

  def self.limpiar_efectos
    todos = $game_party.all_members.compact + $game_troop.members
    todos.each do |b|
      b.despertar_buffs.clear if b.respond_to?(:despertar_buffs)
    end
  end
end

module DespertarEffects
  def self.opponent_of(battler)
    battler.actor? ? $game_troop.members.find { |e| e.alive? } : $game_party.battle_members.first
  end

  def self.cegar_rival(a, reduccion, turnos)
    rival = opponent_of(a)
    rival.add_despertar_buff(:precision_penal, reduccion, turnos) if rival
  end

  def self.aplicar_miedo(a)
    rival = opponent_of(a)
    rival.add_despertar_buff(:miedo, true, 3) if rival
  end

  def self.id_danino?(state_id)
    return false if state_id == 1
    return PassiveConfig::ESTADOS_DANINOS.include?(state_id) if defined?(PassiveConfig)
    true
  end

  def self.estado_danino?(estado, battler)
    return false if estado.id == battler.death_state_id
    return PassiveConfig::ESTADOS_DANINOS.include?(estado.id) if defined?(PassiveConfig)
    !battler.estado_persistente?(estado)
  end

  def self.golpe_rival?(user, objetivo, item)
    return false unless item && item.damage && item.damage.type != 0
    return false if item.damage.recover?
    return false unless item.respond_to?(:for_opponent?) && item.for_opponent?
    !user.equal?(objetivo)
  end
end

class Game_Battler < Game_BattlerBase
  def despertar_buffs
    @despertar_buffs ||= {}
  end

  def add_despertar_buff(clave, valor, turnos)
    despertar_buffs[clave] = { :valor => valor, :turnos => turnos }
  end

  def despertar_buff(clave)
    b = despertar_buffs[clave]
    b ? b[:valor] : nil
  end

  def tick_despertar_buffs
    despertar_buffs.each_value { |b| b[:turnos] -= 1 }
    despertar_buffs.delete_if { |_clave, b| b[:turnos] <= 0 }
  end

  alias despertar_xparam xparam
  def xparam(xparam_id)
    valor = despertar_xparam(xparam_id)
    if xparam_id == 0
      penal = despertar_buff(:precision_penal)
      valor *= (1 - penal) if penal
    end
    valor
  end

  # Drenaje vampírico de Sobrecarga Psíquica
  alias despertar_execute_damage execute_damage
  def execute_damage(user)
    despertar_execute_damage(user)
    if user && user.respond_to?(:despertar_buff) && user.despertar_buff(:drenaje_psiquico)
      if @result.hp_damage > 0 && !user.equal?(self)
        drenado = (@result.hp_damage * user.despertar_buff(:drenaje_psiquico)).round
        if drenado > 0
          user.hp = [user.hp + drenado, user.mhp].min
          if SceneManager.scene_is?(Scene_Battle)
            log = SceneManager.scene.instance_variable_get(:@log_window)
            log.add_text("¡Sobrecarga Psíquica drena #{drenado} PV para #{user.name}!") if log
          end
        end
      end
    end
  end
end

class Game_Battler < Game_BattlerBase
  alias despertar_item_element_rate item_element_rate
  def item_element_rate(user, item)
    golpe = DespertarEffects.golpe_rival?(user, self, item)

    if golpe && despertar_buff(:escudo)
      despertar_buffs.delete(:escudo)
      return 0.0
    end

    rate = despertar_item_element_rate(user, item)

    if golpe
      if user.respond_to?(:despertar_buff)
        mult = user.despertar_buff(:dano_mult)
        rate *= mult if mult

        mult_mag = user.despertar_buff(:dano_magico_mult)
        if mult_mag && (item.magical? || (defined?(SkillPool) && SkillPool.magical?(item.id)))
          rate *= mult_mag
        end
      end

      reduccion = despertar_buff(:reduccion)
      rate *= (1 - reduccion) if reduccion
    end

    rate
  end
end

#==============================================================================
# ■ Game_Actor: Awakening Dinámico Compatible con Transmutación Rúnica
#==============================================================================
class Game_Actor < Game_Battler
  alias despertar_param_rate param_rate
  def param_rate(param_id)
    rate = despertar_param_rate(param_id)
    mult = despertar_buff(:todas_stats)
    rate *= mult if mult && param_id >= 2
    rate
  end

  def despertar_type
    # Si mutó de tipo por la pasiva, devuelve ese elemento; si no, el nativo
    if @tipo_transmutado && !@tipo_transmutado.empty?
      @tipo_transmutado
    else
      @despertar_type ||= (monster_types.first || "Normal")
    end
  end
  attr_writer :despertar_type
end

#==============================================================================
# ■ Game_Enemy: Awakening Dinámico Compatible con Transmutación Rúnica
#==============================================================================
class Game_Enemy < Game_Battler
  def despertar_type
    if @tipo_transmutado && !@tipo_transmutado.empty?
      @tipo_transmutado
    elsif dynamic_actor.respond_to?(:despertar_type)
      dynamic_actor.despertar_type
    else
      "Normal"
    end
  end
end

class << BattleManager
  alias despertar_turn_end turn_end
  def turn_end
    despertar_turn_end
    $game_party.battle_members.each do |b|
      b.tick_despertar_buffs if b.respond_to?(:tick_despertar_buffs)
    end
    $game_troop.members.each do |b|
      b.tick_despertar_buffs if b.alive? && b.respond_to?(:tick_despertar_buffs)
    end
  end
end

class << BattleManager
  alias despertar_make_action_orders make_action_orders
  def make_action_orders
    despertar_make_action_orders
    return unless @action_battlers

    @action_battlers.sort! do |a, b|
      pa = a.respond_to?(:despertar_buff) && a.despertar_buff(:prioridad) ? 1 : 0
      pb = b.respond_to?(:despertar_buff) && b.despertar_buff(:prioridad) ? 1 : 0
      next(pb <=> pa) if pa != pb
      if a.agi == b.agi
        rand(2) == 0 ? -1 : 1
      else
        b.agi <=> a.agi
      end
    end
  end
end

class Window_ActorCommand < Window_Command
  alias despertar_make_command_list make_command_list
  def make_command_list
    despertar_make_command_list
    return unless @actor
    add_command("Despertar", :despertar, Despertar.ph_full?(@actor))
  end
end

#=============================================================================
# ■ PARCHE DE INTERFAZ: Tipografía Nítida en las 3 Columnas y Flechas ▲ / ▼
#=============================================================================

# --- Columna 1: Lista de Monstruos del Equipo ---
class Window_PCMonsterList < Window_Selectable
  alias df_nitido_draw_item draw_item
  def draw_item(index)
    if SceneManager.scene_is?(Scene_Battle)
      actor = @data ? @data[index] : nil
      return unless actor
      rect = item_rect_for_text(index)
      contents.clear_rect(rect)

      contents.font.size   = 16
      contents.font.bold   = true
      contents.font.shadow = true

      change_color(normal_color)
      draw_text(rect.x + 4, rect.y, rect.width - 52, rect.height, actor.name)

      change_color(Color.new(212, 175, 55))
      draw_text(rect.x + rect.width - 48, rect.y, 44, rect.height, "Nv.#{actor.level}", 2)
      change_color(normal_color)
    else
      df_nitido_draw_item(index)
    end
  end
end

# --- Columna 2: Ficha Táctica Limpia en Combate ---
class Window_PCMonsterStatus < Window_Base
  def set_actor(actor)
    force_refresh = SceneManager.scene_is?(Scene_Battle) || (@actor != actor)
    @actor = actor
    refresh if force_refresh
  end

  alias despertar_orig_pc_refresh refresh
  def refresh
    if SceneManager.scene_is?(Scene_Battle)
      refresh_battle_overlay
    else
      despertar_orig_pc_refresh
    end
  end

  def refresh_battle_overlay
    contents.clear
    return unless @actor
    w = contents_width

    # 1. Nombre
    fuente_batalla(20)
    change_color(Color.new(255, 255, 255))
    draw_text(0, 2, w, 24, @actor.name, 1)

    # 2. Tipos
    y = 30
    tipos = DarkFantasyGlobalUI.get_battler_types(@actor) rescue ["Normal"]
    fuente_batalla(15)
    change_color(system_color)
    draw_text(8, y, 50, 20, "Tipo:")
    draw_monster_types(tipos, 58, y, w - 62)

    # 3. Pasiva con su descripción
    y += 24
    hab = @actor.respond_to?(:passive_ability) && @actor.passive_ability ? @actor.passive_ability.to_s : "Ninguna"
    fuente_batalla(15)
    change_color(system_color)
    draw_text(8, y, 62, 20, "Pasiva:")
    change_color(Color.new(255, 130, 130))
    draw_text(70, y, w - 74, 20, hab)
    y += 22
    desc = defined?(DarkFantasyPassives) ? DarkFantasyPassives.desc(hab) : ""
    fuente_batalla(13)
    change_color(Color.new(215, 222, 232))
    envolver_batalla(desc, w - 16).first(4).each_with_index do |linea, i|
      draw_text(8, y + i * 17, w - 16, 18, linea)
    end
    y += 4 * 17 + 4

    # 4. Divisor
    contents.fill_rect(8, y, w - 16, 1, Color.new(70, 82, 98, 200))
    y += 8

    # 5. Estadísticas con barras y flechas de buffs
    stats = [
      [2, "Ataque:"], [3, "Defensa:"], [4, "Atq. Mág.:"],
      [5, "Def. Mág.:"], [6, "Velocidad:"], [7, "Suerte:"]
    ]
    stats.each do |param_id, label|
      draw_battle_stat_row(param_id, label, y)
      y += 26
    end

    # 6. PV y PH
    y += 4
    draw_barra_batalla("PV", y, @actor.hp, @actor.mhp, hp_gauge_color1, hp_gauge_color2, "#{@actor.hp}/#{@actor.mhp}")
    y += 20
    draw_barra_batalla("PH", y, [@actor.tp, 100].min, 100, tp_gauge_color1, tp_gauge_color2, "#{[@actor.tp, 100].min}%")
  end

  def fuente_batalla(tam)
    contents.font.size   = tam
    contents.font.bold   = true
    contents.font.shadow = true
  end

  def envolver_batalla(texto, max_w)
    lineas = []
    actual = ""
    texto.to_s.gsub(/\r\n|\r|\n/, " ").split(" ").each do |palabra|
      prueba = actual.empty? ? palabra : "#{actual} #{palabra}"
      if contents.text_size(prueba).width > max_w
        lineas << actual
        actual = palabra
      else
        actual = prueba
      end
    end
    lineas << actual unless actual.empty?
    lineas
  end

  def draw_barra_batalla(etiqueta, y, valor, maximo, c1, c2, texto)
    w = contents_width
    fuente_batalla(14)
    change_color(system_color)
    draw_text(8, y, 30, 18, etiqueta)
    bx = 40
    bw = w - bx - 8
    contents.fill_rect(bx, y + 12, bw, 5, Color.new(20, 24, 30, 230))
    ratio = maximo > 0 ? [valor.to_f / maximo, 1.0].min : 0.0
    contents.gradient_fill_rect(bx, y + 12, (bw * ratio).to_i, 5, c1, c2) if ratio > 0
    change_color(normal_color)
    fuente_batalla(13)
    draw_text(bx, y - 2, bw, 16, texto, 2)
  end

  def draw_battle_stat_row(param_id, label, yy)
    w = contents_width
    fuente_batalla(15)
    change_color(system_color)
    draw_text(8, yy, 84, 22, label)

    buffs_arr = @actor.instance_variable_get(:@buffs)
    buff_stage = (buffs_arr && buffs_arr[param_id]) ? buffs_arr[param_id] : 0

    if buff_stage > 0
      change_color(Color.new(90, 205, 255))
      fuente_batalla(13)
      draw_text(92, yy, 28, 22, buff_stage > 1 ? "▲#{buff_stage}" : "▲", 0)
    elsif buff_stage < 0
      change_color(Color.new(255, 90, 90))
      fuente_batalla(13)
      draw_text(92, yy, 28, 22, buff_stage < -1 ? "▼#{buff_stage.abs}" : "▼", 0)
    end

    valor = @actor.param(param_id)
    c_stat = nature_stat_color(@actor, param_id) rescue normal_color

    bx = 122
    bw = [w - bx - 52, 20].max
    contents.fill_rect(bx, yy + 9, bw, 5, Color.new(20, 24, 30, 230))
    ratio = [valor / 200.0, 1.0].min
    relleno = Color.new(c_stat.red, c_stat.green, c_stat.blue, 200)
    contents.fill_rect(bx, yy + 9, (bw * ratio).to_i, 5, relleno)

    change_color(c_stat)
    fuente_batalla(17)
    draw_text(w - 48, yy, 42, 22, valor.to_s, 2)
    change_color(normal_color)
  end
end

# --- Columna 3: Lista de Ataques con Iconos alineados ---
class Window_BattleMonsterSkills < Window_Selectable
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  def initialize(x, y, width, height)
    super(x, y, width, height)
    @actor = nil
    @data = []
    self.opacity = 0
    create_dark_background if respond_to?(:create_dark_background)
  end

  def item_height
    26
  end

  def set_actor(actor)
    debe = (@actor != actor) || SceneManager.scene_is?(Scene_Battle)
    @actor = actor
    refresh if debe
    self.index = -1
  end

  def item
    @data && index >= 0 ? @data[index] : nil
  end

  def item_max
    @data ? @data.size : 0
  end

  def refresh
    make_item_list
    create_contents
    draw_all_items
  end

  def make_item_list
    @data = @actor ? @actor.skills : []
  end

  def draw_item(index)
    skill = @data[index]
    return unless skill
    rect = item_rect_for_text(index)
    contents.clear_rect(rect)

    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true

    tx = rect.x + 4
    if skill.icon_index > 0
      draw_icon(skill.icon_index, rect.x, rect.y + 1)
      tx += 26
    end

    if defined?(SkillPool) && SkillPool.ultimate?(skill)
      change_color(Color.new(245, 215, 60))
      nombre_txt = "★ #{skill.name}"
    else
      change_color(normal_color)
      nombre_txt = skill.name
    end

    draw_text(tx, rect.y, rect.width - (tx - rect.x), rect.height, nombre_txt)
    change_color(normal_color)
  end

  def update_help
    @help_window.set_item(item) if @help_window
  end
end

class Scene_Battle < Scene_Base
  alias despertar_create_all_windows create_all_windows
  def create_all_windows
    despertar_create_all_windows
    create_monster_status_windows
  end

  def create_monster_status_windows
    w_list   = [(Graphics.width * 0.265).to_i, 150].max
    w_status = [(Graphics.width * 0.39).to_i, 200].max
    w_skills = Graphics.width - w_list - w_status
    y_top    = 96
    h        = Graphics.height - y_top

    @mstatus_list   = Window_PCMonsterList.new(0, y_top, w_list, h)
    @mstatus_status = Window_PCMonsterStatus.new(w_list, y_top, w_status, h)
    @mstatus_skills = Window_BattleMonsterSkills.new(w_list + w_status, y_top, w_skills, h)
    @mstatus_skills.help_window = @help_window

    @mstatus_list.mode = :party
    
    [@mstatus_list, @mstatus_status, @mstatus_skills].each do |w|
      w.visible = false
      w.z = 250
      w.back_opacity = 240
    end

    @mstatus_list.deactivate
    @mstatus_list.set_handler(:ok,     method(:on_mstatus_list_ok))
    @mstatus_list.set_handler(:cancel, method(:on_monster_status_cancel))
    @mstatus_skills.set_handler(:cancel, method(:on_mstatus_skills_cancel))
    @mstatus_skills.set_handler(:pagedown, method(:mstatus_siguiente))
    @mstatus_skills.set_handler(:pageup,   method(:mstatus_anterior))
  end

  alias despertar_create_actor_command_window create_actor_command_window
  def create_actor_command_window
    despertar_create_actor_command_window
    @actor_command_window.set_handler(:despertar, method(:command_despertar))
    @actor_command_window.set_handler(:monster_status, method(:command_monster_status))
  end

  def command_despertar
    actor = BattleManager.actor
    if actor && Despertar.ph_full?(actor)
      efecto = DespertarConfig.for_type(actor.despertar_type)
      if efecto
        @actor_command_window.deactivate if @actor_command_window
        unless defined?(AwakeningFX) && AwakeningFX.reproducir(actor, actor.despertar_type)
          RPG::SE.new("Saint1", 90, 110).play rescue nil
          $game_troop.screen.start_flash(Color.new(255, 220, 80, 160), 20) rescue nil
        end

        efecto[:on_activate].call(actor)
        Despertar.ph_consume_all!(actor)

        if @log_window
          @log_window.add_text("¡#{actor.name} despierta su poder: #{efecto[:nombre]}!")
          @log_window.add_text("→ #{efecto[:descripcion]}")
          @log_window.wait
          @log_window.clear
        end
      end
    end
    @status_window.refresh if @status_window
    @actor_command_window.refresh
    @actor_command_window.activate
  end

  def command_monster_status
    @mstatus_status.instance_variable_set(:@actor, nil)
    @mstatus_skills.instance_variable_set(:@actor, nil)
    
    @mstatus_list.refresh
    @mstatus_list.select(0) if @mstatus_list.index < 0
    refresh_monster_status_detail
    
    actor = @mstatus_list.current_actor
    if @help_window && actor
      desp = actor.respond_to?(:despertar_type) ? actor.despertar_type : nil
      efecto = (desp && defined?(DespertarConfig)) ? DespertarConfig.for_type(desp) : nil
      if efecto
        @help_window.z = 300
        @help_window.show
        @help_window.contents.font.size   = 16
        @help_window.contents.font.bold   = true
        @help_window.contents.font.shadow = true
        texto = "Despertar (#{desp}): #{efecto[:nombre]}\nEfecto: #{efecto[:descripcion]}"
        @help_window.set_text(texto)
      else
        @help_window.set_text("Examina tu equipo. Presiona [Aceptar] para inspeccionar ataques.")
      end
    end

    [@mstatus_list, @mstatus_status, @mstatus_skills].each { |w| w.visible = true }
    @info_viewport.visible = false if @info_viewport
    @mstatus_list.activate
  end

  def on_mstatus_list_ok
    if @mstatus_skills.item_max > 0
      Sound.play_ok
      @mstatus_list.deactivate
      @mstatus_skills.activate
      @mstatus_skills.select(0)
    else
      Sound.play_buzzer
      @mstatus_list.activate
    end
  end

  def on_mstatus_skills_cancel
    Sound.play_cancel
    @mstatus_skills.unselect
    @mstatus_skills.deactivate
    command_monster_status
    @mstatus_list.activate
  end

  def mstatus_siguiente
    mstatus_cambiar(1)
  end

  def mstatus_anterior
    mstatus_cambiar(-1)
  end

  def mstatus_cambiar(paso)
    total = @mstatus_list.item_max
    if total > 1
      Sound.play_cursor
      @mstatus_list.select((@mstatus_list.index + paso) % total)
      refresh_monster_status_detail
    end
    @mstatus_skills.activate
    @mstatus_skills.select(0) if @mstatus_skills.item_max > 0
  end

  def on_monster_status_cancel
    Sound.play_cancel
    [@mstatus_list, @mstatus_status, @mstatus_skills].each { |w| w.visible = false }
    @mstatus_list.deactivate
    @mstatus_skills.deactivate
    
    if @help_window
      @help_window.clear
      @help_window.hide
      @help_window.z = 100
    end

    @info_viewport.visible = true if @info_viewport
    @actor_command_window.activate
  end

  def refresh_monster_status_detail
    actor = @mstatus_list.current_actor
    @mstatus_status.set_actor(actor)
    @mstatus_skills.set_actor(actor)
    
    if @help_window && actor && @mstatus_list.active
      desp = actor.respond_to?(:despertar_type) ? actor.despertar_type : nil
      efecto = (desp && defined?(DespertarConfig)) ? DespertarConfig.for_type(desp) : nil
      if efecto
        @help_window.contents.font.size   = 16
        @help_window.contents.font.bold   = true
        @help_window.contents.font.shadow = true
        texto = "Despertar (#{desp}): #{efecto[:nombre]}\nEfecto: #{efecto[:descripcion]}"
        @help_window.set_text(texto)
      end
    end
  end

  alias despertar_update update
  def update
    despertar_update
    refresh_monster_status_detail if @mstatus_list.active
  end
end

class << BattleManager
  alias despertar_battle_start battle_start
  def battle_start
    despertar_battle_start
    Despertar.limpiar_efectos
  end

  alias despertar_battle_end battle_end
  def battle_end(result)
    despertar_battle_end(result)
    Despertar.limpiar_efectos
  end
end

class Game_BattlerBase
  alias despertar_state_resist? state_resist?
  def state_resist?(state_id)
    if respond_to?(:despertar_buff) && despertar_buff(:inmune_estados) &&
       DespertarEffects.id_danino?(state_id)
      return true
    end
    despertar_state_resist?(state_id)
  end
end
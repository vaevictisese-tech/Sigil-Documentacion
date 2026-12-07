# VERSIÓN 2.1 | 2026-10-18 | Historial: nombres iguales en ambos bandos se colorean según quién actúa (módulo 21)
#==============================================================================
# ■ MODULO_MOTOR_COMBATE
#------------------------------------------------------------------------------
# Scripts originales:
#   5 Contador de Habilidades & Multi-Hit
#   10 Sistema de Relevo Dark Fantasy con Cameos, Historial y PH (50%)
#   16 Aprendizaje de Habilidades & Ranura Definitiva (Slot 6)
#   19 Piso de Acierto (95%)
#   20 Crítico según Suerte (1.5x)
#   21 Ritmo de Combate y Supresión de Fallos en Captura
#   22 Orden por Velocidad
#   23 Tipos Duales y Efectividad (MonsterTypes)
#   Combat Log Táctico y Caja de Batalla en Vivo Coloreada a 18pt
#   Gestión de Sellos protegida para que los capturados no pierdan vidas
#
# ORDEN EN EL EDITOR: Después de MODULO_CORE_MONSTRUOS.
#==============================================================================
#==============================================================================
# ETIQUETAS QUE USA (casilla NOTAS de la base de datos)
#   HABILIDADES
#     [tipo:Fuego]         tipo de la habilidad (también se acepta [elemento:Fuego])
#     [potencia:N]         potencia (define en qué nivel puede aprenderse y su reparto)
#     [categoria:estado]   la cuenta como habilidad de ESTADO en el sorteo (también [es_estado])
#     [definitiva]         es una Definitiva (también [ultimate]); ocupa el 6.º lugar
#     [max_usos:N]         usos máximos por descanso (PP)
#     [golpes:A-B]         cantidad de golpes al azar entre A y B
#   ESTADOS
#     [persistente]        no se quita al terminar el combate
#   OBJETOS
#     [restaurar_sello:N]  devuelve N sellos al monstruo
#     [romper_cadalso]     devuelve TODOS los sellos y lo revive (también [absolucion])
#     [capsula...]         ver módulo 12


#=============================================================================
# ■■■  SECCION: 5 - Contador de Habilidades y Multi-Hit
#=============================================================================
class Scene_Battle < Scene_Base
  alias custom_battle_start start
  alias custom_use_item use_item
  alias custom_terminate terminate

  def start
    custom_battle_start
    initialize_skill_uses
  end

  def initialize_skill_uses
    @skill_uses = {}
    $game_party.members.each do |actor|
      actor.skills.each do |skill|
        max_uses = get_max_skill_uses(skill)
        if max_uses > 0
          @skill_uses[actor.id] = {} if @skill_uses[actor.id].nil?
          @skill_uses[actor.id][skill.id] = max_uses
        end
      end
    end
  end

  def get_max_skill_uses(skill)
    if skill.note =~ Etiquetas.re("max_usos", Etiquetas::NUM)
      return $1.to_i
    end
    0
  end

  def use_item
    item = @subject.current_action.item
    consume_skill_use

    # Si la habilidad tiene la etiqueta [golpes:min..max]
    if item.is_a?(RPG::Skill) && item.note =~ /\[golpes:\s*(\d+)\s*(?:\.\.|-)\s*(\d+)\]/i
      min_g = $1.to_i
      max_g = $2.to_i

      tirada = rand(100)
      total_golpes = if min_g == 2 && max_g == 5
                       tirada < 35 ? 2 : (tirada < 70 ? 3 : (tirada < 85 ? 4 : 5))
                     else
                       rand(max_g - min_g + 1) + min_g
                     end

      @log_window.display_use_item(@subject, item)
      @subject.use_item(item)
      refresh_status
      targets = @subject.current_action.make_targets.compact
      show_animation(targets, item.animation_id)

      golpes_conectados = 0
      targets.each do |target|
        total_golpes.times do
          break if target.dead?
          invoke_item(target, item)
          golpes_conectados += 1
        end
      end

      if golpes_conectados > 1 && @log_window
        @log_window.add_text("¡Golpeó #{golpes_conectados} veces!")
        @log_window.wait if @log_window.respond_to?(:wait)
      end
    else
      custom_use_item
    end
  end

  def consume_skill_use
    return unless @skill_uses && @subject
    return unless @subject.is_a?(Game_Actor)
    action = @subject.current_action
    item = action ? action.item : nil
    return unless item.is_a?(RPG::Skill)
    table = @skill_uses[@subject.id]
    return unless table && table[item.id] && table[item.id] > 0
    table[item.id] -= 1
  end

  def terminate
    custom_terminate
    @skill_uses = nil
  end
end

class Window_BattleSkill < Window_SkillList
  def skill_uses_left(skill)
    return nil unless skill && @actor
    return nil unless SceneManager.scene.is_a?(Scene_Battle)
    uses_hash = SceneManager.scene.instance_variable_get(:@skill_uses)
    return nil unless uses_hash && uses_hash[@actor.id]
    uses_hash[@actor.id][skill.id]
  end

  alias custom_current_item_enabled? current_item_enabled?
  def current_item_enabled?
    left = skill_uses_left(item)
    return false if left && left <= 0
    custom_current_item_enabled?
  end

  alias custom_draw_item draw_item
  def draw_item(index)
    skill = @data[index]
    return unless skill
    left = skill_uses_left(skill)

    if left && skill.note =~ Etiquetas.re("max_usos", Etiquetas::NUM)
      max_uses = $1.to_i
      rect = item_rect_for_text(index)
      enabled = enable?(skill) && left > 0

      # 1. Medir espacio del contador (25/25)
      count_text = "(#{left}/#{max_uses})"
      contents.font.size = 18
      count_w = contents.text_size(count_text).width + 8

      # 2. Asignar ancho seguro al nombre para que nunca choque
      name_w = rect.width - count_w - 4

      # 3. Tipografía de 20pt nítida para nombres largos
      contents.font.size   = 20
      contents.font.bold   = true
      contents.font.shadow = true

      if SkillPool.ultimate?(skill)
        change_color(Color.new(245, 215, 60), enabled)
        if skill.icon_index > 0
          draw_icon(skill.icon_index, rect.x, rect.y, enabled)
          draw_text(rect.x + 24, rect.y, name_w - 24, rect.height, "★ #{skill.name}")
        else
          draw_text(rect.x, rect.y, name_w, rect.height, "★ #{skill.name}")
        end
      else
        draw_item_name(skill, rect.x, rect.y, enabled, name_w)
      end

      # 4. Dibujar contador a la derecha
      contents.font.size   = 18
      contents.font.bold   = false
      contents.font.shadow = true
      change_color(system_color, enabled)
      draw_text(rect.x + rect.width - count_w, rect.y, count_w, rect.height, count_text, 2)

      contents.font.size = Font.default_size
      change_color(normal_color)
      return
    end
    custom_draw_item(index)
  end
end

class Window_ActorCommand < Window_Command
  def make_command_list
    @list.clear
    add_command("Combate", :skill, true, 3)
    add_command("Estado", :monster_status)
    add_command("Objeto", :item)
  end
end

#=============================================================================
# ■■■  SECCION: 10 - Sistema de Relevo Dark Fantasy, Cameos, Historial y PH (50%)
#=============================================================================
class Game_Actors
  alias sigil_safe_actor_get [] unless method_defined?(:sigil_safe_actor_get)
  def [](actor_id)
    return nil unless actor_id.is_a?(Integer) && actor_id > 0
    sigil_safe_actor_get(actor_id)
  end
end

class Game_Party < Game_Unit
  alias sigil_safe_all_members all_members unless method_defined?(:sigil_safe_all_members)
  def all_members
    @actors.compact! if @actors
    sigil_safe_all_members
  end

  def battle_members
    all_members.compact[0, 1]
  end

  def all_dead?
    todos = all_members.compact
    !todos.any? { |m| m.alive? } && (in_battle || todos.empty?)
  end

  def reservas_vivas
    activo = battle_members[0]
    all_members.compact.select { |m| m != activo && m.alive? && (!m.respond_to?(:alma_quebrada?) || !m.alma_quebrada?) }
  end
end

class Game_Battler < Game_BattlerBase
  ESTADOS_PERSISTENTES = []

  def estado_persistente?(state)
    return true if ESTADOS_PERSISTENTES.include?(state.id)
    Etiquetas.flag?(state.note, "persistente")
  end

  def limpiar_buffs_tacticos
    @buffs.map! { 0 } if @buffs
    @buff_turns.clear if @buff_turns
  end

  def limpiar_estados_tacticos
    states.each do |st|
      next if st.id == death_state_id
      next if estado_persistente?(st)
      remove_state(st.id)
    end
  end

  def ejecutar_relevo_tactico(entrante = nil, forzado = false)
    return false unless is_a?(Game_Actor)
    return false unless $game_party.battle_members[0] == self

    if entrante
      return false if entrante == self || !entrante.alive?
      return false if entrante.respond_to?(:alma_quebrada?) && entrante.alma_quebrada?
      return false unless $game_party.all_members.include?(entrante)
    else
      entrante = $game_party.reservas_vivas[0]
      return false unless entrante
    end

    # --- TRANSFERENCIA DEL 50% DE PH AL RELEVAR ---
    ph_previo = self.tp
    ph_heredado = (ph_previo * 0.50).round
    self.tp = 0
    entrante.tp = [entrante.tp, ph_heredado].max

    if ph_heredado > 0 && SceneManager.scene_is?(Scene_Battle)
      log = SceneManager.scene.instance_variable_get(:@log_window)
      log.add_text("¡#{entrante.name} conserva #{ph_heredado}% de PH en el relevo!") if log
    end

    unless forzado
      limpiar_buffs_tacticos
      limpiar_estados_tacticos
    end

    party_actors = $game_party.instance_variable_get(:@actors)
    party_actors.compact!
    i = party_actors.index(id)
    j = party_actors.index(entrante.id)
    return false unless i && j
    party_actors[i], party_actors[j] = party_actors[j], party_actors[i]
    true
  end
end

# Control inquisitorial de muerte, pérdida de sellos y candado de capturas
class Game_Actor < Game_Battler
  alias sigil_sellos_add_new_state add_new_state unless method_defined?(:sigil_sellos_add_new_state)
  def add_new_state(state_id)
    sigil_sellos_add_new_state(state_id)
    # Candado estricto: solo pierde sellos si es el miembro ACTIVO del equipo que cae en combate
    if state_id == death_state_id && SceneManager.scene_is?(Scene_Battle)
      if $game_party && $game_party.battle_members[0] == self
        perder_sello!
        notificar_perdida_sello
      end
    end
  end

  def notificar_perdida_sello
    return unless SceneManager.scene_is?(Scene_Battle)
    log = SceneManager.scene.instance_variable_get(:@log_window)
    return unless log
    if alma_quebrada?
      log.add_text("¡El alma de #{name} colapsó en el cadalso!")
    else
      log.add_text("¡Un sello de #{name} se rompió! (Restan: #{sellos_actuales}/#{sellos_max})")
    end
  end

  alias sigil_sellos_item_test item_test unless method_defined?(:sigil_sellos_item_test)
  def item_test(user, item)
    if dead? && item.for_dead_friend?
      if alma_quebrada?
        es_milagro = item.note =~ /\[(?:romper_cadalso|absolucion)\]/i
        return false unless es_milagro
      end
    end
    sigil_sellos_item_test(user, item)
  end

  alias sigil_sellos_item_apply item_apply unless method_defined?(:sigil_sellos_item_apply)
  def item_apply(user, item)
    sigil_sellos_item_apply(user, item)
    if item.is_a?(RPG::Item)
      if item.note =~ /\[(?:romper_cadalso|absolucion)\]/i
        purificar_alma!
      elsif item.note =~ Etiquetas.re("restaurar_sello", Etiquetas::NUM)
        restaurar_sello($1.to_i)
      end
    end
  end

  alias sigil_sellos_recover_all recover_all unless method_defined?(:sigil_sellos_recover_all)
  def recover_all
    return if alma_quebrada?
    sigil_sellos_recover_all
  end
end

class << BattleManager
  alias relevo_order_battle_start battle_start unless method_defined?(:relevo_order_battle_start)
  def battle_start
    auto_enviar_primer_vivo
    relevo_order_battle_start
    @formacion_inicial_equipo = $game_party.instance_variable_get(:@actors).dup
  end

  def auto_enviar_primer_vivo
    return unless $game_party
    front = $game_party.battle_members[0]
    if front && (front.dead? || (front.respond_to?(:alma_quebrada?) && front.alma_quebrada?))
      primer_vivo = $game_party.all_members.find { |m| m && m.alive? && (!m.respond_to?(:alma_quebrada?) || !m.alma_quebrada?) }
      if primer_vivo
        party_actors = $game_party.instance_variable_get(:@actors)
        i = party_actors.index(primer_vivo.id)
        if i && i > 0
          party_actors[0], party_actors[i] = party_actors[i], party_actors[0]
          $game_player.refresh if $game_player
        end
      end
    end
  end

  alias relevo_order_battle_end battle_end unless method_defined?(:relevo_order_battle_end)
  def battle_end(result)
    restaurar_formacion_original if @formacion_inicial_equipo
    relevo_order_battle_end(result)
  end

  def restaurar_formacion_original
    return unless @formacion_inicial_equipo && $game_party
    party_actual = $game_party.instance_variable_get(:@actors)
    return unless party_actual

    ordenados = @formacion_inicial_equipo.select { |id| party_actual.include?(id) }
    nuevos_capturados = party_actual - @formacion_inicial_equipo
    party_actual.replace(ordenados + nuevos_capturados)
    party_actual.compact!
    $game_player.refresh if $game_player
    @formacion_inicial_equipo = nil
  end
end

class Sprite_Battler < Sprite_Base
  alias monster_solo_update update unless method_defined?(:monster_solo_update)
  def update
    monster_solo_update
    if @battler.is_a?(Game_Actor)
      self.visible = $game_party.battle_members.include?(@battler)
    end
  end
end

#=============================================================================
# ■ VENTANA DE RELEVO REDISEÑADA (Cameos Dark Fantasy y Acceso a Historial)
#=============================================================================
class Window_RelevoList < Window_Selectable
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  ELEMENT_COLORS = {
    "Fuego"     => Color.new(240,  96,  48),
    "Tierra"    => Color.new(190, 144,  80),
    "Agua"      => Color.new( 72, 140, 240),
    "Viento"    => Color.new( 60, 220, 100),
    "Luz"       => Color.new(255, 220,  60),
    "Oscuridad" => Color.new(150, 100, 190),
    "Vacío"     => Color.new( 90,  95, 130),
    "Psíquico"  => Color.new(250, 116, 180),
    "Normal"    => Color.new(140, 145, 155),
    "Espectro"  => Color.new(110, 205, 150)
  }

  def initialize(info_viewport)
    @info_viewport = info_viewport
    w = Graphics.width - 48
    h = Graphics.height - 60
    x = 24
    y = 30
    super(x, y, w, h)
    self.z = 300
    @data = []
    @forzado = false
    self.visible = false
    deactivate
  end

  def item_max
    @data ? @data.size : 0
  end

  def item_height
    62
  end

  def current_actor
    (@data && index >= 0) ? @data[index] : nil
  end

  def current_item_enabled?
    actor = current_actor
    return false unless actor
    return false if actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?
    actor.alive?
  end

  def cancel_enabled?
    !@forzado && handle?(:cancel)
  end

  # Atajo directo con tecla Shift para abrir el Historial de combate
  def process_handling
    return unless open? && active
    if Input.trigger?(:A) || (defined?(KeyboardDirect) && KeyboardDirect.trigger_r_or_shift?)
      Sound.play_ok
      call_handler(:combat_log)
      return
    end
    super
  end

  def setup(forzado = false)
    @forzado = forzado
    activo = $game_party.battle_members[0]
    @data = $game_party.all_members.compact.select { |m| m != activo }
    refresh
    idx = @data.index { |m| m.alive? && (!m.respond_to?(:alma_quebrada?) || !m.alma_quebrada?) } || 0
    select(idx)
  end

  def refresh
    create_contents
    draw_all_items
    draw_hint
  end

  def draw_item(index)
    actor = @data[index]
    return unless actor
    rect = item_rect(index)

    # 1. Medallón Cameo estilo Pantalla de Guardado (46x46)
    mx = rect.x + 8
    my = rect.y + 7
    draw_cameo_portrait(actor, mx, my)

    # 2. Nombre y Nivel
    name_x = mx + 56
    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true
    
    if actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?
      change_color(Color.new(255, 75, 75))
      draw_text(name_x, rect.y + 6, 130, 20, "#{actor.name} [CADALSO]")
    else
      change_color(normal_color)
      draw_text(name_x, rect.y + 6, 120, 20, actor.name)
    end

    change_color(Color.new(212, 175, 55))
    contents.font.size = 14
    draw_text(name_x + 125, rect.y + 7, 50, 18, "Nv.#{actor.level}")
    change_color(normal_color)

    # 3. Tipos elementales debajo del nombre
    types = actor.respond_to?(:monster_types) ? actor.monster_types : ["Normal"]
    change_color(system_color)
    contents.font.size = 13
    draw_text(name_x, rect.y + 30, 36, 18, "Tipo:")
    cur_x = name_x + 38
    types.each_with_index do |t, i|
      if i > 0
        change_color(normal_color)
        draw_text(cur_x, rect.y + 30, 14, 18, " / ")
        cur_x += 14
      end
      contents.font.color = ELEMENT_COLORS[t] || normal_color
      tw = contents.text_size(t).width
      draw_text(cur_x, rect.y + 30, tw + 2, 18, t)
      cur_x += tw + 4
    end
    change_color(normal_color)

    # 4. Sellos del Alma (esquina superior derecha)
    if actor.respond_to?(:sellos_actuales)
      glifos = ""
      actor.sellos_max.times { |i| glifos << (i < actor.sellos_actuales ? "◆ " : "◇ ") }
      c_sello = actor.alma_quebrada? ? Color.new(255, 75, 75) : Color.new(245, 215, 60)
      contents.font.size   = 14
      contents.font.bold   = true
      contents.font.shadow = true
      change_color(c_sello)
      draw_text(rect.x + rect.width - 92, rect.y + 6, 84, 18, glifos.strip, 2)
      change_color(normal_color)
    end

    # 5. Barra de HP Táctica Oscura con números dentro
    bar_w = 140
    bar_x = rect.x + rect.width - bar_w - 8
    bar_y = rect.y + 30
    draw_sleek_hp_bar(actor, bar_x, bar_y, bar_w, 14)
  end

  def draw_cameo_portrait(actor, mx, my)
    mw = 46
    mh = 46
    border_color = (actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?) ? Color.new(220, 50, 50) : Color.new(212, 175, 55)

    contents.fill_rect(mx - 2, my - 2, mw + 4, mh + 4, Color.new(7, 9, 12))
    contents.fill_rect(mx - 1, my - 1, mw + 2, mh + 2, border_color)
    contents.fill_rect(mx, my, mw, mh, Color.new(18, 22, 28))

    begin
      face = Cache.face(actor.face_name)
      # Corrección de dibujo: actor.face_index garantizado
      src_rect  = Rect.new((actor.face_index % 4) * 96, (actor.face_index / 4) * 96, 96, 96)
      dest_rect = Rect.new(mx, my, mw, mh)
      contents.stretch_blt(dest_rect, face, src_rect)
    rescue
    end

    rivet = border_color
    contents.fill_rect(mx, my, 4, 1, rivet); contents.fill_rect(mx, my + 1, 1, 3, rivet)
    contents.fill_rect(mx + mw - 4, my, 4, 1, rivet); contents.fill_rect(mx + mw - 1, my + 1, 1, 3, rivet)
    contents.fill_rect(mx, my + mh - 1, 4, 1, rivet); contents.fill_rect(mx, my + mh - 4, 1, 3, rivet)
    contents.fill_rect(mx + mw - 4, my + mh - 1, 4, 1, rivet); contents.fill_rect(mx + mw - 1, my + mh - 4, 1, 3, rivet)
  end

  def draw_sleek_hp_bar(actor, bx, by, bw, bh)
    contents.fill_rect(bx - 1, by - 1, bw + 2, bh + 2, Color.new(80, 92, 108, 240))
    contents.fill_rect(bx, by, bw, bh, Color.new(14, 16, 21, 230))

    rate = actor.mhp > 0 ? actor.hp.to_f / actor.mhp : 0.0
    fill = (bw * rate).to_i
    if fill > 0
      if rate > 0.5
        c1 = Color.new(45, 210, 75);  c2 = Color.new(15, 125, 40)
      elsif rate > 0.2
        c1 = Color.new(240, 185, 35); c2 = Color.new(160, 110, 15)
      else
        c1 = Color.new(240, 50, 50);  c2 = Color.new(140, 15, 15)
      end
      contents.gradient_fill_rect(bx, by, fill, bh, c1, c2)
      contents.fill_rect(bx, by, fill, 1, Color.new(255, 255, 255, 75))
    end

    contents.font.size   = 11
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 255, 255))
    contents.draw_text(bx, by - 1, bw, bh + 2, "#{actor.hp}/#{actor.mhp}", 1)
  end

  def draw_hint
    y = contents.height - line_height
    contents.font.size   = 13
    contents.font.bold   = true
    contents.font.shadow = true

    change_color(system_color)
    texto = @forzado ? "¡Tu monstruo cayó! Elegí quién entra." : "Elegí quién entra al combate."
    draw_text(8, y, 240, line_height, texto, 0)

    change_color(Color.new(90, 195, 255))
    draw_text(contents.width - 190, y, 182, line_height, "[Shift] Ver Historial", 2)
    change_color(normal_color)
  end

  def show
    @info_viewport.visible = false if @info_viewport
    super
  end

  def hide
    @info_viewport.visible = true if @info_viewport
    super
  end
end

class Window_ActorCommand < Window_Command
  alias monster_relevo_make_command_list make_command_list unless method_defined?(:monster_relevo_make_command_list)
  def make_command_list
    monster_relevo_make_command_list
    add_command("Relevo", :relevo, $game_party.reservas_vivas.size > 0) if @actor
  end
end

class Scene_Battle < Scene_Base
  alias monster_relevo_create_all_windows create_all_windows unless method_defined?(:monster_relevo_create_all_windows)
  def create_all_windows
    monster_relevo_create_all_windows
    create_relevo_window
  end

  def create_relevo_window
    @relevo_window = Window_RelevoList.new(@info_viewport)
    @relevo_window.set_handler(:ok,         method(:on_relevo_ok))
    @relevo_window.set_handler(:cancel,     method(:on_relevo_cancel))
    @relevo_window.set_handler(:combat_log, method(:on_relevo_combat_log))
  end

  alias monster_relevo_create_actor_command_window create_actor_command_window unless method_defined?(:monster_relevo_create_actor_command_window)
  def create_actor_command_window
    monster_relevo_create_actor_command_window
    @actor_command_window.set_handler(:relevo, method(:command_relevo))
  end

  def command_relevo
    @relevo_window.setup(false)
    @relevo_window.show.activate
  end

  def on_relevo_combat_log
    entries = respond_to?(:combat_log_entries) ? combat_log_entries : []
    @relevo_window.hide
    @relevo_window.deactivate
    @combat_log_from_relevo = true
    @combat_log_window.setup(entries)
    @combat_log_window.show.activate
  end

  def on_relevo_ok
    elegido = @relevo_window.current_actor
    if @relevo_forzado
      caido = $game_party.battle_members[0]
      if caido && elegido && caido.ejecutar_relevo_tactico(elegido, true)
        @relevo_window.hide
        @status_window.refresh if @status_window
        terminar_relevo_forzado
      else
        Sound.play_buzzer
        @relevo_window.activate
      end
    else
      actor = BattleManager.actor
      if actor && elegido && actor.ejecutar_relevo_tactico(elegido)
        @relevo_window.hide
        @status_window.refresh if @status_window
        next_command
      else
        Sound.play_buzzer
        @relevo_window.activate
      end
    end
  end

  def on_relevo_cancel
    @relevo_window.hide
    @actor_command_window.activate
  end

  def relevo_forzado_necesario?
    return false if scene_changing?
    front = $game_party.battle_members[0]
    front && front.dead? && !$game_party.reservas_vivas.empty?
  end

  def abrir_relevo_forzado
    @relevo_forzado = true
    @relevo_window.setup(true)
    @relevo_window.show.activate
  end

  def terminar_relevo_forzado
    @relevo_forzado = false
    if @relevo_reanudar_turno
      @relevo_reanudar_turno = false
      monster_relevo_start_party_command_selection
    end
  end

  alias monster_relevo_process_action_end process_action_end unless method_defined?(:monster_relevo_process_action_end)
  def process_action_end
    monster_relevo_process_action_end
    return if @relevo_forzado
    return unless BattleManager.in_turn?
    if relevo_forzado_necesario?
      @relevo_reanudar_turno = false
      abrir_relevo_forzado
    end
  end

  alias monster_relevo_process_action process_action unless method_defined?(:monster_relevo_process_action)
  def process_action
    return if @relevo_forzado
    monster_relevo_process_action
  end

  alias monster_relevo_start_party_command_selection start_party_command_selection unless method_defined?(:monster_relevo_start_party_command_selection)
  def start_party_command_selection
    if !@relevo_forzado && relevo_forzado_necesario?
      @relevo_reanudar_turno = true
      abrir_relevo_forzado
    else
      monster_relevo_start_party_command_selection
    end
  end

  alias monster_relevo_terminate terminate unless method_defined?(:monster_relevo_terminate)
  def terminate
    BattleManager.restaurar_formacion_original if BattleManager.respond_to?(:restaurar_formacion_original)
    monster_relevo_terminate
  end
end

#=============================================================================
# ■■■  SECCION: 16 y 25 - Reparto de Habilidades y Ranura Definitiva (Slot 6)
#=============================================================================
module SkillGrowthConfig
  POWER_LEVEL_RANGE = {
    14 => 1..15,
    18 => 15..35,
    35 => 1..15,
    50 => 10..28,
    70 => 22..42,
    90 => 35..99,
    95 => 35..99
  }

  INITIAL_STAB       = 2
  INITIAL_RANDOM     = 2
  INITIAL_STATE      = 1

  MAX_SKILLS         = 5
  LEARN_INTERVAL     = 5
  STAB_LEARN_CHANCE  = 40
  STATE_LEARN_CHANCE = 20

  AUTO_DETECTAR_ESTADO = true
  LEARN_MODE           = :ask
end

module SkillPool
  def self.build_cache
    return if @built
    @info = {}
    $data_skills.compact.each do |skill|
      note  = skill.note.to_s
      power = Etiquetas.leer_int(note, "potencia")
      state = Etiquetas.leer(note, "categoria").to_s.downcase == "estado"
      state = true if Etiquetas.flag?(note, "es_estado")
      ultimate = Etiquetas.flag?(note, "definitiva") || note =~ /\[definitiva\]/i || note =~ /\[ultimate\]/i
      
      in_system = power || state || ultimate
      next unless in_system
      if SkillGrowthConfig::AUTO_DETECTAR_ESTADO && (skill.damage.none? || skill.damage.type == 0)
        state = true unless ultimate
      end
      type = Etiquetas.leer(note, "tipo")
      type = MonsterTypes.canon(type) if type && !type.empty?
      type = "Normal" if type.nil? || type.empty?

      is_phys = skill.physical? || (skill.damage.formula.to_s =~ /a\.atk/i && !(skill.damage.formula.to_s =~ /a\.mat/i))
      is_mag  = skill.magical?  || (skill.damage.formula.to_s =~ /a\.mat/i && !(skill.damage.formula.to_s =~ /a\.atk/i))
      is_phys = true if !is_phys && !is_mag

      @info[skill.id] = { :power => power || 0, :has_power => !power.nil?,
                          :state => state, :ultimate => ultimate, :type => type,
                          :physical => is_phys, :magical => is_mag }
    end
    @built = true
  end

  def self.info(skill_id)
    build_cache
    @info[skill_id]
  end

  def self.tagged?(skill)
    return false unless skill
    !info(skill.id).nil?
  end

  def self.ultimate?(skill)
    return false unless skill
    i = info(skill.id)
    i ? i[:ultimate] : false
  end

  def self.power(skill)
    i = info(skill.id)
    i ? i[:power] : 0
  end

  def self.skill_type(skill_id)
    i = info(skill_id)
    i ? i[:type] : "Normal"
  end

  def self.state?(skill)
    return false unless skill
    i = info(skill.id)
    i ? i[:state] : false
  end

  def self.physical?(skill_id)
    i = info(skill_id)
    i ? i[:physical] : false
  end

  def self.magical?(skill_id)
    i = info(skill_id)
    i ? i[:magical] : false
  end

  def self.level_range_for_power(power)
    SkillGrowthConfig::POWER_LEVEL_RANGE[power] || (1..9999)
  end

  def self.in_range?(i, level)
    return true unless i[:has_power]
    level_range_for_power(i[:power]).cover?(level)
  end

  def self.damage_ids(level)
    build_cache
    @info.select { |id, i| !i[:state] && !i[:ultimate] && in_range?(i, level) }.keys
  end

  def self.damage_ids_of_category(level, category)
    damage_ids(level).select do |id|
      category == :magical ? @info[id][:magical] : @info[id][:physical]
    end
  end

  def self.state_ids(level)
    build_cache
    @info.select { |id, i| i[:state] && !i[:ultimate] && in_range?(i, level) }.keys
  end

  def self.damage_ids_of_type(level, type)
    damage_ids(level).select do |id|
      @info[id][:type] == type
    end
  end

  def self.damage_ids_of_type_and_cat(level, type, category)
    damage_ids_of_type(level, type).select do |id|
      category == :magical ? @info[id][:magical] : @info[id][:physical]
    end
  end

  def self.pick_stab(actor, level, exclude, preferred_cat = nil)
    if preferred_cat
      actor.monster_types.shuffle.each do |t|
        pool = damage_ids_of_type_and_cat(level, t, preferred_cat) - exclude
        return pool.sample unless pool.empty?
      end
    end
    actor.monster_types.shuffle.each do |t|
      pool = damage_ids_of_type(level, t) - exclude
      return pool.sample unless pool.empty?
    end
    nil
  end

  def self.ultimate_tier_power(level)
    if level >= 70
      95
    elsif level >= 55
      90
    elsif level >= 42
      70
    elsif level >= 28
      50
    else
      35
    end
  end

  def self.find_ultimate_skill(actor, level)
    build_cache
    target_pot = ultimate_tier_power(level)
    pref_cat = actor.mat > actor.atk ? :magical : (actor.atk > actor.mat ? :physical : [:physical, :magical].sample)

    actor.monster_types.shuffle.each do |tipo|
      candidatos = @info.select do |id, i|
        i[:ultimate] && i[:type] == tipo && i[:power] == target_pot &&
        (pref_cat == :magical ? i[:magical] : i[:physical])
      end.keys
      return candidatos.sample unless candidatos.empty?
    end

    actor.monster_types.shuffle.each do |tipo|
      candidatos = @info.select do |id, i|
        i[:ultimate] && i[:type] == tipo && i[:power] == target_pot
      end.keys
      return candidatos.sample unless candidatos.empty?
    end

    actor.monster_types.shuffle.each do |tipo|
      candidatos = @info.select do |id, i|
        i[:ultimate] && i[:type] == tipo
      end.keys
      return candidatos.sample unless candidatos.empty?
    end

    nil
  end

  def self.roll_initial(actor)
    cfg = SkillGrowthConfig
    level = actor.level
    chosen = []

    pref_cat = if actor.mat > actor.atk
                 :magical
               elsif actor.atk > actor.mat
                 :physical
               else
                 nil
               end

    cfg::INITIAL_STAB.times do
      id = pick_stab(actor, level, chosen, pref_cat)
      chosen.push(id) if id
    end

    if pref_cat
      matching = chosen.count { |id| pref_cat == :magical ? magical?(id) : physical?(id) }
      needed = [2 - matching, 0].max
      needed.times do
        pool = damage_ids_of_category(level, pref_cat) - chosen
        chosen.push(pool.sample) unless pool.empty?
      end
    end

    total_dano = cfg::INITIAL_STAB + cfg::INITIAL_RANDOM
    while chosen.size < total_dano
      pool = damage_ids(level) - chosen
      break if pool.empty?
      chosen.push(pool.sample)
    end

    cfg::INITIAL_STATE.times do
      pool = state_ids(level) - chosen
      chosen.push(pool.sample) unless pool.empty?
    end

    total = cfg::INITIAL_STAB + cfg::INITIAL_RANDOM + cfg::INITIAL_STATE
    while chosen.size < total
      pool = damage_ids(level) - chosen
      break if pool.empty?
      chosen.push(pool.sample)
    end

    chosen
  end
end

class Game_Actor < Game_Battler
  def assign_random_skill_pool(force = false)
    return @random_skills if @random_skills && !force

    if force
      skills.select { |s| SkillPool.tagged?(s) }.each { |s| forget_skill(s.id) }
      pending_skill_choices.clear
      rejected_skill_ids.clear
    end

    chosen = SkillPool.roll_initial(self)
    chosen.each do |skill_id|
      learn_skill(skill_id) unless skills.any? { |s| s.id == skill_id }
    end
    @random_skills = chosen

    upgrade_ultimate_skill(false)
    chosen
  end

  def upgrade_ultimate_skill(notificar = true)
    nueva_ult_id = SkillPool.find_ultimate_skill(self, level)
    return unless nueva_ult_id

    ult_actual = skills.find { |s| SkillPool.ultimate?(s) }
    return if ult_actual && ult_actual.id == nueva_ult_id

    forget_skill(ult_actual.id) if ult_actual
    learn_skill(nueva_ult_id)

    if notificar && SceneManager.scene_is?(Scene_Battle)
      nueva = $data_skills[nueva_ult_id]
      $game_message.add("¡#{name} desbloqueó su Definitiva: ★ #{nueva.name}!") if nueva
    end
  end

  alias skill_growth_level_up level_up unless method_defined?(:skill_growth_level_up)
  def level_up
    skill_growth_level_up
    if [28, 42, 55, 70].include?(level)
      upgrade_ultimate_skill(true)
    end
    attempt_skill_growth
  end

  def attempt_skill_growth
    return if level <= 1
    return unless (level % SkillGrowthConfig::LEARN_INTERVAL) == 0

    blocked = skills.map { |s| s.id } + rejected_skill_ids + pending_skill_choices
    new_skill_id = nil

    pref_cat = mat > atk ? :magical : :physical

    if rand(100) < SkillGrowthConfig::STATE_LEARN_CHANCE
      pool = SkillPool.state_ids(level) - blocked
      new_skill_id = pool.sample unless pool.empty?
    end

    if new_skill_id.nil?
      pool = SkillPool.damage_ids(level) - blocked
      return if pool.empty?

      cat_pool = SkillPool.damage_ids_of_category(level, pref_cat) - blocked
      pool = cat_pool unless cat_pool.empty?

      own_pool = monster_types.shuffle.map do |t|
        pool.select { |id| SkillPool.skill_type(id) == t }
      end.find { |p| !p.empty? }

      use_own = own_pool && rand(100) < SkillGrowthConfig::STAB_LEARN_CHANCE
      new_skill_id = (use_own ? own_pool : pool).sample
    end
    return unless new_skill_id

    if combat_skill_count >= SkillGrowthConfig::MAX_SKILLS
      case SkillGrowthConfig::LEARN_MODE
      when :ask
        queue_skill_choice(new_skill_id)
      else
        make_room_for_new_skill
        learn_skill(new_skill_id)
      end
    else
      learn_skill(new_skill_id)
    end
  end

  def combat_skill_count
    skills.select { |s| SkillPool.tagged?(s) && !SkillPool.ultimate?(s) }.size
  end

  def make_room_for_new_skill
    known = skills.select { |s| SkillPool.tagged?(s) && !SkillPool.state?(s) && !SkillPool.ultimate?(s) }
    known = skills.select { |s| SkillPool.tagged?(s) && !SkillPool.ultimate?(s) } if known.empty?
    return if known.empty?
    weakest = known.min_by { |s| SkillPool.power(s) }
    forget_skill(weakest.id) if weakest
  end

  def pending_skill_choices
    @pending_skill_choices ||= []
  end

  def rejected_skill_ids
    @rejected_skill_ids ||= []
  end

  def reject_skill(skill_id)
    rejected_skill_ids.push(skill_id) unless rejected_skill_ids.include?(skill_id)
  end

  def queue_skill_choice(new_skill_id)
    pending_skill_choices.push(new_skill_id)
  end

  def pop_skill_choice
    pending_skill_choices.shift
  end
end

#==============================================================================
# ■ SkillChoiceQueue
#==============================================================================
module SkillChoiceQueue
  def self.any_pending?
    $game_party.all_members.compact.any? { |a| a.pending_skill_choices.any? }
  end

  def self.next_entry
    $game_party.all_members.compact.each do |actor|
      return [actor, actor.pending_skill_choices.first] unless actor.pending_skill_choices.empty?
    end
    nil
  end
end

#==============================================================================
# ■ VENTANA DE ELECCIÓN DE HABILIDADES DARK FANTASY (Con Usos / PP)
#==============================================================================
module SkillPool
  def self.max_usos(skill)
    return 0 unless skill
    if skill.note =~ /\[max_usos:\s*(\d+)\]/i
      $1.to_i
    else
      0
    end
  end

  def self.skill_color(skill)
    return Color.new(245, 245, 250) unless skill
    if state?(skill) || (skill.damage && skill.damage.type == 0)
      return Color.new(165, 170, 180) # Gris neutro para Estado
    end
    t = skill_type(skill.id)
    if t == "Normal"
      Color.new(245, 245, 250)
    elsif defined?(BattleHUD) && BattleHUD.respond_to?(:type_color)
      BattleHUD.type_color(t)
    else
      Window_SkillChoiceStats::ELEMENT_COLORS[t] || Color.new(245, 245, 250)
    end
  end
end

class Window_SkillChoiceList < Window_Selectable
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  COLOR_FISICO = Color.new(245, 140, 60)
  COLOR_MAGICO = Color.new(180, 130, 255)
  COLOR_ESTADO = Color.new(165, 170, 180)
  COLOR_USOS   = Color.new(195, 185, 160)

  def initialize(y, height, actor, new_skill_id)
    super(0, y, Graphics.width - 200, height)
    @actor = actor
    @new_skill_id = new_skill_id
    refresh
    select(item_max - 1)
    activate
    DarkFantasyGlobalUI.apply_instance(self) if defined?(DarkFantasyGlobalUI)
  end

  def item_max; @data ? @data.size : 0; end

  def make_item_list
    @data = @actor.skills.select { |s| SkillPool.tagged?(s) && !SkillPool.ultimate?(s) }
    @data.push(:skip)
  end

  def current_item_skill
    it = @data[index]
    it == :skip ? nil : it
  end

  def refresh
    make_item_list
    create_contents
    draw_all_items
  end

  def draw_item(index)
    it = @data[index]
    rect = item_rect_for_text(index)
    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true

    if it == :skip
      skill = $data_skills[@new_skill_id]
      nombre_nueva = skill ? skill.name : ""
      t1 = "No aprender "

      change_color(system_color)
      draw_text(rect.x, rect.y, contents.text_size(t1).width + 2, rect.height, t1)

      change_color(SkillPool.skill_color(skill))
      draw_text(rect.x + contents.text_size(t1).width, rect.y, rect.width - contents.text_size(t1).width, rect.height, nombre_nueva)
    else
      # 1. Icono
      cur_x = rect.x
      if it.icon_index > 0
        draw_icon(it.icon_index, cur_x, rect.y)
        cur_x += 26
      end

      # 2. Nombre con color de Tipo
      name_w = rect.width - 170 - (cur_x - rect.x)
      change_color(SkillPool.skill_color(it))
      draw_text(cur_x, rect.y, name_w, rect.height, it.name)

      # 3. Contador de Usos (PP)
      max_u = SkillPool.max_usos(it)
      txt_u = max_u > 0 ? "#{max_u} Usos" : "---"
      contents.font.size = 13
      contents.font.bold = false
      change_color(COLOR_USOS)
      draw_text(rect.x + rect.width - 172, rect.y, 65, rect.height, txt_u, 2)

      # 4. Insignia táctica: [FÍS. N], [MÁG. N] o [ESTADO]
      contents.font.size = 15
      contents.font.bold = true
      badge, col_cat = skill_category_badge(it)
      change_color(col_cat)
      draw_text(rect.x + rect.width - 100, rect.y, 96, rect.height, badge, 2)
    end
    change_color(normal_color)
  end

  def skill_category_badge(skill)
    es_estado = SkillPool.state?(skill) || (skill.damage && skill.damage.type == 0)
    if es_estado
      return ["[ESTADO]", COLOR_ESTADO]
    end

    poder = SkillPool.power(skill)
    if SkillPool.magical?(skill.id)
      ["[MÁG. #{poder}]", COLOR_MAGICO]
    else
      ["[FÍS. #{poder}]", COLOR_FISICO]
    end
  end

  def update_help
    return unless @help_window
    it = @data[index]
    skill = (it == :skip) ? $data_skills[@new_skill_id] : it
    @help_window.set_item(skill)
  end
end

# --- Ventana Superior de Ayuda con Usos y Estadísticas ---
class Window_SkillChoiceHelp < Window_Help
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  COLOR_FISICO = Color.new(255, 145, 65)
  COLOR_MAGICO = Color.new(195, 140, 255)
  COLOR_ESTADO = Color.new(165, 170, 180)

  def set_item(item)
    contents.clear
    return unless item && item.is_a?(RPG::Skill)

    tipo = SkillPool.skill_type(item.id)
    c_elem = defined?(BattleHUD) ? BattleHUD.type_color(tipo) : Color.new(220, 220, 220)

    cur_x = 4
    if item.icon_index > 0
      draw_icon(item.icon_index, cur_x, 2)
      cur_x += 28
    end

    # Tipo
    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(c_elem)
    draw_text(cur_x, 2, 75, 22, tipo)
    cur_x += contents.text_size(tipo).width + 12

    # Divisor
    change_color(Color.new(90, 100, 115))
    draw_text(cur_x, 2, 12, 22, "│")
    cur_x += 16

    # Categoría
    es_estado = SkillPool.state?(item) || (item.damage && item.damage.type == 0)
    if es_estado
      badge = "ESTADO"
      c_badge = COLOR_ESTADO
    elsif SkillPool.magical?(item.id)
      badge = "MÁGICO"
      c_badge = COLOR_MAGICO
    else
      badge = "FÍSICO"
      c_badge = COLOR_FISICO
    end

    change_color(c_badge)
    draw_text(cur_x, 2, 75, 22, badge)
    cur_x += contents.text_size(badge).width + 12

    # Divisor
    change_color(Color.new(90, 100, 115))
    draw_text(cur_x, 2, 12, 22, "│")
    cur_x += 16

    # Potencia
    pot = SkillPool.power(item)
    change_color(system_color)
    draw_text(cur_x, 2, 36, 22, "Pot.")
    change_color(normal_color)
    draw_text(cur_x + 34, 2, 35, 22, pot > 0 ? pot.to_s : "---")
    cur_x += 74

    # Precisión
    change_color(system_color)
    draw_text(cur_x, 2, 42, 22, "Prec.")
    change_color(normal_color)
    draw_text(cur_x + 40, 2, 45, 22, "#{item.success_rate}%")
    cur_x += 88

    # Divisor
    change_color(Color.new(90, 100, 115))
    draw_text(cur_x, 2, 12, 22, "│")
    cur_x += 16

    # Usos Máximos (PP)
    max_u = SkillPool.max_usos(item)
    change_color(system_color)
    draw_text(cur_x, 2, 42, 22, "Usos")
    change_color(Color.new(245, 215, 90))
    draw_text(cur_x + 40, 2, 40, 22, max_u > 0 ? max_u.to_s : "---")

    # Línea de separación y descripción
    contents.fill_rect(4, 28, contents_width - 8, 1, Color.new(65, 75, 90, 180))
    contents.font.size   = 13
    contents.font.bold   = false
    change_color(Color.new(205, 210, 220))

    lineas = []
    texto_raw = item.description.to_s.gsub(/\r\n|\r|\n/, " ")
    palabras = texto_raw.split(" ")
    lin = ""
    palabras.each do |p|
      prueba = lin.empty? ? p : "#{lin} #{p}"
      if contents.text_size(prueba).width > contents_width - 12
        lineas << lin
        lin = p
      else
        lin = prueba
      end
    end
    lineas << lin unless lin.empty?

    lineas.first(3).each_with_index do |l, i|
      draw_text(6, 32 + (i * 18), contents_width - 12, 18, l)
    end
  end
end

# --- Ventana Derecha: Perfil Táctico con Cameo y Stats ---
class Window_SkillChoiceStats < Window_Base
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  ELEMENT_COLORS = {
    "Fuego"     => Color.new(240,  96,  48),
    "Tierra"    => Color.new(190, 144,  80),
    "Agua"      => Color.new( 72, 140, 240),
    "Viento"    => Color.new( 60, 220, 100),
    "Luz"       => Color.new(255, 220,  60),
    "Oscuridad" => Color.new(150, 100, 190),
    "Vacío"     => Color.new( 90,  95, 130),
    "Psíquico"  => Color.new(250, 116, 180),
    "Normal"    => Color.new(140, 145, 155),
    "Espectro"  => Color.new(110, 205, 150)
  }

  def initialize(x, y, width, height, actor)
    super(x, y, width, height)
    @actor = actor
    refresh
    DarkFantasyGlobalUI.apply_instance(self) if defined?(DarkFantasyGlobalUI)
  end

  def refresh
    contents.clear
    return unless @actor

    mx = 8
    my = 6
    draw_cameo_portrait(@actor, mx, my)

    contents.font.size   = 15
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(normal_color)
    draw_text(mx + 54, my + 2, contents_width - mx - 56, 20, @actor.name)

    contents.font.size   = 13
    change_color(Color.new(212, 175, 55))
    draw_text(mx + 54, my + 22, 60, 18, "Nv.#{@actor.level}")

    tipos = @actor.respond_to?(:monster_types) ? @actor.monster_types : ["Normal"]
    cur_x = mx + 104
    tipos.each_with_index do |t, i|
      if i > 0
        change_color(normal_color)
        draw_text(cur_x, my + 22, 10, 18, "/")
        cur_x += 10
      end
      change_color(ELEMENT_COLORS[t] || normal_color)
      tw = contents.text_size(t).width
      draw_text(cur_x, my + 22, tw + 2, 18, t)
      cur_x += tw + 4
    end

    y_div = my + 52
    contents.fill_rect(4, y_div, contents_width - 8, 1, Color.new(70, 82, 98, 200))

    stats = [
      [2, "Ataque"],
      [3, "Defensa"],
      [4, "Atq. Mág."],
      [5, "Def. Mág."],
      [6, "Velocidad"],
      [7, "Suerte"]
    ]

    stats.each_with_index do |data, i|
      param_id, label = data
      y_pos = y_div + 8 + (i * 22)
      val = @actor.param(param_id)

      contents.font.size   = 13
      contents.font.bold   = true
      contents.font.shadow = true

      if param_id == 2
        change_color(Color.new(245, 175, 110))
      elsif param_id == 4
        change_color(Color.new(210, 175, 255))
      else
        change_color(system_color)
      end
      draw_text(8, y_pos, 75, 20, label)

      change_color(normal_color)
      contents.font.size = 14
      draw_text(contents_width - 50, y_pos, 42, 20, val.to_s, 2)
    end
  end

  def draw_cameo_portrait(actor, mx, my)
    mw = 46
    mh = 46
    border_color = (actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?) ? Color.new(220, 50, 50) : Color.new(212, 175, 55)

    contents.fill_rect(mx - 2, my - 2, mw + 4, mh + 4, Color.new(7, 9, 12))
    contents.fill_rect(mx - 1, my - 1, mw + 2, mh + 2, border_color)
    contents.fill_rect(mx, my, mw, mh, Color.new(18, 22, 28))

    begin
      face = Cache.face(actor.face_name)
      src_rect  = Rect.new((actor.face_index % 4) * 96, (actor.face_index / 4) * 96, 96, 96)
      dest_rect = Rect.new(mx, my, mw, mh)
      contents.stretch_blt(dest_rect, face, src_rect)
    rescue
    end

    rivet = border_color
    contents.fill_rect(mx, my, 4, 1, rivet); contents.fill_rect(mx, my + 1, 1, 3, rivet)
    contents.fill_rect(mx + mw - 4, my, 4, 1, rivet); contents.fill_rect(mx + mw - 1, my + 1, 1, 3, rivet)
    contents.fill_rect(mx, my + mh - 1, 4, 1, rivet); contents.fill_rect(mx, my + mh - 4, 1, 3, rivet)
    contents.fill_rect(mx + mw - 4, my + mh - 1, 4, 1, rivet); contents.fill_rect(mx + mw - 1, my + mh - 4, 1, 3, rivet)
  end
end

# --- Banner Superior con Colores Elementales ---
class Window_SkillChoiceBanner < Window_Base
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  def initialize
    super(0, 0, Graphics.width, fitting_height(1))
    DarkFantasyGlobalUI.apply_instance(self) if defined?(DarkFantasyGlobalUI)
  end

  def set_skill_data(actor, skill_id)
    contents.clear
    return unless actor
    skill = $data_skills[skill_id]
    return unless skill

    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true

    t1 = "#{actor.name} puede aprender "
    t2 = skill.name
    t3 = ". Elegí una habilidad para olvidar."

    cur_x = 4
    change_color(normal_color)
    draw_text(cur_x, 0, contents.text_size(t1).width + 2, line_height, t1)
    cur_x += contents.text_size(t1).width

    # Color del tipo de la habilidad
    change_color(SkillPool.skill_color(skill))
    draw_text(cur_x, 0, contents.text_size(t2).width + 2, line_height, t2)
    cur_x += contents.text_size(t2).width

    change_color(normal_color)
    draw_text(cur_x, 0, contents.text_size(t3).width + 4, line_height, t3)
  end
end

#==============================================================================
# ■ Scene_SkillChoice (Soporta llamadas de mapa y llamadas directas de la PC)
#==============================================================================
class Scene_SkillChoice < Scene_MenuBase
  # Permite invocar la escena enfocada en un actor específico (ej: desde la PC)
  def prepare(target_actor = nil)
    @target_actor = target_actor
  end

  def start
    super
    create_banner_window
    create_help_window
    load_next_entry
    create_list_window
    create_stats_window
    refresh_banner

    [@banner_window, @help_window, @list_window, @stats_window].each do |win|
      if win && defined?(DarkFantasyGlobalUI)
        win.opacity = 0
        DarkFantasyGlobalUI.apply_instance(win)
      end
    end
  end

  def create_banner_window
    @banner_window = Window_SkillChoiceBanner.new
  end

  def create_help_window
    @help_window = Window_SkillChoiceHelp.new(4)
    @help_window.y = @banner_window.height
  end

  def create_list_window
    y = @banner_window.height + @help_window.height
    h = Graphics.height - y
    @list_window = Window_SkillChoiceList.new(y, h, @actor, @new_skill_id)
    @list_window.help_window = @help_window
    @list_window.set_handler(:ok,     method(:on_choice_ok))
    @list_window.set_handler(:cancel, method(:on_choice_skip))
  end

  def create_stats_window
    y = @banner_window.height + @help_window.height
    h = Graphics.height - y
    w = 200
    x = Graphics.width - w
    @stats_window = Window_SkillChoiceStats.new(x, y, w, h, @actor)
  end

  def load_next_entry
    if @target_actor
      if @target_actor.pending_skill_choices.any?
        @actor = @target_actor
        @new_skill_id = @target_actor.pending_skill_choices.first
        return
      else
        @target_actor = nil
      end
    end

    entry = SkillChoiceQueue.next_entry
    @actor, @new_skill_id = entry ? entry : [nil, nil]
  end

  def refresh_banner
    return unless @actor && @new_skill_id
    @banner_window.set_skill_data(@actor, @new_skill_id)
  end

  def on_choice_ok
    skill = @list_window.current_item_skill
    if skill
      @actor.forget_skill(skill.id)
      @actor.learn_skill(@new_skill_id)
    else
      @actor.reject_skill(@new_skill_id)
    end
    advance
  end

  def on_choice_skip
    @actor.reject_skill(@new_skill_id)
    advance
  end

  def advance
    @actor.pop_skill_choice
    load_next_entry
    if @actor
      @list_window.dispose if @list_window
      @stats_window.dispose if @stats_window
      create_list_window
      create_stats_window
      refresh_banner
    else
      SceneManager.return
    end
  end
end

class Scene_Map < Scene_Base
  alias skill_choice_map_start start unless method_defined?(:skill_choice_map_start)
  def start
    skill_choice_map_start
    SceneManager.call(Scene_SkillChoice) if SkillChoiceQueue.any_pending?
  end
end

#=============================================================================
# ■■■  SECCION: 19 - Piso de Acierto
#=============================================================================
module AccuracyFloorConfig
  DEFAULT_HIT_RATE = 0.95
end

class Game_BattlerBase
  alias accuracy_floor_xparam xparam unless method_defined?(:accuracy_floor_xparam)
  def xparam(xparam_id)
    valor = accuracy_floor_xparam(xparam_id)
    if xparam_id == 0 && valor <= 0
      return AccuracyFloorConfig::DEFAULT_HIT_RATE
    end
    valor
  end
end

#=============================================================================
# ■■■  SECCION: 20 - Critico segun Suerte
#=============================================================================
module CriticalConfig
  BASE_CRIT_RATE = 0.04
  LUK_CRIT_SCALE = 0.0015
  MAX_CRIT_RATE  = 0.50
end

class Game_BattlerBase
  alias critical_luk_xparam xparam unless method_defined?(:critical_luk_xparam)
  def xparam(xparam_id)
    valor = critical_luk_xparam(xparam_id)
    if xparam_id == 2
      piso = CriticalConfig::BASE_CRIT_RATE + (luk * CriticalConfig::LUK_CRIT_SCALE)
      valor = piso if valor < piso
      valor = [valor, CriticalConfig::MAX_CRIT_RATE].min
    end
    valor
  end
end

#=============================================================================
# ■■■  SECCION: 21 - Ritmo de Combate y Control de Aciertos
#=============================================================================
module BattlePacing
  MESSAGE_SPEED_MULT = 2.0
  PAUSE_AFTER_SKILL  = 25
  PAUSE_AFTER_DAMAGE = 15
  PAUSE_AFTER_ACTION = 30
  PAUSE_TURN_START   = 20
  PAUSE_TURN_END     = 30
end

class Window_BattleLog < Window_Selectable
  alias_method :bp_message_speed, :message_speed if method_defined?(:message_speed)

  def message_speed
    return @bp_override if @bp_override
    base = respond_to?(:bp_message_speed) ? bp_message_speed : 20
    (base * BattlePacing::MESSAGE_SPEED_MULT).to_i
  end

  def pace(frames)
    frames = frames.to_i
    return if frames <= 0
    @bp_override = frames
    wait
  ensure
    @bp_override = nil
  end

  alias bp_display_use_item display_use_item unless method_defined?(:bp_display_use_item)
  def display_use_item(subject, item)
    bp_display_use_item(subject, item)
    pace(BattlePacing::PAUSE_AFTER_SKILL)
  end

  alias bp_display_hp_damage display_hp_damage unless method_defined?(:bp_display_hp_damage)
  def display_hp_damage(target, item)
    bp_display_hp_damage(target, item)
    pace(BattlePacing::PAUSE_AFTER_DAMAGE) if target.result.hp_damage != 0
  end

  # Suprime el mensaje falso de 'ha fallado' al lanzar cápsulas o sigils de captura
  alias sigil_capture_display_failure display_failure unless method_defined?(:sigil_capture_display_failure)
  def display_failure(target, item)
    if item && item.is_a?(RPG::Item)
      es_captura = (item.note =~ /\[capsula/i) || (item.name =~ /sigil|grillete|capsula/i)
      return if es_captura
    end
    sigil_capture_display_failure(target, item)
  end
end

class Scene_Battle < Scene_Base
  alias bp_execute_action execute_action unless method_defined?(:bp_execute_action)
  def execute_action
    bp_execute_action
    @log_window.pace(BattlePacing::PAUSE_AFTER_ACTION)
  end

  alias bp_turn_start turn_start unless method_defined?(:bp_turn_start)
  def turn_start
    bp_turn_start
    @log_window.pace(BattlePacing::PAUSE_AFTER_ACTION)
  end

  alias bp_turn_end turn_end unless method_defined?(:bp_turn_end)
  def turn_end
    @log_window.pace(BattlePacing::PAUSE_TURN_END)
    bp_turn_end
  end
end

#=============================================================================
# ■■■  SECCION: 22 - Orden por Velocidad
#=============================================================================
class << BattleManager
  alias speedorder_make_action_orders make_action_orders unless method_defined?(:speedorder_make_action_orders)
  def make_action_orders
    speedorder_make_action_orders
    return unless @action_battlers

    @action_battlers.sort! do |a, b|
      if a.agi == b.agi
        rand(2) == 0 ? -1 : 1
      else
        b.agi <=> a.agi
      end
    end
  end
end

#=============================================================================
# ■■■  SECCION: 23 - Tipos Duales y Efectividad (MonsterTypes)
#=============================================================================
module MonsterTypes
  ELEMENTS = ["Fuego", "Tierra", "Agua", "Viento", "Luz", "Oscuridad",
              "Vacío", "Psíquico", "Normal", "Espectro"]

  TIPO_TAG = Etiquetas.re("tipo", '([^\]>]+?)')

  ACENTOS = { "á" => "a", "é" => "e", "í" => "i", "ó" => "o", "ú" => "u", "ü" => "u", "ñ" => "n",
              "Á" => "a", "É" => "e", "Í" => "i", "Ó" => "o", "Ú" => "u", "Ü" => "u", "Ñ" => "n" }

  def self.sin_acentos(texto)
    texto.to_s.downcase.each_char.map { |c| ACENTOS[c] || c }.join.strip
  end

  def self.canon(nombre)
    clave = sin_acentos(nombre)
    ELEMENTS.each { |e| return e if sin_acentos(e) == clave }
    nombre.to_s.strip
  end

  MATRIX = {
    "Fuego" => {
      "Fuego" => 0.5, "Tierra" => 0.5, "Agua" => 0.5, "Viento" => 2.0, "Vacío" => 2.0
    },
    "Tierra" => {
      "Fuego" => 2.0, "Tierra" => 0.5, "Agua" => 0.5, "Viento" => 0.5, "Vacío" => 2.0
    },
    "Agua" => {
      "Fuego" => 2.0, "Tierra" => 2.0, "Agua" => 0.5, "Viento" => 0.5, "Psíquico" => 0.5
    },
    "Viento" => {
      "Fuego" => 0.5, "Tierra" => 2.0, "Agua" => 2.0, "Viento" => 0.5, "Vacío" => 0.5
    },
    "Luz" => {
      "Luz" => 0.5, "Oscuridad" => 2.0, "Vacío" => 2.0, "Espectro" => 2.0
    },
    "Oscuridad" => {
      "Luz" => 0.0, "Oscuridad" => 0.5, "Psíquico" => 2.0, "Espectro" => 2.0
    },
    "Vacío" => {
      "Fuego" => 0.5, "Tierra" => 0.5, "Viento" => 2.0, "Luz" => 2.0, "Vacío" => 0.5
    },
    "Psíquico" => {
      "Agua" => 2.0, "Oscuridad" => 0.0, "Psíquico" => 0.5, "Normal" => 2.0, "Espectro" => 0.5
    },
    "Normal" => {
      "Psíquico" => 0.5, "Espectro" => 0.5
    },
    "Espectro" => {
      "Luz" => 0.5, "Oscuridad" => 0.5, "Psíquico" => 2.0, "Normal" => 0.5, "Espectro" => 0.5
    }
  }

  def self.rate(tipo_atacante, tipo_defensor)
    fila = MATRIX[tipo_atacante]
    return 1.0 unless fila
    fila[tipo_defensor] || 1.0
  end

  def self.total_rate(tipo_atacante, tipos_defensor)
    return 1.0 unless tipo_atacante
    tipos_defensor = Array(tipos_defensor)
    tipos_defensor = ["Normal"] if tipos_defensor.empty?
    tipos_defensor.inject(1.0) { |acc, td| acc * rate(tipo_atacante, td) }
  end

  def self.skill_element(item)
    return nil unless item && item.note
    item.note.to_s =~ TIPO_TAG ? canon($1) : nil
  end
end

class Game_Actor < Game_Battler
  def monster_types
    base_id = @base_actor_id || @actor_id || id
    base_data = $data_actors[base_id]
    note_text = base_data ? base_data.note.to_s : note.to_s

    tipos = note_text.scan(MonsterTypes::TIPO_TAG).map { |m| MonsterTypes.canon(m[0]) }
    tipos = tipos.reject { |t| t.empty? }.uniq.first(2)
    tipos.empty? ? ["Normal"] : tipos
  end

  def element_type
    monster_types.sample
  end
end

class Game_Enemy < Game_Battler
  def monster_types
    (respond_to?(:dynamic_actor) && dynamic_actor.respond_to?(:monster_types)) ?
      dynamic_actor.monster_types : ["Normal"]
  end
end

class Game_Battler < Game_BattlerBase
  def monster_types
    ["Normal"]
  end

  def stab(tipo_str)
    monster_types.include?(MonsterTypes.canon(tipo_str)) ? 1.2 : 1.0
  end

  alias monstertypes_item_element_rate item_element_rate unless method_defined?(:monstertypes_item_element_rate)
  def item_element_rate(user, item)
    return monstertypes_item_element_rate(user, item) unless item.is_a?(RPG::Skill)
    tipo_atacante = MonsterTypes.skill_element(item)
    return monstertypes_item_element_rate(user, item) unless tipo_atacante

    rate = MonsterTypes.total_rate(tipo_atacante, monster_types)
    anunciar_efectividad(rate)
    rate
  end

  def anunciar_efectividad(rate)
    return unless SceneManager.scene_is?(Scene_Battle)
    log = SceneManager.scene.instance_variable_get(:@log_window)
    return unless log

    if rate <= 0.0
      log.add_text("No tiene efecto en #{name}.")
    elsif rate > 1.0
      log.add_text("¡Es muy eficaz!")
    elsif rate < 1.0
      log.add_text("No es muy eficaz...")
    end
  end
end

module MonsterTypeReader
  def self.read_types(actor)
    return ["Normal"] unless actor
    actor.respond_to?(:monster_types) ? actor.monster_types : ["Normal"]
  end

  def self.read_type(actor)
    read_types(actor).first
  end
end

class Game_Battler < Game_BattlerBase
  def apply_critical(damage)
    (damage * 1.5).to_i
  end
end

#==============================================================================
# ■ MÓDULO: Combat Log Táctico Avanzado (Fuente Compacta de 17pt sin Recortes)
#==============================================================================

class CombatLogEntry
  attr_accessor :text, :tokens, :is_turn_header

  def initialize(text, tokens = [], is_turn_header = false)
    @text = text
    @tokens = tokens
    @is_turn_header = is_turn_header
  end
end

class Scene_Battle < Scene_Base
  alias combat_log_turn_turn_start turn_start unless method_defined?(:combat_log_turn_turn_start)
  def turn_start
    add_turn_header_log
    combat_log_turn_turn_start
  end

  def add_turn_header_log
    turn_num = $game_troop ? $game_troop.turn_count + 1 : 1
    header_text = "─── Turno #{turn_num} ───"
    tokens = [{:text => header_text, :type => :turn_header}]
    add_combat_log_entry(CombatLogEntry.new(header_text, tokens, true))
  end

  def combat_log_entries
    @combat_log_entries ||= []
    @combat_log_entries
  end

  def add_combat_log_entry(entry)
    return unless entry
    combat_log_entries.push(entry)
    combat_log_entries.shift if combat_log_entries.size > 150
  end
end

class Window_BattleLog < Window_Selectable
  alias combat_log_adv_add_text add_text unless method_defined?(:combat_log_adv_add_text)
  def add_text(text)
    combat_log_adv_add_text(text)
    scene = SceneManager.scene
    return unless scene.is_a?(Scene_Battle)
    
    entry = parse_combat_text(text)
    scene.add_combat_log_entry(entry) if entry
  end

  def parse_combat_text(text)
    return nil if text.nil? || text.empty?
    
    matched_skill = nil
    $data_skills.compact.each do |s|
      if s && !s.name.empty? && text.include?(s.name)
        matched_skill = s
        break
      end
    end

    tokens = []
    remaining = text.dup
    
    ally_names = $game_party ? $game_party.all_members.map(&:name) : []
    enemy_names = $game_troop ? $game_troop.members.select(&:alive?).map(&:name) : []
    all_enemy_names = $game_troop ? $game_troop.members.map(&:name) : []

    words = remaining.split(/(\s+|[0-9]+|[!¡,.\-\/])/)
    
    words.each do |w|
      next if w.empty?
      
      es_enemigo = all_enemy_names.include?(w) || enemy_names.include?(w)
      es_aliado  = ally_names.include?(w) && !text.include?("enemigo")
      if es_enemigo && es_aliado
        # Mismo nombre en los dos bandos: decide el bando de la línea (módulo 21)
        lado = text.instance_variable_get(:@lado)
        tokens.push({:text => w, :type => (lado == :actor ? :actor : :enemy)})
      elsif es_enemigo
        tokens.push({:text => w, :type => :enemy})
      elsif es_aliado
        tokens.push({:text => w, :type => :actor})
      elsif w =~ /^[0-9]+$/
        tokens.push({:text => w, :type => :number})
      else
        is_skill_word = matched_skill && matched_skill.name.include?(w)
        
        if is_skill_word
          elem = nil
          if matched_skill.note =~ /\[tipo:\s*([^\]]+)\]/i
            elem = MonsterTypes.canon($1.strip)
          end
          is_state = (defined?(SkillPool) && SkillPool.respond_to?(:state?) && SkillPool.state?(matched_skill)) || (matched_skill.damage && matched_skill.damage.none?)
          tokens.push({:text => w, :type => :skill, :element => elem, :is_state => is_state})
        else
          skill = $data_skills ? $data_skills.compact.find { |s| s && s.name == w } : nil
          if skill
            elem = nil
            if skill.note =~ /\[tipo:\s*([^\]]+)\]/i
              elem = MonsterTypes.canon($1.strip)
            end
            is_state = (defined?(SkillPool) && SkillPool.respond_to?(:state?) && SkillPool.state?(skill)) || (skill.damage && skill.damage.none?)
            tokens.push({:text => w, :type => :skill, :element => elem, :is_state => is_state})
          else
            tokens.push({:text => w, :type => :text})
          end
        end
      end
    end
    
    CombatLogEntry.new(text, tokens)
  end

  # Dibuja la línea en vivo a 18pt con colores de tokens (aliados, enemigos, números y tipos)
  def draw_line(line_number)
    rect = item_rect_for_text(line_number)
    contents.clear_rect(rect)
    line_text = @lines[line_number]
    return if line_text.nil? || line_text.empty?

    contents.font.size   = 18
    contents.font.bold   = true
    contents.font.shadow = true

    entry = parse_combat_text(line_text) rescue nil
    if entry && entry.tokens && !entry.tokens.empty?
      cur_x = rect.x + 4
      entry.tokens.each do |tok|
        txt = tok[:text]
        case tok[:type]
        when :turn_header then contents.font.color = Color.new(255, 200, 50)
        when :actor       then contents.font.color = Color.new(90, 180, 255)
        when :enemy       then contents.font.color = Color.new(255, 80, 80)
        when :number      then contents.font.color = Color.new(255, 220, 60)
        when :skill
          if tok[:is_state]
            contents.font.color = Color.new(180, 180, 190)
          elsif tok[:element] && Window_CombatLogList::ELEMENT_COLORS[tok[:element]]
            contents.font.color = Window_CombatLogList::ELEMENT_COLORS[tok[:element]]
          else
            contents.font.color = normal_color
          end
        else
          contents.font.color = normal_color
        end
        tw = contents.text_size(txt).width
        draw_text(cur_x, rect.y, tw + 2, rect.height, txt)
        cur_x += tw
      end
    else
      change_color(normal_color)
      draw_text(rect.x + 4, rect.y, rect.width - 8, rect.height, line_text)
    end
    change_color(normal_color)
    contents.font.size = Font.default_size
  end
end

class Window_CombatLogList < Window_Selectable
  COLOR_ACTOR  = Color.new( 90, 180, 255) # Celeste / Azul
  COLOR_ENEMY  = Color.new(255,  80,  80) # Rojo
  COLOR_NUMBER = Color.new(255, 220,  60) # Amarillo brillante
  COLOR_HEADER = Color.new(255, 200,  50) # Dorado para Turnos
  COLOR_STATE  = Color.new(180, 180, 190) # Gris neutro

  ELEMENT_COLORS = {
    "Fuego"     => Color.new(240,  96,  48),
    "Tierra"    => Color.new(190, 144,  80),
    "Agua"      => Color.new( 72, 140, 240),
    "Viento"    => Color.new( 60, 220, 100),
    "Luz"       => Color.new(255, 220,  60),
    "Oscuridad" => Color.new(150, 100, 190),
    "Vacío"     => Color.new( 90,  95, 130),
    "Psíquico"  => Color.new(250, 116, 180),
    "Normal"    => Color.new(140, 145, 155),
    "Espectro"  => Color.new(110, 205, 150)
  }

  def initialize
    w = Graphics.width - 64
    h = Graphics.height - 80
    super(32, 40, w, h)
    self.z = 400
    @entries = []
    self.opacity = 0
    @bhud_box = Sprite_BattleBox.new(self, false) if defined?(Sprite_BattleBox)
    self.visible = false
    deactivate
  end

  alias dark_log_list_update update unless method_defined?(:dark_log_list_update)
  def update
    dark_log_list_update
    @bhud_box.update if @bhud_box
  end

  alias dark_log_list_dispose dispose unless method_defined?(:dark_log_list_dispose)
  def dispose
    @bhud_box.dispose if @bhud_box
    @bhud_box = nil
    dark_log_list_dispose
  end

  def create_contents
    contents.dispose if contents
    total_h = [item_max * item_height, contents_height].max
    self.contents = Bitmap.new(width - 32, total_h)
  end

  def setup(entries)
    @entries = entries || []
    refresh
    select(item_max - 1) if item_max > 0
    ensure_cursor_visible
  end

  def item_max
    @entries ? @entries.size : 0
  end

  def refresh
    create_contents
    draw_all_items
  end

  def item_height
    22
  end

  def item_rect(index)
    Rect.new(0, index * item_height, contents.width, item_height)
  end

  def select(index)
    super(index)
    ensure_cursor_visible
  end

  def ensure_cursor_visible
    return if index < 0
    row = index
    if row < top_row
      self.top_row = row
    elsif row > bottom_row
      self.bottom_row = row
    end
  end

  def top_row
    self.oy / item_height
  end

  def top_row=(row)
    row = 0 if row < 0
    row = row_max - 1 if row >= row_max
    self.oy = row * item_height
  end

  def bottom_row
    top_row + page_row_max - 1
  end

  def bottom_row=(row)
    self.top_row = row - page_row_max + 1
  end

  def page_row_max
    (height - padding * 2) / item_height
  end

  def row_max
    item_max
  end

  def draw_item(index)
    entry = @entries[index]
    return unless entry
    rect = item_rect(index)

    if entry.is_turn_header
      contents.font.size   = 18
      contents.font.bold   = true
      change_color(COLOR_HEADER)
      draw_text(rect, entry.text, 1)
      change_color(normal_color)
      return
    end

    cur_x = rect.x + 8
    contents.font.size   = 17
    contents.font.bold   = true
    contents.font.shadow = true
    
    entry.tokens.each do |tok|
      txt = tok[:text]
      
      case tok[:type]
      when :turn_header then contents.font.color = COLOR_HEADER
      when :actor       then contents.font.color = COLOR_ACTOR
      when :enemy       then contents.font.color = COLOR_ENEMY
      when :number      then contents.font.color = COLOR_NUMBER
      when :skill
        if tok[:is_state]
          contents.font.color = COLOR_STATE
        elsif tok[:element] && ELEMENT_COLORS[tok[:element]]
          contents.font.color = ELEMENT_COLORS[tok[:element]]
        else
          contents.font.color = normal_color
        end
      else
        contents.font.color = normal_color
      end
      
      tw = text_size(txt).width
      draw_text(cur_x, rect.y, tw + 2, item_height, txt)
      cur_x += tw
    end
    change_color(normal_color)
  end
end

class Window_PartyCommand < Window_Command
  def make_command_list
    add_command(Vocab::fight,    :fight)
    add_command("Historial",     :combat_log)
    add_command(Vocab::escape,   :escape, BattleManager.can_escape?)
  end
end

class Scene_Battle < Scene_Base
  alias combat_log_menu_create_party_command_window create_party_command_window unless method_defined?(:combat_log_menu_create_party_command_window)
  def create_party_command_window
    combat_log_menu_create_party_command_window
    @party_command_window.set_handler(:combat_log, method(:command_combat_log_from_party))
  end

  alias combat_log_adv_create_all_windows create_all_windows unless method_defined?(:combat_log_adv_create_all_windows)
  def create_all_windows
    combat_log_adv_create_all_windows
    create_combat_log_window
  end

  def create_combat_log_window
    @combat_log_window = Window_CombatLogList.new
    @combat_log_window.set_handler(:cancel, method(:on_combat_log_cancel))
  end

  def command_combat_log_from_party
    @party_command_window.hide if @party_command_window
    @window_battle_log.visible = false if @window_battle_log
    entries = respond_to?(:combat_log_entries) ? combat_log_entries : []
    @combat_log_window.setup(entries)
    @combat_log_window.show.activate
  end

  def on_combat_log_cancel
    @combat_log_window.hide
    if @combat_log_from_relevo
      @combat_log_from_relevo = false
      @relevo_window.show.activate
    else
      @party_command_window.show if @party_command_window
      @party_command_window.activate if @party_command_window
      @window_battle_log.visible = true if @window_battle_log
    end
  end
end
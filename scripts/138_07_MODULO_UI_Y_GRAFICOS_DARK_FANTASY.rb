#==============================================================================
# ■ MODULO_UI_Y_GRAFICOS_DARK_FANTASY (v1.6.6 - Versión Final Integrada)
#   v1.6.6: la ayuda (Window_Help) fuera de batalla usa el panel del inventario.
#==============================================================================
#==============================================================================
# ETIQUETAS QUE USA (casilla NOTAS de la base de datos)
#   ENEMIGOS
#     [actor:N]            actor (especie) del que se toman la cara, los tipos y el nombre
#   Los tipos y potencias de las habilidades se leen con las etiquetas del módulo 02.
#
# CÓDIGO QUE YA NO ESTÁ AQUÍ (vive en otros módulos; los necesita instalados):
#   - PC (cajas, fichas, escena)                -> 09 SISTEMA_PC
#   - Dibujo del panel de combate y barras      -> 28 MODIFICADORES
#   - Iconos y etiquetas de estados             -> 22 ESTADOS_VISIBLES
#   - Partir las descripciones largas (ayuda)   -> 26 FLUIDEZ_Y_ANIMACIONES
#   - Estado de monstruos en combate            -> 10 DESPERTAR


#=============================================================================
# ■■■  SECCION: 3 - Menu Tipo y Habilidad
#=============================================================================
module DarkFantasyStyle
  COLOR_TITULO    = Color.new(212, 175, 55)   # Dorado antiguo
  COLOR_TIPO      = Color.new(180, 100, 220)  # Púrpura místico
  COLOR_HABILIDAD = Color.new(200, 80, 80)    # Carmesí
end

#------------------------------------------------------------------------------
# ■ Window_Base
#------------------------------------------------------------------------------
class Window_Base < Window
  alias dark_fantasy_update_tone update_tone
  def update_tone
    dark_fantasy_update_tone
    self.tone = Tone.new(0, 0, 0, 0)
  end
  
  alias dark_fantasy_draw_actor_mp draw_actor_mp
  def draw_actor_mp(actor, x, y, width = 124)
    return 
  end
end

#------------------------------------------------------------------------------
# ■ Window_MenuStatus (Menú Principal)
#------------------------------------------------------------------------------
class Window_MenuStatus < Window_Selectable
  def draw_item(index)
    actor = $game_party.members[index]
    return unless actor
    rect = item_rect(index)
    
    draw_actor_face(actor, rect.x, rect.y)
    draw_actor_name(actor, rect.x + 108, rect.y)
    draw_actor_level(actor, rect.x + 108, rect.y + line_height)
    draw_actor_hp(actor, rect.x + 108, rect.y + line_height * 2, 120)
    
    tipos = MonsterTypeReader.read_types(actor)
    draw_monster_types(tipos, rect.x + 230, rect.y, 150)
    change_color(normal_color)
  end
end

#------------------------------------------------------------------------------
# ■ Window_Status (Ficha de Estado Rediseñada)
#------------------------------------------------------------------------------
class Window_Status < Window_Selectable

  def draw_header_info
    draw_actor_name(@actor, 4, 0)
    draw_actor_class(@actor, 120, 0)
  end

  def draw_monster_info(x, y)
    if @actor.respond_to?(:passive_ability)
      @actor.passive_ability ||= @actor.assign_random_passive
      hab = @actor.passive_ability.to_s
    else
      hab = "Ninguna"
    end

    tipos = MonsterTypeReader.read_types(@actor)

    change_color(DarkFantasyStyle::COLOR_TITULO)
    draw_text(x, y, 160, line_height, "Datos de Monstruo")
    
    change_color(system_color)
    draw_text(x, y + line_height * 1, 60, line_height, "Tipo:")
    draw_monster_types(tipos, x + 60, y + line_height * 1, 140)
    change_color(normal_color)
    
    change_color(system_color)
    draw_text(x, y + line_height * 2, 60, line_height, "Hab:")
    change_color(DarkFantasyStyle::COLOR_HABILIDAD)
    draw_text(x + 60, y + line_height * 2, 140, line_height, hab)
    
    exp_actual = @actor.exp.to_s
    exp_siguiente = @actor.max_level? ? "-------" : (@actor.next_level_exp - @actor.exp).to_s
    
    change_color(system_color)
    draw_text(x, y + line_height * 3.5, 100, line_height, "Exp. Total:")
    change_color(normal_color)
    draw_text(x + 90, y + line_height * 3.5, 90, line_height, exp_actual, 2)
    
    change_color(system_color)
    draw_text(x, y + line_height * 4.5, 100, line_height, "Sig. Nivel:")
    change_color(normal_color)
    draw_text(x + 90, y + line_height * 4.5, 90, line_height, exp_siguiente, 2)

    draw_iv_rating(@actor, x, y + line_height * 5.5) if respond_to?(:draw_iv_rating)
  end

  def draw_horz_line(y)
    line_y = y + line_height / 2 - 1
    contents.fill_rect(0, line_y, contents_width, 2, line_color)
  end

  def line_color
    color = normal_color
    color.alpha = 48
    color
  end
end

#------------------------------------------------------------------------------
# ■ Scene_Status: Pasar de monstruo con flechas
#------------------------------------------------------------------------------
class Scene_Status < Scene_MenuBase
  alias dark_fantasy_status_update update
  def update
    dark_fantasy_status_update
    return unless SceneManager.scene.equal?(self)
    return if $game_party.members.size <= 1
    if Input.trigger?(:RIGHT)
      Sound.play_cursor
      next_actor
    elsif Input.trigger?(:LEFT)
      Sound.play_cursor
      prev_actor
    end
  end
end

#=============================================================================
# ■■■  SECCION: 12 - Descripcion de habilidades
#=============================================================================
class RPG::UsableItem < RPG::BaseItem
  def potencia
    if @note =~ Etiquetas.re("potencia", Etiquetas::NUM)
      return $1.to_i
    end
    return nil
  end
end

ELEMENT_COLORS = {
  "Fuego" => 2, "Agua" => 23, "Hielo" => 4, "Rayo" => 6,
  "Tierra" => 14, "Viento" => 11, "Luz" => 6, "Oscuridad" => 10,
  "Vacío" => Color.new(110, 120, 170), "Psíquico" => Color.new(250, 116, 180),
  "Normal" => Color.new(200, 200, 190), "Espectro" => Color.new(110, 205, 150)
}

class Window_Help < Window_Base
  ELEMENT_TAG = Etiquetas.re("(?:tipo|elemento)", '([^\]>]+?)')
  HELP_MIN_FONT_SIZE = 14

  alias dark_help_init initialize
  def initialize(line_number = 3)
    dark_help_init(line_number) rescue super(0, 0, Graphics.width, fitting_height(line_number))
    self.opacity = 0
    create_dark_background
  end

  def create_dark_background
    if @dark_bg_sprite
      @dark_bg_sprite.bitmap.dispose if @dark_bg_sprite.bitmap && !@dark_bg_sprite.bitmap.disposed?
      @dark_bg_sprite.dispose unless @dark_bg_sprite.disposed?
    end
    @dark_bg_sprite = Sprite.new
    @dark_bg_sprite.bitmap = Bitmap.new([width, 1].max, [height, 1].max)
    draw_help_background(@dark_bg_sprite.bitmap, width, height)
    @dark_bg_sprite.x = self.x
    @dark_bg_sprite.y = self.y
    @dark_bg_sprite.z = self.z - 1
    @dark_bg_sprite.visible = self.visible && self.openness > 0
    @dark_bg_sprite.opacity = self.openness
  end

  def recreate_dark_background
    create_dark_background
  end

  def draw_help_background(bmp, w, h)
    # Fuera de batalla: mismo panel que el inventario (módulo 08).
    if defined?(DarkFantasyTheme) && DarkFantasyTheme.respond_to?(:draw_panel) &&
       !SceneManager.scene_is?(Scene_Battle)
      DarkFantasyTheme.draw_panel(bmp, w, h)
      return
    end
    if defined?(BattleHUD) && BattleHUD.respond_to?(:draw_box)
      BattleHUD.draw_box(bmp, w, h)
    else
      bmp.clear
      return if w < 2 || h < 2
      edge = Color.new(78, 88, 102, 255)
      bmp.fill_rect(0, 0, w, h, Color.new(7, 9, 12, 255))
      bmp.fill_rect(1, 1, w - 2, h - 2, edge)
      bmp.fill_rect(3, 3, w - 6, h - 6, Color.new(22, 26, 33, 226)) if w > 6 && h > 6
    end
  end

  alias dark_help_update update
  def update
    self.opacity = 0
    dark_help_update
    if @dark_bg_sprite
      @dark_bg_sprite.x = self.x
      @dark_bg_sprite.y = self.y
      @dark_bg_sprite.z = self.z - 1
      @dark_bg_sprite.visible = self.visible && self.openness > 0
      @dark_bg_sprite.opacity = self.openness
    end
  end

  alias dark_help_dispose dispose
  def dispose
    if @dark_bg_sprite
      @dark_bg_sprite.bitmap.dispose if @dark_bg_sprite.bitmap && !@dark_bg_sprite.bitmap.disposed?
      @dark_bg_sprite.dispose unless @dark_bg_sprite.disposed?
      @dark_bg_sprite = nil
    end
    dark_help_dispose
  end

  alias skillinfo_set_item set_item
  def set_item(item)
    @element_type = nil
    @skill_potencia = nil
    @skill_icon = nil
    @skill_precision = nil # ← Línea nueva
    if item.is_a?(RPG::Skill)
      @element_type = $1.strip if item.note =~ ELEMENT_TAG
      @skill_potencia = item.potencia if item.respond_to?(:potencia)
      @skill_icon = item.icon_index if item.icon_index && item.icon_index > 0
      @skill_precision = item.success_rate if item.success_rate && item.success_rate > 0 # ← Línea nueva
    end
    @from_item = true
    skillinfo_set_item(item)
    @from_item = false
  end

  alias skillinfo_set_text set_text
  def set_text(text)
    unless @from_item
      @element_type = nil
      @skill_potencia = nil
      @skill_icon = nil
    end
    skillinfo_set_text(text)
  end

  def refresh
    contents.clear
    return unless @text

    header = @element_type || @skill_potencia || @skill_icon
    y0 = 0
    if header
      draw_skillinfo_header(4, 0)
      y0 = line_height
    end
    draw_wrapped_text(@text, 4, y0)
  end

  def draw_skillinfo_header(x, y)
    contents.font.size = Font.default_size
    if @skill_icon
      draw_icon(@skill_icon, x, y)
      x += 24
    end
    if @element_type
      change_color(element_color(@element_type))
      draw_text(x, y, contents_width, line_height, @element_type)
      x += contents.text_size(@element_type).width
      if @skill_potencia || @skill_precision
        change_color(normal_color)
        draw_text(x, y, contents_width, line_height, "   ")
        x += contents.text_size("   ").width
      end
    end
    if @skill_potencia
      change_color(system_color)
      texto = "Pot. #{@skill_potencia}"
      draw_text(x, y, contents_width, line_height, texto)
      x += contents.text_size(texto).width
      if @skill_precision
        change_color(normal_color)
        draw_text(x, y, contents_width, line_height, "   ")
        x += contents.text_size("   ").width
      end
    end
    if @skill_precision
      change_color(system_color)
      texto = "Prec. #{@skill_precision}%"
      draw_text(x, y, contents_width, line_height, texto)
    end
    change_color(normal_color)
  end

  def wrap_lines(text, avail)
    result = []
    text.to_s.split(/\r?\n/, -1).each do |paragraph|
      result.concat(wrap_paragraph(paragraph, avail))
    end
    result.pop while result.size > 1 && result.last == ""
    result = [""] if result.empty?
    result
  end

  def text_width(str)
    icons = str.scan(/\\i\[\d+\]/i).size
    contents.text_size(strip_codes(str)).width + icons * 24
  end

  def strip_codes(str)
    str.gsub(/\\[A-Za-z]+\[\d+\]/, "").gsub(/\\[A-Za-z]/, "")
  end
end

#=============================================================================
# ■■■  SECCION: Dibujo de tipos
#=============================================================================
class Window_Base < Window
  def element_color(type)
    type = MonsterTypes.canon(type) if defined?(MonsterTypes)
    v = ELEMENT_COLORS[type]
    return v if v.is_a?(Color)
    text_color(v || 0)
  end

end

#=============================================================================
# ■■■  SECCION: EVs en el panel de datos
#=============================================================================
class Window_Status < Window_Selectable
  alias ev_draw_monster_info draw_monster_info
  def draw_monster_info(x, y)
    ev_draw_monster_info(x, y)
    return unless @actor.respond_to?(:ev_total)
    yy = y + line_height * 6.5
    change_color(system_color)
    draw_text(x, yy, 100, line_height, "EVs:")
    change_color(normal_color)
    draw_text(x + 90, yy, 90, line_height, "#{@actor.ev_total}/#{EVConfig::EV_MAX_TOTAL}")
    change_color(normal_color)
  end
end

#=============================================================================
# ■■■  SECCION: 2 - Scene_MonsterPC
#=============================================================================
class Window_PCMonsterList < Window_Selectable
  attr_reader :mode

  def initialize(x, y, width, height)
    super(x, y, width, height)
    @mode = :box
    refresh
    self.index = 0
  end

  def mode=(new_mode)
    return if @mode == new_mode
    @mode = new_mode
    refresh
  end

  def item_max
    @data ? @data.size : 0
  end

  def current_actor
    (@data && index >= 0) ? @data[index] : nil
  end

  def refresh
    make_item_list
    create_contents
    draw_all_items
    self.index = item_max - 1 if index >= item_max
  end

  def make_item_list
    if @mode == :party
      @data = $game_party.all_members.compact
    else
      ids = $game_monster_box || []
      @data = ids.map { |id| $game_actors[id] }.compact
    end
  end

  def draw_item(index)
    actor = @data[index]
    return unless actor
    rect = item_rect_for_text(index)
    draw_actor_name(actor, rect.x, rect.y)
    draw_actor_level(actor, rect.x + 120, rect.y)
  end
end

class Window_PCMonsterStatus < Window_Base
  def initialize(x, y, width, height)
    super(x, y, width, height)
  end

  def refresh
    contents.clear
    return unless @actor
    
    color_hab = Color.new(200, 80, 80)
    tipos = MonsterTypeReader.read_types(@actor)
    
    if @actor.respond_to?(:passive_ability)
      @actor.passive_ability ||= @actor.assign_random_passive
      hab = @actor.passive_ability.to_s
    else
      hab = "Ninguna"
    end
    
    draw_actor_name(@actor, 4, 0)
    draw_actor_level(@actor, 4, 20)
    draw_actor_hp(@actor, 4, 42, 130)
    draw_actor_mp(@actor, 4, 64, 130)
    draw_iv_rating(@actor, 4, 64, "Pot.:", 44, 96, false) if respond_to?(:draw_iv_rating)
    
    change_color(system_color)
    draw_text(4, 90, 45, 22, "Tipo:", 0)
    draw_monster_types(tipos, 50, 90, 95)
    change_color(normal_color)
    
    change_color(system_color)
    draw_text(4, 112, 45, 22, "Hab:", 0)
    change_color(color_hab)
    draw_text(50, 112, 95, 22, hab, 0)
    
    change_color(system_color)
    draw_text(4, 150, 90, 22, "Ataque:", 0)
    change_color(nature_stat_color(@actor, 2))
    draw_text(90, 150, 50, 22, @actor.param(2).to_s, 2)
    
    change_color(system_color)
    draw_text(4, 174, 90, 22, "Defensa:", 0)
    change_color(nature_stat_color(@actor, 3))
    draw_text(90, 174, 50, 22, @actor.param(3).to_s, 2)
    
    change_color(system_color)
    draw_text(4, 198, 90, 22, "Atq. Mág.:", 0)
    change_color(nature_stat_color(@actor, 4))
    draw_text(90, 198, 50, 22, @actor.param(4).to_s, 2)
    
    change_color(system_color)
    draw_text(4, 222, 90, 22, "Def. Mág.:", 0)
    change_color(nature_stat_color(@actor, 5))
    draw_text(90, 222, 50, 22, @actor.param(5).to_s, 2)
    
    change_color(system_color)
    draw_text(4, 246, 90, 22, "Velocidad:", 0)
    change_color(nature_stat_color(@actor, 6))
    draw_text(90, 246, 50, 22, @actor.param(6).to_s, 2)
    
    change_color(system_color)
    draw_text(4, 270, 90, 22, "Suerte:", 0)
    change_color(nature_stat_color(@actor, 7))
    draw_text(90, 270, 50, 22, @actor.param(7).to_s, 2)

    if @actor.respond_to?(:ev_total)
      change_color(system_color)
      draw_text(4, 294, 90, 22, "EVs:", 0)
      change_color(normal_color)
      draw_text(70, 294, 96, 22, "#{@actor.ev_total}/#{EVConfig::EV_MAX_TOTAL}", 0)
    end

    if @actor.respond_to?(:nature_rare?) && @actor.nature_rare?
      change_color(system_color)
      draw_text(4, 318, 90, 22, "Bonus PV", 0)
      change_color(NaturalezaConfig::COLOR_SUBE)
      draw_text(90, 318, 50, 22, "+#{NaturalezaConfig::RARO_PV}%", 2)
    end
  end
end

#=============================================================================
# ■■■  SECCION: 8 - Menu de Estados de Combate
#=============================================================================
class Window_BattleStatus < Window_Selectable
  BUFF_FONT_1_FILA  = 16
  BUFF_FONT_2_FILAS = 12
  BUFF_COLOR_UP     = Color.new(110, 180, 255)
  BUFF_COLOR_DOWN   = Color.new(255, 110, 110)
  BUFF_OFFSET_X     = 0
  BUFF_OFFSET_Y     = 0
  BUFF_PARAMS       = [[2, "ATK"], [3, "DEF"], [4, "MAG"], [6, "VEL"]]

  alias dark_fantasy_draw_item draw_item
  def draw_item(index)
    dark_fantasy_draw_item(index)
    actor = $game_party.members[index]
    return unless actor
    draw_buff_indicators(actor, buff_slot_rect(index))
  end

  def dark_fantasy_buff_stage(actor, param_id)
    buffs = actor.instance_variable_get(:@buffs)
    return 0 unless buffs
    buffs[param_id] || 0
  end

  def buff_slot_rect(index)
    rect = item_rect_for_text(index)
    gauge_w = respond_to?(:gauge_area_width) ? gauge_area_width : 220
    gauge_x = rect.x + rect.width - gauge_w
    if $data_system.opt_display_tp
      Rect.new(gauge_x + 82, rect.y, 64, rect.height)
    else
      Rect.new(gauge_x + 144, rect.y, 76, rect.height)
    end
  end

  def draw_buff_indicators(actor, slot)
    tokens = []
    BUFF_PARAMS.each do |param_id, stat_name|
      stage = dark_fantasy_buff_stage(actor, param_id)
      next if stage == 0
      sign = stage > 0 ? "+#{stage}" : stage.to_s
      tokens << ["#{stat_name}#{sign}", stage > 0]
    end

    x0 = slot.x + BUFF_OFFSET_X
    y0 = slot.y + BUFF_OFFSET_Y

    contents.clear_rect(x0, y0, slot.width, slot.height)
    return if tokens.empty?

    rows   = tokens.size > 2 ? 2 : 1
    cell_w = slot.width / 2
    cell_h = slot.height / rows

    old_size = contents.font.size
    size = rows == 1 ? BUFF_FONT_1_FILA : BUFF_FONT_2_FILAS
    contents.font.size = size

    widest = 0
    tokens.each { |t, _| w = contents.text_size(t).width; widest = w if w > widest }
    while size > 9 && widest > cell_w
      size -= 1
      contents.font.size = size
      widest = 0
      tokens.each { |t, _| w = contents.text_size(t).width; widest = w if w > widest }
    end

    tokens.each_with_index do |(text_string, is_positive), i|
      col = i % 2
      row = i / 2
      change_color(is_positive ? BUFF_COLOR_UP : BUFF_COLOR_DOWN)
      draw_text(x0 + col * cell_w, y0 + row * cell_h, cell_w, cell_h, text_string)
    end

    change_color(normal_color)
    contents.font.size = old_size
  end

  alias dark_fantasy_update update
  def update
    dark_fantasy_update
    check_buff_change
  end

  def check_buff_change
    @buff_cache ||= {}
    changed = false
    $game_party.battle_members.each do |actor|
      current = BUFF_PARAMS.map { |param_id, _| dark_fantasy_buff_stage(actor, param_id) }
      if @buff_cache[actor.id] != current
        @buff_cache[actor.id] = current
        changed = true
      end
    end
    refresh if changed
  end
end

#==============================================================================
# ■■■  SECCION: Indicadores de etapa y rango
#==============================================================================
module EtapaIconos
  COLORES = { :inicial   => Color.new(168, 168, 176),
              :intermedio => Color.new(208, 146,  74),
              :adulto    => Color.new(206,  64,  64),
              :mitico    => Color.new(178, 108, 238) }
  MARCOS  = { :adulto => Color.new(146,  60,  60, 245),
              :mitico => Color.new(142,  74, 196, 245) }
  COLOR_BORDE     = Color.new( 10,   8,   8)
  COLOR_PIP_LLENO = Color.new(236, 196,  72)
  COLOR_PIP_VACIO = Color.new( 70,  64,  56)
  COLOR_NOMBRE_MITICO = Color.new(218, 182, 255)
  TAMANO = 14

  def self.datos(battler)
    return nil unless defined?(RangoConfig) && battler && battler.respond_to?(:etapa)
    etapa = battler.etapa
    return nil unless etapa
    [etapa, battler.rango, RangoConfig.tope(battler)]
  end

  def self.clave(battler)
    d = datos(battler)
    d ? [d[0], d[1]] : nil
  end

  def self.color_marco(battler)
    d = datos(battler)
    (d && MARCOS[d[0]]) || BattleHUD::COLOR_FRAME
  end

  def self.color_nombre(battler)
    d = datos(battler)
    (d && d[0] == :mitico) ? COLOR_NOMBRE_MITICO : BattleHUD::COLOR_NAME
  end

  def self.forma(etapa, dx, dy, rr)
    case etapa
    when :inicial    then dx * dx + dy * dy <= rr * rr
    when :intermedio then dx.abs + dy.abs <= rr
    when :adulto     then dy <= 0 ? dx.abs <= rr * 0.9 : dx.abs <= (rr - dy) * 0.9
    when :mitico     then Math.sqrt(dx.abs) + Math.sqrt(dy.abs) <= Math.sqrt(rr) * 1.35
    else false
    end
  end

  def self.draw(bmp, x, y, etapa, rango = 0, tope = 0)
    return 0 unless etapa
    color = COLORES[etapa] || COLORES[:inicial]
    r = TAMANO / 2.0
    TAMANO.times do |py|
      TAMANO.times do |px|
        dx = px + 0.5 - r
        dy = py + 0.5 - r
        if forma(etapa, dx, dy, r - 1.0)
          bmp.fill_rect(x + px, y + py, 1, 1, color)
        elsif forma(etapa, dx, dy, r)
          bmp.fill_rect(x + px, y + py, 1, 1, COLOR_BORDE)
        end
      end
    end
    pips = [tope, rango].max
    pips = 3 if pips > 3
    px0 = x + TAMANO + 3
    py0 = y + (TAMANO - 4) / 2
    pips.times do |i|
      bmp.fill_rect(px0 + i * 5, py0, 4, 4, COLOR_BORDE)
      lleno = i < rango
      bmp.fill_rect(px0 + i * 5 + 1, py0 + 1, 2, 2, lleno ? COLOR_PIP_LLENO : COLOR_PIP_VACIO)
    end
    pips > 0 ? TAMANO + 3 + pips * 5 : TAMANO
  end

  def self.draw_battler(bmp, x, y, battler)
    d = datos(battler)
    return 0 unless d
    draw(bmp, x, y, d[0], d[1], d[2])
  end
end

class Window_Base < Window
  def draw_etapa_rango(battler, x, y, con_texto = false)
    d = EtapaIconos.datos(battler)
    return 0 unless d
    ancho = EtapaIconos.draw(contents, x, y + 5, d[0], d[1], d[2])
    if con_texto
      change_color(EtapaIconos::COLORES[d[0]])
      draw_text(x + ancho + 6, y, 110, line_height, RangoConfig::NOMBRES_ETAPA[d[0]])
      change_color(normal_color)
    end
    ancho
  end
end

class Window_MenuStatus < Window_Selectable
  alias etapa_draw_item draw_item
  def draw_item(index)
    etapa_draw_item(index)
    actor = $game_party.members[index]
    return unless actor
    rect = item_rect(index)
    draw_etapa_rango(actor, rect.x + 230, rect.y + line_height, true)
  end
end

class Window_Status < Window_Selectable
  alias etapa_draw_monster_info draw_monster_info
  def draw_monster_info(x, y)
    etapa_draw_monster_info(x, y)
    return unless defined?(RangoConfig) && @actor.respond_to?(:etapa)
    yy = y + line_height * 7.5
    change_color(system_color)
    draw_text(x, yy, 60, line_height, "Etapa:")
    if @actor.etapa
      draw_etapa_rango(@actor, x + 60, yy, true)
    else
      change_color(normal_color)
      draw_text(x + 60, yy, 140, line_height, "Sin definir")
    end
    yr = yy + line_height
    change_color(system_color)
    draw_text(x, yr, 60, line_height, "Rango:")
    change_color(normal_color)
    rango = @actor.rango
    texto = rango > 0 ? "#{RangoConfig.romano(rango)} - #{RangoConfig.nombre_rango(rango)}" : "Sin rango"
    draw_text(x + 60, yr, 200, line_height, texto)
    if rango > 0 && !@actor.inscripciones.empty?
      nombres = @actor.inscripciones.map do |k|
        d = RangoConfig::INSCRIPCIONES[k]
        d ? d[:corto] : k.to_s
      end
      contents.font.size = 16
      draw_text(x, yr + line_height, 280, line_height, "Runas: " + nombres.join(", "))
      contents.font.size = Font.default_size
    end
    change_color(normal_color)
  end
end

class Window_PCMonsterStatus < Window_Base
  alias etapa_pc_refresh refresh
  def refresh
    etapa_pc_refresh
    return unless @actor
    draw_etapa_rango(@actor, 70, 19)
  end
end

#=============================================================================
# ■■■  SECCION: 24 - Interfaz de Batalla Dark Fantasy
#=============================================================================
module BattleHUD
  #===========================================================================
  # DURACIÓN DE LA PANTALLA NEGRA AL INICIAR COMBATE (EN SEGUNDOS)
  # Cambia este número para regular la velocidad:
  # 0.2 = pestañeo muy rápido | 0.4 = fluido (recomendado) | 0.8 = más lento
  #===========================================================================
  CORTINA_SEGUNDOS = 0.4

  LOG_LINES            = 4
  STYLE_MESSAGE_WINDOW = true
  HIDE_STATUS_WINDOW   = true

  BOX_IMAGE     = ""
  BOX_OUTLINE   = Color.new(  7,   9,  12, 255)
  BOX_BORDER    = Color.new( 78,  88, 102, 255)
  BOX_BORDER_IN = Color.new( 42,  49,  59, 255)
  BOX_STONE     = Color.new( 58,  64,  74, 255)
  BOX_FILL      = Color.new( 22,  26,  33, 226)
  BOX_BORDER_W  = 1

  HUD_Z   = 90
  PANEL_W = 176

  SHOW_ENEMY  = true
  ENEMY_POS   = [8, 8]
  ENEMY_STACK = 76
  ENEMY_OPTS  = { :name => true, :level => true, :types => true,
                  :numbers => true, :icons => :below, :ph => false, :etapa => true }

  SHOW_PLAYER         = true
  PLAYER_MARGIN_RIGHT = 8
  PLAYER_GAP          = 4
  PLAYER_OPTS = { :name => false, :level => false, :types => true,
                  :numbers => true, :icons => :above, :ph => true, :etapa => false }

  BAR_H        = 14

  PH_VALUE    = lambda { |b| b.respond_to?(:tp) ? b.tp : 0 }
  PH_MAX      = lambda { |b| b.respond_to?(:max_tp) ? b.max_tp : 100 }

  PH_BAR_H     = 6
  COLOR_PH_BG  = Color.new( 14,  14,  18)
  COLOR_PH_C1  = Color.new(150,  90, 210)
  COLOR_PH_C2  = Color.new( 80,  40, 130)
  COLOR_PH_FULL_C1 = Color.new(235, 205,  90)
  COLOR_PH_FULL_C2 = Color.new(170, 130,  30)

  ANIMATE_HP   = true
  ANIM_FRAMES  = 30

  ICON_SIZE    = 24
  ICON_SPACING = 2

  FALLBACK_COLORS = {
    "Fuego"     => Color.new(240,  96,  48), "Tierra"    => Color.new(190, 144,  80),
    "Agua"      => Color.new( 72, 140, 240), "Viento"    => Color.new(140, 214, 240),
    "Luz"       => Color.new(250, 236, 120), "Oscuridad" => Color.new(150, 100, 190),
    "Vacío"     => Color.new(110, 120, 170), "Psíquico"  => Color.new(250, 116, 180),
    "Normal"    => Color.new(200, 200, 190), "Espectro"  => Color.new(110, 205, 150),
  }

  COLOR_OUTLINE  = Color.new(  7,   9,  12, 235)
  COLOR_FRAME    = Color.new( 78,  88, 102, 235)
  COLOR_BG       = Color.new( 22,  26,  33, 220)
  COLOR_BAR_BG   = Color.new( 14,  16,  21, 220)
  COLOR_BAR_EDGE = Color.new(112, 124, 140, 230)
  COLOR_NAME     = Color.new(232, 228, 216)
  COLOR_LEVEL    = Color.new(212, 175,  55)
  COLOR_SEP      = Color.new(150, 146, 140)
  COLOR_BAR_TEXT = Color.new(255, 255, 255)

  def self.text_box_top
    Graphics.height - (LOG_LINES * 24 + 24)
  end

  def self.box_image
    return nil if BOX_IMAGE.empty?
    begin
      Cache.system(BOX_IMAGE)
    rescue
      nil
    end
  end

  def self.draw_box(bmp, w, h)
    bmp.clear
    img = box_image
    if img
      bmp.stretch_blt(Rect.new(0, 0, w, h), img, img.rect)
      return
    end
    return if w < 2 || h < 2
    bmp.fill_rect(0, 0, w, h, BOX_OUTLINE)
    bmp.fill_rect(1, 1, w - 2, h - 2, BOX_BORDER)
    bmp.fill_rect(2, 2, w - 4, h - 4, BOX_BORDER_IN) if w > 4 && h > 4
    bmp.fill_rect(3, 3, w - 6, h - 6, BOX_FILL) if w > 6 && h > 6
  end

  def self.skin_color(n)
    Cache.system("Window").get_pixel(64 + (n % 8) * 8, 96 + (n / 8) * 8)
  end

  def self.type_color(type)
    v = ELEMENT_COLORS[type]
    return v if v.is_a?(Color)
    return skin_color(v) if v.is_a?(Integer)
    FALLBACK_COLORS[type] || Color.new(255, 255, 255)
  end

  def self.types_of(battler)
    battler.respond_to?(:monster_types) ? battler.monster_types : ["Normal"]
  end

  def self.icons_of(battler)
    return [] unless battler
    icons = []
    icons.concat(battler.state_icons) if battler.respond_to?(:state_icons)
    icons.concat(battler.buff_icons) if battler.respond_to?(:buff_icons)
    icons
  end

  def self.draw_icon_on(bmp, icon_index, x, y, size = ICON_SIZE)
    return unless icon_index && icon_index > 0
    iconset = Cache.system("Iconset")
    src = Rect.new(icon_index % 16 * 24, icon_index / 16 * 24, 24, 24)
    if size == 24
      bmp.blt(x, y, iconset, src)
    else
      bmp.stretch_blt(Rect.new(x, y, size, size), iconset, src)
    end
  end
end

class Sprite_BattleBox < Sprite
  def initialize(window, only_with_text)
    super(nil)
    @window = window
    @only_with_text = only_with_text
    @bw = 0
    @bh = 0
    self.visible = false
    update
  end

  def update
    super
    return unless @window && !@window.disposed?

    w = @window.width
    h = @window.height
    if w != @bw || h != @bh
      @bw = w
      @bh = h
      self.bitmap.dispose if self.bitmap && !self.bitmap.disposed?
      self.bitmap = Bitmap.new([w, 1].max, [h, 1].max)
      BattleHUD.draw_box(self.bitmap, w, h)
      self.ox = 0
      self.oy = h / 2
    end
    self.x = @window.x
    self.y = @window.y + h / 2
    self.z = @window.z - 1
    self.zoom_y = @window.openness / 255.0
    
    show = @window.visible && @window.openness > 0 && w > 16 && h > 16
    show = show && @window.line_number > 0 if @only_with_text
    self.visible = show
  end

  def dispose
    self.bitmap.dispose if self.bitmap && !self.bitmap.disposed?
    super
  end
end

class Window_BattleLog < Window_Selectable
  alias bhud_log_initialize initialize
  def initialize
    bhud_log_initialize
    self.opacity = 0
    self.visible = false
    fit_to_bottom_box
    @bhud_box = Sprite_BattleBox.new(self, true)
    self.visible = true
  end

  def fit_to_bottom_box
    return if disposed?
    h = fitting_height(BattleHUD::LOG_LINES)
    if height != h
      self.height = h
      create_contents
    end
    self.y = Graphics.height - height
    self.opacity = 0
    @back_sprite.visible = false if @back_sprite && !@back_sprite.disposed?
    refresh
  end

  def draw_background
  end

  alias bhud_log_update update
  def update
    return if disposed?
    bhud_log_update
    @back_sprite.visible = false if @back_sprite && !@back_sprite.disposed?
    @bhud_box.update if @bhud_box && !disposed?
  end

  alias bhud_log_dispose dispose
  def dispose
    if @bhud_box
      @bhud_box.dispose
      @bhud_box = nil
    end
    bhud_log_dispose
  end
end

class Window_Message < Window_Base
  alias bhud_msg_initialize initialize
  def initialize
    bhud_msg_initialize
    self.opacity = 0
    if BattleHUD::STYLE_MESSAGE_WINDOW && SceneManager.scene.is_a?(Scene_Battle)
      @bhud_box = Sprite_BattleBox.new(self, false)
    end
  end

  alias bhud_msg_update update
  def update
    return if disposed?
    bhud_msg_update
    if @bhud_box && !disposed?
      self.opacity = 0
      @bhud_box.update
    end
  end

  alias bhud_msg_dispose dispose
  def dispose
    if @bhud_box
      @bhud_box.dispose
      @bhud_box = nil
    end
    bhud_msg_dispose
  end
end

#------------------------------------------------------------------------------
# Silencia el mensaje de inicio para que no congele el juego esperando pulsar tecla
#------------------------------------------------------------------------------
module BattleManager
  class << self
    alias dark_curtain_bm_battle_start battle_start
    def battle_start
      dark_curtain_bm_battle_start
      $game_message.clear
    end
  end
end

class Scene_Battle < Scene_Base
  alias bhud_create_status_window create_status_window
  def create_status_window
    bhud_create_status_window
    @status_window.visible = false if BattleHUD::HIDE_STATUS_WINDOW
  end

  #--------------------------------------------------------------------------
  # CORTINA OSCURA AUTOMÁTICA
  #--------------------------------------------------------------------------
  alias dark_curtain_start start
  def start
    dark_curtain_start
    total_frames = (BattleHUD::CORTINA_SEGUNDOS * 60).to_i
    create_battle_start_curtain(total_frames) if total_frames > 0
  end

  def create_battle_start_curtain(frames)
    @battle_curtain_sprite = Sprite.new
    @battle_curtain_sprite.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    @battle_curtain_sprite.bitmap.fill_rect(0, 0, Graphics.width, Graphics.height, Color.new(0, 0, 0, 255))
    @battle_curtain_sprite.z = 9999
    @battle_curtain_total = frames
    @battle_curtain_timer = frames
  end

  # Actualiza la cortina en cada fotograma gráfico para que NUNCA se congele
  alias dark_curtain_update_basic update_basic
  def update_basic
    dark_curtain_update_basic
    update_battle_start_curtain
  end

  def update_battle_start_curtain
    return unless @battle_curtain_sprite
    fade_frames = [(@battle_curtain_total * 0.4).to_i, 1].max
    if @battle_curtain_timer > fade_frames
      @battle_curtain_sprite.opacity = 255
    elsif @battle_curtain_timer > 0
      @battle_curtain_sprite.opacity = (@battle_curtain_timer * 255) / fade_frames
    else
      dispose_battle_start_curtain
    end
    @battle_curtain_timer -= 1
  end

  def dispose_battle_start_curtain
    if @battle_curtain_sprite
      @battle_curtain_sprite.bitmap.dispose if @battle_curtain_sprite.bitmap && !@battle_curtain_sprite.bitmap.disposed?
      @battle_curtain_sprite.dispose
      @battle_curtain_sprite = nil
    end
  end

  alias dark_curtain_terminate terminate
  def terminate
    dispose_battle_start_curtain
    dark_curtain_terminate
  end
end

class Sprite_BattlePanel < Sprite
  MAX_H = 130

  def initialize(viewport, opts)
    super(viewport)
    self.bitmap = Bitmap.new(BattleHUD::PANEL_W, MAX_H)
    self.z = 10
    self.visible = false
    @opts        = opts
    @battler     = nil
    @shown_hp    = nil
    @memo        = nil
    @pos_x       = 0
    @pos_y       = 0
    @from_bottom = false
    @content_h   = 0
    @types       = []
    @icons       = []
  end

  def place(x, y, from_bottom = false)
    @pos_x = x
    @pos_y = y
    @from_bottom = from_bottom
    reposition
  end

  def reposition
    self.x = @pos_x
    self.y = @from_bottom ? @pos_y - @content_h : @pos_y
  end

  def battler=(b)
    return if @battler.equal?(b)
    @battler  = b
    @shown_hp = nil
    @memo     = nil
  end

  def update
    super
    if @battler.nil?
      self.visible = false
      return
    end
    step_hp
    @types = @opts[:types] ? BattleHUD.types_of(@battler) : []
    @icons = @opts[:icons] ? BattleHUD.icons_of(@battler) : []
    @ph = @opts[:ph] ? BattleHUD::PH_VALUE.call(@battler) : nil
    key = [@battler.name, level_of(@battler), @shown_hp, @battler.mhp, @types, @icons, @ph,
           EtapaIconos.clave(@battler)]
    if key != @memo
      @memo = key
      refresh
    end
    self.visible = !@battler.hidden?
  end

  def dispose
    self.bitmap.dispose if self.bitmap && !self.bitmap.disposed?
    super
  end

  private

  def level_of(b)
    lv = b.respond_to?(:level) ? b.level : 1
    (lv && lv > 0) ? lv : 1
  end

  def step_hp
    hp = @battler.hp
    if @shown_hp.nil? || !BattleHUD::ANIMATE_HP
      @shown_hp = hp
    elsif @shown_hp != hp
      step = [(@battler.mhp / BattleHUD::ANIM_FRAMES.to_f).ceil, 1].max
      if @shown_hp < hp
        @shown_hp = [@shown_hp + step, hp].min
      else
        @shown_hp = [@shown_hp - step, hp].max
      end
    end
  end

  def draw_header(bmp, y)
    bmp.font.size = 14
    bmp.font.bold = true
    nx = 8
    if @opts[:etapa]
      ancho = EtapaIconos.draw_battler(bmp, 8, y + 1, @battler)
      nx = 8 + ancho + 5 if ancho > 0
    end
    if @opts[:name]
      bmp.font.color = EtapaIconos.color_nombre(@battler)
      bmp.draw_text(nx, y, bmp.width - 62 - nx, 16, @battler.name, 0)
    end
    if @opts[:level]
      bmp.font.color = BattleHUD::COLOR_LEVEL
      bmp.draw_text(w_right(bmp, 62), y, 54, 16, "Nv.#{level_of(@battler)}", 2)
    end
  end

  def w_right(bmp, offset)
    bmp.width - offset
  end

end

class Spriteset_Battle
  alias bhud_initialize initialize
  def initialize
    bhud_initialize
    create_battle_hud
  end

  alias bhud_update update
  def update
    bhud_update
    update_battle_hud
  end

  alias bhud_dispose dispose
  def dispose
    dispose_battle_hud
    bhud_dispose
  end

  def create_battle_hud
    @bhud_viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @bhud_viewport.z = BattleHUD::HUD_Z

    @bhud_enemy_panels = []
    if BattleHUD::SHOW_ENEMY
      $game_troop.members.each_with_index do |enemy, i|
        panel = Sprite_BattlePanel.new(@bhud_viewport, BattleHUD::ENEMY_OPTS)
        panel.battler = enemy
        panel.place(BattleHUD::ENEMY_POS[0],
                    BattleHUD::ENEMY_POS[1] + i * BattleHUD::ENEMY_STACK)
        @bhud_enemy_panels.push(panel)
      end
    end

    @bhud_player_panel = nil
    if BattleHUD::SHOW_PLAYER
      @bhud_player_panel = Sprite_BattlePanel.new(@bhud_viewport, BattleHUD::PLAYER_OPTS)
      x = Graphics.width - BattleHUD::PANEL_W - BattleHUD::PLAYER_MARGIN_RIGHT
      y = BattleHUD.text_box_top - BattleHUD::PLAYER_GAP
      @bhud_player_panel.place(x, y, true)
    end
  end

  def update_battle_hud
    return unless @bhud_viewport
    @bhud_enemy_panels.each { |panel| panel.update }
    if @bhud_player_panel
      @bhud_player_panel.battler = $game_party.battle_members.first
      @bhud_player_panel.update
    end
  end

  def dispose_battle_hud
    return unless @bhud_viewport
    @bhud_enemy_panels.each { |panel| panel.dispose }
    @bhud_player_panel.dispose if @bhud_player_panel
    @bhud_viewport.dispose
    @bhud_viewport = nil
  end
end

#==============================================================================
# ■ Módulo DarkFantasyWindow: Fondo y bordes unificados automáticos
#==============================================================================
module DarkFantasyWindow
  def initialize(*args)
    super
    self.opacity = 0
    create_dark_background
  end

  def update
    super if defined?(super)
    check_dark_background
  end

  def draw_fallback_box(bmp, w, h)
    bmp.clear
    return if w < 2 || h < 2
    bmp.fill_rect(0, 0, w, h, Color.new(7, 9, 12, 255))
    bmp.fill_rect(1, 1, w - 2, h - 2, Color.new(78, 88, 102, 255))
    bmp.fill_rect(3, 3, w - 6, h - 6, Color.new(22, 26, 33, 226)) if w > 6 && h > 6
  end

  def dispose
    if @dark_bg_sprite
      @dark_bg_sprite.bitmap.dispose if @dark_bg_sprite.bitmap
      @dark_bg_sprite.dispose
      @dark_bg_sprite = nil
    end
    super if defined?(super)
  end

  def recreate_dark_background
    create_dark_background
  end
end

class Window_MenuStatus < Window_Selectable
  include DarkFantasyWindow
end

class Window_Status < Window_Selectable
  include DarkFantasyWindow
end

class Window_SkillList < Window_Selectable
  include DarkFantasyWindow
  def col_max
    return 2
  end
  def spacing
    return 12
  end
end

#==============================================================================
# ■ Scene_Battle: Grilla al fondo, ocultado de comandos y ayuda estándar arriba
#==============================================================================
class Scene_Battle < Scene_Base
  alias dark_fantasy_clean_create_skill_window create_skill_window
  def create_skill_window
    dark_fantasy_clean_create_skill_window
    
    w = Graphics.width
    h = 24 * 3 + 24
    x = 0
    y = Graphics.height - h
    
    @skill_window.width = w
    @skill_window.height = h
    @skill_window.x = x
    @skill_window.y = y
    @skill_window.create_contents
    @skill_window.recreate_dark_background if @skill_window.respond_to?(:recreate_dark_background)
    @skill_window.refresh
  end

  alias dark_fantasy_clean_command_skill command_skill
  def command_skill
    @actor_command_window.hide if @actor_command_window
    dark_fantasy_clean_command_skill
  end

  alias dark_fantasy_clean_on_skill_cancel on_skill_cancel
  def on_skill_cancel
    dark_fantasy_clean_on_skill_cancel
    @actor_command_window.show if @actor_command_window
  end
  
  alias dark_fantasy_clean_command_item command_item
  def command_item
    @actor_command_window.hide if @actor_command_window
    dark_fantasy_clean_command_item
  end

  alias dark_fantasy_clean_on_item_cancel on_item_cancel
  def on_item_cancel
    dark_fantasy_clean_on_item_cancel
    @actor_command_window.show if @actor_command_window
  end
end

class Scene_Status < Scene_MenuBase
  alias dark_fantasy_status_start start
  def start
    dark_fantasy_status_start
    if @help_window
      @help_window.width = Graphics.width
      @help_window.x = 0
      @help_window.y = 0
      @help_window.create_contents if @help_window.respond_to?(:create_contents)
      @help_window.recreate_dark_background if @help_window.respond_to?(:recreate_dark_background)
    end
  end
end

#==============================================================================
# ■ Parche UI Dark Fantasy: Estado de Combate y PC de Monstruos
#==============================================================================
if defined?(Window_PCMonsterList)
  class Window_PCMonsterList < Window_Selectable
    include DarkFantasyWindow if defined?(DarkFantasyWindow)
    
    alias dark_fantasy_pclist_draw_item draw_item if method_defined?(:draw_item)
    def draw_item(index)
      actor = @data ? @data[index] : nil
      if actor
        rect = item_rect(index)
        contents.clear_rect(rect)
        level_text = "Nv.#{actor.level}"
        level_w = text_size(level_text).width + 4
        name_w = rect.width - level_w - 4

        draw_actor_name(actor, rect.x, rect.y, name_w)
        change_color(system_color)
        draw_text(rect.x + rect.width - level_w, rect.y, level_w, line_height, level_text, 2)
        change_color(normal_color)
      else
        dark_fantasy_pclist_draw_item(index) if respond_to?(:dark_fantasy_pclist_draw_item)
      end
    end
  end
end

if defined?(Window_PCMonsterStatus)
  class Window_PCMonsterStatus < Window_Base
    include DarkFantasyWindow if defined?(DarkFantasyWindow)

    def draw_actor_level(actor, x, y)
    end

    if method_defined?(:draw_monster_types)
      alias dark_fantasy_draw_monster_types draw_monster_types
      def draw_monster_types(*args)
        target_actor = args.find { |a| a.is_a?(Game_Actor) } || @actor
        x = args.find { |a| a.is_a?(Numeric) } || 50
        y = args.select { |a| a.is_a?(Numeric) }[1] || (line_height * 3)

        if target_actor
          types = target_actor.respond_to?(:monster_types) ? target_actor.monster_types : ["Normal"]
          cur_x = x
          types.each_with_index do |t, i|
            if i > 0
              change_color(normal_color)
              draw_text(cur_x, y, 14, line_height, " / ")
              cur_x += 14
            end
            short_type = t[0, 3]
            elem_colors = {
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
            contents.font.color = elem_colors[t] || normal_color
            tw = text_size(short_type).width
            draw_text(cur_x, y, tw + 2, line_height, short_type)
            cur_x += tw + 4
          end
          change_color(normal_color)
        else
          dark_fantasy_draw_monster_types(*args)
        end
      end
    end
  end
end

if defined?(Window_BattleMonsterSkills)
  class Window_BattleMonsterSkills < Window_Selectable
    include DarkFantasyWindow if defined?(DarkFantasyWindow)
  end
end

class Scene_Battle < Scene_Base
  alias dark_fantasy_start_actor_command_selection start_actor_command_selection
  def start_actor_command_selection
    dark_fantasy_start_actor_command_selection
    if @actor_command_window
      @actor_command_window.show
      @actor_command_window.activate
    end
  end
end

#==============================================================================
# ■ Corrección de inicialización visual
#==============================================================================
module DarkFantasyWindow
  def self.patch_initializer(klass, alias_name)
    return unless klass
    owns_initialize = klass.instance_methods(false).include?(:initialize) ||
                      klass.private_instance_methods(false).include?(:initialize)
    return unless owns_initialize
    return if klass.instance_methods(false).include?(alias_name)

    klass.class_eval do
      alias_method alias_name, :initialize
      define_method(:initialize) do |*args|
        send(alias_name, *args)
        if respond_to?(:create_dark_background)
          self.opacity = 0
          create_dark_background
        end
      end
    end
  end
end

DarkFantasyWindow.patch_initializer(Window_MenuStatus, :dfw_v15_initialize_menu_status)
DarkFantasyWindow.patch_initializer(Window_Status, :dfw_v15_initialize_status)
DarkFantasyWindow.patch_initializer(Window_SkillList, :dfw_v15_initialize_skill_list)
DarkFantasyWindow.patch_initializer(Window_PCMonsterList, :dfw_v15_initialize_pc_monster_list) if defined?(Window_PCMonsterList)
DarkFantasyWindow.patch_initializer(Window_PCMonsterStatus, :dfw_v15_initialize_pc_monster_status) if defined?(Window_PCMonsterStatus)
# VERSIÓN 5.5 | 2026-11-25 | Estética unificada con el inventario (paneles, paleta y fondo)
#==============================================================================
# ■ MODULO_UI_DARK_FANTASY_GLOBAL (Script Complementario)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
# Resolución adaptada: 640 x 480 px
#
# REGISTRO DE CAMBIOS:
# - v5.3: Barra de HP celeste con escudo y remaches góticos.
# - v5.5: Mismo diseño que MODULO_INVENTARIO: panel con marco de hierro, filete
#         dorado y remaches (draw_inquisitorial_box), paleta unificada y fondo
#         gótico para las escenas de menú (apagable con FONDO_GOTICO = false).
#         No se cambió ningún nombre de método ni de constante existente.
# - v5.4: Integración visual con LevelCap (33_MODULO_EXP_TACTICA):
#         * En Window_Status, muestra [SELLADO] junto al nivel.
#         * En Window_Status, reemplaza "Sig. Nivel: NNNN" por "[SELLADO]".
#         * En Window_MenuStatus, resalta el nivel capeado con indicador.
#==============================================================================

module DarkFantasyTheme
  FONT_SIZE       = 18
  FONT_BOLD       = true
  FONT_SHADOW     = true
  FONT_OUTLINE    = false
  FONT_NAME       = nil
  TEXTO_AWAKENING = "AWAKENING"

  # Nombres temáticos de la Pantalla de Título
  TITLE_NEW_GAME  = "◆ Iniciar Ritual"
  TITLE_CONTINUE  = "◆ Reanudar Vínculo"
  TITLE_SHUTDOWN  = "◆ Romper Pacto"

  # Paleta Gótica Inquisitorial (valores iguales a los de MODULO_INVENTARIO)
  COLOR_FONDO     = Color.new(12, 9, 17, 255)
  COLOR_TARJETA   = Color.new(22, 17, 28, 255)
  COLOR_HIERRO    = Color.new(78, 80, 92, 255)
  COLOR_ORO       = Color.new(200, 160, 64, 255)
  COLOR_REMACHE   = Color.new(236, 205, 120, 255)
  COLOR_SELLADO   = Color.new(255, 110, 110, 255)

  # Colores nuevos para el marco (no reemplazan a ninguno anterior)
  COLOR_HIERRO_OSC   = Color.new(36, 36, 44, 255)
  COLOR_HIERRO_CLARO = Color.new(122, 126, 140, 255)
  COLOR_ORO_OSC      = Color.new(120, 92, 34, 255)
  COLOR_FONDO_1      = Color.new(14, 10, 20, 255)
  COLOR_FONDO_2      = Color.new(30, 22, 30, 255)
  COLOR_TRAMA        = Color.new(22, 17, 28, 255)

  # true = las escenas de menú (estado, habilidades, equipo, guardar, tienda
  # estándar...) usan el fondo gótico del inventario en vez del mapa borroso.
  FONDO_GOTICO    = true

  @fondo_gotico = nil

  # Borde rectangular de g píxeles de grosor.
  def self.borde(bmp, x, y, w, h, color, g = 1)
    bmp.fill_rect(x, y, w, g, color)
    bmp.fill_rect(x, y + h - g, w, g, color)
    bmp.fill_rect(x, y, g, h, color)
    bmp.fill_rect(x + w - g, y, g, h, color)
  end

  # Remache circular con brillo.
  def self.remache(bmp, cx, cy, r)
    [[r + 1, COLOR_HIERRO_OSC], [r, COLOR_HIERRO]].each do |rad, col|
      (-rad..rad).each do |dy|
        (-rad..rad).each do |dx|
          next if dx * dx + dy * dy > rad * rad
          bmp.set_pixel(cx + dx, cy + dy, col)
        end
      end
    end
    bmp.set_pixel(cx - r / 2, cy - r / 2, COLOR_HIERRO_CLARO)
  end

  # Panel del inventario: fondo oscuro, hierro, filete dorado y remaches.
  def self.draw_panel(bmp, w, h)
    bmp.clear
    return if w < 2 || h < 2
    bmp.fill_rect(0, 0, w, h, COLOR_FONDO)
    return if w < 10 || h < 10
    borde(bmp, 0, 0, w, h, COLOR_HIERRO_OSC)
    borde(bmp, 1, 1, w - 2, h - 2, COLOR_HIERRO)
    borde(bmp, 2, 2, w - 4, h - 4, COLOR_ORO_OSC)
    borde(bmp, 3, 3, w - 6, h - 6, COLOR_ORO)
    return if w < 20 || h < 20
    [[6, 6], [w - 7, 6], [6, h - 7], [w - 7, h - 7]].each do |cx, cy|
      remache(bmp, cx, cy, 1)
    end
  end

  # Fondo de pantalla completa (se dibuja una sola vez y se reutiliza).
  def self.fondo_gotico
    w = Graphics.width
    h = Graphics.height
    if @fondo_gotico.nil? || @fondo_gotico.disposed? ||
       @fondo_gotico.width != w || @fondo_gotico.height != h
      bmp = Bitmap.new(w, h)
      bmp.gradient_fill_rect(0, 0, w, h, COLOR_FONDO_1, COLOR_FONDO_2, true)
      0.step(w, 32) { |x| bmp.fill_rect(x, 0, 1, h, COLOR_TRAMA) }
      borde(bmp, 0, 0, w, h, COLOR_HIERRO_OSC, 2)
      borde(bmp, 2, 2, w - 4, h - 4, COLOR_HIERRO, 2)
      borde(bmp, 4, 4, w - 8, h - 8, COLOR_HIERRO_CLARO, 1)
      borde(bmp, 5, 5, w - 10, h - 10, COLOR_HIERRO_OSC, 1)
      borde(bmp, 6, 6, w - 12, h - 12, COLOR_ORO, 1)
      borde(bmp, 7, 7, w - 14, h - 14, COLOR_ORO_OSC, 1)
      [[11, 11], [w - 12, 11], [11, h - 12], [w - 12, h - 12]].each do |cx, cy|
        remache(bmp, cx, cy, 3)
      end
      @fondo_gotico = bmp
    end
    @fondo_gotico
  end
end

module KeyboardDirect
  GET_ASYNC = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i') rescue nil

  def self.trigger_r_or_shift?
    if GET_ASYNC
      is_down = (GET_ASYNC.call(0x52) & 0x8000) != 0
      triggered = is_down && !@r_was_down
      @r_was_down = is_down
      return true if triggered
    end
    Input.trigger?(:A) || Input.trigger?(:R)
  end
end

module DarkFantasyGlobalUI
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

  def self.get_skill_type(skill)
    return nil unless skill.is_a?(RPG::Skill)
    if skill.note =~ /\[(?:tipo|elemento):([^\]]+)\]/i
      return $1.strip
    end
    nil
  end

  def self.get_battler_types(battler)
    return ["Normal"] unless battler
    if battler.respond_to?(:monster_types) && battler.monster_types
      return battler.monster_types
    elsif defined?(MonsterTypeReader) && MonsterTypeReader.respond_to?(:read_types)
      return MonsterTypeReader.read_types(battler)
    end
    types = []
    notes = ""
    if battler.is_a?(Game_Enemy)
      notes += battler.enemy.note.to_s
      if battler.enemy.note =~ /\[actor:(\d+)\]/i
        actor_id = $1.to_i
        notes += " " + $data_actors[actor_id].note.to_s if $data_actors[actor_id]
      end
    elsif battler.is_a?(Game_Actor)
      notes += battler.actor.note.to_s
    end
    notes.scan(/\[(?:tipo|elemento):([^\]]+)\]/i) do |match|
      types << match[0].strip
    end
    types.empty? ? ["Normal"] : types
  end

  def self.calc_effectiveness(atk_type, def_types)
    return 1.0 unless atk_type && def_types && !def_types.empty?
    if defined?(MonsterTypes) && MonsterTypes.respond_to?(:total_rate)
      return MonsterTypes.total_rate(atk_type, def_types)
    end
    mult = 1.0
    def_types.each do |dtype|
      sub = MATRIX[atk_type]
      val = sub ? (sub[dtype] || 1.0) : 1.0
      mult *= val
    end
    mult
  end

  def self.apply(klass)
    return unless klass && klass.is_a?(Class)
    klass.class_eval do
      include DarkFantasyWindow unless include?(DarkFantasyWindow)
      alias_name = :"df_glob_init_#{klass.name.downcase}"
      unless method_defined?(alias_name) || private_method_defined?(alias_name)
        alias_method alias_name, :initialize
        define_method(:initialize) do |*args|
          send(alias_name, *args)
          self.opacity = 0
          create_dark_background if respond_to?(:create_dark_background)
        end
      end
    end
  end

  def self.apply_instance(win)
    return unless win.is_a?(Window)
    win.extend(DarkFantasyWindow) unless win.is_a?(DarkFantasyWindow)
    win.opacity = 0
    if win.respond_to?(:create_dark_background)
      win.create_dark_background unless win.instance_variable_get(:@dark_bg_sprite)
    end
  end
end

module DataManager
  class << self
    unless method_defined?(:df_save_header_faces)
      alias df_save_header_faces make_save_header
    end
    def make_save_header
      header = df_save_header_faces
      begin
        if $game_party
          members = $game_party.all_members[0...4].compact rescue []
          header[:party_faces] = members.map do |actor|
            [actor.face_name.to_s, actor.face_index.to_i, actor.level.to_i]
          end
        end
      rescue
        header[:party_faces] = []
      end
      header
    end
  end
end

#==============================================================================
# ■ INYECCIÓN DE TIPOGRAFÍA NÍTIDA UNIVERSAL
#==============================================================================
class Window_Base < Window
  unless method_defined?(:df_universal_create_contents)
    alias df_universal_create_contents create_contents
  end
  def create_contents
    df_universal_create_contents
    apply_dark_fantasy_font
  end

  unless method_defined?(:df_universal_reset_font)
    alias df_universal_reset_font reset_font_settings
  end
  def reset_font_settings
    df_universal_reset_font
    apply_dark_fantasy_font
  end

  def apply_dark_fantasy_font
    return unless contents
    contents.font.name    = DarkFantasyTheme::FONT_NAME if DarkFantasyTheme::FONT_NAME
    contents.font.size    = DarkFantasyTheme::FONT_SIZE
    contents.font.bold    = DarkFantasyTheme::FONT_BOLD
    contents.font.shadow  = DarkFantasyTheme::FONT_SHADOW
    contents.font.outline = DarkFantasyTheme::FONT_OUTLINE
  end
end

#==============================================================================
# ■ Canvas Gótico Acorazado (DarkFantasyWindow)
#==============================================================================
module DarkFantasyWindow
  def create_dark_background
    if @dark_bg_sprite
      @dark_bg_sprite.bitmap.dispose if @dark_bg_sprite.bitmap && !@dark_bg_sprite.bitmap.disposed?
      @dark_bg_sprite.dispose unless @dark_bg_sprite.disposed?
    end
    @dark_bg_sprite = Sprite.new(self.viewport)
    @dark_bg_sprite.bitmap = Bitmap.new([width, 1].max, [height, 1].max)

    draw_inquisitorial_box(@dark_bg_sprite.bitmap, width, height)

    @dark_bg_sprite.x = self.x
    @dark_bg_sprite.y = self.y
    @dark_bg_sprite.z = self.z - 1
    @dark_bg_sprite.visible = self.visible && self.openness > 0
    @dark_bg_sprite.opacity = self.openness
  end

  # (mismo nombre y parámetros de siempre; ahora dibuja el panel del inventario)
  def draw_inquisitorial_box(bmp, w, h)
    DarkFantasyTheme.draw_panel(bmp, w, h)
  end

  def check_dark_background
    return if disposed?
    self.opacity = 0
    if @dark_bg_sprite.nil? || @dark_bg_sprite.disposed? || (@dark_bg_sprite.viewport != self.viewport)
      create_dark_background
    else
      if @dark_bg_sprite.bitmap &&
         (@dark_bg_sprite.bitmap.width != width || @dark_bg_sprite.bitmap.height != height)
        recreate_dark_background
      end
      @dark_bg_sprite.x = self.x
      @dark_bg_sprite.y = self.y
      @dark_bg_sprite.z = self.z - 1
      @dark_bg_sprite.visible = self.visible && self.openness > 0
      @dark_bg_sprite.opacity = self.openness
    end
  end

  def recreate_dark_background
    create_dark_background
  end
end

class Scene_MenuBase < Scene_Base
  unless method_defined?(:df_glob_cleanup_terminate)
    alias df_glob_cleanup_terminate terminate
  end
  def terminate
    instance_variables.each do |var|
      obj = instance_variable_get(var)
      if obj.is_a?(Window) && !obj.disposed?
        obj.dispose
      elsif obj.is_a?(Array)
        obj.each { |item| item.dispose if item.is_a?(Window) && !item.disposed? }
      end
    end
    df_glob_cleanup_terminate
  end
end

#==============================================================================
# ■ Fondo gótico para las escenas de menú (igual al del inventario)
#   Las escenas del inventario y de la tienda de mercaderes dibujan su propio
#   fondo, así que se las salta.
#==============================================================================
class Scene_MenuBase < Scene_Base
  unless method_defined?(:df_gothic_create_background)
    alias df_gothic_create_background create_background
  end
  def create_background
    if DarkFantasyTheme::FONDO_GOTICO && !df_fondo_propio?
      @background_sprite = Sprite.new
      @background_sprite.bitmap = DarkFantasyTheme.fondo_gotico
      @background_sprite.z = 0
    else
      df_gothic_create_background
    end
  end

  def df_fondo_propio?
    n = self.class.name.to_s
    n == "Scene_Inventario" || n == "Scene_TiendaMercader"
  end
end

[
  :Window_MenuCommand, :Window_Gold,
  :Window_ItemCategory, :Window_ItemList,
  :Window_SkillCommand, :Window_SkillStatus,
  :Window_EquipCommand, :Window_EquipStatus, :Window_EquipSlot, :Window_EquipItem,
  :Window_ShopCommand, :Window_ShopBuy, :Window_ShopSell, :Window_ShopNumber, :Window_ShopStatus,
  :Window_SaveFile, :Window_GameEnd,
  :Window_PartyCommand, :Window_ActorCommand, :Window_BattleItem
].each do |sym|
  if Object.const_defined?(sym)
    klass = Object.const_get(sym)
    DarkFantasyGlobalUI.apply(klass) if klass.is_a?(Class)
  end
end

class Window_ActorCommand < Window_Command
  unless method_defined?(:df_clean_add_command)
    alias df_clean_add_command add_command
  end
  def add_command(name, symbol, enabled = true, ext = nil)
    return if symbol == :despertar || name.to_s =~ /despertar/i
    df_clean_add_command(name, symbol, enabled, ext)
  end
end

#==============================================================================
# ■ PANTALLA DE TÍTULO RÚNICA
#==============================================================================
class Window_TitleCommand < Window_Command
  include DarkFantasyWindow

  def initialize
    super(0, 0)
    update_placement
    self.opacity = 0
    create_dark_background if respond_to?(:create_dark_background)
  end

  def make_command_list
    add_command(DarkFantasyTheme::TITLE_NEW_GAME, :new_game)
    add_command(DarkFantasyTheme::TITLE_CONTINUE, :continue, continue_enabled)
    add_command(DarkFantasyTheme::TITLE_SHUTDOWN, :shutdown)
  end

  def select(index)
    old_idx = self.index
    super(index)
    if old_idx != index
      redraw_item(old_idx) if old_idx && old_idx >= 0
      redraw_item(index) if index && index >= 0
    end
  end
end

#==============================================================================
# ■ TIENDAS DARK FANTASY
#==============================================================================
class Scene_Shop < Scene_MenuBase
  unless method_defined?(:df_shop_safe_start)
    alias df_shop_safe_start start
  end
  def start
    df_shop_safe_start
    instance_variables.each do |var|
      win = instance_variable_get(var)
      next unless win.is_a?(Window)
      win.opacity = 0
      DarkFantasyGlobalUI.apply_instance(win)
    end
  end

  unless method_defined?(:df_shop_safe_dummy)
    alias df_shop_safe_dummy create_dummy_window
  end
  def create_dummy_window
    df_shop_safe_dummy
    if @dummy_window
      @dummy_window.opacity = 0
      DarkFantasyGlobalUI.apply_instance(@dummy_window)
    end
  end
end

#==============================================================================
# ■ REDISEÑO DE PANELES DE BATALLA & BARRA DE HP CON ESCUDO CELESTE
#==============================================================================
class Sprite_BattlePanel < Sprite
  BAR_H    = 13
  PH_BAR_H = 13

  def draw_types(bmp, x, y)
    bmp.font.size = 13
    bmp.font.bold = true
    desp = @battler.respond_to?(:despertar_type) ? @battler.despertar_type : nil

    @types.each_with_index do |type, i|
      if i > 0
        bmp.font.color = BattleHUD::COLOR_SEP
        sw = bmp.text_size(" / ").width
        bmp.draw_text(x, y, sw + 4, 16, " / ", 0)
        x += sw
      end

      es_desp = (desp && desp == type && @types.size > 1)
      texto_tipo = es_desp ? "◆#{type}" : type
      bmp.font.color = BattleHUD.type_color(type)
      tw = bmp.text_size(texto_tipo).width
      bmp.draw_text(x, y, tw + 4, 16, texto_tipo, 0)
      x += tw
    end
  end

  def dibujar_escudo_hud(bmp)
    return unless @battler && @battler.respond_to?(:tiene_escudo?) && @battler.tiene_escudo?
    return unless bmp && !bmp.disposed?

    w = bmp.width
    bar_y = @battler.is_a?(Game_Enemy) ? 38 : 25
    bar_x = 8
    bar_w = w - 16
    bar_h = 18

    c_borde_cyan = Color.new(60, 210, 255)
    c1_cyan      = Color.new(50, 205, 255)
    c2_cyan      = Color.new(15, 125, 185)

    bmp.fill_rect(bar_x - 1, bar_y - 1, bar_w + 2, 1, c_borde_cyan)
    bmp.fill_rect(bar_x - 1, bar_y + bar_h, bar_w + 2, 1, c_borde_cyan)
    bmp.fill_rect(bar_x - 1, bar_y - 1, 1, bar_h + 2, c_borde_cyan)
    bmp.fill_rect(bar_x + bar_w, bar_y - 1, 1, bar_h + 2, c_borde_cyan)

    rate = @battler.mhp > 0 ? [@battler.hp.to_f / @battler.mhp, 1.0].min : 0.0
    fill = (bar_w * rate).to_i
    if fill > 0
      bmp.gradient_fill_rect(bar_x, bar_y, fill, bar_h, c1_cyan, c2_cyan)
      bmp.fill_rect(bar_x, bar_y, fill, 1, Color.new(255, 255, 255, 90))
    end

    bmp.font.size   = 11
    bmp.font.bold   = true
    bmp.font.shadow = true
    bmp.font.color  = Color.new(255, 255, 255)
    bmp.draw_text(bar_x, bar_y - 1, bar_w, bar_h + 2, "#{@battler.hp}/#{@battler.mhp}", 1)

    bmp.font.color = Color.new(80, 220, 255)
    bmp.draw_text(w - 95, 4, 88, 16, "+#{@battler.escudo} Escudo", 2)
    bmp.font.color = Color.new(255, 255, 255)
  end

  alias sigil_v53_escudo_update update rescue nil
  def update
    sigil_v53_escudo_update if respond_to?(:sigil_v53_escudo_update)
    verificar_cambio_escudo
  end

  def verificar_cambio_escudo
    return unless @battler
    esc_actual = @battler.respond_to?(:escudo) ? @battler.escudo : 0

    if @ultimo_escudo_registrado != esc_actual
      @ultimo_escudo_registrado = esc_actual
      if respond_to?(:refresh)
        refresh
      elsif respond_to?(:redraw_panel)
        redraw_panel
      end
      dibujar_escudo_hud(bitmap) if esc_actual > 0
    elsif esc_actual > 0
      dibujar_escudo_hud(bitmap)
    end
  end
end

#==============================================================================
# ■ REDISEÑO VISUAL DEL MENÚ PRINCIPAL (Window_MenuStatus)
#==============================================================================
class Window_Base < Window
  def draw_monster_types(types, x, y, width = 180, shorten_doubles = false)
    return unless types
    cursor = x
    use_short = shorten_doubles && types.size > 1
    types.each_with_index do |tipo, i|
      change_color(element_color(tipo))
      texto_mostrado = use_short ? tipo[0, 3] : tipo
      tw = contents.text_size(texto_mostrado).width
      draw_text(cursor, y, tw + 4, line_height, texto_mostrado)
      cursor += tw
      if i < types.size - 1
        change_color(normal_color)
        sw = contents.text_size(" / ").width
        draw_text(cursor, y, sw + 2, line_height, " / ")
        cursor += sw
      end
    end
    change_color(normal_color)
  end
end

class Window_MenuStatus < Window_Selectable
  def draw_item(index)
    actor = $game_party.members[index]
    return unless actor
    rect = item_rect(index)
    
    draw_actor_face(actor, rect.x + 2, rect.y + 2)
    x_info = rect.x + 106
    y0 = rect.y + 2
    y1 = rect.y + line_height + 1
    y2 = rect.y + line_height * 2
    
    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true
    draw_actor_name(actor, x_info, y0, 110)

    # Sellos de Condena
    if actor.respond_to?(:sellos_actuales)
      glifos = ""
      actor.sellos_max.times { |idx| glifos << (idx < actor.sellos_actuales ? "◆ " : "◇ ") }
      c_sello = actor.alma_quebrada? ? Color.new(255, 75, 75) : DarkFantasyTheme::COLOR_REMACHE
      contents.font.size   = 13
      contents.font.bold   = true
      change_color(c_sello)
      draw_text(rect.x + rect.width - 82, y0, 78, 18, glifos.strip, 2)
      change_color(normal_color)
    end

    # Insignia Púrpura de Puntos de Sendero Pendientes
    if actor.respond_to?(:puntos_talento_disponibles) && actor.puntos_talento_disponibles > 0
      pts = actor.puntos_talento_disponibles
      contents.font.size   = 12
      contents.font.bold   = true
      contents.font.shadow = true
      change_color(Color.new(205, 125, 255))
      texto = pts == 1 ? "★ #{pts} Pto (!)" : "★ #{pts} Pts (!)"
      draw_text(rect.x + rect.width - 110, y1, 100, 18, texto, 2)
      change_color(normal_color)
    end
    
    # Nivel con detección de Level Cap ([SELLADO])
    cap_actual = defined?(LevelCap) ? LevelCap.actual : actor.max_level
    esta_sellado = actor.level >= cap_actual

    contents.font.size = 14
    if esta_sellado
      change_color(DarkFantasyTheme::COLOR_SELLADO)
      draw_text(x_info, y1, 60, line_height, "Nv.#{actor.level} ★")
      change_color(normal_color)
    else
      draw_actor_level(actor, x_info, y1)
    end

    tipos = DarkFantasyGlobalUI.get_battler_types(actor)
    x_tipos = x_info + 64
    w_tipos = rect.x + rect.width - x_tipos - 85
    contents.font.size = 15
    contents.font.bold = true
    draw_monster_types(tipos, x_tipos, y1, w_tipos, true)
    contents.font.bold = false
    
    draw_actor_hp(actor, x_info, y2, 145)
    draw_actor_icons(actor, x_info + 152, y2, rect.x + rect.width - (x_info + 152))
  end
end

#==============================================================================
# ■ FICHA DE ESTADO (Window_Status - Paleta Inquisitorial & Level Cap)
#==============================================================================
class Window_Status < Window_Selectable
  def refresh
    contents.clear
    return unless @actor

    draw_actor_face(@actor, 10, 14)

    contents.font.size   = 20
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(normal_color)
    draw_text(120, 12, 200, 26, @actor.name)

    cap_actual   = defined?(LevelCap) ? LevelCap.actual : @actor.max_level
    esta_sellado = @actor.level >= cap_actual

    contents.font.size = 16
    change_color(DarkFantasyTheme::COLOR_ORO)
    draw_text(120, 42, 35, 22, "Nv.")

    if esta_sellado
      change_color(DarkFantasyTheme::COLOR_SELLADO)
      draw_text(155, 42, 30, 22, @actor.level.to_s)
      contents.font.size = 12
      contents.font.bold = true
      draw_text(188, 44, 85, 20, "[SELLADO]")
    else
      change_color(normal_color)
      draw_text(155, 42, 40, 22, @actor.level.to_s)
    end

    if @actor.respond_to?(:sellos_actuales)
      glifos = ""
      @actor.sellos_max.times { |idx| glifos << (idx < @actor.sellos_actuales ? "◆ " : "◇ ") }
      c_sello = @actor.alma_quebrada? ? Color.new(255, 75, 75) : DarkFantasyTheme::COLOR_REMACHE
      contents.font.size   = 15
      contents.font.bold   = true
      change_color(c_sello)
      draw_text(contents_width - 110, 42, 100, 22, glifos.strip, 2)
      change_color(normal_color)
    end

    draw_actor_hp(@actor, 120, 70, 175)
    draw_horz_line(112)

    draw_parameters_clean(6, 122)
    draw_monster_info_clean(244, 122)
  end

  def draw_horz_line(y)
    contents.fill_rect(8, y, contents_width - 16, 1, DarkFantasyTheme::COLOR_HIERRO)
    contents.fill_rect(8, y + 1, contents_width - 16, 1, Color.new(0, 0, 0, 120))
  end

  def draw_parameters_clean(x, y)
    y_stat = y
    6.times do |i|
      param_id = i + 2
      change_color(Color.new(205, 215, 230))
      contents.font.size   = 15
      contents.font.bold   = true
      contents.font.shadow = true
      draw_text(x, y_stat, 95, 22, Vocab::param(param_id))

      change_color(nature_stat_color(@actor, param_id))
      contents.font.size = 16
      contents.font.bold = true
      draw_text(x + 90, y_stat, 42, 22, @actor.param(param_id).to_s, 2)

      if @actor.respond_to?(:evs) && @actor.evs
        change_color(Color.new(160, 185, 215))
        contents.font.size   = 13
        contents.font.bold   = true
        draw_text(x + 138, y_stat, 26, 22, "EV")

        change_color(Color.new(255, 255, 255))
        contents.font.size   = 16
        contents.font.bold   = true
        contents.font.shadow = true
        draw_text(x + 166, y_stat, 40, 22, @actor.evs[param_id].to_s, 2)
      end
      y_stat += 22
    end

    if @actor.respond_to?(:nature_rare?) && @actor.nature_rare?
      change_color(Color.new(205, 215, 230))
      contents.font.size   = 15
      contents.font.bold   = true
      draw_text(x, y_stat, 90, 22, "Bonus PV")
      change_color(NaturalezaConfig::COLOR_SUBE)
      contents.font.size = 16
      contents.font.bold = true
      draw_text(x + 140, y_stat, 66, 22, "+#{NaturalezaConfig::RARO_PV}%", 2)
      y_stat += 22
    end

    hab = @actor.respond_to?(:passive_ability) && @actor.passive_ability ? @actor.passive_ability.to_s : "Ninguna"
    draw_status_passive_box(x, y_stat + 6, 218, contents_height - y_stat - 10, hab)
  end

  def draw_status_passive_box(x, y, w, h, hab_nombre)
    h = [h, 96].max
    contents.fill_rect(x, y, w, h, DarkFantasyTheme::COLOR_TARJETA)
    contents.fill_rect(x, y, w, 1, DarkFantasyTheme::COLOR_HIERRO)
    contents.fill_rect(x, y + h - 1, w, 1, DarkFantasyTheme::COLOR_HIERRO)

    contents.font.size   = 14
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 130, 130))
    draw_text(x + 6, y + 4, w - 12, 18, "★ Pasiva: #{hab_nombre}")

    contents.font.size   = 13
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 255, 255))
    desc = DarkFantasyPassives.desc(hab_nombre)
    draw_status_text_wrapped(desc, x + 6, y + 24, w - 12)
  end

  def draw_status_text_wrapped(text, x, y, max_w)
    lines = []
    current = ""
    text.to_s.split(" ").each do |palabra|
      prueba = current.empty? ? palabra : "#{current} #{palabra}"
      if contents.text_size(prueba).width > max_w
        lines << current
        current = palabra
      else
        current = prueba
      end
    end
    lines << current unless current.empty?

    lines.first(4).each_with_index do |linea, i|
      draw_text(x, y + (i * 18), max_w, 18, linea)
    end
  end

  def draw_monster_info_clean(x, y)
    tipos = DarkFantasyGlobalUI.get_battler_types(@actor) rescue ["Normal"]
    y_info = y

    change_color(DarkFantasyTheme::COLOR_ORO)
    contents.font.size = 17
    contents.font.bold = true
    contents.font.shadow = true
    draw_text(x, y_info, 200, 22, "Datos de Monstruo")
    y_info += 24

    change_color(Color.new(205, 215, 230))
    contents.font.size = 15
    contents.font.bold = true
    draw_text(x, y_info, 50, 22, "Tipo:")
    contents.font.size = 15
    draw_monster_types(tipos, x + 50, y_info, contents_width - x - 55, false)
    y_info += 22

    desp = @actor.respond_to?(:despertar_type) ? @actor.despertar_type : nil
    if desp && defined?(DespertarConfig)
      efecto = DespertarConfig.for_type(desp)
      if efecto
        change_color(Color.new(205, 215, 230))
        contents.font.size = 14
        contents.font.bold = true
        draw_text(x, y_info, 72, 20, "Despertar:")
        
        change_color(BattleHUD.type_color(desp))
        contents.font.size = 14
        contents.font.bold = true
        draw_text(x + 74, y_info, contents_width - x - 78, 20, "◆ #{efecto[:nombre]} (#{desp})")
        y_info += 18

        change_color(Color.new(175, 190, 210))
        contents.font.size = 12
        contents.font.bold = false
        draw_text(x, y_info, contents_width - x - 4, 18, efecto[:descripcion])
        y_info += 20
      end
    end

    change_color(Color.new(205, 215, 230))
    contents.font.size = 14
    contents.font.bold = true
    draw_text(x, y_info, 90, 20, "Exp. Total:")
    change_color(Color.new(255, 255, 255))
    contents.font.size = 15
    draw_text(x + 95, y_info, 110, 20, @actor.exp.to_s, 2)
    y_info += 20

    # Lógica de EXP Siguiente respetando el Level Cap
    cap_actual   = defined?(LevelCap) ? LevelCap.actual : @actor.max_level
    esta_sellado = @actor.level >= cap_actual

    change_color(Color.new(205, 215, 230))
    contents.font.size = 14
    contents.font.bold = true
    draw_text(x, y_info, 90, 20, "Sig. Nivel:")

    if esta_sellado
      change_color(DarkFantasyTheme::COLOR_SELLADO)
      contents.font.size = 14
      draw_text(x + 95, y_info, 110, 20, "[SELLADO]", 2)
    else
      exp_sig = @actor.max_level? ? "-------" : (@actor.next_level_exp - @actor.exp).to_s
      change_color(Color.new(255, 255, 255))
      contents.font.size = 15
      draw_text(x + 95, y_info, 110, 20, exp_sig, 2)
    end
    y_info += 20

    if respond_to?(:draw_iv_rating)
      contents.font.size = 14
      contents.font.bold = true
      draw_iv_rating(@actor, x, y_info, "Potencial:", 75, 130, false)
      y_info += 20
    end

    if @actor.respond_to?(:ev_total)
      change_color(Color.new(205, 215, 230))
      contents.font.size = 14
      contents.font.bold = true
      draw_text(x, y_info, 75, 20, "EVs:")
      change_color(Color.new(255, 255, 255))
      contents.font.size = 15
      draw_text(x + 75, y_info, 130, 20, "#{@actor.ev_total}/#{EVConfig::EV_MAX_TOTAL}")
      y_info += 20
    end

    if defined?(RangoConfig) && @actor.respond_to?(:etapa)
      change_color(Color.new(205, 215, 230))
      contents.font.size = 14
      contents.font.bold = true
      draw_text(x, y_info, 55, 20, "Etapa:")
      if @actor.etapa
        contents.font.size = 14
        draw_etapa_rango(@actor, x + 55, y_info, true)
      else
        change_color(normal_color)
        contents.font.size = 14
        draw_text(x + 55, y_info, 130, 20, "Sin definir")
      end
      y_info += 20

      change_color(Color.new(205, 215, 230))
      contents.font.size = 14
      contents.font.bold = true
      draw_text(x, y_info, 55, 20, "Rango:")
      change_color(Color.new(255, 255, 255))
      contents.font.size = 15
      rango = @actor.rango
      texto_rango = rango > 0 ? "#{RangoConfig.romano(rango)} - #{RangoConfig.nombre_rango(rango)}" : "Sin rango"
      draw_text(x + 55, y_info, 200, 20, texto_rango)
      y_info += 20

      if rango > 0 && !@actor.inscripciones.empty?
        nombres = @actor.inscripciones.map do |k|
          d = RangoConfig::INSCRIPCIONES[k]
          d ? d[:corto] : k.to_s
        end
        contents.font.size = 12
        contents.font.bold = true
        draw_text(x, y_info, contents_width - x, 18, "Runas: " + nombres.join(", "))
      end
    end
  end
end

#==============================================================================
# ■ PANTALLA DE GUARDADO (Window_SaveFile - Medallones Acorazados)
#==============================================================================
class Window_SaveFile < Window_Base
  def draw_party_characters(*args)
  end

  def update_cursor
    if @selected
      w = (@name_width || 120) + 8
      cursor_rect.set(8, 8, w, line_height)
    else
      cursor_rect.empty
    end
  end

  def refresh
    contents.clear
    header = DataManager.load_header(@file_index) rescue nil

    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(@selected ? Color.new(255, 220, 80) : DarkFantasyTheme::COLOR_ORO)
    
    file_prefix = (defined?(Vocab::File) && Vocab::File) ? Vocab::File : "Archivo"
    file_num    = (@file_index ? @file_index + 1 : 1).to_s
    name_str    = "#{file_prefix} #{file_num}"
    @name_width = text_size(name_str).width || 120
    draw_text(12, 12, 120, 24, name_str)

    if header.nil?
      change_color(Color.new(115, 125, 140))
      contents.font.size   = 14
      contents.font.bold   = false
      contents.font.shadow = true
      draw_text(145, 34, 200, 24, "- Partida vacía -")
      return
    end

    draw_party_medallions(header, 142, 12)

    contents.font.size   = 12
    contents.font.bold   = false
    contents.font.shadow = true
    change_color(Color.new(165, 180, 200))
    draw_text(contents_width - 110, 12, 100, 18, "Tiempo", 2)

    contents.font.size   = 15
    contents.font.bold   = true
    change_color(Color.new(245, 245, 250))
    playtime_str = (header[:playtime_s] rescue nil) || "00:00:00"
    draw_text(contents_width - 110, 32, 100, 22, playtime_str.to_s, 2)
  end

  def draw_party_medallions(header, start_x, start_y)
    return unless header && header.is_a?(Hash)
    faces_data = header[:party_faces]
    return unless faces_data && faces_data.is_a?(Array)

    faces_data.each_with_index do |data, i|
      next unless data && data.is_a?(Array)
      face_name  = data[0]
      face_index = data[1] || 0
      level      = data[2] || 1
      next if face_name.to_s.empty?
      draw_save_cameo(face_name, face_index, level, start_x + (i * 58), start_y)
    end
  end

  def draw_save_cameo(face_name, face_index, level, mx, my)
    return if face_name.to_s.empty?
    mw = 46
    mh = 46

    contents.fill_rect(mx - 2, my - 2, mw + 4, mh + 4, Color.new(7, 9, 12))
    contents.fill_rect(mx - 1, my - 1, mw + 2, mh + 2, DarkFantasyTheme::COLOR_ORO)
    contents.fill_rect(mx, my, mw, mh, Color.new(18, 22, 28))

    begin
      face = Cache.face(face_name)
      src_rect  = Rect.new((face_index % 4) * 96, (face_index / 4) * 96, 96, 96)
      dest_rect = Rect.new(mx, my, mw, mh)
      contents.stretch_blt(dest_rect, face, src_rect)
    rescue
    end

    gold = DarkFantasyTheme::COLOR_REMACHE
    contents.fill_rect(mx, my, 4, 1, gold); contents.fill_rect(mx, my + 1, 1, 3, gold)
    contents.fill_rect(mx + mw - 4, my, 4, 1, gold); contents.fill_rect(mx + mw - 1, my + 1, 1, 3, gold)
    contents.fill_rect(mx, my + mh - 1, 4, 1, gold); contents.fill_rect(mx, my + mh - 4, 1, 3, gold)
    contents.fill_rect(mx + mw - 4, my + mh - 1, 4, 1, gold); contents.fill_rect(mx + mw - 1, my + mh - 4, 1, 3, rivet) rescue nil

    contents.font.size   = 11
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(240, 240, 245))
    draw_text(mx - 4, my + mh + 2, mw + 8, 16, "Nv.#{level}", 1)
  end
end

#==============================================================================
# ■ SELECCIÓN DE TARGET EN COMBATE (Tarjetas Góticas)
#==============================================================================
class Window_BattleSkillTargetInfo < Window_Base
  include DarkFantasyWindow

  def initialize
    super(0, 0, 220, fitting_height(1))
    self.viewport = nil
    self.z = 250
    self.visible = false
  end

  def set_data(action_item, target_battler)
    @action_item = action_item
    @target = target_battler
    refresh
  end

  def refresh
    contents.clear
    return unless @action_item
    
    draw_icon(@action_item.icon_index, 2, 0) if @action_item.icon_index && @action_item.icon_index > 0
    x_offset = (@action_item.icon_index && @action_item.icon_index > 0) ? 28 : 4
    
    if @action_item.is_a?(RPG::Skill)
      skill_type = DarkFantasyGlobalUI.get_skill_type(@action_item)
      target_types = DarkFantasyGlobalUI.get_battler_types(@target)
      mult = DarkFantasyGlobalUI.calc_effectiveness(skill_type, target_types)

      if skill_type.nil? || @target.nil? || mult == 1.0
        text_color = Color.new(245, 245, 245)
        tag = ""
      elsif mult > 1.0
        text_color = Color.new(90, 205, 255)
        tag = " ▲"
      elsif mult == 0.0
        text_color = Color.new(140, 140, 140)
        tag = " ⊘"
      else
        text_color = Color.new(255, 105, 105)
        tag = " ▼"
      end

      contents.font.shadow = true
      change_color(text_color)
      name_w = contents_width - x_offset - 26
      draw_text(x_offset, 0, name_w, line_height, @action_item.name)
      
      unless tag.empty?
        draw_text(contents_width - 24, 0, 24, line_height, tag, 1)
      end
    else
      contents.font.shadow = true
      change_color(Color.new(245, 245, 245))
      name_w = contents_width - x_offset - 6
      draw_text(x_offset, 0, name_w, line_height, @action_item.name)
    end
    change_color(normal_color)
  end
end

class Window_BattleEnemy < Window_Selectable
  include DarkFantasyWindow

  def window_width; 220; end
  def col_max; 1; end
  def item_max; $game_troop.alive_members.size; end
  def enemy; $game_troop.alive_members[@index]; end

  def show
    update_compact_placement
    select(0) if @index < 0
    refresh
    super
  end

  def update_compact_placement
    self.viewport = nil
    self.z = 250
    self.width = window_width
    count = [$game_troop.alive_members.size, 1].max
    self.height = fitting_height([count, 2].min)
    
    total_w = 220 * 2 + 10
    start_x = (Graphics.width - total_w) / 2
    self.x = start_x + 220 + 10
    self.y = Graphics.height - self.height - 12
    
    create_contents
    recreate_dark_background if respond_to?(:recreate_dark_background)
  end

  def refresh
    contents.clear
    draw_all_items
  end

  def draw_item(index)
    enemy_obj = $game_troop.alive_members[index]
    return unless enemy_obj
    rect = item_rect_for_text(index)
    change_color(Color.new(245, 245, 245))
    contents.font.shadow = true
    draw_text(rect, enemy_obj.name, 1)
  end
end

class Window_BattleActor < Window_BattleStatus
  include DarkFantasyWindow

  def window_width; 220; end
  def col_max; 1; end
  def item_max; $game_party.battle_members.size; end

  def show
    update_compact_placement
    select(0) if @index < 0
    refresh
    super
  end

  def update_compact_placement
    self.viewport = nil
    self.z = 250
    self.width = window_width
    count = [$game_party.battle_members.size, 1].max
    self.height = fitting_height([count, 2].min)
    
    total_w = 220 * 2 + 10
    start_x = (Graphics.width - total_w) / 2
    self.x = start_x + 220 + 10
    self.y = Graphics.height - self.height - 12
    
    create_contents
    recreate_dark_background if respond_to?(:recreate_dark_background)
  end

  def refresh
    contents.clear
    draw_all_items
  end

  def draw_item(index)
    actor = $game_party.battle_members[index]
    return unless actor
    rect = item_rect_for_text(index)
    change_color(Color.new(245, 245, 245))
    contents.font.shadow = true
    draw_text(rect, actor.name, 1)
  end
end

#==============================================================================
# ■ Scene_Battle: Integración de Selección de Target
#==============================================================================
class Scene_Battle < Scene_Base
  alias df_target_create_all_windows create_all_windows
  def create_all_windows
    df_target_create_all_windows
    create_skill_target_info_window
  end

  def create_skill_target_info_window
    @skill_target_info_window = Window_BattleSkillTargetInfo.new
    total_w = 220 * 2 + 10
    start_x = (Graphics.width - total_w) / 2
    @skill_target_info_window.x = start_x
  end

  alias df_glob_select_enemy_selection select_enemy_selection
  def select_enemy_selection
    @skill_window.hide if @skill_window
    @item_window.hide if @item_window
    @actor_command_window.hide if @actor_command_window
    df_glob_select_enemy_selection
    update_target_skill_info
  end

  alias df_glob_select_actor_selection select_actor_selection
  def select_actor_selection
    @skill_window.hide if @skill_window
    @item_window.hide if @item_window
    @actor_command_window.hide if @actor_command_window
    df_glob_select_actor_selection
    update_target_skill_info
  end

  alias df_glob_on_enemy_cancel on_enemy_cancel
  def on_enemy_cancel
    @skill_target_info_window.hide if @skill_target_info_window
    df_glob_on_enemy_cancel
    @skill_window.show if @actor_command_window && @actor_command_window.current_symbol == :skill
    @item_window.show if @actor_command_window && @actor_command_window.current_symbol == :item
  end

  alias df_glob_on_actor_cancel on_actor_cancel
  def on_actor_cancel
    @skill_target_info_window.hide if @skill_target_info_window
    df_glob_on_actor_cancel
    @skill_window.show if @actor_command_window && @actor_command_window.current_symbol == :skill
    @item_window.show if @actor_command_window && @actor_command_window.current_symbol == :item
  end

  alias df_glob_on_enemy_ok on_enemy_ok
  def on_enemy_ok
    @skill_target_info_window.hide if @skill_target_info_window
    df_glob_on_enemy_ok
  end

  alias df_glob_on_actor_ok on_actor_ok
  def on_actor_ok
    @skill_target_info_window.hide if @skill_target_info_window
    df_glob_on_actor_ok
  end

  alias df_target_update update
  def update
    df_target_update
    update_target_skill_info if @skill_target_info_window && @skill_target_info_window.visible
    check_despertar_key_trigger
    check_active_windows_style
  end

  def check_despertar_key_trigger
    return unless @actor_command_window && @actor_command_window.active
    actor = BattleManager.actor
    return unless actor
    return unless defined?(Despertar) ? Despertar.ph_full?(actor) : (actor.tp >= 100)
    
    if KeyboardDirect.trigger_r_or_shift?
      Sound.play_ok
      if respond_to?(:command_despertar)
        command_despertar
      elsif @actor_command_window.has_handler?(:despertar)
        @actor_command_window.call_handler(:despertar)
      end
    end
  end

  def update_target_skill_info
    return unless @skill_target_info_window
    action_item = nil
    if @actor_command_window && @actor_command_window.current_symbol == :item
      action_item = @item_window ? @item_window.item : nil
    else
      action_item = @skill_window ? @skill_window.item : nil
    end

    target = nil
    if @enemy_window && @enemy_window.active
      target = @enemy_window.enemy
      @skill_target_info_window.y = @enemy_window.y
    elsif @actor_window && @actor_window.active
      target = $game_party.battle_members[@actor_window.index]
      @skill_target_info_window.y = @actor_window.y
    end
    @skill_target_info_window.set_data(action_item, target)
    @skill_target_info_window.show
  end

  def check_active_windows_style
    instance_variables.each do |var|
      win = instance_variable_get(var)
      next unless win.is_a?(Window)
      next if win.is_a?(Window_BattleLog)
      if win.visible && win.openness > 0 && win.opacity > 0
        DarkFantasyGlobalUI.apply_instance(win)
      end
    end
  end

  alias df_target_terminate terminate
  def terminate
    @skill_target_info_window.dispose if @skill_target_info_window
    df_target_terminate
  end
end

[
  :Window_BattleParty, :Window_PartySwitch, :Window_Relevo,
  :Window_MonsterSwitch, :Window_BattleMonsterList, :Window_SwitchParty,
  :Window_PartySelect, :Window_MonsterParty, :Window_BattleActorList
].each do |sym|
  if Object.const_defined?(sym)
    klass = Object.const_get(sym)
    DarkFantasyGlobalUI.apply(klass) if klass.is_a?(Class)
  end
end

#==============================================================================
# ■ MÓDULO DE DIÁLOGOS Y ELECCIONES NÍTIDAS
#==============================================================================
class Window_Message < Window_Base
  unless method_defined?(:df_msg_safe_init)
    alias df_msg_safe_init initialize
  end
  def initialize
    df_msg_safe_init
    self.opacity = 0
    @bhud_box = Sprite_BattleBox.new(self, false) if defined?(Sprite_BattleBox)
  end

  unless method_defined?(:df_msg_safe_update)
    alias df_msg_safe_update update
  end
  def update
    df_msg_safe_update
    if @bhud_box && !disposed?
      self.opacity = 0
      @bhud_box.update
    end
  end

  unless method_defined?(:df_msg_safe_dispose)
    alias df_msg_safe_dispose dispose
  end
  def dispose
    @bhud_box.dispose if @bhud_box
    @bhud_box = nil
    df_msg_safe_dispose
  end
end

class Window_ChoiceList < Window_Command
  unless method_defined?(:df_choice_safe_init)
    alias df_choice_safe_init initialize
  end
  def initialize(message_window)
    df_choice_safe_init(message_window)
    self.opacity = 0
    @bhud_box = Sprite_BattleBox.new(self, false) if defined?(Sprite_BattleBox)
  end

  unless method_defined?(:df_choice_safe_update)
    alias df_choice_safe_update update
  end
  def update
    df_choice_safe_update
    if @bhud_box && !disposed?
      self.opacity = 0
      @bhud_box.update
    end
  end

  unless method_defined?(:df_choice_safe_dispose)
    alias df_choice_safe_dispose dispose
  end
  def dispose
    @bhud_box.dispose if @bhud_box
    @bhud_box = nil
    df_choice_safe_dispose
  end
end

class Window_KeyItem < Window_ItemList
  alias df_fix_keyitem_init initialize
  def initialize(message_window)
    df_fix_keyitem_init(message_window)
    self.openness = 0
    if @dark_bg_sprite
      @dark_bg_sprite.visible = false
      @dark_bg_sprite.opacity = 0
    end
  end
end

#==============================================================================
# ■ LIMPIEZA INSTANTÁNEA AL SALIR DEL MENÚ (Evita fantasmas en Scene_Map)
#==============================================================================
class Scene_Base
  def df_hide_all_dark_ui
    if @background_sprite && !@background_sprite.disposed?
      @background_sprite.visible = false
      @background_sprite.opacity = 0
    end
    instance_variables.each do |var|
      obj = instance_variable_get(var)
      df_hide_single_ui_obj(obj)
      if obj.is_a?(Array)
        obj.each { |item| df_hide_single_ui_obj(item) }
      end
    end
    ObjectSpace.each_object(Window_Gold) do |gw|
      next if gw.disposed?
      gw.visible = false
      gw.openness = 0
      bg = gw.instance_variable_get(:@dark_bg_sprite)
      if bg && !bg.disposed?
        bg.visible = false
        bg.opacity = 0
      end
    end
  end

  def df_hide_single_ui_obj(obj)
    if obj.is_a?(Window) && !obj.disposed?
      obj.visible = false
      obj.openness = 0
      bg = obj.instance_variable_get(:@dark_bg_sprite)
      if bg && !bg.disposed?
        bg.visible = false
        bg.opacity = 0
      end
    elsif obj.is_a?(Sprite) && !obj.disposed?
      obj.visible = false
      obj.opacity = 0
    end
  end
end

class Scene_MenuBase < Scene_Base
  alias df_instant_clean_return return_scene
  def return_scene
    df_hide_all_dark_ui
    df_instant_clean_return
  end

  alias df_instant_clean_term2 terminate
  def terminate
    df_hide_all_dark_ui
    df_instant_clean_term2
  end
end

class Window_MapName < Window_Base
  alias df_fix_mapname_update update
  def update
    df_fix_mapname_update
    if @dark_bg_sprite && !@dark_bg_sprite.disposed?
      @dark_bg_sprite.visible = !$game_map.display_name.empty? && self.contents_opacity > 0
      @dark_bg_sprite.opacity = self.contents_opacity
    end
  end
end

class Window_Gold < Window_Base
  alias df_sync_gold_init initialize
  def initialize
    df_sync_gold_init
    df_sync_gold_bg
  end

  alias df_sync_gold_y= y=
  def y=(val)
    self.df_sync_gold_y = val
    df_sync_gold_bg
  end

  alias df_sync_gold_x= x=
  def x=(val)
    self.df_sync_gold_x = val
    df_sync_gold_bg
  end

  alias df_sync_gold_update update
  def update
    df_sync_gold_update
    df_sync_gold_bg
  end

  def df_sync_gold_bg
    if @dark_bg_sprite && !@dark_bg_sprite.disposed?
      @dark_bg_sprite.x = self.x
      @dark_bg_sprite.y = self.y
      @dark_bg_sprite.visible = self.visible && self.openness > 0 && self.y > 0 && !SceneManager.scene_is?(Scene_Map)
    end
  end
end


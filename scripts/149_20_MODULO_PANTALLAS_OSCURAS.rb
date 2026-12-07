# VERSIÓN 1.0 | 2026-10-18 | Menú de título sin caja (letras y luz) y ventana del Caramelo Raro oscura
#==============================================================================
# ■ 20 - MODULO_PANTALLAS_OSCURAS
#------------------------------------------------------------------------------
# Rediseña dos pantallas que seguían con el estilo del motor base:
#
#   1) MENÚ DE TÍTULO: sin caja ni símbolos. Solo las letras y una luz cálida
#      que se desliza hasta la opción elegida. La opción activa se ve dorada, las
#      demás en plata ceniza y las deshabilitadas apagadas.
#   2) VENTANA DEL CARAMELO RARO: marco oscuro de la interfaz del juego, con el
#      retrato del monstruo, el cambio de nivel, la cantidad y los controles.
#
# Los textos del título salen de DarkFantasyTheme (módulo 08):
#   TITLE_NEW_GAME, TITLE_CONTINUE, TITLE_SHUTDOWN  (el "◆" inicial se ignora).
#
# ETIQUETAS: este módulo no usa etiquetas.
# NECESITA: 08 UI_DARK_FANTASY_GLOBAL (marco oscuro) y 16 CARAMELO_RARO.
# ORDEN EN EL EDITOR: debajo del 19.
#==============================================================================

module PantallasConfig
  #--------------------------------------------------------------------------
  # MENÚ DE TÍTULO
  #--------------------------------------------------------------------------
  TITULO_Y         = 0.64     # Altura del menú (fracción de la pantalla)
  TITULO_ANCHO     = 340      # Ancho de la zona del menú
  TITULO_ALTO_ITEM = 38       # Alto de cada opción
  TITULO_FUENTE    = 24       # Tamaño de letra

  COLOR_ACTIVA     = Color.new(255, 226, 130)   # Dorado
  COLOR_NORMAL     = Color.new(190, 196, 208)   # Plata ceniza
  COLOR_APAGADA    = Color.new(95, 100, 112)    # Deshabilitada
  COLOR_BORDE      = Color.new(0, 0, 0, 230)    # Contorno de las letras
  COLOR_LUZ        = [255, 190, 80]             # Luz bajo la opción activa (R, G, B)

  #--------------------------------------------------------------------------
  # CARAMELO RARO
  #--------------------------------------------------------------------------
  CARAMELO_ANCHO = 470
  CARAMELO_ALTO  = 214
  COLOR_ORO      = Color.new(245, 215, 90)
end

#==============================================================================
# ■ PantallasUI: luz suave reutilizable (se dibuja una sola vez)
#==============================================================================
module PantallasUI
  @luces = {}

  def self.luz(w, h, color)
    clave = [w, h, color]
    @luces[clave] ||= begin
      bmp = Bitmap.new(w, h)
      cx = w / 2.0
      cy = h / 2.0
      h.times do |y|
        w.times do |x|
          dx = (x + 0.5 - cx) / cx
          dy = (y + 0.5 - cy) / cy
          d  = Math.sqrt(dx * dx + dy * dy)
          next if d >= 1.0
          a = ((1.0 - d) ** 1.8) * 255
          bmp.set_pixel(x, y, Color.new(color[0], color[1], color[2], a.round))
        end
      end
      bmp
    end
  end
end

#==============================================================================
# ■ Menú de título: letras y luz, sin caja
#==============================================================================
class Window_TitleCommand < Window_Command
  # Sin fondo oscuro (las ventanas del tema lo crean solas; aquí se anula)
  def create_dark_background
  end

  def recreate_dark_background
  end

  def check_dark_background
    self.opacity = 0
  end

  alias titulo_oscuro_initialize initialize
  def initialize
    titulo_oscuro_initialize
    self.opacity = 0
    crear_luz
  end

  def window_width
    PantallasConfig::TITULO_ANCHO
  end

  def item_height
    PantallasConfig::TITULO_ALTO_ITEM
  end

  def window_height
    item_height * 3 + standard_padding * 2
  end

  def update_placement
    self.x = (Graphics.width - width) / 2
    self.y = (Graphics.height * PantallasConfig::TITULO_Y).to_i
  end

  # Sin cursor rectangular: la luz hace de cursor
  def update_cursor
    cursor_rect.empty
  end

  def crear_luz
    @luz = Sprite.new
    @luz.bitmap = PantallasUI.luz(width + 60, item_height + 30, PantallasConfig::COLOR_LUZ)
    @luz.blend_type = 1
    @luz.z = self.z - 1
    @luz.opacity = 0
    @luz_t = 0
    @luz_y = nil
  end

  def update
    super
    actualizar_luz
  end

  def actualizar_luz
    return unless @luz && !@luz.disposed?
    @luz_t += 1
    visible_ahora = self.visible && self.openness > 0 && self.index >= 0
    @luz.visible = visible_ahora
    return unless visible_ahora
    objetivo = self.y + standard_padding + self.index * item_height + item_height / 2 - @luz.bitmap.height / 2
    @luz_y = objetivo.to_f if @luz_y.nil?
    @luz_y += (objetivo - @luz_y) * 0.25
    @luz.x = self.x + width / 2 - @luz.bitmap.width / 2
    @luz.y = @luz_y.to_i
    @luz.z = self.z - 1
    pulso = 0.80 + 0.20 * Math.sin(@luz_t * 0.07)
    @luz.opacity = (self.openness * pulso * 0.75).to_i
  end

  def draw_item(index)
    rect = item_rect(index)
    contents.clear_rect(rect)
    activa = (index == self.index)
    habilitada = command_enabled?(index)
    nombre = command_name(index).to_s.sub(/\A[◆\s]+/, "")

    contents.font.size      = PantallasConfig::TITULO_FUENTE
    contents.font.bold      = true
    contents.font.shadow    = false
    contents.font.outline   = true
    contents.font.out_color = PantallasConfig::COLOR_BORDE

    if !habilitada
      change_color(PantallasConfig::COLOR_APAGADA)
    elsif activa
      change_color(PantallasConfig::COLOR_ACTIVA)
    else
      change_color(PantallasConfig::COLOR_NORMAL)
    end
    draw_text(rect, nombre, 1)
    change_color(normal_color)
  end

  alias titulo_oscuro_dispose dispose
  def dispose
    @luz.dispose if @luz && !@luz.disposed?
    titulo_oscuro_dispose
  end
end

#==============================================================================
# ■ Ventana del Caramelo Raro en el estilo oscuro del juego
#==============================================================================
class Window_CarameloCantidad < Window_Base
  include DarkFantasyWindow   # marco oscuro, se actualiza y se libera solo

  alias caramelo_oscuro_initialize initialize
  def initialize
    caramelo_oscuro_initialize
    self.width  = PantallasConfig::CARAMELO_ANCHO
    self.height = PantallasConfig::CARAMELO_ALTO
    create_contents
    self.x = (Graphics.width  - width)  / 2
    self.y = (Graphics.height - height) / 2
    self.opacity = 0
  end

  def refresh
    contents.clear
    return unless @actor && @item
    oro   = PantallasConfig::COLOR_ORO
    w     = contents_width
    texto = Color.new(205, 215, 230)

    # Retrato con marco dorado
    contents.fill_rect(2, 2, 100, 100, Color.new(160, 130, 50))
    contents.fill_rect(3, 3, 98, 98, Color.new(14, 17, 22))
    draw_face(@actor.face_name, @actor.face_index, 4, 4)

    x0 = 120
    # Objeto
    draw_icon(@item.icon_index, x0, 2) if @item.icon_index > 0
    ajustar_fuente(20)
    change_color(oro)
    draw_text(x0 + 30, 0, w - x0 - 30, 26, @item.name)

    # Monstruo y cambio de nivel
    ajustar_fuente(17)
    change_color(Color.new(255, 255, 255))
    draw_text(x0, 32, w - x0, 22, @actor.name)

    ajustar_fuente(22)
    change_color(texto)
    actual = "Nv #{@actor.level}"
    draw_text(x0, 58, 80, 26, actual)
    ancho_actual = contents.text_size(actual).width
    change_color(oro)
    draw_text(x0 + ancho_actual + 10, 58, 30, 26, "→")
    draw_text(x0 + ancho_actual + 44, 58, 100, 26, "Nv #{nivel_resultante}")

    # Cantidad
    ajustar_fuente(17)
    change_color(system_color)
    draw_text(x0, 94, 90, 22, "Cantidad:")
    ajustar_fuente(20)
    change_color(oro)
    draw_text(x0 + 94, 92, 40, 24, "<")
    change_color(Color.new(255, 255, 255))
    draw_text(x0 + 124, 92, 56, 24, @cantidad.to_s, 1)
    change_color(oro)
    draw_text(x0 + 184, 92, 40, 24, ">")
    ajustar_fuente(15)
    change_color(texto)
    draw_text(x0 + 220, 94, 110, 22, "de #{@maximo}")

    # Barra de cantidad
    bw = w - x0 - 4
    contents.fill_rect(x0, 122, bw, 6, Color.new(20, 24, 30, 230))
    ratio = @maximo > 0 ? [@cantidad.to_f / @maximo, 1.0].min : 0.0
    contents.gradient_fill_rect(x0, 122, (bw * ratio).to_i, 6, Color.new(160, 110, 30), oro) if ratio > 0

    # Divisor y controles
    contents.fill_rect(4, 142, w - 8, 1, Color.new(70, 82, 98, 200))
    ajustar_fuente(14)
    change_color(system_color)
    draw_text(0, 150, w, 20, "Izq/Der: 1    Arriba/Abajo: 10    Enter: usar    Esc: volver", 1)
    change_color(normal_color)
  end

  def ajustar_fuente(tam)
    contents.font.size   = tam
    contents.font.bold   = true
    contents.font.shadow = true
  end
end

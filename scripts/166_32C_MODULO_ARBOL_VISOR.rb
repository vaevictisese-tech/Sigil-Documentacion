# VERSIÓN 0.3.0 | 2026-12-03 | ETAPA 3: visor 2D del árbol con COMPRA de nodos
#   v0.3.0: se compra con Z (con confirmación), los nodos muestran su estado
#           (comprado / disponible / bloqueado), cambio de monstruo con Shift.
#   v0.2.0: FIX error al cerrar (pisaba el @viewport de Scene_Base), flechas de
#           costado entre carriles y opciones de compuerta, líneas en tramos chicos.
#==============================================================================
# ■ 32C_MODULO_ARBOL_VISOR  (ETAPAS 2 y 3 de 5)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# QUÉ HACE
#   Muestra el árbol de 32B_MODULO_ARBOL_DE_PASIVAS en un plano virtual de
#   3028 x 3028 px. La pantalla es una "mirilla": al moverte entre nodos la cámara
#   se desliza suave hasta centrar el nodo activo. Se compra con Z (pide
#   confirmación). Los puntos, las reglas y el reinicio están en
#   32D_MODULO_ARBOL_COMPRAS. Todavía NO cambia el combate (etapa 4).
#
# CÓMO ABRIRLO (para probar)
#   En un evento: "Llamar Script" con:     ver_arbol
#   o en cualquier script:                 SceneManager.call(Scene_ArbolPasivas)
#   (abre el árbol del monstruo del menú; si no hay, el primero del grupo)
#
# CONTROLES
#   Flechas : ir al nodo vecino en esa dirección (por las conexiones)
#             De costado (izq/der en ATQ y MAT, arriba/abajo en DEF y MDF) se
#             cambia de carril u opción de compuerta sin volver atrás.
#   Z       : comprar el nodo (1 punto). Pide confirmación: Z = sí, X = no.
#   Q / W   : saltar al inicio del cuadrante anterior / siguiente
#   Shift   : cambiar de monstruo          S : volver al centro
#   X       : salir
#
# COLORES DE LOS NODOS
#   dorados = comprados | normales = se pueden comprar ahora
#   grises = conectados pero algo lo impide (puntos o límites) | oscuros = lejanos
#
# MEMORIA
#   No hay un bitmap gigante. Cada nodo y cada línea son sprites chicos dentro de
#   un Viewport propio: la cámara solo mueve su origen (ox/oy). Todo se crea al
#   abrir y se libera al cerrar.
#
# DEPENDENCIAS: 32B (datos), 32D (compras) y
#               08_MODULO_UI_DARK_FANTASY_GLOBAL v5.5 (fondo y paneles).
#==============================================================================

module Sigil_ArbolUI
  # Paneles de la pantalla (640x480)
  P_CAB   = [14,  12, 612,  54]
  P_ARBOL = [14,  70, 612, 282]
  P_DET   = [14, 356, 612,  80]
  P_CTRL  = [14, 440, 612,  28]
  VISTA   = [22,  78, 596, 266]   # x, y, ancho y alto de la "mirilla"

  VEL_CAMARA       = 0.2    # 0.1 = lenta, 0.5 = muy rápida
  UMBRAL_DIRECCION = 0.5    # coseno mínimo para considerar que un vecino "está en esa dirección"
  ORDEN_CUADRANTES = [:atk, :def, :mat, :mdf]

  C_ORO        = Color.new(200, 160, 64)
  C_ORO_CLARO  = Color.new(236, 205, 120)
  C_ORO_OSC    = Color.new(120, 92, 34)
  C_HIERRO     = Color.new(78, 80, 92)
  C_HIERRO_OSC = Color.new(36, 36, 44)
  C_FONDO_NODO = Color.new(14, 10, 20)
  C_TEXTO      = Color.new(232, 226, 214)
  C_SUAVE      = Color.new(160, 152, 140)
  C_LINEA      = Color.new(112, 98, 72)

  COLOR_STAT = {
    :atk_pct  => Color.new(220, 70, 60),   :mat_pct => Color.new(170, 90, 230),
    :def_pct  => Color.new(230, 170, 60),  :mdf_pct => Color.new(80, 200, 220),
    :mhp_flat => Color.new(90, 200, 100),  :agi_flat => Color.new(200, 210, 235),
    :cdmg_pct => Color.new(255, 220, 80)
  }
  COLOR_CUADRANTE = {
    :atk => Color.new(220, 70, 60), :mat => Color.new(170, 90, 230),
    :def => Color.new(230, 170, 60), :mdf => Color.new(80, 200, 220)
  }
  NOMBRE_CORTO = { :atk => "ATQ", :mat => "MAT", :def => "DEF", :mdf => "MDF" }
  NOMBRE_TIPO = { :menor => "Nodo menor", :especial => "Nodo especial", :notable => "Notable",
                  :keystone => "Keystone", :puente => "Puente" }

  #----------------------------------------------------------------------------
  # Dibujo
  #----------------------------------------------------------------------------
  def self.cuadrado(bmp, x, y, tam, borde, relleno, grosor)
    bmp.fill_rect(x, y, tam, tam, borde)
    bmp.fill_rect(x + grosor, y + grosor, tam - grosor * 2, tam - grosor * 2, relleno)
  end

  # Rombo de radio r con el centro en (cx, cy).
  def self.rombo(bmp, cx, cy, r, color)
    (-r..r).each do |dy|
      w = r - dy.abs
      bmp.fill_rect(cx - w, cy + dy, w * 2 + 1, 1, color)
    end
  end

  def self.circulo(bmp, cx, cy, r, color)
    (-r..r).each do |dy|
      w = Math.sqrt(r * r - dy * dy).to_i
      bmp.fill_rect(cx - w, cy + dy, w * 2 + 1, 1, color)
    end
  end

  # Línea nítida (sin suavizado) de g píxeles de grosor.
  def self.linea(bmp, x1, y1, x2, y2, color, g)
    if x1 == x2
      bmp.fill_rect(x1, [y1, y2].min, g, (y2 - y1).abs + g, color)
    elsif y1 == y2
      bmp.fill_rect([x1, x2].min, y1, (x2 - x1).abs + g, g, color)
    else
      dx = (x2 - x1).abs
      dy = (y2 - y1).abs
      sx = x1 < x2 ? 1 : -1
      sy = y1 < y2 ? 1 : -1
      err = dx - dy
      loop do
        bmp.fill_rect(x1, y1, g, g, color)
        break if x1 == x2 && y1 == y2
        e2 = err * 2
        if e2 > -dy
          err -= dy
          x1 += sx
        end
        if e2 < dx
          err += dx
          y1 += sy
        end
      end
    end
  end

  def self.oscuro(c, f)
    Color.new((c.red * f).to_i, (c.green * f).to_i, (c.blue * f).to_i)
  end

  # Ícono (24x24) del Iconset centrado en un bitmap.
  def self.icono(bmp, indice, x, y)
    return unless indice
    bmp.blt(x, y, Cache.system("Iconset"),
            Rect.new(indice % 16 * 24, indice / 16 * 24, 24, 24))
  end

  def self.indice_icono(id)
    n = Sigil_Arbol.nodo(id)
    return nil unless n && n[:efecto][:talento] && defined?(Sigil_Talents)
    info = Sigil_Talents::TALENTOS[n[:efecto][:talento]]
    info ? info[:icono] : nil
  end

  # Color del nodo: por estadística, o por cuadrante si es un talento.
  def self.color_nodo(id)
    n = Sigil_Arbol.nodo(id)
    return C_ORO_CLARO unless n
    ef = n[:efecto]
    return(COLOR_CUADRANTE[n[:q]] || C_ORO) if ef[:talento]
    COLOR_STAT[ef.keys.first] || C_TEXTO
  end

  # Bitmap de un nodo según su tipo (menor, puente, especial, notable, keystone).
  def self.bitmap_nodo(id)
    n = Sigil_Arbol.nodo(id)
    col = color_nodo(id)
    osc = oscuro(col, 0.35)
    icono = indice_icono(id)
    case n[:tipo]
    when :menor
      bmp = Bitmap.new(20, 20)
      cuadrado(bmp, 0, 0, 20, col, osc, 2)
      cuadrado(bmp, 6, 6, 8, col, col, 0)
    when :puente
      bmp = Bitmap.new(16, 16)
      circulo(bmp, 8, 8, 7, C_HIERRO_OSC)
      circulo(bmp, 8, 8, 5, col)
    when :especial
      bmp = Bitmap.new(37, 37)
      rombo(bmp, 18, 18, 18, C_ORO_OSC)
      rombo(bmp, 18, 18, 16, osc)
      icono ? icono(bmp, icono, 6, 6) : rombo(bmp, 18, 18, 9, col)
    when :notable
      bmp = Bitmap.new(36, 36)
      cuadrado(bmp, 0, 0, 36, C_ORO, C_FONDO_NODO, 2)
      cuadrado(bmp, 3, 3, 30, col, osc, 1)
      icono(bmp, icono, 6, 6)
    when :keystone
      bmp = Bitmap.new(48, 48)
      cuadrado(bmp, 0, 0, 48, C_ORO_CLARO, C_FONDO_NODO, 3)
      cuadrado(bmp, 5, 5, 38, col, osc, 2)
      [[0, 0], [44, 0], [0, 44], [44, 44]].each { |x, y| bmp.fill_rect(x, y, 4, 4, C_ORO_CLARO) }
      icono(bmp, icono, 12, 12)
    else
      bmp = Bitmap.new(16, 16)
    end
    bmp
  end

  # El centro: origen de los cuatro cuadrantes.
  def self.bitmap_centro
    bmp = Bitmap.new(46, 46)
    circulo(bmp, 23, 23, 22, C_ORO_OSC)
    circulo(bmp, 23, 23, 20, C_FONDO_NODO)
    rombo(bmp, 23, 23, 14, C_ORO_CLARO)
    rombo(bmp, 23, 23, 10, C_FONDO_NODO)
    rombo(bmp, 23, 23, 5, C_ORO)
    bmp
  end
end

#==============================================================================
# Sprites del árbol (viven dentro de un Viewport: la cámara mueve su ox/oy)
#==============================================================================
class Sprite_ArbolNodo < Sprite
  attr_reader :nodo_id

  def initialize(viewport, id)
    super(viewport)
    @nodo_id = id
    self.bitmap = (id == Sigil_Arbol::CENTRO) ? Sigil_ArbolUI.bitmap_centro : Sigil_ArbolUI.bitmap_nodo(id)
    self.ox = bitmap.width / 2
    self.oy = bitmap.height / 2
    pos = Sigil_Arbol.pos_de(id)
    self.x = pos[0]
    self.y = pos[1]
    self.z = 20
  end

  # Estado según el monstruo: :comprado, :disponible, :regla o :lejano.
  def estado=(e)
    return if @estado == e
    @estado = e
    case e
    when :comprado
      self.tone = Tone.new(80, 60, 0, 0)
      self.opacity = 255
    when :disponible
      self.tone = Tone.new(0, 0, 0, 0)
      self.opacity = 255
    when :regla
      self.tone = Tone.new(0, 0, 0, 160)
      self.opacity = 150
    else
      self.tone = Tone.new(-40, -40, -40, 220)
      self.opacity = 85
    end
  end
end

class Sprite_ArbolArista < Sprite
  GROSOR = 2
  MARGEN = 2

  # Un tramo de línea entre dos puntos del plano (pa y pb son [x, y]).
  def initialize(viewport, pa, pb)
    super(viewport)
    minx = [pa[0], pb[0]].min
    miny = [pa[1], pb[1]].min
    w = (pa[0] - pb[0]).abs + GROSOR + MARGEN * 2
    h = (pa[1] - pb[1]).abs + GROSOR + MARGEN * 2
    self.bitmap = Bitmap.new(w, h)
    Sigil_ArbolUI.linea(bitmap, pa[0] - minx + MARGEN, pa[1] - miny + MARGEN,
                        pb[0] - minx + MARGEN, pb[1] - miny + MARGEN,
                        Sigil_ArbolUI::C_LINEA, GROSOR)
    self.x = minx - MARGEN - GROSOR / 2
    self.y = miny - MARGEN - GROSOR / 2
    self.z = 10
  end

  # Una línea entre dos nodos comprados (o el centro) se ve dorada.
  def activa=(v)
    return if @activa == v
    @activa = v
    self.tone = v ? Tone.new(110, 80, 10, 0) : Tone.new(0, 0, 0, 0)
  end

  # Crea los tramos (sprites) de la línea entre dos nodos. Las líneas largas se
  # parten para que ningún bitmap sea grande.
  def self.crear_linea(viewport, a, b)
    pa = Sigil_Arbol.pos_de(a)
    pb = Sigil_Arbol.pos_de(b)
    largo = [(pa[0] - pb[0]).abs, (pa[1] - pb[1]).abs].max
    partes = [(largo / 96.0).ceil, 1].max
    puntos = (0..partes).map do |i|
      [(pa[0] + (pb[0] - pa[0]) * i / partes.to_f).round,
       (pa[1] + (pb[1] - pa[1]) * i / partes.to_f).round]
    end
    (0...partes).map { |i| new(viewport, puntos[i], puntos[i + 1]) }
  end
end

# Marco con esquinas doradas que marca el nodo activo.
class Sprite_ArbolCursor < Sprite
  TAM = 62

  def initialize(viewport)
    super(viewport)
    bmp = Bitmap.new(TAM, TAM)
    c = Sigil_ArbolUI::C_ORO_CLARO
    largo = 14
    grueso = 3
    [[0, 0, 1, 1], [TAM, 0, -1, 1], [0, TAM, 1, -1], [TAM, TAM, -1, -1]].each do |x, y, sx, sy|
      bmp.fill_rect(sx > 0 ? x : x - largo, sy > 0 ? y : y - grueso, largo, grueso, c)
      bmp.fill_rect(sx > 0 ? x : x - grueso, sy > 0 ? y : y - largo, grueso, largo, c)
    end
    self.bitmap = bmp
    self.ox = TAM / 2
    self.oy = TAM / 2
    self.z = 30
  end

  def actualizar(frames, pos)
    self.x = pos[0]
    self.y = pos[1]
    self.opacity = 175 + (Math.sin(frames * 0.12) * 80).to_i
  end
end

#==============================================================================
# Ventanas (mismo diseño del inventario)
#==============================================================================
class Window_ArbolCabecera < Window_Base
  def initialize(x, y, w, h)
    super(x, y, w, h)
    self.opacity = 0
    self.z = 450
    @actor = nil
  end

  def standard_padding
    3
  end

  def set_actor(actor)
    @actor = actor
    refresh
  end

  def refresh
    contents.clear
    return unless @actor
    cw = contents_width
    ui = Sigil_ArbolUI
    contents.font.outline = true
    contents.font.size = 20
    contents.font.bold = true
    change_color(ui::C_ORO_CLARO)
    draw_text(8, 0, 150, 24, @actor.name)
    contents.font.size = 15
    change_color(ui::C_ORO)
    draw_text(160, 1, 60, 22, "Nv. #{@actor.level}")
    contents.font.bold = false
    contents.font.size = 14
    change_color(ui::C_SUAVE)
    draw_text(220, 1, cw - 470, 22, "Árbol de Pasivas", 1)

    pts = @actor.arbol_puntos_disponibles
    draw_text(cw - 250, 1, 140, 22, "Puntos libres:", 2)
    contents.font.size = 19
    contents.font.bold = true
    change_color(pts > 0 ? Color.new(255, 225, 80) : Color.new(140, 145, 155))
    draw_text(cw - 106, 0, 98, 24, "#{pts} / #{@actor.arbol_puntos_totales}", 1)

    # Contadores: puntos por cuadrante, notables y keystone.
    contents.font.size = 14
    contents.font.bold = false
    x = 8
    Sigil_Arbol::CUADRANTES.each do |q|
      txt = "#{ui::NOMBRE_CORTO[q]} #{@actor.arbol_contar_cuadrante(q)}/#{Sigil_Arbol::PUNTOS_POR_CUADRANTE}"
      change_color(ui::COLOR_CUADRANTE[q])
      w = contents.text_size(txt).width
      draw_text(x, 24, w + 4, 22, txt)
      x += w + 18
    end
    change_color(ui::C_SUAVE)
    resto = "Notables #{@actor.arbol_contar(:notable)}/#{Sigil_Arbol::LIMITE_NOTABLES}   " +
            "Keystone #{@actor.arbol_contar(:keystone)}/#{Sigil_Arbol::LIMITE_KEYSTONES}"
    draw_text(x + 6, 24, cw - x - 14, 22, resto, 2)
    change_color(normal_color)
  end
end

class Window_ArbolDetalle < Window_Base
  def initialize(x, y, w, h)
    super(x, y, w, h)
    self.opacity = 0
    self.z = 450
  end

  def standard_padding
    6
  end

  # estado: :centro, :comprado, :disponible, :regla o :lejano. motivo: texto si no se puede comprar.
  def set_nodo(id, dist, estado, motivo)
    contents.clear
    cw = contents_width
    contents.font.outline = true
    if id == Sigil_Arbol::CENTRO
      linea1("Centro", "Origen", cw)
      linea2("Desde acá nacen los cuatro cuadrantes: ATQ (Sur), MAT (Norte), DEF (Este) y MDF (Oeste).", cw)
      linea3("Empezá comprando uno de los 4 nodos que lo rodean.", Sigil_ArbolUI::C_SUAVE, cw)
      return
    end
    n = Sigil_Arbol.nodo(id)
    tipo = Sigil_ArbolUI::NOMBRE_TIPO[n[:tipo]] || n[:tipo].to_s
    quien = n[:q] ? Sigil_Arbol::NOMBRE_CUADRANTE[n[:q]] : "entre cuadrantes"
    linea1(Sigil_Arbol.nombre_de(id), "#{tipo} - #{quien}", cw)
    linea2(texto_efecto(n), cw)
    extra = n[:relleno] ? "   (relleno: a reemplazar)" : ""
    ui = Sigil_ArbolUI
    case estado
    when :comprado
      linea3("COMPRADO" + extra, ui::C_ORO_CLARO, cw)
    when :disponible
      linea3("Se puede comprar: cuesta 1 punto." + extra, Color.new(120, 235, 130), cw)
    else
      linea3((motivo || "") + extra, Color.new(235, 110, 100), cw)
    end
    contents.font.size = 13
    change_color(ui::C_SUAVE)
    draw_text(0, 44, cw - 4, 22, "Costo para llegar: #{dist} pts", 2)
  end

  def linea1(izq, der, cw)
    contents.font.size = 18
    contents.font.bold = true
    change_color(Sigil_ArbolUI::C_ORO_CLARO)
    draw_text(4, 0, cw - 250, 22, izq)
    contents.font.size = 15
    change_color(Sigil_ArbolUI::C_ORO)
    draw_text(0, 0, cw - 4, 22, der, 2)
  end

  def linea2(texto, cw)
    contents.font.size = 15
    contents.font.bold = false
    change_color(Sigil_ArbolUI::C_TEXTO)
    draw_text(4, 22, cw - 8, 22, texto)
  end

  def linea3(texto, color, cw)
    contents.font.size = 14
    contents.font.bold = true
    change_color(color)
    draw_text(4, 44, cw - 190, 22, texto)
  end

  # Estadística, o la descripción del talento (sin rangos).
  def texto_efecto(n)
    ef = n[:efecto]
    return Sigil_Arbol.descripcion_efecto(ef) unless ef[:talento]
    if defined?(Sigil_Talents)
      info = Sigil_Talents::TALENTOS[ef[:talento]]
      if info && info[:desc] && info[:desc][ef[:rango] - 1]
        return info[:desc][ef[:rango] - 1]
      end
    end
    Sigil_Arbol.descripcion_efecto(ef)
  end
end

class Window_ArbolControles < Window_Base
  def initialize(x, y, w, h)
    super(x, y, w, h)
    self.opacity = 0
    self.z = 450
    refresh
  end

  def standard_padding
    2
  end

  def refresh
    contents.clear
    contents.font.outline = true
    contents.font.size = 15
    contents.font.bold = true
    change_color(Sigil_ArbolUI::C_SUAVE)
    draw_text(0, 0, contents_width, 24,
              "[Z] Comprar  [Flechas] Mover  [Q/W] Cuadrante  [Shift] Monstruo  [S] Centro  [X] Volver", 1)
    change_color(normal_color)
  end
end

# Ventana de confirmación de compra (mismo panel que el resto de los menús).
class Window_ArbolConfirmar < Window_Base
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  def initialize
    w = 400
    h = 112
    super((Graphics.width - w) / 2, (Graphics.height - h) / 2, w, h)
    self.z = 600
    hide
  end

  def mostrar(nombre, efecto, libres)
    contents.clear
    cw = contents_width
    ui = Sigil_ArbolUI
    contents.font.outline = true
    contents.font.size = 18
    contents.font.bold = true
    change_color(ui::C_ORO_CLARO)
    draw_text(0, 0, cw, 24, "¿Comprar este nodo?", 1)
    contents.font.size = 17
    change_color(ui::C_TEXTO)
    draw_text(0, 26, cw, 22, nombre, 1)
    contents.font.size = 14
    contents.font.bold = false
    change_color(ui::C_SUAVE)
    draw_text(0, 48, cw, 20, efecto, 1)
    change_color(ui::C_ORO)
    draw_text(0, 66, cw, 20, "Cuesta 1 punto (te quedan #{libres - 1})    [Z] Sí    [X] No", 1)
    show
  end
end

#==============================================================================
# Scene_ArbolPasivas
#==============================================================================
class Scene_ArbolPasivas < Scene_MenuBase
  DIRECCIONES = { :up => [0, -1], :down => [0, 1], :left => [-1, 0], :right => [1, 0] }

  def start
    super
    @actores = $game_party.all_members
    if @actores.empty?
      return_scene
      return
    end
    idx = $game_party.menu_actor ? @actores.index($game_party.menu_actor) : 0
    @actor_idx = idx || 0
    @dist = Sigil_Arbol.distancias
    @frames = 0
    @confirmando = false
    crear_fondo
    crear_vista
    crear_ventanas
    @actual = Sigil_Arbol::CENTRO
    @cam_x, @cam_y = camara_objetivo(@actual)   # arranca centrada, sin deslizar
    aplicar_camara
    actualizar_estados
    actualizar_cabecera
    actualizar_detalle
  end

  def actor
    @actores[@actor_idx]
  end

  #--------------------------------------------------------------------------
  # Creación
  #--------------------------------------------------------------------------
  # Fondo gótico del tema + los paneles (un solo sprite).
  def crear_fondo
    w = Graphics.width
    h = Graphics.height
    bmp = Bitmap.new(w, h)
    bmp.blt(0, 0, DarkFantasyTheme.fondo_gotico, Rect.new(0, 0, w, h))
    [Sigil_ArbolUI::P_CAB, Sigil_ArbolUI::P_ARBOL,
     Sigil_ArbolUI::P_DET, Sigil_ArbolUI::P_CTRL].each do |x, y, pw, ph|
      tmp = Bitmap.new(pw, ph)
      DarkFantasyTheme.draw_panel(tmp, pw, ph)
      bmp.blt(x, y, tmp, tmp.rect)
      tmp.dispose
    end
    @bg_sprite = Sprite.new
    @bg_sprite.bitmap = bmp
    @bg_sprite.z = 100
  end

  # La "mirilla": un Viewport propio (NO @viewport, que es de Scene_Base).
  def crear_vista
    x, y, w, h = Sigil_ArbolUI::VISTA
    @vista = Viewport.new(x, y, w, h)
    @vista.z = 200
    @sprites = []
    @nodos_sprites = {}
    @aristas_sprites = {}
    ([Sigil_Arbol::CENTRO] + Sigil_Arbol::NODOS.keys).each do |id|
      Sigil_Arbol.vecinos_de(id).each do |v|
        clave = [id, v].sort.join("|")
        next if @aristas_sprites[clave]
        lista = Sprite_ArbolArista.crear_linea(@vista, id, v)
        @aristas_sprites[clave] = lista
        @sprites.concat(lista)
      end
    end
    ([Sigil_Arbol::CENTRO] + Sigil_Arbol::NODOS.keys).each do |id|
      sp = Sprite_ArbolNodo.new(@vista, id)
      @nodos_sprites[id] = sp
      @sprites << sp
    end
    @cursor = Sprite_ArbolCursor.new(@vista)
  end

  def crear_ventanas
    x, y, w, h = Sigil_ArbolUI::P_CAB
    @win_cabecera = Window_ArbolCabecera.new(x, y, w, h)
    x, y, w, h = Sigil_ArbolUI::P_DET
    @win_detalle = Window_ArbolDetalle.new(x, y, w, h)
    x, y, w, h = Sigil_ArbolUI::P_CTRL
    @win_controles = Window_ArbolControles.new(x, y, w, h)
    @win_confirmar = Window_ArbolConfirmar.new
  end

  def terminate
    # Se liberan primero los sprites, bitmaps y el viewport propios.
    if @sprites
      @sprites.each do |s|
        s.bitmap.dispose if s.bitmap
        s.dispose
      end
      @sprites = nil
    end
    if @cursor
      @cursor.bitmap.dispose if @cursor.bitmap
      @cursor.dispose
      @cursor = nil
    end
    if @vista
      @vista.dispose
      @vista = nil
    end
    if @bg_sprite
      @bg_sprite.bitmap.dispose if @bg_sprite.bitmap
      @bg_sprite.dispose
      @bg_sprite = nil
    end
    super
  end

  #--------------------------------------------------------------------------
  # Actualización
  #--------------------------------------------------------------------------
  def update
    super
    return unless @cursor
    @frames += 1
    actualizar_entradas
    actualizar_camara
    @cursor.actualizar(@frames, Sigil_Arbol.pos_de(@actual))
  end

  def actualizar_entradas
    if @confirmando
      if Input.trigger?(:C)
        confirmar_compra
      elsif Input.trigger?(:B)
        cancelar_compra
      end
      return
    end
    if Input.trigger?(:B)
      Sound.play_cancel
      return_scene
      return
    end
    if Input.trigger?(:C)
      intentar_compra
      return
    end
    movido = false
    if    Input.repeat?(:UP)    then movido = mover(:up)
    elsif Input.repeat?(:DOWN)  then movido = mover(:down)
    elsif Input.repeat?(:LEFT)  then movido = mover(:left)
    elsif Input.repeat?(:RIGHT) then movido = mover(:right)
    elsif Input.trigger?(:L)    then movido = saltar_cuadrante(-1)
    elsif Input.trigger?(:R)    then movido = saltar_cuadrante(1)
    elsif Input.trigger?(:Y)
      movido = (@actual != Sigil_Arbol::CENTRO)
      @actual = Sigil_Arbol::CENTRO
    elsif Input.trigger?(:A)
      cambiar_actor
    end
    if movido
      Sound.play_cursor
      actualizar_detalle
    end
  end

  #--------------------------------------------------------------------------
  # Compra
  #--------------------------------------------------------------------------
  def intentar_compra
    return if @actual == Sigil_Arbol::CENTRO
    ok, _motivo = actor.arbol_puede_comprar?(@actual)
    unless ok
      Sound.play_buzzer
      return
    end
    n = Sigil_Arbol.nodo(@actual)
    @win_confirmar.mostrar(Sigil_Arbol.nombre_de(@actual), @win_detalle.texto_efecto(n),
                           actor.arbol_puntos_disponibles)
    @confirmando = true
  end

  def confirmar_compra
    @confirmando = false
    @win_confirmar.hide
    if actor.arbol_comprar(@actual)
      Sound.play_use_item
      actualizar_estados
      actualizar_cabecera
      actualizar_detalle
    else
      Sound.play_buzzer
    end
  end

  def cancelar_compra
    Sound.play_cancel
    @confirmando = false
    @win_confirmar.hide
  end

  def cambiar_actor
    return if @actores.size < 2
    Sound.play_cursor
    @actor_idx = (@actor_idx + 1) % @actores.size
    actualizar_estados
    actualizar_cabecera
    actualizar_detalle
  end

  #--------------------------------------------------------------------------
  # Estados visuales
  #--------------------------------------------------------------------------
  # Pinta cada nodo y cada línea según lo que compró el monstruo.
  def actualizar_estados
    a = actor
    @nodos_sprites.each do |id, sp|
      next if id == Sigil_Arbol::CENTRO
      sp.estado = a.arbol_estado(id)
    end
    @aristas_sprites.each do |clave, lista|
      x, y = clave.split("|")
      activa = (x == Sigil_Arbol::CENTRO || a.arbol_comprado?(x)) &&
               (y == Sigil_Arbol::CENTRO || a.arbol_comprado?(y))
      lista.each { |sp| sp.activa = activa }
    end
  end

  def actualizar_cabecera
    @win_cabecera.set_actor(actor)
  end

  def actualizar_detalle
    if @actual == Sigil_Arbol::CENTRO
      @win_detalle.set_nodo(@actual, 0, :centro, nil)
    else
      ok, motivo = actor.arbol_puede_comprar?(@actual)
      @win_detalle.set_nodo(@actual, @dist[@actual] || 0, actor.arbol_estado(@actual), motivo)
    end
  end

  #--------------------------------------------------------------------------
  # Navegación
  #--------------------------------------------------------------------------
  # Mueve el cursor. De costado respecto del eje del cuadrante se cambia de
  # carril u opción de compuerta (hermanos); en las demás direcciones se va por
  # las conexiones del árbol.
  def mover(dir)
    n = Sigil_Arbol.nodo(@actual)
    if n && n[:q] && lateral?(n[:q], dir)
      h = mejor_candidato(@actual, hermanos_de(@actual), dir, 0.8, true)
      if h
        @actual = h
        return true
      end
    end
    v = mejor_candidato(@actual, Sigil_Arbol.vecinos_de(@actual), dir,
                        Sigil_ArbolUI::UMBRAL_DIRECCION, false)
    return false unless v
    @actual = v
    true
  end

  # ¿La dirección es de costado respecto del eje del cuadrante?
  def lateral?(q, dir)
    if q == :atk || q == :mat
      dir == :left || dir == :right
    else
      dir == :up || dir == :down
    end
  end

  # Hermanos: nodos del mismo cuadrante a la misma distancia del centro
  # (los carriles paralelos, las 3 opciones de una compuerta, las 3 keystones).
  def hermanos_de(id)
    n = Sigil_Arbol.nodo(id)
    return [] unless n && n[:q] && n[:tipo] != :puente
    @hermanos ||= {}
    clave = [n[:q], @dist[id]]
    @hermanos[clave] ||= Sigil_Arbol.nodos_de(n[:q]).select do |i|
      @dist[i] == @dist[id] && Sigil_Arbol.tipo_de(i) != :puente
    end
    @hermanos[clave].reject { |i| i == id }
  end

  # El candidato de la lista que mejor coincide con la dirección (coseno del
  # ángulo >= umbral). Si empatan: el más cercano (hermanos) o el que va más
  # lejos del centro (conexiones).
  def mejor_candidato(origen, lista, dir, umbral, cercano)
    dx, dy = DIRECCIONES[dir]
    pa = Sigil_Arbol.pos_de(origen)
    mejor = nil
    mejor_cos = 0.0
    mejor_dist = 0.0
    lista.each do |v|
      pv = Sigil_Arbol.pos_de(v)
      vx = pv[0] - pa[0]
      vy = pv[1] - pa[1]
      d = Math.sqrt(vx * vx + vy * vy)
      next if d == 0
      c = (vx * dx + vy * dy) / d
      next if c < umbral
      if mejor.nil? || c > mejor_cos + 0.001
        mejor = v
        mejor_cos = c
        mejor_dist = d
      elsif (c - mejor_cos).abs <= 0.001
        gana = cercano ? (d < mejor_dist) : ((@dist[v] || 0) > (@dist[mejor] || 0))
        if gana
          mejor = v
          mejor_cos = c
          mejor_dist = d
        end
      end
    end
    mejor
  end

  # Q / W: salta al primer nodo del cuadrante anterior / siguiente.
  def saltar_cuadrante(dir)
    orden = Sigil_ArbolUI::ORDEN_CUADRANTES
    n = Sigil_Arbol.nodo(@actual)
    q = n ? n[:q] : nil
    idx = orden.index(q)
    idx = (dir > 0 ? -1 : 0) if idx.nil?
    destino = "#{orden[(idx + dir) % orden.size]}_d01"
    return false if destino == @actual
    @actual = destino
    true
  end

  #--------------------------------------------------------------------------
  # Cámara: se desliza suave hacia el nodo activo y no se sale del plano.
  #--------------------------------------------------------------------------
  def camara_objetivo(id)
    pos = Sigil_Arbol.pos_de(id)
    vw = @vista.rect.width
    vh = @vista.rect.height
    cx = pos[0] - vw / 2
    cy = pos[1] - vh / 2
    cx = [[cx, 0].max, Sigil_Arbol::PLANO[0] - vw].min
    cy = [[cy, 0].max, Sigil_Arbol::PLANO[1] - vh].min
    [cx.to_f, cy.to_f]
  end

  def actualizar_camara
    tx, ty = camara_objetivo(@actual)
    @cam_x += (tx - @cam_x) * Sigil_ArbolUI::VEL_CAMARA
    @cam_y += (ty - @cam_y) * Sigil_ArbolUI::VEL_CAMARA
    @cam_x = tx if (tx - @cam_x).abs < 0.5
    @cam_y = ty if (ty - @cam_y).abs < 0.5
    aplicar_camara
  end

  def aplicar_camara
    @vista.ox = @cam_x.round
    @vista.oy = @cam_y.round
  end
end

#==============================================================================
# Comando para probarlo desde un evento ("Llamar Script": ver_arbol)
#==============================================================================
class Game_Interpreter
  def ver_arbol
    SceneManager.call(Scene_ArbolPasivas)
  end
end
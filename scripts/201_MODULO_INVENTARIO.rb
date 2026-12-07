#==============================================================================
# MODULO_INVENTARIO  v1.0  (2026-11-24)
#------------------------------------------------------------------------------
# Inventario vertical para RPG Maker VX Ace (RGSS3 / Ruby 1.9.2) en 640x480.
# Estética gótica: fondo en @bg_sprite con marco de hierro, filete dorado,
# remaches, cabecera (título/subtítulo) y barra inferior de controles.
# Ventanas con opacity = 0, z = 450 y texto con font.outline = true.
#
# DISEÑO
#   Izquierda : lista vertical de categorías (fácil de ampliar).
#   Derecha   : lista con scroll (separadores no seleccionables) + panel de
#               detalle/descripción abajo.
#
# CATEGORÍAS
#   Reliquias    armas y armaduras por ranura (Tormento / Mortaja / Talismán).
#   Profesiones  Herramientas + Minería (Minerales / Gemas). Preparado para
#                sumar Pesca, Herbolistería, etc. (ver PROFESIONES).
#   Dungeon      Suministros (<suministro>) y Mapas (<mapa>).
#   Consumibles  Curativos / Captura / Varios (sin clasificar).
#   Objetos Clave  itype_id == 2 o con <clave>.
#
# ETIQUETAS (cajas de Notas de la base de datos; todas opcionales)
#   <clave>  <suministro>  <mapa>  <herramienta>  <captura>  <curativo>
#   <cerrar>   (fuerza que el inventario se cierre después de usar el objeto)
#   <rubro: ores>   <rubro: gemas>   (y los rubros que agregues a PROFESIONES)
#   <peso: 1.5>     (peso futuro; 0 por defecto)
#
# RESPALDOS (para que NADA desaparezca mientras terminás de etiquetar)
#   - Armas/armaduras: se leen de la base y se agrupan por ranura. Las de
#     ranuras no configuradas van a "Otros equipos".
#   - Ítem sin etiqueta: si cura (HP/MP/TP/estados) va a Curativos; si no,
#     a "Varios / Sin clasificar" dentro de Consumibles.
#
# ORDEN (se guarda en la partida)
#   Shift (A) cambia el criterio: Obtención / Valor / Nombre / Peso.
#   A (X del juego) invierte el sentido. El orden por defecto deja lo nuevo
#   al final de su bloque.
#
# CONTROLES
#   Flechas mover | Z elegir/usar | X volver | Q/W cambiar categoría
#   Shift orden | A invertir
#
# INTEGRACIÓN
#   Reemplaza el comando "Objetos" del menú estándar (Scene_Menu#command_item).
#   Si tu menú propio usa otro método, llamá a:  SceneManager.call(Scene_Inventario)
#   (o poné REEMPLAZAR_COMANDO_MENU = false y lo hacés vos).
#
# USO DE OBJETOS
#   La escena hereda de Scene_ItemBase, así que funcionan también los módulos
#   que se enganchan ahí (por ejemplo 16_MODULO_CARAMELO_RARO).
#   Objetos que se aplican a una criatura: el inventario sigue abierto.
#   Mapas, objetos sin objetivo, con evento común, <mapa> o <cerrar>: se cierra.
#
# DÓNDE PEGARLO: debajo de tus otros módulos y arriba de "Main".
#
# NOTA DE ESTÉTICA: los colores están en las constantes C_* de abajo. Si tu
# 42_MODULO_MENU_AJUSTES usa otra paleta, copiá esos valores acá.
#==============================================================================

module Inventario

  #============================================================================
  # CONFIGURACIÓN
  #============================================================================
  REEMPLAZAR_COMANDO_MENU = true

  # Ranuras de equipo (etype_id): armas = 0, cuerpo = 3, accesorio = 4.
  ETYPES_RANURAS  = [0, 3, 4]
  NOMBRES_RANURAS = { 0 => "Tormento", 3 => "Mortaja", 4 => "Talismán" }

  # Categorías (el orden es el de la lista de la izquierda).
  # Para sumar una: agregala acá y creá su bloque en definicion_bloques y su
  # regla en clasificar.
  CATEGORIAS = [
    [:reliquias,   "Reliquias"],
    [:profesiones, "Profesiones"],
    [:dungeon,     "Dungeon"],
    [:consumibles, "Consumibles"],
    [:claves,      "Objetos Clave"],
  ]

  # Profesiones. Las que tienen :herramientas => true agrupan ítems <herramienta>.
  # Las demás agrupan por rubro: [símbolo_del_rubro, "Nombre del bloque"].
  # Ejemplo futuro:  { :nombre => "Pesca", :subs => [[:peces, "Peces"]] },
  PROFESIONES = [
    { :nombre => "Herramientas", :herramientas => true },
    { :nombre => "Minería", :subs => [[:ores, "Minerales"], [:gemas, "Gemas"]] },
  ]

  # Criterios de orden y sus etiquetas [normal, invertido].
  ORDENES = [:defecto, :valor, :nombre, :peso]
  ETIQUETAS_ORDEN = {
    :defecto => ["Obtención (antiguos primero)", "Obtención (nuevos primero)"],
    :valor   => ["Valor (mayor primero)",        "Valor (menor primero)"],
    :nombre  => ["Nombre (A-Z)",                 "Nombre (Z-A)"],
    :peso    => ["Peso (mayor primero)",         "Peso (menor primero)"],
  }

  # Textos de la barra de controles según el foco.
  TEXTO_CONTROLES = {
    :cats    => "Flechas Mover   Z/Der Abrir   X Volver   Shift Orden   A Invertir",
    :lista   => "Flechas Mover   Z Usar   X/Izq Atrás   Q/W Categoría   Shift Orden   A Invertir",
    :actores => "Flechas Elegir   Z Usar   X Cancelar",
  }

  # Paleta gótica
  C_FONDO_1     = Color.new(14, 10, 20)
  C_FONDO_2     = Color.new(30, 22, 30)
  C_TRAMA       = Color.new(22, 17, 28)
  C_PANEL       = Color.new(12, 9, 17)
  C_HIERRO_OSC  = Color.new(36, 36, 44)
  C_HIERRO      = Color.new(78, 80, 92)
  C_HIERRO_CLARO = Color.new(122, 126, 140)
  C_ORO         = Color.new(200, 160, 64)
  C_ORO_OSC     = Color.new(120, 92, 34)
  C_ORO_CLARO   = Color.new(236, 205, 120)
  C_TEXTO       = Color.new(232, 226, 214)
  C_TEXTO_SUAVE = Color.new(160, 152, 140)

  # Posiciones (640x480). Paneles decorativos del fondo = ventanas.
  P_CAT   = [14,  70, 176, 366]   # categorías
  P_LISTA = [194, 70, 432, 218]   # contenido (8 filas visibles)
  P_DET   = [194, 292, 432, 144]  # detalle
  P_CAB   = [14,  12, 612, 54]    # cabecera
  P_CTRL  = [14, 440, 612, 28]    # controles

  #============================================================================
  # Estado interno (cache de notas)
  #============================================================================
  @info = {}

  #============================================================================
  # Lectura de etiquetas
  #============================================================================
  # Devuelve { :tags => [...], :rubros => [...], :peso => Float } (con cache).
  def self.info(item)
    clave = [item.class, item.id]
    @info[clave] ||= begin
      nota = item.note.to_s
      tags = []
      [:clave, :suministro, :mapa, :cerrar, :herramienta, :captura, :curativo].each do |t|
        tags << t if nota =~ /<#{t}>/i
      end
      rubros = []
      nota.scan(/<rubro:\s*([^>]+)>/i) do |g|
        g[0].split(",").each do |r|
          r = r.strip.downcase.gsub(/\s+/, "_")
          rubros << r.to_sym unless r.empty?
        end
      end
      peso = (nota =~ /<peso\s*:\s*([0-9]+(?:\.[0-9]+)?)\s*>/i) ? $1.to_f : 0.0
      { :tags => tags, :rubros => rubros, :peso => peso }
    end
  end

  # Peso de un ítem (0.0 hasta que se implemente el sistema de peso).
  def self.peso_de(item)
    info(item)[:peso]
  end

  # Peso total de lo que lleva el grupo (helper para el futuro sistema de peso).
  def self.peso_total
    todos = $game_party.items + $game_party.weapons + $game_party.armors
    todos.inject(0.0) { |s, it| s + peso_de(it) * $game_party.item_number(it) }
  end

  # ¿Es un consumible que se puede usar desde el menú?
  def self.usable_menu?(item)
    item.is_a?(RPG::Item) && $game_party.usable?(item)
  end

  #============================================================================
  # Clasificación
  #============================================================================
  def self.es_curativo?(item)
    return true if item.damage.recover?
    item.effects.any? { |e| [11, 12, 13, 22].include?(e.code) }
  end

  def self.es_herramienta?(item)
    return true if info(item)[:tags].include?(:herramienta)
    # Integración opcional con el módulo de minería: el Pico es herramienta.
    defined?(Mineria::PICO_ID) && item.is_a?(RPG::Item) && item.id == Mineria::PICO_ID
  end

  # Rubro del ítem que corresponde a alguna profesión configurada (o nil).
  def self.rubro_profesion(item)
    validos = []
    PROFESIONES.each do |p|
      (p[:subs] || []).each { |r, _n| validos << r }
    end
    info(item)[:rubros].find { |r| validos.include?(r) }
  end

  # Devuelve [categoría, clave_de_bloque].
  def self.clasificar(item)
    if item.is_a?(RPG::Weapon) || item.is_a?(RPG::Armor)
      clave = ETYPES_RANURAS.include?(item.etype_id) ? item.etype_id : :otros_equipos
      return [:reliquias, clave]
    end
    inf = info(item)
    return [:claves, :clave]       if item.itype_id == 2 || inf[:tags].include?(:clave)
    return [:dungeon, :mapas]      if inf[:tags].include?(:mapa)
    return [:dungeon, :suministro] if inf[:tags].include?(:suministro)
    return [:profesiones, :herramientas] if es_herramienta?(item)
    rub = rubro_profesion(item)
    return [:profesiones, rub] if rub
    return [:consumibles, :captura]  if inf[:tags].include?(:captura)
    return [:consumibles, :curativos] if inf[:tags].include?(:curativo) || es_curativo?(item)
    [:consumibles, :varios]        # respaldo seguro: nunca desaparece
  end

  # Bloques de cada categoría, en orden: [[clave, "Título"], ...]
  def self.definicion_bloques(cat)
    case cat
    when :reliquias
      b = ETYPES_RANURAS.map { |e| [e, NOMBRES_RANURAS[e] || "Ranura #{e}"] }
      b << [:otros_equipos, "Otros equipos"]
    when :profesiones
      b = []
      PROFESIONES.each do |p|
        if p[:herramientas]
          b << [:herramientas, p[:nombre]]
        else
          (p[:subs] || []).each { |r, n| b << [r, "#{p[:nombre]} - #{n}"] }
        end
      end
      b
    when :dungeon     then [[:suministro, "Suministros de mazmorra"],
                            [:mapas, "Mapas"]]
    when :consumibles then [[:curativos, "Curativos"], [:captura, "Captura"],
                            [:varios, "Varios / Sin clasificar"]]
    when :claves      then [[:clave, "Objetos clave"]]
    else []
    end
  end

  #============================================================================
  # Orden
  #============================================================================
  def self.ordenar(items)
    modo = $game_system.inv_modo
    res = items.sort_by do |it|
      ord = $game_system.inv_orden_de(it)
      case modo
      when :nombre then [it.name.downcase, ord]
      when :valor  then [-it.price, ord]
      when :peso   then [-peso_de(it), ord]
      else [ord]
      end
    end
    res.reverse! if $game_system.inv_invertido
    res
  end

  def self.etiqueta_orden
    e = ETIQUETAS_ORDEN[$game_system.inv_modo] || ETIQUETAS_ORDEN[:defecto]
    $game_system.inv_invertido ? e[1] : e[0]
  end

  #============================================================================
  # Construcción de los datos para las ventanas
  # Devuelve [{ :id, :nombre, :total, :filas => [...] }, ...]
  # Filas:  {:t=>:h, :txt=>} encabezado (no seleccionable)
  #         {:t=>:i, :item=>, :n=>} ítem   |   {:t=>:v} categoría vacía
  #============================================================================
  def self.construir
    todos = $game_party.items + $game_party.weapons + $game_party.armors
    $game_system.inv_asegurar_orden(todos)
    grupos = {}
    todos.each { |it| (grupos[clasificar(it)] ||= []) << it }
    CATEGORIAS.map do |cat_id, nombre|
      filas = []
      total = 0
      definicion_bloques(cat_id).each do |clave, titulo|
        lista = grupos[[cat_id, clave]]
        next if lista.nil? || lista.empty?
        filas << { :t => :h, :txt => titulo }
        ordenar(lista).each do |it|
          filas << { :t => :i, :item => it, :n => $game_party.item_number(it) }
          total += 1
        end
      end
      filas << { :t => :v } if filas.empty?
      { :id => cat_id, :nombre => nombre, :total => total, :filas => filas }
    end
  end

  #============================================================================
  # Utilidades de ventana (fondo transparente, z = 450, texto con contorno)
  #============================================================================
  module Ventana
    def inv_base
      self.opacity = 0
      self.z = 450
    end

    def inv_fuente(tam = 22)
      contents.font.size = tam
      contents.font.outline = true
      contents.font.out_color = Color.new(0, 0, 0, 220)
      contents.font.color = C_TEXTO
    end
  end

  #============================================================================
  # Fondo gótico (@bg_sprite)
  #============================================================================
  module Fondo
    def self.borde(bmp, x, y, w, h, color, g)
      bmp.fill_rect(x, y, w, g, color)
      bmp.fill_rect(x, y + h - g, w, g, color)
      bmp.fill_rect(x, y, g, h, color)
      bmp.fill_rect(x + w - g, y, g, h, color)
    end

    # Remache circular con brillo.
    def self.remache(bmp, cx, cy, r)
      [[r + 1, C_HIERRO_OSC], [r, C_HIERRO]].each do |rad, col|
        (-rad..rad).each do |dy|
          (-rad..rad).each do |dx|
            next if dx * dx + dy * dy > rad * rad
            bmp.set_pixel(cx + dx, cy + dy, col)
          end
        end
      end
      bmp.set_pixel(cx - r / 2, cy - r / 2, C_HIERRO_CLARO)
    end

    # Panel con marco de hierro y filete dorado.
    def self.panel(bmp, x, y, w, h)
      bmp.fill_rect(x, y, w, h, C_PANEL)
      borde(bmp, x, y, w, h, C_HIERRO_OSC, 1)
      borde(bmp, x + 1, y + 1, w - 2, h - 2, C_HIERRO, 1)
      borde(bmp, x + 2, y + 2, w - 4, h - 4, C_ORO_OSC, 1)
      borde(bmp, x + 3, y + 3, w - 6, h - 6, C_ORO, 1)
      [[x + 6, y + 6], [x + w - 7, y + 6],
       [x + 6, y + h - 7], [x + w - 7, y + h - 7]].each do |cx, cy|
        remache(bmp, cx, cy, 1)
      end
    end

    def self.crear
      w = Graphics.width
      h = Graphics.height
      bmp = Bitmap.new(w, h)
      bmp.gradient_fill_rect(0, 0, w, h, C_FONDO_1, C_FONDO_2, true)
      # Trama de columnas góticas
      0.step(w, 32) { |x| bmp.fill_rect(x, 0, 1, h, C_TRAMA) }
      # Marco de hierro exterior
      borde(bmp, 0, 0, w, h, C_HIERRO_OSC, 2)
      borde(bmp, 2, 2, w - 4, h - 4, C_HIERRO, 2)
      borde(bmp, 4, 4, w - 8, h - 8, C_HIERRO_CLARO, 1)
      borde(bmp, 5, 5, w - 10, h - 10, C_HIERRO_OSC, 1)
      # Filete dorado
      borde(bmp, 6, 6, w - 12, h - 12, C_ORO, 1)
      borde(bmp, 7, 7, w - 14, h - 14, C_ORO_OSC, 1)
      # Paneles
      [P_CAT, P_LISTA, P_DET, P_CAB, P_CTRL].each do |x, y, pw, ph|
        panel(bmp, x, y, pw, ph)
      end
      # Remaches de las esquinas del marco
      [[11, 11], [w - 12, 11], [11, h - 12], [w - 12, h - 12]].each do |cx, cy|
        remache(bmp, cx, cy, 3)
      end
      bmp
    end

    # Triángulo dorado de scroll (arriba o abajo), 16x8.
    def self.flecha(arriba)
      bmp = Bitmap.new(16, 8)
      8.times do |i|
        ancho = 2 + i * 2
        y = arriba ? i : 7 - i
        bmp.fill_rect((16 - ancho) / 2, y, ancho, 1, C_ORO_CLARO)
      end
      bmp
    end
  end

end

#==============================================================================
# Game_System: orden de obtención y preferencias (persistente)
#==============================================================================
class Game_System
  alias inventario_initialize initialize
  def initialize
    inventario_initialize
    @inv_orden     = {}       # "i12" / "w3" / "a5" => número de obtención
    @inv_contador  = 0
    @inv_modo      = :defecto # :defecto, :valor, :nombre, :peso
    @inv_invertido = false
    @inv_categoria = 0
  end

  # (los ||= protegen las partidas guardadas antes de instalar el módulo)
  def inv_orden;      @inv_orden ||= {};          end
  def inv_modo;       @inv_modo ||= :defecto;     end
  def inv_invertido;  @inv_invertido ||= false;   end
  def inv_categoria;  @inv_categoria ||= 0;       end
  def inv_modo=(v);       @inv_modo = v;       end
  def inv_invertido=(v);  @inv_invertido = v;  end
  def inv_categoria=(v);  @inv_categoria = v;  end

  def inv_clave(item)
    pref = item.is_a?(RPG::Weapon) ? "w" : (item.is_a?(RPG::Armor) ? "a" : "i")
    "#{pref}#{item.id}"
  end

  def inv_orden_de(item)
    inv_orden[inv_clave(item)] || 0
  end

  # Asigna el siguiente número de obtención (si no tenía).
  def inv_registrar(item)
    k = inv_clave(item)
    return if inv_orden.has_key?(k)
    @inv_contador = (@inv_contador || 0) + 1
    inv_orden[k] = @inv_contador
  end

  # Lo trata como recién obtenido (queda al final de su bloque).
  def inv_nuevo(item)
    inv_orden.delete(inv_clave(item))
    inv_registrar(item)
  end

  # Ítems que ya estaban en el grupo antes del módulo: se ordenan por tipo e ID.
  def inv_asegurar_orden(items)
    faltan = items.select { |i| !inv_orden.has_key?(inv_clave(i)) }
    faltan = faltan.sort_by do |i|
      [(i.is_a?(RPG::Weapon) ? 0 : (i.is_a?(RPG::Armor) ? 1 : 2)), i.id]
    end
    faltan.each { |i| inv_registrar(i) }
  end
end

#==============================================================================
# Game_Party: registra el orden de obtención
#==============================================================================
class Game_Party
  alias inventario_gain_item gain_item
  def gain_item(item, amount, include_equip = false)
    antes = item ? item_number(item) : 0
    inventario_gain_item(item, amount, include_equip)
    # Si no lo tenía, es "nuevo": va al final de su bloque.
    $game_system.inv_nuevo(item) if item && amount > 0 && antes <= 0
  end
end

#==============================================================================
# Scene_Menu: el comando "Objetos" abre el inventario nuevo
#==============================================================================
if Inventario::REEMPLAZAR_COMANDO_MENU
  class Scene_Menu < Scene_MenuBase
    def command_item
      SceneManager.call(Scene_Inventario)
    end
  end
end

#==============================================================================
# Window_InvCabecera: título, oro y subtítulo
#==============================================================================
class Window_InvCabecera < Window_Base
  include Inventario::Ventana
  attr_accessor :subtitulo

  def initialize(x, y, w, h)
    super(x, y, w, h)
    inv_base
    @subtitulo = ""
    refresh
  end

  def standard_padding
    3
  end

  def refresh
    contents.clear
    inv_fuente(22)
    cw = contents_width
    change_color(Inventario::C_ORO_CLARO)
    contents.font.bold = true
    draw_text(8, 0, 300, 24, "Inventario")
    contents.font.bold = false
    change_color(Inventario::C_ORO)
    draw_currency_value($game_party.gold, Vocab.currency_unit, 0, 0, cw - 8)
    inv_fuente(18)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text(8, 24, 300, 24, @subtitulo)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text(0, 24, cw - 8, 24, "Orden: " + Inventario.etiqueta_orden, 2)
  end
end

#==============================================================================
# Window_InvControles: barra inferior de controles
#==============================================================================
class Window_InvControles < Window_Base
  include Inventario::Ventana

  def initialize(x, y, w, h)
    super(x, y, w, h)
    inv_base
    set(:cats)
  end

  def standard_padding
    2
  end

  def set(estado)
    contents.clear
    inv_fuente(16)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text(0, 0, contents_width, 24, Inventario::TEXTO_CONTROLES[estado].to_s, 1)
  end

  # Mensaje de aviso (por ejemplo, por qué no se pudo usar un objeto).
  def mensaje(texto)
    contents.clear
    inv_fuente(16)
    change_color(Color.new(230, 100, 90))
    draw_text(0, 0, contents_width, 24, texto, 1)
  end
end

#==============================================================================
# Window_InvCategorias: lista vertical de categorías (izquierda)
#==============================================================================
class Window_InvCategorias < Window_Selectable
  include Inventario::Ventana

  def initialize(x, y, w, h)
    @cats = []          # antes de super: Window_Selectable ya usa item_max
    super(x, y, w, h)
    inv_base
  end

  def set_cats(cats)
    @cats = cats
    refresh
  end

  def item_max
    @cats.size
  end

  def item_height
    36
  end

  def refresh
    create_contents
    inv_fuente(22)
    draw_all_items
  end

  def draw_item(i)
    c = @cats[i]
    return unless c
    r = item_rect_for_text(i)
    change_color(Inventario::C_TEXTO)
    draw_text(r.x, r.y + 6, r.width - 34, 24, c[:nombre])
    change_color(Inventario::C_ORO)
    draw_text(r.x, r.y + 6, r.width, 24, c[:total].to_s, 2)
  end
end

#==============================================================================
# Window_InvLista: contenido con scroll y encabezados no seleccionables
#==============================================================================
class Window_InvLista < Window_Selectable
  include Inventario::Ventana

  def initialize(x, y, w, h)
    @filas = []         # antes de super: Window_Selectable ya usa item_max
    @sel   = []         # índices de las filas seleccionables
    super(x, y, w, h)
    inv_base
  end

  def item_max
    @filas.size
  end

  def vacia?
    @sel.empty?
  end

  # Ítem de la fila seleccionada (nil si no hay o es un encabezado).
  def item
    return nil if index < 0
    f = @filas[index]
    f && f[:t] == :i ? f[:item] : nil
  end

  # Carga las filas. Si conservar es true, mantiene la selección (en el mismo
  # ítem o en la posición más cercana); si no, la deja sin selección.
  def set_filas(filas, mantener = nil, conservar = false)
    pos_vieja = @sel.index(index) || 0
    @filas = filas
    @sel = []
    @filas.each_with_index { |f, i| @sel << i if f[:t] == :i }
    refresh
    if conservar && !@sel.empty?
      idx = nil
      if mantener
        idx = @filas.index { |f| f[:t] == :i && f[:item].equal?(mantener) }
      end
      idx ||= @sel[[pos_vieja, @sel.size - 1].min]
      select(idx)
    else
      self.top_row = 0
      select(-1)
    end
  end

  def seleccionar_primero
    select(@sel[0]) unless @sel.empty?
    mostrar_encabezado_previo
  end

  def refresh
    create_contents
    inv_fuente(22)
    draw_all_items
    self.top_row = top_row
  end

  #--------------------------------------------------------------------------
  # Dibujo
  #--------------------------------------------------------------------------
  def draw_item(i)
    f = @filas[i]
    return unless f
    r = item_rect_for_text(i)
    case f[:t]
    when :h then dibujar_encabezado(r, f[:txt])
    when :i then dibujar_objeto(r, f)
    else
      change_color(Inventario::C_TEXTO_SUAVE)
      draw_text(r.x, r.y, r.width, 24, "- Sin objetos -", 1)
    end
  end

  # Separador: rombo dorado + título + filete.
  def dibujar_encabezado(r, txt)
    contents.fill_rect(r.x + 2, r.y + 9, 6, 6, Inventario::C_ORO)
    change_color(Inventario::C_ORO_CLARO)
    draw_text(r.x + 14, r.y, r.width - 14, 24, txt)
    ancho = text_size(txt).width
    x = r.x + 14 + ancho + 10
    resto = r.x + r.width - x
    contents.fill_rect(x, r.y + 12, resto, 1, Inventario::C_ORO_OSC) if resto > 0
  end

  def dibujar_objeto(r, f)
    item = f[:item]
    # Consumibles que ahora no se pueden usar en el menú: se ven apagados.
    apagado = item.is_a?(RPG::Item) && !Inventario.usable_menu?(item) &&
              Inventario.clasificar(item)[0] == :consumibles
    draw_icon(item.icon_index, r.x + 4, r.y, !apagado)
    change_color(Inventario::C_TEXTO, !apagado)
    draw_text(r.x + 32, r.y, r.width - 32 - 46, 24, item.name)
    change_color(Inventario::C_ORO, !apagado)
    draw_text(r.x, r.y, r.width, 24, "x#{f[:n]}", 2)
  end

  #--------------------------------------------------------------------------
  # Cursor: salta los encabezados
  #--------------------------------------------------------------------------
  def cursor_down(wrap = false)
    mover(1, wrap)
  end

  def cursor_up(wrap = false)
    mover(-1, wrap)
  end

  def cursor_pagedown
    mover(page_row_max, false)
  end

  def cursor_pageup
    mover(-page_row_max, false)
  end

  def mover(delta, wrap)
    return if @sel.empty?
    pos = @sel.index(index) || 0
    nuevo = pos + delta
    if nuevo < 0
      nuevo = (wrap && delta.abs == 1) ? @sel.size - 1 : 0
    elsif nuevo >= @sel.size
      nuevo = (wrap && delta.abs == 1) ? 0 : @sel.size - 1
    end
    select(@sel[nuevo])
    mostrar_encabezado_previo
  end

  # Si justo arriba hay un encabezado, lo deja visible al subir.
  def mostrar_encabezado_previo
    prev = index - 1
    if prev >= 0 && @filas[prev] && @filas[prev][:t] == :h && top_row > prev
      self.top_row = prev
    end
  end

  #--------------------------------------------------------------------------
  # Aceptar: solo consumibles usables (equipo y claves no hacen nada)
  #--------------------------------------------------------------------------
  def process_ok
    it = item
    return unless it
    return unless it.is_a?(RPG::Item)
    if Inventario.usable_menu?(it)
      Sound.play_ok
      Input.update
      deactivate
      call_ok_handler
    else
      Sound.play_buzzer
    end
  end

  # Actualiza el panel de detalle (@help_window) al mover el cursor.
  def update_help
    return unless @help_window
    it = item
    @help_window.set_item(it, it ? $game_party.item_number(it) : 0)
  end
end

#==============================================================================
# Window_InvDetalle: detalle / descripción del objeto
#==============================================================================
class Window_InvDetalle < Window_Base
  include Inventario::Ventana
  attr_accessor :resumen   # [titulo, texto] cuando no hay objeto elegido

  def initialize(x, y, w, h)
    super(x, y, w, h)
    inv_base
    @item = nil
    @n = 0
    @resumen = ["", ""]
    refresh
  end

  def set_item(item, n, forzar = false)
    return if !forzar && @item.equal?(item) && @n == n
    @item = item
    @n = n
    refresh
  end

  def refresh
    contents.clear
    inv_fuente(22)
    @item ? dibujar_objeto : dibujar_resumen
  end

  def dibujar_resumen
    cw = contents_width
    change_color(Inventario::C_ORO_CLARO)
    draw_text(0, 0, cw, 24, @resumen[0], 1)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text(0, 36, cw, 24, @resumen[1], 1)
    draw_text(0, 84, cw, 24, "Elegí un objeto con Z o la flecha derecha.", 1)
  end

  def dibujar_objeto
    cw = contents_width
    it = @item
    draw_icon(it.icon_index, 0, 0)
    change_color(Inventario::C_TEXTO)
    draw_text(30, 0, cw - 30 - 60, 24, it.name)
    change_color(Inventario::C_ORO)
    draw_text(0, 0, cw, 24, "x#{@n}", 2)
    # Línea 2: valor y peso
    inv_fuente(20)
    change_color(Inventario::C_ORO)
    draw_text(0, 24, 60, 24, "Valor")
    change_color(Inventario::C_TEXTO)
    draw_text(58, 24, 100, 24, "#{it.price} G")
    change_color(Inventario::C_ORO)
    draw_text(170, 24, 50, 24, "Peso")
    change_color(Inventario::C_TEXTO)
    draw_text(218, 24, 80, 24, sprintf("%.1f", Inventario.peso_de(it)))
    # Línea 3: parámetros (equipo) o modo de uso (consumible)
    change_color(Inventario::C_ORO_CLARO)
    draw_text(0, 48, cw, 24, linea_extra(it))
    # Líneas 4 y 5: descripción
    inv_fuente(20)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text_ex(0, 72, it.description)
  end

  def linea_extra(it)
    if it.is_a?(RPG::Weapon) || it.is_a?(RPG::Armor)
      partes = []
      it.params.each_with_index do |v, i|
        partes << "#{Vocab.param(i)} #{v > 0 ? '+' : ''}#{v}" if v != 0
      end
      partes.empty? ? "Sin bonificaciones" : partes.join("   ")
    else
      usos = ["Uso: siempre", "Uso: solo en batalla", "Uso: solo en el menú", "Uso: no usable"]
      usos[it.occasion] || ""
    end
  end
end

#==============================================================================
# Window_InvActores: elegir a quién se le aplica el objeto
#==============================================================================
class Window_InvActores < Window_Selectable
  include Inventario::Ventana

  def initialize(x, y, w, h)
    super(x, y, w, h)
    inv_base
    refresh
    hide
    deactivate
  end

  def item_max
    $game_party.members.size
  end

  def item_height
    48
  end

  def refresh
    create_contents
    inv_fuente(20)
    draw_all_items
  end

  def draw_item(i)
    a = $game_party.members[i]
    return unless a
    r = item_rect(i)
    change_color(Inventario::C_TEXTO)
    draw_actor_name(a, r.x + 4, r.y)
    draw_actor_level(a, r.x + 140, r.y)
    draw_actor_icons(a, r.x + 250, r.y)
    draw_actor_hp(a, r.x + 4, r.y + 24, 150)
    draw_actor_mp(a, r.x + 170, r.y + 24, 130)
  end

  # Como la ventana estándar de actores: no se desactiva ni suena al aceptar
  # (el sonido lo da el uso del objeto) y recuerda a quién se eligió.
  def process_ok
    $game_party.target_actor = $game_party.members[index] unless @cursor_all
    call_ok_handler
  end

  # Igual que la ventana estándar: fijo para el usuario, todos, o uno.
  def select_for_item(item)
    @cursor_fix = item.for_user?
    @cursor_all = item.for_all?
    if @cursor_fix
      select($game_party.menu_actor.index)
    else
      select(0)
    end
  end
end

#==============================================================================
# Scene_Inventario
#==============================================================================
class Scene_Inventario < Scene_ItemBase
  def start
    super
    crear_fondo
    crear_ventanas
    crear_flechas
    @datos = []
    @cats.select([$game_system.inv_categoria, Inventario::CATEGORIAS.size - 1].min)
    refrescar_datos
    @cat_prev = @cats.index
    @cats.activate
    @controles.set(:cats)
  end

  def terminate
    super
    [@cabecera, @cats, @item_window, @detalle, @controles, @actor_window,
     @caramelo_window, @levelup_window].each do |w|
      w.dispose if w && !w.disposed?
    end
    [@bg_sprite, @flecha_arriba, @flecha_abajo].each do |s|
      next unless s
      s.bitmap.dispose if s.bitmap
      s.dispose
    end
  end

  #--------------------------------------------------------------------------
  # Creación
  #--------------------------------------------------------------------------
  def crear_fondo
    @bg_sprite = Sprite.new
    @bg_sprite.bitmap = Inventario::Fondo.crear
    @bg_sprite.z = 100
  end

  def crear_ventanas
    x, y, w, h = Inventario::P_CAB
    @cabecera = Window_InvCabecera.new(x, y, w, h)
    x, y, w, h = Inventario::P_CAT
    @cats = Window_InvCategorias.new(x, y, w, h)
    @cats.set_handler(:ok,     method(:on_cats_ok))
    @cats.set_handler(:cancel, method(:on_cats_cancel))
    x, y, w, h = Inventario::P_DET
    @detalle = Window_InvDetalle.new(x, y, w, h)
    x, y, w, h = Inventario::P_LISTA
    @item_window = Window_InvLista.new(x, y, w, h)
    @item_window.help_window = @detalle
    @item_window.set_handler(:ok,       method(:on_lista_ok))
    @item_window.set_handler(:cancel,   method(:on_lista_cancel))
    @item_window.set_handler(:pagedown, method(:on_lista_pagedown))
    @item_window.set_handler(:pageup,   method(:on_lista_pageup))
    @actor_window = Window_InvActores.new(x, y, w, h)
    @actor_window.set_handler(:ok,     method(:on_actor_ok))
    @actor_window.set_handler(:cancel, method(:on_actor_cancel))
    x, y, w, h = Inventario::P_CTRL
    @controles = Window_InvControles.new(x, y, w, h)
  end

  # Flechas de scroll (arriba/abajo) de la lista de contenido.
  def crear_flechas
    x, y, w, h = Inventario::P_LISTA
    @flecha_arriba = Sprite.new
    @flecha_arriba.bitmap = Inventario::Fondo.flecha(true)
    @flecha_arriba.x = x + w - 30
    @flecha_arriba.y = y + 6
    @flecha_arriba.z = 460
    @flecha_abajo = Sprite.new
    @flecha_abajo.bitmap = Inventario::Fondo.flecha(false)
    @flecha_abajo.x = x + w - 30
    @flecha_abajo.y = y + h - 16
    @flecha_abajo.z = 460
  end

  #--------------------------------------------------------------------------
  # Actualización
  #--------------------------------------------------------------------------
  def update
    super
    chequear_categoria
    actualizar_flechas
    if @msg_actores && @actor_window.active && @actor_window.index != @actor_idx_msg
      @msg_actores = false
      @controles.set(:actores)
    end
    return if @actor_window.active || popup_activo?
    if @ignorar_frames && @ignorar_frames > 0
      @ignorar_frames -= 1
      return
    end
    if @cats.active
      ir_a_lista if Input.trigger?(:RIGHT)
    elsif @item_window.active
      volver_a_categorias if Input.trigger?(:LEFT)
    end
    if Input.trigger?(:A)
      ciclar_orden
    elsif Input.trigger?(:X)
      invertir_orden
    end
  end

  def actualizar_flechas
    visible_lista = @item_window.visible
    @flecha_arriba.visible = visible_lista && @item_window.top_row > 0
    @flecha_abajo.visible  = visible_lista &&
                             @item_window.bottom_row < @item_window.row_max - 1
  end

  # Detecta el cambio de categoría (mover el cursor de la izquierda).
  def chequear_categoria
    return if @cats.index == @cat_prev
    @cat_prev = @cats.index
    $game_system.inv_categoria = @cats.index
    mostrar_categoria
  end

  def categoria_actual
    @datos[@cats.index]
  end

  def mostrar_categoria
    cat = categoria_actual
    return unless cat
    @item_window.set_filas(cat[:filas], nil, false)
    actualizar_cabecera
    actualizar_detalle
  end

  #--------------------------------------------------------------------------
  # Datos
  #--------------------------------------------------------------------------
  def refrescar_datos(mantener = nil)
    @datos = Inventario.construir
    @cats.set_cats(@datos)
    cat = categoria_actual
    @item_window.set_filas(cat[:filas], mantener, @item_window.index >= 0)
    actualizar_cabecera
    actualizar_detalle
  end

  def actualizar_cabecera
    cat = categoria_actual
    @cabecera.subtitulo = cat ? cat[:nombre] : ""
    @cabecera.refresh
  end

  def actualizar_detalle
    cat = categoria_actual
    if cat
      @detalle.resumen = [cat[:nombre], "#{cat[:total]} tipo(s) de objeto"]
    end
    it = @item_window.item
    @detalle.set_item(it, it ? $game_party.item_number(it) : 0, true)
  end

  #--------------------------------------------------------------------------
  # Foco: categorías <-> lista
  #--------------------------------------------------------------------------
  def ir_a_lista
    if @item_window.vacia?
      Sound.play_buzzer
      @cats.activate
      return
    end
    @cats.deactivate
    @item_window.activate
    @item_window.seleccionar_primero
    @controles.set(:lista)
  end

  def volver_a_categorias
    @item_window.deactivate
    @item_window.select(-1)
    @cats.activate
    @controles.set(:cats)
    actualizar_detalle
  end

  def on_cats_ok
    ir_a_lista
  end

  def on_cats_cancel
    return_scene
  end

  def on_lista_cancel
    volver_a_categorias
  end

  def on_lista_pagedown
    cambiar_categoria_en_lista(1)
  end

  def on_lista_pageup
    cambiar_categoria_en_lista(-1)
  end

  def cambiar_categoria_en_lista(d)
    @cats.select((@cats.index + d) % @datos.size)
    chequear_categoria
    if @item_window.vacia?
      volver_a_categorias
    else
      @item_window.seleccionar_primero
    end
  end

  #--------------------------------------------------------------------------
  # Orden
  #--------------------------------------------------------------------------
  def ciclar_orden
    i = Inventario::ORDENES.index($game_system.inv_modo) || 0
    $game_system.inv_modo = Inventario::ORDENES[(i + 1) % Inventario::ORDENES.size]
    Sound.play_cursor
    refrescar_datos(@item_window.item)
  end

  def invertir_orden
    $game_system.inv_invertido = !$game_system.inv_invertido
    Sound.play_cursor
    refrescar_datos(@item_window.item)
  end

  #--------------------------------------------------------------------------
  # Usar objetos
  #   Esta escena hereda de Scene_ItemBase: usa la misma lógica del menú
  #   estándar y TAMBIÉN los módulos que se enganchan ahí (por ejemplo
  #   16_MODULO_CARAMELO_RARO). Por eso existen @actor_window e @item_window.
  #
  #   - Objetos que se aplican a una criatura (ungüentos, caramelos, pociones):
  #     el inventario SIGUE abierto, para usarlos varias veces.
  #   - Objetos sin objetivo (mapas, etc.), con evento común o con <mapa> /
  #     <cerrar>: el inventario se CIERRA y volvés al mapa.
  #--------------------------------------------------------------------------
  # (@item_window = lista de objetos y @actor_window = ventana de criaturas son
  # los nombres que usan Scene_ItemBase y módulos como CARAMELO_RARO.)
  # Scene_ItemBase crea su propia ventana de actores: acá la crea
  # crear_ventanas, así que este método no hace nada.
  def create_actor_window
  end

  # Sonido al usar un objeto (en el menú estándar lo define Scene_Item).
  def play_se_for_item
    Sound.play_use_item
  end

  def on_lista_ok
    $game_party.last_item.object = item
    determine_item
  end

  # Muestra la ventana para elegir criatura (reemplaza a la estándar).
  def show_sub_window(window)
    @item_window.visible = false
    window.refresh
    window.show.activate
    @controles.set(:actores)
  end

  # Cierra la ventana de criaturas y vuelve a la lista con datos al día.
  def hide_sub_window(window)
    @msg_actores = false
    @ignorar_frames = 1
    window.hide.deactivate
    @item_window.visible = true
    refrescar_datos(@item_window.item)
    if @item_window.vacia?
      volver_a_categorias
    else
      @item_window.activate
      @controles.set(:lista)
    end
  end

  # Aceptar una criatura. Si no se puede aplicar, explica el motivo abajo
  # (los caramelos raros se manejan en su propio módulo).
  def on_actor_ok
    es_caramelo = defined?(CarameloRaro) && CarameloRaro.es_caramelo?(item)
    fallo = !es_caramelo && !item_usable?
    super
    if fallo
      @controles.mensaje(motivo_fallo(item, user))
      @msg_actores = true
      @actor_idx_msg = @actor_window.index
    end
  end

  def motivo_fallo(item, u)
    if u.nil?
      "Nadie puede usar objetos ahora."
    elsif !u.usable?(item)
      "Ahora no se puede usar este objeto."
    elsif item.for_all?
      "No tiene efecto sobre nadie ahora."
    else
      "No tiene efecto sobre esa criatura ahora."
    end
  end

  # Usa el objeto, actualiza las listas y decide si se cierra el inventario.
  def use_item
    it = item
    super
    if cerrar_tras_uso?(it)
      SceneManager.goto(Scene_Map)
      return
    end
    refrescar_datos(it)
    @cabecera.refresh
    # Se acabó el objeto: vuelve a la lista.
    hide_sub_window(@actor_window) if @actor_window.active && !$game_party.has_item?(it)
  end

  # ¿Hay que cerrar el inventario después de usar este objeto?
  def cerrar_tras_uso?(it)
    return false unless it
    tags = Inventario.info(it)[:tags]
    !it.for_friend? || tags.include?(:mapa) || tags.include?(:cerrar)
  end

  # Los popups de otros módulos (caramelos) se dibujan por encima del inventario.
  def caramelo_abrir
    super
    @caramelo_window.z = 520 if @caramelo_window
  end

  # ¿Hay un popup de otro módulo abierto (cantidad / subida de nivel)?
  def popup_activo?
    (@caramelo_window && @caramelo_window.active) ||
      (@levelup_window && @levelup_window.active)
  end
end
# VERSIÓN 1.0 | 2026-10-19 | Textos largos sin lag y animación en cada golpe de las habilidades multihit
#==============================================================================
# ■ 26 - MODULO_FLUIDEZ_Y_ANIMACIONES
#------------------------------------------------------------------------------
# 1) DESCRIPCIONES LARGAS SIN LAG
#    La ventana de ayuda (Window_Help, módulo 07) partía el texto en líneas
#    probando miles de combinaciones cada vez que movías el cursor, y si el
#    texto no entraba volvía a repetirlo con letra más chica. Con descripciones
#    largas eso se notaba como un tirón.
#    Ahora:
#      - El texto se mide palabra por palabra (una sola vez cada una).
#      - El resultado (tamaño de letra y líneas) se guarda: si vuelves a pasar
#        por la misma habilidad ya no se calcula de nuevo.
#
# 2) HABILIDADES MULTIHIT
#    El motor mostraba la animación solo del primer golpe y el resto de los
#    golpes pasaban sin animación. Ahora cada golpe muestra su animación sobre
#    quien recibe. (No se muestra si la Protección del rival bloqueó el golpe.)
#
# ETIQUETAS: este módulo no usa etiquetas.
#   Los golpes se configuran en la base de datos, en "Repeticiones" de la habilidad.
# NECESITA: 07 UI_Y_GRAFICOS (Window_Help).
# ORDEN EN EL EDITOR: debajo del 25.
#==============================================================================

module AyudaCache
  LAYOUTS = {}
  MAXIMO  = 400     # Textos guardados; al llegar al límite se vacía
end

class Window_Help < Window_Base
  # Reparte un párrafo en líneas midiendo cada palabra una sola vez
  def wrap_paragraph(paragraph, avail)
    return [""] if paragraph.strip.empty?
    lines = []
    actual = ""
    ancho = 0
    espacio = text_width(" ")
    paragraph.split(" ").each do |palabra|
      w = text_width(palabra)
      if actual.empty?
        actual = palabra
        ancho = w
      elsif ancho + espacio + w <= avail
        actual = actual + " " + palabra
        ancho += espacio + w
      else
        lines << actual
        actual = palabra
        ancho = w
      end
    end
    lines << actual unless actual.empty?
    lines
  end

  def draw_wrapped_text(text, x, y0)
    avail = contents_width - x
    tam_base = Font.default_size
    clave = [text.to_s, avail, tam_base, contents_height, y0, line_height,
             contents.font.name.to_s, contents.font.bold]
    diseno = AyudaCache::LAYOUTS[clave]
    unless diseno
      AyudaCache::LAYOUTS.clear if AyudaCache::LAYOUTS.size >= AyudaCache::MAXIMO
      diseno = calcular_diseno_ayuda(text, avail, y0, tam_base)
      AyudaCache::LAYOUTS[clave] = diseno
    end
    tam, alto_linea, lineas = diseno
    contents.font.size = tam
    y = y0
    lineas.each do |linea|
      draw_text_ex(x, y, linea)
      y += alto_linea
    end
    contents.font.size = tam_base
  end

  # [tamaño de letra, alto de línea, líneas]
  def calcular_diseno_ayuda(text, avail, y0, tam_base)
    tam_min = [HELP_MIN_FONT_SIZE, tam_base].min
    tam = tam_base
    lineas = []
    alto = line_height
    loop do
      alto = (tam == tam_base) ? line_height : tam + 2
      contents.font.size = tam
      lineas = wrap_lines(text, avail)
      filas = [(contents_height - y0) / alto, 1].max
      break if lineas.size <= filas || tam <= tam_min
      tam -= 1
    end
    filas = [(contents_height - y0) / alto, 1].max
    if lineas.size > filas
      lineas = lineas[0, filas]
      unless lineas.empty?
        ultima = strip_codes(lineas[-1])
        while ultima.size > 1 && text_width(ultima + "...") > avail
          ultima = ultima[0, ultima.size - 1]
        end
        lineas[-1] = ultima + "..."
      end
    end
    [tam, alto, lineas]
  end
end

#==============================================================================
# ■ Multihit: la animación se repite en cada golpe
#==============================================================================
class Scene_Battle < Scene_Base
  alias multihit_use_item use_item
  def use_item
    @multihit_golpes = {}
    multihit_use_item
    @multihit_golpes = nil
  end

  alias multihit_invoke_item invoke_item
  def invoke_item(target, item)
    if @multihit_golpes && item.respond_to?(:repeats) && item.repeats > 1 && item.animation_id != 0
      @multihit_golpes[target] = (@multihit_golpes[target] || 0) + 1
      # El primer golpe ya mostró su animación (la muestra el motor antes de los golpes)
      if @multihit_golpes[target] > 1
        bloqueado = defined?(Proteccion) && Proteccion.bloquea?(@subject, target, item)
        show_animation([target], item.animation_id) unless bloqueado
      end
    end
    multihit_invoke_item(target, item)
  end
end

# VERSIÓN 1.2 | 2026-10-21 | Estados y efectos de Awakening visibles en el panel de combate
#==============================================================================
# ■ 22 - MODULO_ESTADOS_VISIBLES
#------------------------------------------------------------------------------
# Antes el panel de cada monstruo en combate solo mostraba los estados de la
# base de datos que tuvieran un ICONO. Todo lo demás pasaba sin que se notara:
# un estado sin icono (dormir, miedo...) o un efecto de Awakening.
#
# AHORA EL PANEL MUESTRA (hasta 2 filas):
#   - Estados de la base de datos con icono: el icono de siempre.
#   - Estados SIN icono: una etiqueta con su nombre (roja si es dañino) y los
#     turnos que le quedan, si tiene duración.
#   - Mejoras y bajadas de estadística: los iconos de siempre.
#   - Efectos de Awakening: MIEDO, RÁFAGA, BARRERA, ROCA, BENDITO, CEGUERA,
#     SOBRECARGA, 2º AIRE y FUROR, con los turnos restantes.
#   - PROTEGIDO cuando la Protección está activa.
#
# EL MIEDO (Awakening de Terror) NO es un estado de la base de datos: es un
# efecto propio del módulo 10. No necesitas crear ningún estado ni imagen.
# Cuando el miedo o la parálisis le hacen perder el turno, el aviso lo da el
# módulo 23 (REGLAS_DE_ESTADOS).
#
# ETIQUETAS (en la nota de un ESTADO de la base de datos)
#   [estado_oculto]    ese estado no se muestra en el panel (útil para estados
#                      internos que solo sirven de marca para otros scripts)
#
# NECESITA: 07 y 08 (panel de combate; el 08 debe ser v4.4 o más nuevo) y 10.
# ORDEN EN EL EDITOR: debajo del 21.
#==============================================================================

module BattleHUD
  # Etiquetas de los efectos de Awakening: clave => [texto, color RGB]
  NOMBRES_DESPERTAR = {
    :miedo            => ["MIEDO",      [130,  60, 170]],
    :prioridad        => ["RÁFAGA",     [ 55, 165, 210]],
    :reduccion        => ["ROCA",       [150, 110,  60]],
    :inmune_estados   => ["BENDITO",    [200, 170,  60]],
    :precision_penal  => ["CEGUERA",    [ 70,  70, 105]],
    :escudo           => ["BARRERA",    [ 90, 110, 155]],
    :dano_magico_mult => ["SOBRECARGA", [190,  75, 165]],
    :todas_stats      => ["2º AIRE",    [150, 155, 170]],
    :dano_mult        => ["FUROR",      [200,  65,  50]]
  }

  COLOR_ESTADO_DANINO  = [165,  50,  50]
  COLOR_ESTADO_NEUTRO  = [ 70, 100, 150]
  COLOR_PROTEGIDO      = [ 60, 140, 120]

  FILAS_ESTADOS_MAX = 2     # filas de estados que se muestran como máximo

  #--------------------------------------------------------------------------
  # Medición de texto (para repartir las etiquetas en filas)
  #--------------------------------------------------------------------------
  def self.medidor
    @medidor ||= begin
      b = Bitmap.new(8, 8)
      b.font.size = 11
      b.font.bold = true
      b
    end
  end

  def self.texto_chip(item)
    item[2] ? "#{item[0]} #{item[2]}" : item[0].to_s
  end

  def self.ancho_chip(item)
    medidor.text_size(texto_chip(item)).width + 10
  end

  # Reparte los elementos (iconos = Integer, etiquetas = Array) en filas.
  # Devuelve [[ [elemento, x, ancho], ... ], ...]
  def self.layout_estados(items, ancho, max_filas = FILAS_ESTADOS_MAX)
    filas = [[]]
    x = 0
    items.each do |it|
      if it.is_a?(Integer)
        w = ICON_SIZE
        paso = ICON_SIZE + ICON_SPACING
      else
        w = ancho_chip(it)
        paso = w + 3
      end
      if x + w > ancho && !filas.last.empty?
        break if filas.size >= max_filas
        filas << []
        x = 0
      end
      filas.last << [it, x, w]
      x += paso
    end
    filas
  end

  #--------------------------------------------------------------------------
  # Dibujo de una etiqueta
  #--------------------------------------------------------------------------
  def self.dibujar_chip(bmp, x, y, w, item)
    color = item[1]
    h = 18
    bmp.fill_rect(x, y, w, h, Color.new(0, 0, 0, 230))
    bmp.fill_rect(x + 1, y + 1, w - 2, h - 2, Color.new(color[0], color[1], color[2], 240))
    bmp.fill_rect(x + 1, y + 1, w - 2, 1, Color.new(255, 255, 255, 70))
    bmp.font.size   = 11
    bmp.font.bold   = true
    bmp.font.shadow = true
    bmp.font.color  = Color.new(255, 255, 255)
    bmp.draw_text(x, y, w, h, texto_chip(item), 1)
  end

  #--------------------------------------------------------------------------
  # Lista de lo que se muestra para un monstruo
  #--------------------------------------------------------------------------
  class << self
    alias estados_orig_icons_of icons_of
  end

  def self.icons_of(battler)
    return [] unless battler
    lista = []

    if battler.respond_to?(:states)
      turnos = battler.instance_variable_get(:@state_turns) || {}
      battler.states.each do |st|
        next if Etiquetas.flag?(st.note, "estado_oculto")
        if st.icon_index > 0
          lista << st.icon_index
        elsif !st.name.to_s.empty?
          danino = defined?(PassiveConfig) && PassiveConfig::ESTADOS_DANINOS.include?(st.id)
          color  = danino ? COLOR_ESTADO_DANINO : COLOR_ESTADO_NEUTRO
          t = (st.auto_removal_timing > 0 && turnos[st.id].to_i > 0) ? turnos[st.id] : nil
          lista << [st.name.to_s[0, 10], color, t]
        end
      end
    end

    lista.concat(battler.buff_icons) if battler.respond_to?(:buff_icons)
    lista.concat(estados_despertar(battler))
    lista
  rescue
    estados_orig_icons_of(battler)
  end

  def self.estados_despertar(b)
    res = []
    if b.respond_to?(:despertar_buffs)
      b.despertar_buffs.each do |clave, dato|
        next if clave == :drenaje_psiquico        # forma parte de SOBRECARGA
        info = NOMBRES_DESPERTAR[clave] || [clave.to_s.capitalize, [90, 100, 120]]
        res << [info[0], info[1], dato[:turnos]]
      end
    end
    if b.respond_to?(:proteccion_activa?) && b.proteccion_activa?
      res << ["PROTEGIDO", COLOR_PROTEGIDO, nil]
    end
    res
  end
end

#==============================================================================
# ■ Panel de combate: dibuja iconos y etiquetas en varias filas
#==============================================================================
class Sprite_BattlePanel
  def draw_icons(bmp, x, y)
    return if @icons.empty?
    paso_fila = BattleHUD::ICON_SIZE + 2
    BattleHUD.layout_estados(@icons, bmp.width - 16).each_with_index do |fila, r|
      fila.each do |item, dx, ancho|
        yy = y + r * paso_fila
        if item.is_a?(Integer)
          BattleHUD.draw_icon_on(bmp, item, x + dx, yy)
        else
          BattleHUD.dibujar_chip(bmp, x + dx, yy + 3, ancho, item)
        end
      end
    end
  end
end

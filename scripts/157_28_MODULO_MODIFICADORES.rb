# VERSIÓN 2.0 | 2026-10-22 | Panel de combate limpio: barras grandes, estados compactos y modificadores en 2 columnas
#==============================================================================
# ■ 28 - MODULO_MODIFICADORES
#------------------------------------------------------------------------------
# 1) NIVELES DE BUFF Y DEBUFF (hasta BUFF_MAX, 4 por defecto)
#         nivel       1      2      3      4
#         Subida    x1.25  x1.50  x1.75  x2.00
#         Bajada    x0.75  x0.50  x0.40  x0.33
#    Los niveles 1 y 2 valen lo mismo que en el motor original. Con BUFF_MAX = 2
#    se vuelve al comportamiento original. (+4 de Ataque o Velocidad duplica la
#    estadística: si lo ves muy fuerte, baja BUFF_MAX a 3.)
#
# 2) PANEL DE COMBATE REDISEÑADO (orden de arriba hacia abajo)
#      Nombre y Nivel
#      Tipos
#      BARRA DE PV  (grande, con los números dentro)
#      BARRA DE PH / AWAKENING  (visible, con el porcentaje o [R] AWAKENING)
#      ----------------------------------------------------------------------
#      Estados y efectos de Awakening   (etiquetas compactas, con turnos)
#      Modificadores en 2 columnas con el VALOR REAL:
#           ATK ▲2 ×1.50     DEF ▼1 ×0.75
#           VEL ×1.20        PRE -30%
#      ▲ / ▼ = nivel de buff / debuff (el número es el nivel). Azul = beneficia,
#      rojo = perjudica. Sin flecha = viene de un estado, Awakening, clima o
#      parálisis. El valor es el total de TODO lo que afecta esa estadística.
#
#    Los iconos de flecha de buff/debuff ya no se dibujan (repetían lo que dicen
#    los modificadores). Se pueden volver a mostrar con ICONOS_DE_BUFF = true.
#
# ETIQUETAS: este módulo no usa etiquetas.
# NECESITA: 07 y 08 (panel de combate), 22 ESTADOS_VISIBLES, 23 (parálisis) y 10.
# ORDEN EN EL EDITOR: debajo del 27.
#==============================================================================

module BuffConfig
  BUFF_MAX     = 4
  TABLA_BUFF   = [1.0, 1.25, 1.5, 1.75, 2.0]
  TABLA_DEBUFF = [1.0, 0.75, 0.5, 0.4, 0.33]

  ICONOS_DE_BUFF = false      # true = dibuja también los iconos de flecha del motor
  COLOR_SUBE     = Color.new(110, 180, 255)
  COLOR_BAJA     = Color.new(255, 110, 110)
end

#==============================================================================
# ■ Niveles de buff y debuff
#==============================================================================
class Game_BattlerBase
  def buff_max?(param_id)
    @buffs[param_id] >= BuffConfig::BUFF_MAX
  end

  def debuff_max?(param_id)
    @buffs[param_id] <= -BuffConfig::BUFF_MAX
  end

  def param_buff_rate(param_id)
    n = @buffs[param_id]
    return 1.0 if n == 0
    tabla = n > 0 ? BuffConfig::TABLA_BUFF : BuffConfig::TABLA_DEBUFF
    tabla[[n.abs, tabla.size - 1].min]
  end

  # Los iconos de buff/debuff del motor solo existen hasta el nivel 2
  alias modificadores_buff_icon_index buff_icon_index
  def buff_icon_index(buff_level, param_id)
    nivel = [[buff_level, 2].min, -2].max
    modificadores_buff_icon_index(nivel, param_id)
  end
end

#==============================================================================
# ■ Modificadores: qué le afecta realmente a un monstruo
#==============================================================================
module Modificadores
  PARAMS  = { 2 => "ATK", 3 => "DEF", 4 => "MAT", 5 => "MDF", 6 => "VEL", 7 => "SUE" }
  XPARAMS = { 0 => "PRE", 1 => "ESQ" }

  # Multiplicador total de una estadística por efectos TEMPORALES
  def self.multiplicador(b, id)
    m = b.param_buff_rate(id)
    b.states.each do |st|
      st.features.each do |ft|
        m *= ft.value if ft.code == Game_BattlerBase::FEATURE_PARAM && ft.data_id == id
      end
    end
    if b.respond_to?(:despertar_buff)
      todas = b.despertar_buff(:todas_stats)
      m *= todas if todas && todas.is_a?(Numeric)
    end
    if id == 6 && defined?(Paralisis) && b.states.any? { |st| Paralisis.estado?(st) }
      m *= ParalisisConfig::FACTOR_VELOCIDAD
    end
    cfg = defined?(WeatherManager) ? WeatherManager.cfg_actual : nil
    if cfg && cfg[:mod_param] && b.respond_to?(:monster_types)
      m *= cfg[:mod_param].call(b, id, 100) / 100.0
    end
    m
  end

  # Cambio total de acierto / esquiva (0.1 = 10 puntos)
  def self.delta_xparam(b, id)
    d = 0.0
    b.states.each do |st|
      st.features.each do |ft|
        d += ft.value if ft.code == Game_BattlerBase::FEATURE_XPARAM && ft.data_id == id
      end
    end
    if id == 0 && b.respond_to?(:despertar_buff)
      penal = b.despertar_buff(:precision_penal)
      d -= penal if penal && penal.is_a?(Numeric)
    end
    cfg = defined?(WeatherManager) ? WeatherManager.cfg_actual : nil
    if cfg && cfg[:mod_xparam] && b.respond_to?(:monster_types) && id <= 1
      d += cfg[:mod_xparam].call(b, id, 0.0)
    end
    d
  end

  # Lista de { :label, :texto, :sube } para el panel
  def self.entradas(b)
    res = []
    return res unless b && b.respond_to?(:states)
    buffs = b.instance_variable_get(:@buffs) || []
    PARAMS.each do |id, nombre|
      m = multiplicador(b, id)
      next if (m - 1.0).abs < 0.005
      etapa = buffs[id].to_i
      flecha = etapa > 0 ? "▲#{etapa}" : (etapa < 0 ? "▼#{etapa.abs}" : nil)
      texto = flecha ? sprintf("%s ×%.2f", flecha, m) : sprintf("×%.2f", m)
      res << { :label => nombre, :texto => texto, :sube => m > 1.0 }
    end
    XPARAMS.each do |id, nombre|
      d = delta_xparam(b, id)
      next if d.abs < 0.005
      res << { :label => nombre, :texto => sprintf("%+d%%", (d * 100).round), :sube => d > 0 }
    end
    if b.respond_to?(:despertar_buff)
      v = b.despertar_buff(:dano_mult)
      res << { :label => "DAÑO", :texto => sprintf("×%.2f", v), :sube => true } if v.is_a?(Numeric)
      v = b.despertar_buff(:dano_magico_mult)
      res << { :label => "MAG", :texto => sprintf("×%.2f", v), :sube => true } if v.is_a?(Numeric)
      v = b.despertar_buff(:reduccion)
      res << { :label => "RECIB", :texto => sprintf("-%d%%", (v * 100).round), :sube => true } if v.is_a?(Numeric)
    end
    res
  rescue
    []
  end
end

#==============================================================================
# ■ Tamaños del panel y de las barras
#==============================================================================
BattleHUD.send(:remove_const, :PANEL_W)
BattleHUD::PANEL_W = 208
BattleHUD.send(:remove_const, :BAR_H)
BattleHUD::BAR_H = 20
BattleHUD.send(:remove_const, :PH_BAR_H)
BattleHUD::PH_BAR_H = 14
Sprite_BattlePanel.send(:remove_const, :MAX_H)
Sprite_BattlePanel::MAX_H = 200

module BattleHUD
  FILAS_MODS_MAX = 4
  ALTO_FILA_MODS = 16

  def self.mods_de(battler)
    Modificadores.entradas(battler)
  end

  # Sin los iconos de flecha de buff/debuff (los reemplazan los modificadores)
  class << self
    alias modificadores_icons_of icons_of
  end

  def self.icons_of(battler)
    lista = modificadores_icons_of(battler)
    return lista if BuffConfig::ICONOS_DE_BUFF
    if battler && battler.respond_to?(:buff_icons)
      de_buff = battler.buff_icons
      lista = lista.reject { |it| it.is_a?(Integer) && de_buff.include?(it) }
    end
    lista
  end
end

#==============================================================================
# ■ Panel de combate
#==============================================================================
class Sprite_BattlePanel
  alias modificadores_update update
  def update
    if @battler
      nuevos = BattleHUD.mods_de(@battler)
      if nuevos != @mods
        @mods = nuevos
        @memo = nil
      end
    end
    modificadores_update
  end

  def refresh
    bmp = self.bitmap
    w = bmp.width
    bmp.clear
    mods = (@mods || [])[0, BattleHUD::FILAS_MODS_MAX * 2]

    has_header = @opts[:name] || @opts[:level] || @opts[:etapa]
    estados = @icons || []
    alto_estados = estados.empty? ? 0 : BattleHUD.layout_estados(estados, w - 16).size * (BattleHUD::ICON_SIZE + 2)
    filas_mods = (mods.size + 1) / 2
    alto_mods = filas_mods * BattleHUD::ALTO_FILA_MODS
    hay_detalle = (alto_estados + alto_mods) > 0

    h = 7
    h += 17 if has_header
    h += 16 if @opts[:types]
    h += BattleHUD::BAR_H + 4
    h += BattleHUD::PH_BAR_H + 4 if @opts[:ph]
    h += 6 if hay_detalle
    h += alto_estados + alto_mods
    h += 4
    @content_h = h
    reposition

    bmp.fill_rect(0, 0, w, h, BattleHUD::COLOR_OUTLINE)
    bmp.fill_rect(1, 1, w - 2, h - 2, BattleHUD::COLOR_FRAME) if w > 2 && h > 2
    bmp.fill_rect(2, 2, w - 4, h - 4, BattleHUD::COLOR_BG) if w > 4 && h > 4

    y = 6
    if has_header
      draw_header(bmp, y)
      y += 17
    end
    if @opts[:types]
      draw_types(bmp, 8, y)
      y += 16
    end
    draw_bar(bmp, y)
    y += BattleHUD::BAR_H + 4
    if @opts[:ph]
      draw_ph_bar(bmp, y)
      y += BattleHUD::PH_BAR_H + 4
    end
    if hay_detalle
      bmp.fill_rect(8, y, w - 16, 1, Color.new(70, 82, 98, 200))
      y += 6
      if alto_estados > 0
        draw_icons(bmp, 8, y)
        y += alto_estados
      end
      draw_mods_columnas(bmp, 8, y, mods)
    end
  end

  # Modificadores en 2 columnas: ETIQUETA  valor (azul sube, rojo baja)
  def draw_mods_columnas(bmp, x, y, mods)
    return if mods.empty?
    ancho_col = (bmp.width - 16) / 2
    ancho_label = 38
    mods.each_with_index do |m, i|
      cx = x + (i % 2) * ancho_col
      cy = y + (i / 2) * BattleHUD::ALTO_FILA_MODS
      bmp.font.size   = 12
      bmp.font.bold   = true
      bmp.font.shadow = true
      bmp.font.color  = Color.new(190, 198, 212)
      bmp.draw_text(cx, cy, ancho_label, BattleHUD::ALTO_FILA_MODS, m[:label], 0)
      bmp.font.color  = m[:sube] ? BuffConfig::COLOR_SUBE : BuffConfig::COLOR_BAJA
      bmp.draw_text(cx + ancho_label, cy, ancho_col - ancho_label, BattleHUD::ALTO_FILA_MODS, m[:texto], 0)
    end
  end

  # Barra de PV grande, con los números dentro
  def draw_bar(bmp, y)
    bx = 8
    by = y + 2
    bw = bmp.width - 16
    bh = BattleHUD::BAR_H

    bmp.fill_rect(bx - 1, by - 1, bw + 2, bh + 2, Color.new(80, 92, 108, 240))
    bmp.fill_rect(bx, by, bw, bh, Color.new(14, 16, 21, 230))

    rate = @shown_hp.to_f / [@battler.mhp, 1].max
    fill = (bw * rate).to_i
    if fill > 0
      if rate > 0.5
        c1 = Color.new(45, 210, 75);  c2 = Color.new(15, 125, 40)
      elsif rate > 0.2
        c1 = Color.new(240, 185, 35); c2 = Color.new(160, 110, 15)
      else
        c1 = Color.new(240, 50, 50);  c2 = Color.new(140, 15, 15)
      end
      bmp.gradient_fill_rect(bx, by, fill, bh, c1, c2)
      bmp.fill_rect(bx, by, fill, 1, Color.new(255, 255, 255, 75))
    end

    if @opts[:numbers]
      bmp.font.size   = 14
      bmp.font.bold   = true
      bmp.font.shadow = true
      bmp.font.color  = Color.new(255, 255, 255)
      bmp.draw_text(bx, by - 1, bw, bh + 2, "#{@shown_hp}/#{@battler.mhp}", 1)
    end
  end

  # Barra de PH / Awakening, bien visible
  def draw_ph_bar(bmp, y)
    bx = 8
    by = y + 1
    bw = bmp.width - 16
    bh = BattleHUD::PH_BAR_H

    max_ph = [BattleHUD::PH_MAX.call(@battler), 1].max
    rate = [@ph.to_f / max_ph, 1.0].min
    fill = (bw * rate).to_i
    is_ready = rate >= 1.0

    desp = @battler.respond_to?(:despertar_type) ? @battler.despertar_type : nil
    elem_color = desp ? BattleHUD.type_color(desp) : Color.new(65, 75, 90, 230)

    if is_ready
      pulse = (Math.sin(Graphics.frame_count * 0.16) * 35 + 35).to_i
      edge_color = Color.new(255, 225, 80, 180 + pulse)
    else
      edge_color = elem_color.is_a?(Color) ? elem_color : Color.new(65, 75, 90, 230)
    end

    bmp.fill_rect(bx - 1, by - 1, bw + 2, bh + 2, edge_color)
    bmp.fill_rect(bx, by, bw, bh, Color.new(14, 14, 18, 235))

    bmp.font.size   = 12
    bmp.font.bold   = true
    bmp.font.shadow = true
    bmp.font.color  = Color.new(255, 255, 255)

    if is_ready
      bmp.gradient_fill_rect(bx, by, bw, bh, Color.new(215, 155, 30), Color.new(145, 95, 15))
      bmp.fill_rect(bx, by, bw, 1, Color.new(255, 255, 255, 80))
      bmp.draw_text(bx, by - 2, bw, bh + 3, "[R] #{DarkFantasyTheme::TEXTO_AWAKENING}", 1)
    else
      if fill > 0
        bmp.gradient_fill_rect(bx, by, fill, bh, Color.new(155, 95, 215), Color.new(85, 45, 135))
        bmp.fill_rect(bx, by, fill, 1, Color.new(255, 255, 255, 60))
      end
      bmp.draw_text(bx, by - 2, bw, bh + 3, "#{(rate * 100).to_i}%", 1)
    end
  end
end

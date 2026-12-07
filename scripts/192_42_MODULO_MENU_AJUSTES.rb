# VERSIÓN 4.1 | 2026-11-27 | Ajustes con el diseño del inventario + Reloj del menú + formato de fecha
#==============================================================================
# ■ 42_MODULO_MENU_AJUSTES
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# NOVEDADES v4.0
#  - Reloj en el menú principal (hora, fase del día, día, mes y año), en el
#    espacio libre bajo la lista de comandos. Lee el módulo 17 (tiempo).
#  - "Formato de Reloj" (12/24 h) ahora SÍ afecta a string_hora del módulo 17,
#    o sea al reloj del menú, a la cabecera y a los avisos de eventos.
#  - Opciones nuevas: Formato de Fecha y Restaurar Ajustes (ENTER dos veces).
#  - v4.1: el reloj del menú se muestra siempre (se quitó la opción de ocultarlo)
#          y ENTER ya funciona en la lista de opciones (antes solo ◄ / ►).
#  - Pantalla de ajustes con el mismo diseño del inventario.
#  - Todo lo anterior (audio, correr, batalla) queda igual.
#
# DEPENDENCIAS: 08_MODULO_UI_DARK_FANTASY_GLOBAL v5.5 (paneles y fondo) y
#               17_MODULO_LUCES_Y_CICLOS_DIA_NOCHE (hora y calendario).
#==============================================================================

#==============================================================================
# ■ Persistencia y Modificadores en Game_System
#==============================================================================
class Game_System
  attr_accessor :sigil_opt_nivel_manual
  attr_accessor :sigil_opt_siempre_correr
  attr_accessor :sigil_opt_batalla_rapida
  attr_accessor :sigil_opt_formato_12h
  attr_accessor :sigil_opt_formato_fecha   # 0 = larga, 1 = numérica, 2 = corta
  attr_accessor :volumen_bgm
  attr_accessor :volumen_se

  alias sigil_ajustes_v31_init initialize
  def initialize
    sigil_ajustes_v31_init
    init_sigil_ajustes
  end

  def init_sigil_ajustes
    @sigil_opt_nivel_manual   = false if @sigil_opt_nivel_manual.nil?
    @sigil_opt_siempre_correr = false if @sigil_opt_siempre_correr.nil?
    @sigil_opt_batalla_rapida = false if @sigil_opt_batalla_rapida.nil?
    @sigil_opt_formato_12h    = false if @sigil_opt_formato_12h.nil?
    @sigil_opt_formato_fecha  = 0     if @sigil_opt_formato_fecha.nil?
    @volumen_bgm              = 100   if @volumen_bgm.nil?
    @volumen_se               = 100   if @volumen_se.nil?
  end

  # (los lectores con valor por defecto protegen las partidas ya guardadas)
  def sigil_opt_nivel_manual;   @sigil_opt_nivel_manual.nil? ? false : @sigil_opt_nivel_manual; end
  def sigil_opt_siempre_correr; @sigil_opt_siempre_correr.nil? ? false : @sigil_opt_siempre_correr; end
  def sigil_opt_batalla_rapida; @sigil_opt_batalla_rapida.nil? ? false : @sigil_opt_batalla_rapida; end
  def sigil_opt_formato_12h;    @sigil_opt_formato_12h.nil? ? false : @sigil_opt_formato_12h; end
  def sigil_opt_formato_fecha;  @sigil_opt_formato_fecha.nil? ? 0 : @sigil_opt_formato_fecha; end
  def volumen_bgm;              @volumen_bgm.nil? ? 100 : @volumen_bgm; end
  def volumen_se;               @volumen_se.nil? ? 100 : @volumen_se; end

  # Devuelve todos los ajustes a sus valores originales.
  def sigil_restaurar_ajustes
    @sigil_opt_nivel_manual   = false
    @sigil_opt_siempre_correr = false
    @sigil_opt_batalla_rapida = false
    @sigil_opt_formato_12h    = false
    @sigil_opt_formato_fecha  = 0
    @volumen_bgm              = 100
    @volumen_se               = 100
  end

  #----------------------------------------------------------------------------
  # Reloj y calendario (usa el módulo 17: hora_actual, minuto_actual, dia_actual,
  # mes_actual, ano_actual y LightingConfig::NOMBRES_MESES)
  #----------------------------------------------------------------------------
  # Hora según el formato elegido: "19:30" o "07:30 PM".
  def sigil_hora_texto
    h  = @hora_actual.to_i
    mi = @minuto_actual.to_i
    if sigil_opt_formato_12h
      sufijo = h >= 12 ? "PM" : "AM"
      h12 = h % 12
      h12 = 12 if h12 == 0
      sprintf("%02d:%02d %s", h12, mi, sufijo)
    else
      sprintf("%02d:%02d", h, mi)
    end
  end

  # string_hora del módulo 17 ahora respeta el formato de reloj de los ajustes
  # (también lo usan string_fecha_hora y los avisos de eventos).
  def string_hora
    sigil_hora_texto
  end

  def sigil_nombre_mes
    nombre = LightingConfig::NOMBRES_MESES[@mes_actual]
    nombre ? nombre : sprintf("Mes %02d", @mes_actual.to_i)
  end

  # Fecha en líneas (para el panel del reloj) según el formato elegido.
  def sigil_fecha_lineas(fmt = nil)
    fmt = sigil_opt_formato_fecha if fmt.nil?
    d = @dia_actual.to_i
    m = @mes_actual.to_i
    a = @ano_actual.to_i
    case fmt
    when 1 then [sprintf("%02d / %02d / %02d", d, m, a)]
    when 2 then [sprintf("%02d %s", d, sigil_nombre_mes), sprintf("Año %02d", a)]
    else        [sprintf("Día %02d", d), sigil_nombre_mes, sprintf("Año %02d", a)]
    end
  end

  # Fecha en una sola línea (cabecera y panel compacto).
  def sigil_fecha_una_linea(fmt = nil)
    fmt = sigil_opt_formato_fecha if fmt.nil?
    d = @dia_actual.to_i
    m = @mes_actual.to_i
    a = @ano_actual.to_i
    case fmt
    when 1 then sprintf("%02d/%02d/%02d", d, m, a)
    when 2 then sprintf("%02d %s, Año %02d", d, sigil_nombre_mes, a)
    else        sprintf("Día %02d de %s, Año %02d", d, sigil_nombre_mes, a)
    end
  end
end

#==============================================================================
# ■ Control de Audio Global con Escala
#==============================================================================
class RPG::BGM < RPG::AudioFile
  alias sigil_v31_bgm_play play
  def play(pos = 0)
    vol_original = @volume
    factor = ($game_system && $game_system.respond_to?(:volumen_bgm)) ? ($game_system.volumen_bgm / 100.0) : 1.0
    @volume = [(@volume * factor).round, 0].max
    sigil_v31_bgm_play(pos)
    @volume = vol_original
  end
end

class RPG::SE < RPG::AudioFile
  alias sigil_v31_se_play play
  def play
    vol_original = @volume
    factor = ($game_system && $game_system.respond_to?(:volumen_se)) ? ($game_system.volumen_se / 100.0) : 1.0
    @volume = [(@volume * factor).round, 0].max
    sigil_v31_se_play
    @volume = vol_original
  end
end

#==============================================================================
# ■ Correr por Defecto
#==============================================================================
class Game_Player < Game_Character
  alias sigil_ajustes_v31_dash? dash?
  def dash?
    return false if @move_route_forcing
    return false if $game_map.disable_dash?
    return false if vehicle
    if $game_system && $game_system.sigil_opt_siempre_correr
      return !Input.press?(:A)
    end
    sigil_ajustes_v31_dash?
  end
end

#==============================================================================
# ■ Velocidad de Batalla
#==============================================================================
class Window_BattleLog < Window_Selectable
  alias sigil_v31_pace pace rescue nil
  def pace(frames)
    if $game_system && $game_system.sigil_opt_batalla_rapida
      frames = [(frames * 0.50).round, 1].max
    end
    if respond_to?(:sigil_v31_pace)
      sigil_v31_pace(frames)
    else
      frames.times { Graphics.update }
    end
  end
end

#==============================================================================
# ■ Inserción en el Menú Principal
#==============================================================================
class Window_MenuCommand < Window_Command
  alias sigil_ajustes_v31_add_save add_save_command rescue nil
  def add_save_command
    sigil_ajustes_v31_add_save if respond_to?(:sigil_ajustes_v31_add_save)
    add_command("Ajustes", :ajustes, true)
  end
end

class Scene_Menu < Scene_MenuBase
  alias sigil_ajustes_v31_create_command create_command_window
  def create_command_window
    sigil_ajustes_v31_create_command
    @command_window.set_handler(:ajustes, method(:command_ajustes))
  end

  def command_ajustes
    SceneManager.call(Scene_SigilAjustes)
  end
end


#==============================================================================
# ■ Window_SigilRelojMenu: reloj del menú principal
#   (mismo panel que el resto de las ventanas del menú)
#==============================================================================
class Window_SigilRelojMenu < Window_Base
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  def initialize(x, y, w, h)
    super(x, y, w, h)
    refresh
  end

  def refresh
    contents.clear
    cw  = contents_width
    ch  = contents_height
    sys = $game_system
    c_oro   = DarkFantasyTheme::COLOR_ORO
    c_claro = DarkFantasyTheme::COLOR_REMACHE
    c_texto = Color.new(232, 226, 214)
    c_suave = Color.new(160, 152, 140)

    contents.font.bold = true
    if ch >= 150
      # Completo: hora, fase del día, separador y fecha en líneas.
      contents.font.size = 24
      change_color(c_claro)
      draw_text(0, 0, cw, 30, sys.sigil_hora_texto, 1)
      contents.font.size = 14
      contents.font.bold = false
      change_color(c_suave)
      draw_text(0, 30, cw, 20, sys.fase_dia_actual, 1)
      contents.fill_rect(4, 56, cw - 8, 1, DarkFantasyTheme::COLOR_HIERRO)
      contents.fill_rect(4, 57, cw - 8, 1, DarkFantasyTheme::COLOR_ORO_OSC)
      y = 66
      sys.sigil_fecha_lineas.each_with_index do |lin, i|
        contents.font.size = (i == 0 && sys.sigil_opt_formato_fecha != 0) ? 18 : 16
        contents.font.bold = true
        change_color(i == 1 && sys.sigil_opt_formato_fecha == 0 ? c_oro : c_texto)
        draw_text(0, y, cw, 22, lin, 1)
        y += 24
      end
    elsif ch >= 70
      # Compacto: hora y fecha en una línea.
      contents.font.size = 20
      change_color(c_claro)
      draw_text(0, 0, cw, 26, sys.sigil_hora_texto, 1)
      contents.font.size = 13
      contents.font.bold = false
      change_color(c_suave)
      draw_text(0, 26, cw, 18, sys.fase_dia_actual, 1)
      contents.font.size = 14
      change_color(c_texto)
      draw_text(0, 44, cw, 20, sys.sigil_fecha_una_linea(2), 1)
    else
      # Mínimo: solo la hora.
      contents.font.size = 18
      change_color(c_claro)
      draw_text(0, 0, cw, ch, sys.sigil_hora_texto, 1)
    end
    change_color(normal_color)
  end
end

class Scene_Menu < Scene_MenuBase
  # El reloj ocupa el hueco entre la lista de comandos y la ventana de oro.
  alias sigil_reloj_create_gold_window create_gold_window
  def create_gold_window
    sigil_reloj_create_gold_window
    sigil_crear_reloj
  end

  def sigil_crear_reloj
    y = @command_window.y + @command_window.height
    h = @gold_window.y - y
    return if h < 50   # no hay espacio: no se muestra
    @sigil_reloj_window = Window_SigilRelojMenu.new(@command_window.x, y,
                                                    @command_window.width, h)
  end
end

#==============================================================================
# ■ Window_SigilAjustesCabecera: título, subtítulo y reloj
#==============================================================================
class Window_SigilAjustesCabecera < Window_Base
  def initialize(x, y, w, h)
    super(x, y, w, h)
    self.opacity = 0
    self.z = 450
    refresh
  end

  def standard_padding
    3
  end

  def refresh
    contents.clear
    cw = contents_width
    contents.font.outline = true
    contents.font.size = 22
    contents.font.bold = true
    change_color(DarkFantasyTheme::COLOR_REMACHE)
    draw_text(8, 0, cw - 220, 24, "Ajustes")
    contents.font.size = 18
    change_color(DarkFantasyTheme::COLOR_ORO)
    draw_text(0, 0, cw - 8, 24, $game_system.sigil_hora_texto, 2)
    contents.font.size = 16
    contents.font.bold = false
    change_color(Color.new(160, 152, 140))
    draw_text(8, 24, cw - 260, 22, "Configuración del reloj, volumen y ritmo del ritual")
    draw_text(0, 24, cw - 8, 22, $game_system.sigil_fecha_una_linea, 2)
    change_color(normal_color)
  end
end

#==============================================================================
# ■ Window_SigilAjustesControles: barra inferior de controles
#==============================================================================
class Window_SigilAjustesControles < Window_Base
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
    contents.font.size = 16
    contents.font.bold = true
    change_color(Color.new(160, 152, 140))
    draw_text(0, 0, contents_width, 24,
              "[◄ / ► / ENTER] Modificar   |   [ESC / X] Guardar y Salir", 1)
    change_color(normal_color)
  end
end

#==============================================================================
# ■ Window_SigilAjustesList (9 opciones)
#==============================================================================
class Window_SigilAjustesList < Window_Selectable
  attr_accessor :change_handler

  OPCIONES = [
    :ficha_nivel,
    :siempre_correr,
    :velocidad_combate,
    :formato_hora,
    :formato_fecha,
    :volumen_bgm,
    :volumen_se,
    :restaurar
  ]

  def initialize(x, y, w, h)
    super(x, y, w, h)
    self.opacity = 0
    self.z = 450
    @confirmar_reset = false
    refresh
    select(0)
    activate
  end

  def item_max; OPCIONES.size; end
  def item_height; 38; end
  def item; OPCIONES[self.index]; end

  def refresh
    create_contents
    contents.font.outline = true
    draw_all_items
  end

  def draw_item(index)
    sym = OPCIONES[index]
    rect = item_rect(index)

    contents.font.outline = true
    contents.font.size = 16
    contents.font.bold = true
    change_color(Color.new(232, 226, 214))
    draw_text(rect.x + 6, rect.y, rect.width - 12, 20, nombre_opcion(sym))

    contents.font.size = 14
    contents.font.bold = false
    val_txt, col_val = valor_opcion(sym)
    change_color(col_val)
    if sym == :restaurar
      draw_text(rect.x + 6, rect.y + 18, rect.width - 12, 18, val_txt, 2)
    else
      draw_text(rect.x + 6, rect.y + 18, rect.width - 12, 18, "◄  #{val_txt}  ►", 2)
    end
    change_color(normal_color)
  end

  def nombre_opcion(sym)
    case sym
    when :ficha_nivel       then "Ficha de Nivel"
    when :siempre_correr    then "Correr por Defecto"
    when :velocidad_combate then "Velocidad de Batalla"
    when :formato_hora      then "Formato de Reloj"
    when :formato_fecha     then "Formato de Fecha"
    when :volumen_bgm       then "Volumen Música (BGM)"
    when :volumen_se        then "Volumen Efectos (SE)"
    when :restaurar         then "Restaurar Ajustes"
    else ""
    end
  end

  def valor_opcion(sym)
    case sym
    when :ficha_nivel
      $game_system.sigil_opt_nivel_manual ? ["Manual (Botón C)", Color.new(255, 215, 80)] : ["Fluida (2.5s)", Color.new(110, 205, 255)]
    when :siempre_correr
      $game_system.sigil_opt_siempre_correr ? ["Activado (Shift: Camina)", Color.new(120, 240, 140)] : ["Desactivado (Shift: Corre)", Color.new(170, 180, 195)]
    when :velocidad_combate
      $game_system.sigil_opt_batalla_rapida ? ["Rápida (x2)", Color.new(255, 130, 130)] : ["Normal", Color.new(170, 180, 195)]
    when :formato_hora
      $game_system.sigil_opt_formato_12h ? ["12 Horas (AM / PM)", Color.new(225, 205, 115)] : ["24 Horas", Color.new(110, 205, 255)]
    when :formato_fecha
      nombres = ["Larga", "Numérica", "Corta"]
      [nombres[$game_system.sigil_opt_formato_fecha] || "Larga", Color.new(225, 205, 115)]
    when :volumen_bgm
      ["#{$game_system.volumen_bgm}%", Color.new(225, 205, 115)]
    when :volumen_se
      ["#{$game_system.volumen_se}%", Color.new(225, 205, 115)]
    when :restaurar
      @confirmar_reset ? ["¿Seguro? Pulsá ENTER otra vez", Color.new(255, 130, 130)] : ["Pulsá ENTER", Color.new(170, 180, 195)]
    else
      ["---", normal_color]
    end
  end

  def cursor_left(wrap = false)
    modificar_valor(-1) unless current_symbol_local == :restaurar
  end

  def cursor_right(wrap = false)
    modificar_valor(1) unless current_symbol_local == :restaurar
  end

  # Sin esto ENTER no llegaba a la lista (solo funcionaban ◄ y ►).
  def ok_enabled?;                true;                end
  def process_ok;                 modificar_valor(1);  end
  def current_symbol_local;       OPCIONES[self.index]; end

  # Al mover el cursor se cancela una confirmación pendiente de "Restaurar".
  def select(index)
    if @confirmar_reset && index != self.index
      @confirmar_reset = false
      super
      refresh
    else
      super
    end
  end

  def modificar_valor(dir)
    Sound.play_cursor
    case current_symbol_local
    when :ficha_nivel
      $game_system.sigil_opt_nivel_manual = !$game_system.sigil_opt_nivel_manual
    when :siempre_correr
      $game_system.sigil_opt_siempre_correr = !$game_system.sigil_opt_siempre_correr
    when :velocidad_combate
      $game_system.sigil_opt_batalla_rapida = !$game_system.sigil_opt_batalla_rapida
    when :formato_hora
      $game_system.sigil_opt_formato_12h = !$game_system.sigil_opt_formato_12h
    when :formato_fecha
      $game_system.sigil_opt_formato_fecha = ($game_system.sigil_opt_formato_fecha + dir) % 3
    when :volumen_bgm
      $game_system.volumen_bgm = [[$game_system.volumen_bgm + (dir * 10), 0].max, 100].min
      actualizar_volumen_bgm_en_vivo
    when :volumen_se
      $game_system.volumen_se = [[$game_system.volumen_se + (dir * 10), 0].max, 100].min
      Sound.play_ok rescue nil
    when :restaurar
      if @confirmar_reset
        $game_system.sigil_restaurar_ajustes
        @confirmar_reset = false
        Sound.play_ok rescue nil
        actualizar_volumen_bgm_en_vivo
      else
        @confirmar_reset = true
      end
    end
    refresh
    @change_handler.call if @change_handler
  end

  def actualizar_volumen_bgm_en_vivo
    if RPG::BGM.last && !RPG::BGM.last.name.empty?
      pos = Audio.bgm_pos rescue 0
      RPG::BGM.last.play(pos) rescue nil
    end
  end
end

#==============================================================================
# ■ Window_SigilAjustesDetalle
#==============================================================================
class Window_SigilAjustesDetalle < Window_Base
  def initialize(x, y, w, h)
    super(x, y, w, h)
    self.opacity = 0
    self.z = 450
    @sym = nil
  end

  def set_opcion(sym)
    return if @sym == sym
    @sym = sym
    refresh
  end

  def refresh
    contents.clear
    return unless @sym

    contents.font.outline = true
    contents.font.size = 15
    contents.font.bold = true
    change_color(DarkFantasyTheme::COLOR_REMACHE)
    draw_text(0, 0, contents_width, 24, "PROTOCOLO DEL SISTEMA", 1)
    contents.fill_rect(10, 26, contents_width - 20, 1, DarkFantasyTheme::COLOR_ORO_OSC)

    y_pos = 36
    titulos = {
      :ficha_nivel       => "Exposición de Nivel y Atributos",
      :siempre_correr    => "Modo de Desplazamiento",
      :velocidad_combate => "Ritmo de Combate y Logs",
      :formato_hora      => "Notación de Reloj y Ciclos",
      :formato_fecha     => "Escritura del Calendario",
      :volumen_bgm       => "Sinfonía Ambiental (BGM)",
      :volumen_se        => "Efectos y Resonancias (SE)",
      :restaurar         => "Valores de Fábrica"
    }

    contents.font.size = 14
    change_color(DarkFantasyTheme::COLOR_ORO)
    draw_text(8, y_pos, 70, 20, "Ajuste:")
    contents.font.bold = false
    change_color(Color.new(245, 245, 250))
    draw_text(75, y_pos, contents_width - 80, 20, titulos[@sym] || "")

    y_pos += 26
    contents.fill_rect(10, y_pos, contents_width - 20, 1, DarkFantasyTheme::COLOR_HIERRO)
    y_pos += 12

    contents.font.size = 13
    change_color(Color.new(195, 200, 210))
    lineas = explicacion_opcion(@sym)
    lineas.each_with_index { |lin, i| draw_text(10, y_pos + (i * 22), contents_width - 20, 20, lin) }

    y_pos += (lineas.size * 22) + 14
    contents.fill_rect(10, y_pos, contents_width - 20, 1, DarkFantasyTheme::COLOR_HIERRO)
    y_pos += 10

    contents.font.bold = true
    change_color(DarkFantasyTheme::COLOR_ORO)
    draw_text(8, y_pos, 110, 20, "Estado Actual:")
    contents.font.bold = false
    str_estado, col_st = texto_estado_actual(@sym)
    change_color(col_st)
    draw_text(120, y_pos, contents_width - 130, 20, str_estado)

    # Vista previa de la fecha y la hora con el formato elegido.
    if [:formato_hora, :formato_fecha].include?(@sym)
      y_pos += 30
      contents.font.bold = true
      change_color(DarkFantasyTheme::COLOR_ORO)
      draw_text(8, y_pos, 110, 20, "Vista previa:")
      contents.font.bold = false
      change_color(Color.new(245, 245, 250))
      draw_text(120, y_pos, contents_width - 130, 20, $game_system.sigil_hora_texto)
      draw_text(10, y_pos + 22, contents_width - 20, 20, $game_system.sigil_fecha_una_linea)
    end
  end

  def explicacion_opcion(sym)
    case sym
    when :ficha_nivel
      ["Controla cómo se exhibe la subida de nivel.", "• Fluida: Se desvanece a los 2.5s sin pausar.", "• Manual: Requiere pulsar [ENTER/C] para cerrar."]
    when :siempre_correr
      ["Modo de paso del Inquisidor:", "• Activado: Corres por defecto; Shift camina.", "• Desactivado: Caminas normal; Shift corre."]
    when :velocidad_combate
      ["Acelera el registro y animaciones de batalla.", "• Rápida: Reduce al 50% las pausas entre golpes."]
    when :formato_hora
      ["Notación horaria en el menú principal y avisos:", "• 24 Horas: Formato militar (ej. 19:30).", "• 12 Horas: Formato civil (ej. 07:30 PM)."]
    when :formato_fecha
      ["Cómo se escribe la fecha en el reloj del menú:", "• Larga: Día / Mes con nombre / Año.", "• Numérica: 05 / 02 / 01.", "• Corta: 05 Ceniza, Año 01."]
    when :volumen_bgm
      ["Modifica el nivel sonoro de la música ambiental."]
    when :volumen_se
      ["Controla la potencia acústica de golpes y magias."]
    when :restaurar
      ["Devuelve TODOS los ajustes a sus valores originales.", "Pulsá ENTER dos veces para confirmar.", "Moverte a otra opción cancela la confirmación."]
    else ["Configuración."]
    end
  end

  def texto_estado_actual(sym)
    case sym
    when :ficha_nivel
      $game_system.sigil_opt_nivel_manual ? ["Manual (Pausa activa)", Color.new(255, 215, 80)] : ["Fluida (Sin pausas)", Color.new(110, 205, 255)]
    when :siempre_correr
      $game_system.sigil_opt_siempre_correr ? ["Correr por Defecto", Color.new(120, 240, 140)] : ["Caminar Normal", Color.new(170, 180, 195)]
    when :velocidad_combate
      $game_system.sigil_opt_batalla_rapida ? ["Acelerada (x2)", Color.new(255, 130, 130)] : ["Clásica Estándar", Color.new(170, 180, 195)]
    when :formato_hora
      $game_system.sigil_opt_formato_12h ? ["12 Horas (AM/PM)", Color.new(225, 205, 115)] : ["24 Horas", Color.new(110, 205, 255)]
    when :formato_fecha
      nombres = ["Larga", "Numérica", "Corta"]
      [nombres[$game_system.sigil_opt_formato_fecha] || "Larga", Color.new(225, 205, 115)]
    when :volumen_bgm
      ["#{$game_system.volumen_bgm}%", Color.new(225, 205, 115)]
    when :volumen_se
      ["#{$game_system.volumen_se}%", Color.new(225, 205, 115)]
    when :restaurar
      ["Sin cambios hasta confirmar", Color.new(170, 180, 195)]
    else ["---", normal_color]
    end
  end
end

#==============================================================================
# ■ Scene_SigilAjustes (diseño del inventario)
#==============================================================================
class Scene_SigilAjustes < Scene_MenuBase
  P_CAB   = [14,  12, 612, 54]
  P_LISTA = [14,  70, 300, 366]
  P_DET   = [318, 70, 308, 366]
  P_CTRL  = [14, 440, 612, 28]

  def start
    super
    crear_fondo_gotico
    crear_ventanas
    crear_flechas
  end

  # Fondo gótico del tema + los paneles de la pantalla (un solo sprite).
  def crear_fondo_gotico
    w = Graphics.width
    h = Graphics.height
    bmp = Bitmap.new(w, h)
    bmp.blt(0, 0, DarkFantasyTheme.fondo_gotico, Rect.new(0, 0, w, h))
    [P_CAB, P_LISTA, P_DET, P_CTRL].each do |x, y, pw, ph|
      tmp = Bitmap.new(pw, ph)
      DarkFantasyTheme.draw_panel(tmp, pw, ph)
      bmp.blt(x, y, tmp, tmp.rect)
      tmp.dispose
    end
    @bg_sprite = Sprite.new
    @bg_sprite.z = 100
    @bg_sprite.bitmap = bmp
  end

  def crear_ventanas
    x, y, w, h = P_CAB
    @win_cabecera = Window_SigilAjustesCabecera.new(x, y, w, h)

    x, y, w, h = P_LISTA
    @win_lista = Window_SigilAjustesList.new(x, y, w, h)
    @win_lista.set_handler(:cancel, method(:return_scene))
    @win_lista.change_handler = method(:on_opcion_cambiada)

    x, y, w, h = P_DET
    @win_detalle = Window_SigilAjustesDetalle.new(x, y, w, h)

    x, y, w, h = P_CTRL
    @win_controles = Window_SigilAjustesControles.new(x, y, w, h)
    actualizar_detalle
  end

  # Flechas de scroll de la lista de opciones.
  def crear_flechas
    x, y, w, h = P_LISTA
    @flecha_arriba = Sprite.new
    @flecha_arriba.bitmap = sigil_flecha(true)
    @flecha_arriba.x = x + w - 30
    @flecha_arriba.y = y + 6
    @flecha_arriba.z = 460
    @flecha_abajo = Sprite.new
    @flecha_abajo.bitmap = sigil_flecha(false)
    @flecha_abajo.x = x + w - 30
    @flecha_abajo.y = y + h - 16
    @flecha_abajo.z = 460
  end

  def sigil_flecha(arriba)
    bmp = Bitmap.new(16, 8)
    8.times do |i|
      ancho = 2 + i * 2
      yy = arriba ? i : 7 - i
      bmp.fill_rect((16 - ancho) / 2, yy, ancho, 1, DarkFantasyTheme::COLOR_REMACHE)
    end
    bmp
  end

  def update
    super
    actualizar_detalle if @win_lista && @win_detalle
    if @win_lista && @flecha_arriba
      @flecha_arriba.visible = @win_lista.top_row > 0
      @flecha_abajo.visible  = @win_lista.bottom_row < @win_lista.row_max - 1
    end
  end

  def actualizar_detalle
    @win_detalle.set_opcion(@win_lista.item)
  end

  def on_opcion_cambiada
    @win_detalle.refresh
    @win_cabecera.refresh   # la hora y la fecha de arriba reflejan el formato
  end

  def return_scene
    Sound.play_cancel rescue nil
    SceneManager.return
  end

  def terminate
    super
    [@bg_sprite, @flecha_arriba, @flecha_abajo].each do |s|
      next unless s
      s.bitmap.dispose if s.bitmap
      s.dispose
    end
    @bg_sprite = nil
  end
end
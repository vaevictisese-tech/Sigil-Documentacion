# VERSIÓN 1.1 | 2026-11-23 | Inspección: notas corregidas, cálculo sincronizado con el módulo 19 y retrato del rival
#==============================================================================
# ■ 30 - MODULO_INSPECCION
#------------------------------------------------------------------------------
# En el menú de combate (Pelear / Historial / Inspeccionar / Escapar) aparece un
# comando nuevo que abre una ficha del rival con sus estadísticas BASE
# calculadas para el Nv 50 y el Nv 100, para que el jugador sepa más o menos a
# qué se enfrenta:
#     - si pega físico o mágico
#     - si defiende mejor contra lo físico o lo mágico
#     - si es veloz o lento, y cuánta vitalidad tiene
#
# QUÉ SE MUESTRA Y QUÉ NO
#   - Se calcula llamando a la MISMA función que usa el juego para las estadísticas
#     (param_base del módulo 19), así que siempre usa los valores vigentes de
#     ARQUETIPOS, PODER_ARQUETIPO, BASE_OFFSET, LEVEL_BIAS, STAT_FLOOR y HP_EXTRA.
#     Para eso fija un instante el nivel pedido (50 / 100) y el rango en 0, y los
#     restaura enseguida; el rival no cambia.
#   - NO se muestra su nivel actual. NO cuentan naturaleza, EV, IV, runas,
#     rango, pasivas, objetos ni nada extra: solo la base.
#   - Las notas de abajo comparan el Ataque con el Ataque Mágico, la Defensa con la
#     Defensa Mágica, la Velocidad con el resto, y la VITALIDAD (PV) con el resto
#     del perfil. "Vitalidad ALTA" solo sale si sus PV destacan de verdad.
#   - Se muestra un pequeño retrato del rival (su cara o, si no tiene, su sprite).
#   - Cada valor sale como un rango aproximado (MARGEN, por defecto +/-10%), así
#     que el jugador tiene una idea y no el dato exacto. MOSTRAR_RANGO = false
#     muestra un solo número.
#
# CONTROLES
#   Esc o Aceptar: cerrar.    Izquierda / Derecha: cambiar de rival (si hay varios).
#
# ETIQUETAS: este módulo no usa etiquetas (usa el BST y el arquetipo ya definidos
# en las notas del enemigo, ver módulo 01).
# NECESITA: 01, 19 BALANCE y 08 (marco oscuro de las ventanas).
# ORDEN EN EL EDITOR: debajo del 29.
#==============================================================================

module InspeccionConfig
  NIVELES        = [50, 100]
  MOSTRAR_RANGO  = true
  MARGEN         = 0.10        # +/-10% alrededor del valor base

  # Vitalidad: PV comparados con el promedio de Ataque, Defensa, Atq.Mág. y Def.Mág.
  # (sin contar los sumandos fijos de la fórmula). 1.0 = proporcionados.
  VITALIDAD_ALTA = 1.40        # a partir de aquí: "Vitalidad ALTA"
  VITALIDAD_BAJA = 0.75        # por debajo de esto: "Vitalidad BAJA"
  TEXTO_COMANDO  = "Inspeccionar"
  REF_BARRA_PV   = 420.0       # valor que llena la barra de PV
  REF_BARRA_STAT = 280.0       # valor que llena las demás barras

  # [parámetro, nombre]  (0 PV, 2 Ataque, 3 Defensa, 4 Atq.Mág., 5 Def.Mág., 6 Velocidad, 7 Suerte)
  ESTADISTICAS = [[0, "PV"], [2, "Ataque"], [3, "Defensa"], [4, "Atq. Mág."],
                  [5, "Def. Mág."], [6, "Velocidad"], [7, "Suerte"]]
end

#==============================================================================
# ■ Inspeccion: cálculo de las estadísticas base
#==============================================================================
module Inspeccion
  def self.objetivos
    return [] unless $game_troop
    $game_troop.members.select { |e| e.alive? && e.respond_to?(:dynamic_actor) }
  end

  # Estadística base (sin naturaleza, EV, IV, rango, pasivas...) a un nivel dado.
  # Usa param_base del juego (módulo 19), fijando un instante el nivel y el rango.
  def self.stat_base(actor, param_id, nivel)
    nivel_real = actor.instance_variable_get(:@level)
    rango_real = actor.respond_to?(:rango) ? actor.rango : nil
    begin
      actor.instance_variable_set(:@level, nivel)
      actor.rango = 0 if actor.respond_to?(:rango=)
      actor.param_base(param_id).to_f
    ensure
      actor.instance_variable_set(:@level, nivel_real)
      actor.rango = rango_real if rango_real && actor.respond_to?(:rango=)
    end
  end

  # { param_id => { nivel => valor } }
  def self.tabla(enemigo)
    actor = enemigo.dynamic_actor
    res = {}
    InspeccionConfig::ESTADISTICAS.each do |id, _|
      res[id] = {}
      InspeccionConfig::NIVELES.each { |n| res[id][n] = stat_base(actor, id, n) }
    end
    res
  end

  # Texto "lo-hi" (o un solo número)
  def self.texto_rango(valor)
    if InspeccionConfig::MOSTRAR_RANGO
      m = InspeccionConfig::MARGEN
      "#{(valor * (1.0 - m)).round}-#{(valor * (1.0 + m)).round}"
    else
      valor.round.to_s
    end
  end

  # Perfil en palabras, a partir de las estadísticas del último nivel
  def self.perfil(tabla)
    n = InspeccionConfig::NIVELES.last
    atk = tabla[2][n]; dfn = tabla[3][n]; mat = tabla[4][n]; mdf = tabla[5][n]
    agi = tabla[6][n]; hp = tabla[0][n]
    lineas = []

    # Ataque: físico o mágico
    r = atk / [mat, 1.0].max
    if r >= 1.15
      lineas << ["Ataca sobre todo con golpes FÍSICOS", Color.new(255, 150, 90)]
    elsif r <= 1.0 / 1.15
      lineas << ["Ataca sobre todo con poder MÁGICO", Color.new(150, 170, 255)]
    else
      lineas << ["Ataca con golpes físicos y mágicos por igual", Color.new(225, 215, 160)]
    end

    # Defensa: física o mágica
    r = dfn / [mdf, 1.0].max
    if r >= 1.15
      lineas << ["Resiste mejor lo FÍSICO", Color.new(255, 150, 90)]
    elsif r <= 1.0 / 1.15
      lineas << ["Resiste mejor lo MÁGICO", Color.new(150, 170, 255)]
    else
      lineas << ["Defensas parejas contra lo físico y lo mágico", Color.new(225, 215, 160)]
    end

    # Velocidad frente al resto de su perfil
    medio = (atk + dfn + mat + mdf) / 4.0
    ra = agi / [medio, 1.0].max
    if ra >= 1.25
      lineas << ["Es VELOZ: suele actuar primero", Color.new(120, 235, 150)]
    elsif ra <= 0.75
      lineas << ["Es LENTO: suele actuar después", Color.new(235, 120, 120)]
    else
      lineas << ["Velocidad media", Color.new(225, 215, 160)]
    end

    # Vitalidad: PV frente al resto del perfil, sin los sumandos fijos de la fórmula
    nucleo_hp = hp - (n + BalanceConfig::HP_EXTRA)
    nucleos = [atk, dfn, mat, mdf].map { |v| v - BalanceConfig::STAT_FLOOR }
    medio_n = nucleos.inject(0.0) { |a, v| a + v } / nucleos.size
    rv = nucleo_hp / [medio_n, 1.0].max
    if rv >= InspeccionConfig::VITALIDAD_ALTA
      lineas << ["Vitalidad ALTA: sus PV destacan sobre el resto de su perfil", Color.new(120, 235, 150)]
    elsif rv <= InspeccionConfig::VITALIDAD_BAJA
      lineas << ["Vitalidad BAJA: sus PV quedan por debajo del resto de su perfil", Color.new(235, 120, 120)]
    else
      lineas << ["Vitalidad media, acorde al resto de su perfil", Color.new(225, 215, 160)]
    end
    lineas
  end
end

#==============================================================================
# ■ Ventana de inspección
#==============================================================================
class Window_InspeccionRival < Window_Base
  include DarkFantasyWindow

  ANCHO = 500
  ALTO  = 450

  def initialize(objetivos)
    super((Graphics.width - ANCHO) / 2, (Graphics.height - ALTO) / 2, ANCHO, ALTO)
    self.z = 450
    self.opacity = 0
    @objetivos = objetivos
    @indice = 0
    @retrato = nil
    refresh
  end

  # Libera el bitmap del retrato al cerrar la ventana o al cambiar de rival
  def dispose
    liberar_retrato
    super
  end

  def liberar_retrato
    @retrato.dispose if @retrato && !@retrato.disposed?
    @retrato = nil
  end

  # Retrato pequeño: cara del monstruo o, si no tiene, su sprite de combate
  def construir_retrato(enemigo)
    liberar_retrato
    tam = 48
    bmp = Bitmap.new(tam + 4, tam + 4)
    bmp.fill_rect(0, 0, tam + 4, tam + 4, Color.new(160, 130, 50))
    bmp.fill_rect(1, 1, tam + 2, tam + 2, Color.new(14, 17, 22))
    actor = enemigo.respond_to?(:dynamic_actor) ? enemigo.dynamic_actor : nil
    if actor && !actor.face_name.to_s.empty?
      cara = Cache.face(actor.face_name)
      origen = Rect.new(actor.face_index % 4 * 96, actor.face_index / 4 * 96, 96, 96)
      bmp.stretch_blt(Rect.new(2, 2, tam, tam), cara, origen)
    elsif !enemigo.battler_name.to_s.empty?
      sprite = Cache.battler(enemigo.battler_name, enemigo.battler_hue)
      esc = tam.to_f / [sprite.width, sprite.height].max
      ancho = [(sprite.width * esc).to_i, 1].max
      alto  = [(sprite.height * esc).to_i, 1].max
      bmp.stretch_blt(Rect.new(2 + (tam - ancho) / 2, 2 + (tam - alto) / 2, ancho, alto),
                      sprite, sprite.rect)
    end
    @retrato = bmp
  rescue
    liberar_retrato
  end

  def update
    super
    return if @objetivos.size <= 1
    if Input.trigger?(:RIGHT)
      Sound.play_cursor
      @indice = (@indice + 1) % @objetivos.size
      refresh
    elsif Input.trigger?(:LEFT)
      Sound.play_cursor
      @indice = (@indice - 1) % @objetivos.size
      refresh
    end
  end

  def ajustar(tam, negrita = true)
    contents.font.size   = tam
    contents.font.bold   = negrita
    contents.font.shadow = true
  end

  def color_barra(ratio)
    if ratio < 0.35
      [Color.new(230, 80, 80), Color.new(140, 40, 40)]
    elsif ratio < 0.55
      [Color.new(240, 170, 60), Color.new(150, 100, 30)]
    elsif ratio < 0.75
      [Color.new(220, 215, 70), Color.new(130, 125, 35)]
    else
      [Color.new(110, 225, 90), Color.new(50, 130, 50)]
    end
  end

  def refresh
    contents.clear
    enemigo = @objetivos[@indice]
    return unless enemigo
    construir_retrato(enemigo)
    tabla = Inspeccion.tabla(enemigo)
    w = contents_width
    gris = Color.new(190, 198, 212)
    oro  = Color.new(245, 215, 90)
    niveles = InspeccionConfig::NIVELES

    # Cabecera
    ajustar(20)
    change_color(oro)
    draw_text(0, 0, w, 24, "INSPECCIÓN DEL RIVAL")
    ajustar(18)
    change_color(Color.new(255, 255, 255))
    draw_text(0, 28, 250, 22, enemigo.name)
    tipos = (DarkFantasyGlobalUI.get_battler_types(enemigo) rescue [])
    draw_monster_types(tipos, 260, 28, w - 260 - 62) unless tipos.empty?
    contents.blt(w - 52, 0, @retrato, @retrato.rect) if @retrato

    # Títulos de columna
    x_barra = 100
    ancho_barra = 150
    x_n1 = 266
    x_n2 = 366
    ajustar(15)
    change_color(gris)
    draw_text(x_n1, 56, 96, 20, "Nv #{niveles[0]}", 1)
    draw_text(x_n2, 56, 96, 20, "Nv #{niveles[1]}", 1)
    contents.fill_rect(0, 78, w, 1, Color.new(70, 82, 98, 200))

    # Filas
    y = 84
    InspeccionConfig::ESTADISTICAS.each do |id, nombre|
      valor_max = tabla[id][niveles.last]
      ref = (id == 0) ? InspeccionConfig::REF_BARRA_PV : InspeccionConfig::REF_BARRA_STAT
      ratio = [valor_max / ref, 1.0].min
      ajustar(16)
      change_color(Color.new(205, 215, 235))
      draw_text(0, y, 98, 24, nombre)
      contents.fill_rect(x_barra, y + 7, ancho_barra, 10, Color.new(18, 22, 28, 235))
      c1, c2 = color_barra(ratio)
      contents.gradient_fill_rect(x_barra, y + 7, [(ancho_barra * ratio).to_i, 1].max, 10, c1, c2)
      ajustar(17)
      change_color(Color.new(255, 255, 255))
      draw_text(x_n1, y, 96, 24, Inspeccion.texto_rango(tabla[id][niveles[0]]), 1)
      draw_text(x_n2, y, 96, 24, Inspeccion.texto_rango(valor_max), 1)
      y += 28
    end

    # Perfil
    contents.fill_rect(0, y + 2, w, 1, Color.new(70, 82, 98, 200))
    y += 10
    Inspeccion.perfil(tabla).each do |texto, color|
      ajustar(16)
      change_color(color)
      draw_text(4, y, w - 8, 22, texto)
      y += 22
    end

    # Pie
    ajustar(13, false)
    change_color(Color.new(150, 160, 175))
    draw_text(0, contents_height - 40, w, 18,
              "Valores aproximados, sin naturaleza, EV/IV ni objetos.", 1)
    pie = @objetivos.size > 1 ? "[Izq/Der] Cambiar de rival    [Esc] Cerrar" : "[Esc] Cerrar"
    draw_text(0, contents_height - 20, w, 18, pie, 1)
    change_color(normal_color)
  end
end

#==============================================================================
# ■ Comando en el menú de combate
#==============================================================================
class Window_PartyCommand < Window_Command
  alias inspeccion_make_command_list make_command_list
  def make_command_list
    inspeccion_make_command_list
    cmd = { :name => InspeccionConfig::TEXTO_COMANDO, :symbol => :inspeccionar,
            :enabled => true, :ext => nil }
    pos = @list.index { |c| c[:symbol] == :escape }
    pos ? @list.insert(pos, cmd) : @list.push(cmd)
  end
end

class Scene_Battle < Scene_Base
  alias inspeccion_create_party_command_window create_party_command_window
  def create_party_command_window
    inspeccion_create_party_command_window
    @party_command_window.set_handler(:inspeccionar, method(:command_inspeccionar))
  end

  def command_inspeccionar
    objetivos = Inspeccion.objetivos
    if objetivos.empty?
      Sound.play_buzzer
      @party_command_window.activate
      return
    end
    ventana = Window_InspeccionRival.new(objetivos)
    loop do
      Graphics.update
      Input.update
      ventana.update
      if Input.trigger?(:B) || Input.trigger?(:C)
        Sound.play_cancel
        break
      end
    end
    ventana.dispose
    @party_command_window.activate
  end
end

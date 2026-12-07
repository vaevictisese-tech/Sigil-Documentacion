# VERSIÓN 17.0 | 2026-11-24 | Calendario Dark Fantasy: 15 días/mes, 6 meses/año, avance automático y string_fecha
#==============================================================================
# ■ 17_MODULO_LUCES_Y_CICLOS_DIA_NOCHE
#------------------------------------------------------------------------------
# ETIQUETAS QUE USA ESTE SCRIPT
#------------------------------------------------------------------------------
# 1) EN LA CASILLA "NOTA" DEL MAPA (Propiedades del mapa)
#
#    [dark:220]
#      Oscuridad fija (0 a 255). Anula el ciclo día/noche en el mapa.
#
#    [dark:220:tinte]
#      Tintes: neutro, frio, calido, verde, rojo, violeta.
#      Ejemplo: [dark:210:verde]
#
#    [toque_de_queda]     (también valen [ciudad] y [pueblo])
#      A las 19:00 hs activa la transición con doble campana y toque de queda.
#
# 2) EN UN "COMENTARIO..." O EN EL NOMBRE DEL EVENTO
#
#    [light:110]           -> Radio en píxeles (fuego ámbar por defecto).
#    [light:120:tipo]      -> Tipos: magia, rojo, dorado, amarillo, blanco,
#                             azul, verde, fuego, farol.
#    [light:120:tipo:estilo] -> Estilos: llama, pulso, aceite, fijo.
#
# COMANDOS DE SCRIPT EN EVENTOS (Llamar Script)
#    Ver hora:            $game_message.add("Hora: " + $game_system.string_hora)
#    Ver fecha:           $game_message.add("Fecha: " + $game_system.string_fecha)
#    Ver completo:        $game_message.add($game_system.string_fecha_hora)
#    Día actual:          $game_system.dia_actual
#    Mes actual:          $game_system.mes_actual
#    Año actual:          $game_system.ano_actual
#    Días transcurridos:  $game_system.dias_totales
#
#    Forzar hora/minuto:  $game_system.hora_actual = 23; $game_system.minuto_actual = 59
#    Forzar fecha:        $game_system.dia_actual = 15; $game_system.mes_actual = 6
#==============================================================================

class Game_Event < Game_Character
  LUZ_TAG = /\[light:\s*(\d+)(?::([a-z_]+))?(?::([a-z_]+))?\]/i

  def name
    @event ? @event.name.to_s : ""
  end

  def datos_luz_comentario
    return @datos_luz_cache if @datos_luz_cache && @cache_page == @page
    @cache_page = @page
    @datos_luz_cache = [0, :fuego, :llama]
    return @datos_luz_cache unless @page

    if @page.list
      @page.list.each do |cmd|
        if cmd.code == 108 || cmd.code == 408
          if cmd.parameters[0] =~ LUZ_TAG
            @datos_luz_cache = interpretar_luz($1, $2, $3)
            return @datos_luz_cache
          end
        end
      end
    end

    if name =~ LUZ_TAG
      @datos_luz_cache = interpretar_luz($1, $2, $3)
    end

    @datos_luz_cache
  end

  def interpretar_luz(radio, dato_a, dato_b)
    tipo = :fuego
    estilo = nil
    [dato_a, dato_b].each do |dato|
      next unless dato
      simbolo = dato.downcase.to_sym
      if LightingConfig::PERFILES.key?(simbolo)
        estilo = simbolo
      else
        tipo = simbolo
      end
    end
    estilo ||= (LightingConfig::PERFIL_POR_TIPO[tipo] || :llama)
    [radio.to_i, tipo, estilo]
  end
end

class Game_Map
  attr_accessor :oscuridad_fija
  attr_accessor :tinte_oscuridad

  alias dark_map_setup setup
  def setup(map_id)
    dark_map_setup(map_id)
    detectar_etiquetas_mapa
  end

  def detectar_etiquetas_mapa
    @oscuridad_fija = 0
    @tinte_oscuridad = :neutro
    @es_ciudad = false

    texto_nota = ""
    texto_nota += @map.note.to_s if @map && @map.note
    texto_nota += " " + $data_map.note.to_s if $data_map && $data_map.note
    texto_nota = texto_nota.gsub(/\r\n|\r|\n/, " ")

    if texto_nota =~ /\[dark:\s*(\d+)(?::([a-z_]+))?\]/i
      @oscuridad_fija = $1.to_i
      @tinte_oscuridad = $2 ? $2.downcase.to_sym : :neutro
    end

    if texto_nota =~ /\[(?:toque_de_queda|ciudad|pueblo)\]/i
      @es_ciudad = true
    end
  end

  def ciudad_con_toque_de_queda?
    @es_ciudad || false
  end
end

module LightingConfig
  #--------------------------------------------------------------------------
  # CALENDARIO Y TIEMPO
  #--------------------------------------------------------------------------
  DURACION_HORA_FRAMES = 50
  SWITCH_NOCHE         = 5

  # Configuración del Calendario
  DIAS_POR_MES         = 15
  MESES_POR_ANO        = 6

  # Fecha inicial
  DIA_INICIAL          = 1
  MES_INICIAL          = 1
  ANO_INICIAL          = 1

  # Nombres temáticos opcionales para string_fecha (puedes personalizarlos)
  NOMBRES_MESES = {
    1 => "Ceniza",
    2 => "Penitencia",
    3 => "Bruma",
    4 => "Cosecha",
    5 => "Ocaso",
    6 => "Vacío"
  }

  #--------------------------------------------------------------------------
  # LUZ DEL JUGADOR
  #--------------------------------------------------------------------------
  LUZ_JUGADOR_ACTIVA = false
  RADIO_JUGADOR      = 80
  TIPO_LUZ_JUGADOR   = :farol

  OFFSET_Y_JUGADOR = 4
  OFFSET_Y_EVENTO  = 12

  #--------------------------------------------------------------------------
  # RENDIMIENTO Y TEXTURAS
  #--------------------------------------------------------------------------
  ESCALA_OSCURIDAD          = 2
  FRAMES_PARPADEO_OSCURIDAD = 4
  FRAMES_REVISAR_LUCES      = 10
  TAMANO_MASCARA            = 64
  TAMANO_BRILLO             = 96

  #--------------------------------------------------------------------------
  # ASPECTO
  #--------------------------------------------------------------------------
  BRILLO_DIURNO    = 0.30
  NUCLEO_BRILLANTE = true
  OPACIDAD_BRILLO  = 150
  OPACIDAD_NUCLEO  = 65
  PARPADEO_FUERZA  = 1.0

  PERFILES = {
    :llama  => { :vel => 9.0, :radio => 0.045, :alfa => 0.16, :oscuridad => 0.035 },
    :pulso  => { :vel => 1.7, :radio => 0.030, :alfa => 0.10, :oscuridad => 0.025 },
    :aceite => { :vel => 3.3, :radio => 0.032, :alfa => 0.07, :oscuridad => 0.032 },
    :fijo   => { :vel => 0.0, :radio => 0.0,   :alfa => 0.0,  :oscuridad => 0.0 }
  }

  PERFIL_POR_TIPO = {
    :fuego => :llama, :rojo => :llama, :dorado => :llama, :amarillo => :llama,
    :magia => :pulso, :azul => :pulso, :verde => :pulso, :blanco => :pulso,
    :farol => :aceite
  }

  FORMA_POR_TIPO = { :farol => :suave }
  SIN_NUCLEO     = [:farol]
  INTENSIDAD_POR_TIPO = { :farol => 0.9 }
  ESCALA_MASCARA_SUAVE = 1.18

  COLORES_LUZ = {
    :magia    => [125, 40, 185],
    :rojo     => [195, 25, 25],
    :dorado   => [212, 155, 30],
    :amarillo => [205, 180, 25],
    :blanco   => [175, 180, 195],
    :azul     => [35, 120, 210],
    :verde    => [30, 185, 55],
    :fuego    => [182, 104, 30],
    :farol    => [192, 116, 40]
  }

  TINTES_OSCURIDAD = {
    :neutro  => [1.00, 1.00, 1.00],
    :frio    => [1.00, 0.92, 0.70],
    :calido  => [0.72, 0.88, 1.00],
    :verde   => [0.95, 0.72, 0.92],
    :rojo    => [0.55, 1.00, 1.00],
    :violeta => [0.85, 1.00, 0.68]
  }

  TABLA_TIEMPO = [
    [0.0,  [125, 105, 55]],
    [4.5,  [125, 105, 55]],
    [5.5,  [40,  30,  45]],
    [7.0,  [0,   0,   0 ]],
    [17.0, [0,   0,   0 ]],
    [18.5, [20,  40,  85]],
    [20.5, [125, 105, 55]],
    [24.0, [125, 105, 55]]
  ]

  def self.obtener_ambiente(hora, minuto)
    clave = hora * 60 + minuto
    return @ambiente_cache if @ambiente_clave == clave && @ambiente_cache

    tiempo = hora.to_f + (minuto.to_f / 60.0)

    p1 = TABLA_TIEMPO.first
    p2 = TABLA_TIEMPO.last

    (0...(TABLA_TIEMPO.size - 1)).each do |i|
      if tiempo >= TABLA_TIEMPO[i][0] && tiempo <= TABLA_TIEMPO[i + 1][0]
        p1 = TABLA_TIEMPO[i]
        p2 = TABLA_TIEMPO[i + 1]
        break
      end
    end

    t1, c1 = p1
    t2, c2 = p2

    factor = (t2 == t1) ? 0.0 : (tiempo - t1) / (t2 - t1)

    r = (c1[0] + (c2[0] - c1[0]) * factor).round
    g = (c1[1] + (c2[1] - c1[1]) * factor).round
    b = (c1[2] + (c2[2] - c1[2]) * factor).round

    @ambiente_clave = clave
    @ambiente_cache = [r, g, b]
  end

  def self.parpadeo(segundos, semilla, estilo)
    datos = PERFILES[estilo] || PERFILES[:llama]
    return 0.0 if datos[:vel] <= 0.0
    fase = semilla * 1.7
    valor = Math.sin(segundos * datos[:vel] + fase) * 0.55 +
            Math.sin(segundos * datos[:vel] * 2.31 + fase * 1.3) * 0.30 +
            Math.sin(segundos * datos[:vel] * 5.17 + fase * 0.7) * 0.15
    valor * PARPADEO_FUERZA
  end
end

#==============================================================================
# ■ Texturas de luz (caché optimizado)
#==============================================================================
module LightTextureCache
  @mascaras = {}
  @nucleos  = {}
  @brillos  = {}

  def self.curva(nombre, t)
    case nombre
    when :mascara       then (1.0 - t * t) ** 1.4
    when :brillo        then (1.0 - t * t) ** 2.0
    when :mascara_suave then (1.0 - suavizar(0.0, 1.0, t)) ** 1.25
    when :brillo_suave  then ((1.0 - t * t) ** 2.0) * (0.38 + 0.62 * suavizar(0.0, 0.5, t))
    else                     (1.0 - t) ** 2.2
    end
  end

  def self.suavizar(a, b, x)
    s = [[(x - a) / (b - a).to_f, 0.0].max, 1.0].min
    s * s * (3.0 - 2.0 * s)
  end

  def self.crear_gradiente(tam, rgb, escalar_color, nombre_curva)
    bmp = Bitmap.new(tam, tam)
    rad = tam / 2
    rad.downto(1) do |k|
      f = curva(nombre_curva, k.to_f / rad)
      alfa = (f * 255).to_i
      next if alfa <= 0
      if escalar_color
        c = Color.new((rgb[0] * f).to_i, (rgb[1] * f).to_i, (rgb[2] * f).to_i, alfa)
      else
        c = Color.new(rgb[0], rgb[1], rgb[2], alfa)
      end
      k2 = k * k
      ((rad - k)...(rad + k)).each do |j|
        vy = j + 0.5 - rad
        resto = k2 - vy * vy
        next if resto <= 0
        mitad = Math.sqrt(resto)
        ancho = (mitad * 2).round
        next if ancho <= 0
        bmp.fill_rect((rad - mitad).round, j, ancho, 1, c)
      end
    end
    bmp
  end

  def self.forma_de(tipo)
    LightingConfig::FORMA_POR_TIPO[tipo] || :normal
  end

  def self.color_de(tipo)
    LightingConfig::COLORES_LUZ[tipo] || LightingConfig::COLORES_LUZ[:fuego]
  end

  def self.mascara(forma = :normal)
    return @mascaras[forma] if @mascaras[forma] && !@mascaras[forma].disposed?
    curva_nombre = (forma == :suave) ? :mascara_suave : :mascara
    @mascaras[forma] = crear_gradiente(LightingConfig::TAMANO_MASCARA, [0, 0, 0], false, curva_nombre)
  end

  def self.nucleo(tipo = :fuego)
    return @nucleos[tipo] if @nucleos[tipo] && !@nucleos[tipo].disposed?
    rgb = color_de(tipo).map { |c| (c + (255 - c) * 0.40).to_i }
    @nucleos[tipo] = crear_gradiente(LightingConfig::TAMANO_BRILLO, rgb, true, :nucleo)
  end

  def self.brillo(tipo)
    return @brillos[tipo] if @brillos[tipo] && !@brillos[tipo].disposed?
    curva_nombre = (forma_de(tipo) == :suave) ? :brillo_suave : :brillo
    @brillos[tipo] = crear_gradiente(LightingConfig::TAMANO_BRILLO, color_de(tipo), true, curva_nombre)
  end

  def self.precalentar
    mascara(:normal)
    mascara(:suave) if LightingConfig::FORMA_POR_TIPO.values.include?(:suave)
  end
end

#==============================================================================
# ■ Game_System: Reloj, Calendario y Control de Tiempo
#==============================================================================
class Game_System
  attr_accessor :hora_actual
  attr_accessor :minuto_actual
  attr_accessor :contador_tiempo
  attr_accessor :pedir_toque_de_queda

  # Lectores y escritores de calendario
  attr_accessor :dia_actual
  attr_accessor :mes_actual
  attr_accessor :ano_actual
  attr_accessor :dias_totales

  alias luz_system_initialize initialize
  def initialize
    luz_system_initialize
    @hora_actual     = 12
    @minuto_actual   = 0
    @contador_tiempo = 0
    @pedir_toque_de_queda = false

    # Inicialización del calendario
    @dia_actual   = LightingConfig::DIA_INICIAL
    @mes_actual   = LightingConfig::MES_INICIAL
    @ano_actual   = LightingConfig::ANO_INICIAL
    @dias_totales = 1
  end

  def avanzar_tiempo
    return if $game_party.in_battle
    return unless SceneManager.scene_is?(Scene_Map)

    @contador_tiempo += 1
    if @contador_tiempo >= LightingConfig::DURACION_HORA_FRAMES
      @contador_tiempo = 0
      @minuto_actual += 1
      if @minuto_actual >= 60
        @minuto_actual = 0
        @hora_actual += 1

        if @hora_actual >= 24
          @hora_actual = 0
          avanzar_dia_calendario
        end

        comprobar_transicion_noche
      end
    end
  end

  def avanzar_dia_calendario
    @dias_totales += 1
    @dia_actual   += 1

    if @dia_actual > LightingConfig::DIAS_POR_MES
      @dia_actual = 1
      @mes_actual += 1

      if @mes_actual > LightingConfig::MESES_POR_ANO
        @mes_actual = 1
        @ano_actual += 1
      end
    end
  end

  def comprobar_transicion_noche
    return if $game_party.in_battle
    return unless SceneManager.scene_is?(Scene_Map)

    if @hora_actual == 19 && @minuto_actual == 0
      if $game_map && $game_map.ciudad_con_toque_de_queda?
        @pedir_toque_de_queda = true
        return
      end
    end

    actualizar_interruptor_noche
  end

  def actualizar_interruptor_noche
    return unless LightingConfig::SWITCH_NOCHE > 0 && $game_switches
    es_de_noche = (@hora_actual >= 19 || @hora_actual < 6)
    if $game_switches[LightingConfig::SWITCH_NOCHE] != es_de_noche
      $game_switches[LightingConfig::SWITCH_NOCHE] = es_de_noche
      $game_map.need_refresh = true if $game_map
    end
  end

  # Formato de hora estándar: "12:30"
  def string_hora
    sprintf("%02d:%02d", @hora_actual, @minuto_actual)
  end

  # Formato de fecha claro: "Día 05, Mes 02 (Año 01)" o con nombre de mes
  def string_fecha
    nombre_m = LightingConfig::NOMBRES_MESES[@mes_actual]
    if nombre_m
      sprintf("Día %02d de %s, Año %02d", @dia_actual, nombre_m, @ano_actual)
    else
      sprintf("Día %02d/Mes %02d/Año %02d", @dia_actual, @mes_actual, @ano_actual)
    end
  end

  # Formato combinado: "Día 01 de Ceniza, Año 01 — 12:30"
  def string_fecha_hora
    "#{string_fecha} — #{string_hora}"
  end

  def fase_dia_actual
    case @hora_actual
    when 5...7   then "Amanecer"
    when 7...12  then "Mañana"
    when 12...18 then "Tarde"
    when 18...20 then "Atardecer"
    else "Noche de Luna"
    end
  end
end

class Scene_Map < Scene_Base
  alias toque_map_update update
  def update
    toque_map_update
    actualizar_flujo_toque_de_queda
  end

  def actualizar_flujo_toque_de_queda
    if $game_system && $game_system.pedir_toque_de_queda
      $game_system.pedir_toque_de_queda = false
      iniciar_secuencia_toque_de_queda
    end

    return unless @toque_fase

    case @toque_fase
    when :oscureciendo
      @cortina_negra.opacity += 15
      if @cortina_negra.opacity >= 255
        @cortina_negra.opacity = 255
        RPG::SE.new("Bell1", 90, 80).play rescue nil

        $game_system.actualizar_interruptor_noche
        $game_map.refresh if $game_map

        $game_message.add("\\C[2]Las campanas del asentamiento anuncian el ocaso.\\C[0]")
        $game_message.add("Los habitantes se resguardan ante el inminente peligro de la noche.")

        @toque_fase = :leyendo_texto
      end

    when :leyendo_texto
      return if $game_message.busy?
      @toque_fase = :aclarando

    when :aclarando
      @cortina_negra.opacity -= 10
      if @cortina_negra.opacity <= 0
        @cortina_negra.dispose if @cortina_negra
        @cortina_negra = nil
        @toque_fase = nil
      end
    end
  end

  def iniciar_secuencia_toque_de_queda
    RPG::SE.new("Bell1", 95, 95).play rescue nil
    @cortina_negra ||= Sprite.new
    @cortina_negra.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    @cortina_negra.bitmap.fill_rect(0, 0, Graphics.width, Graphics.height, Color.new(0, 0, 0, 255))
    @cortina_negra.z = 185
    @cortina_negra.opacity = 0
    @toque_fase = :oscureciendo
  end

  alias toque_map_terminate terminate
  def terminate
    if @cortina_negra
      @cortina_negra.dispose
      @cortina_negra = nil
    end
    toque_map_terminate
  end
end

#==============================================================================
# ■ LuzActiva: Objeto de luz en pantalla
#==============================================================================
class LuzActiva
  attr_accessor :fuente, :id, :radio, :tipo, :perfil, :seed
  attr_accessor :forma, :intensidad, :desplazamiento_y
  attr_accessor :glow, :core
  attr_accessor :cx, :cy, :radio_oscuro, :en_pantalla, :se_movio

  def initialize(fuente, id, radio, tipo, perfil)
    @fuente = fuente
    @id = id
    @radio = radio
    @tipo = tipo
    @perfil = perfil
    @seed = id
    @forma = LightTextureCache.forma_de(tipo)
    @intensidad = LightingConfig::INTENSIDAD_POR_TIPO[tipo] || 1.0
    @desplazamiento_y = (id == 0) ? LightingConfig::OFFSET_Y_JUGADOR : LightingConfig::OFFSET_Y_EVENTO
    @cx = nil
    @cy = nil
    @radio_oscuro = radio
    @en_pantalla = false
    @se_movio = true
  end

  def dispose
    [@glow, @core].each { |s| s.dispose if s && !s.disposed? }
    @glow = nil
    @core = nil
  end
end

#==============================================================================
# ■ Spriteset_Map: Renderizado de Iluminación y Oscuridad
#==============================================================================
class Spriteset_Map
  alias luz_init initialize
  def initialize
    luz_init
    crear_capas_iluminacion
    $game_system.actualizar_interruptor_noche if $game_system
  end

  alias luz_dispose dispose
  def dispose
    eliminar_capas_iluminacion
    luz_dispose
  end

  alias luz_update update
  def update
    luz_update
    actualizar_iluminacion_completa
  end

  def crear_capas_iluminacion
    @luz_viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @luz_viewport.z = 150

    LightTextureCache.precalentar

    @dark_escala = [LightingConfig::ESCALA_OSCURIDAD.to_i, 1].max
    ancho = (Graphics.width / @dark_escala.to_f).ceil
    alto  = (Graphics.height / @dark_escala.to_f).ceil
    @dark_bitmap = Bitmap.new(ancho, alto)
    @dark_sprite = Sprite.new(@luz_viewport)
    @dark_sprite.bitmap = @dark_bitmap
    @dark_sprite.zoom_x = @dark_escala
    @dark_sprite.zoom_y = @dark_escala
    @dark_sprite.blend_type = 2
    @dark_sprite.z = 0
    @dark_sprite.visible = false

    @luces = {}
    @luz_ultima_revision = Graphics.frame_count
    @dark_color_aplicado = nil
    @dark_sucia = true
    refrescar_luces
  end

  def eliminar_capas_iluminacion
    if @luces
      @luces.each_value { |luz| luz.dispose }
      @luces.clear
    end
    @dark_bitmap.dispose if @dark_bitmap && !@dark_bitmap.disposed?
    @dark_sprite.dispose if @dark_sprite && !@dark_sprite.disposed?
    @dark_bitmap = nil
    @dark_sprite = nil
    if @luz_viewport
      @luz_viewport.dispose
      @luz_viewport = nil
    end
  end

  def refrescar_luces
    vigentes = []

    if LightingConfig::LUZ_JUGADOR_ACTIVA && $game_player
      tipo_jugador = LightingConfig::TIPO_LUZ_JUGADOR
      estilo_jugador = LightingConfig::PERFIL_POR_TIPO[tipo_jugador] || :llama
      registrar_luz(0, $game_player, LightingConfig::RADIO_JUGADOR, tipo_jugador, estilo_jugador)
      vigentes.push(0)
    end

    if $game_map && $game_map.events
      $game_map.events.each_value do |ev|
        next unless ev
        next if ev.instance_variable_get(:@erased)
        radio, tipo, estilo = ev.datos_luz_comentario
        next unless radio > 0
        registrar_luz(ev.id, ev, radio, tipo, estilo)
        vigentes.push(ev.id)
      end
    end

    @luces.keys.each do |clave|
      next if vigentes.include?(clave)
      @luces[clave].dispose
      @luces.delete(clave)
      @dark_sucia = true
    end
  end

  def registrar_luz(id, fuente, radio, tipo, estilo)
    luz = @luces[id]
    if luz && luz.radio == radio && luz.tipo == tipo && luz.perfil == estilo
      luz.fuente = fuente
      return
    end
    luz.dispose if luz

    luz = LuzActiva.new(fuente, id, radio, tipo, estilo)

    glow = Sprite.new(@luz_viewport)
    glow.bitmap = LightTextureCache.brillo(tipo)
    glow.ox = glow.bitmap.width / 2
    glow.oy = glow.bitmap.height / 2
    glow.blend_type = 1
    glow.z = 1
    glow.visible = false
    luz.glow = glow

    if LightingConfig::NUCLEO_BRILLANTE && !LightingConfig::SIN_NUCLEO.include?(tipo)
      core = Sprite.new(@luz_viewport)
      core.bitmap = LightTextureCache.nucleo(tipo)
      core.ox = core.bitmap.width / 2
      core.oy = core.bitmap.height / 2
      core.blend_type = 1
      core.z = 2
      core.visible = false
      luz.core = core
    end

    @luces[id] = luz
    @dark_sucia = true
  end

  def ambiente_actual
    fija = $game_map ? ($game_map.oscuridad_fija || 0) : 0
    if fija > 0
      tinte = LightingConfig::TINTES_OSCURIDAD[$game_map.tinte_oscuridad] ||
              LightingConfig::TINTES_OSCURIDAD[:neutro]
      r = [(fija * tinte[0]).round, 255].min
      g = [(fija * tinte[1]).round, 255].min
      b = [(fija * tinte[2]).round + 6, 255].min
      return [r, g, b, 1.0]
    end
    r, g, b = LightingConfig.obtener_ambiente($game_system.hora_actual, $game_system.minuto_actual)
    nivel = [(r + g + b) / 285.0, 1.0].min
    [r, g, b, nivel]
  end

  def actualizar_iluminacion_completa
    return unless @dark_bitmap && !@dark_bitmap.disposed?

    $game_system.avanzar_tiempo if $game_system

    if Graphics.frame_count - @luz_ultima_revision >= LightingConfig::FRAMES_REVISAR_LUCES
      @luz_ultima_revision = Graphics.frame_count
      refrescar_luces
    end

    sub_r, sub_g, sub_b, nivel = ambiente_actual
    hay_oscuridad = (sub_r > 0 || sub_g > 0 || sub_b > 0)

    color = [sub_r, sub_g, sub_b]
    if color != @dark_color_aplicado
      @dark_color_aplicado = color
      @dark_sucia = true
    end
    if @dark_sprite.visible != hay_oscuridad
      @dark_sprite.visible = hay_oscuridad
      @dark_sucia = true
    end

    segundos = Graphics.frame_count / 60.0
    fuerza = LightingConfig::BRILLO_DIURNO + (1.0 - LightingConfig::BRILLO_DIURNO) * nivel
    cuadros = LightingConfig::FRAMES_PARPADEO_OSCURIDAD
    tick = hay_oscuridad && cuadros > 0 && (Graphics.frame_count % cuadros) == 0

    @luces.each_value do |luz|
      actualizar_luz(luz, segundos, fuerza)
      @dark_sucia = true if luz.se_movio
      @dark_sucia = true if tick && luz.en_pantalla && luz.perfil != :fijo
    end

    redibujar_oscuridad(color) if hay_oscuridad && @dark_sucia
  end

  def actualizar_luz(luz, segundos, fuerza)
    fuente = luz.fuente
    cx = fuente.screen_x
    cy = fuente.screen_y - luz.desplazamiento_y
    luz.se_movio = (cx != luz.cx || cy != luz.cy)
    luz.cx = cx
    luz.cy = cy

    margen = luz.radio * 1.3 + 4
    luz.en_pantalla = cx > -margen && cx < Graphics.width + margen &&
                      cy > -margen && cy < Graphics.height + margen
    unless luz.en_pantalla
      luz.glow.visible = false
      luz.core.visible = false if luz.core
      return
    end

    datos = LightingConfig::PERFILES[luz.perfil] || LightingConfig::PERFILES[:llama]
    v = LightingConfig.parpadeo(segundos, luz.seed, luz.perfil)

    radio_brillo = luz.radio * (1.0 + v * datos[:radio])
    luz.radio_oscuro = luz.radio * (1.0 + v * datos[:oscuridad])
    tam = LightingConfig::TAMANO_BRILLO.to_f

    opacidad = LightingConfig::OPACIDAD_BRILLO * luz.intensidad * fuerza * (1.0 + v * datos[:alfa])
    glow = luz.glow
    glow.visible = opacidad > 1
    glow.x = cx
    glow.y = cy
    zoom = (radio_brillo * 2.0) / tam
    glow.zoom_x = zoom
    glow.zoom_y = zoom
    glow.opacity = [[opacidad.to_i, 0].max, 255].min

    if luz.core
      core = luz.core
      op_nucleo = LightingConfig::OPACIDAD_NUCLEO * fuerza * (1.0 + v * datos[:alfa] * 0.6)
      core.visible = op_nucleo > 1
      core.x = cx
      core.y = cy
      zoom_n = (radio_brillo * 0.64) / tam
      core.zoom_x = zoom_n
      core.zoom_y = zoom_n
      core.opacity = [[op_nucleo.to_i, 0].max, 255].min
    end
  end

  def redibujar_oscuridad(rgb)
    @dark_bitmap.fill_rect(0, 0, @dark_bitmap.width, @dark_bitmap.height,
                           Color.new(rgb[0], rgb[1], rgb[2], 255))
    esc = @dark_escala.to_f
    @luces.each_value do |luz|
      next unless luz.en_pantalla
      mascara = LightTextureCache.mascara(luz.forma)
      r = luz.radio_oscuro / esc
      r *= LightingConfig::ESCALA_MASCARA_SUAVE if luz.forma == :suave
      d = (r * 2).round
      next if d < 2
      rect = Rect.new(((luz.cx / esc) - r).round, ((luz.cy / esc) - r).round, d, d)
      @dark_bitmap.stretch_blt(rect, mascara, mascara.rect, 255)
    end
    @dark_sucia = false
  end
end
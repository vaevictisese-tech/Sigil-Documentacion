#==============================================================================
# MODULO_MERCADERES  v2.1  (2026-11-25)
#   v2.1: STOCK LIMITADO por ítem y reposición del stock agotado cada X días.
#   v2.0: tienda propia (Scene_TiendaMercader) con la estética del inventario.
#         Cada mercader muestra SOLO lo que le interesa comprar. Sin barra de
#         categorías (Objeto/Arma/Armadura/Objetos Clave).
#   v1.1: corregido crash al reponer (rand con rango) + stock rotativo.
#------------------------------------------------------------------------------
# Motor central de mercaderes para RPG Maker VX Ace (RGSS3 / Ruby 1.9.2).
#
# QUÉ HACE
#   - Cada mercader tiene una "ficha" en CONFIG (más abajo).
#   - El estado de cada mercader (oro, reposición, excedente...) se guarda en
#     $game_system, así que se conserva al guardar/cargar la partida.
#   - Se abre desde un evento con:   abrir_mercader(ID)
#   - La tienda muestra solo lo que ese mercader compra (por rubro) y solo lo
#     que vende. Si no compra nada, no aparece "Vender"; si hoy no tiene nada
#     para vender, no aparece "Comprar".
#
# ETIQUETAS QUE USA (en la caja de Notas de cada objeto/arma/armadura):
#   <rubro: ores>            -> el ítem pertenece al rubro "ores"
#   <rubro: ores, gemas>     -> también se pueden poner varios rubros
#
# DEPENDENCIAS
#   - MODULO_INVENTARIO v1.0 (usa su fondo, colores y ventanas). Pegá este
#     módulo DEBAJO de MODULO_INVENTARIO.
#   - $game_system.dias_totales  (módulo 17_MODULO_LUCES_Y_CICLOS_DIA_NOCHE)
#   - Si ese método no existe, los días quedan en 0 y nadie repone nunca.
#
# DÓNDE PEGARLO
#   Debajo de MODULO_INVENTARIO y de tus otros módulos, arriba de "Main".
#
# LLAMADA DESDE EVENTO (comando "Llamar Script", en lugar de "Procesamiento
# de tienda"):
#       abrir_mercader(1)
#==============================================================================

module Mercaderes

  #============================================================================
  # CONFIGURACIÓN GENERAL
  #============================================================================
  ASALTO_BASE        = 12    # % de asalto al reponer SIN excedente
  ASALTO_CARGADO     = 30    # % de asalto al reponer CON excedente (ruleta)
  BONO_MIN           = 25    # % mínimo del excedente que vuelve como bono
  BONO_MAX           = 50    # % máximo del excedente que vuelve como bono
  UMBRAL_REPOSICION  = 0.40  # entra en reposición si oro <= base * 0.40
  FACTOR_BASE_VENTA  = 0.5   # el mercader paga: precio del ítem * 0.5 * multiplicador
  PANEL_ALTO         = 96    # alto en píxeles del panel de estado (abajo)
  DIAS_POR_MES       = 15    # para escribir "cada 2 meses" como 2 * DIAS_POR_MES
  DIAS_POR_ANIO      = 90    # 6 meses * 15 días: "cada año" = 1 * DIAS_POR_ANIO
  STOCK_DIAS_DEFECTO = 5     # cada cuántos días se repone el stock (si el
                             # mercader no define :stock_dias)

  #============================================================================
  # STOCK ROTATIVO (objetos que aparecen cada cierto tiempo)
  # Se agrega con :rotativo en la ficha del mercader. Es una lista de reglas:
  #
  #   :rotativo => [
  #     { :cada_dias => 7,                 # cada cuántos días vuelve a aparecer
  #       :duracion  => 2,                 # cuántos días queda disponible (por defecto 1)
  #       :desfase   => 0,                 # corre el inicio N días (por defecto 0)
  #       :modo      => :todos,            # ver abajo
  #       :items     => [ [:item, 10, 500], [:item, 11] ] },
  #   ]
  #
  #   :modo  :todos      -> aparecen todos los de la lista
  #          :azar       -> aparece 1 al azar (distinto en cada ocasión)
  #          :secuencia  -> aparece 1, rotando en orden (el 1.º, luego el 2.º...)
  #
  # Ejemplos de :cada_dias:  1 (todos los días)   7 (semanal)
  #                          1 * DIAS_POR_MES (mensual)   1 * DIAS_POR_ANIO (anual)
  # Los ítems se escriben igual que en :vende: [:item/:arma/:armadura, ID, precio, stock, repone]
  # No se guarda nada extra: se calcula siempre con $game_system.dias_totales.
  #============================================================================

  #============================================================================
  # STOCK LIMITADO (cuántas unidades vende el mercader)
  # En :vende (y en los :items de :rotativo) cada bien se escribe así:
  #
  #   [tipo, ID]                       -> stock ilimitado, precio de la base
  #   [tipo, ID, precio]               -> stock ilimitado, precio propio
  #   [tipo, ID, precio, STOCK]        -> máximo de unidades en venta
  #   [tipo, ID, precio, STOCK, REPONE]-> y cuántas unidades vuelve a tener en
  #                                       cada reposición (si no ponés REPONE,
  #                                       vuelve a llenar hasta STOCK)
  #
  #   (poné nil en precio para usar el de la base de datos)
  #   Ejemplos:   [:item, 1, nil, 10]       10 unidades, se rellena entero
  #               [:item, 1, nil, 10, 3]    10 unidades, repone de a 3
  #               [:item, 7, 800, 2]        a 800 de precio, solo 2 unidades
  #
  # Reposición: cada :stock_dias días (ficha del mercader; si no lo ponés usa
  # STOCK_DIAS_DEFECTO). Los días son los del juego (15 por mes).
  # Los bienes ROTATIVOS tienen stock nuevo cada vez que aparecen.
  # Cuando una unidad se agota se ve "Agotado" en la tienda.
  #============================================================================

  # Nombres lindos para mostrar los rubros en el panel (opcional).
  # Si un rubro no está acá, se muestra con su nombre tal cual.
  NOMBRES_RUBRO = {
    :ores         => "Minerales",
    :gemas        => "Gemas",
    :peces        => "Peces",
    :restos_agua  => "Restos de agua",
  }

  #============================================================================
  # FICHAS DE MERCADERES
  #   :nombre              nombre en la interfaz
  #   :rubros              rubros que COMPRA ([] = no compra nada)
  #   :gold_base           capital normal de referencia
  #   :multiplicador       factor de pago (0.8 = paga 80%)
  #   :min_rep / :max_rep  rango aleatorio de oro al reponer
  #   :dias_espera         días de reposición (por defecto 3)
  #   :tope_excedente_pct  tope de carga extra sobre gold_base (0.50 = 50%)
  #   :min_excedente_bono  carga mínima para activar la ruleta de suerte
  #   :vende               lo que VENDE: [:item/:arma/:armadura, ID, precio, stock, repone]
  #   :stock_dias          cada cuántos días repone el stock agotado
  #                        (el precio es opcional; sin precio usa el de la base)
  #
  #   OJO: los IDs de :vende son DE EJEMPLO. Cambialos por los de tu base.
  #============================================================================
  CONFIG = {
    1 => {  # Minero de la Mina: Pico, Agua, Aceite de farol
      :nombre => "Minero de la Mina",
      :rubros => [:ores, :gemas],
      :gold_base => 1000, :multiplicador => 0.8,
      :min_rep => 700, :max_rep => 1500, :dias_espera => 3,
      :tope_excedente_pct => 0.50, :min_excedente_bono => 300,
      :stock_dias => 5,
      :vende => [ [:item, 1, nil, 10, 5], [:item, 2, nil, 10, 5], [:item, 78, nil, 6, 3] ],
      # EJEMPLO (cambiá los IDs): cada 7 días trae 1 de estos, y dura 2 días.
      # Una vez por mes trae un objeto especial durante 3 días.
      :rotativo => [
        { :cada_dias => 7, :duracion => 2, :modo => :azar,
          :items => [ [:item, 78, nil, 2], [:item, 10, nil, 2] ] },
        { :cada_dias => 1 * DIAS_POR_MES, :duracion => 3, :modo => :todos,
          :items => [ [:item, 11, 800, 1] ] },
      ],
    },
    2 => {  # Pescador del Muelle: Caña, Carnada, Agua
      :nombre => "Pescador del Muelle",
      :rubros => [:peces, :restos_agua],
      :gold_base => 800, :multiplicador => 0.85,
      :min_rep => 560, :max_rep => 1200, :dias_espera => 3,
      :tope_excedente_pct => 0.50, :min_excedente_bono => 250,
      :stock_dias => 5,
      :vende => [ [:item, 4, nil, 5, 2], [:item, 5, nil, 20, 10], [:item, 2, nil, 10, 5] ],
    },
    3 => {  # Mercader de Ciudad: Mapas, Reliquias, Suministros
      :nombre => "Mercader de Ciudad",
      :rubros => [:ores, :peces],
      :gold_base => 2500, :multiplicador => 1.5,
      :min_rep => 1750, :max_rep => 3750, :dias_espera => 3,
      :tope_excedente_pct => 0.50, :min_excedente_bono => 750,
      :stock_dias => 1 * DIAS_POR_MES,
      :vende => [ [:item, 6, nil, 3], [:item, 7, nil, 2], [:item, 8, nil, 10, 5] ],
    },
    4 => {  # Vendedor de Suministros: no compra recursos
      :nombre => "Vendedor de Suministros",
      :rubros => [],
      :gold_base => 0, :multiplicador => 0.0,
      :min_rep => 0, :max_rep => 0, :dias_espera => 3,
      :tope_excedente_pct => 0.0, :min_excedente_bono => 0,
      :stock_dias => 3,
      :vende => [ [:item, 1, nil, 15, 5], [:item, 2, nil, 15, 5], [:item, 50, nil, 5, 5] ],
    },
  }

  TIPOS_BIEN = { :item => 0, :arma => 1, :armadura => 2 }

  #============================================================================
  # Utilidades
  #============================================================================
  @cache_rubros = {}

  # Día actual del reloj del juego (módulo 17).
  def self.dia_actual
    $game_system.respond_to?(:dias_totales) ? $game_system.dias_totales.to_i : 0
  end

  # Lee las etiquetas <rubro: x> de un ítem y devuelve un array de símbolos.
  def self.rubros_de(item)
    return [] unless item
    clave = [item.class, item.id]
    @cache_rubros[clave] ||= begin
      lista = []
      item.note.scan(/<rubro:\s*([^>]+)>/i) do |g|
        g[0].split(",").each do |r|
          r = r.strip.downcase.gsub(/\s+/, "_")
          lista << r.to_sym unless r.empty?
        end
      end
      lista
    end
  end

  #============================================================================
  # Mercader: estado persistente (se guarda en $game_system)
  # Los datos de la ficha se leen SIEMPRE de CONFIG, así que si cambiás la
  # configuración no hace falta empezar una partida nueva.
  #============================================================================
  class Mercader
    attr_reader   :id
    attr_accessor :gold_actual, :caja_ventas, :en_reposicion, :dia_inicio_rep,
                  :excedente_acumulado, :estado_animo

    def initialize(id)
      @id = id
      @gold_actual         = gold_base
      @caja_ventas         = 0      # lo que el jugador gastó comprándole
      @en_reposicion       = false
      @dia_inicio_rep      = 0
      @excedente_acumulado = 0
      @estado_animo        = :normal  # :normal, :cargado, :asaltado
    end

    # --- Ficha (leída de CONFIG) ---
    def cfg;                 CONFIG[@id] || {};                       end
    def nombre;              cfg[:nombre] || "Mercader #{@id}";       end
    def gold_base;           cfg[:gold_base] || 0;                    end
    def min_rep;             cfg[:min_rep] || gold_base;              end
    def max_rep;             [cfg[:max_rep] || gold_base, min_rep].max; end
    def rubros_aceptados;    cfg[:rubros] || [];                      end
    def multiplicador_precio; cfg[:multiplicador] || 1.0;             end
    def dias_espera;         cfg[:dias_espera] || 3;                  end
    def tope_excedente_pct;  cfg[:tope_excedente_pct] || 0.5;         end
    def min_excedente_bono;  cfg[:min_excedente_bono] || 300;         end
    def tope_excedente;      (gold_base * tope_excedente_pct).to_i;   end

    # Bolsas llenas: ya no acepta más carga extra.
    def lleno?
      tope_excedente > 0 && @excedente_acumulado >= tope_excedente
    end

    # Porcentaje de liquidez respecto a su base (0.0 a 1.0+).
    def liquidez
      gold_base > 0 ? @gold_actual.to_f / gold_base : 0.0
    end

    def dias_restantes
      [dias_espera - (Mercaderes.dia_actual - @dia_inicio_rep), 0].max
    end

    # Texto con los rubros que compra.
    def nombres_rubros
      return "ninguno" if rubros_aceptados.empty?
      rubros_aceptados.map { |r|
        NOMBRES_RUBRO[r] || r.to_s.tr("_", " ").capitalize
      }.join(", ")
    end

    # Lista de bienes a la venta HOY. Cada bien:
    #   [tipo, id, flag_precio, precio, clave_stock, stock_maximo, repone]
    def bienes
      lista = []
      (cfg[:vende] || []).each do |e|
        lista << armar_bien(e, "f:#{e[0]}:#{e[1]}")
      end
      bienes_rotativos.each do |e, pref|
        tipo = TIPOS_BIEN[e[0]] || e[0]
        # Evita repetir un objeto que ya vende de forma fija.
        next if lista.any? { |b| b[0] == tipo && b[1] == e[1] }
        lista << armar_bien(e, "#{pref}:#{e[0]}:#{e[1]}")
      end
      lista
    end

    def armar_bien(e, clave)
      tipo = TIPOS_BIEN[e[0]] || e[0]
      flag, precio = e[2] ? [1, e[2]] : [0, 0]
      [tipo, e[1], flag, precio, clave, e[3], e[4]]
    end

    # Objetos temporales que hoy están disponibles (según :rotativo).
    # Devuelve pares [entrada, prefijo_de_clave]; el prefijo incluye el período,
    # así el stock se renueva cada vez que el objeto vuelve a aparecer.
    def bienes_rotativos
      hoy   = Mercaderes.dia_actual
      extra = []
      (cfg[:rotativo] || []).each_with_index do |r, i|
        cada  = [r[:cada_dias] || 1, 1].max
        dur   = [r[:duracion] || 1, 1].max
        dia   = hoy - (r[:desfase] || 0)
        items = r[:items] || []
        next if dia < 0 || items.empty?
        next unless (dia % cada) < dur
        periodo = dia / cada
        pref = "r:#{i}:#{periodo}"
        case r[:modo]
        when :azar
          semilla = @id * 10007 + i * 101 + periodo
          extra << [items[Random.new(semilla).rand(items.size)], pref]
        when :secuencia
          extra << [items[periodo % items.size], pref]
        else
          items.each { |it| extra << [it, pref] }
        end
      end
      extra
    end

    #------------------------------------------------------------------------
    # STOCK LIMITADO
    #------------------------------------------------------------------------
    def stock_dias
      [cfg[:stock_dias] || STOCK_DIAS_DEFECTO, 1].max
    end

    # (las partidas viejas no tienen estos datos: se crean al usarlos)
    def stock_hash
      @stock ||= {}
    end

    # Unidades disponibles de un bien (nil = ilimitado). Arranca lleno.
    def stock_de(clave, maximo)
      return nil if maximo.nil?
      stock_hash[clave] = maximo unless stock_hash.has_key?(clave)
      [stock_hash[clave], maximo].min
    end

    def restar_stock(clave, cant)
      return unless stock_hash.has_key?(clave)
      stock_hash[clave] = [stock_hash[clave] - cant, 0].max
    end

    # Días que faltan para la próxima reposición de stock.
    def dias_para_stock
      return 0 if @stock_ultimo_dia.nil?
      [stock_dias - (Mercaderes.dia_actual - @stock_ultimo_dia), 0].max
    end

    # Repone el stock según los días transcurridos (se llama al abrir la tienda).
    def reponer_stock
      hoy = Mercaderes.dia_actual
      if @stock_ultimo_dia.nil? || @stock_ultimo_dia > hoy
        @stock_ultimo_dia = hoy
      end
      # Limpia el stock de rotativos que ya no están disponibles.
      activos = bienes_rotativos.map { |e, pref| "#{pref}:#{e[0]}:#{e[1]}" }
      stock_hash.delete_if { |k, _v| k[0, 2] == "r:" && !activos.include?(k) }
      ciclos = (hoy - @stock_ultimo_dia) / stock_dias
      return if ciclos < 1
      (cfg[:vende] || []).each do |e|
        maximo = e[3]
        next if maximo.nil?
        clave  = "f:#{e[0]}:#{e[1]}"
        actual = stock_hash.has_key?(clave) ? stock_hash[clave] : maximo
        nuevo  = e[4] ? actual + e[4] * ciclos : maximo
        stock_hash[clave] = [nuevo, maximo].min
      end
      @stock_ultimo_dia += ciclos * stock_dias
    end

    # Precio que paga por UNA unidad del ítem.
    def precio_venta(item)
      return 0 unless item && item.price > 0
      p = (item.price * FACTOR_BASE_VENTA * multiplicador_precio).to_i
      p = 1 if p < 1 && multiplicador_precio > 0
      p
    end

    # Devuelve nil si acepta el ítem, o el texto del motivo si lo rechaza.
    def motivo_rechazo(item)
      return "Este objeto no tiene valor de venta." if item.nil? || item.price <= 0
      return "No compro recursos." if rubros_aceptados.empty?
      if (Mercaderes.rubros_de(item) & rubros_aceptados).empty?
        return "No me interesa eso. Solo compro: #{nombres_rubros}."
      end
      return "Bolsas llenas, volvé cuando venda lo que tengo." if lleno?
      nil
    end

    def acepta?(item)
      motivo_rechazo(item).nil?
    end

    # ¿Le interesa este ítem por su rubro? (aunque hoy tenga las bolsas llenas)
    # Es lo que decide qué se MUESTRA en la lista de venta.
    def interesa?(item)
      return false if item.nil? || item.price <= 0
      return false if rubros_aceptados.empty?
      !(Mercaderes.rubros_de(item) & rubros_aceptados).empty?
    end

    #------------------------------------------------------------------------
    # FASE A: actualización por tiempo (se ejecuta al hablar con el NPC)
    #------------------------------------------------------------------------
    def actualizar_por_tiempo
      reponer_stock
      return unless @en_reposicion
      hoy = Mercaderes.dia_actual
      return if (hoy - @dia_inicio_rep) < dias_espera

      if @excedente_acumulado < min_excedente_bono
        # Sin carga pesada: chance de asalto base.
        if rand(100) < ASALTO_BASE
          asaltar(hoy, false)
        else
          # (Ruby 1.9.2 no acepta rand con rango: se calcula a mano)
          @gold_actual   = min_rep + rand(max_rep - min_rep + 1)
          @en_reposicion = false
          @estado_animo  = :normal
        end
      else
        # Ruleta de carga pesada.
        if rand(100) < ASALTO_CARGADO
          asaltar(hoy, true)
        else
          pct   = BONO_MIN + rand(BONO_MAX - BONO_MIN + 1)
          bono  = (@excedente_acumulado * pct / 100.0).to_i
          @gold_actual         = max_rep + bono
          @excedente_acumulado = 0
          @en_reposicion       = false
          @estado_animo        = :normal
        end
      end
    end

    # Asalto: pierde todo el oro y reinicia la espera.
    def asaltar(hoy, pierde_excedente)
      @gold_actual         = 0
      @excedente_acumulado = 0 if pierde_excedente
      @estado_animo        = :asaltado
      @dia_inicio_rep      = hoy
    end

    #------------------------------------------------------------------------
    # Venta del jugador: paga hasta gold_actual, el resto va a excedente.
    # Devuelve el oro que realmente se le paga al jugador.
    #------------------------------------------------------------------------
    def registrar_venta(total)
      pago  = [total, @gold_actual].min
      resto = total - pago
      @gold_actual -= pago
      if resto > 0
        @excedente_acumulado += resto
        @estado_animo = :cargado
      end
      if !@en_reposicion && gold_base > 0 &&
         @gold_actual <= gold_base * UMBRAL_REPOSICION
        @en_reposicion  = true
        @dia_inicio_rep = Mercaderes.dia_actual
      end
      pago
    end
  end

end


#==============================================================================
# Game_System: acá vive el estado persistente de los mercaderes
#==============================================================================
class Game_System
  # Devuelve el mercader (lo crea la primera vez). nil si el ID no existe.
  def mercader(id)
    @mercaderes ||= {}
    return @mercaderes[id] if @mercaderes[id]
    return nil unless Mercaderes::CONFIG[id]
    @mercaderes[id] = Mercaderes::Mercader.new(id)
  end
end

#==============================================================================
# Game_Interpreter: comando para usar en "Llamar Script"
#==============================================================================
class Game_Interpreter
  def abrir_mercader(id)
    return if $game_party.in_battle
    m = $game_system.mercader(id)
    if m.nil?
      msgbox("abrir_mercader: no existe el mercader ID #{id}. " +
             "Revisá CONFIG en MODULO_MERCADERES.")
      return
    end
    m.actualizar_por_tiempo
    SceneManager.call(Scene_TiendaMercader)
    SceneManager.scene.prepare(id)
  end
end

#==============================================================================
# Interfaz de la tienda (usa el fondo, colores y ventanas de MODULO_INVENTARIO)
#==============================================================================
module Mercaderes

  # Oro con la unidad de moneda del juego ("1200 $", etc.).
  def self.mon(n)
    "#{n} #{Vocab.currency_unit}"
  end

  module Tienda
    C_ERROR = Color.new(230, 100, 90)

    # Paneles (640x480). Cabecera, lista, detalle y controles son los mismos
    # que en el inventario.
    P_CAB   = Inventario::P_CAB
    P_CMD   = [14,  70, 176, 120]   # Comprar / Vender / Salir
    P_MERC  = [14, 194, 176, 242]   # estado del mercader
    P_LISTA = Inventario::P_LISTA
    P_DET   = Inventario::P_DET
    P_CTRL  = Inventario::P_CTRL

    # Fondo gótico idéntico al del inventario, con los paneles de la tienda.
    def self.fondo
      f = Inventario::Fondo
      w = Graphics.width
      h = Graphics.height
      bmp = Bitmap.new(w, h)
      bmp.gradient_fill_rect(0, 0, w, h, Inventario::C_FONDO_1,
                             Inventario::C_FONDO_2, true)
      0.step(w, 32) { |x| bmp.fill_rect(x, 0, 1, h, Inventario::C_TRAMA) }
      f.borde(bmp, 0, 0, w, h, Inventario::C_HIERRO_OSC, 2)
      f.borde(bmp, 2, 2, w - 4, h - 4, Inventario::C_HIERRO, 2)
      f.borde(bmp, 4, 4, w - 8, h - 8, Inventario::C_HIERRO_CLARO, 1)
      f.borde(bmp, 5, 5, w - 10, h - 10, Inventario::C_HIERRO_OSC, 1)
      f.borde(bmp, 6, 6, w - 12, h - 12, Inventario::C_ORO, 1)
      f.borde(bmp, 7, 7, w - 14, h - 14, Inventario::C_ORO_OSC, 1)
      [P_CAB, P_CMD, P_MERC, P_LISTA, P_DET, P_CTRL].each do |x, y, pw, ph|
        f.panel(bmp, x, y, pw, ph)
      end
      [[11, 11], [w - 12, 11], [11, h - 12], [w - 12, h - 12]].each do |cx, cy|
        f.remache(bmp, cx, cy, 3)
      end
      bmp
    end
  end

end

# Textos de la barra de controles de la tienda.
Inventario::TEXTO_CONTROLES[:tienda_cmd]   =
  "Flechas Mover   Z/Der Elegir   X Salir"
Inventario::TEXTO_CONTROLES[:tienda_lista] =
  "Flechas Mover   Z Elegir   X/Izq Atrás"
Inventario::TEXTO_CONTROLES[:tienda_cant]  =
  "Izq/Der +-1   Arriba/Abajo +-10   Z Confirmar   X Cancelar"

#==============================================================================
# Window_TiendaCabecera: nombre del mercader, tu oro y subtítulo
#==============================================================================
class Window_TiendaCabecera < Window_Base
  include Inventario::Ventana
  attr_accessor :titulo, :subtitulo

  def initialize(x, y, w, h)
    @titulo = ""
    @subtitulo = ""
    super(x, y, w, h)
    inv_base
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
    draw_text(8, 0, cw - 170, 24, @titulo)
    contents.font.bold = false
    change_color(Inventario::C_ORO)
    draw_currency_value($game_party.gold, Vocab.currency_unit, 0, 0, cw - 8)
    inv_fuente(18)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text(8, 24, cw - 16, 24, @subtitulo)
  end
end

#==============================================================================
# Window_TiendaComandos: Comprar / Vender / Salir (solo los que corresponden)
#==============================================================================
class Window_TiendaComandos < Window_Selectable
  include Inventario::Ventana

  def initialize(x, y, w, h)
    @cmds = []
    super(x, y, w, h)
    inv_base
  end

  def set_cmds(cmds)
    @cmds = cmds
    refresh
  end

  def item_max
    @cmds.size
  end

  def item_height
    32
  end

  def simbolo
    return nil if index < 0
    c = @cmds[index]
    c ? c[:sym] : nil
  end

  def refresh
    create_contents
    inv_fuente(22)
    draw_all_items
  end

  def draw_item(i)
    c = @cmds[i]
    return unless c
    r = item_rect_for_text(i)
    change_color(Inventario::C_TEXTO)
    draw_text(r.x + 6, r.y + 4, r.width - 6, 24, c[:nombre])
  end
end

#==============================================================================
# Window_TiendaLista: lo que vende / lo que le podés vender (con scroll)
#   Fila: { :item, :precio, :n, :ok, :motivo }
#==============================================================================
class Window_TiendaLista < Window_Selectable
  include Inventario::Ventana
  attr_reader :modo

  def initialize(x, y, w, h)
    @filas = []
    @modo  = :buy
    @vacio = ""
    super(x, y, w, h)
    inv_base
  end

  def item_max
    @filas.size
  end

  def vacia?
    @filas.empty?
  end

  def fila
    return nil if index < 0
    @filas[index]
  end

  def item
    f = fila
    f ? f[:item] : nil
  end

  # Carga las filas. Con conservar = true mantiene la selección (mismo ítem o
  # posición más cercana); si no, la deja sin selección.
  def set_filas(filas, modo, vacio, mantener = nil, conservar = false)
    pos_vieja = index
    @filas = filas
    @modo  = modo
    @vacio = vacio
    refresh
    if conservar && !@filas.empty?
      idx = nil
      idx = @filas.index { |f| f[:item].equal?(mantener) } if mantener
      idx ||= [[pos_vieja, 0].max, @filas.size - 1].min
      select(idx)
    else
      self.top_row = 0 unless @filas.empty?
      select(-1)
    end
  end

  def refresh
    create_contents
    inv_fuente(22)
    draw_all_items
    if @filas.empty?
      change_color(Inventario::C_TEXTO_SUAVE)
      draw_text(0, 84, contents_width, 24, @vacio, 1)
    else
      self.top_row = top_row
    end
  end

  def draw_item(i)
    f = @filas[i]
    return unless f
    r  = item_rect_for_text(i)
    it = f[:item]
    ok = f[:ok]
    draw_icon(it.icon_index, r.x + 4, r.y, ok)
    change_color(Inventario::C_TEXTO, ok)
    draw_text(r.x + 32, r.y, r.width - 32 - 176, 24, it.name)
    if @modo == :buy
      # Comprar: muestra el stock si es limitado.
      if f[:stock]
        contents.font.size = 18
        if f[:stock] > 0
          change_color(Inventario::C_TEXTO_SUAVE, ok)
          draw_text(r.x + r.width - 178, r.y, 82, 24, "Stock #{f[:stock]}", 2)
        else
          change_color(Mercaderes::Tienda::C_ERROR, ok)
          draw_text(r.x + r.width - 178, r.y, 82, 24, "Agotado", 2)
        end
        contents.font.size = 22
      end
    else
      change_color(Inventario::C_TEXTO_SUAVE, ok)
      draw_text(r.x + r.width - 150, r.y, 54, 24, "x#{f[:n]}", 2)
    end
    change_color(Inventario::C_ORO, ok)
    draw_text(r.x + r.width - 92, r.y, 92, 24, Mercaderes.mon(f[:precio]), 2)
  end

  # Solo se puede elegir lo que está habilitado.
  def process_ok
    f = fila
    if f && f[:ok]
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
    @help_window.set(fila, @modo) if @help_window
  end
end

#==============================================================================
# Window_TiendaDetalle: detalle del objeto elegido
#==============================================================================
class Window_TiendaDetalle < Window_Base
  include Inventario::Ventana
  attr_accessor :hint   # [titulo, texto] cuando no hay objeto elegido

  def initialize(x, y, w, h)
    @fila = nil
    @modo = :buy
    @hint = ["", ""]
    super(x, y, w, h)
    inv_base
    refresh
  end

  def set(fila, modo, forzar = false)
    return if !forzar && @fila.equal?(fila) && @modo == modo
    @fila = fila
    @modo = modo
    refresh
  end

  def refresh
    contents.clear
    inv_fuente(22)
    @fila ? dibujar_objeto : dibujar_hint
  end

  def dibujar_hint
    cw = contents_width
    change_color(Inventario::C_ORO_CLARO)
    draw_text(0, 8, cw, 24, @hint[0], 1)
    inv_fuente(20)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text(0, 44, cw, 24, @hint[1], 1)
  end

  def dibujar_objeto
    cw = contents_width
    it = @fila[:item]
    draw_icon(it.icon_index, 0, 0)
    change_color(Inventario::C_TEXTO)
    draw_text(30, 0, cw - 30 - 110, 24, it.name)
    change_color(Inventario::C_ORO)
    draw_text(0, 0, cw, 24, "Tenés: #{@fila[:n]}", 2)
    inv_fuente(20)
    change_color(Inventario::C_ORO)
    draw_text(0, 24, 70, 24, @modo == :sell ? "Paga" : "Precio")
    change_color(Inventario::C_TEXTO)
    draw_text(66, 24, 120, 24, Mercaderes.mon(@fila[:precio]))
    change_color(Inventario::C_ORO)
    draw_text(190, 24, 44, 24, "Peso")
    change_color(Inventario::C_TEXTO)
    draw_text(232, 24, 56, 24, sprintf("%.1f", Inventario.peso_de(it)))
    if @fila[:stock]
      change_color(Inventario::C_ORO_CLARO)
      draw_text(296, 24, cw - 296, 24, "Stock: #{@fila[:stock]}", 2)
    end
    if @fila[:motivo]
      change_color(Mercaderes::Tienda::C_ERROR)
      draw_text(0, 48, cw, 24, @fila[:motivo])
    else
      change_color(Inventario::C_ORO_CLARO)
      draw_text(0, 48, cw, 24, linea_extra(it))
    end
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
      usos = ["Uso: siempre", "Uso: solo en batalla",
              "Uso: solo en el menú", "Uso: no usable"]
      usos[it.occasion] || ""
    end
  end
end

#==============================================================================
# Window_TiendaMercader: estado del mercader (liquidez, carga, rubros)
#==============================================================================
class Window_TiendaMercader < Window_Base
  include Inventario::Ventana

  def initialize(x, y, w, h, mercader)
    @m = mercader
    super(x, y, w, h)
    inv_base
    refresh
  end

  def refresh
    contents.clear
    m  = @m
    cw = contents_width
    # Estado de ánimo
    inv_fuente(18)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text(0, 0, cw, 22, "Estado")
    col, txt = estado_visual
    change_color(col)
    draw_text(0, 0, cw, 22, txt, 2)
    if m.gold_base > 0
      # Oro de compra + barra de liquidez
      etiqueta("Oro de compra", 26)
      valor(Mercaderes.mon(m.gold_actual), 44)
      c = colores_liquidez(m.liquidez)
      barra(0, 70, cw, 10, m.liquidez, c[0], c[1])
      # Carga extra + barra
      tope = m.tope_excedente
      rate = tope > 0 ? m.excedente_acumulado.to_f / tope : 0.0
      etiqueta("Carga extra", 88)
      valor("#{m.excedente_acumulado}/#{tope}", 106)
      cc = m.lleno? ? [Color.new(200, 50, 40), Color.new(240, 100, 80)] :
                      [Color.new(220, 150, 40), Color.new(250, 210, 90)]
      barra(0, 132, cw, 10, rate, cc[0], cc[1])
      # Aviso de reposición / bolsas llenas
      inv_fuente(18)
      if m.en_reposicion
        d = m.dias_restantes
        t = d > 0 ? "Reponiendo: #{d} #{d == 1 ? 'día' : 'días'}" :
                    "Reponiendo: pronto"
        change_color(Mercaderes::Tienda::C_ERROR)
        draw_text(0, 150, cw, 22, t)
      elsif m.lleno?
        change_color(Inventario::C_ORO_CLARO)
        draw_text(0, 150, cw, 22, "Bolsas llenas")
      end
    else
      inv_fuente(18)
      change_color(Inventario::C_TEXTO_SUAVE)
      draw_text(0, 30, cw, 22, "No compra recursos.")
      draw_text(0, 52, cw, 22, "Solo vende.")
    end
    # Rubros que compra
    etiqueta("Compra", 176)
    inv_fuente(20)
    change_color(Inventario::C_TEXTO)
    txt = m.rubros_aceptados.empty? ? "Nada" : m.nombres_rubros
    draw_text(0, 194, cw, 24, txt)
  end

  def etiqueta(txt, y)
    inv_fuente(18)
    change_color(Inventario::C_ORO)
    draw_text(0, y, contents_width, 22, txt)
  end

  def valor(txt, y)
    inv_fuente(22)
    change_color(Inventario::C_TEXTO)
    draw_text(0, y, contents_width, 24, txt)
  end

  def barra(x, y, ancho, alto, rate, c1, c2)
    contents.fill_rect(x, y, ancho, alto, gauge_back_color)
    relleno = ((ancho - 2) * [[rate, 0.0].max, 1.0].min).to_i
    contents.gradient_fill_rect(x + 1, y + 1, relleno, alto - 2, c1, c2) if relleno > 0
  end

  # Verde > 60%, amarillo 41-60%, rojo <= 40%.
  def colores_liquidez(rate)
    if rate > 0.60
      [Color.new(60, 170, 70), Color.new(120, 230, 120)]
    elsif rate > Mercaderes::UMBRAL_REPOSICION
      [Color.new(200, 170, 40), Color.new(245, 225, 100)]
    else
      [Color.new(190, 50, 40), Color.new(240, 100, 80)]
    end
  end

  def estado_visual
    case @m.estado_animo
    when :cargado  then [Inventario::C_ORO_CLARO,       "Cargado"]
    when :asaltado then [Mercaderes::Tienda::C_ERROR,   "Asaltado"]
    else                [Inventario::C_TEXTO,           "Normal"]
    end
  end
end

#==============================================================================
# Window_TiendaCantidad: cuántas unidades comprar/vender (sobre el detalle)
#==============================================================================
class Window_TiendaCantidad < Window_Selectable
  include Inventario::Ventana
  attr_reader :numero

  def initialize(x, y, w, h)
    @fila = nil
    @numero = 1
    @maximo = 1
    @modo = :buy
    @m = nil
    super(x, y, w, h)
    inv_base
    hide
    deactivate
  end

  def item_max
    1
  end

  def set(fila, maximo, modo, mercader)
    @fila = fila
    @maximo = [maximo, 1].max
    @modo = modo
    @m = mercader
    @numero = 1
    refresh
  end

  def refresh
    create_contents
    inv_fuente(22)
    return unless @fila
    cw = contents_width
    it = @fila[:item]
    precio = @fila[:precio]
    total  = precio * @numero
    draw_icon(it.icon_index, 0, 0)
    change_color(Inventario::C_TEXTO)
    draw_text(30, 0, cw - 30, 24, it.name)
    change_color(Inventario::C_ORO)
    draw_text(0, 24, 100, 24, "Cantidad")
    change_color(Inventario::C_ORO_CLARO)
    draw_text(0, 24, cw, 24, "<  #{@numero}  >", 1)
    inv_fuente(20)
    change_color(Inventario::C_TEXTO_SUAVE)
    draw_text(0, 48, cw, 24, "Precio c/u: " + Mercaderes.mon(precio))
    change_color(Inventario::C_ORO)
    draw_text(0, 72, 70, 24, "Total")
    change_color(Inventario::C_TEXTO)
    draw_text(66, 72, cw - 66, 24, Mercaderes.mon(total))
    # Línea de aviso
    if @modo == :sell && @m && total > @m.gold_actual
      change_color(Mercaderes::Tienda::C_ERROR)
      draw_text(0, 96, cw, 24,
                "Solo pago #{Mercaderes.mon(@m.gold_actual)} ahora; el resto queda como carga extra.")
    elsif @modo == :buy
      change_color(Inventario::C_TEXTO_SUAVE)
      draw_text(0, 96, cw, 24,
                "Te quedarían " + Mercaderes.mon($game_party.gold - total))
    end
  end

  # Izq/Der +-1, Arriba/Abajo +-10 (como la ventana estándar de tienda).
  def process_cursor_move
    return unless open? && active
    cambiar(1)   if Input.repeat?(:RIGHT)
    cambiar(-1)  if Input.repeat?(:LEFT)
    cambiar(10)  if Input.repeat?(:UP)
    cambiar(-10) if Input.repeat?(:DOWN)
  end

  def cambiar(d)
    n = [[@numero + d, @maximo].min, 1].max
    return if n == @numero
    @numero = n
    Sound.play_cursor
    refresh
  end
end

#==============================================================================
# Scene_TiendaMercader: la tienda de cada mercader
#==============================================================================
class Scene_TiendaMercader < Scene_MenuBase
  def prepare(id)
    @id = id
  end

  def start
    super
    @m = $game_system.mercader(@id)
    crear_fondo
    crear_ventanas
    crear_flechas
    armar_comandos
    @cmd.select(0)
    @cmd_prev = 0
    refrescar_lista
    @cmd.activate
    @controles.set(:tienda_cmd)
  end

  def terminate
    super
    [@cab, @cmd, @lista, @detalle, @merc, @cant, @controles].each do |w|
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
    @bg_sprite.bitmap = Mercaderes::Tienda.fondo
    @bg_sprite.z = 100
  end

  def crear_ventanas
    t = Mercaderes::Tienda
    x, y, w, h = t::P_CAB
    @cab = Window_TiendaCabecera.new(x, y, w, h)
    @cab.titulo = @m.nombre
    x, y, w, h = t::P_CMD
    @cmd = Window_TiendaComandos.new(x, y, w, h)
    @cmd.set_handler(:ok,     method(:on_cmd_ok))
    @cmd.set_handler(:cancel, method(:on_cmd_cancel))
    x, y, w, h = t::P_MERC
    @merc = Window_TiendaMercader.new(x, y, w, h, @m)
    x, y, w, h = t::P_DET
    @detalle = Window_TiendaDetalle.new(x, y, w, h)
    @cant = Window_TiendaCantidad.new(x, y, w, h)
    @cant.set_handler(:ok,     method(:on_cant_ok))
    @cant.set_handler(:cancel, method(:on_cant_cancel))
    x, y, w, h = t::P_LISTA
    @lista = Window_TiendaLista.new(x, y, w, h)
    @lista.help_window = @detalle
    @lista.set_handler(:ok,     method(:on_lista_ok))
    @lista.set_handler(:cancel, method(:on_lista_cancel))
    x, y, w, h = t::P_CTRL
    @controles = Window_InvControles.new(x, y, w, h)
  end

  def crear_flechas
    x, y, w, h = Mercaderes::Tienda::P_LISTA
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

  # Solo los comandos que tienen sentido para este mercader.
  def armar_comandos
    cmds = []
    cmds << { :sym => :buy,  :nombre => "Comprar" } unless @m.bienes.empty?
    cmds << { :sym => :sell, :nombre => "Vender" } unless @m.rubros_aceptados.empty?
    cmds << { :sym => :exit, :nombre => "Salir" }
    @cmd.set_cmds(cmds)
  end

  #--------------------------------------------------------------------------
  # Actualización
  #--------------------------------------------------------------------------
  def update
    super
    chequear_comando
    actualizar_flechas
    return if @cant.active
    if @cmd.active
      ir_a_lista if Input.trigger?(:RIGHT)
    elsif @lista.active
      volver_a_comandos if Input.trigger?(:LEFT)
    end
  end

  def actualizar_flechas
    @flecha_arriba.visible = @lista.top_row > 0
    @flecha_abajo.visible  = @lista.bottom_row < @lista.row_max - 1
  end

  # Al mover el cursor de los comandos cambia la lista de la derecha.
  def chequear_comando
    return if @cmd.index == @cmd_prev
    @cmd_prev = @cmd.index
    refrescar_lista
  end

  #--------------------------------------------------------------------------
  # Datos de las listas
  #--------------------------------------------------------------------------
  def modo_actual
    @cmd.simbolo == :sell ? :sell : :buy
  end

  # Lo que vende hoy el mercader (fijo + rotativo).
  def filas_compra
    @m.bienes.map do |tipo, id, flag, precio, clave, maximo, _repone|
      item = case tipo
             when 0 then $data_items[id]
             when 1 then $data_weapons[id]
             else        $data_armors[id]
             end
      next nil unless item
      p = (flag == 1) ? precio : item.price
      n = $game_party.item_number(item)
      stock = @m.stock_de(clave, maximo)
      motivo = nil
      if stock && stock <= 0
        d = @m.dias_para_stock
        if clave[0, 1] == "f"
          motivo = d > 0 ? "Agotado. Repongo en #{d} #{d == 1 ? 'día' : 'días'}." :
                           "Agotado. Repongo pronto."
        else
          motivo = "Agotado."
        end
      elsif p > $game_party.gold
        motivo = "No te alcanza el oro."
      elsif n >= $game_party.max_item_number(item)
        motivo = "Ya llevás el máximo."
      end
      { :item => item, :precio => p, :n => n, :ok => motivo.nil?, :motivo => motivo,
        :stock => stock, :clave => clave }
    end.compact
  end

  # SOLO lo que a este mercader le interesa (por rubro).
  def filas_venta
    items = $game_party.all_items.select { |it| @m.interesa?(it) }
    $game_system.inv_asegurar_orden(items)
    Inventario.ordenar(items).map do |it|
      motivo = @m.motivo_rechazo(it)
      { :item => it, :precio => @m.precio_venta(it),
        :n => $game_party.item_number(it), :ok => motivo.nil?, :motivo => motivo }
    end
  end

  def refrescar_lista(mantener = nil, conservar = false)
    case @cmd.simbolo
    when :buy
      @cab.subtitulo = "Comprar"
      @detalle.hint = ["Comprar", "Esto es lo que tengo a la venta."]
      @lista.set_filas(filas_compra, :buy, "No tengo nada para vender hoy.",
                       mantener, conservar)
    when :sell
      @cab.subtitulo = "Vender"
      @detalle.hint = ["Vender", "Solo compro: #{@m.nombres_rubros}."]
      @lista.set_filas(filas_venta, :sell, "No tenés nada que me interese.",
                       mantener, conservar)
    else
      @cab.subtitulo = "Salir"
      @detalle.hint = ["Salir", "Hasta la próxima."]
      @lista.set_filas([], :buy, "", nil, false)
    end
    @cab.refresh
    @detalle.set(@lista.fila, modo_actual, true)
  end

  #--------------------------------------------------------------------------
  # Foco: comandos <-> lista
  #--------------------------------------------------------------------------
  def on_cmd_ok
    if @cmd.simbolo == :exit
      return_scene
    else
      ir_a_lista
    end
  end

  def on_cmd_cancel
    return_scene
  end

  def ir_a_lista
    if @lista.vacia?
      Sound.play_buzzer
      @cmd.activate
      return
    end
    @cmd.deactivate
    @lista.activate
    @lista.select(0)
    @controles.set(:tienda_lista)
  end

  def volver_a_comandos
    @lista.deactivate
    @lista.select(-1)
    @cmd.activate
    @controles.set(:tienda_cmd)
    @detalle.set(nil, modo_actual, true)
  end

  def on_lista_cancel
    volver_a_comandos
  end

  #--------------------------------------------------------------------------
  # Cantidad
  #--------------------------------------------------------------------------
  def on_lista_ok
    f = @lista.fila
    unless f
      @lista.activate
      return
    end
    @cant.set(f, maximo_para(f), modo_actual, @m)
    @detalle.hide
    @cant.show.activate
    @controles.set(:tienda_cant)
  end

  # Máximo de unidades que se pueden comprar o vender.
  def maximo_para(f)
    it = f[:item]
    precio = f[:precio]
    if modo_actual == :buy
      max = $game_party.max_item_number(it) - $game_party.item_number(it)
      max = [max, $game_party.gold / precio].min if precio > 0
      max = [max, f[:stock]].min if f[:stock]   # no más que el stock
      max
    else
      maximo = $game_party.item_number(it)
      return maximo if precio <= 0
      # No pasa del tope de carga extra del mercader.
      capacidad = @m.gold_actual + [@m.tope_excedente - @m.excedente_acumulado, 0].max
      unidades = (capacidad.to_f / precio).ceil
      [[unidades, 1].max, maximo].min
    end
  end

  def on_cant_ok
    f = @lista.fila
    n = @cant.numero
    if modo_actual == :buy
      comprar(f[:item], n, f[:precio], f[:clave])
    else
      vender(f[:item], n, f[:precio])
    end
    Sound.play_shop
    cerrar_cantidad
    refrescar_lista(f[:item], true)
    @merc.refresh
    volver_a_comandos if @lista.fila.nil?
  end

  def on_cant_cancel
    cerrar_cantidad
  end

  def cerrar_cantidad
    @cant.hide.deactivate
    @detalle.show
    @lista.activate
    @controles.set(:tienda_lista)
  end

  #--------------------------------------------------------------------------
  # Operaciones
  #--------------------------------------------------------------------------
  # Comprar: el gasto va a caja_ventas (no toca el oro de compra del mercader).
  def comprar(item, n, precio, clave)
    $game_party.lose_gold(n * precio)
    $game_party.gain_item(item, n)
    @m.caja_ventas += n * precio
    @m.restar_stock(clave, n)   # baja el stock (si es limitado)
  end

  # Vender: paga hasta gold_actual, el resto pasa a carga extra.
  def vender(item, n, precio)
    pago = @m.registrar_venta(n * precio)
    $game_party.gain_gold(pago)
    $game_party.lose_item(item, n)
  end
end
# VERSIÓN 3.1 | 2026-11-01 | Nubes sueltas con cielo y suelo visibles, sombras en el suelo y patrones que cambian
#==============================================================================
# ■ 19_MODULO_NIEBLAS_Y_NUBES
#------------------------------------------------------------------------------
# Capas de niebla o nubes sobre los mapas, ancladas al mundo, sin imágenes externas
# (aunque podés usar las tuyas). Se ven bien de día y de noche, y se llevan con la
# iluminación del script de luces. Pensado para fantasía oscura.
#
# ETIQUETAS QUE USA ESTE SCRIPT (todas van en la casilla "NOTA" del mapa)
#------------------------------------------------------------------------------
#    [niebla]
#      Para qué sirve: activa la niebla estándar (bruma blanca suave). Aparece unos
#      días sí y otros no (50 por ciento por día, ver [niebla_chance]).
#      Ejemplo: [niebla] en el mapa de un bosque.
#
#    [niebla:estilo]
#      Para qué sirve: elige el estilo de niebla. Estilos:
#        pantano    niebla baja, densa y lúgubre, verdosa
#        espectral  bruma fría azulada y violácea (pueblos, tumbas)
#        nubes      masas de nubes sueltas con cielo entre ellas y sombra en el
#                   suelo (mapa mundi)                              CAMBIÓ en 3.1
#        ceniza     humo gris y sucio (campos de batalla, ruinas)    NUEVO en 3.0
#        carmesi    bruma rojiza y enfermiza (zonas malditas)         NUEVO en 3.0
#        defecto    bruma blanca neutra
#      Ejemplo: [niebla:ceniza] en un campo de batalla quemado.
#
#    [niebla_fija]
#      Para qué sirve: la niebla está SIEMPRE, de día y de noche, sin sorteo.
#      Ejemplo: [niebla_fija] junto con [niebla:espectral] en un pueblo fantasma.
#
#    [niebla_chance: N]
#      Para qué sirve: probabilidad (0 a 100) de que haya niebla cada día.
#      Ejemplo: [niebla_chance: 70] para una zona neblinosa casi siempre.
#
#    [niebla:archivo:opacidad:vel_x:vel_y:mezcla]
#      Para qué sirve: control completo. Todos los datos después del primero son
#      opcionales, pero van en este orden.
#        archivo    un estilo (arriba) o el nombre de tu PNG (Graphics/Parallaxes
#                   o Graphics/Pictures, sin extensión)
#        opacidad   de 0 a 255 (recomendado entre 120 y 160)
#        vel_x/y    velocidad del viento; negativo = al otro lado (0.3 es lento)
#        mezcla     0 = normal (opaca y lúgubre), 1 = aditiva (brillante)
#      Ejemplo: [niebla:pantano:160:0.2:0.0:0] para un pantano casi quieto.
#
#    [niebla_capas:N]                                             NUEVO en 3.0
#      Para qué sirve: cuántas capas superpuestas, de 1 a 3. Más capas dan más
#      profundidad (una lejana y lenta, una media, una cercana y rápida). Cada capa
#      cuesta muy poco, pero 1 es lo más liviano. Si no lo ponés, se usan 2.
#      Ejemplo: [niebla_capas:3] para un páramo con mucha profundidad.
#
#    [niebla_tinte:R,G,B]                                         NUEVO en 3.0
#      Para qué sirve: pinta la niebla de un color propio (cada número de 0 a 255),
#      en lugar del color del estilo. Funciona con los estilos, no con tus PNG.
#      Ejemplo: [niebla_tinte:150,190,140] para una niebla de ciénaga verde pálido.
#
#    [niebla_cobertura:N]                                         NUEVO en 3.1
#      Para qué sirve: cuánto del cielo cubren las nubes, o cuánta niebla hay
#      (aprox. de 10 a 100). En el estilo nubes el valor de siempre es 40: masas
#      sueltas con cielo y suelo visibles entre ellas. Más alto = más cubierto.
#      Ejemplo: [niebla_cobertura:25] para un cielo casi despejado.
#
#    [niebla_semilla:N]                                           NUEVO en 3.1
#      Para qué sirve: fija el patrón. Sin esta etiqueta, la forma de las nubes y
#      la niebla cambia en cada partida y en cada visita al mapa. Con un número,
#      siempre sale el mismo dibujo en ese mapa.
#      Ejemplo: [niebla_semilla:7]
#
# EJEMPLOS PARA PEGAR EN LA NOTA DEL MAPA
#   Pueblo con niebla fija 24/7 (se ve clara de noche):
#     [niebla_fija]
#     [niebla:espectral:140:0.3:-0.1:0]
#   Pantano maldito (bruma baja, espesa y casi quieta, con profundidad):
#     [niebla_fija]
#     [niebla:pantano:160:0.2:0.0:0]
#     [niebla_capas:3]
#   Mapa mundi (nubes sueltas que dejan ver el suelo, algunos días):
#     [niebla:nubes:190:0.8:-0.3:0]
#     [niebla_chance: 60]
#   Mapa mundi con cielo casi despejado:
#     [niebla:nubes:190:0.8:-0.3:0]
#     [niebla_cobertura:25]
#
# QUÉ CAMBIÓ EN 3.1 (nubes del mapa mundi)
#  - Las nubes ya no son una cortina pareja: son masas separadas con cielo entre
#    ellas, y el suelo se ve. Controlás cuánto cubren con [niebla_cobertura:N].
#  - Sombras de las nubes sobre el suelo (SOMBRAS_NUBES), que se mueven distinto
#    que las nubes y dan sensación de altura. De noche casi no se ven.
#  - De noche las nubes se oscurecen mucho en vez de brillar; el mapa se ve con la
#    luz del día o de la noche.
#  - El patrón cambia: cada partida usa semillas distintas, cada visita al mapa
#    elige entre CONJUNTOS_TEXTURA dibujos y arranca en otra posición.
#  - Recomendado para nubes: opacidad 190 (más alta que antes) porque ahora cubren menos.
#
# QUÉ CAMBIÓ EN 3.0
#  - Antes la textura se repetía en ondas parejas y salía en cuadraditos. Ahora se
#    arma con cientos de bolas suaves agrupadas en bancos de niebla, con huecos y
#    bolitas satélite alrededor, así que no hay un patrón que se note.
#  - Capas con parallax: cada una avanza a distinta velocidad y se mueve distinto
#    respecto de la cámara, y eso da profundidad real.
#  - Ráfagas (el viento sube y baja) y respiración (la opacidad late despacio).
#  - Las nubes tienen volumen: una sombra azulada debajo de cada masa.
#  - Rendimiento: las texturas se fabrican UNA vez, antes de abrir el mapa; después
#    cada capa es solo un Plane que se desplaza (casi sin costo por cuadro).
#  - En un mapa oscuro de cueva, la niebla se tiñe sola para no verse brillante.
#==============================================================================

module NieblaConfig
  OPACIDAD_BASE         = 135         # Opacidad equilibrada
  VEL_X_BASE            = 0.40        # Viento suave
  VEL_Y_BASE            = -0.10
  BLEND_TYPE            = 0           # 0: Normal
  Z_LAYER               = 160         # Por encima de la oscuridad para verse de noche

  CHANCE_DIARIA_DEFECTO = 50          # Porcentaje de días con niebla si no es fija
  VELOCIDAD_TRANSICION  = 2           # Suavidad del fade in y fade out

  SWITCH_FORZAR_NIEBLA   = 0
  SWITCH_PROHIBIR_NIEBLA = 0

  #--------------------------------------------------------------------------
  # NUEVO EN 3.0
  #--------------------------------------------------------------------------
  CAPAS_DEFECTO  = 2                  # capas si el mapa no usa [niebla_capas:N]
  CAPAS_MAXIMAS  = 3
  TAMANO_TEXTURA = 512                # lado de la textura que se repite

  # Cada capa: variante de la textura, factor de opacidad, factor de velocidad,
  # parallax (1.0 = pegada al mundo; menos = lejana; más = cercana) y desfase
  CAPAS = [
    { :variante => 0, :opacidad => 0.65, :velocidad => 0.55, :parallax => 0.92, :desfase => 0 },
    { :variante => 1, :opacidad => 1.00, :velocidad => 1.00, :parallax => 1.00, :desfase => 140 },
    { :variante => 2, :opacidad => 0.55, :velocidad => 1.40, :parallax => 1.12, :desfase => 320 }
  ]

  RAFAGAS     = 0.35                  # cuánto sube y baja el viento (0 = constante)
  RESPIRACION = 0.10                  # cuánto late la opacidad (0 = fija)

  # Tinte de la niebla de noche y en mapas oscuros: color y fuerza máxima
  TINTE_NOCHE     = [15, 25, 45]
  TINTE_NOCHE_MAX = 110

  #--------------------------------------------------------------------------
  # NUEVO EN 3.1
  #--------------------------------------------------------------------------
  # Cuántos dibujos distintos hay para cada capa; al abrir el mapa se elige uno
  CONJUNTOS_TEXTURA = 2
  # Un número fija TODOS los patrones del juego (siempre iguales). nil = cambian.
  SEMILLA_FIJA      = nil

  # Sombras de las nubes sobre el suelo
  SOMBRAS_NUBES         = true
  OPACIDAD_SOMBRA       = 62          # 0 a 255
  SOMBRA_COLOR          = [6, 10, 22]
  DESPLAZAMIENTO_SOMBRA = [38, 56]    # cuánto cae la sombra a la derecha y abajo

  # Las nubes de noche se oscurecen mucho más que la niebla
  TINTE_NOCHE_NUBES     = [8, 14, 32]
  TINTE_NOCHE_NUBES_MAX = 205

  # Capas del estilo nubes: lejana (chica y tenue), cercana (grande, con sombra) y media
  CAPAS_NUBES = [
    { :variante => 0, :opacidad => 0.50, :velocidad => 0.55, :parallax => 0.86, :desfase => 0 },
    { :variante => 1, :opacidad => 1.00, :velocidad => 1.00, :parallax => 0.94, :desfase => 140 },
    { :variante => 2, :opacidad => 0.45, :velocidad => 1.35, :parallax => 1.02, :desfase => 320 }
  ]
end

#==============================================================================
# ■ Sistema y Calendario de Clima
#==============================================================================
module NieblaClima
  def self.inicializar
    $game_system.niebla_activo = sortear_clima if $game_system.niebla_activo.nil?
  end

  def self.sortear_clima(chance = NieblaConfig::CHANCE_DIARIA_DEFECTO)
    rand(100) < chance
  end

  def self.hay_niebla_hoy?(mapa_chance = nil, es_fija = false)
    return true if es_fija
    if NieblaConfig::SWITCH_PROHIBIR_NIEBLA > 0 && $game_switches[NieblaConfig::SWITCH_PROHIBIR_NIEBLA]
      return false
    end
    if NieblaConfig::SWITCH_FORZAR_NIEBLA > 0 && $game_switches[NieblaConfig::SWITCH_FORZAR_NIEBLA]
      return true
    end

    inicializar

    hora = $game_system.hora_actual rescue 12
    min  = $game_system.minuto_actual rescue 0
    if hora == 0 && min == 0 && !$game_system.clima_sorteado_hoy
      prob = mapa_chance || NieblaConfig::CHANCE_DIARIA_DEFECTO
      $game_system.niebla_activo = sortear_clima(prob)
      $game_system.clima_sorteado_hoy = true
    elsif hora != 0
      $game_system.clima_sorteado_hoy = false
    end

    $game_system.niebla_activo
  end

  def self.forzar_clima(activar)
    $game_system.niebla_activo = activar
  end
end

class Game_System
  attr_accessor :niebla_activo
  attr_accessor :clima_sorteado_hoy
end

#==============================================================================
# ■ Generador procedural de niebla y nubes
#   Niebla: cientos de bolas suaves agrupadas en bancos, con huecos y bolitas
#   satélite. Nubes: masas sueltas armadas con pocas bolas grandes, con sombra
#   azulada abajo, y mucho cielo libre entre ellas. Los bordes se repiten, así
#   que encaja sin costuras. Cada textura se fabrica una sola vez.
#==============================================================================
module NieblaProcedural
  BOLA = 128

  # color/claro/oscuro: colores de las bolas. bolas: cantidad. tam: ancho mínimo y
  # máximo. aspecto: alto sobre ancho (más bajo = más alargada). opac: opacidad de
  # cada bola. dispersion: cuánto se esparcen los bancos. hebras: vetas largas y
  # tenues. curva: dureza del borde de la bola (más alto = más suave). satelites:
  # bolitas alrededor de cada bola. cobertura: 100 = la cantidad de siempre.
  ESTILOS = {
    :defecto   => { :color => [225, 230, 240], :claro => [242, 245, 252], :oscuro => [186, 194, 212],
                    :bolas => 110, :tam => [180, 380], :aspecto => [0.20, 0.40], :opac => [24, 60],
                    :dispersion => 140, :hebras => 0, :curva => 2.0, :satelites => 2 },
    :pantano   => { :color => [188, 206, 182], :claro => [214, 226, 206], :oscuro => [128, 150, 126],
                    :bolas => 140, :tam => [200, 420], :aspecto => [0.18, 0.34], :opac => [24, 58],
                    :dispersion => 130, :hebras => 0, :curva => 2.0, :satelites => 2 },
    :espectral => { :color => [190, 208, 246], :claro => [226, 234, 255], :oscuro => [138, 150, 212],
                    :bolas => 115, :tam => [170, 380], :aspecto => [0.22, 0.42], :opac => [22, 54],
                    :dispersion => 140, :hebras => 10, :curva => 2.0, :satelites => 2 },
    :ceniza    => { :color => [168, 162, 156], :claro => [204, 198, 190], :oscuro => [104, 100, 98],
                    :bolas => 130, :tam => [190, 400], :aspecto => [0.20, 0.38], :opac => [24, 58],
                    :dispersion => 130, :hebras => 0, :curva => 2.0, :satelites => 2 },
    :carmesi   => { :color => [188, 96, 98], :claro => [222, 140, 140], :oscuro => [112, 52, 60],
                    :bolas => 115, :tam => [190, 400], :aspecto => [0.20, 0.38], :opac => [22, 52],
                    :dispersion => 135, :hebras => 0, :curva => 2.0, :satelites => 2 },
    # Nubes: cantidad = cobertura dividido "cada" (mínimo 1) masas por textura. radio:
    # tamaño de cada masa. bolas: cuántas bolas forman una masa.
    :nubes     => { :modo => :nubes, :cobertura => 40,
                    :color => [240, 244, 255], :claro => [255, 255, 255], :oscuro => [160, 172, 202],
                    :opac => [150, 235], :curva => 1.15,
                    :cercana => { :radio => [95, 165], :bolas => [5, 9], :cada => 10.0 },
                    :lejana  => { :radio => [60, 105], :bolas => [4, 7], :cada => 8.0 },
                    :media   => { :radio => [75, 130], :bolas => [4, 8], :cada => 13.0 } }
  }

  @cache_bolas = {}
  @cache_texturas = {}

  def self.estilo?(nombre)
    ESTILOS.key?(nombre.to_s.downcase.to_sym)
  end

  # Semilla de la sesión: distinta en cada partida (salvo que SEMILLA_FIJA tenga número)
  def self.semilla_base
    @semilla_base ||= (NieblaConfig::SEMILLA_FIJA || (Time.now.to_i + rand(1_000_000)))
  end

  # Bola suave de un color: círculos concéntricos, cada vez más opacos hacia el centro
  def self.obtener_bola(rgb, curva)
    clave = [rgb, curva]
    return @cache_bolas[clave] if @cache_bolas[clave] && !@cache_bolas[clave].disposed?
    rad = BOLA / 2
    bmp = Bitmap.new(BOLA, BOLA)
    rad.downto(1) do |k|
      t = k.to_f / rad
      alfa = (((1.0 - t * t) ** curva) * 255).to_i
      next if alfa <= 0
      c = Color.new(rgb[0], rgb[1], rgb[2], alfa)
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
    @cache_bolas[clave] = bmp
    bmp
  end

  # Pega una bola en la textura, repitiéndola del otro lado si cruza el borde
  def self.dibujar_bola(bmp, bola, cx, cy, w, h, opac)
    ancho = bmp.width
    alto  = bmp.height
    w = [w.round, 2].max
    h = [h.round, 2].max
    op = [[opac.round, 1].max, 255].min
    [-ancho, 0, ancho].each do |dx|
      x = (cx - w / 2.0 + dx).round
      next if x >= ancho || x + w <= 0
      [-alto, 0, alto].each do |dy|
        y = (cy - h / 2.0 + dy).round
        next if y >= alto || y + h <= 0
        bmp.stretch_blt(Rect.new(x, y, w, h), bola, bola.rect, op)
      end
    end
  end

  # Si hay [niebla_tinte:R,G,B], los tres colores salen de ese
  def self.colores_de(est, tinte)
    return { :color => est[:color], :claro => est[:claro], :oscuro => est[:oscuro] } unless tinte
    {
      :color  => tinte,
      :claro  => tinte.map { |c| (c + (255 - c) * 0.45).to_i },
      :oscuro => tinte.map { |c| (c * 0.62).to_i }
    }
  end

  # variante: 0, 1, 2 (+3 por cada conjunto). cobertura y semilla pueden ser nil.
  def self.obtener_textura(tipo = :defecto, variante = 0, tinte = nil, cobertura = nil, semilla = nil)
    tipo = tipo.to_s.downcase.to_sym
    tipo = :defecto unless ESTILOS.key?(tipo)
    cobertura ||= (ESTILOS[tipo][:cobertura] || 100)
    clave = [tipo, variante, tinte, cobertura, semilla]
    return @cache_texturas[clave] if @cache_texturas[clave] && !@cache_texturas[clave].disposed?
    @cache_texturas[clave] = generar(tipo, variante, tinte, cobertura, semilla)
  end

  def self.generar(tipo, variante, tinte, cobertura, semilla)
    est = ESTILOS[tipo]
    tam = NieblaConfig::TAMANO_TEXTURA
    bmp = Bitmap.new(tam, tam)
    base = semilla || semilla_base
    rng = Random.new(base + variante * 7919 + tipo.to_s.sum)

    colores = colores_de(est, tinte)
    bolas = {
      :color  => obtener_bola(colores[:color],  est[:curva]),
      :claro  => obtener_bola(colores[:claro],  est[:curva]),
      :oscuro => obtener_bola(colores[:oscuro], est[:curva])
    }

    if est[:modo] == :nubes
      generar_nubes(bmp, est, bolas, rng, tam, variante % 3, cobertura)
    else
      generar_niebla(bmp, est, bolas, rng, tam, cobertura)
    end
    bmp
  end

  def self.generar_niebla(bmp, est, bolas, rng, tam, cobertura)
    cantidad = [(est[:bolas] * cobertura / 100.0).round, 8].max

    # Centros de los bancos de niebla: ahí se amontonan las bolas y entre ellos
    # quedan huecos
    centros = []
    (5 + rng.rand(5)).times { centros.push([rng.rand * tam, rng.rand * tam]) }

    cantidad.times do
      if rng.rand < 0.75
        c = centros[rng.rand(centros.size)]
        px = c[0] + (rng.rand + rng.rand - 1.0) * est[:dispersion]
        py = c[1] + (rng.rand + rng.rand - 1.0) * est[:dispersion] * 0.38
      else
        px = rng.rand * tam
        py = rng.rand * tam
      end
      px %= tam
      py %= tam

      w = est[:tam][0] + rng.rand * (est[:tam][1] - est[:tam][0])
      h = w * (est[:aspecto][0] + rng.rand * (est[:aspecto][1] - est[:aspecto][0]))
      opac = est[:opac][0] + rng.rand * (est[:opac][1] - est[:opac][0])
      sorteo = rng.rand
      bola = sorteo < 0.30 ? bolas[:claro] : (sorteo < 0.80 ? bolas[:color] : bolas[:oscuro])
      dibujar_bola(bmp, bola, px, py, w, h, opac)

      # bolitas satélite: rompen la forma redonda
      est[:satelites].times do
        sw = w * (0.28 + rng.rand * 0.25)
        sh = sw * (0.35 + rng.rand * 0.30)
        sx = px + (rng.rand - 0.5) * w * 0.8
        sy = py + (rng.rand - 0.5) * h * 1.6
        dibujar_bola(bmp, bola, sx % tam, sy % tam, sw, sh, opac * 0.8)
      end
    end

    # vetas largas y tenues
    est[:hebras].times do
      px = rng.rand * tam
      py = rng.rand * tam
      w = 260 + rng.rand * 200
      h = 22 + rng.rand * 30
      dibujar_bola(bmp, bolas[:claro], px, py, w, h, 18 + rng.rand * 18)
    end
  end

  # Nubes: cada una es un grupo de bolas apretadas; entre nubes queda el cielo libre
  def self.generar_nubes(bmp, est, bolas, rng, tam, tipo_capa, cobertura)
    cfg = (tipo_capa == 0) ? est[:lejana] : (tipo_capa == 1 ? est[:cercana] : est[:media])
    cantidad = [(cobertura / cfg[:cada]).round, 1].max
    cantidad.times do
      cx = rng.rand * tam
      cy = rng.rand * tam
      escala = cfg[:radio][0] + rng.rand * (cfg[:radio][1] - cfg[:radio][0])
      n = cfg[:bolas][0] + rng.rand(cfg[:bolas][1] - cfg[:bolas][0] + 1)
      masas = []
      n.times do
        ang = rng.rand * 2.0 * Math::PI
        dist = (rng.rand ** 0.7) * escala
        w = escala * (0.55 + rng.rand * 0.65)
        h = w * (0.55 + rng.rand * 0.30)
        opac = est[:opac][0] + rng.rand * (est[:opac][1] - est[:opac][0])
        masas.push([(cx + Math.cos(ang) * dist) % tam,
                    (cy + Math.sin(ang) * dist * 0.45) % tam, w, h, opac, rng.rand])
      end
      # primero todas las sombras bajas azuladas, después todas las masas claras
      masas.each do |m|
        dibujar_bola(bmp, bolas[:oscuro], m[0], m[1] + m[3] * 0.18, m[2] * 1.05, m[3] * 1.05, m[4] * 0.60)
      end
      masas.each do |m|
        bola = m[5] < 0.55 ? bolas[:claro] : bolas[:color]
        dibujar_bola(bmp, bola, m[0], m[1], m[2], m[3], m[4])
      end
    end
  end
end

#==============================================================================
# ■ Game_Map (Lectura de Notas)
#==============================================================================
class Game_Map
  attr_accessor :datos_niebla

  alias niebla30_setup setup
  def setup(map_id)
    niebla30_setup(map_id)
    cargar_datos_niebla
  end

  def cargar_datos_niebla
    @datos_niebla = nil
    nota = ""
    nota += @map.note.to_s if @map && @map.note
    nota += " " + $data_map.note.to_s if $data_map && $data_map.note
    nota = nota.gsub(/\r\n|\r|\n/, " ")

    es_fija = (nota =~ /\[niebla_fija\]/i ? true : false)
    chance = es_fija ? 100 : NieblaConfig::CHANCE_DIARIA_DEFECTO
    chance = $1.to_i if nota =~ /\[niebla_chance:\s*(\d+)\]/i

    capas = NieblaConfig::CAPAS_DEFECTO
    capas = $1.to_i if nota =~ /\[niebla_capas:\s*(\d+)\]/i

    cobertura = nil
    cobertura = [[$1.to_i, 5].max, 100].min if nota =~ /\[niebla_cobertura:\s*(\d+)\]/i

    semilla = nil
    semilla = $1.to_i if nota =~ /\[niebla_semilla:\s*(\d+)\]/i

    tinte = nil
    if nota =~ /\[niebla_tinte:\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\]/i
      tinte = [[$1.to_i, 255].min, [$2.to_i, 255].min, [$3.to_i, 255].min]
    end

    if nota =~ /\[niebla:\s*([^:\]]+)(?::(\d+))?(?::([+-]?\d+(?:\.\d+)?))?(?::([+-]?\d+(?:\.\d+)?))?(?::(\d+))?\]/i
      archivo  = $1.strip
      opacidad = $2 ? $2.to_i : NieblaConfig::OPACIDAD_BASE
      vel_x    = $3 ? $3.to_f : NieblaConfig::VEL_X_BASE
      vel_y    = $4 ? $4.to_f : NieblaConfig::VEL_Y_BASE
      mezcla   = $5 ? $5.to_i : NieblaConfig::BLEND_TYPE
      @datos_niebla = { :archivo => archivo, :opacidad => opacidad,
                        :vel_x => vel_x, :vel_y => vel_y, :mezcla => mezcla,
                        :chance => chance, :fija => es_fija,
                        :capas => capas, :tinte => tinte,
                        :cobertura => cobertura, :semilla => semilla }
    elsif nota =~ /\[niebla\]/i
      @datos_niebla = { :archivo => "defecto",
                        :opacidad => NieblaConfig::OPACIDAD_BASE,
                        :vel_x => NieblaConfig::VEL_X_BASE,
                        :vel_y => NieblaConfig::VEL_Y_BASE,
                        :mezcla => NieblaConfig::BLEND_TYPE,
                        :chance => chance, :fija => es_fija,
                        :capas => capas, :tinte => tinte,
                        :cobertura => cobertura, :semilla => semilla }
    end
  end
end

#==============================================================================
# ■ Spriteset_Map (capas de niebla sobre la noche)
#==============================================================================
class Spriteset_Map
  alias niebla30_create_parallax create_parallax
  def create_parallax
    niebla30_create_parallax
    crear_plano_niebla
  end

  alias niebla30_update update
  def update
    niebla30_update
    actualizar_plano_niebla
  end

  alias niebla30_dispose dispose
  def dispose
    eliminar_plano_niebla
    niebla30_dispose
  end

  def crear_plano_niebla
    # Viewport propio a Z:160 para no ser aplastado por el filtro de noche (Z:150)
    @fog_viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @fog_viewport.z = NieblaConfig::Z_LAYER
    @fog_capas = []
    @fog_sombra = nil
    @fog_capa_nube = nil
    @fog_current_opacity = 0.0
    @fog_loaded_key = nil

    # Si el mapa tiene niebla, se fabrican las texturas YA (antes de la transición)
    datos = $game_map ? $game_map.datos_niebla : nil
    if datos
      construir_capas_niebla(datos)
      @fog_loaded_key = clave_niebla(datos)
    end
  end

  def clave_niebla(datos)
    [datos[:archivo], datos[:capas], datos[:tinte], datos[:cobertura], datos[:semilla]]
  end

  def es_nube?(datos)
    datos[:archivo].to_s.downcase == "nubes"
  end

  def destruir_capas_niebla
    if @fog_capas
      @fog_capas.each do |capa|
        capa[:plano].bitmap = nil
        capa[:plano].dispose
      end
    end
    @fog_capas = []
    if @fog_sombra
      @fog_sombra.bitmap = nil
      @fog_sombra.dispose
      @fog_sombra = nil
    end
    @fog_capa_nube = nil
  end

  def eliminar_plano_niebla
    destruir_capas_niebla
    if @fog_viewport
      @fog_viewport.dispose
      @fog_viewport = nil
    end
  end

  def construir_capas_niebla(datos)
    destruir_capas_niebla
    nubes = es_nube?(datos)
    tabla = nubes ? NieblaConfig::CAPAS_NUBES : NieblaConfig::CAPAS
    n = [[datos[:capas].to_i, 1].max, NieblaConfig::CAPAS_MAXIMAS].min
    indices = (n == 1) ? [1] : (n == 2 ? [0, 1] : [0, 1, 2])

    # Cada visita al mapa elige uno de los dibujos y arranca en otra posición
    # (con [niebla_semilla:N] siempre sale el mismo)
    fijo = !datos[:semilla].nil?
    conjunto = fijo ? 0 : rand(NieblaConfig::CONJUNTOS_TEXTURA)

    indices.each_with_index do |idx, orden|
      cfg = tabla[idx]
      plano = Plane.new(@fog_viewport)
      plano.z = orden + 1
      plano.opacity = 0
      plano.bitmap = bitmap_niebla(datos, cfg[:variante] + 3 * conjunto)
      capa = { :plano => plano, :cfg => cfg, :semilla => 3.7 * (orden + 1),
               :x => (fijo ? 0.0 : rand * NieblaConfig::TAMANO_TEXTURA),
               :y => (fijo ? 0.0 : rand * NieblaConfig::TAMANO_TEXTURA),
               :alfa_aplicada => nil }
      @fog_capas.push(capa)
      @fog_capa_nube = capa if nubes && cfg[:variante] == 1
    end

    crear_sombra_nubes if nubes && NieblaConfig::SOMBRAS_NUBES && @fog_capa_nube
  end

  # La sombra usa la misma textura de la nube cercana, pintada de oscuro, y va pegada
  # al suelo (la nube se mueve algo distinto: eso da altura)
  def crear_sombra_nubes
    plano = Plane.new(@fog_viewport)
    plano.z = 0
    plano.bitmap = @fog_capa_nube[:plano].bitmap
    plano.opacity = 0
    c = NieblaConfig::SOMBRA_COLOR
    plano.color.set(c[0], c[1], c[2], 255)
    @fog_sombra = plano
  end

  def bitmap_niebla(datos, variante)
    nombre = datos[:archivo]
    if NieblaProcedural.estilo?(nombre)
      return NieblaProcedural.obtener_textura(nombre, variante, datos[:tinte],
                                              datos[:cobertura], datos[:semilla])
    end

    begin
      return Cache.parallax(nombre)
    rescue
    end
    begin
      return Cache.picture(nombre)
    rescue
    end

    NieblaProcedural.obtener_textura(:defecto, variante, datos[:tinte],
                                     datos[:cobertura], datos[:semilla])
  end

  def oscuridad_del_mapa
    return 0 unless $game_map && $game_map.respond_to?(:oscuridad_fija)
    $game_map.oscuridad_fija.to_i
  end

  # De 0 (día) a 1 (noche cerrada o cueva)
  def nivel_noche_niebla
    return 1.0 if oscuridad_del_mapa > 0
    return 0.0 unless defined?(LightingConfig) && $game_system
    r, g, b = LightingConfig.obtener_ambiente($game_system.hora_actual, $game_system.minuto_actual)
    [(r + g + b) / 285.0, 1.0].min
  end

  # Fuerza del tinte frío: de noche según la hora, y en cuevas según la oscuridad.
  # Las nubes se oscurecen bastante más que la niebla.
  def alfa_tinte_niebla(nubes)
    fija = oscuridad_del_mapa
    return [(fija * 0.4).to_i, NieblaConfig::TINTE_NOCHE_MAX].min if fija > 0
    return 0 unless defined?(LightingConfig) && $game_system
    r, g, b = LightingConfig.obtener_ambiente($game_system.hora_actual, $game_system.minuto_actual)
    if nubes
      [(r * 1.6).to_i, NieblaConfig::TINTE_NOCHE_NUBES_MAX].min
    else
      [(r * 0.45).to_i, NieblaConfig::TINTE_NOCHE_MAX].min
    end
  end

  def ocultar_niebla
    @fog_capas.each { |capa| capa[:plano].visible = false }
    @fog_sombra.visible = false if @fog_sombra
  end

  def actualizar_plano_niebla
    return unless @fog_viewport
    datos = $game_map ? $game_map.datos_niebla : nil

    if datos.nil?
      ocultar_niebla
      return
    end

    # Comprueba si hoy debe haber niebla
    activa = NieblaClima.hay_niebla_hoy?(datos[:chance], datos[:fija])
    opacidad_objetivo = activa ? datos[:opacidad].to_f : 0.0

    # Transición de opacidad fluida
    if @fog_current_opacity < opacidad_objetivo
      @fog_current_opacity = [@fog_current_opacity + NieblaConfig::VELOCIDAD_TRANSICION, opacidad_objetivo].min
    elsif @fog_current_opacity > opacidad_objetivo
      @fog_current_opacity = [@fog_current_opacity - NieblaConfig::VELOCIDAD_TRANSICION, opacidad_objetivo].max
    end

    if @fog_current_opacity <= 0
      ocultar_niebla
      return
    end

    # Si cambió el estilo, las capas, el tinte o la cobertura, se arman de nuevo
    clave = clave_niebla(datos)
    if @fog_loaded_key != clave
      @fog_loaded_key = clave
      construir_capas_niebla(datos)
    end

    t = Graphics.frame_count / 60.0
    cam_x = ($game_map.display_x * 32).to_i
    cam_y = ($game_map.display_y * 32).to_i
    nubes = es_nube?(datos)
    alfa = alfa_tinte_niebla(nubes)
    color_tinte = nubes ? NieblaConfig::TINTE_NOCHE_NUBES : NieblaConfig::TINTE_NOCHE

    @fog_capas.each do |capa|
      cfg = capa[:cfg]
      plano = capa[:plano]
      plano.visible = true

      # Viento con ráfagas: avanza más y menos rápido sin cortes
      rafaga = 1.0 + NieblaConfig::RAFAGAS * Math.sin(t * 0.37 + capa[:semilla])
      capa[:x] += datos[:vel_x] * cfg[:velocidad] * rafaga
      capa[:y] += datos[:vel_y] * cfg[:velocidad] * rafaga

      # Anclada al mundo, con parallax propio de cada capa
      plano.ox = (cam_x * cfg[:parallax] + capa[:x] + cfg[:desfase]).to_i
      plano.oy = (cam_y * cfg[:parallax] + capa[:y] + cfg[:desfase] * 0.4).to_i

      # La opacidad late despacio
      resp = 1.0 + NieblaConfig::RESPIRACION * Math.sin(t * 0.5 + capa[:semilla] * 1.7)
      plano.opacity = [[(@fog_current_opacity * cfg[:opacidad] * resp).to_i, 0].max, 255].min
      plano.blend_type = datos[:mezcla]

      # Tinte nocturno: solo se toca cuando cambia
      if capa[:alfa_aplicada] != alfa
        capa[:alfa_aplicada] = alfa
        plano.color.set(color_tinte[0], color_tinte[1], color_tinte[2], alfa)
      end
    end

    actualizar_sombra_nubes(datos, cam_x, cam_y)
  end

  # La sombra sigue a la nube cercana, pero pegada al suelo, y se apaga de noche
  def actualizar_sombra_nubes(datos, cam_x, cam_y)
    return unless @fog_sombra && @fog_capa_nube
    nube = @fog_capa_nube
    fraccion = datos[:opacidad] > 0 ? @fog_current_opacity / datos[:opacidad].to_f : 0.0
    op = NieblaConfig::OPACIDAD_SOMBRA * (1.0 - nivel_noche_niebla) * fraccion
    if op < 1
      @fog_sombra.visible = false
      return
    end
    dx, dy = NieblaConfig::DESPLAZAMIENTO_SOMBRA
    @fog_sombra.visible = true
    @fog_sombra.ox = (cam_x + nube[:x] + nube[:cfg][:desfase] - dx).to_i
    @fog_sombra.oy = (cam_y + nube[:y] + nube[:cfg][:desfase] * 0.4 - dy).to_i
    @fog_sombra.opacity = [op.to_i, 255].min
    @fog_sombra.blend_type = 0
  end
end

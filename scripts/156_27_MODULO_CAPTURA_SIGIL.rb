# VERSIÓN 1.0 | 2026-10-19 | Captura como ritual de Sigil: cadenas, sello rúnico y criatura que no se encoge
#==============================================================================
# ■ 27 - MODULO_CAPTURA_SIGIL
#------------------------------------------------------------------------------
# Rehace la puesta en escena de la captura según el concepto de Sigil: no es una
# bola que atrapa, es un CONTRATO FORZADO. El inquisidor estampa un Sigil en la
# carne de la criatura. La criatura NO se encoge ni se mete en nada: conserva
# su forma física todo el tiempo.
#
#   1. Un círculo rúnico se enciende bajo la criatura y sube un pilar de luz.
#   2. Cuatro cadenas la sujetan desde los bordes de la pantalla.
#   3. El Sigil aparece sobre su cuerpo y late una vez por cada sacudida.
#      En el golpe que falla, el Sigil se sobrecarga en rojo.
#   4. ÉXITO: el Sigil se graba en oro, la criatura se oscurece y, intacta, es
#      arrastrada como sombra hacia tu lado mientras las cadenas se vuelven
#      chispas.
#      FALLO: las cadenas se rompen y los eslabones salen disparados; el Sigil
#      estalla en esquirlas y la criatura queda libre y furiosa.
#
# Las probabilidades, los mensajes y las etiquetas de las cápsulas NO cambian
# (siguen en el módulo 12).
#
# SONIDOS PROPIOS (opcional)
#   Pon archivos en  Audio/SE/Captura/  con estos nombres: inicio, cadenas,
#   pulso, fallo, exito, exito2  (.ogg, .wav o .mp3). Si no existen se usan los
#   sonidos por defecto de SONIDOS (abajo). La carpeta se cambia en CARPETA_SE.
#
# ETIQUETAS: este módulo no usa etiquetas (las de las cápsulas están en el 12).
# NECESITA: 12 CAPTURA, 15 CLIMAS (texturas de luz) y 17 VISUAL_BATTLER (posición
#           de tu monstruo, hacia donde se lleva a la criatura).
# ORDEN EN EL EDITOR: debajo del 26.
#==============================================================================

module CapturaSigilConfig
  ACTIVO     = true               # false = vuelve a la animación anterior
  CARPETA_SE = "Captura/"         # Dentro de Audio/SE/ (vacío = sin sonidos propios)

  # Sonidos por defecto: [archivo, volumen, tono]
  SONIDOS = {
    :inicio  => ["Darkness3", 90, 65],   # se enciende el círculo
    :cadenas => ["Key", 90, 70],         # las cadenas se cierran
    :pulso   => ["Absorb2", 85, 60],     # cada latido del Sigil
    :fallo   => ["Collapse3", 90, 85],   # el Sigil se rompe
    :exito   => ["Darkness2", 90, 50],   # el Sigil se graba
    :exito2  => ["Raise3", 70, 50]       # eco del contrato
  }

  COLOR_SIGILO = [170, 90, 240]   # violeta del círculo y del pilar
  COLOR_ORO    = [245, 200, 70]  # el contrato grabado
  COLOR_FALLO  = [240, 50, 50]
end

module CapturaVisual
  class << self
    alias captura_clasica_ejecutar ejecutar
  end

  #--------------------------------------------------------------------------
  # Entrada: usa el ritual nuevo si se puede, si no la animación anterior
  #--------------------------------------------------------------------------
  def self.ejecutar(enemigo, sacudidas_exitosas, capturado)
    ritual = CapturaSigilConfig::ACTIVO && defined?(Sigil_FXGen) && SceneManager.scene_is?(Scene_Battle)
    return captura_clasica_ejecutar(enemigo, sacudidas_exitosas, capturado) unless ritual
    escena = SceneManager.scene
    return unless escena.respond_to?(:spriteset_capture_target)
    objetivo = escena.spriteset_capture_target(enemigo)
    return unless objetivo
    ejecutar_sigil(escena, objetivo, sacudidas_exitosas, capturado)
  end

  def self.sonar(clave)
    carpeta = CapturaSigilConfig::CARPETA_SE
    unless carpeta.empty?
      begin
        RPG::SE.new("#{carpeta}#{clave}", 90, 100).play
        return
      rescue
      end
    end
    cfg = CapturaSigilConfig::SONIDOS[clave]
    (RPG::SE.new(cfg[0], cfg[1], cfg[2]).play rescue nil) if cfg
  end

  # Eslabón de cadena (metal oscuro con brillo arriba)
  def self.eslabon
    @eslabon ||= begin
      bmp = Bitmap.new(16, 9)
      16.times do |x|
        9.times do |y|
          dx = (x + 0.5 - 8.0) / 8.0
          dy = (y + 0.5 - 4.5) / 4.5
          d  = dx * dx + dy * dy
          next if d >= 1.0 || d < 0.30
          c = (60 + 110 * (0.55 + 0.45 * (1.0 - dy))).to_i
          bmp.set_pixel(x, y, Color.new(c, c, c + 14, 255))
        end
      end
      bmp
    end
  end

  #--------------------------------------------------------------------------
  # Las cadenas: anclas en los bordes y un punto de agarre sobre el cuerpo
  #--------------------------------------------------------------------------
  CADENAS_N = 13

  # ext: 0..1 cuánto se extendió; apriete: radio del agarre; tem: temblor en píxeles
  def self.colocar_cadenas(cadenas, cx, cy, ext, apriete, tem, opacidad)
    visibles = (CADENAS_N * ext).ceil
    cadenas.each do |ch|
      ex = cx + ch[:dx] * apriete
      ey = cy + ch[:dy] * apriete
      dir = -Math.atan2(ey - ch[:ay], ex - ch[:ax]) * 57.2958
      ch[:eslabones].each_with_index do |sp, j|
        if j >= visibles
          sp.opacity = 0
          next
        end
        s = j.to_f / (CADENAS_N - 1)
        sp.x = ch[:ax] + (ex - ch[:ax]) * s + (tem > 0 ? (rand - 0.5) * tem : 0)
        sp.y = ch[:ay] + (ey - ch[:ay]) * s + Math.sin(Math::PI * s) * 22 * (1.0 - ext * 0.6) +
               (tem > 0 ? (rand - 0.5) * tem : 0)
        sp.angle = dir + (j.odd? ? 90 : 0)
        sp.opacity = opacidad
      end
    end
  end

  #--------------------------------------------------------------------------
  # El ritual completo
  #--------------------------------------------------------------------------
  def self.ejecutar_sigil(escena, obj, sacudidas, capturado)
    alto  = obj.bitmap ? obj.bitmap.height : 90
    ancho = obj.bitmap ? obj.bitmap.width : 90
    x_base = obj.x
    y_base = obj.y
    cx = x_base
    cy = y_base - alto / 2
    suelo = y_base - 4
    esc = [[alto / 150.0, 0.7].max, 1.7].min
    z0 = obj.z
    col = CapturaSigilConfig::COLOR_SIGILO
    oro = CapturaSigilConfig::COLOR_ORO
    rojo = CapturaSigilConfig::COLOR_FALLO

    sprites = []
    bitmaps = []
    nuevo = lambda do |bmp, blend, z|
      s = Sprite.new
      s.bitmap = bmp
      s.ox = bmp.width / 2
      s.oy = bmp.height / 2
      s.blend_type = blend
      s.z = z
      s.opacity = 0
      sprites << s
      s
    end

    bmp_suelo = generar_circulo_runico(200)
    bmp_glifo = generar_circulo_runico(160)
    bitmaps << bmp_suelo << bmp_glifo

    circulo = nuevo.call(bmp_suelo, 1, z0 - 1)
    circulo.x = cx
    circulo.y = suelo
    circulo.zoom_x = 1.15 * esc
    circulo.zoom_y = 0.39 * esc

    pilar = nuevo.call(Sigil_FXGen.haz(48, 256, col), 1, z0 + 2)
    pilar.angle = 180                       # la luz es más fuerte abajo
    pilar.zoom_y = 1.5 * esc
    pilar.x = cx
    pilar.y = suelo - (128 * pilar.zoom_y).to_i

    glifo = nuevo.call(bmp_glifo, 1, z0 + 6)
    glifo.x = cx
    glifo.y = cy

    separacion = ancho * 0.38
    anclas = [[-30, cy - 70, -1.0, -0.15], [Graphics.width + 30, cy - 60, 1.0, -0.15],
              [cx - 190, -30, -0.6, 0.85], [cx + 200, -30, 0.7, 0.8]]
    cadenas = anclas.map do |ax, ay, dx, dy|
      { :ax => ax, :ay => ay, :dx => dx * separacion, :dy => dy * alto * 0.35,
        :eslabones => Array.new(CADENAS_N) { nuevo.call(eslabon, 0, z0 + 4) } }
    end

    f = 0
    avanzar = lambda do
      Graphics.update
      escena.update_basic
      f += 1
    end

    # --- 1. El círculo y el pilar -------------------------------------------
    sonar(:inicio)
    24.times do |i|
      t = (i + 1) / 24.0
      circulo.opacity = (230 * t).to_i
      pilar.opacity   = (190 * t).to_i
      pilar.zoom_x    = (0.6 + 0.8 * t) * esc
      obj.color.set(col[0], col[1], col[2], (60 * t).to_i)
      avanzar.call
    end

    # --- 2. Las cadenas ------------------------------------------------------
    sonar(:cadenas)
    26.times do |i|
      t = (i + 1) / 26.0
      colocar_cadenas(cadenas, cx, cy, t, 1.0 - 0.45 * t, 0, 255)
      glifo.opacity = (110 * t).to_i
      glifo.zoom_x = glifo.zoom_y = 0.9 * esc
      obj.color.set(col[0], col[1], col[2], (60 + 50 * t).to_i)
      avanzar.call
    end

    # --- 3. Los latidos del Sigil ------------------------------------------
    total = capturado ? 4 : [sacudidas + 1, 4].min
    total.times do |i|
      es_fallo = (!capturado && i == sacudidas)
      sonar(:pulso)
      30.times do |k|
        t = k / 29.0
        pulso = Math.sin(Math::PI * t)
        glifo.opacity = (90 + 165 * pulso).to_i
        glifo.zoom_x = glifo.zoom_y = (0.8 + 0.25 * pulso) * esc
        glifo.angle += (es_fallo ? 9 : 3)
        tem = (es_fallo ? 7 : 3) * pulso
        obj.x = x_base + (k.even? ? 1 : -1) * tem
        if es_fallo
          glifo.color.set(rojo[0], rojo[1], rojo[2], (200 * pulso).to_i)
          obj.color.set(rojo[0], rojo[1], rojo[2], (60 + 120 * pulso).to_i)
        else
          obj.color.set(col[0], col[1], col[2], (90 + 60 * pulso).to_i)
        end
        colocar_cadenas(cadenas, cx, cy, 1.0, 0.55 - 0.06 * pulso, tem * 1.5, 255)
        avanzar.call
      end
      obj.x = x_base
      break if es_fallo
      8.times { avanzar.call }
    end

    # --- 4. Desenlace --------------------------------------------------------
    chispas = []
    if capturado
      sonar(:exito)
      sonar(:exito2)
      $game_troop.screen.start_flash(Color.new(oro[0], oro[1], oro[2], 170), 22)
      bmp_chispa = Sigil_FXGen.orbe(6, [255, 235, 170], [255, 150, 40], 1.5)
      26.times do
        s = nuevo.call(bmp_chispa, 1, z0 + 8)
        chispas << { :sp => s, :a => rand * 6.2832, :r => rand * ancho * 0.4, :k => rand }
      end
      px = (VisualBattlerConfig::POS_X rescue Graphics.width * 0.25)
      py = (VisualBattlerConfig::POS_Y rescue Graphics.height * 0.75) - 50
      destino_y = py + alto / 2
      glifo.color.set(oro[0], oro[1], oro[2], 255)
      70.times do |k|
        t = k / 69.0
        obj.color.set(0, 0, 0, (255 * [t * 2.0, 1.0].min).to_i)
        arrastre = [(t - 0.25) / 0.75, 0.0].max
        arrastre = 1.0 - (1.0 - arrastre) ** 2
        obj.x = x_base + (px - x_base) * arrastre
        obj.y = y_base + (destino_y - y_base) * arrastre
        obj.opacity = (255 * (1.0 - [(t - 0.35) / 0.65, 0.0].max)).to_i
        glifo.opacity = (255 * (1.0 - t)).to_i
        glifo.zoom_x = glifo.zoom_y = (1.0 + 0.8 * t) * esc
        glifo.angle += 8
        circulo.opacity = (230 * (1.0 - t)).to_i
        pilar.opacity = (190 * (1.0 - t)).to_i
        colocar_cadenas(cadenas, cx, cy, 1.0, 0.55 - 0.5 * t, 0, (255 * (1.0 - t)).to_i)
        chispas.each do |c|
          p = [t * 1.3 - c[:k] * 0.3, 0.0].max
          p = 1.0 if p > 1.0
          ox = cx + Math.cos(c[:a]) * c[:r]
          oy = cy + Math.sin(c[:a]) * c[:r] * 0.8
          c[:sp].x = ox + (px - ox) * p
          c[:sp].y = oy + (py - oy) * p - Math.sin(Math::PI * p) * 40
          c[:sp].opacity = (255 * Math.sin(Math::PI * p)).to_i
        end
        avanzar.call
      end
      obj.opacity = 0
      obj.visible = false
    else
      sonar(:fallo)
      $game_troop.screen.start_flash(Color.new(rojo[0], rojo[1], rojo[2], 150), 18)
      $game_troop.screen.start_shake(5, 7, 16)
      bmp_esquirla = Sigil_FXGen.orbe(5, [255, 200, 200], [240, 50, 50], 1.4)
      22.times do
        s = nuevo.call(bmp_esquirla, 1, z0 + 8)
        a = rand * 6.2832
        chispas << { :sp => s, :x => cx, :y => cy, :vx => Math.cos(a) * (2 + rand * 5),
                     :vy => Math.sin(a) * (2 + rand * 5) - 2 }
      end
      sueltos = []
      cadenas.each do |ch|
        ch[:eslabones].each do |sp|
          sueltos << { :sp => sp, :vx => (rand - 0.5) * 9, :vy => -2 - rand * 5, :giro => (rand - 0.5) * 30 }
        end
      end
      46.times do |k|
        t = k / 45.0
        obj.color.set(rojo[0], rojo[1], rojo[2], (150 * (1.0 - t)).to_i)
        glifo.opacity = (255 * (1.0 - t * 2.0)).to_i if t < 0.5
        glifo.opacity = 0 if t >= 0.5
        glifo.zoom_x = glifo.zoom_y = (1.0 + 1.6 * t) * esc
        circulo.opacity = (230 * (1.0 - t)).to_i
        pilar.opacity = (190 * (1.0 - t)).to_i
        sueltos.each do |s|
          s[:sp].x += s[:vx]
          s[:sp].y += s[:vy]
          s[:vy] += 0.55
          s[:sp].angle += s[:giro]
          s[:sp].opacity = (255 * (1.0 - t)).to_i
        end
        chispas.each do |c|
          c[:x] += c[:vx]
          c[:y] += c[:vy]
          c[:vy] += 0.25
          c[:sp].x = c[:x]
          c[:sp].y = c[:y]
          c[:sp].opacity = (255 * (1.0 - t)).to_i
        end
        avanzar.call
      end
      obj.color.set(0, 0, 0, 0)
      obj.x = x_base
      obj.y = y_base
    end

    sprites.each { |s| s.dispose }
    bitmaps.each { |b| b.dispose }
  end
end

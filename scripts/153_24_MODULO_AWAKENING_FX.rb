# VERSIÓN 1.1 | 2026-10-21 | Efecto visual y sonoro propio para el Awakening de cada tipo (bloquea las ventanas mientras dura)
#==============================================================================
# ■ 24 - MODULO_AWAKENING_FX
#------------------------------------------------------------------------------
# Cada tipo despierta con su propia puesta en escena, dibujada por código sobre
# el medallón del monstruo (sin imágenes externas):
#
#   Fuego      brasas que suben y ondas de calor      Psíquico  rayos de energía y ondas rosas
#   Tierra     escombros que caen y temblor           Normal    destellos suaves que ascienden
#   Agua       burbujas y ondas de marea              Espectro  almas en espiral y velo verdoso
#   Viento     ráfagas horizontales                   Oscuridad sombras que convergen y penumbra
#   Luz        rayos de luz y chispas que descienden  Vacío     grieta que se contrae y silencio
#
# SONIDOS PROPIOS (opcional)
#   Para usar tus propios sonidos pon archivos en  Audio/SE/Awakening/  con estos
#   nombres: fuego, tierra, agua, viento, luz, oscuridad, vacio, psiquico,
#   normal, espectro   (.ogg, .wav o .mp3). Si el archivo no existe se usa el
#   sonido por defecto de abajo. La carpeta se cambia en CARPETA_SE.
#
# ETIQUETAS: este módulo no usa etiquetas.
# NECESITA: 10 DESPERTAR v3.0 (llama a AwakeningFX.reproducir) y 15 CLIMAS
#           (usa sus texturas de luz, Sigil_FXGen).
# ORDEN EN EL EDITOR: debajo del 23.
#==============================================================================

module AwakeningFXConfig
  ACTIVO     = true
  DURACION   = 80            # Cuadros que dura la animación (60 = 1 segundo)
  CARPETA_SE = "Awakening/"  # Dentro de Audio/SE/ (vacío = sin sonidos propios)

  # Nombre de archivo (sin tildes) para los sonidos propios
  ARCHIVO = { "Fuego" => "fuego", "Tierra" => "tierra", "Agua" => "agua",
              "Viento" => "viento", "Luz" => "luz", "Oscuridad" => "oscuridad",
              "Vacío" => "vacio", "Psíquico" => "psiquico", "Normal" => "normal",
              "Espectro" => "espectro" }

  # :se         sonido por defecto [nombre, volumen, tono]
  # :flash      destello de pantalla [r, g, b, alpha]
  # :tono       tinte de pantalla durante el efecto [r, g, b, gris]
  # :temblor    true = sacude la pantalla
  # :anillos    [modo, color, cantidad]  modo: :expandir, :contraer o :suelo
  # :particulas [movimiento, textura, cantidad]
  #     movimiento: :ascender, :caer, :radial, :converger, :espiral, :horizontal
  #     textura: :brasa, :roca, :burbuja, :viento, :estrella, :oscuro, :vacio,
  #              :psiquico, :suave, :espectro
  # :luz        true = rayos de luz que bajan del cielo
  EFECTOS = {
    "Fuego"     => { :se => ["Fire2", 90, 100], :flash => [255, 130, 50, 170],
                     :anillos => [:expandir, [255, 120, 40], 3],
                     :particulas => [:ascender, :brasa, 48] },
    "Tierra"    => { :se => ["Earth3", 90, 90], :flash => [150, 110, 60, 120], :temblor => true,
                     :anillos => [:suelo, [190, 145, 80], 3],
                     :particulas => [:caer, :roca, 26] },
    "Agua"      => { :se => ["Water2", 90, 100], :flash => [70, 150, 255, 130],
                     :anillos => [:expandir, [90, 180, 255], 4],
                     :particulas => [:ascender, :burbuja, 36] },
    "Viento"    => { :se => ["Wind2", 90, 110], :flash => [120, 255, 170, 110],
                     :anillos => [:expandir, [90, 230, 150], 2],
                     :particulas => [:horizontal, :viento, 30] },
    "Luz"       => { :se => ["Saint2", 90, 110], :flash => [255, 245, 190, 190], :luz => true,
                     :anillos => [:expandir, [255, 230, 140], 2],
                     :particulas => [:caer, :estrella, 28] },
    "Oscuridad" => { :se => ["Darkness1", 90, 70], :flash => [60, 20, 100, 150],
                     :tono => [-60, -60, -20, 60],
                     :anillos => [:contraer, [170, 110, 230], 3],
                     :particulas => [:converger, :oscuro, 44] },
    "Vacío"     => { :se => ["Darkness3", 90, 60], :flash => [20, 0, 40, 190],
                     :tono => [-80, -85, -55, 160],
                     :anillos => [:contraer, [130, 70, 230], 4],
                     :particulas => [:espiral, :vacio, 40] },
    "Psíquico"  => { :se => ["Magic2", 90, 120], :flash => [255, 120, 200, 150],
                     :anillos => [:expandir, [255, 130, 210], 3],
                     :particulas => [:radial, :psiquico, 36] },
    "Normal"    => { :se => ["Recovery", 90, 110], :flash => [240, 240, 250, 110],
                     :anillos => [:expandir, [220, 225, 235], 2],
                     :particulas => [:ascender, :suave, 30] },
    "Espectro"  => { :se => ["Darkness2", 90, 90], :flash => [60, 200, 170, 120],
                     :tono => [-60, -10, 0, 100],
                     :anillos => [:suelo, [60, 210, 175], 3],
                     :particulas => [:espiral, :espectro, 26] }
  }
end

#==============================================================================
# ■ AwakeningFX: la animación
#==============================================================================
module AwakeningFX
  def self.anillo(color)
    @anillos ||= {}
    @anillos[color] ||= begin
      t = 128
      bmp = Bitmap.new(t, t)
      c = t / 2.0
      t.times do |y|
        t.times do |x|
          dx = x + 0.5 - c
          dy = y + 0.5 - c
          q = (Math.sqrt(dx * dx + dy * dy) - 56.0) / 5.0
          a = Math.exp(-(q * q)) * 255
          next if a < 2
          bmp.set_pixel(x, y, Color.new(color[0], color[1], color[2], a.round))
        end
      end
      bmp
    end
  end

  def self.textura(clave)
    g = Sigil_FXGen
    case clave
    when :brasa    then g.orbe(10, [255, 245, 190], [255, 85, 10], 1.5)
    when :roca     then g.hoja([120, 95, 70])
    when :burbuja  then g.orbe(8, [235, 252, 255], [70, 150, 255], 1.2)
    when :viento   then g.estela(72, 3, [205, 235, 255])
    when :estrella then g.estrella(14, [255, 244, 200])
    when :oscuro   then g.orbe(8, [210, 160, 255], [70, 30, 120], 1.2)
    when :vacio    then g.orbe(7, [255, 255, 255], [130, 60, 230], 1.4)
    when :psiquico then g.estrella(12, [255, 205, 240])
    when :suave    then g.orbe(7, [255, 255, 255], [190, 195, 205], 1.4)
    when :espectro then g.orbe(10, [215, 255, 245], [40, 200, 170], 1.5)
    else g.orbe(8, [255, 255, 255], [200, 200, 200], 1.4)
    end
  end

  def self.sonido(tipo, cfg)
    carpeta = AwakeningFXConfig::CARPETA_SE
    archivo = AwakeningFXConfig::ARCHIVO[tipo]
    if !carpeta.empty? && archivo
      begin
        RPG::SE.new("#{carpeta}#{archivo}", 90, 100).play
        return
      rescue
      end
    end
    se = cfg[:se]
    (RPG::SE.new(se[0], se[1], se[2]).play rescue nil) if se
  end

  def self.sprite(bitmap, blend = 1)
    sp = Sprite.new
    sp.bitmap = bitmap
    sp.blend_type = blend
    sp.ox = bitmap.width / 2
    sp.oy = bitmap.height / 2
    sp.z = 450
    sp.opacity = 0
    sp
  end

  # Devuelve true si se mostró la animación (false = usar el efecto simple)
  def self.reproducir(actor, tipo)
    cfg = AwakeningFXConfig::EFECTOS[tipo]
    return false unless AwakeningFXConfig::ACTIVO && cfg && defined?(Sigil_FXGen)
    return false unless SceneManager.scene_is?(Scene_Battle)
    escena = SceneManager.scene
    # Mientras dura la animación ninguna ventana acepta órdenes: así apretar teclas
    # rápido no abre menús ni ventanas encima del efecto.
    activas = escena.instance_variables.map { |v| escena.instance_variable_get(v) }
    activas = activas.select { |w| w.is_a?(Window_Selectable) && w.active }
    activas.each { |w| w.deactivate }
    cx = actor.screen_x
    cy = actor.screen_y - 55

    tono_antes = nil
    if cfg[:tono]
      t = $game_troop.screen.tone
      tono_antes = Tone.new(t.red, t.green, t.blue, t.gray)
      $game_troop.screen.start_tone_change(Tone.new(*cfg[:tono]), 14)
    end
    $game_troop.screen.start_flash(Color.new(*cfg[:flash]), 24) if cfg[:flash]
    $game_troop.screen.start_shake(4, 6, 22) if cfg[:temblor]
    sonido(tipo, cfg)

    elementos = construir(cfg, cx, cy)
    dur = AwakeningFXConfig::DURACION
    dur.times do |f|
      elementos.each { |e| paso(e, f, cx, cy) }
      Graphics.update
      escena.update_basic
    end
    elementos.each { |e| e[:sp].dispose }
    $game_troop.screen.start_tone_change(tono_antes, 20) if tono_antes
    activas.each { |w| w.activate }
    true
  end

  #--------------------------------------------------------------------------
  # Construcción de los elementos
  #--------------------------------------------------------------------------
  def self.construir(cfg, cx, cy)
    els = []
    if cfg[:anillos]
      modo, color, cant = cfg[:anillos]
      cant.times do |i|
        els << { :tipo => :anillo, :modo => modo, :sp => sprite(anillo(color)),
                 :retardo => i * 10, :vida => 38 }
      end
    end
    if cfg[:luz]
      haz = Sigil_FXGen.haz(48, 256, [255, 236, 150])
      5.times do |i|
        sp = sprite(haz)
        sp.oy = 0
        els << { :tipo => :haz, :sp => sp, :dx => (i - 2) * 22, :fase => rand * 6.28,
                 :retardo => i * 4, :vida => 60 }
      end
    end
    if cfg[:particulas]
      mov, tex, cant = cfg[:particulas]
      bmp = textura(tex)
      blend = (tex == :roca) ? 0 : 1
      cant.times do
        sp = sprite(bmp, blend)
        els << { :tipo => :particula, :mov => mov, :sp => sp,
                 :retardo => rand(28), :vida => 30 + rand(22),
                 :a => rand * 6.2832, :v => 0.6 + rand * 1.0, :k => rand,
                 :flip => (rand < 0.5 ? -1 : 1) }
      end
    end
    els
  end

  #--------------------------------------------------------------------------
  # Un cuadro de un elemento
  #--------------------------------------------------------------------------
  def self.paso(e, f, cx, cy)
    sp = e[:sp]
    t = (f - e[:retardo]).to_f / e[:vida]
    if t < 0 || t > 1
      sp.opacity = 0
      return
    end
    env = Math.sin(Math::PI * t)

    case e[:tipo]
    when :anillo
      case e[:modo]
      when :expandir
        z = 0.1 + 2.3 * t
        sp.x = cx; sp.y = cy
        sp.zoom_x = sp.zoom_y = z
        sp.opacity = (255 * (1.0 - t)).to_i
      when :contraer
        z = 2.4 - 2.2 * t
        sp.x = cx; sp.y = cy
        sp.zoom_x = sp.zoom_y = z
        sp.opacity = (255 * env).to_i
      when :suelo
        z = 0.1 + 2.7 * t
        sp.x = cx; sp.y = cy + 55
        sp.zoom_x = z
        sp.zoom_y = z * 0.32
        sp.opacity = (255 * (1.0 - t)).to_i
      end

    when :haz
      sp.x = cx + e[:dx]
      sp.y = cy - 170
      sp.zoom_x = 1.0 + 0.5 * Math.sin(f * 0.2 + e[:fase])
      sp.zoom_y = 1.6
      sp.opacity = (230 * env).to_i

    when :particula
      a = e[:a]
      case e[:mov]
      when :ascender
        sp.x = cx + Math.cos(a) * 34 + Math.sin(f * 0.15 + a) * 6
        sp.y = cy + 50 - t * 120 * e[:v]
        sp.zoom_x = sp.zoom_y = 0.5 + e[:k] * 0.7
      when :caer
        sp.x = cx + Math.cos(a) * 55
        sp.y = cy - 120 + t * 170 * (0.7 + e[:k] * 0.6)
        sp.zoom_x = sp.zoom_y = 0.6 + e[:k] * 0.7
        sp.angle = (f * 6 * e[:flip]) % 360
      when :radial
        r = 14 + t * (90 + e[:k] * 80)
        sp.x = cx + Math.cos(a) * r
        sp.y = cy + Math.sin(a) * r * 0.8
        sp.zoom_x = sp.zoom_y = 0.6 + e[:k] * 0.6
        sp.angle = (a * 57.3 + 45) % 360
      when :converger
        r = 150 * (1.0 - t) ** 1.6 + 8
        sp.x = cx + Math.cos(a) * r
        sp.y = cy + Math.sin(a) * r * 0.8
        sp.zoom_x = sp.zoom_y = 0.5 + e[:k] * 0.7
      when :espiral
        r = 20 + 80 * (0.5 + 0.5 * Math.sin(Math::PI * t * 0.5 + e[:k]))
        ang = a + t * 7.0 * e[:flip]
        sp.x = cx + Math.cos(ang) * r
        sp.y = cy + Math.sin(ang) * r * 0.75
        sp.zoom_x = sp.zoom_y = 0.5 + e[:k] * 0.7
      when :horizontal
        sp.x = cx - 220 + t * 460
        sp.y = cy - 70 + (e[:k] - 0.5) * 150
        sp.zoom_x = 0.6 + e[:k] * 1.2
        sp.zoom_y = 1.0
      end
      sp.opacity = (255 * env).to_i
    end
  end
end

# VERSIÓN 3.4 | 2026-10-18 | Climas: la niebla con altura propia cubre toda la pantalla (640x480)
#==============================================================================
# ■ MODULO_CLIMAS
#------------------------------------------------------------------------------
# GUÍA DE ETIQUETAS Y NOTAS DISPONIBLES:
# 
# 1. EN HABILIDADES (Database -> Skills -> Notas):
#    [invoca_clima:nombre] -> Invoca un clima en combate (5 turnos).
#      * Opciones: ceniza, abismo, inquisitorial, eclipse, yermo,
#                  diluvio, vendaval, vacio, calma, espectral
#
# 2. EN MAPAS (Editor de Mapas -> Propiedades -> Nota):
#    [clima:nombre] -> Clima persistente en exploración y batalla.
#      * Ejemplo: [clima:abismo]
#
# 3. FONDOS PERSONALIZADOS (Graphics/Pictures/):
#    Coloca imágenes PNG de fondo para cada clima:
#      - clima_ceniza.png
#      - clima_abismo.png
#      - clima_inquisitorial.png
#      - clima_eclipse.png
#      - clima_yermo.png
#      - clima_diluvio.png / clima_vendaval.png / clima_vacio.png
#      - clima_calma.png / clima_espectral.png
#      (Son OPCIONALES: sin imagen, los efectos se dibujan sobre el fondo del escenario.)
#
# 4. AJUSTES VISUALES (más abajo, en WeatherConfig):
#    FX_INTENSIDAD  -> fuerza de los efectos (1.0 normal, 1.5 más fuertes, 0.6 suaves)
#    FX_DENSIDAD    -> cantidad de partículas (1.0 normal, 2.0 doble, 0.5 mitad)
#    FX_DESTELLOS   -> true/false: relámpagos del Abismo y del Diluvio
#    FX_TRUENOS     -> true/false: sonido de trueno en el Diluvio
#    FX_CUERPOS_EN_MAPA -> true/false: dibujar el eclipse / la grieta del Vacío en el mapa
#    FX_ECLIPSE_POS / FX_VACIO_POS -> dónde se dibujan en combate (fracción de pantalla)
#
# 5. OPCIONES EXTRA POR CLIMA (dentro de CLIMAS):
#    :mods_extra => { "Tipo" => 0.85 }  -> modifica el daño de otros tipos
#    :mod_param  => lambda { |battler, id, valor| ... }  -> cambia estadísticas (id 6 = VEL)
#    :mod_xparam => lambda { |battler, id, valor| ... }  -> acierto (0) / esquiva (1) ...
#    :mod_tasa   => lambda { |user, target, item, tasa| ... } -> ventajas de tipo
#    :ia_valor   => lambda { |battler| 0.05 }  -> cuánto favorece (+) o perjudica (-)
#                   el clima a ese monstruo POR TURNO, como fracción de sus PV.
#                   Lo usa la IA para decidir si le conviene invocarlo.
#
# 6. IA ENEMIGA Y CLIMAS (más abajo, en WeatherConfig: IA_*)
#    La IA solo invoca un clima si: (a) la ventaja sobre el rival es clara
#    (IA_UMBRAL), (b) a ella no la perjudica, (c) mejora el clima actual
#    (IA_MEJORA_MIN), (d) pasaron IA_ENFRIAMIENTO turnos desde el último cambio
#    y (e) el clima actual no es el del mapa.
#==============================================================================

class Game_Map
  def note
    @map ? @map.note.to_s : ""
  end
end

module WeatherConfig
  DURACION_DEFAULT = 5

  # --- AJUSTES VISUALES (v3.x) ---
  FX_INTENSIDAD      = 1.0          # 0.0 = sin efectos | 1.0 normal | 1.5 fuertes
  FX_DENSIDAD        = 1.0          # cantidad de partículas (0.5 mitad, 2.0 doble)
  FX_DESTELLOS       = true         # relámpagos del Abismo y del Diluvio
  FX_TRUENOS         = true         # sonido de trueno durante el Diluvio
  FX_ECLIPSE_VISIBLE = true         # dibuja el eclipse en el cielo (solo combate)
  FX_CUERPOS_EN_MAPA = false        # true = eclipse / grieta del Vacío también en el mapa
  FX_ECLIPSE_POS     = [0.5, 0.17]  # posición del eclipse en combate (fracción de pantalla)
  FX_VACIO_POS       = [0.5, 0.20]  # posición de la grieta del Vacío en combate

  # --- IA Y EFECTOS (v3.3) ---
  IA_USAR_CLIMAS     = true   # false = la IA nunca invoca climas
  IA_UMBRAL          = 0.18   # ventaja mínima sobre el rival para invocar un clima
  IA_MEJORA_MIN      = 0.08   # cuánto debe mejorar respecto al clima actual
  IA_ENFRIAMIENTO    = 3      # turnos mínimos entre cambios de clima
  IA_HORIZONTE       = 4      # turnos que se tienen en cuenta en los efectos por turno
  EFECTOS_A_RESERVAS = false  # true = los efectos por turno también golpean a los de reserva

  CLIMAS = {
    :ceniza => {
      :nombre        => "Precipitación de Ceniza",
      :tipo_boost    => "Fuego",
      :boost_rate    => 1.30,
      :tipo_debil    => "Agua",
      :debil_rate    => 0.75,
      :resumen       => "[↑ Fuego +30% | ↓ Agua -25%]",
      :fx_mode       => :ceniza,
      :ia_valor      => lambda { |b| (b.monster_types.include?("Fuego") || b.monster_types.include?("Tierra")) ? 0.0 : -0.06 },
      :bg_file       => "clima_ceniza",
      :tono_pantalla => Tone.new(45, -15, -35, 45),
      :se_invocacion => RPG::SE.new("Fire", 80, 80),
      :efecto_turno  => lambda { |battler|
        if battler.alive? && !battler.monster_types.include?("Fuego") && !battler.monster_types.include?("Tierra")
          daño = [ (battler.mhp * 0.06).round, 1 ].max
          battler.hp -= daño
          if SceneManager.scene_is?(Scene_Battle)
            log = SceneManager.scene.instance_variable_get(:@log_window)
            log.add_text("¡Ceniza quema a #{battler.name} (-#{daño} PV)!") if log
          end
        end
      }
    },

    :abismo => {
      :nombre        => "Nebulosa del Abismo",
      :tipo_boost    => "Oscuridad",
      :boost_rate    => 1.30,
      :tipo_debil    => "Luz",
      :debil_rate    => 0.40,
      :resumen       => "[↑ Oscuridad +30% | ↓ Luz -60%]",
      :fx_mode       => :abismo,
      :ia_valor      => lambda { |b| b.monster_types.include?("Luz") ? -0.03 : 0.0 },
      :bg_file       => "clima_abismo",
      :tono_pantalla => Tone.new(-45, -50, 15, 85), # Tono pizarra púrpura tormentoso
      :se_invocacion => RPG::SE.new("Darkness1", 90, 70),
      :efecto_turno  => lambda { |battler|
        if battler.alive? && battler.monster_types.include?("Luz") && battler.respond_to?(:tp)
          battler.tp = [battler.tp - 10, 0].max
          if SceneManager.scene_is?(Scene_Battle)
            log = SceneManager.scene.instance_variable_get(:@log_window)
            log.add_text("¡El Abismo drena a #{battler.name} (-10 PH)!") if log
          end
        end
      }
    },

    :inquisitorial => {
      :nombre        => "Sol Inquisitorial",
      :tipo_boost    => "Luz",
      :boost_rate    => 1.25,
      :tipo_debil    => "Oscuridad",
      :debil_rate    => 0.50,
      :resumen       => "[↑ Luz +25% | ↓ Oscuridad -50%]",
      :fx_mode       => :inquisitorial,
      :ia_valor      => lambda { |b| b.monster_types.include?("Oscuridad") ? -0.05 : 0.0 },
      :bg_file       => "clima_inquisitorial",
      :tono_pantalla => Tone.new(75, 55, -15, 30),
      :se_invocacion => RPG::SE.new("Saint2", 90, 120),
      :efecto_turno  => lambda { |battler|
        if battler.alive? && battler.monster_types.include?("Oscuridad")
          daño = [ (battler.mhp * 0.05).round, 1 ].max
          battler.hp -= daño
          if SceneManager.scene_is?(Scene_Battle)
            log = SceneManager.scene.instance_variable_get(:@log_window)
            log.add_text("¡Sol Inquisitorial juzga a #{battler.name} (-#{daño} PV)!") if log
          end
        end
      }
    },

    :eclipse => {
      :nombre        => "Eclipse Primordial",
      :tipo_boost    => "Psíquico",
      :boost_rate    => 1.25,
      :tipo_debil    => "Normal",
      :debil_rate    => 0.80,
      :resumen       => "[↑ Psíquico +25% | Prob. crítico x2 | +PH]",
      :fx_mode       => :eclipse,
      :ia_valor      => lambda { |b| 0.03 },
      :bg_file       => "clima_eclipse",
      :tono_pantalla => Tone.new(-50, -75, 40, 100),
      :se_invocacion => RPG::SE.new("Magic2", 90, 80),
      # v3.2: duplica la PROBABILIDAD de crítico (xparam 2, el mismo que usa
      # "Crítico según Suerte"), respetando su tope MAX_CRIT_RATE. No cambia el daño.
      :mod_xparam    => lambda { |battler, id, valor|
        if id == 2
          tope = defined?(CriticalConfig) ? CriticalConfig::MAX_CRIT_RATE : 1.0
          [valor * 2.0, tope].min
        else
          valor
        end
      },
      :efecto_turno  => lambda { |battler|
        if battler.alive? && battler.respond_to?(:tp)
          battler.tp = [battler.tp + 15, 100].min
          if SceneManager.scene_is?(Scene_Battle)
            log = SceneManager.scene.instance_variable_get(:@log_window)
            log.add_text("¡Eclipse resuena en #{battler.name} (+15 PH)!") if log
          end
        end
      }
    },

    :yermo => {
      :nombre        => "Yermo Árido",
      :tipo_boost    => "Tierra",
      :boost_rate    => 1.30,
      :tipo_debil    => "Viento",
      :debil_rate    => 0.70,
      :resumen       => "[↑ Tierra +30% | ↓ Viento -30%]",
      :fx_mode       => :yermo,
      :ia_valor      => lambda { |b| 0.0 },
      :bg_file       => "clima_yermo",
      :tono_pantalla => Tone.new(50, 25, -30, 45),
      :se_invocacion => RPG::SE.new("Wind1", 80, 90),
      :efecto_turno  => lambda { |battler|
      }
    },

    :diluvio => {
      :nombre        => "Diluvio de Luto",
      :tipo_boost    => "Agua",
      :boost_rate    => 1.25,
      :tipo_debil    => "Fuego",
      :debil_rate    => 0.75,
      :mods_extra    => { "Viento" => 0.85, "Psíquico" => 0.90 },
      :resumen       => "[↑ Agua +25% | ↓ Fuego -25% | Agua regenera]",
      :fx_mode       => :diluvio,
      :ia_valor      => lambda { |b| b.monster_types.include?("Agua") ? 0.04 : (b.monster_types.include?("Fuego") ? -0.03 : 0.0) },
      :bg_file       => "clima_diluvio",
      :tono_pantalla => Tone.new(-55, -35, 10, 75),
      :se_invocacion => RPG::SE.new("Water1", 80, 70),
      :efecto_turno  => lambda { |battler|
        if battler.alive?
          if battler.monster_types.include?("Agua")
            if battler.hp < battler.mhp
              cura = [[(battler.mhp * 0.04).round, 1].max, battler.mhp - battler.hp].min
              battler.hp += cura
              WeatherManager.log_batalla("¡El diluvio reconforta a #{battler.name} (+#{cura} PV)!")
            end
          elsif battler.monster_types.include?("Fuego") && battler.respond_to?(:tp)
            if battler.tp > 0
              battler.tp = [battler.tp - 10, 0].max
              WeatherManager.log_batalla("¡El diluvio apaga las llamas de #{battler.name} (-10 PH)!")
            end
          end
        end
      }
    },

    :vendaval => {
      :nombre        => "Vendaval de Cuervos",
      :tipo_boost    => "Viento",
      :boost_rate    => 1.25,
      :tipo_debil    => "Tierra",
      :debil_rate    => 0.75,
      :mods_extra    => { "Fuego" => 0.90, "Vacío" => 0.90 },
      :resumen       => "[↑ Viento +25% | ↓ Tierra -25% | Viento: +VEL +ESQ]",
      :fx_mode       => :vendaval,
      :ia_valor      => lambda { |b| b.monster_types.include?("Viento") ? 0.06 : -0.02 },
      :bg_file       => "clima_vendaval",
      :tono_pantalla => Tone.new(-40, -35, -20, 90),
      :se_invocacion => RPG::SE.new("Wind2", 85, 70),
      # Viento: +20% velocidad. Todos los demás: -8% de acierto físico.
      :mod_param     => lambda { |battler, id, valor|
        if id == 6 && battler.monster_types.include?("Viento")
          (valor * 1.20).to_i
        else
          valor
        end
      },
      :mod_xparam    => lambda { |battler, id, valor|
        es_viento = battler.monster_types.include?("Viento")
        if id == 1 && es_viento
          valor + 0.08
        elsif id == 0 && !es_viento
          valor - 0.08
        else
          valor
        end
      }
    },

    :vacio => {
      :nombre        => "Grieta del Vacío",
      :tipo_boost    => "Vacío",
      :boost_rate    => 1.25,
      :tipo_debil    => "Luz",
      :debil_rate    => 0.65,
      :mods_extra    => { "Fuego" => 0.85, "Tierra" => 0.85 },
      :resumen       => "[↑ Vacío +25% | ↓ Luz -35% | Drena PH ajenos]",
      :fx_mode       => :vacio,
      :ia_valor      => lambda { |b| b.monster_types.include?("Vacío") ? 0.025 : -0.025 },
      :bg_file       => "clima_vacio",
      :tono_pantalla => Tone.new(-85, -90, -60, 200),
      :se_invocacion => RPG::SE.new("Darkness3", 90, 60),
      :efecto_turno  => lambda { |battler|
        if battler.alive? && battler.respond_to?(:tp)
          if battler.monster_types.include?("Vacío")
            if battler.tp < 100
              battler.tp = [battler.tp + 8, 100].min
              WeatherManager.log_batalla("¡La grieta nutre a #{battler.name} (+8 PH)!")
            end
          elsif battler.tp > 0
            battler.tp = [battler.tp - 8, 0].max
            WeatherManager.log_batalla("¡El Vacío consume la energía de #{battler.name} (-8 PH)!")
          end
        end
      }
    },

    :calma => {
      :nombre        => "Calma Sepulcral",
      :tipo_boost    => "Normal",
      :boost_rate    => 1.25,
      :tipo_debil    => "Psíquico",
      :debil_rate    => 0.80,
      :resumen       => "[↑ Normal +25% | ↓ Psíquico -20% | Ventajas de tipo -25%]",
      :fx_mode       => :calma,
      :ia_valor      => lambda { |b| b.monster_types.include?("Normal") ? 0.05 : 0.0 },
      :bg_file       => "clima_calma",
      :tono_pantalla => Tone.new(-15, -12, 0, 170),
      :se_invocacion => RPG::SE.new("Bell3", 80, 60),
      # Normal: +10% DEF y DEF.M
      :mod_param     => lambda { |battler, id, valor|
        if (id == 3 || id == 5) && battler.monster_types.include?("Normal")
          (valor * 1.10).to_i
        else
          valor
        end
      },
      # Las ventajas y desventajas de tipo pierden un 25% de su efecto
      # (la inmunidad total, x0, se respeta).
      :mod_tasa      => lambda { |user, target, item, tasa|
        if tasa > 1.0
          1.0 + (tasa - 1.0) * 0.75
        elsif tasa > 0.0 && tasa < 1.0
          1.0 - (1.0 - tasa) * 0.75
        else
          tasa
        end
      }
    },

    :espectral => {
      :nombre        => "Noche de Lamentos",
      :tipo_boost    => "Espectro",
      :boost_rate    => 1.25,
      :tipo_debil    => "Luz",
      :debil_rate    => 0.70,
      :mods_extra    => { "Oscuridad" => 0.90, "Psíquico" => 0.90 },
      :resumen       => "[↑ Espectro +25% | ↓ Luz -30% | Espectro: +ESQ | Otros: -VEL]",
      :fx_mode       => :espectral,
      :ia_valor      => lambda { |b| b.monster_types.include?("Espectro") ? 0.05 : -0.03 },
      :bg_file       => "clima_espectral",
      :tono_pantalla => Tone.new(-65, -15, -5, 100),
      :se_invocacion => RPG::SE.new("Darkness1", 85, 80),
      # Espectro: +12% esquiva. Todos los demás: -8% velocidad.
      :mod_param     => lambda { |battler, id, valor|
        if id == 6 && !battler.monster_types.include?("Espectro")
          (valor * 0.92).to_i
        else
          valor
        end
      },
      :mod_xparam    => lambda { |battler, id, valor|
        if id == 1 && battler.monster_types.include?("Espectro")
          valor + 0.12
        else
          valor
        end
      }
    }
  }

  TAG_CLIMA = /\[invoca_clima:\s*([a-z_]+)\]/i
  MAP_TAG_CLIMA = /\[clima:\s*([a-z_]+)\]/i
end

#==============================================================================
# ■ Sigil_FXGen: Generador y caché de texturas procedurales (v3.0)
#------------------------------------------------------------------------------
# Dibuja una sola vez (por sesión de juego) las texturas suaves que usan los
# climas: orbes de luz, estrellas, niebla, rayos, viñetas, corona del eclipse.
# No necesita ninguna imagen externa.
#==============================================================================
module Sigil_FXGen
  PI2 = Math::PI * 2
  @cache = {}

  def self.cl(v, a, b)
    v < a ? a : (v > b ? b : v)
  end

  # Fuerza del viento (0.4 a 1.5) que sube y baja con el tiempo (ráfagas)
  def self.racha(tick)
    base = 0.5 + 0.5 * Math.sin(tick * 0.011)
    cl(0.55 + 0.65 * base * base + 0.12 * Math.sin(tick * 0.083), 0.4, 1.5)
  end

  # Esfera de luz suave: centro brillante -> borde transparente
  def self.orbe(radio, centro, borde, pot = 1.8)
    key = [:orbe, radio, centro, borde, pot]
    @cache[key] ||= begin
      tam = radio * 2
      bmp = Bitmap.new(tam, tam)
      tam.times do |y|
        tam.times do |x|
          dx = x + 0.5 - radio
          dy = y + 0.5 - radio
          d  = Math.sqrt(dx * dx + dy * dy) / radio
          next if d >= 1.0
          a = ((1.0 - d) ** pot) * 255
          r = centro[0] + (borde[0] - centro[0]) * d
          g = centro[1] + (borde[1] - centro[1]) * d
          b = centro[2] + (borde[2] - centro[2]) * d
          bmp.set_pixel(x, y, Color.new(r.round, g.round, b.round, a.round))
        end
      end
      bmp
    end
  end

  # Destello en cruz de 4 puntas (brillo de estrella)
  def self.estrella(radio, color)
    key = [:estrella, radio, color]
    @cache[key] ||= begin
      tam = radio * 2
      bmp = Bitmap.new(tam, tam)
      tam.times do |y|
        tam.times do |x|
          dx = (x + 0.5 - radio).abs
          dy = (y + 0.5 - radio).abs
          ax = 1.0 - dx / radio
          ay = 1.0 - dy / radio
          h  = (ax ** 2) * cl(1.0 - dy / 1.5, 0.0, 1.0)
          v  = (ay ** 2) * cl(1.0 - dx / 1.5, 0.0, 1.0)
          nucleo = cl(1.0 - Math.sqrt(dx * dx + dy * dy) / (radio * 0.4), 0.0, 1.0) ** 2
          a = cl(h + v + nucleo, 0.0, 1.0) * 255
          next if a < 1
          r = color[0] + (255 - color[0]) * nucleo
          g = color[1] + (255 - color[1]) * nucleo
          b = color[2] + (255 - color[2]) * nucleo
          bmp.set_pixel(x, y, Color.new(r.round, g.round, b.round, a.round))
        end
      end
      bmp
    end
  end

  # Estela horizontal: transparente a la izquierda, brillante a la derecha
  def self.estela(w, h, color)
    key = [:estela, w, h, color]
    @cache[key] ||= begin
      bmp = Bitmap.new(w, h)
      w.times do |x|
        fx = (x.to_f / (w - 1)) ** 1.8
        h.times do |y|
          fy = 1.0 - ((y + 0.5 - h / 2.0).abs / (h / 2.0))
          a  = fx * (cl(fy, 0.0, 1.0) ** 0.7) * 255
          next if a < 1
          bmp.set_pixel(x, y, Color.new(color[0], color[1], color[2], a.round))
        end
      end
      bmp
    end
  end

  # Viñeta: oscurece / tiñe los bordes de la pantalla (se estira con zoom)
  def self.vineta(color, ini = 0.45)
    key = [:vineta, color, ini]
    @cache[key] ||= begin
      w = 136
      h = 104
      bmp = Bitmap.new(w, h)
      h.times do |y|
        w.times do |x|
          nx = (x + 0.5) / w * 2 - 1
          ny = (y + 0.5) / h * 2 - 1
          d  = Math.sqrt(nx * nx + ny * ny) / 1.3
          t  = cl((d - ini) / (1.0 - ini), 0.0, 1.0)
          a  = (t * t * (3 - 2 * t)) * 255
          next if a < 1
          bmp.set_pixel(x, y, Color.new(color[0], color[1], color[2], a.round))
        end
      end
      bmp
    end
  end

  # Niebla / humo / polvo: ruido suave que se repite sin cortes (para Plane).
  # ini_y: si se indica (0.0 a 1.0), la niebla solo aparece desde esa altura
  # hacia abajo (la parte alta queda limpia).
  def self.niebla(w, h, color, semilla = 1, ini_y = nil, pot = 1.3)
    key = [:niebla, w, h, color, semilla, ini_y, pot]
    @cache[key] ||= begin
      rng = Random.new(semilla)
      ondas = []
      [[1, 1, 1.0], [2, 1, 0.75], [1, 3, 0.6], [3, 2, 0.5], [4, 3, 0.35], [5, 4, 0.25]].each do |fx, fy, amp|
        fx = -fx if rng.rand < 0.5
        ondas << [fx, fy, amp, rng.rand * PI2]
      end
      total = 0.0
      ondas.each { |o| total += o[2] }
      bmp = Bitmap.new(w, h)
      h.times do |y|
        mascara = 1.0
        if ini_y
          mt = cl((y.to_f / h - ini_y) / (1.0 - ini_y), 0.0, 1.0)
          mascara = mt ** 1.4
        end
        next if mascara <= 0.0
        w.times do |x|
          s = 0.0
          ondas.each do |o|
            s += o[2] * Math.sin(PI2 * (o[0] * x.to_f / w + o[1] * y.to_f / h) + o[3])
          end
          v = (s / total + 1.0) * 0.5
          n = cl((v - 0.45) / 0.45, 0.0, 1.0) ** pot
          a = n * mascara * 255
          next if a < 1
          bmp.set_pixel(x, y, Color.new(color[0], color[1], color[2], a.round))
        end
      end
      bmp
    end
  end

  # Haz de luz vertical (más fuerte arriba, se desvanece hacia abajo)
  def self.haz(w, h, color)
    key = [:haz, w, h, color]
    @cache[key] ||= begin
      bmp = Bitmap.new(w, h)
      c = w / 2.0
      w.times do |x|
        fh = 1.0 - ((x + 0.5 - c).abs / c)
        next if fh <= 0.0
        fh = fh ** 1.5
        h.times do |y|
          fv = (1.0 - y.to_f / h) ** 0.9
          a  = fh * fv * 255
          next if a < 1
          bmp.set_pixel(x, y, Color.new(color[0], color[1], color[2], a.round))
        end
      end
      bmp
    end
  end

  # Degradado vertical (invertido=false: más fuerte abajo; true: más fuerte arriba)
  def self.degradado_v(h, color, invertido = false, pot = 2.0)
    key = [:degv, h, color, invertido, pot]
    @cache[key] ||= begin
      bmp = Bitmap.new(4, h)
      h.times do |y|
        t = (y + 0.5) / h
        t = 1.0 - t if invertido
        a = (t ** pot) * 255
        bmp.fill_rect(0, y, 4, 1, Color.new(color[0], color[1], color[2], a.round))
      end
      bmp
    end
  end

  # Rectángulo liso (para destellos de pantalla completa)
  def self.relleno(color)
    key = [:relleno, color]
    @cache[key] ||= begin
      bmp = Bitmap.new(8, 8)
      bmp.fill_rect(0, 0, 8, 8, Color.new(color[0], color[1], color[2], 255))
      bmp
    end
  end

  # Corona del eclipse: anillo brillante + resplandor con rayos radiales
  def self.corona(tam, rd, cerca, lejos)
    key = [:corona, tam, rd, cerca, lejos]
    @cache[key] ||= begin
      bmp = Bitmap.new(tam, tam)
      c = tam / 2.0
      tam.times do |y|
        tam.times do |x|
          dx = x + 0.5 - c
          dy = y + 0.5 - c
          d  = Math.sqrt(dx * dx + dy * dy)
          next if d <= rd || d >= c
          t   = (d - rd) / (c - rd)
          ang = Math.atan2(dy, dx)
          rayas = 0.72 + 0.28 * Math.sin(ang * 9.0 + Math.sin(ang * 3.0) * 2.0)
          q = (d - rd) / 2.6
          borde = Math.exp(-(q * q))
          a = ((1.0 - t) ** 2.4) * 0.85 * rayas
          a = cl(a + borde * 0.9, 0.0, 1.0) * 255
          next if a < 1
          tc = t ** 0.6
          r = cerca[0] + (lejos[0] - cerca[0]) * tc
          g = cerca[1] + (lejos[1] - cerca[1]) * tc
          b = cerca[2] + (lejos[2] - cerca[2]) * tc
          bmp.set_pixel(x, y, Color.new(r.round, g.round, b.round, a.round))
        end
      end
      bmp
    end
  end

  # Disco oscuro del eclipse
  def self.disco(rd)
    key = [:disco, rd]
    @cache[key] ||= begin
      rr  = rd + 3
      tam = rr * 2
      bmp = Bitmap.new(tam, tam)
      tam.times do |y|
        tam.times do |x|
          dx = x + 0.5 - rr
          dy = y + 0.5 - rr
          d  = Math.sqrt(dx * dx + dy * dy)
          a  = cl((rd + 1.0 - d) / 2.0, 0.0, 1.0) * 255
          next if a < 1
          bmp.set_pixel(x, y, Color.new(4, 0, 10, a.round))
        end
      end
      bmp
    end
  end

  # Remolino del Vacío: brazos en espiral alrededor de un núcleo
  def self.remolino(tam, rd, cerca, lejos)
    key = [:remolino, tam, rd, cerca, lejos]
    @cache[key] ||= begin
      bmp = Bitmap.new(tam, tam)
      c = tam / 2.0
      tam.times do |y|
        tam.times do |x|
          dx = x + 0.5 - c
          dy = y + 0.5 - c
          d  = Math.sqrt(dx * dx + dy * dy)
          next if d <= rd || d >= c
          t   = (d - rd) / (c - rd)
          ang = Math.atan2(dy, dx)
          brazo = (0.5 + 0.5 * Math.sin(3.0 * ang + d * 0.13)) ** 2
          q = (d - rd) / 2.4
          borde = Math.exp(-(q * q))
          a = ((1.0 - t) ** 1.6) * (0.25 + 0.75 * brazo) * 0.9
          a = cl(a + borde, 0.0, 1.0) * 255
          next if a < 1
          tc = t ** 0.7
          r = cerca[0] + (lejos[0] - cerca[0]) * tc
          g = cerca[1] + (lejos[1] - cerca[1]) * tc
          b = cerca[2] + (lejos[2] - cerca[2]) * tc
          bmp.set_pixel(x, y, Color.new(r.round, g.round, b.round, a.round))
        end
      end
      bmp
    end
  end

  # Hoja seca (se tiñe con el color indicado)
  def self.hoja(color)
    key = [:hoja, color]
    @cache[key] ||= begin
      bmp = Bitmap.new(10, 6)
      10.times do |x|
        6.times do |y|
          dx = (x + 0.5 - 5.0) / 5.0
          dy = (y + 0.5 - 3.0) / 3.0
          d  = dx * dx + dy * dy
          next if d >= 1.0
          s = 0.65 + 0.35 * (1.0 - d)
          bmp.set_pixel(x, y, Color.new((color[0] * s).round, (color[1] * s).round, (color[2] * s).round, 255))
        end
      end
      bmp
    end
  end

  # Silueta de cuervo (alas arriba / alas abajo)
  def self.cuervo(arriba)
    key = [:cuervo, arriba]
    @cache[key] ||= begin
      bmp = Bitmap.new(26, 14)
      negro = Color.new(6, 4, 10, 255)
      26.times do |x|
        dx = (x + 0.5 - 13.0).abs
        y  = arriba ? (7.0 - dx * 0.5) : (4.0 + dx * 0.35)
        yi = y.round
        bmp.set_pixel(x, yi, negro) if yi >= 0 && yi < 14
        bmp.set_pixel(x, yi + 1, negro) if dx < 9 && yi + 1 >= 0 && yi + 1 < 14
      end
      bmp.fill_rect(11, 4, 4, 5, negro)
      bmp
    end
  end

  # Polilla (alas en dos lóbulos)
  def self.polilla(color)
    key = [:polilla, color]
    @cache[key] ||= begin
      bmp = Bitmap.new(14, 8)
      [[3.5, 3.5], [10.5, 3.5]].each do |cx, cy|
        14.times do |x|
          8.times do |y|
            dx = (x + 0.5 - cx) / 3.6
            dy = (y + 0.5 - cy) / 3.2
            d  = dx * dx + dy * dy
            next if d >= 1.0
            a = (0.55 + 0.45 * (1.0 - d)) * 255
            bmp.set_pixel(x, y, Color.new(color[0], color[1], color[2], a.round))
          end
        end
      end
      bmp.fill_rect(6, 1, 2, 6, Color.new(color[0] / 2, color[1] / 2, color[2] / 2, 255))
      bmp
    end
  end

  # Espectro: figura fantasmal con ojos huecos y cola ondulante
  def self.espectro
    key = [:espectro]
    @cache[key] ||= begin
      w = 30
      h = 44
      bmp = Bitmap.new(w, h)
      cx = w / 2.0
      h.times do |y|
        if y < 14
          q = (y - 14.0) / 14.0
          ancho = Math.sqrt([1.0 - q * q, 0.0].max) * 11.0
        else
          ancho = 11.0 - (y - 14) * 0.2
          ancho += Math.sin(y * 0.6) * 1.5 if y > 20
          ancho = 2.0 if ancho < 2.0
        end
        next if ancho < 0.5
        fade = 1.0 - [(y - 10) / 34.0, 0.0].max
        fade = 0.0 if fade < 0.0
        w.times do |x|
          dx = (x + 0.5 - cx).abs
          next if dx > ancho
          borde = 1.0 - ((dx / ancho) ** 3) * 0.6
          a = 255 * fade * borde
          next if a < 1
          bmp.set_pixel(x, y, Color.new(175, 240, 230, a.round))
        end
      end
      [[10, 12], [18, 12]].each do |ex, ey|
        2.times do |i|
          3.times do |j|
            bmp.set_pixel(ex + i, ey + j, Color.new(0, 0, 0, 0))
          end
        end
      end
      bmp
    end
  end
end

#==============================================================================
# ■ Sigil_EmberSystem: Motor de Partículas Atmosféricas (v3.0)
#------------------------------------------------------------------------------
# Brasas y copos de ceniza, almas con estela, polvo de luz, estrellas y energía,
# rachas de viento y granos de arena. Todo con sprites suaves de brillo aditivo.
#==============================================================================
class Sigil_EmberSystem
  MODOS = [:ceniza, :abismo, :inquisitorial, :eclipse, :yermo,
           :diluvio, :vendaval, :vacio, :calma, :espectral]

  def initialize(viewport, en_batalla = false)
    @viewport = viewport
    @cuerpo   = en_batalla || WeatherConfig::FX_CUERPOS_EN_MAPA
    pos = WeatherConfig::FX_VACIO_POS
    @cx = (Graphics.width  * pos[0]).to_i
    @cy = (Graphics.height * pos[1]).to_i
    @modo     = nil
    @sprites  = []
    @datos    = []
    @tick     = 0
    @fade     = 0.0
    @saliendo = false
    @fugaz    = nil
    @roto     = false
    @racha    = 1.0
  end

  def update(mode)
    return if @roto
    begin
      if !MODOS.include?(mode)
        @saliendo = true if @modo
      elsif mode != @modo
        liberar
        @modo     = mode
        @fade     = 0.0
        @saliendo = false
        @tick     = 0
        construir
      else
        @saliendo = false
      end
      return unless @modo

      @tick += 1
      if @saliendo
        @fade -= 1.0 / 30
        if @fade <= 0.0
          liberar
          return
        end
      elsif @fade < 1.0
        @fade += 1.0 / 45
        @fade = 1.0 if @fade > 1.0
      end

      @racha = Sigil_FXGen.racha(@tick)
      @datos.each_with_index { |pt, i| mover(pt, @sprites[i]) }
      mover_fugaz if @modo == :eclipse
    rescue => e
      @roto = true
      liberar
      Sigil_FXError.mostrar("Partículas", e)
    end
  end

  def dispose
    liberar
  end

  #----------------------------------------------------------------------------
  # Construcción
  #----------------------------------------------------------------------------
  def construir
    d = WeatherConfig::FX_DENSIDAD
    case @modo
    when :ceniza
      agregar(:brasa, (34 * d).round)
      agregar(:copo,  (28 * d).round)
    when :abismo
      agregar(:alma,  (10 * d).round)
      agregar(:mota,  (24 * d).round)
    when :inquisitorial
      agregar(:polvo,    (36 * d).round)
      agregar(:destello, (12 * d).round)
    when :eclipse
      agregar(:estrella, (28 * d).round)
      agregar(:energia,  (26 * d).round)
      crear_fugaz
    when :yermo
      agregar(:viento, (34 * d).round)
      agregar(:grano,  (34 * d).round)
    when :diluvio
      agregar(:lluvia,      (90 * d).round)
      agregar(:salpicadura, (24 * d).round)
    when :vendaval
      agregar(:viento, (30 * d).round)
      agregar(:hoja,   (26 * d).round)
      agregar(:cuervo, (6 * d).round)
    when :vacio
      if @cuerpo
        agregar(:succion, (42 * d).round)
      else
        agregar(:fragmento, (30 * d).round)
      end
    when :calma
      agregar(:polvo,   (28 * d).round)
      agregar(:polilla, (14 * d).round)
    when :espectral
      agregar(:fatuo,    (16 * d).round)
      agregar(:espectro, (5 * d).round)
      agregar(:polvo,    (22 * d).round)
    end
  end

  def agregar(tipo, cantidad)
    cantidad.times do
      sp = Sprite.new(@viewport)
      sp.z = 46
      sp.opacity = 0
      pt = { :tipo => tipo, :fase => rand * 6.2832, :fase2 => rand * 6.2832 }
      if tipo == :alma
        pt[:estela] = []
        3.times do
          e = Sprite.new(@viewport)
          e.z = 46
          e.opacity = 0
          e.blend_type = 1
          pt[:estela] << e
        end
        pt[:hist] = []
      end
      iniciar(pt, sp, true)
      @sprites << sp
      @datos << pt
    end
  end

  def centrar(sp)
    sp.ox = sp.bitmap.width / 2
    sp.oy = sp.bitmap.height / 2
  end

  # Reinicia una partícula (inicial = true al crearla: se reparte por la pantalla)
  def iniciar(pt, sp, inicial)
    w = Graphics.width
    h = Graphics.height
    g = Sigil_FXGen

    case pt[:tipo]
    when :brasa
      sp.bitmap = g.orbe(10, [255, 245, 190], [255, 85, 10], 1.5)
      sp.blend_type = 1
      pt[:x]  = rand(w)
      pt[:y]  = inicial ? rand(h) : h + rand(30)
      pt[:vy] = 0.9 + rand * 1.8
      pt[:vx] = -0.2 + rand * 0.7
      pt[:vida_max] = 150 + rand(120)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam]  = 0.4 + rand * 0.7

    when :copo
      sp.bitmap = g.orbe(5, [215, 205, 195], [120, 110, 105], 0.5)
      sp.blend_type = 0
      prof = rand
      pt[:x]   = rand(w + 60) - 30
      pt[:y]   = inicial ? rand(h) : -10 - rand(40)
      pt[:tam] = 0.5 + prof * 0.9
      pt[:vy]  = 0.45 + prof * 1.2
      pt[:vx]  = 0.25 + rand * 0.7
      pt[:op]  = 95 + prof * 110
      pt[:rot] = (rand * 2 - 1) * 3.0
      pt[:ang] = rand * 360

    when :alma
      sp.bitmap = g.orbe(14, [235, 250, 255], [130, 90, 255], 1.8)
      sp.blend_type = 1
      pt[:estela].each do |e|
        e.bitmap = sp.bitmap
        centrar_estela(e)
      end
      pt[:hist] = []
      pt[:x]  = rand(w)
      pt[:y]  = inicial ? (h * 0.5).to_i + rand((h * 0.5).to_i) : h + 20 + rand(30)
      pt[:vy] = 0.35 + rand * 0.45
      pt[:vx] = -0.15 + rand * 0.3
      pt[:vida_max] = 320 + rand(200)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam]  = 0.7 + rand * 0.7

    when :mota
      sp.bitmap = g.orbe(5, [255, 255, 255], [170, 120, 255], 1.4)
      sp.blend_type = 1
      pt[:x]  = rand(w)
      pt[:y]  = inicial ? 130 + rand(h - 130) : h + rand(20)
      pt[:vy] = 0.25 + rand * 0.6
      pt[:vx] = -0.2 + rand * 0.4
      pt[:vida_max] = 140 + rand(140)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam]  = 0.5 + rand * 0.8

    when :polvo
      case @modo
      when :calma
        sp.bitmap = g.orbe(5, [235, 238, 245], [150, 155, 170], 1.4)
      when :espectral
        sp.bitmap = g.orbe(5, [215, 255, 245], [40, 190, 160], 1.5)
      else
        sp.bitmap = g.orbe(6, [255, 255, 235], [255, 205, 80], 1.5)
      end
      sp.blend_type = 1
      pt[:x]  = rand(w)
      pt[:y]  = rand(h)
      pt[:vy] = -0.25 + rand * 0.45
      pt[:vx] = -0.15 + rand * 0.35
      pt[:vida_max] = 220 + rand(220)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam]  = 0.5 + rand * 0.9

    when :destello
      sp.bitmap = g.estrella(14, [255, 244, 200])
      sp.blend_type = 1
      pt[:x]  = rand(w)
      pt[:y]  = rand((h * 0.75).to_i)
      pt[:vida_max] = 70 + rand(80)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam]  = 0.6 + rand * 0.9
      pt[:ang]  = rand * 30

    when :estrella
      sp.bitmap = (rand(2) == 0) ? g.estrella(10, [255, 215, 245]) : g.estrella(10, [205, 180, 255])
      sp.blend_type = 1
      pt[:x]    = rand(w)
      pt[:y]    = rand((h * 0.6).to_i)
      pt[:tam]  = 0.5 + rand * 0.7
      pt[:freq] = 0.03 + rand * 0.06

    when :energia
      sp.bitmap = (rand(2) == 0) ? g.orbe(7, [255, 210, 255], [200, 60, 255], 1.7) : g.orbe(7, [255, 190, 230], [255, 60, 160], 1.7)
      sp.blend_type = 1
      pt[:x]  = rand(w)
      pt[:y]  = inicial ? rand(h) : h + rand(20)
      pt[:vy] = 0.5 + rand * 1.0
      pt[:vx] = -0.3 + rand * 0.6
      pt[:vida_max] = 150 + rand(150)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam]  = 0.5 + rand * 0.8

    when :viento
      if @modo == :vendaval
        sp.bitmap = g.estela(80, 3, [195, 208, 228])
        pt[:vx]   = 20 + rand * 16
      else
        sp.bitmap = g.estela(72, 3, [240, 218, 165])
        pt[:vx]   = 14 + rand * 12
      end
      sp.blend_type = 0
      pt[:x]   = inicial ? rand(w) : -80 - rand(120)
      pt[:y]   = rand(h)
      pt[:vy]  = 0.8 + rand * 2.2
      pt[:tam] = 0.5 + rand * 1.6
      pt[:op]  = 70 + rand * 90

    when :grano
      sp.bitmap = g.orbe(2, [255, 236, 180], [205, 160, 100], 0.8)
      sp.blend_type = 0
      pt[:x]  = inicial ? rand(w) : -10 - rand(40)
      pt[:y]  = rand(h)
      pt[:vx] = 9 + rand * 10
      pt[:vy] = rand * 1.5
      pt[:op] = 120 + rand * 120

    when :lluvia
      prof = rand
      sp.bitmap = g.estela(38, 2, [170, 195, 225])
      sp.blend_type = 0
      pt[:x]   = rand(w + 120) - 20
      pt[:y]   = inicial ? rand(h) : -40 - rand(60)
      pt[:vy]  = 13 + prof * 13
      pt[:vx]  = -(2.0 + prof * 2.5)
      pt[:tam] = 0.5 + prof * 0.9
      pt[:op]  = 90 + prof * 120

    when :salpicadura
      sp.bitmap = g.orbe(6, [210, 230, 255], [120, 150, 200], 0.9)
      sp.blend_type = 1
      pt[:x]   = rand(w)
      pt[:y]   = (h * 0.62).to_i + rand((h * 0.36).to_i)
      pt[:vida_max] = 16 + rand(8)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam] = 0.6 + rand * 0.8

    when :hoja
      colores = [[150, 95, 45], [120, 70, 35], [95, 85, 40], [170, 120, 55]]
      sp.bitmap = g.hoja(colores[rand(colores.size)])
      sp.blend_type = 0
      pt[:x]   = inicial ? rand(w) : -20 - rand(80)
      pt[:y]   = rand(h)
      pt[:vx]  = 9 + rand * 9
      pt[:vy]  = -1.0 + rand * 2.0
      pt[:tam] = 0.8 + rand * 0.9
      pt[:rot] = 6 + rand * 10
      pt[:ang] = rand * 360
      pt[:op]  = 190 + rand * 60

    when :cuervo
      sp.bitmap = g.cuervo(true)
      sp.blend_type = 0
      pt[:x]      = inicial ? rand(w) : -40 - rand(160)
      pt[:y]      = 20 + rand((h * 0.45).to_i)
      pt[:base_y] = pt[:y]
      pt[:vx]     = 2.5 + rand * 2.5
      pt[:tam]    = 0.7 + rand * 0.7
      pt[:op]     = 215
      pt[:flap]   = 0.25 + rand * 0.15

    when :succion
      sp.bitmap = g.orbe(5, [255, 255, 255], [170, 110, 255], 1.4)
      sp.blend_type = 1
      pt[:r]   = inicial ? 40 + rand(290) : 260 + rand(70)
      pt[:th]  = rand * 6.2832
      pt[:tam] = 0.6 + rand * 0.8

    when :fragmento
      sp.bitmap = g.estrella(8, [200, 170, 255])
      sp.blend_type = 1
      pt[:x]  = rand(w)
      pt[:y]  = inicial ? rand(h) : h + 10
      pt[:vy] = 0.3 + rand * 0.7
      pt[:vx] = -0.3 + rand * 0.6
      pt[:vida_max] = 160 + rand(160)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam]  = 0.5 + rand * 0.9
      pt[:ang]  = rand * 360

    when :polilla
      sp.bitmap = g.polilla([205, 205, 215])
      sp.blend_type = 0
      pt[:x]   = rand(w)
      pt[:y]   = rand(h)
      pt[:dir] = rand * 6.2832
      pt[:vel] = 0.8 + rand * 0.8
      pt[:tam] = 0.8 + rand * 0.7
      pt[:op]  = 170 + rand * 70

    when :fatuo
      sp.bitmap = g.orbe(9, [230, 255, 245], [40, 200, 170], 1.6)
      sp.blend_type = 1
      pt[:x]   = rand(w)
      pt[:y]   = 120 + rand(h - 150)
      pt[:dir] = rand * 6.2832
      pt[:vel] = 0.35 + rand * 0.5
      pt[:vida_max] = 260 + rand(240)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam] = 0.6 + rand * 0.8

    when :espectro
      sp.bitmap = g.espectro
      sp.blend_type = 0
      pt[:x]  = 40 + rand(w - 80)
      pt[:y]  = 90 + rand(h - 220)
      pt[:vx] = (rand < 0.5 ? -1 : 1) * (0.25 + rand * 0.35)
      pt[:vida_max] = 420 + rand(300)
      pt[:vida] = inicial ? rand(pt[:vida_max]) + 1 : pt[:vida_max]
      pt[:tam] = 1.0 + rand * 0.9
      pt[:op]  = 110 + rand * 60
    end

    centrar(sp)
    sp.opacity = 0
  end

  def centrar_estela(e)
    e.ox = e.bitmap.width / 2
    e.oy = e.bitmap.height / 2
  end

  def poner(sp, x, y, op)
    sp.x = x.to_i
    sp.y = y.to_i
    op = 0 if op < 0
    op = 255 if op > 255
    sp.opacity = op.to_i
  end

  #----------------------------------------------------------------------------
  # Movimiento de cada tipo de partícula
  #----------------------------------------------------------------------------
  def mover(pt, sp)
    w = Graphics.width
    h = Graphics.height
    inten = WeatherConfig::FX_INTENSIDAD * @fade

    case pt[:tipo]
    when :brasa
      pt[:vida] -= 1
      pt[:fase] += 0.07
      pt[:y] -= pt[:vy]
      pt[:x] += Math.sin(pt[:fase]) * 0.9 + pt[:vx]
      if pt[:vida] <= 0 || pt[:y] < -20
        iniciar(pt, sp, false)
        return
      end
      t  = pt[:vida].to_f / pt[:vida_max]
      ed = 1.0 - t
      a  = [ed * 10, 1.0].min * [t * 2.4, 1.0].min
      parp = 0.75 + 0.25 * Math.sin(@tick * 0.35 + pt[:fase2])
      poner(sp, pt[:x], pt[:y], 255 * a * parp * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam] * (0.55 + 0.45 * t)

    when :copo
      pt[:fase] += 0.03
      pt[:y] += pt[:vy]
      pt[:x] += pt[:vx] + Math.sin(pt[:fase]) * 0.5
      pt[:ang] += pt[:rot]
      if pt[:y] > h + 12 || pt[:x] > w + 24
        iniciar(pt, sp, false)
        return
      end
      poner(sp, pt[:x], pt[:y], pt[:op] * inten)
      sp.angle = pt[:ang] % 360
      sp.zoom_x = pt[:tam]
      sp.zoom_y = pt[:tam] * 0.55

    when :alma
      pt[:vida] -= 1
      pt[:fase] += 0.035
      pt[:y] -= pt[:vy]
      pt[:x] += Math.sin(pt[:fase]) * 0.75 + pt[:vx]
      pt[:hist] << [pt[:x], pt[:y]]
      pt[:hist].shift if pt[:hist].size > 20
      if pt[:vida] <= 0 || pt[:y] < 120
        iniciar(pt, sp, false)
        pt[:estela].each { |e| e.opacity = 0 }
        return
      end
      t  = pt[:vida].to_f / pt[:vida_max]
      ed = 1.0 - t
      a  = [ed * 6, 1.0].min * [t * 3, 1.0].min
      a *= Sigil_FXGen.cl((pt[:y] - 120) / 90.0, 0.0, 1.0)
      pulso = 0.8 + 0.2 * Math.sin(@tick * 0.06 + pt[:fase2])
      poner(sp, pt[:x], pt[:y], 255 * a * pulso * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam] * (0.85 + 0.2 * pulso)
      [6, 12, 18].each_with_index do |n, i|
        e = pt[:estela][i]
        pos = pt[:hist][-n] || pt[:hist].first
        poner(e, pos[0], pos[1], 255 * a * pulso * inten * (0.55 - 0.15 * i))
        e.zoom_x = e.zoom_y = pt[:tam] * (0.85 - 0.15 * i)
      end

    when :mota
      pt[:vida] -= 1
      pt[:fase] += 0.05
      pt[:y] -= pt[:vy]
      pt[:x] += Math.sin(pt[:fase]) * 0.4 + pt[:vx]
      if pt[:vida] <= 0 || pt[:y] < 125
        iniciar(pt, sp, false)
        return
      end
      t  = pt[:vida].to_f / pt[:vida_max]
      ed = 1.0 - t
      a  = [ed * 8, 1.0].min * [t * 3, 1.0].min
      tw = 0.6 + 0.4 * Math.sin(@tick * 0.12 + pt[:fase2])
      poner(sp, pt[:x], pt[:y], 255 * a * tw * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam]

    when :polvo
      pt[:vida] -= 1
      pt[:fase] += 0.02
      pt[:x] += pt[:vx] + Math.sin(pt[:fase]) * 0.35
      pt[:y] += pt[:vy] + Math.cos(pt[:fase] * 0.7) * 0.25
      if pt[:vida] <= 0 || pt[:x] < -20 || pt[:x] > w + 20 || pt[:y] < -20 || pt[:y] > h + 20
        iniciar(pt, sp, false)
        return
      end
      t  = pt[:vida].to_f / pt[:vida_max]
      ed = 1.0 - t
      a  = [ed * 6, 1.0].min * [t * 4, 1.0].min
      tw = 0.55 + 0.45 * Math.sin(@tick * 0.07 + pt[:fase2])
      poner(sp, pt[:x], pt[:y], 255 * a * tw * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam]

    when :destello
      pt[:vida] -= 1
      if pt[:vida] <= 0
        iniciar(pt, sp, false)
        return
      end
      ed  = 1.0 - pt[:vida].to_f / pt[:vida_max]
      env = Math.sin(Math::PI * ed)
      poner(sp, pt[:x], pt[:y], 255 * env * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam] * (0.4 + 0.6 * env)
      sp.angle = pt[:ang] + ed * 45

    when :estrella
      tw = 0.5 + 0.5 * Math.sin(@tick * pt[:freq] + pt[:fase])
      poner(sp, pt[:x], pt[:y], (110 + 145 * tw) * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam] * (0.75 + 0.35 * tw)

    when :energia
      pt[:vida] -= 1
      pt[:fase] += 0.06
      pt[:y] -= pt[:vy]
      pt[:x] += Math.sin(pt[:fase]) * 0.8 + pt[:vx]
      if pt[:vida] <= 0 || pt[:y] < -10
        iniciar(pt, sp, false)
        return
      end
      t  = pt[:vida].to_f / pt[:vida_max]
      ed = 1.0 - t
      a  = [ed * 8, 1.0].min * [t * 2.5, 1.0].min
      pulso = 0.8 + 0.2 * Math.sin(@tick * 0.09 + pt[:fase2])
      poner(sp, pt[:x], pt[:y], 255 * a * pulso * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam] * pulso

    when :viento
      v = @racha
      pt[:x] += pt[:vx] * v
      pt[:y] += pt[:vy] * v
      if pt[:x] > w + 90 || pt[:y] > h + 10
        iniciar(pt, sp, false)
        return
      end
      poner(sp, pt[:x], pt[:y], pt[:op] * (0.5 + 0.5 * v) * inten)
      sp.angle  = -Math.atan2(pt[:vy], pt[:vx]) * 57.2958
      sp.zoom_x = pt[:tam] * (0.7 + 0.3 * v)
      sp.zoom_y = 1.0

    when :lluvia
      pt[:x] += pt[:vx]
      pt[:y] += pt[:vy]
      if pt[:y] > h + 30 || pt[:x] < -50
        iniciar(pt, sp, false)
        return
      end
      poner(sp, pt[:x], pt[:y], pt[:op] * inten)
      sp.angle  = -Math.atan2(pt[:vy], pt[:vx]) * 57.2958
      sp.zoom_x = pt[:tam]
      sp.zoom_y = 1.0

    when :salpicadura
      pt[:vida] -= 1
      if pt[:vida] <= 0
        iniciar(pt, sp, false)
        return
      end
      ed = 1.0 - pt[:vida].to_f / pt[:vida_max]
      poner(sp, pt[:x], pt[:y], 200 * (1.0 - ed) * inten)
      sp.zoom_x = pt[:tam] * (0.5 + ed * 1.8)
      sp.zoom_y = pt[:tam] * (0.5 + ed * 1.8) * 0.35

    when :hoja
      v = @racha
      pt[:fase] += 0.12
      pt[:x]    += pt[:vx] * v
      pt[:y]    += pt[:vy] * v + Math.sin(pt[:fase]) * 1.6
      pt[:ang]  += pt[:rot] * v
      if pt[:x] > w + 30 || pt[:y] > h + 20 || pt[:y] < -20
        iniciar(pt, sp, false)
        return
      end
      poner(sp, pt[:x], pt[:y], pt[:op] * inten)
      sp.angle  = pt[:ang] % 360
      sp.zoom_x = pt[:tam]
      sp.zoom_y = pt[:tam] * (0.4 + 0.6 * Math.sin(pt[:fase]).abs)

    when :cuervo
      v = @racha
      pt[:x] += pt[:vx] * (0.7 + 0.5 * v)
      pt[:y]  = pt[:base_y] + Math.sin(@tick * 0.03 + pt[:fase]) * 14
      if pt[:x] > w + 40
        iniciar(pt, sp, false)
        return
      end
      sp.bitmap = Sigil_FXGen.cuervo(Math.sin(@tick * pt[:flap] + pt[:fase]) > 0)
      poner(sp, pt[:x], pt[:y], pt[:op] * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam]

    when :succion
      cerca = 1.0 - pt[:r] / 330.0
      pt[:r]  -= 0.6 + cerca * 2.5
      pt[:th] += 0.012 + cerca * 0.06
      if pt[:r] < 14
        iniciar(pt, sp, false)
        return
      end
      a1 = [cerca * 6, 1.0].min
      a2 = [pt[:r] / 60.0, 1.0].min
      x  = @cx + Math.cos(pt[:th]) * pt[:r] * 1.25
      y  = @cy + Math.sin(pt[:th]) * pt[:r] * 0.75
      poner(sp, x, y, 255 * a1 * a2 * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam] * (0.35 + 0.65 * [pt[:r] / 150.0, 1.0].min)

    when :fragmento
      pt[:vida] -= 1
      pt[:fase] += 0.04
      pt[:y] -= pt[:vy]
      pt[:x] += Math.sin(pt[:fase]) * 0.4 + pt[:vx]
      if pt[:vida] <= 0 || pt[:y] < -10
        iniciar(pt, sp, false)
        return
      end
      t  = pt[:vida].to_f / pt[:vida_max]
      ed = 1.0 - t
      a  = [ed * 8, 1.0].min * [t * 3, 1.0].min
      tw = 0.6 + 0.4 * Math.sin(@tick * 0.1 + pt[:fase2])
      poner(sp, pt[:x], pt[:y], 255 * a * tw * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam]
      sp.angle = (pt[:ang] + @tick * 0.8) % 360

    when :polilla
      pt[:dir] += (rand - 0.5) * 0.35
      pt[:x] += Math.cos(pt[:dir]) * pt[:vel]
      pt[:y] += Math.sin(pt[:dir]) * pt[:vel] * 0.7
      pt[:x] += w + 30 if pt[:x] < -15
      pt[:x] -= w + 30 if pt[:x] > w + 15
      pt[:y] += h + 30 if pt[:y] < -15
      pt[:y] -= h + 30 if pt[:y] > h + 15
      aleteo = 0.35 + 0.65 * Math.sin(@tick * 0.9 + pt[:fase]).abs
      poner(sp, pt[:x], pt[:y], pt[:op] * inten)
      sp.zoom_x = pt[:tam] * aleteo
      sp.zoom_y = pt[:tam]

    when :fatuo
      pt[:vida] -= 1
      pt[:dir]  += Math.sin(@tick * 0.02 + pt[:fase]) * 0.05
      pt[:x]    += Math.cos(pt[:dir]) * pt[:vel]
      pt[:y]    += Math.sin(pt[:dir]) * pt[:vel] * 0.6
      if pt[:vida] <= 0 || pt[:x] < -30 || pt[:x] > w + 30 || pt[:y] < 60 || pt[:y] > h + 30
        iniciar(pt, sp, false)
        return
      end
      t  = pt[:vida].to_f / pt[:vida_max]
      ed = 1.0 - t
      a  = [ed * 6, 1.0].min * [t * 3, 1.0].min
      parp = 0.7 + 0.3 * Math.sin(@tick * 0.31 + pt[:fase2])
      poner(sp, pt[:x], pt[:y], 255 * a * parp * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam] * (0.85 + 0.25 * parp)

    when :espectro
      pt[:vida] -= 1
      pt[:fase] += 0.025
      pt[:x] += pt[:vx] + Math.sin(pt[:fase]) * 0.2
      pt[:y] += Math.sin(pt[:fase] * 1.7) * 0.5
      if pt[:vida] <= 0 || pt[:x] < -40 || pt[:x] > w + 40
        iniciar(pt, sp, false)
        return
      end
      t  = pt[:vida].to_f / pt[:vida_max]
      ed = 1.0 - t
      a  = [ed * 3, 1.0].min * [t * 3, 1.0].min
      poner(sp, pt[:x], pt[:y], pt[:op] * a * inten)
      sp.zoom_x = sp.zoom_y = pt[:tam]
      sp.mirror = pt[:vx] < 0

    when :grano
      v = @racha
      pt[:x] += pt[:vx] * v
      pt[:y] += pt[:vy] * v + Math.sin(@tick * 0.1 + pt[:fase]) * 0.8
      if pt[:x] > w + 10 || pt[:y] > h + 10 || pt[:y] < -10
        iniciar(pt, sp, false)
        return
      end
      poner(sp, pt[:x], pt[:y], pt[:op] * (0.5 + 0.5 * v) * inten)
    end
  end

  #----------------------------------------------------------------------------
  # Estrella fugaz del Eclipse
  #----------------------------------------------------------------------------
  def crear_fugaz
    @fugaz = Sprite.new(@viewport)
    @fugaz.bitmap = Sigil_FXGen.estela(96, 3, [255, 235, 255])
    @fugaz.mirror = true
    @fugaz.blend_type = 1
    @fugaz.z = 46
    @fugaz.opacity = 0
    @fugaz.ox = 48
    @fugaz.oy = 1
    @fugaz.angle = 27
    @fugaz_espera = 150 + rand(250)
    @fugaz_t = 0
    @fugaz_x = 0.0
    @fugaz_y = 0.0
  end

  def mover_fugaz
    return unless @fugaz
    inten = WeatherConfig::FX_INTENSIDAD * @fade
    if @fugaz_t > 0
      @fugaz_t -= 1
      ed  = 1.0 - @fugaz_t / 40.0
      env = Math.sin(Math::PI * ed)
      @fugaz_x -= 11.0
      @fugaz_y += 5.5
      poner(@fugaz, @fugaz_x, @fugaz_y, 255 * env * inten)
    else
      @fugaz.opacity = 0
      @fugaz_espera -= 1
      if @fugaz_espera <= 0
        @fugaz_t = 40
        @fugaz_x = Graphics.width * 0.55 + rand((Graphics.width * 0.45).to_i)
        @fugaz_y = rand(90)
        @fugaz_espera = 300 + rand(500)
      end
    end
  end

  #----------------------------------------------------------------------------
  def liberar
    @datos.each do |pt|
      pt[:estela].each { |e| e.dispose } if pt[:estela]
    end
    @sprites.each { |s| s.dispose }
    @fugaz.dispose if @fugaz
    @sprites = []
    @datos   = []
    @fugaz   = nil
    @modo    = nil
  end
end

#==============================================================================
# ■ Sigil_WeatherFX: Capas atmosféricas (niebla, rayos, brillos, eclipse) v3.0
#==============================================================================
class Sigil_WeatherFX
  MODOS = [:ceniza, :abismo, :inquisitorial, :eclipse, :yermo,
           :diluvio, :vendaval, :vacio, :calma, :espectral]

  # en_batalla = true: se dibujan también los "cuerpos" del cielo
  # (eclipse y grieta del Vacío). En el mapa solo si FX_CUERPOS_EN_MAPA = true.
  def initialize(viewport, en_batalla = false)
    @viewport = viewport
    @cuerpo   = en_batalla || WeatherConfig::FX_CUERPOS_EN_MAPA
    @modo     = nil
    @objetos  = []
    @rayos    = []
    @tick     = 0
    @fade     = 0.0
    @saliendo = false
    @roto     = false
  end

  def set_mode(mode)
    return if @roto
    unless MODOS.include?(mode)
      @saliendo = true if @modo
      return
    end
    if mode == @modo
      @saliendo = false
      return
    end
    begin
      liberar
      @modo     = mode
      @fade     = 0.0
      @saliendo = false
      @tick     = 0
      construir
    rescue => e
      @roto = true
      liberar
      Sigil_FXError.mostrar("Capas", e)
    end
  end

  def update
    return if @roto || !@modo
    begin
      @tick += 1
      if @saliendo
        @fade -= 1.0 / 30
        if @fade <= 0.0
          liberar
          return
        end
      elsif @fade < 1.0
        @fade += 1.0 / 45
        @fade = 1.0 if @fade > 1.0
      end

      case @modo
      when :ceniza        then animar_ceniza
      when :abismo        then animar_abismo
      when :inquisitorial then animar_inquisitorial
      when :eclipse       then animar_eclipse
      when :yermo         then animar_yermo
      when :diluvio       then animar_diluvio
      when :vendaval      then animar_vendaval
      when :vacio         then animar_vacio
      when :calma         then animar_calma
      when :espectral     then animar_espectral
      end
    rescue => e
      @roto = true
      liberar
      Sigil_FXError.mostrar("Capas", e)
    end
  end

  def dispose
    liberar
  end

  #----------------------------------------------------------------------------
  # Utilidades de capas
  #----------------------------------------------------------------------------
  def plano(bitmap, zoom, blend, z)
    pl = Plane.new(@viewport)
    pl.bitmap     = bitmap
    pl.zoom_x     = zoom
    pl.zoom_y     = zoom
    # La niebla con altura propia (104 px) se estira al alto real de la pantalla
    pl.zoom_y     = Graphics.height / 104.0 if bitmap.height == 104
    pl.blend_type = blend
    pl.z          = z
    pl.opacity    = 0
    @objetos << pl
    pl
  end

  def sprite_fx(bitmap, blend, z)
    sp = Sprite.new(@viewport)
    sp.bitmap     = bitmap
    sp.blend_type = blend
    sp.z          = z
    sp.opacity    = 0
    @objetos << sp
    sp
  end

  def vineta(color, z = 47)
    sp = sprite_fx(Sigil_FXGen.vineta(color), 0, z)
    sp.zoom_x = Graphics.width  / 136.0
    sp.zoom_y = Graphics.height / 104.0
    sp
  end

  def aplicar_op(obj, valor, con_intensidad = true)
    v = valor * @fade
    v *= WeatherConfig::FX_INTENSIDAD if con_intensidad
    v = 0 if v < 0
    v = 255 if v > 255
    obj.opacity = v.to_i
  end

  def scroll(plano, ox, oy)
    plano.ox = ox.to_i
    plano.oy = oy.to_i
  end

  #----------------------------------------------------------------------------
  # Construcción de cada clima
  #----------------------------------------------------------------------------
  def construir
    @objetos = []
    @rayos   = []
    @ox1 = @oy1 = @ox2 = @oy2 = 0.0
    g = Sigil_FXGen
    w = Graphics.width
    h = Graphics.height

    case @modo
    when :ceniza
      @p1 = plano(g.niebla(96, 96, [92, 72, 66], 3), 4, 0, 44)
      @p2 = plano(g.niebla(96, 96, [255, 120, 45], 8), 4, 1, 45)
      @s1 = sprite_fx(g.degradado_v(96, [255, 110, 30]), 1, 45)
      @s1.zoom_x = w / 4.0
      @s1.zoom_y = 2.2
      @s1.y = h - (96 * 2.2).to_i
      @v  = vineta([40, 6, 0])

    when :abismo
      @p1 = plano(g.niebla(96, 104, [150, 125, 215], 4, 0.45, 1.25), 4, 0, 44)
      @p2 = plano(g.niebla(96, 104, [205, 190, 255], 11, 0.60, 1.2), 4, 0, 45)
      @fl = sprite_fx(g.relleno([150, 110, 255]), 1, 46)
      @fl.zoom_x = w / 8.0
      @fl.zoom_y = h / 8.0
      @flash_op = 0.0
      @flash_t  = 180 + rand(200)
      @v  = vineta([22, 0, 40])

    when :inquisitorial
      haz = g.haz(48, 256, [255, 236, 150])
      6.times do |i|
        sp = sprite_fx(haz, 1, 44)
        sp.ox = 24
        sp.oy = 0
        sp.y  = -12
        sp.zoom_x = 1.3 + rand * 1.7
        sp.zoom_y = 2.5
        @rayos << { :sp => sp,
                    :x => w * (0.30 + i * 0.16) + rand(30),
                    :ang => -(14 + rand(14)),
                    :fase => rand * 6.28,
                    :op => 85 + rand(55) }
      end
      @sol = sprite_fx(g.orbe(48, [255, 250, 220], [255, 200, 80], 1.6), 1, 44)
      @sol.ox = 48
      @sol.oy = 48
      @sol.x  = (w * 0.85).to_i
      @sol.y  = -5
      @sol.zoom_x = @sol.zoom_y = 2.4
      @s1 = sprite_fx(g.degradado_v(96, [255, 238, 170], true), 1, 44)
      @s1.zoom_x = w / 4.0
      @s1.zoom_y = 2.6
      @p1 = plano(g.niebla(96, 96, [255, 235, 160], 6), 4, 1, 45)
      @v  = vineta([90, 50, 0])

    when :eclipse
      @p1 = plano(g.niebla(96, 96, [150, 70, 255], 5), 4, 1, 43)
      @p2 = plano(g.niebla(96, 96, [255, 80, 170], 9), 4, 1, 43)
      pos = WeatherConfig::FX_ECLIPSE_POS
      cx = (w * pos[0]).to_i
      cy = (h * pos[1]).to_i
      if WeatherConfig::FX_ECLIPSE_VISIBLE && @cuerpo
        @corona = sprite_fx(g.corona(192, 34, [255, 175, 240], [110, 45, 235]), 1, 44)
        @corona.ox = 96
        @corona.oy = 96
        @corona.x  = cx
        @corona.y  = cy
        @disco = sprite_fx(g.disco(34), 0, 45)
        @disco.ox = @disco.bitmap.width / 2
        @disco.oy = @disco.bitmap.height / 2
        @disco.x  = cx
        @disco.y  = cy
      end
      @v  = vineta([12, 0, 28])

    when :yermo
      @p1 = plano(g.niebla(96, 96, [225, 190, 130], 12), 5, 0, 44)
      @p2 = plano(g.niebla(96, 96, [240, 205, 140], 17), 6, 0, 45)
      @v  = vineta([80, 45, 10])

    when :diluvio
      @p1 = plano(g.niebla(96, 96, [38, 52, 72], 21), 4, 0, 44)
      @p2 = plano(g.niebla(96, 104, [135, 160, 190], 22, 0.50, 1.2), 4, 0, 45)
      @fl = sprite_fx(g.relleno([190, 215, 255]), 1, 46)
      @fl.zoom_x = w / 8.0
      @fl.zoom_y = h / 8.0
      @flash_op = 0.0
      @flash_t  = 150 + rand(250)
      @flash_2  = 0
      @trueno_t = 0
      @v  = vineta([4, 10, 24])

    when :vendaval
      @p1 = plano(g.niebla(96, 96, [52, 48, 62], 31), 4, 0, 44)
      @p2 = plano(g.niebla(96, 96, [175, 170, 190], 32), 5, 0, 45)
      @v  = vineta([18, 16, 30])

    when :vacio
      @p1 = plano(g.niebla(96, 96, [14, 0, 26], 41), 4, 0, 44)
      @p2 = plano(g.niebla(96, 96, [120, 60, 200], 42), 4, 1, 45)
      if @cuerpo
        pos = WeatherConfig::FX_VACIO_POS
        cx = (w * pos[0]).to_i
        cy = (h * pos[1]).to_i
        @remolino = sprite_fx(g.remolino(192, 30, [240, 225, 255], [95, 35, 210]), 1, 44)
        @remolino.ox = 96
        @remolino.oy = 96
        @remolino.x  = cx
        @remolino.y  = cy
        @nucleo = sprite_fx(g.disco(30), 0, 45)
        @nucleo.ox = @nucleo.bitmap.width / 2
        @nucleo.oy = @nucleo.bitmap.height / 2
        @nucleo.x  = cx
        @nucleo.y  = cy
      end
      @v  = vineta([0, 0, 0])

    when :calma
      @p1 = plano(g.niebla(96, 104, [175, 180, 192], 51, 0.30, 1.2), 4, 0, 44)
      @p2 = plano(g.niebla(96, 104, [215, 220, 232], 52, 0.50, 1.15), 4, 0, 45)
      @v  = vineta([18, 20, 26])

    when :espectral
      @p1 = plano(g.niebla(96, 96, [40, 175, 155], 61), 4, 1, 44)
      @p2 = plano(g.niebla(96, 104, [25, 80, 105], 62, 0.45, 1.2), 4, 0, 45)
      @v  = vineta([0, 18, 24])
    end
  end

  #----------------------------------------------------------------------------
  # Animación de cada clima (se ejecuta cada cuadro)
  #----------------------------------------------------------------------------
  def animar_ceniza
    t = @tick
    @ox1 += 0.8;  @oy1 -= 0.3
    @ox2 += 1.4;  @oy2 -= 0.7
    scroll(@p1, @ox1, @oy1)
    scroll(@p2, @ox2, @oy2)
    aplicar_op(@p1, 125 + 15 * Math.sin(t * 0.015))
    aplicar_op(@p2, 48 + 20 * Math.sin(t * 0.031))
    parpadeo = Math.sin(t * 0.21) * 0.5 + Math.sin(t * 0.53) * 0.3 + Math.sin(t * 0.097) * 0.2
    aplicar_op(@s1, 120 + 55 * parpadeo)
    aplicar_op(@v, 205 + 15 * Math.sin(t * 0.02))
  end

  def animar_abismo
    t = @tick
    @ox1 += 0.5
    @ox2 -= 0.9
    scroll(@p1, @ox1, 0)
    scroll(@p2, @ox2, 0)
    aplicar_op(@p1, 175 + 20 * Math.sin(t * 0.02))
    aplicar_op(@p2, 105 + 25 * Math.sin(t * 0.017 + 1.0))
    aplicar_op(@v, 215 + 20 * Math.sin(t * 0.013))
    if WeatherConfig::FX_DESTELLOS
      @flash_t -= 1
      if @flash_t <= 0 && @flash_op <= 0.0
        @flash_op = 75.0
        @flash_t  = 420 + rand(480)
      end
      @flash_op -= 2.2
      @flash_op = 0.0 if @flash_op < 0.0
    end
    aplicar_op(@fl, @flash_op)
  end

  def animar_inquisitorial
    t = @tick
    @rayos.each do |r|
      r[:sp].angle = r[:ang] + Math.sin(t * 0.008 + r[:fase]) * 2.0
      r[:sp].x     = (r[:x] + Math.sin(t * 0.006 + r[:fase]) * 14).to_i
      aplicar_op(r[:sp], r[:op] * (0.62 + 0.38 * Math.sin(t * 0.022 + r[:fase] * 1.7)))
    end
    aplicar_op(@sol, 150 + 30 * Math.sin(t * 0.025))
    aplicar_op(@s1, 95 + 18 * Math.sin(t * 0.03))
    @ox1 += 0.35
    @oy1 += 0.1
    scroll(@p1, @ox1, @oy1)
    aplicar_op(@p1, 55 + 10 * Math.sin(t * 0.02))
    aplicar_op(@v, 120 + 10 * Math.sin(t * 0.017))
  end

  def animar_eclipse
    t = @tick
    @oy1 -= 0.9
    @ox1 += Math.sin(t * 0.02) * 0.8
    @ox2 -= 0.6
    @oy2 -= 0.5
    scroll(@p1, @ox1, @oy1)
    scroll(@p2, @ox2, @oy2)
    aplicar_op(@p1, 105 + 20 * Math.sin(t * 0.018))
    aplicar_op(@p2, 70 + 20 * Math.sin(t * 0.026 + 2.0))
    if @corona
      pul = Math.sin(t * 0.035)
      @corona.angle = (t * 0.15) % 360
      @corona.zoom_x = @corona.zoom_y = 1.0 + 0.05 * pul
      aplicar_op(@corona, 225 + 30 * pul)
      aplicar_op(@disco, 255, false)
    end
    aplicar_op(@v, 205 + 10 * Math.sin(t * 0.02))
  end

  def animar_yermo
    r = Sigil_FXGen.racha(@tick)
    @ox1 += 3.2 * r
    @oy1 += 0.3
    @ox2 += 8.0 * r
    @oy2 += 0.8
    scroll(@p1, @ox1, @oy1)
    scroll(@p2, @ox2, @oy2)
    aplicar_op(@p1, 90 + 35 * r)
    aplicar_op(@p2, 70 + 55 * r)
    aplicar_op(@v, 120)
  end

  def animar_diluvio
    t = @tick
    @ox1 += 1.4
    @oy1 += 0.5
    @ox2 -= 0.9
    scroll(@p1, @ox1, @oy1)
    scroll(@p2, @ox2, 0)
    aplicar_op(@p1, 135 + 15 * Math.sin(t * 0.017))
    aplicar_op(@p2, 150 + 20 * Math.sin(t * 0.021 + 1.0))
    aplicar_op(@v, 200 + 15 * Math.sin(t * 0.014))
    if WeatherConfig::FX_DESTELLOS
      @flash_t -= 1
      if @flash_t <= 0 && @flash_op <= 0.0
        @flash_op = 120.0
        @flash_2  = 9 + rand(5)
        @flash_t  = 300 + rand(500)
        @trueno_t = 26 + rand(18)
      end
      if @flash_2 > 0
        @flash_2 -= 1
        @flash_op = 95.0 if @flash_2 == 0
      end
      if @trueno_t > 0
        @trueno_t -= 1
        if @trueno_t == 0 && WeatherConfig::FX_TRUENOS
          (RPG::SE.new("Thunder1", 55, 85).play rescue nil)
        end
      end
      @flash_op -= 11.0
      @flash_op = 0.0 if @flash_op < 0.0
    end
    aplicar_op(@fl, @flash_op)
  end

  def animar_vendaval
    r = Sigil_FXGen.racha(@tick)
    @ox1 += 2.6 * r
    @oy1 += 0.2
    @ox2 += 7.0 * r
    @oy2 += 0.5
    scroll(@p1, @ox1, @oy1)
    scroll(@p2, @ox2, @oy2)
    aplicar_op(@p1, 125 + 25 * r)
    aplicar_op(@p2, 50 + 35 * r)
    aplicar_op(@v, 150)
  end

  def animar_vacio
    t = @tick
    @ox1 += 0.35
    @oy1 -= 0.25
    @ox2 -= 0.7
    @oy2 += 0.4
    scroll(@p1, @ox1, @oy1)
    scroll(@p2, @ox2, @oy2)
    aplicar_op(@p1, 150 + 20 * Math.sin(t * 0.012))
    aplicar_op(@p2, 40 + 18 * Math.sin(t * 0.03))
    if @remolino
      pul = Math.sin(t * 0.04)
      @remolino.angle = (t * -0.9) % 360
      @remolino.zoom_x = @remolino.zoom_y = 1.0 + 0.06 * pul
      aplicar_op(@remolino, 215 + 35 * pul)
      aplicar_op(@nucleo, 255, false)
    end
    aplicar_op(@v, 235 + 15 * Math.sin(t * 0.017))
  end

  def animar_calma
    t = @tick
    @ox1 += 0.5
    @ox2 -= 0.35
    scroll(@p1, @ox1, 0)
    scroll(@p2, @ox2, 0)
    aplicar_op(@p1, 140 + 15 * Math.sin(t * 0.01))
    aplicar_op(@p2, 110 + 15 * Math.sin(t * 0.013 + 2.0))
    aplicar_op(@v, 170 + 10 * Math.sin(t * 0.011))
  end

  def animar_espectral
    t = @tick
    @oy1 -= 0.5
    @ox1 += Math.sin(t * 0.015) * 0.6
    @ox2 -= 0.5
    scroll(@p1, @ox1, @oy1)
    scroll(@p2, @ox2, 0)
    aplicar_op(@p1, 70 + 20 * Math.sin(t * 0.02))
    aplicar_op(@p2, 100 + 15 * Math.sin(t * 0.017 + 1.0))
    aplicar_op(@v, 205 + 10 * Math.sin(t * 0.013))
  end

  #----------------------------------------------------------------------------
  def liberar
    @objetos.each { |o| o.dispose }
    @objetos = []
    @rayos   = []
    @corona   = nil
    @disco    = nil
    @remolino = nil
    @nucleo   = nil
    @modo     = nil
  end
end

#==============================================================================
# ■ Sigil_FXError: si algo falla en los efectos visuales, se apagan solos y
#   avisan una vez (el clima en sí -daño, boosts, turnos- sigue funcionando).
#==============================================================================
module Sigil_FXError
  def self.mostrar(donde, e)
    return if $sigil_fx_error_mostrado
    $sigil_fx_error_mostrado = true
    linea = e.backtrace ? e.backtrace[0].to_s : ""
    msgbox("MODULO_CLIMAS - efectos visuales (#{donde}):\n#{e.message}\n#{linea}\n\n" +
           "Los efectos visuales se desactivan; el resto del clima sigue funcionando.")
  end
end

#==============================================================================
# ■ Fondo Atmosférico de Clima en Batalla (Graphics/Pictures/clima_*.png)
#==============================================================================
class Sprite_ClimaBackground < Sprite
  def initialize(viewport)
    super(viewport)
    self.z = 2
    self.visible = false
    @current_file = nil
  end

  def update_weather_bg(weather_key)
    return hide_bg unless weather_key
    cfg = WeatherConfig::CLIMAS[weather_key]
    return hide_bg unless cfg && cfg[:bg_file]

    file = cfg[:bg_file]
    return hide_bg if @fallidos && @fallidos[file]
    if @current_file != file
      @current_file = file
      begin
        self.bitmap = Cache.picture(file)
        self.opacity = 220
        self.visible = true
      rescue
        @fallidos ||= {}
        @fallidos[file] = true
        hide_bg
      end
    end
  end

  def hide_bg
    self.visible = false
    @current_file = nil
  end
end

#==============================================================================
# ■ Inyección en Spriteset_Map y Spriteset_Battle
#==============================================================================
class Spriteset_Map
  alias sigil_weather_map_create_viewports create_viewports unless method_defined?(:sigil_weather_map_create_viewports)
  def create_viewports
    sigil_weather_map_create_viewports
    @sigil_fx = Sigil_WeatherFX.new(@viewport2)
    @sigil_particles = Sigil_EmberSystem.new(@viewport2)
  end

  alias sigil_weather_map_update update unless method_defined?(:sigil_weather_map_update)
  def update
    sigil_weather_map_update
    fx = WeatherManager.current_fx
    if @sigil_fx
      @sigil_fx.set_mode(fx)
      @sigil_fx.update
    end
    @sigil_particles.update(fx) if @sigil_particles
  end

  alias sigil_weather_map_dispose dispose unless method_defined?(:sigil_weather_map_dispose)
  def dispose
    @sigil_fx.dispose if @sigil_fx
    @sigil_particles.dispose if @sigil_particles
    sigil_weather_map_dispose
  end
end

class Spriteset_Battle
  alias sigil_weather_create_viewports create_viewports unless method_defined?(:sigil_weather_create_viewports)
  def create_viewports
    sigil_weather_create_viewports
    @weather = Spriteset_Weather.new(@viewport2)
    @sigil_fx = Sigil_WeatherFX.new(@viewport2, true)
    @sigil_particles = Sigil_EmberSystem.new(@viewport2, true)
    @clima_bg = Sprite_ClimaBackground.new(@viewport1)
  end

  alias sigil_weather_update update unless method_defined?(:sigil_weather_update)
  def update
    sigil_weather_update
    if @weather && $game_troop && $game_troop.screen
      @weather.type  = $game_troop.screen.weather_type
      @weather.power = $game_troop.screen.weather_power
      @weather.ox    = 0
      @weather.oy    = 0
      @weather.update
    end
    fx = WeatherManager.current_fx
    @sigil_fx.set_mode(fx) if @sigil_fx
    @sigil_fx.update if @sigil_fx
    @sigil_particles.update(fx) if @sigil_particles
    @clima_bg.update_weather_bg(WeatherManager.current) if @clima_bg
  end

  alias sigil_weather_dispose dispose unless method_defined?(:sigil_weather_dispose)
  def dispose
    @weather.dispose if @weather
    @sigil_fx.dispose if @sigil_fx
    @sigil_particles.dispose if @sigil_particles
    @clima_bg.dispose if @clima_bg
    sigil_weather_dispose
  end
end

#==============================================================================
# ■ WeatherManager: Gestor Global
#==============================================================================
module WeatherManager
  @current_weather = nil
  @weather_turns   = 0
  @es_del_mapa     = false

  def self.current
    @current_weather
  end

  def self.turns_left
    @weather_turns
  end

  def self.del_mapa?
    @es_del_mapa
  end

  def self.current_fx
    return nil unless @current_weather
    cfg = WeatherConfig::CLIMAS[@current_weather]
    cfg ? cfg[:fx_mode] : nil
  end

  def self.set(weather_symbol, turns = WeatherConfig::DURACION_DEFAULT, es_mapa = false)
    key = weather_symbol.to_sym
    return unless WeatherConfig::CLIMAS.key?(key)
    @current_weather = key
    @weather_turns   = turns
    @es_del_mapa     = es_mapa
    @ultimo_cambio_turno = (SceneManager.scene_is?(Scene_Battle) && $game_troop) ? $game_troop.turn_count : nil

    cfg = WeatherConfig::CLIMAS[key]
    cfg[:se_invocacion].play rescue nil

    if SceneManager.scene_is?(Scene_Battle)
      log = SceneManager.scene.instance_variable_get(:@log_window)
      if log
        log.add_text("¡ANOMALÍA: #{cfg[:nombre].upcase}!")
        log.add_text("→ #{cfg[:resumen]}")
        log.wait if log.respond_to?(:wait)
        log.clear
      end
    end

    aplicar_efectos_visuales
  end

  def self.clear
    return unless @current_weather
    if SceneManager.scene_is?(Scene_Battle)
      log = SceneManager.scene.instance_variable_get(:@log_window)
      log.add_text("El clima opresivo se ha disipado.") if log
    end
    @current_weather = nil
    @weather_turns   = 0
    @es_del_mapa     = false
    limpiar_efectos_visuales
  end

  def self.decrement_turn
    return unless @current_weather
    return if @es_del_mapa
    @weather_turns -= 1
    clear if @weather_turns <= 0
  end

  def self.ejecutar_efecto_turno
    return unless @current_weather
    cfg = WeatherConfig::CLIMAS[@current_weather]
    return unless cfg

    if cfg[:efecto_turno]
      if $game_party
        miembros = WeatherConfig::EFECTOS_A_RESERVAS ? $game_party.all_members : $game_party.battle_members
        miembros.each { |m| cfg[:efecto_turno].call(m) if m && m.alive? }
      end
      if $game_troop
        $game_troop.members.each { |e| cfg[:efecto_turno].call(e) if e.alive? }
      end
    end
  end

  def self.modificador_dano(tipo_ataque)
    return 1.0 unless @current_weather && tipo_ataque
    cfg = WeatherConfig::CLIMAS[@current_weather]
    return 1.0 unless cfg

    if cfg[:tipo_boost] == tipo_ataque
      return cfg[:boost_rate]
    elsif cfg[:tipo_debil] == tipo_ataque
      return cfg[:debil_rate]
    elsif cfg[:mods_extra] && cfg[:mods_extra][tipo_ataque]
      return cfg[:mods_extra][tipo_ataque]
    end
    1.0
  end

  #--------------------------------------------------------------------------
  # v3.3: valoración de climas para la IA enemiga
  #--------------------------------------------------------------------------
  def self.es_del_mapa?
    @es_del_mapa
  end

  def self.turnos_desde_cambio
    return 999 unless @ultimo_cambio_turno && $game_troop
    $game_troop.turn_count - @ultimo_cambio_turno
  end

  def self.mult_de_tipo(cfg, tipo)
    return 1.0 unless cfg && tipo
    if cfg[:tipo_boost] == tipo
      cfg[:boost_rate]
    elsif cfg[:tipo_debil] == tipo
      cfg[:debil_rate]
    elsif cfg[:mods_extra] && cfg[:mods_extra][tipo]
      cfg[:mods_extra][tipo]
    else
      1.0
    end
  end

  # Cuánto favorece (+) o perjudica (-) el clima a un monstruo, según los
  # tipos de sus ataques y sus efectos por turno. Escala: 0.25 = +28% aprox.
  def self.valor_para(cfg, battler, ataques)
    return 0.0 unless cfg && battler
    tipos = ataques.map { |sk| EnemyAI.tipo_de(sk) }.compact
    if tipos.empty?
      tipos = battler.respond_to?(:monster_types) ? battler.monster_types : []
    end
    mult = tipos.empty? ? 1.0 : tipos.inject(0.0) { |a, t| a + mult_de_tipo(cfg, t) } / tipos.size
    extra = 0.0
    if cfg[:ia_valor] && battler.respond_to?(:monster_types)
      extra = cfg[:ia_valor].call(battler).to_f
    end
    Math.log([mult, 0.05].max) + WeatherConfig::IA_HORIZONTE * extra
  end

  def self.ia_conviene?(enemigo, rival, clima, opciones)
    cfg = WeatherConfig::CLIMAS[clima]
    return false unless cfg
    return false if clima == @current_weather
    return false if @current_weather && @es_del_mapa
    return false if turnos_desde_cambio < WeatherConfig::IA_ENFRIAMIENTO

    mis_ataques = opciones.select { |sk| EnemyAI.dano_hp?(sk) }
    sus_ataques = []
    if rival && rival.respond_to?(:skills)
      sus_ataques = rival.skills.compact.select { |sk| EnemyAI.dano_hp?(sk) }
    end

    mio   = valor_para(cfg, enemigo, mis_ataques)
    suyo  = valor_para(cfg, rival, sus_ataques)
    return false if mio < 0.0
    dif = mio - suyo
    return false if dif < WeatherConfig::IA_UMBRAL

    actual = cfg_actual
    if actual
      dif_actual = valor_para(actual, enemigo, mis_ataques) - valor_para(actual, rival, sus_ataques)
      return false if dif < dif_actual + WeatherConfig::IA_MEJORA_MIN
    end
    true
  rescue
    false
  end

  #--------------------------------------------------------------------------
  # v3.1: ayudas para los beneficios extra de cada clima
  #--------------------------------------------------------------------------
  def self.log_batalla(texto)
    if SceneManager.scene_is?(Scene_Battle)
      log = SceneManager.scene.instance_variable_get(:@log_window)
      log.add_text(texto) if log
    end
  end

  def self.cfg_actual
    return nil unless @current_weather
    WeatherConfig::CLIMAS[@current_weather]
  end

  def self.en_combate?
    $game_party && $game_party.in_battle
  end

  # Estadísticas (VEL, DEF...). Solo dentro de combate.
  def self.modificar_param(battler, param_id, valor)
    cfg = cfg_actual
    return valor unless cfg && cfg[:mod_param]
    return valor unless en_combate? && battler.respond_to?(:monster_types)
    return valor if @mod_ocupado
    @mod_ocupado = true
    begin
      resultado = cfg[:mod_param].call(battler, param_id, valor)
    ensure
      @mod_ocupado = false
    end
    resultado || valor
  end

  # Acierto, esquiva, etc. Solo dentro de combate.
  def self.modificar_xparam(battler, xparam_id, valor)
    cfg = cfg_actual
    return valor unless cfg && cfg[:mod_xparam]
    return valor unless en_combate? && battler.respond_to?(:monster_types)
    return valor if @mod_ocupado
    @mod_ocupado = true
    begin
      resultado = cfg[:mod_xparam].call(battler, xparam_id, valor)
    ensure
      @mod_ocupado = false
    end
    resultado || valor
  end

  # Ventajas / desventajas de tipo (antes del bono del clima)
  def self.modificar_tasa(user, target, item, tasa)
    cfg = cfg_actual
    return tasa unless cfg && cfg[:mod_tasa]
    resultado = cfg[:mod_tasa].call(user, target, item, tasa)
    resultado || tasa
  end

  def self.aplicar_efectos_visuales
    return unless @current_weather
    cfg = WeatherConfig::CLIMAS[@current_weather]
    return unless cfg

    # v3.0: la ceniza ahora la dibujan Sigil_EmberSystem / Sigil_WeatherFX
    # (copos y brasas propios), así que ya no se usa la nieve nativa del motor.
    w_type  = :none
    w_power = 0

    if $game_map && $game_map.screen
      $game_map.screen.start_tint(cfg[:tono_pantalla], 0) rescue nil
      $game_map.screen.change_weather(w_type, w_power, 0) rescue nil
    end

    if $game_troop && $game_troop.screen
      $game_troop.screen.start_tint(cfg[:tono_pantalla], 0) rescue nil
      $game_troop.screen.change_weather(w_type, w_power, 0) rescue nil
    end
  end

  def self.limpiar_efectos_visuales
    if $game_map && $game_map.screen
      $game_map.screen.start_tint(Tone.new(0, 0, 0, 0), 20) rescue nil
      $game_map.screen.change_weather(:none, 0, 20) rescue nil
    end
    if $game_troop && $game_troop.screen
      $game_troop.screen.start_tint(Tone.new(0, 0, 0, 0), 20) rescue nil
      $game_troop.screen.change_weather(:none, 0, 20) rescue nil
    end
  end
end

#==============================================================================
# ■ Integración de Mapa y Batallas
#==============================================================================
class Game_Map
  alias clima_game_map_setup setup unless method_defined?(:clima_game_map_setup)
  def setup(map_id)
    clima_game_map_setup(map_id)
    verificar_clima_mapa
  end

  def verificar_clima_mapa
    if note =~ WeatherConfig::MAP_TAG_CLIMA
      clima_sym = $1.strip.downcase.to_sym
      WeatherManager.set(clima_sym, 99, true)
    else
      WeatherManager.clear if WeatherManager.del_mapa?
    end
  end
end

class Scene_Battle < Scene_Base
  alias clima_turn_start turn_start unless method_defined?(:clima_turn_start)
  def turn_start
    clima_turn_start
    if WeatherManager.current
      cfg = WeatherConfig::CLIMAS[WeatherManager.current]
      if cfg && @log_window
        if WeatherManager.del_mapa?
          @log_window.add_text("══ Clima: #{cfg[:nombre]} ══")
        else
          @log_window.add_text("══ Clima: #{cfg[:nombre]} (#{WeatherManager.turns_left}T) ══")
        end
        @log_window.wait if @log_window.respond_to?(:wait)
      end
    end
  end

  alias clima_turn_end turn_end unless method_defined?(:clima_turn_end)
  def turn_end
    WeatherManager.ejecutar_efecto_turno
    WeatherManager.decrement_turn
    clima_turn_end
  end

  alias clima_battle_start start unless method_defined?(:clima_battle_start)
  def start
    clima_battle_start
    verificar_clima_al_iniciar_batalla
  end

  def verificar_clima_al_iniciar_batalla
    if $game_map && $game_map.note =~ WeatherConfig::MAP_TAG_CLIMA
      clima_sym = $1.strip.downcase.to_sym
      WeatherManager.set(clima_sym, 99, true)
    end
  end

  alias clima_terminate terminate unless method_defined?(:clima_terminate)
  def terminate
    clima_terminate
    if $game_map && $game_map.respond_to?(:verificar_clima_mapa)
      $game_map.verificar_clima_mapa
    end
  end
end

#==============================================================================
# ■ Ganchos de estadísticas por clima (v3.1)
#==============================================================================
class Game_BattlerBase
  alias clima_param param unless method_defined?(:clima_param)
  def param(param_id)
    valor = clima_param(param_id)
    WeatherManager.modificar_param(self, param_id, valor)
  end

  alias clima_xparam xparam unless method_defined?(:clima_xparam)
  def xparam(xparam_id)
    valor = clima_xparam(xparam_id)
    WeatherManager.modificar_xparam(self, xparam_id, valor)
  end
end

class Game_Battler < Game_BattlerBase
  alias clima_item_element_rate item_element_rate unless method_defined?(:clima_item_element_rate)
  def item_element_rate(user, item)
    tasa_base = clima_item_element_rate(user, item)
    return tasa_base unless item.is_a?(RPG::Skill)
    tasa_base = WeatherManager.modificar_tasa(user, self, item, tasa_base)
    
    tipo_atacante = MonsterTypes.skill_element(item)
    return tasa_base unless tipo_atacante

    multiplicador_clima = WeatherManager.modificador_dano(tipo_atacante)
    
    if multiplicador_clima > 1.0 && SceneManager.scene_is?(Scene_Battle)
      log = SceneManager.scene.instance_variable_get(:@log_window)
      log.add_text("¡El clima potencia #{tipo_atacante}!") if log
    elsif multiplicador_clima < 1.0 && SceneManager.scene_is?(Scene_Battle)
      log = SceneManager.scene.instance_variable_get(:@log_window)
      log.add_text("¡El clima debilita #{tipo_atacante}!") if log
    end

    tasa_base * multiplicador_clima
  end
end

class Scene_Battle < Scene_Base
  alias clima_use_item use_item unless method_defined?(:clima_use_item)
  def use_item
    item = @subject.current_action.item
    clima_use_item
    if item && item.is_a?(RPG::Skill) && item.note =~ WeatherConfig::TAG_CLIMA
      clima_invocado = $1.strip.downcase.to_sym
      WeatherManager.set(clima_invocado, WeatherConfig::DURACION_DEFAULT, false)
    end
  end
end

module EnemyAI
  class << self
    alias clima_elegir_habilidad elegir_habilidad unless method_defined?(:clima_elegir_habilidad)
  end

  # Clima que invoca una habilidad ([invoca_clima:X]), o nil si no invoca ninguno
  def self.clima_de(skill)
    if skill.is_a?(RPG::Skill) && skill.note =~ WeatherConfig::TAG_CLIMA
      return $1.strip.downcase.to_sym
    end
    nil
  end

  # v3.3: las habilidades de clima solo se ofrecen a la IA si el clima le
  # conviene (ver WeatherManager.ia_conviene?). Si ninguna conviene, se quitan.
  def self.elegir_habilidad(enemy, opciones)
    opciones_usar = opciones
    unless WeatherConfig::IA_USAR_CLIMAS
      opciones_usar = opciones.reject { |sk| clima_de(sk) }
    else
      rival = objetivo_probable
      opciones_usar = opciones.reject do |sk|
        c = clima_de(sk)
        c && !WeatherManager.ia_conviene?(enemy, rival, c, opciones)
      end
    end
    clima_elegir_habilidad(enemy, opciones_usar)
  end
end

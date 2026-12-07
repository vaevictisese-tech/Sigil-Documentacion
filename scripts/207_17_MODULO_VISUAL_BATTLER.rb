# [v6.3 - 06/12/2026] MODULO_VISUAL_BATTLER - Edición Arena de Pedestales Rúnicos
#==============================================================================
# ■ MODULO_VISUAL_BATTLER
#------------------------------------------------------------------------------
# QUÉ HACE
#   Dibuja y anima a los monstruos de combate: respiración, embestidas,
#   retroceso, brillo dorado de PH lleno, sombras, números flotantes, cámara,
#   hit-stop, destellos y partículas ambientales.
#
# CÓMO CALIBRAR
#   Todo lo ajustable está en el módulo VisualBattlerConfig, justo debajo de
#   este encabezado. No hace falta tocar nada del código que viene después.
#
# NOVEDAD v6.3
#   - Captura automática de cambios directos de hp durante el combate (por
#     ejemplo Drenadoras, Erupción Fatuas, Marea Vital y Sobrecarga Psíquica,
#     que hacen hp = o hp -= sin pasar por item_apply ni regenerate_hp).
#     Baja de HP: número residual con POPUP_COLOR_DIRECTO_DANO. Suba: verde con +.
#   - No se duplica con ataques, pociones, quemadura o veneno: esos caminos
#     activan un contador temporal (vb_ignorar_hp_directo) mientras actúan.
#   - No salta al iniciar la batalla, al curar con recover_all, en setup de
#     actores ni durante la pantalla de victoria o derrota.
#
# CORRECCIÓN v6.2
#   - Números de daño sobre el aliado cuando el enemigo golpea: ahora hay un
#     respaldo en Window_BattleLog (daño, curación, fallo y esquiva) con una
#     bandera por battler que evita duplicados con item_apply.
#   - Si otro script (relevos) redefine item_apply en Game_Actor, el módulo lo
#     engancha también al iniciar el combate.
#   - Los números en cola de un actor sin sprite propio se reenvían al sprite
#     visible del aliado (relevo de monstruo).
#   - Capa z de los números flotantes subida a 9999.
#
# CORRECCIÓN v6.1
#   - Arreglado RangeError al ser golpeado: el zoom de cámara se acumulaba en
#     sprites sin monstruo. Ahora la cámara solo mueve sprites con monstruo y
#     restaura su posición limpia en cada frame.
#
# NOVEDADES DE LA v6.0
#   - Panel de calibración completo (posiciones, zoom, sombras, animaciones,
#     números flotantes, cámara, hit-stop, sacudidas y partículas).
#   - Game_Enemy#screen_x y screen_y devuelven la posición real del pedestal,
#     así las animaciones de habilidades nacen sobre el monstruo.
#   - Las animaciones Cabeza, Centro y Pies se miden sobre el cuerpo visible.
#   - Números flotantes: daño, crítico, residual (veneno, quemadura), curación
#     y fallo, con borde negro grueso, salto y rebote.
#   - Zoom de cámara sutil al atacar, hit-stop y destello al conectar golpes.
#   - Sombra del aliado más oscura, pegada a los pies y con z seguro.
#   - Jefes: zoom automático que no se sale por arriba ni tapa el HUD.
#   - Partículas de ceniza flotando en la arena (livianas).
#
# ETIQUETAS QUE USA ESTE SCRIPT (siempre con corchetes cuadrados)
#
#   [boss]  o  [jefe]
#       Ubicación : Base de datos, pestaña Enemigos, caja Notas.
#       Para qué  : el enemigo usa BOSS_ZOOM y la posición de jefe
#                   (BOSS_POS_X y BOSS_POS_Y).
#       Ejemplo   : [boss]
#
#   [zoom:X.X]  o  [escala:X.X]
#       Ubicación : Base de datos, pestaña Enemigos, caja Notas.
#       Para qué  : escala exacta de ese enemigo. Si la usás, el ajuste
#                   automático de jefes no la modifica.
#       Ejemplo   : [zoom:1.15]
#
#   [offset_x:N]
#       Ubicación : Base de datos, pestaña Enemigos, caja Notas.
#       Para qué  : mueve al enemigo en horizontal (+ derecha, - izquierda).
#       Ejemplo   : [offset_x:-12]
#
#   [offset_y:N]
#       Ubicación : Base de datos, pestaña Enemigos, caja Notas.
#       Para qué  : mueve al enemigo en vertical (+ baja, - sube).
#       Ejemplo   : [offset_y:6]
#
#   [battler:Nombre]  o  [grafico:Nombre]
#       Ubicación : Base de datos, pestaña Actores, caja Notas.
#       Para qué  : fuerza el archivo de Graphics/Battlers que usa ese actor
#                   cuando es el monstruo del jugador.
#       Ejemplo   : [battler:Rockya]
#
#   [actor:ID]
#       Ubicación : Base de datos, pestaña Enemigos, caja Notas.
#       Para qué  : enlaza al enemigo con un actor para copiar su gráfico y
#                   tono cuando ese actor pelea de aliado.
#       Ejemplo   : [actor:3]
#
#   [color_dano:R,G,B]   (NUEVA en v6.0)
#       Ubicación : Base de datos, pestaña Estados, caja Notas.
#       Para qué  : color del número flotante cuando ese estado causa daño
#                   residual al final del turno. Valores de 0 a 255.
#       Ejemplo   : [color_dano:255,110,40]
#
#   [sombra:X.X]   (NUEVA en v6.0)
#       Ubicación : Base de datos, pestaña Enemigos o Actores, caja Notas.
#       Para qué  : multiplica el ancho de la sombra de ese monstruo.
#       Ejemplo   : [sombra:1.3]
#
# PARA OTROS SCRIPTS (números flotantes manuales)
#   VisualBattler.popup_dano(battler, cantidad, critico)
#   VisualBattler.popup_residual(battler, cantidad, id_de_estado)
#   VisualBattler.popup_cura(battler, cantidad)
#   VisualBattler.popup_texto(battler, "Texto")
#   battler.vb_sin_hp_directo { ... }   (cambios de hp dentro del bloque no
#                                        generan número automático)
#
# ORDEN EN EL EDITOR: colocar AL FINAL de todos los scripts (debajo de CLIMAS).
#==============================================================================

module VisualBattlerConfig

  #============================================================================
  # 1) MODO GENERAL
  #============================================================================
  MODO_VISUAL          = :battler   # :battler (completo) o :medallon
  MIRROR               = true       # El aliado mira hacia la derecha

  # Punto de apoyo (los pies) del sprite:
  #   :lienzo = borde inferior del bitmap (así funcionaba hasta la v5.6)
  #   :real   = última fila con píxeles visibles. Probalo si tus battlers
  #             tienen espacio transparente abajo y se ven flotando.
  ANCLAJE_PIES         = :lienzo

  #============================================================================
  # 2) POSICIÓN Y ZOOM (X, Y y escala de cada monstruo)
  #============================================================================
  # --- Aliado (Pedestal Celeste, primer plano). Battler de 200x200 ---
  POS_X                = 214        # Centro del pedestal celeste
  POS_Y                = 388        # Superficie de apoyo de piedra
  ACTOR_ZOOM           = 1.00       # Escala base del aliado

  # --- Enemigo normal (Pedestal Carmesí, plano medio). Battler de 200x200 ---
  ENEMIGO_POS_X        = 444        # Centro del pedestal carmesí
  ENEMIGO_POS_Y        = 230        # Superficie de apoyo de piedra
  ENEMIGO_ZOOM         = 0.90       # Perspectiva de profundidad
  FORZAR_PISO_ENEMIGO  = true       # Ignora la posición de la base de datos

  # --- Jefes (enemigos con la etiqueta [boss] o [jefe]). Battler de 256x256 ---
  BOSS_POS_X           = 444        # Centro del pedestal para jefes
  BOSS_POS_Y           = 230        # Superficie de apoyo para jefes
  BOSS_ZOOM            = 0.88       # 256 x 0.88 = 225 px, más imponente que 180 px
  BOSS_AUTO_AJUSTE     = true       # Reduce el zoom si el jefe se saldría por arriba
  BOSS_MARGEN_SUPERIOR = 10         # Píxeles libres que debe respetar arriba
  BOSS_ZONA_HUD_X      = 215        # Ancho de la caja de estado (arriba a la izquierda)
  BOSS_ZONA_HUD_Y      = 112        # Alto de la caja de estado

  #============================================================================
  # 3) SOMBRAS SOBRE LA PIEDRA
  #============================================================================
  SHOW_SHADOW          = true
  SOMBRA_SEGUIR_PIES   = true       # La sombra va a los pies reales del dibujo
  SOMBRA_Z_MIN         = 20         # Z mínimo para que el fondo nunca la tape

  # --- Sombra del aliado (más oscura y marcada: está en primer plano) ---
  SOMBRA_ALIADO_OFFSET_X   = 0      # Mueve la sombra (+ derecha, - izquierda)
  SOMBRA_ALIADO_OFFSET_Y   = 3      # Mueve la sombra (+ baja, - sube)
  SOMBRA_ALIADO_ESCALA     = 1.25   # Ancho respecto al cuerpo (1.0 = igual de ancho)
  SOMBRA_ALIADO_APLANADO   = 0.65   # Alto respecto al ancho (más bajo = más plana)
  SOMBRA_ALIADO_OPACIDAD   = 225    # 0 a 255

  # --- Sombra del enemigo (más suave: está más lejos) ---
  SOMBRA_ENEMIGO_OFFSET_X  = 0
  SOMBRA_ENEMIGO_OFFSET_Y  = 0
  SOMBRA_ENEMIGO_ESCALA    = 1.20
  SOMBRA_ENEMIGO_APLANADO  = 0.55
  SOMBRA_ENEMIGO_OPACIDAD  = 150

  #============================================================================
  # 4) ANIMACIONES DE HABILIDADES (dónde nacen)
  #    Cabeza, Centro y Pies de la base de datos se miden sobre el cuerpo
  #    visible del monstruo. Estos offsets se suman encima.
  #============================================================================
  ANIM_USAR_CAJA_VISIBLE = true     # false = usa el cálculo original de VX Ace
  ANIM_ALIADO_OFFSET_X   = 0        # + derecha, - izquierda
  ANIM_ALIADO_OFFSET_Y   = 0        # + baja, - sube
  ANIM_ENEMIGO_OFFSET_X  = 0
  ANIM_ENEMIGO_OFFSET_Y  = 0

  #============================================================================
  # 5) NÚMEROS FLOTANTES DE DAÑO, CURACIÓN Y ESTADOS
  #============================================================================
  POPUP_ACTIVOS            = true
  POPUP_FUENTE             = nil    # nil = fuente por defecto. Ej: ["Georgia"]
  POPUP_GROSOR_BORDE       = 2      # Grosor del borde negro en píxeles
  POPUP_COLOR_BORDE        = Color.new(0, 0, 0, 255)

  # --- Dónde aparecen (relativo al cuerpo del monstruo) ---
  # El número nace a esta fracción de la altura del cuerpo medida desde los
  # pies: 0.0 = en los pies, 1.0 = en la cabeza.
  POPUP_ALTURA_CUERPO      = 0.55
  POPUP_ALIADO_OFFSET_X    = 0      # + derecha, - izquierda
  POPUP_ALIADO_OFFSET_Y    = 0      # + baja, - sube
  POPUP_ENEMIGO_OFFSET_X   = 0
  POPUP_ENEMIGO_OFFSET_Y   = 0
  # Seguridad: el número nunca pasa de estos márgenes de la ventana, aunque
  # el salto lo lleve más arriba (importante para el enemigo en Y 230).
  POPUP_LIMITE_SUPERIOR    = 14
  POPUP_LIMITE_LATERAL     = 10

  # --- Tamaños de letra ---
  POPUP_TAM_DANO           = 30
  POPUP_TAM_CRITICO        = 42
  POPUP_TAM_TEXTO_CRITICO  = 20
  POPUP_TAM_CURA           = 30
  POPUP_TAM_RESIDUAL       = 26
  POPUP_TAM_FALLO          = 22

  # --- Colores ---
  POPUP_COLOR_DANO         = Color.new(255, 255, 255)   # Daño directo
  POPUP_COLOR_CRITICO      = Color.new(255, 176, 32)    # Crítico (amarillo naranja)
  POPUP_COLOR_CURA         = Color.new(90, 255, 120)    # Curación de HP
  POPUP_COLOR_RESIDUAL     = Color.new(235, 120, 60)    # Residual sin estado conocido
  POPUP_COLOR_FALLO        = Color.new(205, 205, 210)   # Fallo o esquiva
  POPUP_COLOR_CERO         = Color.new(190, 190, 195)   # Daño cero
  POPUP_COLOR_DIRECTO_DANO = Color.new(175, 225, 85)    # Costos de vida y drenajes (hp directo)
  POPUP_DIRECTO_ACTIVO     = true                       # Captura cambios directos de hp

  # --- Textos ---
  POPUP_CRITICO_TEXTO      = true           # Muestra el texto sobre el número
  POPUP_CRITICO_TEXTO_STR  = "¡CRÍTICO!"
  TEXTO_FALLO              = "Fallo"
  TEXTO_ESQUIVA            = "Fallo"
  POPUP_MOSTRAR_CERO       = true           # Muestra 0 si el golpe no hace daño

  # --- Color del daño residual según el estado ---
  # Prioridad: etiqueta [color_dano:R,G,B] de la nota del estado, luego este
  # hash por ID de estado, luego la lista por nombre, luego POPUP_COLOR_RESIDUAL.
  COLORES_POR_ESTADO = {
    2  => Color.new(176, 96, 235),    # Veneno (ID 2 por defecto en VX Ace)
    29 => Color.new(255, 110, 40),    # Quemadura (tu ID 29)
  }
  COLORES_POR_NOMBRE = [
    [/veneno|enven|poison/i,      Color.new(176, 96, 235)],
    [/quem|burn|ardor|llama/i,    Color.new(255, 110, 40)],
    [/sangr|hemorr|bleed/i,       Color.new(205, 45, 60)],
  ]

  # --- Movimiento ---
  POPUP_SALTO              = 5.5    # Impulso inicial hacia arriba
  POPUP_GRAVEDAD           = 0.50
  POPUP_REBOTE             = 0.45   # Fuerza del rebote (0 = sin rebote)
  POPUP_DURACION           = 62     # Frames de vida total
  POPUP_DESVANECER         = 18     # Frames finales de desvanecido
  POPUP_DERIVA             = 0.45   # Cuánto sube mientras se desvanece
  POPUP_ESCALONADO         = 9      # Frames entre números seguidos

  #============================================================================
  # 6) CÁMARA (zoom suave al atacar)
  #============================================================================
  CAMARA_ACTIVA            = true
  CAMARA_ZOOM              = 1.06   # Acercamiento durante el ataque (1.0 = nada)
  CAMARA_ZOOM_CRITICO      = 1.10   # Pico breve al conectar un crítico
  CAMARA_VEL_ENTRADA       = 0.10   # Suavidad al acercar (0.05 lento, 0.3 rápido)
  CAMARA_VEL_SALIDA        = 0.07   # Suavidad al volver a 1.0
  CAMARA_RETENER_FRAMES    = 12     # Frames que se mantiene tras el golpe
  CAMARA_PESO_OBJETIVO     = 0.70   # Foco: 0.0 = atacante, 1.0 = el que recibe
  CAMARA_SOLO_CON_DANO     = true   # No hace zoom en habilidades sin daño

  #============================================================================
  # 7) IMPACTO: HIT-STOP, DESTELLO Y SACUDIDAS
  #============================================================================
  HITSTOP_ACTIVO           = true
  HITSTOP_NORMAL           = 2      # Frames congelados en un golpe común
  HITSTOP_CRITICO          = 4      # Frames congelados en un crítico

  IMPACTO_FLASH_ACTIVO     = true
  IMPACTO_FLASH_COLOR      = Color.new(255, 255, 255, 60)   # El cuarto número es la fuerza
  IMPACTO_FLASH_FRAMES     = 6
  CRITICO_FLASH_COLOR      = Color.new(255, 225, 150, 110)
  CRITICO_FLASH_FRAMES     = 10

  SACUDIDA_PANTALLA_NORMAL  = 0     # Píxeles de sacudida en golpe común (0 = apagada)
  SACUDIDA_PANTALLA_CRITICO = 4     # Píxeles de sacudida en crítico
  SACUDIDA_PANTALLA_FRAMES  = 10    # Duración de la sacudida de pantalla

  RED_FLASH            = true                      # Destello rojo sobre el golpeado
  FLASH_COLOR          = Color.new(255, 50, 50)
  SHAKE_FRAMES         = 10                        # Sacudida del sprite golpeado
  SHAKE_AMOUNT         = 4

  #============================================================================
  # 8) PARTÍCULAS AMBIENTALES (ceniza y polvo)
  #============================================================================
  PARTICULAS_ACTIVAS       = true
  PARTICULAS_CANTIDAD      = 28     # Más motas = más atmósfera y un poco más de costo
  PARTICULAS_TAMANOS       = [1, 2, 3]            # Radios posibles en píxeles
  PARTICULAS_COLORES       = [Color.new(190, 182, 172),
                              Color.new(190, 182, 172),
                              Color.new(150, 142, 136),
                              Color.new(255, 165, 85)]  # La última es una brasa
  PARTICULAS_OPACIDAD_MIN  = 30
  PARTICULAS_OPACIDAD_MAX  = 110
  PARTICULAS_VEL_X         = [-0.40, -0.05]       # Viento horizontal (mínimo, máximo)
  PARTICULAS_VEL_Y         = [0.06, 0.28]         # Caída lenta (mínimo, máximo)
  PARTICULAS_BAMBOLEO      = 0.35                 # Vaivén lateral
  PARTICULAS_FRENTE_PORC   = 25                   # Porcentaje delante de los monstruos
  PARTICULAS_Z_ATRAS       = 50
  PARTICULAS_Z_FRENTE      = 450

  #============================================================================
  # 9) CINEMÁTICA Y PESO DE COMBATE
  #============================================================================
  RESPIRACION_ACTIVA   = true       # Respiración orgánica de pecho
  DISTANCIA_GOLPE      = 175        # Cruza la arena al embestir
  RETROCESO_GOLPE      = 26
  RETROCESO_CRITICO    = 44

  #============================================================================
  # COMPATIBILIDAD (nombres de versiones anteriores, no los borres)
  #============================================================================
  SOMBRA_OFFSET_Y      = SOMBRA_ENEMIGO_OFFSET_Y
  OPACIDAD_SOMBRA      = SOMBRA_ENEMIGO_OPACIDAD
end

#==============================================================================
# ■ Game_Battler (ayudas internas: nota y cola de números flotantes)
#==============================================================================
class Game_Battler < Game_BattlerBase
  # Bandera temporal: true si el resultado actual ya generó su número flotante
  attr_accessor :vb_popup_directo

  # Contador de ignorar hp directo (contador y no bandera simple, porque los
  # métodos se anidan: item_apply llama a execute_damage, etc.)
  def vb_ignorando_hp?
    (@vb_ignorar_hp_directo || 0) > 0
  end

  def vb_sin_hp_directo
    @vb_ignorar_hp_directo = (@vb_ignorar_hp_directo || 0) + 1
    begin
      yield
    ensure
      @vb_ignorar_hp_directo = [(@vb_ignorar_hp_directo || 0) - 1, 0].max
    end
  end

  # Todo cambio de hp que no pase por un camino ya cubierto genera su número
  alias vb63_hp_set hp=
  def hp=(valor)
    anterior = @hp
    vb63_hp_set(valor)
    return if anterior.nil?
    return if vb_ignorando_hp?
    VisualBattler.registrar_hp_directo(self, @hp - anterior)
  end

  alias vb63_recover_all recover_all
  def recover_all
    vb_sin_hp_directo { vb63_recover_all }
  end

  alias vb63_execute_damage execute_damage
  def execute_damage(user)
    vb_sin_hp_directo do
      if user && user.respond_to?(:vb_sin_hp_directo) && !user.equal?(self)
        user.vb_sin_hp_directo { vb63_execute_damage(user) }
      else
        vb63_execute_damage(user)
      end
    end
  end

  def vb_nota
    ""
  end

  def vb_popup_cola
    @vb_popup_cola ||= []
  end

  def vb_encolar_popup(tipo, valor = 0, extra = nil)
    return unless VisualBattlerConfig::POPUP_ACTIVOS
    q = vb_popup_cola
    q.shift while q.size >= 8
    q.push([tipo, valor, extra])
  end

  # Daño o curación directa de una habilidad o ítem
  alias vb60_item_apply item_apply
  def item_apply(user, item)
    @vb_popup_directo = false
    vb_sin_hp_directo { vb60_item_apply(user, item) }
    VisualBattler.registrar_item(self, user, item)
  end

  # Daño o curación residual (veneno, quemadura, regeneración)
  alias vb60_regenerate_hp regenerate_hp
  def regenerate_hp
    vb_sin_hp_directo { vb60_regenerate_hp }
    VisualBattler.registrar_residual(self)
  end

  alias vb60_on_battle_end on_battle_end
  def on_battle_end
    vb60_on_battle_end
    @vb_popup_cola = nil
  end
end

#==============================================================================
# ■ Game_Enemy (lectura segura de notas y posición real del pedestal)
#==============================================================================
class Game_Enemy < Game_Battler
  def boss_visual?
    enemy ? (enemy.note =~ /\[(?:boss|jefe)\]/i) : false
  end

  def zoom_manual?
    return false unless enemy
    (enemy.note =~ /\[(?:zoom|escala):\s*([0-9.]+)\]/i) ? true : false
  end

  def custom_zoom
    return VisualBattlerConfig::ENEMIGO_ZOOM unless enemy
    if enemy.note =~ /\[(?:zoom|escala):\s*([0-9.]+)\]/i
      return $1.to_f
    end
    boss_visual? ? VisualBattlerConfig::BOSS_ZOOM : VisualBattlerConfig::ENEMIGO_ZOOM
  end

  def custom_offset_x
    (enemy && enemy.note =~ /\[offset_x:\s*([+-]?\d+)\]/i) ? $1.to_i : 0
  end

  def custom_offset_y
    (enemy && enemy.note =~ /\[offset_y:\s*([+-]?\d+)\]/i) ? $1.to_i : 0
  end

  def vb_nota
    enemy ? enemy.note.to_s : ""
  end

  # Antes devolvían las coordenadas viejas de la base de datos, y las
  # animaciones de habilidades nacían ahí. Ahora devuelven el pedestal real.
  def screen_x
    cfg = VisualBattlerConfig
    if cfg::FORZAR_PISO_ENEMIGO
      base = boss_visual? ? cfg::BOSS_POS_X : cfg::ENEMIGO_POS_X
    else
      base = @screen_x.to_i
    end
    base + custom_offset_x
  end

  def screen_y
    cfg = VisualBattlerConfig
    if cfg::FORZAR_PISO_ENEMIGO
      base = boss_visual? ? cfg::BOSS_POS_Y : cfg::ENEMIGO_POS_Y
    else
      base = @screen_y.to_i
    end
    base + custom_offset_y
  end
end

#==============================================================================
# ■ Game_Actor
#==============================================================================
class Game_Actor < Game_Battler
  alias vb63_setup setup
  def setup(actor_id)
    vb_sin_hp_directo { vb63_setup(actor_id) }
  end

  def use_sprite?
    true
  end

  def screen_x
    VisualBattlerConfig::POS_X
  end

  def screen_y
    VisualBattlerConfig::POS_Y
  end

  def screen_z
    100
  end

  def note
    base_id = @base_actor_id || @actor_id || id
    ($data_actors && $data_actors[base_id]) ? $data_actors[base_id].note.to_s : ""
  end

  def vb_nota
    note
  end

  def battler_name
    return @custom_battler_name if @custom_battler_name && !@custom_battler_name.empty?
    base_id = @base_actor_id || @actor_id || id
    actor_data = $data_actors ? $data_actors[base_id] : nil
    a_note = actor_data ? actor_data.note.to_s : ""

    if a_note =~ /\[(?:battler|grafico):\s*([^\]]+)\]/i
      return $1.strip
    end

    if $data_enemies
      enemigo_origen = $data_enemies.compact.find do |e|
        (e.note =~ /\[actor:\s*#{base_id}\]/i) || (e.name == self.name) || (actor_data && e.name == actor_data.name)
      end
      return enemigo_origen.battler_name if enemigo_origen && !enemigo_origen.battler_name.to_s.empty?
    end

    return face_name if !face_name.to_s.empty? && VisualBattler.battler_exists?(face_name)
    return name if VisualBattler.battler_exists?(name)
    return actor_data.name if actor_data && VisualBattler.battler_exists?(actor_data.name)
    ""
  end

  def battler_hue
    base_id = @base_actor_id || @actor_id || id
    if $data_enemies
      enemigo_origen = $data_enemies.compact.find do |e|
        (e.note =~ /\[actor:\s*#{base_id}\]/i) || (e.name == self.name)
      end
      return enemigo_origen.battler_hue if enemigo_origen
    end
    0
  end
end

#==============================================================================
# ■ VisualBattler (gráficos auxiliares, cámara y utilidades)
#==============================================================================
module VisualBattler
  #----------------------------------------------------------------------------
  # Existencia de gráficos
  #----------------------------------------------------------------------------
  def self.battler_exists?(name)
    return false if name.nil? || name.to_s.empty?
    begin
      Cache.battler(name.to_s, 0)
      true
    rescue
      false
    end
  end

  #----------------------------------------------------------------------------
  # Límites del cuerpo visible dentro del bitmap: [arriba, base, izquierda, derecha]
  # El resultado se guarda para no volver a escanear el mismo bitmap.
  #----------------------------------------------------------------------------
  def self.limites(bitmap)
    return [0, 200, 0, 200] if bitmap.nil? || bitmap.disposed?
    @lim_cache ||= {}.compare_by_identity
    @lim_cache.clear if @lim_cache.size > 60
    return @lim_cache[bitmap] if @lim_cache[bitmap]

    w = bitmap.width
    h = bitmap.height
    paso = 4
    arriba = 0; base = h; izq = 0; der = w

    y = 0
    while y < h
      x = 0; hallado = false
      while x < w
        if bitmap.get_pixel(x, y).alpha > 30
          hallado = true; break
        end
        x += paso
      end
      if hallado
        arriba = y; break
      end
      y += 1
    end

    y = h - 1
    while y >= 0
      x = 0; hallado = false
      while x < w
        if bitmap.get_pixel(x, y).alpha > 30
          hallado = true; break
        end
        x += paso
      end
      if hallado
        base = y + 1; break
      end
      y -= 1
    end

    x = 0
    while x < w
      y = 0; hallado = false
      while y < h
        if bitmap.get_pixel(x, y).alpha > 30
          hallado = true; break
        end
        y += paso
      end
      if hallado
        izq = x; break
      end
      x += 1
    end

    x = w - 1
    while x >= 0
      y = 0; hallado = false
      while y < h
        if bitmap.get_pixel(x, y).alpha > 30
          hallado = true; break
        end
        y += paso
      end
      if hallado
        der = x + 1; break
      end
      x -= 1
    end

    base = h if base <= arriba
    der  = w if der <= izq
    @lim_cache[bitmap] = [arriba, base, izq, der]
  end

  def self.detectar_base_real(bitmap)
    return bitmap.height if bitmap.nil? || bitmap.disposed?
    limites(bitmap)[1]
  end

  #----------------------------------------------------------------------------
  # Sombra (el degradado va a opacidad completa; la opacidad real se aplica
  # en el sprite, así aliado y enemigo pueden tener sombras distintas)
  #----------------------------------------------------------------------------
  def self.shadow_bitmap
    @shadow_bitmap ||= begin
      w = 150
      h = 32
      bmp = Bitmap.new(w, h)
      cx = w / 2.0; cy = h / 2.0
      rx = w / 2.0 - 2; ry = h / 2.0 - 2
      (-ry.to_i..ry.to_i).each do |dy|
        (-rx.to_i..rx.to_i).each do |dx|
          dist = ((dx.to_f / rx)**2 + (dy.to_f / ry)**2)
          next if dist >= 1.0
          alpha = ((1.0 - dist) ** 1.3) * 255
          bmp.set_pixel(cx + dx, cy + dy, Color.new(6, 8, 12, alpha.to_i))
        end
      end
      bmp
    end
  end

  #----------------------------------------------------------------------------
  # Medallón (modo alternativo)
  #----------------------------------------------------------------------------
  def self.build_medallion(actor)
    face = Cache.face(actor.face_name)
    face_rect = Rect.new(actor.face_index % 4 * 96, actor.face_index / 4 * 96, 96, 96)
    bw = 116; bh = 130
    bmp = Bitmap.new(bw, bh)
    cx = bw / 2

    bracket_dark = Color.new(20, 24, 30); bracket_gold = Color.new(160, 130, 50)
    bmp.fill_rect(cx - 16, 114, 32, 6, bracket_dark)
    bmp.fill_rect(cx - 16, 113, 32, 1, bracket_gold)
    bmp.fill_rect(cx - 10, 105, 20, 9, bracket_dark)
    bmp.fill_rect(cx - 2,  105, 4,  10, bracket_gold)

    c_outline = Color.new(7, 9, 12, 255); c_gold = Color.new(212, 175, 55, 255); c_bevel = Color.new(35, 40, 50, 255)
    bmp.fill_rect(6, 6, 104, 104, c_outline)
    bmp.fill_rect(7, 7, 102, 102, c_gold)
    bmp.fill_rect(9, 9, 98,  98,  c_bevel)
    bmp.blt(10, 10, face, face_rect)

    c_rivet = Color.new(235, 205, 90)
    bmp.fill_rect(9, 9, 8, 2, c_gold); bmp.fill_rect(9, 11, 2, 6, c_gold); bmp.fill_rect(10, 10, 2, 2, c_rivet)
    bmp.fill_rect(99, 9, 8, 2, c_gold); bmp.fill_rect(105, 11, 2, 6, c_gold); bmp.fill_rect(104, 10, 2, 2, c_rivet)
    bmp.fill_rect(9, 105, 8, 2, c_gold); bmp.fill_rect(9, 99, 2, 6, c_gold); bmp.fill_rect(10, 104, 2, 2, c_rivet)
    bmp.fill_rect(99, 105, 8, 2, c_gold); bmp.fill_rect(99, 99, 2, 6, c_gold); bmp.fill_rect(104, 104, 2, 2, c_rivet)

    bmp.fill_rect(cx - 12, 1, 24, 6, c_outline); bmp.fill_rect(cx - 11, 2, 22, 5, c_gold)
    types = actor.respond_to?(:monster_types) ? actor.monster_types : ["Normal"]
    main_type = actor.respond_to?(:despertar_type) ? actor.despertar_type : (types.first || "Normal")
    gem_color = (defined?(BattleHUD) && BattleHUD.respond_to?(:type_color)) ? BattleHUD.type_color(main_type) : Color.new(200, 60, 60)
    gem_color = Color.new(200, 60, 60) unless gem_color.is_a?(Color)
    bmp.fill_rect(cx - 4, 1, 8, 6, c_outline)
    bmp.fill_rect(cx - 3, 2, 6, 4, gem_color)
    bmp.fill_rect(cx - 1, 2, 2, 2, Color.new(255, 255, 255, 220))
    bmp
  end

  #----------------------------------------------------------------------------
  # Números flotantes: dibujo del texto con borde grueso
  #----------------------------------------------------------------------------
  def self.vb_fuente(f, tam)
    nombre = VisualBattlerConfig::POPUP_FUENTE
    f.name = nombre if nombre
    f.size = tam
    f.bold = true
    f.italic = false
    f.shadow = false
    f.outline = true
    f.out_color = VisualBattlerConfig::POPUP_COLOR_BORDE
  end

  def self.vb_texto_borde(bmp, x, y, w, h, texto, tam, color, g)
    vb_fuente(bmp.font, tam)
    bmp.font.color = VisualBattlerConfig::POPUP_COLOR_BORDE
    (-g..g).each do |dy|
      (-g..g).each do |dx|
        next if dx == 0 && dy == 0
        next if dx * dx + dy * dy > g * g + 1
        bmp.draw_text(x + dx, y + dy, w, h, texto, 1)
      end
    end
    bmp.font.color = color
    bmp.draw_text(x, y, w, h, texto, 1)
  end

  # Devuelve [bitmap, propio]. Si propio es true, el sprite debe liberarlo.
  def self.popup_bitmap(texto, tam, color, sub = nil, sub_tam = 0, sub_color = nil)
    sc = sub_color || color
    key = [texto, tam, color.red, color.green, color.blue, sub, sub_tam, sc.red, sc.green, sc.blue]
    @popup_cache ||= {}
    cacheado = @popup_cache[key]
    return [cacheado, false] if cacheado && !cacheado.disposed?

    g = VisualBattlerConfig::POPUP_GROSOR_BORDE
    tmp = Bitmap.new(8, 8)
    vb_fuente(tmp.font, tam)
    tw = tmp.text_size(texto).width
    th = tmp.text_size(texto).height
    sw = 0; sh = 0
    if sub
      vb_fuente(tmp.font, sub_tam)
      sw = tmp.text_size(sub).width
      sh = tmp.text_size(sub).height
    end
    tmp.dispose

    w = [tw, sw].max + g * 2 + 10
    h = th + sh + g * 2 + 4
    bmp = Bitmap.new(w, h)
    y = g
    if sub
      vb_texto_borde(bmp, 0, y, w, sh, sub, sub_tam, sc, g)
      y += sh - 2
    end
    vb_texto_borde(bmp, 0, y, w, th, texto, tam, color, g)

    if @popup_cache.size < 150
      @popup_cache[key] = bmp
      [bmp, false]
    else
      [bmp, true]
    end
  end

  def self.liberar_cache
    if @popup_cache
      @popup_cache.each_value { |b| b.dispose if b && !b.disposed? }
      @popup_cache.clear
    end
    @lim_cache.clear if @lim_cache
  end

  #----------------------------------------------------------------------------
  # Números flotantes: colores y registro de resultados
  #----------------------------------------------------------------------------
  def self.color_de_estado(st)
    cfg = VisualBattlerConfig
    return cfg::POPUP_COLOR_RESIDUAL unless st
    if st.note =~ /\[color_dano:\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\]/i
      r = [[$1.to_i, 255].min, 0].max
      g = [[$2.to_i, 255].min, 0].max
      b = [[$3.to_i, 255].min, 0].max
      return Color.new(r, g, b)
    end
    c = cfg::COLORES_POR_ESTADO[st.id]
    return c if c
    cfg::COLORES_POR_NOMBRE.each do |par|
      return par[1] if st.name =~ par[0]
    end
    cfg::POPUP_COLOR_RESIDUAL
  end

  # Busca el estado que más daño residual hace (rasgo de regeneración de HP negativa)
  def self.color_residual(battler)
    peor = nil
    peor_valor = 0.0
    battler.states.each do |st|
      st.features.each do |f|
        if f.code == 22 && f.data_id == 7 && f.value < peor_valor
          peor_valor = f.value
          peor = st
        end
      end
    end
    color_de_estado(peor)
  end

  def self.en_combate?
    $game_party && $game_party.in_battle
  end

  def self.registrar_item(target, user, item)
    cfg = VisualBattlerConfig
    return unless cfg::POPUP_ACTIVOS
    return unless en_combate?
    return if target.vb_popup_directo
    r = target.result
    return unless r.used
    target.vb_popup_directo = true
    if r.missed
      target.vb_encolar_popup(:texto, cfg::TEXTO_FALLO, nil)
    elsif r.evaded
      target.vb_encolar_popup(:texto, cfg::TEXTO_ESQUIVA, nil)
    else
      if r.hp_damage > 0
        target.vb_encolar_popup(:dano, r.hp_damage, r.critical)
      elsif r.hp_damage < 0
        target.vb_encolar_popup(:cura, -r.hp_damage, nil)
      elsif cfg::POPUP_MOSTRAR_CERO && item && item.damage.to_hp? && r.hit?
        target.vb_encolar_popup(:cero, 0, nil)
      end
      if r.hp_drain > 0 && user && user != target
        user.vb_encolar_popup(:cura, r.hp_drain, nil)
      end
    end
  end

  # Respaldo desde el log de batalla: solo actúa si item_apply no generó el número
  def self.respaldo_log(target, tipo)
    cfg = VisualBattlerConfig
    return unless cfg::POPUP_ACTIVOS
    return unless en_combate?
    return if target.vb_popup_directo
    r = target.result
    case tipo
    when :dano
      if r.hp_damage > 0
        target.vb_encolar_popup(:dano, r.hp_damage, r.critical)
      elsif r.hp_damage < 0
        target.vb_encolar_popup(:cura, -r.hp_damage, nil)
      else
        return
      end
    when :fallo
      target.vb_encolar_popup(:texto, cfg::TEXTO_FALLO, nil)
    when :esquiva
      target.vb_encolar_popup(:texto, cfg::TEXTO_ESQUIVA, nil)
    end
    target.vb_popup_directo = true
  end

  # Si otro script redefine item_apply en Game_Actor (relevos), se engancha acá
  def self.hookear_actor
    return if @actor_hook
    @actor_hook = true
    begin
      if Game_Actor.instance_method(:item_apply).owner == Game_Actor
        Game_Actor.class_eval do
          alias_method :vb62_actor_item_apply, :item_apply
          def item_apply(user, item)
            @vb_popup_directo = false
            vb_sin_hp_directo { vb62_actor_item_apply(user, item) }
            VisualBattler.registrar_item(self, user, item)
          end
        end
      end
    rescue
      nil
    end
  end

  def self.pausar_hp_directo=(v)
    @pausar_hp_directo = v
  end

  # El battler participa del combate visible (evita números de actores en banca)
  def self.participa_en_combate?(b)
    if b.is_a?(Game_Enemy)
      $game_troop && $game_troop.members.include?(b)
    elsif b.is_a?(Game_Actor)
      $game_party && $game_party.battle_members.include?(b)
    else
      false
    end
  end

  # Cambio directo de hp (hp = o hp -= desde otros scripts)
  def self.registrar_hp_directo(b, diff)
    cfg = VisualBattlerConfig
    return unless cfg::POPUP_ACTIVOS && cfg::POPUP_DIRECTO_ACTIVO
    return if @pausar_hp_directo
    return if diff == 0
    return unless en_combate?
    return unless participa_en_combate?(b)
    if diff < 0
      c = cfg::POPUP_COLOR_DIRECTO_DANO
      b.vb_encolar_popup(:residual, -diff, [c.red, c.green, c.blue])
    else
      b.vb_encolar_popup(:cura, diff, nil)
    end
  end

  def self.registrar_residual(battler)
    return unless VisualBattlerConfig::POPUP_ACTIVOS
    return unless en_combate?
    d = battler.result.hp_damage
    if d > 0
      col = color_residual(battler)
      battler.vb_encolar_popup(:residual, d, [col.red, col.green, col.blue])
    elsif d < 0
      battler.vb_encolar_popup(:cura, -d, nil)
    end
  end

  # --- Interfaz pública para otros scripts ---
  def self.popup_dano(battler, cantidad, critico = false)
    battler.vb_encolar_popup(:dano, cantidad.to_i, critico)
  end

  def self.popup_residual(battler, cantidad, estado_id = nil)
    st = estado_id ? $data_states[estado_id] : nil
    col = color_de_estado(st)
    battler.vb_encolar_popup(:residual, cantidad.to_i, [col.red, col.green, col.blue])
  end

  def self.popup_cura(battler, cantidad)
    battler.vb_encolar_popup(:cura, cantidad.to_i, nil)
  end

  def self.popup_texto(battler, texto, color = nil)
    extra = color ? [color.red, color.green, color.blue] : nil
    battler.vb_encolar_popup(:texto, texto.to_s, extra)
  end

  #----------------------------------------------------------------------------
  # Partículas: bitmap de una mota suave
  #----------------------------------------------------------------------------
  def self.bitmap_mota(radio, c)
    d = radio * 2 + 2
    bmp = Bitmap.new(d, d)
    centro = (d - 1) / 2.0
    d.times do |y|
      d.times do |x|
        dist = Math.sqrt((x - centro) ** 2 + (y - centro) ** 2)
        next if dist > radio + 0.5
        a = ((1.0 - dist / (radio + 0.5)) ** 0.7) * 255
        bmp.set_pixel(x, y, Color.new(c.red, c.green, c.blue, a.to_i))
      end
    end
    bmp
  end

  #----------------------------------------------------------------------------
  # Cámara (zoom suave). Estado compartido que leen los sprites cada frame.
  #----------------------------------------------------------------------------
  def self.spriteset=(s)
    @spriteset = s
  end

  def self.spriteset
    @spriteset
  end

  def self.camara_reset
    @cam_k = 1.0
    @cam_obj = 1.0
    @cam_fx = Graphics.width / 2.0
    @cam_fy = Graphics.height / 2.0
    @cam_fx_obj = @cam_fx
    @cam_fy_obj = @cam_fy
    @cam_timer = 0
  end

  def self.camara_datos
    [@cam_k || 1.0, @cam_fx || 0.0, @cam_fy || 0.0]
  end

  def self.camara_enfocar(fx, fy)
    return unless VisualBattlerConfig::CAMARA_ACTIVA
    camara_reset unless @cam_k
    @cam_fx_obj = fx
    @cam_fy_obj = fy
    if @cam_k <= 1.0005
      @cam_fx = fx
      @cam_fy = fy
    end
    @cam_obj = VisualBattlerConfig::CAMARA_ZOOM
    @cam_timer = 0
  end

  def self.camara_pico(zoom)
    return unless VisualBattlerConfig::CAMARA_ACTIVA
    camara_reset unless @cam_k
    @cam_k = zoom if zoom > @cam_k
  end

  def self.camara_soltar_en(frames)
    return unless @cam_k
    if frames <= 0
      @cam_obj = 1.0
      @cam_timer = 0
    elsif @cam_obj > 1.0
      @cam_timer = frames
    end
  end

  def self.camara_update
    return unless @cam_k
    if @cam_timer > 0
      @cam_timer -= 1
      @cam_obj = 1.0 if @cam_timer == 0
    end
    cfg = VisualBattlerConfig
    vel = (@cam_obj > @cam_k) ? cfg::CAMARA_VEL_ENTRADA : cfg::CAMARA_VEL_SALIDA
    @cam_k += (@cam_obj - @cam_k) * vel
    @cam_k = @cam_obj if (@cam_obj - @cam_k).abs < 0.0006
    @cam_fx += (@cam_fx_obj - @cam_fx) * 0.18
    @cam_fy += (@cam_fy_obj - @cam_fy) * 0.18
  end

  # Se llama al empezar una habilidad: acerca la cámara hacia la acción
  def self.camara_accion(sujeto, item)
    cfg = VisualBattlerConfig
    return unless cfg::CAMARA_ACTIVA
    return unless item.is_a?(RPG::Skill)
    return if cfg::CAMARA_SOLO_CON_DANO && item.damage.none?
    escena = SceneManager.scene
    return unless escena.respond_to?(:sprite_for_battler)
    sp_a = escena.sprite_for_battler(sujeto)
    return unless sp_a && sp_a.respond_to?(:vb_centro)
    ax, ay = sp_a.vb_centro
    fx = ax; fy = ay
    if item.for_opponent?
      rival = sujeto.opponents_unit.alive_members.first
      sp_t = rival ? escena.sprite_for_battler(rival) : nil
      if sp_t && sp_t.respond_to?(:vb_centro)
        tx, ty = sp_t.vb_centro
        w = cfg::CAMARA_PESO_OBJETIVO
        fx = ax + (tx - ax) * w
        fy = ay + (ty - ay) * w
      end
    end
    camara_enfocar(fx, fy)
  end

  #----------------------------------------------------------------------------
  # Impacto: hit-stop, destello, sacudida y cámara. Se llama cuando el daño
  # directo se hace visible (justo antes de mostrar el mensaje de daño).
  #----------------------------------------------------------------------------
  def self.impacto(target, critico)
    cfg = VisualBattlerConfig
    critico = critico ? true : false

    if cfg::HITSTOP_ACTIVO
      n = critico ? cfg::HITSTOP_CRITICO : cfg::HITSTOP_NORMAL
      n.times { Graphics.update } if n > 0
    end

    ss = @spriteset
    if ss
      if cfg::IMPACTO_FLASH_ACTIVO
        if critico
          ss.vb_flash(cfg::CRITICO_FLASH_COLOR, cfg::CRITICO_FLASH_FRAMES)
        else
          ss.vb_flash(cfg::IMPACTO_FLASH_COLOR, cfg::IMPACTO_FLASH_FRAMES)
        end
      end
      amp = critico ? cfg::SACUDIDA_PANTALLA_CRITICO : cfg::SACUDIDA_PANTALLA_NORMAL
      ss.vb_sacudir(amp, cfg::SACUDIDA_PANTALLA_FRAMES) if amp > 0
    end

    if cfg::CAMARA_ACTIVA
      camara_pico(cfg::CAMARA_ZOOM_CRITICO) if critico
      camara_soltar_en(cfg::CAMARA_RETENER_FRAMES)
    end
  end
end

#==============================================================================
# ■ Sprite_VBPopup (número flotante con salto, rebote y desvanecido)
#==============================================================================
class Sprite_VBPopup < Sprite
  def initialize(viewport, bmp, propio, x, y, vx, crit, retraso)
    super(viewport)
    self.bitmap = bmp
    @propio = propio
    self.ox = bmp.width / 2
    self.oy = bmp.height
    self.z = 9999
    self.visible = false
    @x = x.to_f
    @y = y.to_f
    @vx = vx
    @crit = crit
    @salto0 = VisualBattlerConfig::POPUP_SALTO * (crit ? 1.25 : 1.0)
    @vy = -@salto0
    @dy = 0.0
    @rebotes = 0
    @quieto = false
    @t = 0
    @retraso = retraso
    @dur = VisualBattlerConfig::POPUP_DURACION
  end

  def listo?
    @t >= @dur
  end

  def update(k, fx, fy)
    cfg = VisualBattlerConfig
    if @retraso > 0
      @retraso -= 1
      return
    end
    self.visible = true
    @t += 1

    unless @quieto
      @vy += cfg::POPUP_GRAVEDAD
      @dy += @vy
      if @dy >= 0 && @vy > 0
        @dy = 0.0
        if @rebotes < 1 && cfg::POPUP_REBOTE > 0
          @vy = -@salto0 * cfg::POPUP_REBOTE
          @rebotes += 1
        else
          @quieto = true
          @vy = 0.0
        end
      end
    end
    @x += @vx
    @vx *= 0.93

    # Efecto de golpe: aparece chico, se agranda y se asienta
    if @t < 5
      escala = 0.5 + 0.9 * (@t / 5.0)
    elsif @t < 11
      escala = 1.4 - 0.4 * ((@t - 5) / 6.0)
    else
      escala = 1.0
    end
    escala *= 1.10 if @crit

    fade = cfg::POPUP_DESVANECER
    ini_fade = @dur - fade
    if @t > ini_fade
      deriva = (@t - ini_fade) * cfg::POPUP_DERIVA
      op = 255.0 * (@dur - @t) / fade
    else
      deriva = 0.0
      op = 255.0
    end

    zoom = escala * k
    sx = fx + (@x - fx) * k
    sy = fy + (@y + @dy - deriva - fy) * k

    # Márgenes de seguridad para que nunca se salga de la ventana
    mitad = bitmap.width * zoom / 2.0 + cfg::POPUP_LIMITE_LATERAL
    sx = mitad if sx < mitad
    maxx = Graphics.width - mitad
    sx = maxx if sx > maxx
    min_y = cfg::POPUP_LIMITE_SUPERIOR + bitmap.height * zoom
    sy = min_y if sy < min_y

    self.x = sx
    self.y = sy
    self.zoom_x = zoom
    self.zoom_y = zoom
    self.opacity = op < 0 ? 0 : op.to_i
  end

  def dispose
    if @propio && self.bitmap && !self.bitmap.disposed?
      self.bitmap.dispose
    end
    super
  end
end

#==============================================================================
# ■ Sprite_VBMota (mota de ceniza o polvo)
#==============================================================================
class Sprite_VBMota < Sprite
  def initialize(viewport, bmps)
    super(viewport)
    @bmps = bmps
    reiniciar(true)
  end

  def reiniciar(inicial)
    cfg = VisualBattlerConfig
    ci = rand(@bmps.size)
    si = rand(@bmps[ci].size)
    self.bitmap = @bmps[ci][si]
    self.ox = bitmap.width / 2
    self.oy = bitmap.height / 2
    self.z = (rand(100) < cfg::PARTICULAS_FRENTE_PORC) ? cfg::PARTICULAS_Z_FRENTE : cfg::PARTICULAS_Z_ATRAS

    vx0, vx1 = cfg::PARTICULAS_VEL_X
    vy0, vy1 = cfg::PARTICULAS_VEL_Y
    @vx = vx0 + rand * (vx1 - vx0)
    @vy = vy0 + rand * (vy1 - vy0)
    @bambol = cfg::PARTICULAS_BAMBOLEO * (0.5 + rand)
    @fase = rand * 6.28
    @vfase = 0.02 + rand * 0.03
    @alfa = cfg::PARTICULAS_OPACIDAD_MIN + rand * (cfg::PARTICULAS_OPACIDAD_MAX - cfg::PARTICULAS_OPACIDAD_MIN)

    w = Graphics.width
    h = Graphics.height
    if inicial
      @px = rand * w
      @py = rand * h
    elsif rand < 0.7
      @px = rand * (w + 80)
      @py = -6.0
    else
      @px = w + 6.0
      @py = rand * h
    end
  end

  def update(k, fx, fy)
    @px += @vx + Math.sin(@fase) * @bambol * 0.5
    @py += @vy
    @fase += @vfase
    if @py > Graphics.height + 8 || @px < -10 || @px > Graphics.width + 90
      reiniciar(false)
    end
    self.x = fx + (@px - fx) * k
    self.y = fy + (@py - fy) * k
    self.zoom_x = k
    self.zoom_y = k
    self.opacity = (@alfa * (0.65 + 0.35 * Math.sin(@fase * 0.7))).to_i
  end
end

#==============================================================================
# ■ Sprite_Battler
#==============================================================================
class Sprite_Battler < Sprite_Base
  attr_reader :battler

  alias vb60_initialize initialize
  def initialize(viewport, battler = nil)
    @idle_phase      = rand * 100
    @motion_stage    = :idle
    @motion_timer    = 0
    @lunge_x         = 0.0
    @lunge_y         = 0.0
    @recoil_x        = 0.0
    @vb_shake        = 0
    @ground_shadow   = nil
    @vb_popups       = []
    @vb_popup_cd     = 0
    @vb_lim_bmp      = nil
    @vb_lim          = nil
    @vb_cam_on       = false
    vb60_initialize(viewport, battler)
  end

  alias vb60_set_battler battler=
  def battler=(b)
    cambio_de_monstruo = (@battler != b)
    vb60_set_battler(b)
    if cambio_de_monstruo
      if b.is_a?(Game_Actor) && b.alive?
        self.opacity = 255
        self.visible = true
        self.blend_type = 0
        self.color.set(0, 0, 0, 0)
      end
      reset_motion
    end
  end

  def reset_motion
    @motion_stage = :idle
    @motion_timer = 0
    @lunge_x      = 0.0
    @lunge_y      = 0.0
    @recoil_x     = 0.0
    @vb_shake     = 0
    @vb_sombra_mult = nil
  end

  #----------------------------------------------------------------------------
  # Posición base (ya incluye pedestal y offsets, porque screen_x y screen_y
  # de Game_Enemy y Game_Actor devuelven las coordenadas reales)
  #----------------------------------------------------------------------------
  def base_ground_y
    @battler ? @battler.screen_y : 0
  end

  def base_ground_x
    @battler ? @battler.screen_x : 0
  end

  def base_zoom_factor
    if @battler.is_a?(Game_Enemy)
      z = @battler.respond_to?(:custom_zoom) ? @battler.custom_zoom : VisualBattlerConfig::ENEMIGO_ZOOM
      if VisualBattlerConfig::BOSS_AUTO_AJUSTE && @battler.boss_visual? && !@battler.zoom_manual?
        z = vb_limitar_zoom_jefe(z)
      end
      z
    else
      VisualBattlerConfig::ACTOR_ZOOM
    end
  end

  # Reduce el zoom del jefe si se saldría por arriba o taparía la caja de estado
  def vb_limitar_zoom_jefe(z)
    return z unless self.bitmap && !self.bitmap.disposed?
    cfg = VisualBattlerConfig
    lim = vb_limites
    alto = (vb_oy_efectivo - lim[0]).to_f
    return z if alto <= 1.0
    gx = @battler.screen_x
    gy = @battler.screen_y

    zmax = (gy - cfg::BOSS_MARGEN_SUPERIOR) / alto
    z = zmax if zmax < z

    top_y = gy - alto * z
    mitad_izq = self.bitmap.width / 2.0 - lim[2]
    if top_y < cfg::BOSS_ZONA_HUD_Y && mitad_izq > 0
      zx = (gx - cfg::BOSS_ZONA_HUD_X) / mitad_izq
      z = zx if zx < z
    end
    z = 0.4 if z < 0.4
    z
  end

  #----------------------------------------------------------------------------
  # Cuerpo visible del monstruo (para sombras, animaciones, cámara y números)
  #----------------------------------------------------------------------------
  def vb_limites
    bmp = self.bitmap
    return [0, 200, 0, 200] if bmp.nil? || bmp.disposed?
    if !@vb_lim_bmp.equal?(bmp)
      @vb_lim = VisualBattler.limites(bmp)
      @vb_lim_bmp = bmp
    end
    @vb_lim
  end

  def vb_oy_efectivo
    return 0 unless self.bitmap && !self.bitmap.disposed?
    if VisualBattlerConfig::ANCLAJE_PIES == :real
      vb_limites[1]
    else
      self.bitmap.height
    end
  end

  def vb_contenido_arriba
    return base_ground_y - 100 unless self.bitmap && !self.bitmap.disposed?
    base_ground_y - (vb_oy_efectivo - vb_limites[0]) * base_zoom_factor
  end

  def vb_contenido_abajo
    return base_ground_y unless self.bitmap && !self.bitmap.disposed?
    base_ground_y - (vb_oy_efectivo - vb_limites[1]) * base_zoom_factor
  end

  def vb_contenido_centro_x
    return base_ground_x unless self.bitmap && !self.bitmap.disposed?
    lim = vb_limites
    dx = ((lim[2] + lim[3]) / 2.0 - self.bitmap.width / 2.0) * base_zoom_factor
    dx = -dx if self.mirror
    base_ground_x + dx
  end

  def vb_centro
    [vb_contenido_centro_x, (vb_contenido_arriba + vb_contenido_abajo) / 2.0]
  end

  def vb_sombra_mult
    return @vb_sombra_mult if @vb_sombra_mult
    @vb_sombra_mult = 1.0
    if @battler && @battler.vb_nota =~ /\[sombra:\s*([0-9.]+)\]/i
      @vb_sombra_mult = $1.to_f
    end
    @vb_sombra_mult
  end

  #----------------------------------------------------------------------------
  # Origen del sprite: en VX Ace el script base lo reinicia en cada frame, por
  # eso se define acá según ANCLAJE_PIES.
  #----------------------------------------------------------------------------
  def update_origin
    return unless bitmap
    self.ox = bitmap.width / 2
    if @battler.is_a?(Game_Actor) && VisualBattlerConfig::MODO_VISUAL != :battler
      self.oy = bitmap.height
    else
      self.oy = vb_oy_efectivo
    end
  end

  alias vb60_update_bitmap update_bitmap
  def update_bitmap
    if @battler.is_a?(Game_Actor)
      update_actor_sprite_graphic
    else
      vb60_update_bitmap
      ajustar_anclaje_enemigo
    end
  end

  def ajustar_anclaje_enemigo
    return unless self.bitmap && @battler.is_a?(Game_Enemy)
    if @enemy_bitmap_cached != self.bitmap
      @enemy_bitmap_cached = self.bitmap
      z = base_zoom_factor
      self.zoom_x = z
      self.zoom_y = z
    end
  end

  def update_actor_sprite_graphic
    b_name = @battler.battler_name
    b_hue  = @battler.battler_hue

    loaded_bmp = nil
    if VisualBattlerConfig::MODO_VISUAL == :battler && !b_name.empty?
      loaded_bmp = (Cache.battler(b_name, b_hue) rescue nil)
    end

    if loaded_bmp
      return if @vb_loaded_name == b_name && @vb_loaded_hue == b_hue && bitmap == loaded_bmp
      @vb_loaded_name = b_name
      @vb_loaded_hue  = b_hue
      @vb_loaded_firma = nil

      old_b = self.bitmap
      self.bitmap = loaded_bmp
      old_b.dispose if old_b && old_b != self.bitmap && !old_b.disposed?

      init_visibility
      self.ox = self.bitmap.width / 2
      self.oy = vb_oy_efectivo
      self.mirror = VisualBattlerConfig::MIRROR
      z = base_zoom_factor
      self.zoom_x = z
      self.zoom_y = z
    else
      firma = [@battler.face_name, @battler.face_index]
      return if @vb_loaded_firma == firma && bitmap
      @vb_loaded_firma = firma
      @vb_loaded_name = nil
      @vb_loaded_hue  = nil

      old_b = self.bitmap
      self.bitmap = VisualBattler.build_medallion(@battler)
      old_b.dispose if old_b && !old_b.disposed?

      init_visibility
      self.ox = self.bitmap.width / 2
      self.oy = self.bitmap.height - 6
      self.mirror = false
      self.zoom_x = 1.00
      self.zoom_y = 1.00
    end
  end

  #----------------------------------------------------------------------------
  # Origen de las animaciones de habilidades (Cabeza, Centro y Pies)
  #----------------------------------------------------------------------------
  alias vb60_set_animation_origin set_animation_origin
  def set_animation_origin
    vb60_set_animation_origin
    return unless @animation && @battler && self.bitmap && !self.bitmap.disposed?
    return if @animation.position == 3          # Pantalla: no se toca
    cfg = VisualBattlerConfig

    if cfg::ANIM_USAR_CAJA_VISIBLE
      cx  = vb_contenido_centro_x + @lunge_x + @recoil_x
      arr = vb_contenido_arriba + @lunge_y
      aba = vb_contenido_abajo + @lunge_y
      case @animation.position
      when 0 then cy = arr
      when 2 then cy = aba
      else        cy = (arr + aba) / 2.0
      end
    else
      cx = @ani_ox
      cy = @ani_oy
    end

    if @battler.is_a?(Game_Actor)
      cx += cfg::ANIM_ALIADO_OFFSET_X
      cy += cfg::ANIM_ALIADO_OFFSET_Y
    else
      cx += cfg::ANIM_ENEMIGO_OFFSET_X
      cy += cfg::ANIM_ENEMIGO_OFFSET_Y
    end

    # Si la cámara está acercada, la animación nace donde se ve el monstruo
    k, fx, fy = VisualBattler.camara_datos
    if k > 1.0005
      cx = fx + (cx - fx) * k
      cy = fy + (cy - fy) * k
    end
    @ani_ox = cx
    @ani_oy = cy
  end

  #----------------------------------------------------------------------------
  # Efectos de golpe
  #----------------------------------------------------------------------------
  alias vb60_start_effect start_effect
  def start_effect(effect_type)
    vb60_start_effect(effect_type)
    if effect_type == :whiten
      trigger_knockback
      @vb_shake = VisualBattlerConfig::SHAKE_FRAMES
    end
  end

  alias vb60_update_whiten update_whiten
  def update_whiten
    if VisualBattlerConfig::RED_FLASH
      alpha = 128 - (16 - @effect_duration) * 10
      c = VisualBattlerConfig::FLASH_COLOR
      self.color.set(c.red, c.green, c.blue, alpha)
    else
      vb60_update_whiten
    end
  end

  def trigger_knockback
    return unless @battler
    crit = (@battler.result.critical rescue false)
    fuerza = crit ? VisualBattlerConfig::RETROCESO_CRITICO : VisualBattlerConfig::RETROCESO_GOLPE
    @recoil_x = @battler.is_a?(Game_Actor) ? -fuerza : fuerza
  end

  def start_kinetic_strike(skill)
    return unless @battler && @battler.alive?
    es_fisico = skill.physical? || (skill.damage.formula =~ /atk/i && !(skill.damage.formula =~ /mat/i))
    @is_physical   = es_fisico
    @motion_dir    = @battler.is_a?(Game_Actor) ? 1 : -1
    @motion_stage  = :windup
    @motion_timer  = es_fisico ? 7 : 9
  end

  #----------------------------------------------------------------------------
  # Actualización general
  #----------------------------------------------------------------------------
  alias vb60_update update
  def update
    vb_cam_quitar
    vb60_update
    update_idle_breathing
    update_kinetic_movement
    update_vb_shake
    update_awakening_pulse
    update_anchored_shadow
    update_vb_popups
    vb_cam_aplicar
  end

  def update_idle_breathing
    return unless VisualBattlerConfig::RESPIRACION_ACTIVA
    return unless @battler && @battler.alive? && self.bitmap
    return if @effect_type || @motion_stage != :idle

    @idle_phase += 0.04
    sin_val = Math.sin(@idle_phase)
    z_base  = base_zoom_factor

    self.zoom_y = z_base + sin_val * 0.010
    self.zoom_x = z_base - sin_val * 0.005
  end

  def update_kinetic_movement
    if @motion_stage != :idle
      case @motion_stage
      when :windup
        target = @is_physical ? -22 * @motion_dir : -12 * @motion_dir
        @lunge_x += (target - @lunge_x) * 0.32
        @lunge_y += -1 if !@is_physical
        @motion_timer -= 1
        if @motion_timer <= 0
          @motion_stage = :dash
          @motion_timer = 6
        end

      when :dash
        target = @is_physical ? VisualBattlerConfig::DISTANCIA_GOLPE * @motion_dir : 12 * @motion_dir
        @lunge_x += (target - @lunge_x) * 0.45
        @lunge_y += (-16 - @lunge_y) * 0.35 if !@is_physical
        @motion_timer -= 1
        if @motion_timer <= 0
          @motion_stage = :connect
          @motion_timer = 18
        end

      when :connect
        @motion_timer -= 1
        if @motion_timer <= 0
          @motion_stage = :recover
          @motion_timer = 12
        end

      when :recover
        @lunge_x *= 0.76
        @lunge_y *= 0.76
        @motion_timer -= 1
        if @motion_timer <= 0 || @lunge_x.abs < 1.0
          @lunge_x = 0.0
          @lunge_y = 0.0
          @motion_stage = :idle
        end
      end
    end

    @recoil_x *= 0.82
    @recoil_x = 0.0 if @recoil_x.abs < 1.0

    if @battler
      self.x = base_ground_x + @lunge_x + @recoil_x
      self.y = base_ground_y + @lunge_y
    end
  end

  def update_vb_shake
    return unless @vb_shake && @vb_shake > 0
    @vb_shake -= 1
    offset = (@vb_shake.even? ? 1 : -1) * VisualBattlerConfig::SHAKE_AMOUNT
    self.x += offset
  end

  def update_awakening_pulse
    return unless @battler && @battler.alive?
    is_ready = defined?(Despertar) ? Despertar.ph_full?(@battler) : (@battler.tp >= 100)
    if is_ready
      glow_alpha = (Math.sin(Graphics.frame_count * 0.14) * 45 + 55).to_i
      self.color.set(245, 215, 60, glow_alpha) unless @effect_type == :whiten
    elsif @effect_type != :whiten && self.color.alpha > 0
      self.color.set(0, 0, 0, 0)
    end
  end

  #----------------------------------------------------------------------------
  # Sombra anclada al suelo (aliado más oscuro y marcada que el enemigo)
  #----------------------------------------------------------------------------
  def update_anchored_shadow
    return unless VisualBattlerConfig::SHOW_SHADOW
    return unless @battler
    cfg = VisualBattlerConfig
    es_actor = @battler.is_a?(Game_Actor)
    es_actor_battler = es_actor && cfg::MODO_VISUAL == :battler && !@battler.battler_name.empty?
    return unless @battler.is_a?(Game_Enemy) || es_actor_battler

    if @ground_shadow.nil?
      @ground_shadow = Sprite.new(self.viewport)
      @ground_shadow.bitmap = VisualBattler.shadow_bitmap
      @ground_shadow.ox = @ground_shadow.bitmap.width / 2
      @ground_shadow.oy = @ground_shadow.bitmap.height / 2
    end

    if self.bitmap && !self.bitmap.disposed? && @battler.alive?
      if es_actor
        off_x = cfg::SOMBRA_ALIADO_OFFSET_X
        off_y = cfg::SOMBRA_ALIADO_OFFSET_Y
        escala = cfg::SOMBRA_ALIADO_ESCALA
        aplanado = cfg::SOMBRA_ALIADO_APLANADO
        opac = cfg::SOMBRA_ALIADO_OPACIDAD
      else
        off_x = cfg::SOMBRA_ENEMIGO_OFFSET_X
        off_y = cfg::SOMBRA_ENEMIGO_OFFSET_Y
        escala = cfg::SOMBRA_ENEMIGO_ESCALA
        aplanado = cfg::SOMBRA_ENEMIGO_APLANADO
        opac = cfg::SOMBRA_ENEMIGO_OPACIDAD
      end

      zoom = base_zoom_factor
      lim = vb_limites
      ancho = (lim[3] - lim[2]) * zoom * escala * vb_sombra_mult
      ancho = self.bitmap.width * zoom if ancho <= 0
      zx = [ancho / 150.0, 0.30].max

      pies_y = cfg::SOMBRA_SEGUIR_PIES ? vb_contenido_abajo : base_ground_y

      @vb_sh_zx = zx
      @vb_sh_zy = zx * aplanado
      @vb_sh_x  = vb_contenido_centro_x + (@lunge_x * 0.10) + off_x
      @vb_sh_y  = pies_y + off_y

      @ground_shadow.zoom_x = @vb_sh_zx
      @ground_shadow.zoom_y = @vb_sh_zy
      @ground_shadow.x = @vb_sh_x
      @ground_shadow.y = @vb_sh_y
      @ground_shadow.z = [@battler.screen_z - 1, cfg::SOMBRA_Z_MIN].max
      @ground_shadow.opacity = (opac * self.opacity / 255.0).to_i
      @ground_shadow.visible = self.visible
    else
      @ground_shadow.visible = false
    end
  end

  #----------------------------------------------------------------------------
  # Números flotantes
  #----------------------------------------------------------------------------
  def update_vb_popups
    if @battler && VisualBattlerConfig::POPUP_ACTIVOS
      @vb_popup_cd -= 1 if @vb_popup_cd > 0
      cola = @battler.vb_popup_cola
      if !cola.empty? && @vb_popup_cd <= 0 && self.bitmap
        vb_crear_popup(cola.shift)
        @vb_popup_cd = VisualBattlerConfig::POPUP_ESCALONADO
      end
    end
    return if @vb_popups.empty?

    k, fx, fy = VisualBattler.camara_datos
    @vb_popups.delete_if do |p|
      p.update(k, fx, fy)
      if p.listo?
        p.dispose
        true
      else
        false
      end
    end
  end

  def vb_crear_popup(entrada)
    tipo, valor, extra = entrada
    cfg = VisualBattlerConfig
    crit = false

    case tipo
    when :dano
      if extra
        crit = true
        sub = cfg::POPUP_CRITICO_TEXTO ? cfg::POPUP_CRITICO_TEXTO_STR : nil
        bmp, propio = VisualBattler.popup_bitmap(valor.to_s, cfg::POPUP_TAM_CRITICO,
          cfg::POPUP_COLOR_CRITICO, sub, cfg::POPUP_TAM_TEXTO_CRITICO, cfg::POPUP_COLOR_CRITICO)
      else
        bmp, propio = VisualBattler.popup_bitmap(valor.to_s, cfg::POPUP_TAM_DANO, cfg::POPUP_COLOR_DANO)
      end
    when :residual
      col = extra ? Color.new(extra[0], extra[1], extra[2]) : cfg::POPUP_COLOR_RESIDUAL
      bmp, propio = VisualBattler.popup_bitmap(valor.to_s, cfg::POPUP_TAM_RESIDUAL, col)
    when :cura
      bmp, propio = VisualBattler.popup_bitmap("+" + valor.to_s, cfg::POPUP_TAM_CURA, cfg::POPUP_COLOR_CURA)
    when :cero
      bmp, propio = VisualBattler.popup_bitmap("0", cfg::POPUP_TAM_DANO, cfg::POPUP_COLOR_CERO)
    when :texto
      col = extra ? Color.new(extra[0], extra[1], extra[2]) : cfg::POPUP_COLOR_FALLO
      bmp, propio = VisualBattler.popup_bitmap(valor.to_s, cfg::POPUP_TAM_FALLO, col)
    else
      return
    end

    cx  = vb_contenido_centro_x
    arr = vb_contenido_arriba
    aba = vb_contenido_abajo
    y = aba - (aba - arr) * cfg::POPUP_ALTURA_CUERPO

    if @battler.is_a?(Game_Actor)
      cx += cfg::POPUP_ALIADO_OFFSET_X
      y  += cfg::POPUP_ALIADO_OFFSET_Y
    else
      cx += cfg::POPUP_ENEMIGO_OFFSET_X
      y  += cfg::POPUP_ENEMIGO_OFFSET_Y
    end

    # Pequeña separación si hay varios números a la vez
    n = @vb_popups.size
    cx += [0, 18, -18, 34, -34][n % 5]
    vx = (rand - 0.5) * 1.6

    @vb_popups.push(Sprite_VBPopup.new(self.viewport, bmp, propio, cx, y, vx, crit, 0))
  end

  #----------------------------------------------------------------------------
  # Cámara: se quita antes de actualizar y se vuelve a poner al final, así los
  # valores originales de zoom nunca se acumulan.
  #----------------------------------------------------------------------------
  def vb_cam_quitar
    return unless @vb_cam_on
    @vb_cam_on = false
    self.zoom_x = @vb_cam_zx if (self.zoom_x - @vb_cam_zx_out).abs < 0.0001
    self.zoom_y = @vb_cam_zy if (self.zoom_y - @vb_cam_zy_out).abs < 0.0001
    self.x = @vb_cam_x if (self.x - @vb_cam_x_out).abs < 1.0
    self.y = @vb_cam_y if (self.y - @vb_cam_y_out).abs < 1.0
  end

  def vb_cam_aplicar
    k, fx, fy = VisualBattler.camara_datos
    return if k <= 1.0005
    # Sprites sin monstruo no reciben posición nueva por frame: no tocarlos
    return unless @battler && self.bitmap && !self.bitmap.disposed?

    @vb_cam_zx = self.zoom_x
    @vb_cam_zy = self.zoom_y
    self.zoom_x = @vb_cam_zx * k
    self.zoom_y = @vb_cam_zy * k
    @vb_cam_zx_out = self.zoom_x
    @vb_cam_zy_out = self.zoom_y
    @vb_cam_x = self.x
    @vb_cam_y = self.y
    self.x = fx + (self.x - fx) * k
    self.y = fy + (self.y - fy) * k
    @vb_cam_x_out = self.x
    @vb_cam_y_out = self.y
    @vb_cam_on = true

    if @ground_shadow && @vb_sh_x && @ground_shadow.visible
      @ground_shadow.zoom_x = @vb_sh_zx * k
      @ground_shadow.zoom_y = @vb_sh_zy * k
      @ground_shadow.x = fx + (@vb_sh_x - fx) * k
      @ground_shadow.y = fy + (@vb_sh_y - fy) * k
    end
  end

  alias vb60_dispose dispose
  def dispose
    if @vb_popups
      @vb_popups.each { |p| p.dispose }
      @vb_popups.clear
    end
    if @ground_shadow
      @ground_shadow.dispose
      @ground_shadow = nil
    end
    vb60_dispose
  end
end

#==============================================================================
# ■ Spriteset_Battle (cámara, destello, sacudida y partículas)
#==============================================================================
class Spriteset_Battle
  alias vb60_initialize initialize
  def initialize
    @vb_listo = false
    VisualBattler.camara_reset
    VisualBattler.hookear_actor
    VisualBattler.pausar_hp_directo = false
    vb60_initialize
    vb_crear_extras
    VisualBattler.spriteset = self
    @vb_listo = true
  end

  def vb_crear_extras
    # Destello de pantalla (un solo sprite, oculto cuando no se usa)
    vp = @viewport2 || @viewport1
    @vb_flash_sprite = Sprite.new(vp)
    bmp = Bitmap.new(Graphics.width, Graphics.height)
    bmp.fill_rect(bmp.rect, Color.new(255, 255, 255, 255))
    @vb_flash_sprite.bitmap = bmp
    @vb_flash_sprite.z = 3000
    @vb_flash_sprite.visible = false
    @vb_flash_sprite.opacity = 0
    @vb_flash_t = 0
    @vb_flash_n = 1
    @vb_flash_a = 0

    # Sacudida de pantalla
    @vb_sk_t = 0
    @vb_sk_n = 1
    @vb_sk_a = 0

    # Partículas ambientales
    @vb_motas = []
    @vb_mota_bmps = []
    @vb_fondos = {}
    cfg = VisualBattlerConfig
    return unless cfg::PARTICULAS_ACTIVAS
    cfg::PARTICULAS_COLORES.each do |c|
      fila = []
      cfg::PARTICULAS_TAMANOS.each { |r| fila.push(VisualBattler.bitmap_mota(r, c)) }
      @vb_mota_bmps.push(fila)
    end
    return if @vb_mota_bmps.empty?
    cfg::PARTICULAS_CANTIDAD.times do
      @vb_motas.push(Sprite_VBMota.new(@viewport1, @vb_mota_bmps))
    end
  end

  def vb_flash(color, frames)
    return unless @vb_flash_sprite
    @vb_flash_sprite.color.set(color.red, color.green, color.blue, 255)
    @vb_flash_a = color.alpha
    @vb_flash_n = [frames, 1].max
    @vb_flash_t = @vb_flash_n
  end

  def vb_sacudir(amplitud, frames)
    @vb_sk_a = amplitud
    @vb_sk_n = [frames, 1].max
    @vb_sk_t = @vb_sk_n
  end

  alias vb60_update update
  def update
    unless @vb_listo
      vb60_update
      return
    end
    VisualBattler.camara_update
    vb60_update
    k, fx, fy = VisualBattler.camara_datos
    vb_enrutar_popups
    vb_camara_fondos(k, fx, fy)
    vb_update_motas(k, fx, fy)
    vb_update_flash
    vb_update_sacudida
  end

  # Aplica el zoom al fondo de batalla (los viewports no tienen zoom propio)
  def vb_camara_fondos(k, fx, fy)
    [@back1_sprite, @back2_sprite].each do |s|
      next if s.nil? || s.disposed?
      st = (@vb_fondos[s.object_id] ||= { :x => s.x, :y => s.y, :zx => s.zoom_x, :zy => s.zoom_y, :on => false })
      if k <= 1.0005
        if st[:on]
          s.x = st[:x]; s.y = st[:y]
          s.zoom_x = st[:zx]; s.zoom_y = st[:zy]
          st[:on] = false
        end
        st[:x] = s.x; st[:y] = s.y
        st[:zx] = s.zoom_x; st[:zy] = s.zoom_y
      else
        s.zoom_x = st[:zx] * k
        s.zoom_y = st[:zy] * k
        s.x = fx + (st[:x] - fx) * k
        s.y = fy + (st[:y] - fy) * k
        st[:on] = true
      end
    end
  end

  # Si un actor tiene números en cola pero ningún sprite con bitmap lo dibuja
  # (por ejemplo tras un relevo), se pasan al sprite visible del aliado.
  def vb_enrutar_popups
    return unless VisualBattlerConfig::POPUP_ACTIVOS
    return unless @actor_sprites && $game_party
    $game_party.all_members.each do |m|
      cola = m.vb_popup_cola
      next if cola.empty?
      propio = @actor_sprites.find { |s| s.battler.equal?(m) && s.bitmap && !s.bitmap.disposed? }
      next if propio
      destino = @actor_sprites.find { |s| s.battler && s.visible && s.bitmap && !s.bitmap.disposed? }
      destino ||= @actor_sprites.find { |s| s.battler && s.bitmap && !s.bitmap.disposed? }
      next unless destino
      next if destino.battler.equal?(m)
      destino.battler.vb_popup_cola.concat(cola)
      cola.clear
    end
  end

  def vb_update_motas(k, fx, fy)
    return if @vb_motas.nil? || @vb_motas.empty?
    @vb_motas.each { |m| m.update(k, fx, fy) }
  end

  def vb_update_flash
    return unless @vb_flash_sprite
    if @vb_flash_t > 0
      @vb_flash_t -= 1
      @vb_flash_sprite.opacity = (@vb_flash_a * @vb_flash_t / @vb_flash_n.to_f).to_i
      @vb_flash_sprite.visible = true
    elsif @vb_flash_sprite.visible
      @vb_flash_sprite.visible = false
      @vb_flash_sprite.opacity = 0
    end
  end

  def vb_update_sacudida
    return unless @vb_sk_t > 0
    @vb_sk_t -= 1
    f = @vb_sk_t / @vb_sk_n.to_f
    desplazamiento = ((@vb_sk_t.even? ? 1 : -1) * @vb_sk_a * f).round
    @viewport1.ox += desplazamiento
  end

  alias vb60_dispose dispose
  def dispose
    VisualBattler.spriteset = nil
    VisualBattler.camara_reset
    if @vb_motas
      @vb_motas.each { |m| m.dispose }
      @vb_motas.clear
    end
    if @vb_mota_bmps
      @vb_mota_bmps.each { |fila| fila.each { |b| b.dispose unless b.disposed? } }
      @vb_mota_bmps.clear
    end
    if @vb_flash_sprite
      b = @vb_flash_sprite.bitmap
      @vb_flash_sprite.dispose
      b.dispose if b && !b.disposed?
      @vb_flash_sprite = nil
    end
    vb60_dispose
    VisualBattler.liberar_cache
  end
end

#==============================================================================
# ■ Window_BattleLog (el impacto se dispara cuando el daño se hace visible)
#==============================================================================
class Window_BattleLog < Window_Selectable
  alias vb60_display_hp_damage display_hp_damage
  def display_hp_damage(target, item)
    if target.result.hp_damage > 0
      VisualBattler.impacto(target, target.result.critical)
    end
    VisualBattler.respaldo_log(target, :dano)
    vb60_display_hp_damage(target, item)
    target.vb_popup_directo = false
  end

  alias vb62_display_miss display_miss
  def display_miss(target, item)
    VisualBattler.respaldo_log(target, :fallo)
    vb62_display_miss(target, item)
    target.vb_popup_directo = false
  end

  alias vb62_display_evasion display_evasion
  def display_evasion(target, item)
    VisualBattler.respaldo_log(target, :esquiva)
    vb62_display_evasion(target, item)
    target.vb_popup_directo = false
  end
end

#==============================================================================
# ■ Scene_Battle
#==============================================================================
class Scene_Battle < Scene_Base
  alias vb60_use_item use_item
  def use_item
    item = @subject ? @subject.current_action.item : nil
    if item && item.is_a?(RPG::Skill)
      spr = sprite_for_battler(@subject)
      spr.start_kinetic_strike(item) if spr && spr.respond_to?(:start_kinetic_strike)
      VisualBattler.camara_accion(@subject, item)
    end
    vb60_use_item
  end

  # Al terminar la acción la cámara vuelve suavemente a 1.0
  alias vb60_process_action_end process_action_end
  def process_action_end
    VisualBattler.camara_soltar_en(0)
    vb60_process_action_end
  end

  def sprite_for_battler(battler)
    return nil unless @spriteset
    if battler.is_a?(Game_Actor)
      actores = @spriteset.instance_variable_get(:@actor_sprites).to_a
      return actores.find { |s| s && s.battler == battler } || actores.first
    else
      enemigos = @spriteset.instance_variable_get(:@enemy_sprites).to_a
      return enemigos.find { |s| s && s.battler == battler } || enemigos.first
    end
  end
end

#==============================================================================
# ■ BattleManager (sin números de hp directo en las pantallas finales)
#==============================================================================
module BattleManager
  class << self
    alias vb63_process_victory process_victory
    def process_victory
      VisualBattler.pausar_hp_directo = true
      vb63_process_victory
    end

    alias vb63_process_defeat process_defeat
    def process_defeat
      VisualBattler.pausar_hp_directo = true
      vb63_process_defeat
    end
  end
end
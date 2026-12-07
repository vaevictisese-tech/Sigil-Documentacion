# VERSIÓN 1.1 | 2026-10-18 | Resolución ajustable, fondos que cubren la pantalla y transición de combate
#==============================================================================
# ■ 00 - BASE_PANTALLA
#------------------------------------------------------------------------------
# UTILIDAD COMUN. Va ARRIBA DE TODO en el editor de scripts, antes de
# 00_BASE_ETIQUETAS y de todos los módulos.
# (Los módulos que calculan posiciones al cargarse, como 17 VISUAL_BATTLER,
# necesitan que la pantalla ya tenga su tamaño final.)
#
# QUÉ HACE
#   1) Cambia la resolución del juego con Graphics.resize_screen.
#      VX Ace admite hasta 640 x 480; es el tamaño recomendado.
#      El juego original es 544 x 416 (puedes volver a él en cualquier momento).
#   2) Los fondos de batalla (y opcionalmente el del título) se amplían para
#      cubrir toda la pantalla si su imagen es más chica.
#   3) La transición de inicio de combate puede usar una imagen del tamaño de
#      tu pantalla (la original de 544x416 se repite y queda con "varios
#      centros" en 640x480). Pon BattleStart_640.png en Graphics/System/.
#
# CÓMO CAMBIAR LA RESOLUCIÓN
#   Edita ANCHO y ALTO abajo. Valores de la misma proporción que el original:
#       544 x 416   original
#       640 x 480   recomendado (20 x 15 casillas)
#   Si algo se ve mal, vuelve a poner 544 x 416: todo queda como estaba.
#
# ETIQUETAS: este módulo no usa etiquetas.
#
# QUÉ REVISAR DESPUÉS DE CAMBIARLA (y avisar con capturas si algo falla)
#   [ ] Menú de título y menú principal      [ ] Menú de guardado
#   [ ] Combate: HUD, medallón, historial    [ ] Menú de habilidades y de estado
#   [ ] PC (cajas y fichas)                  [ ] Tiendas y mensajes
#   [ ] Mapas chicos (de menos de 20 x 15 casillas se ven con borde negro)
#==============================================================================

module PantallaConfig
  #--------------------------------------------------------------------------
  # AJUSTES
  #--------------------------------------------------------------------------
  ANCHO = 640
  ALTO  = 480

  # Permite tamaños mayores a 640 x 480 (no recomendado: puede dar errores)
  PERMITIR_MAYOR = false

  # Amplía los fondos de combate si no cubren la pantalla
  CUBRIR_FONDOS_BATALLA = true
  # Amplía las imágenes del menú de título si no cubren la pantalla
  CUBRIR_FONDO_TITULO   = true

  # Imagen de la transición de inicio de combate (Graphics/System/, sin extensión).
  #   "BattleStart_640"  imagen para 640x480 (si no existe, se usa la original)
  #   :fundido           fundido a negro simple, sin imagen
  #   nil                transición original del motor
  TRANSICION_COMBATE = "BattleStart_640"

  #--------------------------------------------------------------------------
  # Tamaño válido (544 x 416 como mínimo)
  #--------------------------------------------------------------------------
  def self.tamano
    w = [ANCHO.to_i, 544].max
    h = [ALTO.to_i, 416].max
    unless PERMITIR_MAYOR
      w = [w, 640].min
      h = [h, 480].min
    end
    [w, h]
  end

  # Escala para que una imagen cubra la pantalla (nunca la achica)
  def self.escala_cubrir(bitmap)
    return 1.0 unless bitmap && bitmap.width > 0 && bitmap.height > 0
    z = [Graphics.width.to_f / bitmap.width, Graphics.height.to_f / bitmap.height].max
    z < 1.0 ? 1.0 : z
  end
end

#==============================================================================
# ■ Cambio de resolución (se ejecuta al cargar este script)
#==============================================================================
begin
  _w, _h = PantallaConfig.tamano
  Graphics.resize_screen(_w, _h) if Graphics.width != _w || Graphics.height != _h
rescue => e
  msgbox("00_BASE_PANTALLA: no se pudo cambiar la resolución.\n#{e.message}\n\n" +
         "El juego seguirá en la resolución original.")
end

#==============================================================================
# ■ Fondos de combate que cubren la pantalla
#==============================================================================
class Spriteset_Battle
  alias pantalla_center_sprite center_sprite
  def center_sprite(sprite)
    pantalla_center_sprite(sprite)
    return unless PantallaConfig::CUBRIR_FONDOS_BATALLA && sprite.bitmap
    sprite.zoom_x = sprite.zoom_y = PantallaConfig.escala_cubrir(sprite.bitmap)
  end
end

#==============================================================================
# ■ Fondos del menú de título que cubren la pantalla
#==============================================================================
class Scene_Title < Scene_Base
  alias pantalla_title_center_sprite center_sprite
  def center_sprite(sprite)
    pantalla_title_center_sprite(sprite)
    return unless PantallaConfig::CUBRIR_FONDO_TITULO && sprite.bitmap
    sprite.zoom_x = sprite.zoom_y = PantallaConfig.escala_cubrir(sprite.bitmap)
  end
end

#==============================================================================
# ■ Transición de inicio de combate con imagen del tamaño de la pantalla
#==============================================================================
class Scene_Map < Scene_Base
  alias pantalla_perform_battle_transition perform_battle_transition
  def perform_battle_transition
    img = PantallaConfig::TRANSICION_COMBATE
    if img == :fundido
      Graphics.transition(40)
      Graphics.freeze
    elsif img.is_a?(String) && PantallaConfig.imagen_sistema?(img)
      Graphics.transition(60, "Graphics/System/#{img}", 100)
      Graphics.freeze
    else
      pantalla_perform_battle_transition
    end
  end
end

module PantallaConfig
  def self.imagen_sistema?(nombre)
    Cache.system(nombre)
    true
  rescue
    false
  end
end

# VERSIÓN 1.0 | 2026-10-19 | Parálisis y Miedo con chance (como Pokémon) en vez de bloqueo total
#==============================================================================
# ■ 23 - MODULO_REGLAS_DE_ESTADOS
#------------------------------------------------------------------------------
# Antes el Miedo del Awakening de Terror y la Parálisis del juego base dejaban
# al monstruo SIN ACTUAR todos los turnos que duraban. Ahora funcionan así:
#
#   PARÁLISIS (estado de la base de datos)
#     - Velocidad x0.5 mientras dure.
#     - Cada turno tiene un 25% de chance de no poder moverse. El resto de
#       las veces actúa normal. Sale el aviso en el historial.
#
#   MIEDO (Awakening de Terror)
#     - Dura 3 turnos. Cada turno tiene un 40% de chance de no actuar.
#     - Ya no impide elegir comando ni actúa como un "Dormir".
#
#   Solo afecta a HABILIDADES. Los objetos (como las cápsulas) no se pierden.
#   Dormir y demás estados que impiden actuar no cambian.
#
# CÓMO SE RECONOCE LA PARÁLISIS (cualquiera de estas tres formas)
#   a) La nota del estado tiene la etiqueta   [paralisis]
#   b) Su ID está en ParalisisConfig::IDS
#   c) Su nombre contiene "paral" (Parálisis, Paralizado...)
#      (se apaga con DETECTAR_POR_NOMBRE = false)
#
# ETIQUETAS (en la nota de un ESTADO)
#   [paralisis]      el estado funciona con las reglas de arriba
#
# NECESITA: 10 DESPERTAR v2.9 o más nuevo (el Miedo ya no bloquea por sí solo).
# ORDEN EN EL EDITOR: debajo del 22.
#==============================================================================

module ParalisisConfig
  IDS                    = []      # IDs de estados de parálisis (opcional)
  DETECTAR_POR_NOMBRE    = true
  CHANCE_SIN_ACTUAR      = 0.25    # Parálisis: chance de perder el turno
  FACTOR_VELOCIDAD       = 0.5     # Parálisis: multiplicador de Velocidad
  MIEDO_CHANCE           = 0.40    # Miedo: chance de perder el turno

  MSG_PARALISIS = "¡%s está paralizado! ¡No puede moverse!"
  MSG_MIEDO     = "¡%s tiene miedo y no pudo actuar!"
end

module Paralisis
  def self.estado?(st)
    return false unless st
    return true if Etiquetas.flag?(st.note, "paralisis")
    return true if ParalisisConfig::IDS.include?(st.id)
    return true if ParalisisConfig::DETECTAR_POR_NOMBRE && st.name.to_s =~ /paral/i
    false
  end

  def self.log(texto)
    if SceneManager.scene_is?(Scene_Battle)
      ventana = SceneManager.scene.instance_variable_get(:@log_window)
      ventana.add_text(texto) if ventana
    end
  end
end

#==============================================================================
# ■ La parálisis ya no impide actuar por sí sola, y baja la Velocidad
#==============================================================================
class Game_BattlerBase
  alias reglas_estados_restriction restriction
  def restriction
    states.collect { |st| Paralisis.estado?(st) ? 0 : st.restriction }.push(0).max
  end

  alias reglas_estados_param param
  def param(param_id)
    valor = reglas_estados_param(param_id)
    if param_id == 6 && states.any? { |st| Paralisis.estado?(st) }
      valor = (valor * ParalisisConfig::FACTOR_VELOCIDAD).to_i
    end
    valor
  end
end

#==============================================================================
# ■ Perder el turno por parálisis o miedo
#==============================================================================
class Game_Battler < Game_BattlerBase
  # true si este turno no puede actuar (y ya avisó en el historial)
  def pierde_turno_por_estado?
    if states.any? { |st| Paralisis.estado?(st) } && rand < ParalisisConfig::CHANCE_SIN_ACTUAR
      Paralisis.log(sprintf(ParalisisConfig::MSG_PARALISIS, name))
      return true
    end
    if respond_to?(:despertar_buff) && despertar_buff(:miedo) && rand < ParalisisConfig::MIEDO_CHANCE
      Paralisis.log(sprintf(ParalisisConfig::MSG_MIEDO, name))
      return true
    end
    false
  end
end

class Scene_Battle < Scene_Base
  alias reglas_estados_execute_action execute_action
  def execute_action
    accion = @subject ? @subject.current_action : nil
    item = accion ? accion.item : nil
    if item.is_a?(RPG::Skill) && @subject.pierde_turno_por_estado?
      return
    end
    reglas_estados_execute_action
  end
end

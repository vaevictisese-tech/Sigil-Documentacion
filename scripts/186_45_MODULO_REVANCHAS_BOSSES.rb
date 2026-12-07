# VERSIÓN 1.0 | 2026-11-25 | Módulo Universal de Revanchas, Escalado de Bosses y Peaje
#==============================================================================
# ■ 45 - MODULO_REVANCHAS_BOSSES
#------------------------------------------------------------------------------
# Sistema modular para Jefes y Élites en RPG Maker VX Ace (RGSS3 / Ruby 1.9.2).
#
# CARACTERÍSTICAS:
# 1) Piso de nivel base inamovible: nunca pelea por debajo de su nivel base.
# 2) Escalado dinámico en revanchas: si el jugador lleva monstruos de nivel
#    superior al nivel base, el boss escala a la par del nivel máximo del grupo.
# 3) Ítem genérico de invocación (peaje): consumido antes de la batalla para
#    prevenir trucos de reinicio.
# 4) Integración con Santuario: si hay derrota/wipe, se ejecuta el castigo
#    completo de 18_MODULO_SANTUARIO y el boss queda cerrado.
# 5) Sistema de Botín Ponderado configurable por Boss (reliquias, gemas, etc.).
#
# =============================================================================
# ■ GUÍA DE ETIQUETAS EN NOTAS DE LA BD (Pestaña Enemigos):
# =============================================================================
# [nivel_base: N]  -> Nivel mínimo garantizado del boss (ej: [nivel_base: 15]).
#                     Si no se pone, toma el [nivel: N] que ya tenga.
#
# =============================================================================
# ■ CÓMO USAR EN UN EVENTO DE MAPA (Altar / Restos del Boss):
# =============================================================================
# En el evento del boss o su altar, usá en el comando "Llamar Script":
#
#   RevanchasBoss.iniciar(:custodio, 54, [
#     [:item, 70, 40],       # 40% chance de dropear ítem ID 70
#     [:arma, 12, 20],       # 20% chance de dropear arma ID 12
#     [:armadura, 8, 15]     # 15% chance de dropear armadura/mortaja ID 8
#   ])
#
# Parámetros:
#   :clave       -> Identificador único del boss (ej: :custodio, :xargath).
#   tropa_id     -> ID de la tropa en la BD.
#   drops        -> Array con premios de revancha: [:tipo, id, % chance].
#==============================================================================

module RevanchasConfig
  # ID del ítem genérico en la Base de Datos para convocar almas de bosses
  ID_ITEM_INVOCACION = 50

  # Nombre del ítem si se quiere mostrar por mensaje
  NOMBRE_ITEM_INVOCACION = "Efigie de Convocación"

  # Offset opcional sobre el nivel del jugador en revancha (0 = a la par, +1 = un nivel arriba)
  OFFSET_NIVEL_REVANCHA = 0

  # Mensajes en pantalla
  TXT_NECESITA_ITEM = "El altar exige una \\C[14]#{NOMBRE_ITEM_INVOCACION}\\C[0] para despertar el alma del Custodio."
  TXT_CONFIRMAR     = "¿Deseas entregar la \\C[14]#{NOMBRE_ITEM_INVOCACION}\\C[0] y desatar la revancha?"
  TXT_CONSUMIDO     = "La efigie arde en cenizas. El sello despierta..."
  TXT_VICTORIA      = "El alma del Custodio ha sido sometida una vez más."
  TXT_DROP_EXITO    = "¡Has obtenido \\C[2]%s\\C[0] de los restos calcinados!"
end

#==============================================================================
# ■ Game_System: Registro persistente de victorias de Bosses
#==============================================================================
class Game_System
  def bosses_derrotados
    @bosses_derrotados ||= {}
    @bosses_derrotados
  end

  def boss_vencido?(clave)
    bosses_derrotados[clave] == true
  end

  def registrar_boss_vencido(clave)
    bosses_derrotados[clave] = true
  end
end

#==============================================================================
# ■ Interceptor de Nivel en Combate (Integración con 31_MODULO_ESCALADO_ZONAS)
#==============================================================================
module ZonaEscalado
  class << self
    alias revanchas_calcular_nivel_para_enemigo calcular_nivel_para_enemigo
    def calcular_nivel_para_enemigo(enemy_obj)
      raw_note = enemy_obj ? enemy_obj.note.to_s.gsub(/\r\n|\r|\n/, " ") : ""

      # 1. Si es un Boss o Élite, comprobamos si tiene nivel base
      if enemy_obj && (enemy_obj.note =~ /\[(?:boss|jefe|elite)\]/i)
        nivel_base = nil
        if raw_note =~ /\[nivel_base:\s*(\d+)\]/i
          nivel_base = $1.to_i
        elsif raw_note =~ Etiquetas.re("nivel", Etiquetas::NUM)
          nivel_base = $1.to_i
        end

        if nivel_base
          ref = nivel_referencia_jugador
          # Regla de Oro:
          # Si el jugador supera el nivel base -> Escala hacia arriba a la par del jugador
          # Si el jugador está por debajo o igual -> Pelea exactamente en su nivel base
          nivel_calculado = [nivel_base, ref + RevanchasConfig::OFFSET_NIVEL_REVANCHA].max
          cfg = ZonaEscaladoConfig
          return [[nivel_calculado, cfg::NIVEL_MINIMO_GLOBAL].max, cfg::NIVEL_MAXIMO_GLOBAL].min
        end
      end

      # Flujo normal para el resto de enemigos
      revanchas_calcular_nivel_para_enemigo(enemy_obj)
    end
  end
end

#==============================================================================
# ■ Motor de Revanchas: Control de Flujo, Peaje y Botín
#==============================================================================
module RevanchasBoss
  @boss_actual_clave = nil
  @drops_actuales    = []

  class << self
    attr_accessor :boss_actual_clave, :drops_actuales
  end

  def self.item_invocacion
    id = RevanchasConfig::ID_ITEM_INVOCACION
    (id > 0 && $data_items) ? $data_items[id] : nil
  end

  def self.tiene_item?
    it = item_invocacion
    return false unless it
    $game_party.item_number(it) > 0
  end

  def self.derrotado?(clave)
    $game_system.boss_vencido?(clave)
  end

  # Flujo principal para llamar desde eventos de mapa
  def self.iniciar(clave, tropa_id, drops = [])
    @boss_actual_clave = clave
    @drops_actuales    = drops || []

    # 1. Si nunca fue derrotado, es la primera batalla (historia / paso bloqueado)
    unless derrotado?(clave)
      BattleManager.setup(tropa_id, true, false) # can_escape = false, can_lose = true
      SceneManager.call(Scene_Battle)
      return
    end

    # 2. Si ya fue derrotado, exige el ítem de invocación para la revancha
    it = item_invocacion
    unless tiene_item?
      $game_message.add(RevanchasConfig::TXT_NECESITA_ITEM)
      return
    end

    # Confirmación de invocación
    $game_message.add(RevanchasConfig::TXT_CONFIRMAR)
    $game_message.choices.concat(["Sí, convocar", "Cancelar"])
    $game_message.choice_proc = Proc.new do |idx|
      if idx == 0
        ejecutar_invocacion(clave, tropa_id)
      end
    end
  end

  def self.ejecutar_invocacion(clave, tropa_id)
    it = item_invocacion
    return unless it && $game_party.item_number(it) > 0

    # Consumo estricto del ítem antes de entrar al combate
    $game_party.lose_item(it, 1)
    Sound.play_use_item rescue nil
    $game_message.add(RevanchasConfig::TXT_CONSUMIDO)

    # Iniciar batalla
    BattleManager.setup(tropa_id, true, false)
    SceneManager.call(Scene_Battle)
  end

  # Procesa las recompensas si gana la revancha
  def self.procesar_victoria_revancha
    return unless @boss_actual_clave
    $game_system.registrar_boss_vencido(@boss_actual_clave)

    # Tirada de Botín Ponderado
    if @drops_actuales && !@drops_actuales.empty?
      @drops_actuales.each do |tipo, item_id, chance|
        if rand(100) < chance
          item_obj = case tipo
                     when :item      then $data_items[item_id]
                     when :arma      then $data_weapons[item_id]
                     when :armadura  then $data_armors[item_id]
                     else nil
                     end

          if item_obj
            $game_party.gain_item(item_obj, 1)
            $game_message.add(sprintf(RevanchasConfig::TXT_DROP_EXITO, item_obj.name))
          end
        end
      end
    end

    # Limpieza
    @boss_actual_clave = nil
    @drops_actuales    = []
  end

  def self.procesar_derrota_revancha
    # El ítem ya fue consumido antes de la batalla.
    # Solo limpiamos las referencias del encuentro actual.
    @boss_actual_clave = nil
    @drops_actuales    = []
  end
end

#==============================================================================
# ■ BattleManager: Integración con Victoria y Santuario
#==============================================================================
class << BattleManager
  alias revanchas_battle_end battle_end
  def battle_end(result)
    revanchas_battle_end(result)

    case result
    when 0 # Victoria
      RevanchasBoss.procesar_victoria_revancha if RevanchasBoss.boss_actual_clave
    when 2 # Derrota / Wipe
      RevanchasBoss.procesar_derrota_revancha if RevanchasBoss.boss_actual_clave
      # Si hay derrota, 18_MODULO_SANTUARIO ya interceptó process_defeat
      # y ejecutó la pérdida de oro y transporte.
    else   # Huida o aborto
      RevanchasBoss.procesar_derrota_revancha if RevanchasBoss.boss_actual_clave
    end
  end
end
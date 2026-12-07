# VERSIÓN 2.1 | 2026-10-20 | Santuario: rescate también en batallas perdibles y red de seguridad en el mapa
#==============================================================================
# ■ 18 - MODULO_SANTUARIO
#------------------------------------------------------------------------------
# Define qué pasa cuando te quedas sin monstruos y protege contra el Game Over
# permanente, sin regalar sellos.
#
# REGLAS
#   1) Un monstruo con el alma quebrada (0 sellos) NUNCA puede pelear, aunque
#      esté vivo, aunque sea el único, y aunque el motor lo reviva con 1 PV.
#   2) Si no queda ningún monstruo útil en el equipo, la batalla se pierde.
#      En vez de Game Over:
#        - Pierdes un porcentaje de tu oro (PERDIDA_ORO).
#        - Despiertas en el último Santuario que registraste.
#        - Los monstruos del equipo que conservan sellos se recuperan por completo.
#        - Los de alma quebrada siguen caídos para siempre.
#   3) RESCATE DEL ÚLTIMO MONSTRUO: si ese era el ÚLTIMO monstruo con sellos que
#      tenías (ni en el equipo ni en la PC queda ninguno con al menos 1 sello),
#      el Santuario le devuelve SELLOS_RESCATE sello(s) y lo cura. Es lo único
#      que el Santuario recupera: nunca te quedas en 0 y puedes salir a capturar
#      más monstruos. Se repite cada vez que vuelvas a caer así.
#   4) Mientras no quede ningún monstruo útil no hay encuentros aleatorios.
#   5) Las batallas "que se pueden perder" (eventos con "Continuar aunque pierda")
#      NO cambian mientras te quede algún monstruo con sellos. Pero si en una de
#      ellas se quiebra el último monstruo que tienes, el rescate se aplica igual
#      (si no, quedarías atascado: sin poder pelear y sin salida).
#   6) RED DE SEGURIDAD: al volver al mapa, si todos tus monstruos (equipo y PC)
#      tienen el alma quebrada, se aplica el rescate (1 sello y viaje al Santuario,
#      sin pérdida de oro). Así una partida que ya estaba atascada se arregla sola.
#
#   La purificación por oro (restaurar sellos pagando en un altar) quedó
#   DESACTIVADA: recuperar sellos tiene que costar de verdad. Se puede volver a
#   activar con PURIFICACION_POR_ORO = true (más abajo). Los objetos con la
#   etiqueta [restaurar_sello:N] (módulo 02) siguen funcionando.
#
# LLAMADAS DE SCRIPT (comando "Script" de un evento)
#   Santuario.registrar            guarda ESTE lugar como tu Santuario
#   Santuario.hay_quebradas?       true si algún monstruo del equipo tiene el alma quebrada
#   Santuario.hay_sellos_rotos?    true si falta algún sello en el equipo
#   (Si activas PURIFICACION_POR_ORO: Santuario.informe, purificar_slot(0-3),
#    purificar_todos.)
#
# ETIQUETAS (en la nota de un OBJETO, definidas en el módulo 02)
#   [restaurar_sello:N]   el objeto devuelve N sellos
#
# NECESITA: 01 CORE_MONSTRUOS y 02 MOTOR_COMBATE (sellos y relevo).
# ORDEN EN EL EDITOR: debajo del 17.
# SIN SANTUARIO: mientras no registres ninguno ni pongas MAPA_ID, la derrota
# sigue siendo el Game Over de siempre.
#==============================================================================

module SantuarioConfig
  ACTIVO = true

  # Porcentaje de oro que se pierde al caer (0.25 = 25%)
  PERDIDA_ORO = 0.25

  # Sellos que el Santuario devuelve al último monstruo que te queda
  SELLOS_RESCATE = 1

  # Santuario por defecto si nunca se llamó a Santuario.registrar
  # (MAPA_ID 0 = ninguno). X, Y y DIR (2 abajo, 4 izq, 6 der, 8 arriba)
  MAPA_ID = 0
  X       = 0
  Y       = 0
  DIR     = 2

  # Sin monstruos útiles no hay encuentros aleatorios
  BLOQUEAR_ENCUENTROS = true

  # Purificación pagando en un altar (DESACTIVADA por defecto)
  PURIFICACION_POR_ORO   = false
  COSTO_ORO_POR_SELLO    = 300
  ID_OBJETO              = 0   # objeto extra (0 = ninguno)
  COSTO_OBJETO_POR_SELLO = 1

  # Textos
  TXT_REGISTRADO = "Tu alma queda atada a este Santuario."
  TXT_CAIDA      = ["Las almas cedieron. Todo se apaga...",
                    "Despiertas entre velas y ceniza, en el Santuario."]
  TXT_RESCATE    = ["Tu último monstruo cayó y su Sigil se quebró del todo.",
                    "El Santuario lo recoge antes de que sea tarde.",
                    "%s recupera %d sello(s). Sal a capturar más monstruos."]
  TXT_ORO        = "La caída te costó %d de oro."
  TXT_QUEBRADAS  = "%d alma(s) quebradas no volverán a luchar."
  TXT_SIN_PURIFICAR = "El Santuario ya no purifica sellos: solo acoge al último monstruo caído."
end

#==============================================================================
# ■ Game_System: guarda el Santuario registrado (compatible con partidas viejas)
#==============================================================================
class Game_System
  attr_accessor :santuario
end

#==============================================================================
# ■ Santuario: reglas, derrota y rescate
#==============================================================================
module Santuario
  @derrota_en_curso = false
  @ultimo_quebrado  = nil

  class << self
    attr_accessor :derrota_en_curso, :ultimo_quebrado
  end

  # --- Consultas ------------------------------------------------------------
  def self.quebrada?(m)
    (m && m.respond_to?(:alma_quebrada?) && m.alma_quebrada?) ? true : false
  end

  def self.utiles
    $game_party.all_members.compact.select { |m| m.alive? && !quebrada?(m) }
  end

  # Todos los monstruos que tienes: equipo + PC
  def self.todos_los_monstruos
    equipo = $game_party.all_members.compact
    caja = ($game_monster_box || []).compact.map { |id| $game_actors[id] }.compact
    (equipo + caja).uniq
  end

  # ¿Queda algún monstruo con al menos 1 sello, en el equipo o en la PC?
  def self.hay_con_sellos?
    todos_los_monstruos.any? { |m| !quebrada?(m) }
  end

  # El monstruo al que le toca el rescate: el último cuyo alma se quebró
  def self.candidato_rescate
    todos = todos_los_monstruos
    ultimo = todos.find { |m| m.id == @ultimo_quebrado && quebrada?(m) }
    ultimo || todos.find { |m| quebrada?(m) }
  end

  def self.faltantes(m)
    return 0 unless m && m.respond_to?(:sellos_actuales)
    [m.sellos_max - m.sellos_actuales, 0].max
  end

  def self.hay_quebradas?
    $game_party.all_members.compact.any? { |m| quebrada?(m) }
  end

  def self.hay_sellos_rotos?
    $game_party.all_members.compact.any? { |m| faltantes(m) > 0 }
  end

  # Destino de la caída: el Santuario registrado o el de la configuración
  def self.destino
    s = $game_system.santuario
    return s if s
    return nil if SantuarioConfig::MAPA_ID <= 0
    [SantuarioConfig::MAPA_ID, SantuarioConfig::X, SantuarioConfig::Y, SantuarioConfig::DIR]
  end

  def self.aplicable?
    SantuarioConfig::ACTIVO && !destino.nil?
  end

  # --- Registro -------------------------------------------------------------
  def self.registrar
    $game_system.santuario = [$game_map.map_id, $game_player.x, $game_player.y, $game_player.direction]
    $game_message.add(SantuarioConfig::TXT_REGISTRADO)
  end

  # --- Rescate ---------------------------------------------------------------
  # Devuelve sellos al monstruo y lo cura
  def self.rescatar(m)
    m.restaurar_sello(SantuarioConfig::SELLOS_RESCATE)
    m.recover_all
  end

  def self.mensajes_rescate(m)
    t = SantuarioConfig::TXT_RESCATE
    $game_message.add(t[0])
    $game_message.add(t[1])
    $game_message.add(sprintf(t[2], m.name, SantuarioConfig::SELLOS_RESCATE))
  end

  # Red de seguridad: si todos los monstruos tienen el alma quebrada y no hay combate
  def self.rescate_en_mapa
    return unless aplicable?
    return if $game_party.in_battle
    return if todos_los_monstruos.empty?
    return if hay_con_sellos?
    m = candidato_rescate
    return unless m
    rescatar(m)
    mapa, x, y, dir = destino
    $game_player.reserve_transfer(mapa, x, y, dir)
    mensajes_rescate(m)
    @ultimo_quebrado = nil
  end

  # --- Derrota --------------------------------------------------------------
  def self.aplicar_derrota
    # Si cayó en mazmorra, vaciar la bolsa de botín y apagar el minimapa
    if defined?(DungeonManager) && DungeonManager.respond_to?(:en_mazmorra?) && DungeonManager.en_mazmorra?
      DungeonManager.vaciar_bolsa_por_derrota
      DungeonManager.instance_variable_set(:@graph, nil)
      DungeonManager.instance_variable_set(:@current_room, nil)
      DungeonManager.instance_variable_set(:@current_hallway, nil)
    end

    # Se decide ANTES de curar a nadie: ¿era el último monstruo con sellos?
    rescate = !hay_con_sellos?
    rescatado = nil

    perdido = ($game_party.gold * SantuarioConfig::PERDIDA_ORO).floor
    $game_party.lose_gold(perdido) if perdido > 0

    if rescate
      rescatado = candidato_rescate
      rescatar(rescatado) if rescatado
    end

    quebradas = 0
    $game_party.all_members.compact.each do |m|
      if quebrada?(m)
        quebradas += 1
      else
        m.recover_all
      end
    end

    mapa, x, y, dir = destino
    $game_player.reserve_transfer(mapa, x, y, dir)

    if rescatado
      mensajes_rescate(rescatado)
    else
      SantuarioConfig::TXT_CAIDA.each { |t| $game_message.add(t) }
    end
    $game_message.add(sprintf(SantuarioConfig::TXT_ORO, perdido)) if perdido > 0
    $game_message.add(sprintf(SantuarioConfig::TXT_QUEBRADAS, quebradas)) if quebradas > 0
    @ultimo_quebrado = nil
  end

  # --- Purificación por oro (desactivada por defecto) -------------------------
  def self.purificacion_activa?
    return true if SantuarioConfig::PURIFICACION_POR_ORO
    $game_message.add(SantuarioConfig::TXT_SIN_PURIFICAR)
    false
  end

  def self.objeto_extra
    id = SantuarioConfig::ID_OBJETO
    id > 0 ? $data_items[id] : nil
  end

  def self.costo(n)
    [SantuarioConfig::COSTO_ORO_POR_SELLO * n, SantuarioConfig::COSTO_OBJETO_POR_SELLO * n]
  end

  def self.texto_costo(n)
    oro, obj = costo(n)
    t = "#{oro} de oro"
    it = objeto_extra
    t += " y #{obj} #{it.name}" if it
    t
  end

  def self.puede_pagar?(n)
    oro, obj = costo(n)
    return false if $game_party.gold < oro
    it = objeto_extra
    return false if it && $game_party.item_number(it) < obj
    true
  end

  def self.pagar(n)
    oro, obj = costo(n)
    $game_party.lose_gold(oro)
    it = objeto_extra
    $game_party.lose_item(it, obj) if it
  end

  def self.informe
    return unless purificacion_activa?
    lista = $game_party.all_members.compact.select { |m| faltantes(m) > 0 }
    if lista.empty?
      $game_message.add("Todos los sellos están intactos.")
      return
    end
    lista.each do |m|
      $game_message.add("#{m.name}: sellos #{m.sellos_actuales}/#{m.sellos_max} - #{texto_costo(faltantes(m))}")
    end
  end

  def self.purificar_interno(actor)
    return false unless actor && actor.respond_to?(:sellos_actuales)
    n = faltantes(actor)
    if n <= 0
      $game_message.add("#{actor.name} no tiene sellos rotos.")
      return false
    end
    unless puede_pagar?(n)
      $game_message.add("No puedes pagar la purificación de #{actor.name}.")
      $game_message.add("Costo: #{texto_costo(n)}.")
      return false
    end
    pagar(n)
    actor.restaurar_sello(n)
    actor.recover_all
    $game_message.add("#{actor.name} recupera #{n} sello(s). (-#{texto_costo(n)})")
    true
  end

  def self.purificar(actor, cantidad = nil)
    return false unless purificacion_activa?
    purificar_interno(actor)
  end

  def self.purificar_slot(indice)
    return false unless purificacion_activa?
    purificar_interno($game_party.all_members.compact[indice])
  end

  def self.purificar_todos
    return false unless purificacion_activa?
    hizo = false
    $game_party.all_members.compact.each do |m|
      hizo = true if faltantes(m) > 0 && purificar_interno(m)
    end
    hizo
  end
end

#==============================================================================
# ■ Game_Actor: recuerda cuál fue el último monstruo cuya alma se quebró
#==============================================================================
class Game_Actor < Game_Battler
  alias santuario_perder_sello! perder_sello!
  def perder_sello!
    santuario_perder_sello!
    Santuario.ultimo_quebrado = id if alma_quebrada?
  end
end

#==============================================================================
# ■ Game_Party: un monstruo con el alma quebrada no cuenta como vivo en combate
#==============================================================================
class Game_Party < Game_Unit
  alias santuario_all_dead? all_dead?
  def all_dead?
    return santuario_all_dead? unless SantuarioConfig::ACTIVO && in_battle
    todos = all_members.compact
    return true if todos.empty?
    !todos.any? { |m| m.alive? && !Santuario.quebrada?(m) }
  end

  def sin_monstruos_utiles?
    todos = all_members.compact
    !todos.empty? && !todos.any? { |m| m.alive? && !Santuario.quebrada?(m) }
  end
end

#==============================================================================
# ■ Game_Player: sin monstruos útiles no hay encuentros aleatorios
#==============================================================================
class Game_Player < Game_Character
  alias santuario_encounter encounter
  def encounter
    return false if SantuarioConfig::ACTIVO && SantuarioConfig::BLOQUEAR_ENCUENTROS &&
                    $game_party.sin_monstruos_utiles?
    santuario_encounter
  end
end

#==============================================================================
# ■ BattleManager: la derrota lleva al Santuario en vez de al Game Over
#==============================================================================
class << BattleManager
  alias santuario_process_defeat process_defeat
  def process_defeat
    if Santuario.aplicable? && (!@can_lose || !Santuario.hay_con_sellos?)
      @can_lose = true
      Santuario.derrota_en_curso = true
      resultado = santuario_process_defeat
      Santuario.derrota_en_curso = false
      Santuario.aplicar_derrota
      return resultado
    end
    santuario_process_defeat
  end

  # El motor revive a los caídos con 1 PV en las derrotas "perdibles":
  # durante la caída al Santuario no se hace (los recupera el Santuario).
  alias santuario_revive_battle_members revive_battle_members
  def revive_battle_members
    return if Santuario.derrota_en_curso
    santuario_revive_battle_members
  end
end

#==============================================================================
# ■ Scene_Map: red de seguridad del rescate
#==============================================================================
class Scene_Map < Scene_Base
  alias santuario_start start
  def start
    santuario_start
    Santuario.rescate_en_mapa
  end
end

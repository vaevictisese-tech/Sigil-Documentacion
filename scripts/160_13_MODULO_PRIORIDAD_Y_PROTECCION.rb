# VERSIÓN 1.0 | 2026-10-08 | historial en REGISTRO_DE_CAMBIOS.txt
#==============================================================================
# ■ MODULO_PRIORIDAD_Y_PROTECCION
#------------------------------------------------------------------------------
# Script INDEPENDIENTE. Dos mecánicas clásicas de Pokémon:
#   1) PRIORIDAD: habilidades que se usan primero (o último) sin importar la
#      Velocidad. Primero manda la prioridad; la Velocidad solo desempata.
#   2) PROTECCIÓN: una habilidad que bloquea por completo el golpe del rival
#      en ese turno, pero que falla cada vez más si se repite seguida.
#   (Ocupa el lugar que dejó libre el comando "Defender".)
#
# ORDEN EN EL EDITOR: AL FINAL de todo, DESPUÉS de 08 DESPERTAR. Esto es
# importante: Despertar también reordena los turnos (por la Ráfaga de Viento),
# y este módulo tiene que ser el último en hacerlo para que no le pise el
# resultado. Necesita 00 BASE_ETIQUETAS.
#
# ETIQUETAS (en la nota de la HABILIDAD)
#   [prioridad:1]    va antes que las habilidades normales (que valen 0)
#   [prioridad:-1]   va después que las normales
#   [proteccion]     la convierte en una Protección (ver más abajo)
#  Referencia de Pokémon: Protección +4, ataques veloces +1, ataques lentos -1.
#  Un número mayor siempre actúa antes; si hay empate, decide la Velocidad, y
#  si también empatan, una moneda al aire (igual que antes).
#  OJO: el campo "Velocidad" de la ventana de habilidades de la base de datos
#  NO se usa en este juego (el orden lo decide el módulo de combate); usá
#  [prioridad:N] en su lugar.
#
# ORDEN COMPLETO DE QUIÉN ACTÚA PRIMERO
#   1º  Despertar de Viento (Ráfaga): pasa por encima de todo, como ya estaba.
#   2º  La prioridad de la habilidad elegida ([prioridad:N]).
#   3º  La Velocidad.
#   4º  Moneda al aire.
#   Los objetos valen PRIORIDAD_OBJETOS (abajo) salvo que tengan su propia
#   etiqueta [prioridad:N].
#
# CÓMO CREAR LA HABILIDAD "PROTECCIÓN" EN LA BASE DE DATOS
#   Tipo de habilidad: Combate (el mismo que usan tus ataques)
#   Alcance: El usuario            Ocasión: Solo en batalla
#   Daño: Ninguno                  Éxito: 100%     Tipo de acierto: Certero
#   Repeticiones: 1
#   Nota:   [proteccion]
#           [prioridad:4]
#   Opcional, para que pueda salir en el reparto al azar como habilidad de
#   estado: [categoria:estado]  (como el resto de tus habilidades de estado).
#
# CÓMO FUNCIONA LA PROTECCIÓN
#   - Al usarla, tira una moneda: la primera vez siempre funciona. Si funciona,
#     hasta que termine el turno CUALQUIER habilidad del rival que lo apunte
#     (daño, estados, lo que sea) no hace nada y sale el aviso.
#   - Si la usás de nuevo seguida, la chance se divide por PROTECCION_CADENA
#     cada vez (100%, 33%, 11%, 4%...). Si falla, o si usás cualquier otra
#     habilidad, vuelve a empezar. Al terminar el combate también se reinicia.
#   - No frena objetos (por ejemplo, la Cápsula) ni los efectos propios de
#     Despertar; solo habilidades del rival.
#   - Los enemigos también pueden usarla si la tienen en sus habilidades.
#
# PRUEBAS SUGERIDAS
#   [ ] Una habilidad con [prioridad:1] contra un rival más veloz: va primero.
#   [ ] Protección: el ataque del rival no hace nada y sale el aviso.
#   [ ] Protección dos veces seguidas: la segunda falla muchas veces.
#   [ ] Protección y después otra habilidad: la cadena vuelve a empezar.
#   [ ] Terminar el combate y entrar a otro: la cadena arranca de cero.
#==============================================================================

module PrioridadConfig
  #--------------------------------------------------------------------------
  # AJUSTES
  #--------------------------------------------------------------------------
  # Prioridad de los OBJETOS (como la Cápsula) cuando no tienen su propia
  # etiqueta. 0 = igual que un ataque normal (como funciona hoy). Poné 6 si
  # querés que los objetos se usen siempre ANTES que los ataques, como en
  # Pokémon.
  PRIORIDAD_OBJETOS = 0

  # Cada Protección seguida tiene 1/CADENA de la chance de la anterior
  PROTECCION_CADENA = 3

  # Mensajes (el %s es el nombre del monstruo)
  MSG_PROTEGE = "¡%s se protege!"
  MSG_FALLA   = "¡%s intentó protegerse, pero falló!"
  MSG_BLOQUEO = "¡%s se protegió del ataque!"
end

#==============================================================================
# ■ Prioridad: lee la prioridad de la acción que cada uno va a hacer
#==============================================================================
module Prioridad
  @cache = {}

  def self.de_objeto(item)
    return 0 unless item
    clave = [item.class, item.id]
    return @cache[clave] if @cache.key?(clave)
    v = Etiquetas.leer(item.note, "prioridad", '(-?\d+)')
    valor = v ? v.to_i : (item.is_a?(RPG::Item) ? PrioridadConfig::PRIORIDAD_OBJETOS : 0)
    @cache[clave] = valor
  end

  def self.de_batiente(battler)
    accion = battler.current_action
    return 0 unless accion
    de_objeto(accion.item)
  end

  # Ráfaga de Viento (módulo Despertar): sigue siendo lo primero de todo
  def self.rafaga?(battler)
    (battler.respond_to?(:despertar_buff) && battler.despertar_buff(:prioridad)) ? true : false
  end
end

#==============================================================================
# ■ Orden de turnos: Ráfaga, luego prioridad, luego Velocidad, luego moneda.
#   Reordena DESPUÉS de lo que hacen el motor y Despertar, por eso va último.
#==============================================================================
class << BattleManager
  alias prioridad_make_action_orders make_action_orders
  def make_action_orders
    prioridad_make_action_orders
    return unless @action_battlers
    @action_battlers = @action_battlers.sort_by do |b|
      [Prioridad.rafaga?(b) ? 0 : 1, -Prioridad.de_batiente(b), -b.agi, rand]
    end
  end
end

#==============================================================================
# ■ Game_Battler: estado de la Protección
#==============================================================================
class Game_Battler < Game_BattlerBase
  attr_writer :proteccion_racha, :proteccion_activa

  # Cuántas Protecciones seguidas le salieron
  def proteccion_racha
    @proteccion_racha ||= 0
  end

  # ¿Está protegido en este momento? (dura hasta que termina el turno)
  def proteccion_activa?
    @proteccion_activa ? true : false
  end

  def limpiar_proteccion(todo = false)
    @proteccion_activa = false
    @proteccion_racha = 0 if todo
  end
end

#==============================================================================
# ■ Proteccion: el intento, el aviso y el bloqueo
#==============================================================================
module Proteccion
  def self.skill?(item)
    (item && Etiquetas.flag?(item.note, "proteccion")) ? true : false
  end

  def self.todos
    ($game_party.all_members + $game_troop.members).compact
  end

  def self.limpiar_todo
    todos.each { |b| b.limpiar_proteccion(true) }
  end

  def self.limpiar_turno
    todos.each { |b| b.limpiar_proteccion(false) }
  end

  # Tira la moneda: 1ª vez 100%; después 1/CADENA del intento anterior.
  def self.intentar(battler)
    racha = battler.proteccion_racha
    chance = 1.0 / (PrioridadConfig::PROTECCION_CADENA ** racha)
    
    if rand < chance
      battler.proteccion_racha = racha + 1
      battler.proteccion_activa = true
      true
    else
      battler.proteccion_racha = 0
      false
    end
  end

  def self.activar(battler, log)
    if intentar(battler)
      log.add_text(sprintf(PrioridadConfig::MSG_PROTEGE, battler.name))
      return true
    else
      log.add_text(sprintf(PrioridadConfig::MSG_FALLA, battler.name))
      return false
    end
  end

  # ¿Esta habilidad del rival tiene que rebotar contra la Protección?
  def self.bloquea?(user, target, item)
    return false unless user && target && item.is_a?(RPG::Skill)
    return false unless target.proteccion_activa?
    user.actor? != target.actor?
  end
end

#==============================================================================
# ■ Combate: reinicios de la cadena y fin de la protección al terminar el turno
#==============================================================================
class << BattleManager
  alias prioridad_battle_start battle_start
  def battle_start
    prioridad_battle_start
    Proteccion.limpiar_todo
  end

  alias prioridad_battle_end battle_end
  def battle_end(result)
    prioridad_battle_end(result)
    Proteccion.limpiar_todo
  end

  alias prioridad_turn_end turn_end
  def turn_end
    prioridad_turn_end
    Proteccion.limpiar_turno
  end
end

#==============================================================================
# ■ Scene_Battle: Control de racha, animación por éxito y bloqueo de ataques
#==============================================================================
class Scene_Battle < Scene_Base
  alias prioridad_use_item use_item
  def use_item
    item = @subject.current_action.item
    @subject.proteccion_racha = 0 unless Proteccion.skill?(item)
    
    if Proteccion.skill?(item)
      # Guardamos el ID real de la animación antes de apagarla temporalmente
      @current_proteccion_anim = item.animation_id
      item.animation_id = 0
      prioridad_use_item
      item.animation_id = @current_proteccion_anim
    else
      prioridad_use_item
    end
  end

  alias prioridad_invoke_item invoke_item
  def invoke_item(target, item)
    if Proteccion.skill?(item)
      exito = Proteccion.activar(@subject, @log_window)
      
      # Si tuvo éxito, mostramos la animación EXACTAMENTE 1 sola vez usando el ID guardado
      if exito
        anim_id = @current_proteccion_anim || item.animation_id
        show_animation([@subject], anim_id) if anim_id > 0
      end
      
      @subject.last_target_index = target.index
      return
    end
    
    if Proteccion.bloquea?(@subject, target, item)
      @log_window.add_text(sprintf(PrioridadConfig::MSG_BLOQUEO, target.name))
      @subject.last_target_index = target.index
      return
    end
    
    prioridad_invoke_item(target, item)
  end
end
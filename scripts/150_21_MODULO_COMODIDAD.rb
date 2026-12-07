# VERSIÓN 1.0 | 2026-10-18 | Comodidad: bandos en el historial y cambio de monstruo en los menús
#==============================================================================
# ■ 21 - MODULO_COMODIDAD
#------------------------------------------------------------------------------
# Mejoras de uso que no cambian ninguna regla del juego.
#
#   1) HISTORIAL DE COMBATE: cuando un monstruo tuyo y uno rival se llaman igual,
#      el tuyo se ve siempre en celeste y el rival en rojo. El módulo anota de
#      qué bando es cada línea (quién usa la habilidad, quién recibe el daño, a
#      quién le cambia el estado) y el módulo 02 colorea con ese dato.
#      Si los nombres son distintos, todo sigue igual que antes.
#
#   2) CAMBIAR DE MONSTRUO SIN SALIR (teclas Q / W, o AvPág / RePág):
#        - Menú > Habilidades: mientras miras la lista de habilidades.
#        - Menú > Equipo: mientras eliges la ranura de equipo.
#      (En el menú Estado ya se cambia con Izquierda / Derecha, y en la caja de
#       la PC y en el estado de combate se agregó en los módulos 09 y 10.)
#
# ETIQUETAS: este módulo no usa etiquetas.
# NECESITA: 02 MOTOR_COMBATE v2.1 (coloreado de nombres iguales).
# ORDEN EN EL EDITOR: debajo del 20.
#==============================================================================

#==============================================================================
# ■ Historial de combate: de qué bando es cada línea
#==============================================================================
class Window_BattleLog < Window_Selectable
  # Mensajes que se muestran "sobre" un monstruo (el primer dato es el monstruo)
  LADO_METODOS = [:display_use_item, :display_action_results, :display_current_state,
                  :display_auto_affected_status, :display_added_states,
                  :display_removed_states, :display_changed_buffs,
                  :display_counter, :display_reflection]

  LADO_METODOS.each do |metodo|
    next unless method_defined?(metodo)
    viejo = :"lado_orig_#{metodo}"
    next if method_defined?(viejo)
    alias_method viejo, metodo
    define_method(metodo) do |*args|
      anterior = @lado_ctx
      @lado_ctx = lado_para(metodo, args)
      begin
        send(viejo, *args)
      ensure
        @lado_ctx = anterior
      end
    end
  end

  # :actor (tu monstruo) o :enemy (el rival) según de quién trate el mensaje
  def lado_para(metodo, args)
    b = args[0]
    return @lado_ctx unless b && b.respond_to?(:actor?)
    # Las cápsulas nombran al rival, aunque las lances tú
    if metodo == :display_use_item && defined?(Captura) && Captura.capsula?(args[1])
      return :enemy
    end
    b.actor? ? :actor : :enemy
  end

  # Sin contexto explícito se usa el bando de quien está actuando
  def lado_actual
    return @lado_ctx if @lado_ctx
    escena = SceneManager.scene
    return nil unless escena.is_a?(Scene_Battle)
    sujeto = escena.instance_variable_get(:@subject)
    return nil unless sujeto && sujeto.respond_to?(:actor?)
    sujeto.actor? ? :actor : :enemy
  end

  alias lado_add_text add_text
  def add_text(text)
    if text.is_a?(String)
      lado = lado_actual
      text.instance_variable_set(:@lado, lado) if lado
    end
    lado_add_text(text)
  end
end

#==============================================================================
# ■ Menú > Habilidades: Q / W cambian de monstruo desde la lista
#==============================================================================
class Scene_Skill
  alias comodidad_skill_create_item_window create_item_window
  def create_item_window
    comodidad_skill_create_item_window
    @item_window.set_handler(:pagedown, method(:comodidad_siguiente_en_lista))
    @item_window.set_handler(:pageup,   method(:comodidad_anterior_en_lista))
  end

  def comodidad_siguiente_en_lista
    @comodidad_en_lista = true
    next_actor
  end

  def comodidad_anterior_en_lista
    @comodidad_en_lista = true
    prev_actor
  end

  alias comodidad_skill_on_actor_change on_actor_change
  def on_actor_change
    en_lista = @comodidad_en_lista
    @comodidad_en_lista = false
    comodidad_skill_on_actor_change
    if en_lista
      @command_window.deactivate
      @item_window.activate
      @item_window.select(0) if @item_window.item_max > 0
    end
  end
end

#==============================================================================
# ■ Menú > Equipo: Q / W cambian de monstruo desde la ranura
#==============================================================================
class Scene_Equip
  alias comodidad_equip_create_slot_window create_slot_window
  def create_slot_window
    comodidad_equip_create_slot_window
    @slot_window.set_handler(:pagedown, method(:comodidad_siguiente_en_ranura))
    @slot_window.set_handler(:pageup,   method(:comodidad_anterior_en_ranura))
  end

  def comodidad_siguiente_en_ranura
    @comodidad_en_ranura = true
    next_actor
  end

  def comodidad_anterior_en_ranura
    @comodidad_en_ranura = true
    prev_actor
  end

  alias comodidad_equip_on_actor_change on_actor_change
  def on_actor_change
    en_ranura = @comodidad_en_ranura
    @comodidad_en_ranura = false
    comodidad_equip_on_actor_change
    if en_ranura
      @command_window.deactivate
      @slot_window.activate
      @slot_window.select(0)
    end
  end
end

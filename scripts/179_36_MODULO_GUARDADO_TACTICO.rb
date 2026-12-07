#==============================================================================
# ■ 36_MODULO_GUARDADO_TACTICO (v1.0 - Anti Save-Scumming & Suministros)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# REGISTRO DE CARACTERÍSTICAS:
# - Bloqueo absoluto de guardado en Mazmorras (DungeonManager).
# - Modo Consumible: Guardar en el exterior gasta un objeto (ej: Kit de Acampada).
# - Muestra en el menú principal las unidades restantes: "Guardar (xN)".
# - Puntos de guardado en el mapa (Monolitos/Santuarios) con guardado gratuito.
# - Descuento seguro: el objeto solo se consume si la partida se guarda con éxito.
#==============================================================================
# ■ GUÍA DE USO EN EVENTOS (Puntos de Guardado / Monolitos en el mapa)
#------------------------------------------------------------------------------
# 1) En un evento de Monolito, Estatua o Santuario:
#    ◆ Llamar script: PuntoGuardado.abrir
#    (Abre la pantalla de guardado GRATIS, sin gastar objetos del inventario).
#
# 2) También puedes poner en el nombre o comentario del evento:
#    [punto_guardado]
#==============================================================================

module SaveConfig
  #--------------------------------------------------------------------------
  # MODO DE GUARDADO EN EL EXTERIOR:
  #   :consumible     -> Guarda desde el menú gastando un objeto (Kit/Vela).
  #   :solo_puntos    -> Menú siempre deshabilitado; solo guarda en Monolitos.
  #   :libre_exterior -> Menú guarda libre afuera; solo se bloquea en mazmorras.
  #--------------------------------------------------------------------------
  MODO_GUARDADO = :consumible

  # ID del objeto que se consume al guardar desde el menú (en Base de Datos -> Objetos)
  # (Ej: 25 = "Kit de Acampada", "Vela de Registro", "Tinta Ritual", etc.)
  ITEM_GUARDADO_ID = 25

  # Texto base del comando en el menú
  TEXTO_GUARDAR = "Guardar"

  # Sonido al intentar interactuar con un monolito de guardado
  SE_MONOLITO = "Saint5"
end

#==============================================================================
# ■ Game_Temp
#==============================================================================
class Game_Temp
  attr_accessor :guardado_gratuito
end

#==============================================================================
# ■ PuntoGuardado (Llamada desde Monolitos / Santuarios del mapa)
#==============================================================================
module PuntoGuardado
  def self.abrir(curar_equipo = false)
    $game_temp.guardado_gratuito = true
    RPG::SE.new(SaveConfig::SE_MONOLITO, 80, 100).play rescue nil
    
    if curar_equipo && $game_party
      $game_party.all_members.each { |m| m.recover_all }
    end
    
    SceneManager.call(Scene_Save)
  end
end

#==============================================================================
# ■ Window_MenuCommand
#==============================================================================
class Window_MenuCommand < Window_Command
  #--------------------------------------------------------------------------
  # Comprobación de si se permite guardar
  #--------------------------------------------------------------------------
  alias sigil_tactical_save_enabled save_enabled
  def save_enabled
    # 1. En Mazmorra: Prohibición absoluta
    if defined?(DungeonManager) && DungeonManager.en_mazmorra?
      return false
    end

    # 2. Si el sistema general desactivó el guardado por evento nativo
    return false if $game_system.save_disabled

    # 3. Comprobación según el modo configurado
    case SaveConfig::MODO_GUARDADO
    when :solo_puntos
      false
    when :consumible
      cant_items_guardado > 0
    else # :libre_exterior
      sigil_tactical_save_enabled
    end
  end

  def cant_items_guardado
    return 0 unless $game_party
    item = $data_items[SaveConfig::ITEM_GUARDADO_ID]
    item ? $game_party.item_number(item) : 0
  end

  #--------------------------------------------------------------------------
  # Redibujado del nombre del comando (ej: "Guardar (x2)" o "Guardar")
  #--------------------------------------------------------------------------
  alias sigil_tactical_add_save_command add_save_command
  def add_save_command
    if SaveConfig::MODO_GUARDADO == :consumible && !(defined?(DungeonManager) && DungeonManager.en_mazmorra?)
      cant = cant_items_guardado
      nombre = sprintf("%s (x%d)", SaveConfig::TEXTO_GUARDAR, cant)
      add_command(nombre, :save, save_enabled)
    else
      add_command(SaveConfig::TEXTO_GUARDAR, :save, save_enabled)
    end
  end
end

#==============================================================================
# ■ Scene_Save (Consumo de objeto tras guardar con éxito)
#==============================================================================
class Scene_Save < Scene_File
  alias sigil_tactical_on_savefile_ok on_savefile_ok
  def on_savefile_ok
    # Capturamos si fue un punto gratuito de monolito
    es_gratis = $game_temp.guardado_gratuito || false
    $game_temp.guardado_gratuito = false

    # Ejecutamos el guardado nativo
    sigil_tactical_on_savefile_ok

    # Si se guardó con éxito y no era un monolito gratuito, consumir el objeto
    if SaveConfig::MODO_GUARDADO == :consumible && !es_gratis
      item = $data_items[SaveConfig::ITEM_GUARDADO_ID]
      if item && $game_party.item_number(item) > 0
        $game_party.lose_item(item, 1)
      end
    end
  end
end

#==============================================================================
# ■ Interacción rápida por etiqueta de evento [punto_guardado]
#==============================================================================
class Game_Event < Game_Character
  alias sigil_tactical_save_start start
  def start
    if dungeon_save_point_event?
      PuntoGuardado.abrir
      return
    end
    sigil_tactical_save_start
  end

  def dungeon_save_point_event?
    texto = ""
    texto << @event.name.to_s if @event && @event.name
    if @page && @page.list
      @page.list.each { |cmd| texto << " " << cmd.parameters[0].to_s if cmd.code == 108 || cmd.code == 408 }
    end
    texto =~ /\[(?:punto_guardado|monolito_guardado|santuario_guardado)\]/i
  end
end
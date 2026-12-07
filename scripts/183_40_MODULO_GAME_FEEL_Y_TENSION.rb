#==============================================================================
# ■ 40_MODULO_GAME_FEEL_Y_TENSION (v3.0 - Quiebre de Sellos & Peaje de Sangre)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# REGISTRO (v3.0 - Versión Depurada):
# - Eliminados pasos y viñeta de bordes (cero sobrecargas innecesarias).
# - Feedback de Peso al Quebrar Sellos de Condena: temblor de impacto, destello
#   de sangre y chasquido de cadenas rotas (tanto en mapa como en combate).
# - Ritual inmersivo del Peaje de Sangre en el Estrato I.
#==============================================================================

module GameFeelConfig
  # Sonidos de impacto al perder o sacrificar un Sello de vida
  SE_QUIEBRE_SELLO       = "Thunder1"
  SE_CADENA_ROTA         = "Metal"
end

#==============================================================================
# ■ Feedback de Peso al Quebrar un Sello (Game_Actor)
#==============================================================================
class Game_Actor < Game_Battler
  alias game_feel_v3_perder_sello! perder_sello! rescue nil
  def perder_sello!
    res = game_feel_v3_perder_sello! if respond_to?(:game_feel_v3_perder_sello!)
    ejecutar_impacto_quiebre_sello
    res
  end

  def ejecutar_impacto_quiebre_sello
    # Sacude y destella la pantalla activa (sea en combate o en el mapa)
    pantalla = $game_party.in_battle ? ($game_troop ? $game_troop.screen : nil) : ($game_map ? $game_map.screen : nil)
    if pantalla
      pantalla.start_flash(Color.new(220, 30, 30, 210), 30)
      pantalla.start_shake(5, 5, 20)
    end
    
    RPG::SE.new(GameFeelConfig::SE_QUIEBRE_SELLO, 85, 60).play rescue nil
    RPG::SE.new(GameFeelConfig::SE_CADENA_ROTA, 85, 110).play rescue nil
  end
end

#==============================================================================
# ■ Ritual Inmersivo en Scene_PeajeSangre
#==============================================================================
class Scene_PeajeSangre < Scene_MenuBase
  def on_monster_ok
    actor = @party_window.current_actor
    return unless actor

    sellos = actor.respond_to?(:sellos_actuales) ? actor.sellos_actuales : 3
    if sellos < 2
      Sound.play_buzzer rescue nil
      @party_window.activate
      return
    end

    # Quiebre dramático del Sello
    actor.perder_sello! if actor.respond_to?(:perder_sello!)

    $game_message.add("\\C[2]◈ EL CADALSO RECLAMA SU PEAJE DE SANGRE ◈\\C[0]")
    $game_message.add(sprintf("¡El Sello de \\C[1]%s\\C[0] se hace añicos en las sombras!", actor.name))
    $game_message.add(sprintf("Un escalofrío recorre su vínculo vital (%d Sellos restantes).", actor.sellos_actuales))
    $game_message.add("Las losas de piedra beben el sacrificio y las puertas se abren...")

    return_scene
    DungeonManager.consumar_entrada_mazmorra(1)
  end
end
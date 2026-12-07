#==============================================================================
# ■ 35_PARCHE_RETORNO_MENU_Y_LUZ_LIMPIA (v1.0)
#------------------------------------------------------------------------------
# Corrige el flash de luz al salir del menú en mapas oscuros y elimina la
# transición congelada de 30 frames que mostraba los tiles y paredes desnudas.
#==============================================================================

class Spriteset_Map
  #--------------------------------------------------------------------------
  # 1. Pre-renderizado de Oscuridad y Luces en Frame 0 (Antes de dibujar)
  #--------------------------------------------------------------------------
  alias sigil_patch_crear_capas_iluminacion crear_capas_iluminacion
  def crear_capas_iluminacion
    sigil_patch_crear_capas_iluminacion
    # Obliga al sistema a calcular coordenadas, encender la capa y perforar
    # el radio del candil antes de que la pantalla muestre el primer fotograma
    actualizar_iluminacion_completa if respond_to?(:actualizar_iluminacion_completa)
  end

  #--------------------------------------------------------------------------
  # 2. Restauración inmediata de la Niebla al regresar del Menú
  #--------------------------------------------------------------------------
  if method_defined?(:actualizar_plano_niebla)
    alias sigil_patch_actualizar_plano_niebla actualizar_plano_niebla
    def actualizar_plano_niebla
      # Si la niebla estaba en 0 y volvemos de un menú, restaurar sin fade-in lento
      if @fog_current_opacity == 0.0 && $game_map && $game_map.datos_niebla
        if SceneManager.scene_is?(Scene_Map) && SceneManager.scene.instance_variable_get(:@prev_scene).is_a?(Scene_MenuBase)
          datos = $game_map.datos_niebla
          if defined?(NieblaClima) && NieblaClima.hay_niebla_hoy?(datos[:chance], datos[:fija])
            @fog_current_opacity = datos[:opacidad].to_f
          end
        end
      end
      sigil_patch_actualizar_plano_niebla
    end
  end
end

class Scene_Map < Scene_Base
  #--------------------------------------------------------------------------
  # 3. Retorno Instantáneo (0 Frames) desde cualquier Menú o Escena
  #--------------------------------------------------------------------------
  alias sigil_patch_fadein_speed fadein_speed
  def fadein_speed
    # Si volvemos de Scene_Menu, Scene_Bolsa, Scene_Item, etc., 0 frames de espera
    return 0 if @prev_scene.is_a?(Scene_MenuBase)
    sigil_patch_fadein_speed
  end

  alias sigil_patch_perform_transition perform_transition
  def perform_transition
    if @prev_scene.is_a?(Scene_MenuBase)
      Graphics.transition(0)
    else
      sigil_patch_perform_transition
    end
  end
end
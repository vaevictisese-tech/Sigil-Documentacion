# VERSIÓN 1.2 | 2026-11-21 | Fix Real de Transmutación Rúnica (STAB, Debilidades, Despertar y HUD)
#==============================================================================
# ■ 29 - MODULO_PASIVAS_NUEVAS
#------------------------------------------------------------------------------
# Suma pasivas al sorteo de PassiveManager (módulo 04) SIN tocar ese módulo.
# Los monstruos que ya existen conservan la suya; las nuevas salen al crear o
# capturar monstruos nuevos. Para sacar alguna del sorteo pon su :rareza en 0.
#
# REGISTRO DE CAMBIOS:
# - v1.0: 14 pasivas base (absorciones, clima, PH, buffs, estilos).
# - v1.1: Incorporación de Transmutación Rúnica.
# - v1.2: Fix estructural de Transmutación Rúnica (Mutatipo):
#         * Se enlaza monster_types directamente en Game_Actor y Game_Enemy,
#           reemplazando la lectura fija de BD por el tipo transmutado en vivo.
#         * Activa STAB real en la fórmula de daño.
#         * Modifica las debilidades defensivas en la matriz de efectividades.
#         * Sincroniza despertar_type al nuevo elemento.
#         * Refresca el HUD de combate en el fotograma exacto de la mutación.
#==============================================================================

module PasivasNuevasConfig
  ABSORBE_CURA        = 0.25
  TEMPORAL_MULT       = 1.10
  TORMENTA_CURA       = 0.04
  SED_PH              = 5
  INDOMITA_PH         = 30
  SANGRE_MULT         = 1.20
  SANGRE_COSTO        = 0.05
  PLOMO_MULT          = 0.85
  VELO_MULT           = 0.85
  PRIMER_GOLPE_MULT   = 1.25
  PREDADOR_MULT       = 1.25
end

module PassiveManager
  c = PasivasNuevasConfig

  # --- Absorciones ------------------------------------------------------------
  registrar("Absorbe Viento",    :rareza => 3, :absorbe => "Viento",    :absorbe_cura => c::ABSORBE_CURA)
  registrar("Absorbe Oscuridad", :rareza => 4, :absorbe => "Oscuridad", :absorbe_cura => c::ABSORBE_CURA)
  registrar("Absorbe Psíquico",  :rareza => 4, :absorbe => "Psíquico",  :absorbe_cura => c::ABSORBE_CURA)
  registrar("Absorbe Espectro",  :rareza => 4, :absorbe => "Espectro",  :absorbe_cura => c::ABSORBE_CURA)

  # --- Clima --------------------------------------------------------------------
  registrar("Hijo del Temporal", :rareza => 2,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    WeatherManager.current ? PasivasNuevasConfig::TEMPORAL_MULT : 1.0
  })

  registrar("Aliento de la Tormenta", :rareza => 3,
            :on_turn_end => proc { |duenio, rivales|
    if WeatherManager.current && duenio.alive? && duenio.hp < duenio.mhp
      curado = [(duenio.mhp * PasivasNuevasConfig::TORMENTA_CURA).to_i, 1].max
      antes = duenio.hp
      duenio.hp += curado
      ganado = duenio.hp - antes
      PassiveManager.decir("¡Aliento de la Tormenta: #{duenio.name} recupera #{ganado} PV!") if ganado > 0
    end
  })

  # --- Awakening ----------------------------------------------------------------
  registrar("Sed de Despertar", :rareza => 2,
            :on_turn_end => proc { |duenio, rivales|
    if duenio.alive? && duenio.respond_to?(:tp)
      duenio.tp = [duenio.tp + PasivasNuevasConfig::SED_PH, 100].min
    end
  })

  registrar("Voluntad Indómita", :rareza => 4,
            :on_enter => proc { |duenio, rivales|
    if duenio.respond_to?(:tp) && duenio.tp < PasivasNuevasConfig::INDOMITA_PH
      duenio.tp = PasivasNuevasConfig::INDOMITA_PH
      PassiveManager.decir("¡La voluntad de #{duenio.name} arde! Entra con #{PasivasNuevasConfig::INDOMITA_PH} de PH.")
    end
  })

  # --- Buffs y debuffs ----------------------------------------------------------
  registrar("Inquebrantable", :rareza => 3,
            :on_turn_end => proc { |duenio, rivales|
    quitadas = false
    buffs = duenio.instance_variable_get(:@buffs) || []
    (2..7).each do |i|
      if buffs[i].to_i < 0
        duenio.send(:erase_buff, i)
        quitadas = true
      end
    end
    PassiveManager.decir("¡#{duenio.name} se sacude las bajadas de estadística!") if quitadas
  })

  # --- Estilos de combate ---------------------------------------------------------
  registrar("Pacto de Sangre", :rareza => 3,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    PasivasNuevasConfig::SANGRE_MULT
  },
            :on_hit_dealt => proc { |duenio, objetivo, habilidad|
    if duenio.alive? && duenio.hp > 1
      costo = [(duenio.mhp * PasivasNuevasConfig::SANGRE_COSTO).to_i, 1].max
      duenio.hp = [duenio.hp - costo, 1].max
      PassiveManager.decir("¡El pacto de #{duenio.name} le cobra #{costo} PV!")
    end
  })

  registrar("Blindaje de Plomo", :rareza => 2,
            :defend_rate => proc { |duenio, atacante, habilidad, tipo|
    habilidad.physical? ? PasivasNuevasConfig::PLOMO_MULT : 1.0
  })

  registrar("Velo Arcano", :rareza => 2,
            :defend_rate => proc { |duenio, atacante, habilidad, tipo|
    habilidad.magical? ? PasivasNuevasConfig::VELO_MULT : 1.0
  })

  registrar("Primer Golpe", :rareza => 2,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    duenio.passive_flags[:primer_golpe] ? 1.0 : PasivasNuevasConfig::PRIMER_GOLPE_MULT
  },
            :on_hit_dealt => proc { |duenio, objetivo, habilidad|
    duenio.passive_flags[:primer_golpe] = true
  })

  registrar("Predador", :rareza => 2,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    PassiveManager.sufre_estado?(objetivo) ? PasivasNuevasConfig::PREDADOR_MULT : 1.0
  })

  # --- Transmutación Rúnica (Mutatipo) -----------------------------------------
  registrar("Transmutación Rúnica", :rareza => 4)
end

#==============================================================================
# ■ Motor de Transmutación Rúnica Funcional (Game_BattlerBase / Battler)
#==============================================================================
class Game_Battler < Game_BattlerBase
  attr_accessor :tipo_transmutado

  def transmutar_tipo!(nuevo_tipo)
    return unless nuevo_tipo && !nuevo_tipo.empty?
    canonico = defined?(MonsterTypes) ? MonsterTypes.canon(nuevo_tipo) : nuevo_tipo
    return if @tipo_transmutado == canonico

    @tipo_transmutado = canonico

    if SceneManager.scene_is?(Scene_Battle)
      scene = SceneManager.scene
      log = scene.instance_variable_get(:@log_window)
      log.add_text("¡Transmutación Rúnica: #{name} mutó a tipo #{canonico.upcase}!") if log

      # Refresca el HUD de batalla inmediatamente para mostrar el nuevo elemento
      scene.refresh_status if scene.respond_to?(:refresh_status)
    end
  end

  def limpiar_transmutacion!
    @tipo_transmutado = nil
    if SceneManager.scene_is?(Scene_Battle)
      SceneManager.scene.refresh_status if SceneManager.scene.respond_to?(:refresh_status)
    end
  end

  # Sincroniza el Awakening con el elemento transmutado
  alias mutatipo_v12_despertar_type despertar_type rescue nil
  def despertar_type
    return @tipo_transmutado if @tipo_transmutado
    if respond_to?(:mutatipo_v12_despertar_type)
      mutatipo_v12_despertar_type
    else
      monster_types.first
    end
  end

  # Intercepta el uso de habilidad para mutar ANTES de evaluar daño y STAB
  alias sigil_v12_use_item use_item rescue nil
  def use_item(item)
    if item.is_a?(RPG::Skill) && respond_to?(:passive_ability) && passive_ability.to_s == "Transmutación Rúnica"
      tipo_hab = defined?(MonsterTypes) ? MonsterTypes.skill_element(item) : nil
      if tipo_hab.nil? && item.note =~ /\[tipo:\s*([^\]]+)\]/i
        tipo_hab = $1.strip
      end
      transmutar_tipo!(tipo_hab) if tipo_hab && !tipo_hab.empty?
    end
    sigil_v12_use_item(item) if respond_to?(:sigil_v12_use_item)
  end
end

#==============================================================================
# ■ Parche Esencial: Enlace de monster_types en Game_Actor y Game_Enemy
#==============================================================================
class Game_Actor < Game_Battler
  alias mutatipo_v12_actor_types monster_types rescue nil
  def monster_types
    if @tipo_transmutado
      [@tipo_transmutado]
    elsif respond_to?(:mutatipo_v12_actor_types)
      mutatipo_v12_actor_types
    else
      ["Normal"]
    end
  end
end

class Game_Enemy < Game_Battler
  alias mutatipo_v12_enemy_types monster_types rescue nil
  def monster_types
    if @tipo_transmutado
      [@tipo_transmutado]
    elsif respond_to?(:mutatipo_v12_enemy_types)
      mutatipo_v12_enemy_types
    else
      ["Normal"]
    end
  end
end

#==============================================================================
# ■ Limpieza de Transmutación al Iniciar y Terminar Combate
#==============================================================================
class << BattleManager
  alias sigil_v12_transmutacion_battle_start battle_start rescue nil
  def battle_start
    sigil_v12_transmutacion_battle_start if respond_to?(:sigil_v12_transmutacion_battle_start)
    ($game_party.all_members.compact + $game_troop.members).each do |b|
      b.limpiar_transmutacion! if b.respond_to?(:limpiar_transmutacion!)
    end
  end

  alias sigil_v12_transmutacion_battle_end battle_end rescue nil
  def battle_end(result)
    ($game_party.all_members.compact + $game_troop.members).each do |b|
      b.limpiar_transmutacion! if b.respond_to?(:limpiar_transmutacion!)
    end
    sigil_v12_transmutacion_battle_end(result) if respond_to?(:sigil_v12_transmutacion_battle_end)
  end
end

#==============================================================================
# ■ Descripciones de Pasivas
#==============================================================================
DarkFantasyPassives::DESCRIPCIONES.merge!({
  "Absorbe Viento"        => "Inmune a Viento; recupera un 25% de sus PV máximos al recibirlo.",
  "Absorbe Oscuridad"     => "Inmune a Oscuridad; recupera un 25% de sus PV máximos al recibirlo.",
  "Absorbe Psíquico"      => "Inmune a Psíquico; recupera un 25% de sus PV máximos al recibirlo.",
  "Absorbe Espectro"      => "Inmune a Espectro; recupera un 25% de sus PV máximos al recibirlo.",
  "Hijo del Temporal"     => "Causa +10% de daño mientras haya un clima activo.",
  "Aliento de la Tormenta" => "Con un clima activo, recupera 4% de sus PV máximos al final de cada turno.",
  "Sed de Despertar"      => "Gana 5 de PH al final de cada turno.",
  "Voluntad Indómita"     => "Entra al combate con al menos 30 de PH.",
  "Inquebrantable"        => "Al final de cada turno se sacude todas las bajadas de estadística.",
  "Pacto de Sangre"       => "Causa +20% de daño, pero pierde 5% de sus PV máximos por golpe.",
  "Blindaje de Plomo"     => "Reduce un 15% el daño físico recibido.",
  "Velo Arcano"           => "Reduce un 15% el daño mágico recibido.",
  "Primer Golpe"          => "Su primer ataque del combate causa +25% de daño.",
  "Predador"              => "Causa +25% de daño a rivales con un estado dañino.",
  "Transmutación Rúnica"  => "Muta el tipo del usuario al del ataque antes de golpear, alterando sus debilidades y forzando STAB."
})
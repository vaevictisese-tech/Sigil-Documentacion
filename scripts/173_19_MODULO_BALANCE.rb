# VERSIÓN 1.1 | 2026-10-18 | Balance: escalado con identidad desde el nivel 1, dureza, crítico y arquetipos
#==============================================================================
# ■ 19 - MODULO_BALANCE
#------------------------------------------------------------------------------
# Todo lo que decide qué tan fuertes son los monstruos y qué tan largos son los
# combates, en un solo lugar y con perillas fáciles de ajustar.
#
# QUÉ HACE
#   1) ESCALADO DE ESTADÍSTICAS (reemplaza la fórmula de la sección 18 del 01):
#        factor      = (Nivel + LEVEL_BIAS) / (100 + LEVEL_BIAS)
#        Estadística = (2 x base + BASE_OFFSET) x factor + STAT_FLOOR
#        PV          = (2 x base + BASE_OFFSET) x factor + Nivel + HP_EXTRA
#      "base" = BST x peso del arquetipo (x PODER_ARQUETIPO). Naturaleza, IV, EV,
#      rangos, runas, pasivas y reliquias siguen aplicándose como multiplicadores.
#      LEVEL_BIAS hace que cada arquetipo se note desde el nivel 1 (un glass
#      cannon tiene ~21 de Ataque y 13 de Defensa en Nv 1; un muro físico al
#      revés), y el nivel 100 sigue en ~150 por estadística y ~260 PV con BST 450
#      (antes ~900 por estadística).
#   2) FÓRMULA DE DAÑO (la usa el 05):
#        daño = (((2 x Nv / 5 + 2) x potencia x Ataque / Defensa) / 50 + 2) x DUREZA
#      DUREZA baja el daño de TODO: más alta = combates más cortos.
#   3) CRÍTICO: al ser crítico se ignoran las bajadas de estadísticas del atacante
#      (debuffs y estados como la quemadura) y las subidas de Defensa / Def.Mág.
#      del defensor (buffs y estados). El daño crítico base sigue en x1.5 (02).
#   4) PODER POR ARQUETIPO: un multiplicador sobre el BST de cada arquetipo para
#      bajar los que dominaban y subir los que quedaban muy atrás, sin cambiar
#      cómo reparten sus estadísticas.
#
# ETIQUETAS QUE USA (de otros módulos, en la nota del actor/enemigo)
#   [bst:450]            BST del monstruo (01). Sin etiqueta: DEFAULT_BST (300)
#   [arquetipo:coloso]   Reparto de estadísticas (01)
#   [nivel:20]           Nivel del enemigo (01)
#
# DUREZA SUGERIDA (monstruos iguales, Nv 50, potencia 70):
#   0.70 -> unos 6 golpes neutrales; 5 con STAB; 2.5 con ventaja de tipo y STAB.
#   Más duro = bajar DUREZA (0.6); más rápido = subirla (0.85).
#
# NECESITA: 01 CORE_MONSTRUOS, 05 HABILIDADES_ESPECIALES (usa dano_base).
# ORDEN EN EL EDITOR: debajo del 17 (después de todo lo de estadísticas).
#==============================================================================

module BalanceConfig
  #--------------------------------------------------------------------------
  # ESCALADO DE ESTADÍSTICAS
  #--------------------------------------------------------------------------
  BASE_OFFSET = 20     # Suma pareja para todos (más alto = menos diferencia entre arquetipos)
  LEVEL_BIAS  = 9      # Niveles "regalados" a la curva: más alto = más identidad en niveles bajos
  STAT_FLOOR  = 3      # Estadística mínima sumada al final
  HP_EXTRA    = 10     # PV = ... + Nivel + HP_EXTRA

  #--------------------------------------------------------------------------
  # DAÑO
  #--------------------------------------------------------------------------
  DUREZA = 0.70        # Multiplicador global del daño (más bajo = combates largos)

  #--------------------------------------------------------------------------
  # CRÍTICO
  #--------------------------------------------------------------------------
  CRIT_IGNORA_DEBUFFS = true

  #--------------------------------------------------------------------------
  # PODER POR ARQUETIPO (1.0 = sin cambio)
  # Bajar a los dominantes y subir a los que quedaban atrás en duelos 1 contra 1.
  #--------------------------------------------------------------------------
  PODER_ARQUETIPO = {
    "coloso"                => 0.85,
    "resistente"            => 0.90,
    "brujo"                 => 0.92,
    "defensor_contraataque" => 0.92,
    "mago_ofensivo"         => 0.93,
    "mago_de_batalla"       => 0.94,
    "tanque"                => 0.96,
    "caballero_magico"      => 0.96,
    "berserker"             => 0.97,
    "espadachin"            => 0.97,
    "asesino"               => 1.03,
    "muro_fisico"           => 1.03,
    "acrobata"              => 1.05,
    "soporte"               => 1.05,
    "muro_magico"           => 1.06,
    "velocista"             => 1.08,
    "blissey"               => 1.08,
    "fragil_certero"        => 1.10,
    "explorador"            => 1.10,
    "espectro"              => 1.12,
    "cazador_de_velocidad"  => 1.14
  }

  def self.poder(tag)
    PODER_ARQUETIPO[tag] || 1.0
  end
end

#==============================================================================
# ■ Game_Actor: nueva fórmula de estadísticas (los enemigos usan un actor
#   temporal, así que también escalan igual)
#==============================================================================
class Game_Actor < Game_Battler
  alias balance_param_base param_base
  def param_base(param_id)
    return balance_param_base(param_id) if param_id == 1   # PM: sin cambios

    idx = (param_id == 0) ? 0 : param_id - 1
    pesos = archetype_multipliers
    return balance_param_base(param_id) if idx < 0 || idx >= pesos.size

    peso = pesos[idx] || 1.0
    promedio = pesos.inject(0.0) { |suma, w| suma + w } / pesos.size
    promedio = 1.0 if promedio <= 0

    base   = bst_tag.to_f * BalanceConfig.poder(archetype_tag) * (peso / promedio) / pesos.size
    factor = (level + BalanceConfig::LEVEL_BIAS).to_f / (100 + BalanceConfig::LEVEL_BIAS)
    nucleo = (2.0 * base + BalanceConfig::BASE_OFFSET) * factor
    valor  = (param_id == 0) ? nucleo + level + BalanceConfig::HP_EXTRA : nucleo + BalanceConfig::STAT_FLOOR
    valor.round
  end
end

#==============================================================================
# ■ Game_Battler: fórmula de daño base (la usa el módulo 05)
#==============================================================================
class Game_Battler < Game_BattlerBase
  def dano_base(atk_stat, def_stat, potencia)
    d = [def_stat, 1].max
    factor_nivel = (2.0 * level / 5.0) + 2.0
    (((factor_nivel * potencia.to_f * atk_stat / d) / 50.0) + 2.0) * BalanceConfig::DUREZA
  end
end

#==============================================================================
# ■ Crítico: ignora bajadas de estadísticas del atacante y subidas del defensor
#==============================================================================
class Game_BattlerBase
  attr_accessor :crit_ofensivo, :crit_defensivo

  alias balance_param param
  def param(param_id)
    valor = balance_param(param_id)
    return valor unless BalanceConfig::CRIT_IGNORA_DEBUFFS
    if @crit_ofensivo && (param_id == 2 || param_id == 4)
      [valor, param_para_critico(param_id, true)].max
    elsif @crit_defensivo && (param_id == 3 || param_id == 5)
      [valor, param_para_critico(param_id, false)].min
    else
      valor
    end
  end

  # Estadística calculada sin lo "malo" del atacante (ofensivo = true) o sin lo
  # "bueno" del defensor (ofensivo = false). Solo toca estados y buffs.
  def param_para_critico(param_id, ofensivo)
    valor = param_base(param_id) + param_plus(param_id)
    rate  = param_rate(param_id)

    total   = 1.0
    filtrado = 1.0
    states.each do |st|
      st.features.each do |ft|
        next unless ft.code == FEATURE_PARAM && ft.data_id == param_id
        total *= ft.value
        if ofensivo ? (ft.value >= 1.0) : (ft.value <= 1.0)
          filtrado *= ft.value
        end
      end
    end
    rate = rate / total * filtrado if total > 0.0

    buff = param_buff_rate(param_id)
    buff = ofensivo ? [buff, 1.0].max : [buff, 1.0].min

    valor *= rate * buff
    [[valor, param_max(param_id)].min, param_min(param_id)].max.to_i
  end
end

class Game_Battler < Game_BattlerBase
  alias balance_make_damage_value make_damage_value
  def make_damage_value(user, item)
    if @result.critical && BalanceConfig::CRIT_IGNORA_DEBUFFS
      user.crit_ofensivo = true
      self.crit_defensivo = true
      begin
        balance_make_damage_value(user, item)
      ensure
        user.crit_ofensivo = false
        self.crit_defensivo = false
      end
    else
      balance_make_damage_value(user, item)
    end
  end
end

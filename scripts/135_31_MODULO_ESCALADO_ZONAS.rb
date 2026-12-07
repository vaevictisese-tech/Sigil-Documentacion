#==============================================================================
# ■ 31_MODULO_ESCALADO_ZONAS (v3.1 - Edición Integral con Guía Completa de Notas)
#------------------------------------------------------------------------------
# Fecha de actualización: 31/10/2026
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9)
# Resolución: 640 x 480
#
# REGISTRO DE CAMBIOS:
# - v2.6: Desvío nocturno, regiones y blindaje para Prueba de Batalla ($BTEST).
# - v3.0: Anti-Exploit de Relevo (nivel referencia = monstruo más alto del grupo).
#         Escalado dinámico reglamentario por Estratos para Mazmorras de Sigil.
# - v3.1: Restauración total de la documentación de etiquetas y ejemplos al inicio.
#==============================================================================
# ■ GUÍA EXHAUSTIVA DE ETIQUETAS Y NOTAS (En Propiedades del Mapa y BD)
#------------------------------------------------------------------------------
# 1) DESVÍO NOCTURNO (En la casilla "Nota" de Propiedades del Mapa):
#    [region_noche_X: Y]         -> De noche, pisar la Región X cuenta como Región Y.
#                                   Ejemplo: [region_noche_1: 10]
#
# 2) NIVELES Y ESCALADO POR REGIÓN (En la casilla "Nota" del Mapa):
#    [region_nivel_X: Min..Max]  -> Niveles fijos aleatorios para la Región X.
#                                   Ejemplo: [region_nivel_2: 7..8]
#    [region_nivel_X: N]         -> Nivel exacto para la Región X.
#                                   Ejemplo: [region_nivel_10: 22]
#    [region_escalado_X]         -> Escala al nivel del jugador (rango -1..+1).
#                                   Ejemplo: [region_escalado_1]
#    [region_escalado_X: A..B]   -> Escala al jugador con diferencia entre A y B.
#                                   Ejemplo: [region_escalado_1: -2..+2]
#    [region_offset_X: N]        -> Nivel del jugador + N niveles fijos.
#                                   Ejemplo: [region_offset_3: +5]
#    [region_rango_X: N]         -> Fuerza un Rango fijo (0 a 3) y runas automáticas.
#                                   Ejemplo: [region_rango_2: 1]
#    [region_rango_X: Min..Max]  -> Rango al azar entre Min y Max.
#                                   Ejemplo: [region_rango_4: 1..2]
#
# 3) REGLAS GENERALES DEL MAPA (Si la región pisada no tiene etiqueta propia):
#    [zona_nivel: N]             -> Nivel exacto por defecto para todo el mapa.
#                                   Ejemplo: [zona_nivel: 50]
#    [zona_nivel: Min..Max]      -> Rango de niveles por defecto para todo el mapa.
#                                   Ejemplo: [zona_nivel: 10..15]
#    [zona_escalado]             -> Escala al jugador parejo en todo el mapa (-1..+1).
#                                   Ejemplo: [zona_escalado]
#    [zona_escalado: A..B]       -> Escala al jugador con margen relativo en el mapa.
#                                   Ejemplo: [zona_escalado: -1..+3]
#    [zona_offset: N]            -> Nivel del jugador + N en todo el mapa.
#                                   Ejemplo: [zona_offset: +2]
#    [zona_rango: N]             -> Rango fijo para todo el mapa.
#                                   Ejemplo: [zona_rango: 2]
#    [zona_rango: Min..Max]      -> Rango al azar para todo el mapa.
#                                   Ejemplo: [zona_rango: 1..3]
#
# 4) ETIQUETAS EN ENEMIGOS (En Base de Datos -> Pestaña Enemigos -> Nota):
#    [nivel:N]                   -> Nivel fijo inamovible (ignora mapa y región).
#                                   Ejemplo: [nivel:25]
#    [nivel:Min..Max]            -> Nivel fijo aleatorio propio de ese enemigo.
#                                   Ejemplo: [nivel:18..22]
#    [boss] o [jefe]             -> Aplica zoom de jefe y bonus de nivel en mazmorras.
#    [elite]                     -> Aplica escala de élite en mazmorras.
#
# 5) ESCALADO REGLAMENTARIO DE MAZMORRAS DE SIGIL (Automático por Estrato):
#    Dentro de las catacumbas, el nivel base se congela con el monstruo más
#    fuerte de tu equipo al cruzar la puerta de entrada (Snapshot Anti-Cheat):
#      - Estrato I:   Nivel del jugador [-1, 0, +1]
#      - Estrato II:  Nivel del jugador +3 (+4 en Boss y Élites)
#      - Estrato III: Nivel del jugador +3..+4 en comunes (+5 en Boss y Élites)
#==============================================================================

module ZonaEscaladoConfig
  NIVEL_MINIMO_GLOBAL       = 1
  NIVEL_MAXIMO_GLOBAL       = 99
  ASIGNAR_RUNAS_AUTOMATICAS = true
end

module ZonaEscalado
  def self.battle_test?
    $BTEST || (defined?(DataManager) && DataManager.respond_to?(:battle_test?) && DataManager.battle_test?)
  end

  def self.es_de_noche?
    return false if battle_test?
    if defined?(LightingConfig) && LightingConfig::SWITCH_NOCHE > 0 && $game_switches
      return $game_switches[LightingConfig::SWITCH_NOCHE]
    elsif $game_system && $game_system.respond_to?(:hora_actual)
      h = $game_system.hora_actual
      return (h >= 19 || h < 6)
    end
    false
  end

  def self.map_note
    return "" if battle_test?
    return "" unless $game_map && $game_map.map_id > 0
    if $data_map && $data_map.respond_to?(:note) && !$data_map.note.to_s.empty?
      return $data_map.note.to_s
    end
    @cached_map_notes ||= {}
    map_id = $game_map.map_id
    if map_id > 0 && !@cached_map_notes[map_id]
      map_obj = load_data(sprintf("Data/Map%03d.rvdata2", map_id)) rescue nil
      @cached_map_notes[map_id] = map_obj ? map_obj.note.to_s : ""
    end
    @cached_map_notes[map_id] || ""
  end

  def self.aplicar_desvio_nocturno(reg_id)
    return reg_id if reg_id <= 0 || !es_de_noche?
    if map_note =~ /\[region_noche_#{reg_id}:\s*(\d+)\]/i
      return $1.to_i
    end
    reg_id
  end

  # --- NIVEL DE REFERENCIA BLINDADO (Toma el más alto del grupo) ---
  def self.nivel_referencia_jugador
    return 1 unless $game_party
    if defined?(DungeonManager) && DungeonManager.respond_to?(:en_mazmorra?) && DungeonManager.en_mazmorra?
      return DungeonManager.nivel_referencia_expedicion
    end

    # En el mapa normal exterior: tomar el nivel más alto del equipo
    vivos = $game_party.all_members.select(&:alive?)
    return 1 if vivos.empty?
    vivos.map(&:level).max
  end

  def self.region_actual
    return 0 if battle_test?
    if $sigil_ultima_region && $sigil_ultima_region > 0
      return $sigil_ultima_region
    end
    if $game_player && $game_map && $game_map.map_id > 0
      reg_base = $game_map.region_id($game_player.x, $game_player.y) rescue 0
      return aplicar_desvio_nocturno(reg_base)
    end
    0
  end

  def self.calcular_nivel_para_enemigo(enemy_obj)
    raw_enemy_note = enemy_obj ? enemy_obj.note.to_s.gsub(/\r\n|\r|\n/, " ") : ""
    
    # 1. Si el enemigo tiene nivel fijo [nivel:N] en la BD, se respeta siempre
    if raw_enemy_note =~ Etiquetas.re("nivel", '(\d+)\s*(?:\.\.|-)\s*(\d+)')
      min_l = $1.to_i; max_l = $2.to_i
      min_l, max_l = max_l, min_l if min_l > max_l
      return rand(max_l - min_l + 1) + min_l
    elsif raw_enemy_note =~ Etiquetas.re("nivel", Etiquetas::NUM)
      return $1.to_i
    end

    return nivel_referencia_jugador if battle_test?

    ref = nivel_referencia_jugador

    # 2. ESCALADO REGLAMENTARIO DE ESTRATOS EN MAZMORRAS DE SIGIL
    if defined?(DungeonManager) && DungeonManager.respond_to?(:en_mazmorra?) && DungeonManager.en_mazmorra?
      estrato = DungeonManager.nivel_actual
      es_jefe_o_elite = (enemy_obj && enemy_obj.note =~ /\[(?:boss|jefe|elite)\]/i)

      case estrato
      when 1 # Estrato I: -1, 0, +1
        delta = rand(3) - 1
        delta += 1 if es_jefe_o_elite
        return [ref + delta, 1].max
      when 2 # Estrato II: +3 fijos (+4 en Boss/Élite)
        delta = es_jefe_o_elite ? 4 : 3
        return [ref + delta, 1].max
      when 3 # Estrato III: +3..+4 en comunes, +5 en Boss/Élite
        delta = es_jefe_o_elite ? 5 : (rand(2) == 0 ? 3 : 4)
        return [ref + delta, 1].max
      else
        return ref
      end
    end

    # 3. ESCALADO REGULAR POR REGIONES DEL MUNDO EXTERIOR
    reg_id = region_actual
    m_note = map_note

    if reg_id > 0
      if m_note =~ /\[region_escalado_#{reg_id}:\s*([+-]?\d+)\s*(?:\.\.|-)\s*([+-]?\d+)\]/i
        min_d = $1.to_i; max_d = $2.to_i
        min_d, max_d = max_d, min_d if min_d > max_d
        return ref + (rand(max_d - min_d + 1) + min_d)
      elsif m_note =~ /\[region_offset_#{reg_id}:\s*([+-]?\d+)\]/i
        return ref + $1.to_i
      elsif m_note =~ /\[region_escalado_#{reg_id}\]/i
        return ref + (rand(3) - 1)
      elsif m_note =~ /\[region_nivel_#{reg_id}:\s*(\d+)\s*(?:\.\.|-)\s*(\d+)\]/i
        min_l = $1.to_i; max_l = $2.to_i
        min_l, max_l = max_l, min_l if min_l > max_l
        return rand(max_l - min_l + 1) + min_l
      elsif m_note =~ /\[region_nivel_#{reg_id}:\s*(\d+)\]/i
        return $1.to_i
      end
    end

    # 4. Reglas generales de Zona
    if m_note =~ /\[zona_escalado:\s*([+-]?\d+)\s*(?:\.\.|-)\s*([+-]?\d+)\]/i
      min_d = $1.to_i; max_d = $2.to_i
      min_d, max_d = max_d, min_d if min_d > max_d
      return ref + (rand(max_d - min_d + 1) + min_d)
    elsif m_note =~ /\[zona_offset:\s*([+-]?\d+)\]/i
      return ref + $1.to_i
    elsif m_note =~ /\[zona_escalado\]/i
      return ref + (rand(3) - 1)
    elsif m_note =~ /\[zona_nivel:\s*(\d+)\s*(?:\.\.|-)\s*(\d+)\]/i
      min_l = $1.to_i; max_l = $2.to_i
      min_l, max_l = max_l, min_l if min_l > max_l
      return rand(max_l - min_l + 1) + min_l
    elsif m_note =~ /\[zona_nivel:\s*(\d+)\]/i
      return $1.to_i
    end

    1
  end

  def self.calcular_rango_para_enemigo(actor)
    return nil if battle_test?
    reg_id = region_actual
    m_note = map_note

    if reg_id > 0
      if m_note =~ /\[region_rango_#{reg_id}:\s*(\d+)\s*(?:\.\.|-)\s*(\d+)\]/i
        r_min = $1.to_i; r_max = $2.to_i
        r_min, r_max = r_max, r_min if r_min > r_max
        return rand(r_max - r_min + 1) + r_min
      elsif m_note =~ /\[region_rango_#{reg_id}:\s*(\d+)\]/i
        return $1.to_i
      end
    end

    if m_note =~ /\[zona_rango:\s*(\d+)\s*(?:\.\.|-)\s*(\d+)\]/i
      r_min = $1.to_i; r_max = $2.to_i
      r_min, r_max = r_max, r_min if r_min > r_max
      return rand(r_max - r_min + 1) + r_min
    elsif m_note =~ /\[zona_rango:\s*(\d+)\]/i
      return $1.to_i
    end

    nil
  end
end

class Game_Player < Game_Character
  alias sigil_v31_region_id region_id
  def region_id
    return 0 if ZonaEscalado.battle_test?
    return 0 unless $game_map && $game_map.map_id > 0
    reg_real = sigil_v31_region_id rescue 0
    ZonaEscalado.aplicar_desvio_nocturno(reg_real)
  end

  alias sigil_v31_update_encounter update_encounter
  def update_encounter
    return if ZonaEscalado.battle_test?
    $sigil_ultima_region = region_id
    sigil_v31_update_encounter
  end
end

class Game_Enemy < Game_Battler
  def calculate_dynamic_level
    lvl = ZonaEscalado.calcular_nivel_para_enemigo(enemy)
    cfg = ZonaEscaladoConfig
    @dynamic_level = [[lvl, cfg::NIVEL_MINIMO_GLOBAL].max, cfg::NIVEL_MAXIMO_GLOBAL].min
  end

  def dynamic_actor
    return @dynamic_actor if @dynamic_actor
    calculate_dynamic_level unless @dynamic_level
    
    actor = Game_Actor.new(actor_base_id)
    actor.change_class(base_class_id)
    actor.change_level(level, false)

    rango_zona = ZonaEscalado.calcular_rango_para_enemigo(actor)
    if rango_zona && (!enemy || !(enemy.note =~ Etiquetas.re("rango", Etiquetas::NUM)))
      tope = defined?(RangoConfig) ? RangoConfig.tope(actor) : 3
      actor.rango = [[rango_zona, 0].max, tope].min
    end

    if ZonaEscaladoConfig::ASIGNAR_RUNAS_AUTOMATICAS && defined?(RangoConfig)
      if actor.rango > 0 && actor.inscripciones.empty?
        runas_posibles = RangoConfig::INSCRIPCIONES.keys.dup
        actor.rango.times do
          break if runas_posibles.empty?
          runa = runas_posibles.sample
          actor.inscripciones.push(runa)
          runas_posibles.delete(runa)
        end
        actor.refresh
      end
    end

    actor.assign_random_skill_pool(true) if actor.respond_to?(:assign_random_skill_pool)
    @dynamic_actor = actor
  end
end
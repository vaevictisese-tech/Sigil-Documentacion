# VERSIÓN 3.1 | 2026-10-12 | IA Táctica Avanzada: Remate Impredecible y Prioridad Condicional
#==============================================================================
# ■ MODULO_IA_ENEMIGO
#------------------------------------------------------------------------------
# IA Táctica de Alto Nivel para Monstruos:
#
#  1) REMATE IMPREDECIBLE (Anti-Predict de Relevos):
#     - Si la IA puede matar con varias habilidades, SORTEA entre ellas para que
#       el jugador no pueda predecir el ataque supereficaz y hacer un relevo seguro.
#     - Excepción táctica: Si la IA es MÁS LENTA que el rival y tiene ataque de
#       prioridad letal, lo prioriza para cortar el turno y evitar recibir daño.
#
#  2) SUPERVIVENCIA Y CURACIÓN:
#     - Si NO puede matar al rival y su HP está <= 50%, prioriza curarse para salvarse.
#     - Si está en estado crítico (<= 30%), no puede curarse y es lenta, ataca con prioridad.
#
#  3) ESPECIALIZACIÓN FÍSICA / MÁGICA / HÍBRIDA:
#     - Estima el daño real usando ATK/DEF, MAT/MDF, potencia de la habilidad y STAB.
#     - Un monstruo mágico descarta ataques físicos débiles (< 35% del mejor ataque).
#     - Un monstruo híbrido compara ambos lados y elige la opción que cause más daño
#       real (aprovechando debilidades elementales).
#
#  4) APRENDIZAJE DE INMUNIDADES (Durante el combate):
#     - Si el rival absorbe un elemento (Absorbe Agua, Levitación, etc.), la IA
#       anula ese tipo contra ese rival durante el resto de la batalla.
#
#  5) PREVENCIÓN DE AUTO-NERFEO Y SPAM:
#     - Prohibido el uso de buffs si la estadística ya está al tope (+2).
#     - Si el buff tiene costes negativos (-Def, -Vel), se prohíbe si el buff ya está activo (+1).
#     - Prohibido usar Protección en turnos consecutivos o si el rival está incapacitado.
#     - Prohibido spamear estados alterados sobre rivales que ya sufren uno.
#==============================================================================
#==============================================================================
# ETIQUETAS QUE USA (casilla NOTAS de la base de datos)
#   ENEMIGOS
#     [ia_manual]          este enemigo NO usa la IA inteligente (elige como en el motor base)
#   HABILIDADES (las mismas del módulo 02)
#     [tipo:X] [potencia:N] [categoria:estado] [prioridad:N] [proteccion] [aplica_estado:...]
#     [invoca_clima:nombre] (módulo 15): la IA solo la usa si el clima le conviene


module EnemyAIConfig
  # Interruptores de Comportamiento Táctico
  EVITAR_REDUNDANTES    = true    # Filtra estados repetidos y auto-debuffs inútiles
  EXPLOTAR_DEBILIDADES  = true    # Cuenta la tabla de tipos en el cálculo de daño
  RANGO_DE_KILL         = true    # Detección de remates
  USAR_PRIORIDAD        = true    # Aprovecha las etiquetas [prioridad:X]
  PRIORIDAD_DESESPERADA = true    # Si va a morir siendo más lenta, pega con prioridad
  APRENDER_INMUNIDADES  = true    # Aprende si una pasiva absorbió un elemento
  USAR_DANO_OBSERVADO   = true    # Recuerda el daño real ocasionado

  # Umbrales de Salud
  UMBRAL_CURACION       = 0.50    # Se cura si HP <= 50% y no puede matar al rival
  UMBRAL_DESESPERACION  = 0.30    # Pega con prioridad si HP <= 30% y es más lenta

  # Ponderación de Daño
  EXPONENTE_DANO        = 2.0     # Daño doble = 4 veces más probabilidad
  DANO_MINIMO_RELATIVO  = 0.35    # Ataques que pegan menos del 35% del mejor no se usan
  PESO_UTILIDAD         = 0.6     # Peso base de estados/buffs útiles

  # Códigos de efecto de RPG Maker VX Ace
  CODIGO_ESTADO = 21             # Agregar estado
  CODIGO_BUFF   = 31             # Subir estadística
  CODIGO_DEBUFF = 32             # Bajar estadística

  DEPURAR = false                # true: muestra las decisiones en la consola (F8)
end

module EnemyAI
  #--------------------------------------------------------------------------
  # PUNTO DE ENTRADA: Devuelve el ID de la habilidad elegida o nil (ataque básico)
  #--------------------------------------------------------------------------
  def self.elegir_habilidad(enemy, opciones)
    return nil if opciones.empty?
    rival = objetivo_probable
    depurar("#{enemy.name} evalúa #{opciones.size} opciones contra #{rival ? rival.name : 'nadie'}")
    lista = opciones.dup

    if rival
      # Filtro 1: Habilidades redundantes, auto-debuffs suicidas o protección consecutiva
      if EnemyAIConfig::EVITAR_REDUNDANTES
        lista = filtrar(lista, "redundante o protección consecutiva") do |s|
          redundante?(enemy, rival, s)
        end
      end

      # Filtro 2: Inmunidades aprendidas por absorción durante este combate
      if EnemyAIConfig::APRENDER_INMUNIDADES
        lista = filtrar(lista, "inmunidad aprendida del rival") do |s|
          inmune_conocida?(enemy, rival, s)
        end
      end

      # Filtro 3: Inmunidades por tabla de tipos (0x)
      lista = filtrar(lista, "anulado por tabla de tipos (0x)") do |s|
        dano_hp?(s) && !de_estado?(s) && tasa_tipo(rival, s) <= 0.0
      end
    end

    return nil if lista.empty?
    return lista.sample.id unless rival

    # Separar ataques ofensivos de habilidades de utilidad/estado
    ataques, utiles = lista.partition { |s| dano_hp?(s) && !de_estado?(s) }
    info = ataques.map { |s| analizar(enemy, rival, s) }

    # =========================================================================
    # 1. RANGO DE KILL: REMATE IMPREDECIBLE
    # =========================================================================
    if EnemyAIConfig::RANGO_DE_KILL
      letales = info.select { |i| (i[:minimo] && i[:minimo] >= rival.hp) || (i[:dano] && i[:dano] >= rival.hp) }
      unless letales.empty?
        # CASO A: Es MÁS LENTA que el rival y tiene habilidades de PRIORIDAD que matan
        if EnemyAIConfig::USAR_PRIORIDAD && mas_lento_que_rival?(enemy, rival)
          letales_prio = letales.select { |i| i[:prio] > 0 }
          unless letales_prio.empty?
            # Sortea entre los remates con prioridad para cortar el turno rival
            elegida = letales_prio.sample[:skill]
            depurar("  -> KILL PRIORITARIA (IA lenta corta turno): Sorteó #{elegida.name} (+#{prioridad_de(elegida)})")
            return elegida.id
          end
        end

        # CASO B: Es MÁS RÁPIDA (o no tiene prioridad letal)
        # Sortea entre TODAS las habilidades que matan seguro (anti-predict de relevo)
        elegida = letales.sample[:skill]
        nombres = letales.map { |i| i[:skill].name }.join(", ")
        depurar("  -> KILL ASEGURADA (Impredecible entre [#{nombres}]): Sorteó #{elegida.name}")
        return elegida.id
      end
    end

    # =========================================================================
    # 2. CURACIÓN DE EMERGENCIA (Si no mata y está en peligro)
    # =========================================================================
    if enemy.hp <= (enemy.mhp * EnemyAIConfig::UMBRAL_CURACION)
      curaciones = utiles.select { |s| cura_hp?(s) && !s.for_opponent? }
      unless curaciones.empty?
        elegida = curaciones.sample
        depurar("  -> CURACIÓN DE EMERGENCIA (HP <= 50%): #{elegida.name}")
        return elegida.id
      end
    end

    # =========================================================================
    # 3. JUGADA DE DESESPERACIÓN CON PRIORIDAD (Golpear antes de caer)
    # =========================================================================
    if EnemyAIConfig::PRIORIDAD_DESESPERADA && mas_lento_que_rival?(enemy, rival)
      hp_rate = enemy.hp.to_f / enemy.mhp
      if hp_rate <= EnemyAIConfig::UMBRAL_DESESPERACION
        ataques_prio = info.select { |i| i[:prio] > 0 && i[:dano] && i[:dano] > 0 }
        unless ataques_prio.empty?
          mejor_prio = ataques_prio.max_by { |i| i[:dano] }[:skill]
          depurar("  -> DESESPERACIÓN (HP <= 30% y lenta): Pega con #{mejor_prio.name}")
          return mejor_prio.id
        end
      end
    end

    # =========================================================================
    # 4. DECISIÓN PONDERADA GENERAL
    # =========================================================================
    elegida = ponderada(enemy, rival, info, utiles)
    depurar("  -> Elige acción táctica: #{elegida.name}")
    elegida.id
  end

  def self.objetivo_probable
    $game_party.battle_members.find { |m| m.alive? }
  end

  def self.mas_lento_que_rival?(enemy, rival)
    return false unless rival
    enemy.agi < rival.agi
  end

  def self.dano_residual?(battler)
    return false unless battler
    return true if battler.respond_to?(:slip_damage?) && battler.slip_damage?
    return true if defined?(STATE_DRENADORAS_ID) && battler.state?(STATE_DRENADORAS_ID)
    if defined?(PassiveConfig) && defined?(PassiveConfig::ESTADOS_DANINOS)
      return battler.states.any? { |st| PassiveConfig::ESTADOS_DANINOS.include?(st.id) }
    end
    false
  end

  #--------------------------------------------------------------------------
  # Lectura de habilidades, notas y prioridades
  #--------------------------------------------------------------------------
  def self.prioridad_de(skill)
    return 0 unless skill
    if (Etiquetas.leer(skill.note, "prioridad") rescue nil)
      return Etiquetas.leer(skill.note, "prioridad").to_i
    elsif skill.note =~ /\[prioridad:\s*([+-]?\d+)\]/i
      return $1.to_i
    end
    skill.speed || 0
  end

  def self.dano_hp?(skill)
    return false if de_estado?(skill)
    skill.damage.to_hp? && !skill.damage.recover? && !skill.damage.formula.to_s.strip.empty?
  end

  def self.cura_hp?(skill)
    return true if skill.damage.to_hp? && skill.damage.recover?
    skill.effects.any? { |ef| ef.code == 11 }
  end

  def self.proteccion?(skill)
    return false unless skill
    (Etiquetas.flag?(skill.note, "proteccion") rescue false) || (skill.note =~ /\[proteccion\]/i ? true : false)
  end

  def self.de_estado?(skill)
    return true if skill.damage.none?
    return true if skill.damage.type == 0
    return true if skill.damage.formula.to_s.strip.empty? || skill.damage.formula.to_s.strip == "0"
    return true if (Etiquetas.leer(skill.note, "categoria") == "estado" rescue false)
    return true if skill.note =~ /\[categoria:\s*estado\]/i
    return true if skill.note =~ /\[es_estado\]/i
    defined?(SkillPool) && SkillPool.state?(skill)
  end

  def self.estados_declarados(skill)
    texto = (Etiquetas.leer(skill.note, "aplica_estado") rescue nil)
    if texto.nil? && skill.note =~ /\[aplica_estado:\s*([^\]]+)\]/i
      texto = $1
    end
    return [] unless texto
    texto.split(",").map { |x| x.strip.to_i }.reject { |x| x <= 0 }
  end

  def self.tasa_tipo(rival, skill)
    return 1.0 unless defined?(MonsterTypes) && rival.respond_to?(:monster_types)
    tipo = tipo_de(skill)
    return 1.0 unless tipo
    MonsterTypes.total_rate(tipo, rival.monster_types)
  end

  def self.tipo_de(skill)
    if defined?(MonsterTypes) && MonsterTypes.respond_to?(:skill_element)
      t = MonsterTypes.skill_element(skill)
      return t if t
    end
    if skill.note =~ /\[(?:tipo|elemento):([^\]]+)\]/i
      return $1.strip
    end
    "Normal"
  end

  def self.depurar(texto)
    puts "[IA] " + texto if EnemyAIConfig::DEPURAR && $TEST
  end

  def self.filtrar(lista, motivo)
    lista.reject do |s|
      quitar = yield(s)
      depurar("  descarta #{s.name}: #{motivo}") if quitar
      quitar
    end
  end

  #--------------------------------------------------------------------------
  # Evaluador de Redundancia, Auto-debuffs y Protección
  #--------------------------------------------------------------------------
  def self.redundante?(enemy, rival, skill)
    # 1. Reglas estrictas de Protección
    if proteccion?(skill)
      return true if enemy.respond_to?(:proteccion_racha) && enemy.proteccion_racha > 0
      return true if enemy.respond_to?(:protegido_ultimo_turno?) && enemy.protegido_ultimo_turno?
      
      if rival.respond_to?(:movable?) && !rival.movable?
        return true
      end

      if enemy.hp >= enemy.mhp && !dano_residual?(rival)
        return true
      end
      return false
    end

    # 2. Curación inútil si ya tiene más del 95% de PV
    if cura_hp?(skill) && !skill.for_opponent? && enemy.hp >= (enemy.mhp * 0.95).to_i
      return true
    end

    return false unless de_estado?(skill)

    objetivo = skill.for_opponent? ? rival : enemy
    return false unless objetivo
    es_propio = !skill.for_opponent?

    buffs = []
    debuffs = []
    estados = []

    skill.effects.each do |ef|
      case ef.code
      when EnemyAIConfig::CODIGO_BUFF   then buffs << ef.data_id
      when EnemyAIConfig::CODIGO_DEBUFF then debuffs << ef.data_id
      when EnemyAIConfig::CODIGO_ESTADO then estados << ef.data_id if ef.data_id > 0
      end
    end
    estados.concat(estados_declarados(skill))

    if es_propio
      # --- HABILIDADES SOBRE SÍ MISMO ---
      if !buffs.empty?
        return true if buffs.all? { |id| objetivo.buff_max?(id) }

        if !debuffs.empty?
          principal = buffs.first
          return true if objetivo.buff?(principal) || objetivo.buff_max?(principal)
          return true if enemy.hp <= (enemy.mhp * 0.40).to_i
        end

        algun_buff_util = buffs.any? { |id| !objetivo.buff_max?(id) }
        return true unless algun_buff_util
      elsif !debuffs.empty?
        return true
      end

      if !estados.empty? && buffs.empty?
        return true if estados.all? { |id| objetivo.state?(id) }
      end

      false
    else
      # --- HABILIDADES SOBRE EL RIVAL ---
      if !estados.empty?
        return true if estados.any? { |id| objetivo.state?(id) }
        return true if objetivo.respond_to?(:movable?) && !objetivo.movable?
      end

      if !debuffs.empty?
        return true if debuffs.all? { |id| objetivo.debuff_max?(id) }
      end

      false
    end
  end

  #--------------------------------------------------------------------------
  # Estimación de Daño (Físico, Mágico, Híbrido y STAB)
  #--------------------------------------------------------------------------
  def self.estimar_dano(user, target, skill)
    return nil unless dano_hp?(skill)
    
    # 1. Intenta evaluar la fórmula de daño de la base de datos o gemelas
    formula = skill.damage.formula.to_s.gsub("usar_", "estimar_")
    a = user
    b = target
    v = $game_variables
    valor = begin
      Kernel.eval(formula).to_f
    rescue StandardError, ScriptError
      nil
    end

    # 2. Respaldo por estadísticas (Diferenciando Físico y Mágico de forma nítida)
    if valor.nil? || valor <= 0
      pot = 50.0
      if skill.respond_to?(:potencia) && skill.potencia
        pot = skill.potencia.to_f
      elsif skill.note =~ /\[potencia:\s*(\d+)\]/i
        pot = $1.to_f
      elsif defined?(SkillPool) && SkillPool.respond_to?(:power)
        pot_p = SkillPool.power(skill)
        pot = pot_p.to_f if pot_p > 0
      end

      lvl = user.respond_to?(:level) ? user.level : 1

      if skill.physical?
        stat_ofensiva  = user.atk.to_f
        stat_defensiva = [target.def.to_f, 1.0].max
        valor = ((((stat_ofensiva * pot) / stat_defensiva) * (lvl * 0.4 + 2.0)) / 3.5)
      elsif skill.magical?
        stat_ofensiva  = user.mat.to_f
        stat_defensiva = [target.mdf.to_f, 1.0].max
        valor = ((((stat_ofensiva * pot) / stat_defensiva) * (lvl * 0.4 + 2.0)) / 3.5)
      else
        stat_ofensiva  = [user.atk, user.mat].max.to_f
        stat_defensiva = [[target.def, target.mdf].min.to_f, 1.0].max
        valor = ((((stat_ofensiva * pot) / stat_defensiva) * (lvl * 0.4 + 2.0)) / 3.5)
      end
    end

    return 0.0 unless valor && valor > 0

    # 3. Aplicar STAB (Bonus de tipo propio)
    tipo = tipo_de(skill)
    if tipo && user.respond_to?(:stab)
      valor *= user.stab(tipo)
    end

    # 4. Aplicar Efectividad de Tipos (Debilidades y Resistencias)
    if EnemyAIConfig::EXPLOTAR_DEBILIDADES
      tasa = tasa_tipo(target, skill)
      return 0.0 if tasa <= 0.0
      valor *= tasa
    end

    # 5. Ratios de mitigación del objetivo (PDR / MDR)
    valor *= target.pdr if skill.physical?
    valor *= target.mdr if skill.magical?

    # 6. Pasivas de daño ofensivas y defensivas
    if defined?(PassiveManager)
      valor *= PassiveManager.attack_rate(user, target, skill)
      valor *= PassiveManager.defend_rate(target, user, skill)
    end

    # 7. Repeticiones
    rep = skill.repeats || 1
    valor *= rep

    [valor, 1.0].max
  end

  def self.analizar(enemy, rival, skill)
    factor = (100 - skill.damage.variance) / 100.0
    promedio = estimar_dano(enemy, rival, skill)
    observado = nil
    if EnemyAIConfig::USAR_DANO_OBSERVADO && enemy.respond_to?(:ia_danos)
      por_golpe = enemy.ia_danos(rival)[skill.id]
      observado = por_golpe * skill.repeats if por_golpe
    end
    dano = observado || promedio
    minimo = observado ? observado * factor : (promedio ? promedio * factor : nil)
    fuente = observado ? "observado" : (promedio ? "estimado" : "sin dato")
    prio = prioridad_de(skill)
    info = { :skill => skill, :dano => dano, :minimo => minimo,
             :tasa => tasa_tipo(rival, skill), :prio => prio, :fuente => fuente }
    depurar("  ataque #{skill.name} (Prio #{prio}): daño #{dano ? dano.to_i : '?'} (#{fuente}), tipo x#{info[:tasa]}")
    info
  end

  def self.peso_ataque(enemy, rival, info, mejor, cantidad)
    return 0.0 unless info[:dano] && info[:dano] > 0
    
    # Descarta ataques que pegan menos del 35% del mejor (ej: ataque físico en mago puro)
    relativo = mejor > 0 ? (info[:dano].to_f / mejor) : 1.0
    return 0.0 if cantidad > 1 && relativo < EnemyAIConfig::DANO_MINIMO_RELATIVO
    
    peso_base = relativo ** EnemyAIConfig::EXPONENTE_DANO

    # Bonus táctico de prioridad
    if EnemyAIConfig::USAR_PRIORIDAD
      prio = info[:prio]
      if prio > 0 && mas_lento_que_rival?(enemy, rival)
        peso_base *= 1.4
      elsif prio < 0 && (enemy.hp.to_f / enemy.mhp) <= 0.5
        peso_base *= 0.5
      end
    end

    peso_base
  end

  def self.ponderada(enemy, rival, info, utiles)
    mejor = info.map { |i| i[:dano] }.compact.max || 0
    candidatos = []
    
    # 1. Ponderar ataques ofensivos
    info.each do |i|
      peso = peso_ataque(enemy, rival, i, mejor, info.size)
      candidatos.push([i[:skill], peso]) if peso > 0
    end

    # 2. Ponderar habilidades de utilidad / buffs / estados
    utiles.each do |s|
      peso_u = EnemyAIConfig::PESO_UTILIDAD
      
      # Si el rival ya tiene poca salud (< 50%), centrarse en golpear y no en estados
      if rival.hp < rival.mhp * 0.50
        peso_u *= 0.2
      end

      # Protección
      if proteccion?(s)
        next if enemy.respond_to?(:proteccion_racha) && enemy.proteccion_racha > 0
        next if enemy.respond_to?(:protegido_ultimo_turno?) && enemy.protegido_ultimo_turno?
        if dano_residual?(rival)
          peso_u *= 2.5
        else
          peso_u *= 0.3
        end
      end

      # Si es un auto-buff y ya tiene buffs activos, no insistir en buffearse
      if !s.for_opponent?
        buffs_activos = (2..6).any? { |p| enemy.buff?(p) }
        peso_u *= 0.1 if buffs_activos
      end

      candidatos.push([s, peso_u]) if peso_u > 0
    end

    return (info.map { |i| i[:skill] } + utiles).sample if candidatos.empty?
    total = candidatos.inject(0.0) { |suma, c| suma + c[1] }
    return candidatos.first[0] if total <= 0
    tirada = rand * total
    candidatos.each do |c|
      tirada -= c[1]
      return c[0] if tirada < 0
    end
    candidatos.last[0]
  end

  #--------------------------------------------------------------------------
  # Aprendizaje de Inmunidades por Pasiva
  #--------------------------------------------------------------------------
  def self.clave_rival(rival)
    rival.actor? ? [:actor, rival.id] : [:enemigo, rival.object_id]
  end

  def self.inmune_conocida?(enemy, rival, skill)
    return false unless dano_hp?(skill) && enemy.respond_to?(:ia_inmunidades)
    tipo = tipo_de(skill)
    !tipo.nil? && enemy.ia_inmunidades(rival).include?(tipo)
  end

  def self.observar(sujeto, objetivo, item)
    return unless sujeto.is_a?(Game_Enemy) && objetivo && item.is_a?(RPG::Skill)
    
    if proteccion?(item)
      sujeto.ia_registro_proteccion = true
    end

    res = objetivo.result
    absorbido = (res.respond_to?(:absorbed) && res.absorbed)
    absorbido = true if defined?(PassiveManager) && PassiveManager.absorbe?(objetivo, sujeto, item)

    if absorbido
      return unless EnemyAIConfig::APRENDER_INMUNIDADES
      tipo = tipo_de(item)
      return unless tipo
      memoria = sujeto.ia_inmunidades(objetivo)
      unless memoria.include?(tipo)
        memoria.push(tipo)
        depurar("#{sujeto.name} aprendió: #{objetivo.name} absorbe #{tipo} (No volverá a usarlo)")
      end
      return
    end

    if EnemyAIConfig::USAR_DANO_OBSERVADO && dano_hp?(item) && res.hit?
      sujeto.ia_danos(objetivo)[item.id] = res.hp_damage
      depurar("#{sujeto.name} anota: #{item.name} causó #{res.hp_damage} a #{objetivo.name}")
    end
  end
end

#==============================================================================
# ■ Game_Enemy: Memoria y Registro de Acciones
#==============================================================================
class Game_Enemy < Game_Battler
  attr_accessor :ia_registro_proteccion

  def ia_manual?
    enemy && (Etiquetas.flag?(enemy.note, "ia_manual") rescue false) ? true : false
  end

  def ia_inmunidades(rival)
    @ia_inmunidades ||= {}
    @ia_inmunidades[EnemyAI.clave_rival(rival)] ||= []
  end

  def ia_danos(rival)
    @ia_danos ||= {}
    @ia_danos[EnemyAI.clave_rival(rival)] ||= {}
  end

  def protegido_ultimo_turno?
    @ia_protegido_turno_anterior || false
  end

  def actualizar_turno_ia
    @ia_protegido_turno_anterior = @ia_registro_proteccion || false
    @ia_registro_proteccion = false
  end

  def wild_usable_skills
    return [] unless respond_to?(:dynamic_actor)
    dynamic_actor.skills.select do |skill|
      skill.stype_id == 3 && skill_conditions_met?(skill)
    end
  end

  alias monster_ia_make_actions make_actions
  def make_actions
    if ia_manual?
      monster_ia_make_actions
      return
    end
    super
    return unless movable?

    # La IA solo decide si va a despertar, pero NO muestra el texto todavía
    @ia_quiere_despertar = false
    if defined?(Despertar) && Despertar.ph_full?(self)
      rival = EnemyAI.objetivo_probable
      ult_skill = wild_usable_skills.find { |s| SkillPool.ultimate?(s) rescue false }
      ult_letal = false
      if ult_skill && rival
        dano_ult = EnemyAI.estimar_dano(self, rival, ult_skill) || 0
        ult_letal = dano_ult >= rival.hp
      end

      # Si no va a rematar con la definitiva, tiene 50% de probabilidad de despertar
      if !ult_letal && rand(100) < 50
        @ia_quiere_despertar = true
      end
    end

    opciones = wild_usable_skills
    action = Game_Action.new(self)
    skill_id = EnemyAI.elegir_habilidad(self, opciones)
    if skill_id
      action.set_skill(skill_id)
    else
      action.set_attack
    end
    action.decide_random_target! if action.respond_to?(:decide_random_target!)
    @actions = [action]
  end

  # Se ejecuta cuando le toca el turno al enemigo, no durante las órdenes del jugador
  def ejecutar_despertar_ia(log)
    return unless @ia_quiere_despertar
    @ia_quiere_despertar = false
    return unless defined?(Despertar) && Despertar.ph_full?(self)

    efecto = DespertarConfig.for_type(despertar_type)
    return unless efecto

    RPG::SE.new("Saint1", 90, 110).play rescue nil
    $game_troop.screen.start_flash(Color.new(255, 220, 80, 160), 20) rescue nil

    efecto[:on_activate].call(self)
    Despertar.ph_consume_all!(self)

    if log
      log.add_text("¡#{name} despierta su poder: #{efecto[:nombre]}!")
      log.add_text("→ #{efecto[:descripcion]}")
      log.wait
      log.clear
    end
  end
end

# Control de fin de turno para memoria de Protección
class << BattleManager
  alias ia_proteccion_turn_end turn_end
  def turn_end
    $game_troop.members.each do |enemy|
      enemy.actualizar_turno_ia if enemy.respond_to?(:actualizar_turno_ia)
    end
    ia_proteccion_turn_end
  end
end

# Ejecuta el Despertar de la IA justo en el momento en que el enemigo va a actuar
class Scene_Battle < Scene_Base
  alias ia_despertar_execute_action execute_action
  def execute_action
    if @subject.is_a?(Game_Enemy) && @subject.respond_to?(:ejecutar_despertar_ia)
      @subject.ejecutar_despertar_ia(@log_window)
    end
    ia_despertar_execute_action
  end

  alias ia_apply_item_effects apply_item_effects
  def apply_item_effects(target, item)
    ia_apply_item_effects(target, item)
    EnemyAI.observar(@subject, target, item)
  end
end
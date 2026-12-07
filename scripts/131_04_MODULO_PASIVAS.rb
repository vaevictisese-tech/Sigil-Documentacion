#==============================================================================
# ■ MODULO_PASIVAS  (Versión Oficial Sigil - 44 Pasivas Integradas)
#------------------------------------------------------------------------------
# Script INDEPENDIENTE. Gestor de habilidades pasivas de los monstruos.
# Cada monstruo recibe UNA pasiva al azar cuando nace o se captura por rareza:
#   1 Común (30)   2 Poco común (18)   3 Rara (10)   4 Muy rara (5)   5 Legendaria (2)
#
# ORDEN EN EL EDITOR: Después de 01 CORE y 02 MOTOR_COMBATE.
#==============================================================================
#==============================================================================
# ETIQUETAS QUE USA (casilla NOTAS de la base de datos)
#   HABILIDADES
#     [sin_contacto]       el ataque NO cuenta como contacto (no activa pasivas como Piel Tosca)
#   Las pasivas no se asignan por etiqueta: se sortean al crear o capturar el monstruo
#   (más pasivas en el módulo 29).


module PassiveConfig
  PESOS = { 1 => 30, 2 => 18, 3 => 10, 4 => 5, 5 => 2 }
  NOMBRES_RAREZA = { 0 => "Fuera del sorteo", 1 => "Común", 2 => "Poco común",
                     3 => "Rara", 4 => "Muy rara", 5 => "Legendaria" }

  ESTADO_VENENO       = 2
  ESTADO_CONFUSION    = 5
  ESTADO_SUENO        = 6
  ESTADO_PARALISIS    = 7
  ESTADO_QUEMADURA    = 29
  ESTADOS_DANINOS     = [2, 3, 4, 5, 6, 7, 8, 29]

  MAR_LLAMAS_UMBRAL   = 3
  MAR_LLAMAS_MULT     = 1.5
  INTIMIDACION_TURNOS = 99
  PROB_CUERPO_LLAMA   = 30
  INMUNES_A_QUEMADURA = ["Fuego"]
  PROB_ESPORA_ESTADO  = 10
  PIEL_TOSCA_FRACCION = 0.125
  ADAPTABLE_STAB      = 1.4
  POTENCIA_MULT       = 1.2
  ABSORBE_CURA        = 0.25
  ABSORBE_FUEGO_MULT  = 1.5

  SELLO_UMBRAL        = 50
  MARCA_TURNOS        = 99
  FESTIN_FRACCION     = 0.06
  FURIA_MAX           = 0.30
  VERDUGO_UMBRAL      = 30
  VERDUGO_MULT        = 1.25
  CADENAS_PROB        = 30
  CADENAS_TURNOS      = 5
  SUDARIO_MULT        = 0.8
  SUDARIO_TIPOS       = ["Vacío", "Espectro"]
  COLMILLOS_FRACCION  = 0.10
  RABIA_UMBRAL        = 25
  RABIA_TURNOS        = 99
end

module PassiveManager
  REGISTRO = {}

  def self.registrar(nombre, datos = {})
    REGISTRO[nombre] = datos
  end

  def self.all_names
    REGISTRO.keys
  end

  def self.datos_de(battler)
    return nil unless battler && battler.respond_to?(:passive_ability)
    REGISTRO[battler.passive_ability]
  end

  def self.peso_de(nombre)
    datos = REGISTRO[nombre]
    return 0 unless datos
    PassiveConfig::PESOS[datos[:rareza] || 1].to_i
  end

  def self.sortear
    lista = REGISTRO.keys.select { |n| peso_de(n) > 0 }
    return nil if lista.empty?
    total = lista.inject(0) { |suma, n| suma + peso_de(n) }
    tirada = rand(total)
    lista.each do |n|
      tirada -= peso_de(n)
      return n if tirada < 0
    end
    lista.last
  end

  # =========================================================================
  # PASIVAS BASE
  # =========================================================================

  registrar("Cuerpo Llama", :rareza => 1,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    if PassiveManager.contacto?(habilidad) && rand(100) < PassiveConfig::PROB_CUERPO_LLAMA
      PassiveManager.quemar(atacante, duenio, "Cuerpo Llama")
    end
  })

  registrar("Piel Tosca", :rareza => 1,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    if PassiveManager.contacto?(habilidad)
      PassiveManager.herir(atacante, duenio, "Piel Tosca", PassiveConfig::PIEL_TOSCA_FRACCION)
    end
  })

  registrar("Mar Llamas", :rareza => 1,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    if tipo == "Fuego" && duenio.hp * PassiveConfig::MAR_LLAMAS_UMBRAL <= duenio.mhp
      PassiveConfig::MAR_LLAMAS_MULT
    else
      1.0
    end
  })

  registrar("Presión", :rareza => 1, :presion => true)

  registrar("Mente Hueca", :rareza => 1,
            :inmune_estados => [PassiveConfig::ESTADO_SUENO, PassiveConfig::ESTADO_CONFUSION])

  registrar("Cadenas Reactivas", :rareza => 1,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    if PassiveManager.contacto?(habilidad) && rand(100) < PassiveConfig::CADENAS_PROB
      if atacante.alive? && !atacante.debuff_max?(6)
        atacante.add_debuff(6, PassiveConfig::CADENAS_TURNOS)
        PassiveManager.decir("¡Las cadenas de #{duenio.name} traban a #{atacante.name}! Su Velocidad baja.")
      end
    end
  })

  registrar("Intimidación", :rareza => 2,
            :on_enter => proc { |duenio, rivales|
    rivales.each do |rival|
      next unless rival.alive?
      if rival.debuff_max?(2)
        PassiveManager.decir("El Ataque de #{rival.name} no puede bajar más.")
      else
        rival.add_debuff(2, PassiveConfig::INTIMIDACION_TURNOS)
        PassiveManager.decir("¡Intimidación de #{duenio.name} baja el Ataque de #{rival.name}!")
      end
    end
  })

  registrar("Efecto Espora", :rareza => 2,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    if PassiveManager.contacto?(habilidad)
      prob = PassiveConfig::PROB_ESPORA_ESTADO
      tirada = rand(100)
      if tirada < prob
        PassiveManager.aplicar_estado(atacante, duenio, "Efecto Espora",
                                      PassiveConfig::ESTADO_VENENO, "envenenó")
      elsif tirada < prob * 2
        PassiveManager.aplicar_estado(atacante, duenio, "Efecto Espora",
                                      PassiveConfig::ESTADO_PARALISIS, "paralizó")
      elsif tirada < prob * 3
        PassiveManager.aplicar_estado(atacante, duenio, "Efecto Espora",
                                      PassiveConfig::ESTADO_SUENO, "durmió")
      end
    end
  })

  registrar("Levitación", :rareza => 2, :absorbe => "Tierra", :absorbe_verbo => "evitó el ataque")
  registrar("Adaptable", :rareza => 2, :stab_rate => PassiveConfig::ADAPTABLE_STAB)

  registrar("Verdugo", :rareza => 2,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    (objetivo.hp * 100 <= objetivo.mhp * PassiveConfig::VERDUGO_UMBRAL) ? PassiveConfig::VERDUGO_MULT : 1.0
  })

  registrar("Rabia Encadenada", :rareza => 2,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    golpe = duenio.result.hp_damage
    if golpe * 100 >= duenio.mhp * PassiveConfig::RABIA_UMBRAL && !duenio.buff_max?(2)
      duenio.add_buff(2, PassiveConfig::RABIA_TURNOS)
      PassiveManager.decir("¡La rabia de #{duenio.name} crece! Su Ataque sube.")
    end
  })

  registrar("Sudario del Vacío", :rareza => 2,
            :defend_rate => proc { |duenio, atacante, habilidad, tipo|
    PassiveConfig::SUDARIO_TIPOS.include?(tipo) ? PassiveConfig::SUDARIO_MULT : 1.0
  })

  registrar("Robustez", :rareza => 3, :param_rate => { 3 => 1.35 })
  registrar("Potencia", :rareza => 3, :param_rate => { 2 => PassiveConfig::POTENCIA_MULT })
  registrar("Absorbe Agua", :rareza => 3, :absorbe => "Agua", :absorbe_cura => PassiveConfig::ABSORBE_CURA)

  registrar("Absorbe Fuego", :rareza => 3, :absorbe => "Fuego", :absorbe_potencia => true,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    (tipo == "Fuego" && duenio.absorb_boost) ? PassiveConfig::ABSORBE_FUEGO_MULT : 1.0
  })

  registrar("Furia del Cautivo", :rareza => 3,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    falta = 1.0 - duenio.hp.to_f / [duenio.mhp, 1].max
    1.0 + PassiveConfig::FURIA_MAX * falta
  })

  registrar("Colmillos Hambrientos", :rareza => 3,
            :on_hit_dealt => proc { |duenio, objetivo, habilidad|
    if habilidad.physical? && duenio.alive?
      curado = (objetivo.result.hp_damage * PassiveConfig::COLMILLOS_FRACCION).to_i
      if curado > 0
        antes = duenio.hp
        duenio.hp += curado
        ganado = duenio.hp - antes
        PassiveManager.decir("¡Colmillos Hambrientos de #{duenio.name} le devuelven #{ganado} PV!") if ganado > 0
      end
    end
  })

  registrar("Marca del Inquisidor", :rareza => 3,
            :on_hit_dealt => proc { |duenio, objetivo, habilidad|
    unless duenio.passive_flags[:marca]
      duenio.passive_flags[:marca] = true
      if objetivo.alive? && !objetivo.debuff_max?(3)
        objetivo.add_debuff(3, PassiveConfig::MARCA_TURNOS)
        PassiveManager.decir("¡#{duenio.name} marcó a #{objetivo.name}! Su Defensa baja.")
      end
    end
  })

  registrar("Absorbe Luz", :rareza => 4, :absorbe => "Luz", :absorbe_cura => PassiveConfig::ABSORBE_CURA)

  registrar("Festín de Agonía", :rareza => 4,
            :on_turn_end => proc { |duenio, rivales|
    sufriendo = rivales.any? { |r| PassiveManager.sufre_estado?(r) }
    if sufriendo && duenio.hp < duenio.mhp
      curado = [(duenio.mhp * PassiveConfig::FESTIN_FRACCION).to_i, 1].max
      antes = duenio.hp
      duenio.hp += curado
      ganado = duenio.hp - antes
      PassiveManager.decir("¡Festín de Agonía: #{duenio.name} recupera #{ganado} PV!") if ganado > 0
    end
  })

  registrar("Sello Resistente", :rareza => 5,
            :on_lethal => proc { |duenio, resultado|
    sano = duenio.hp * 100 > duenio.mhp * PassiveConfig::SELLO_UMBRAL
    if sano && !duenio.passive_flags[:sello]
      duenio.passive_flags[:sello] = true
      resultado.hp_damage = duenio.hp - 1
      resultado.aviso = "¡El sello de #{duenio.name} resistió el golpe!"
    end
  })

  registrar("Nado Rápido", :rareza => 0)

  # =========================================================================
  # PASIVAS DE IDENTIDAD "SIGIL" (NUEVAS)
  # =========================================================================

  # ---- COMUNES (Rareza 1) ----
  registrar("Yugo del Penitente", :rareza => 1,
            :inmune_estados => [PassiveConfig::ESTADO_CONFUSION, 4])

  registrar("Hierro Candente", :rareza => 1,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    if PassiveManager.contacto?(habilidad) && rand(100) < 25
      PassiveManager.quemar(atacante, duenio, "Hierro Candente")
    end
  })

  registrar("Carne Quebrantada", :rareza => 1, :param_rate => { 3 => 1.15 })

  registrar("Espuelas del Hereje", :rareza => 1,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    if PassiveManager.contacto?(habilidad)
      PassiveManager.herir(atacante, duenio, "Espuelas del Hereje", 0.08)
    end
  })

  registrar("Terror al Inquisidor", :rareza => 1,
            :on_enter => proc { |duenio, rivales|
    duenio.add_buff(6, 3)
    PassiveManager.decir("¡El terror al amo acelera los movimientos de #{duenio.name}!")
  })

  registrar("Polvo de Celda", :rareza => 1,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    if PassiveManager.contacto?(habilidad) && rand(100) < 25
      atacante.add_debuff(6, 3)
      PassiveManager.decir("¡El polvo de celda de #{duenio.name} ciega a #{atacante.name}!")
    end
  })

  # ---- POCO COMUNES (Rareza 2) ----
  registrar("Marca de Condena", :rareza => 2,
            :on_enter => proc { |duenio, rivales|
    rivales.each do |r|
      next unless r.alive?
      r.add_debuff(5, 5)
      PassiveManager.decir("¡La Marca de Condena debilita la mente de #{r.name}!")
    end
  })

  registrar("Voluntad Rota", :rareza => 2,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    (objetivo.hp * 2 <= objetivo.mhp) ? 1.20 : 1.0
  })

  registrar("Sello de Plomo", :rareza => 2,
            :defend_rate => proc { |duenio, atacante, habilidad, tipo|
    ["Viento", "Tierra"].include?(tipo) ? 0.80 : 1.0
  })

  registrar("Grillete Asfixiante", :rareza => 2,
            :on_hit_dealt => proc { |duenio, objetivo, habilidad|
    if objetivo.alive? && rand(100) < 30 && !objetivo.debuff_max?(6)
      objetivo.add_debuff(6, 4)
      PassiveManager.decir("¡El Grillete Asfixiante pesa sobre #{objetivo.name}! Su Velocidad cae.")
    end
  })

  registrar("Ecos del Tormento", :rareza => 2,
            :on_turn_end => proc { |duenio, rivales|
    if duenio.hp * 2 < duenio.mhp && !duenio.buff_max?(2)
      duenio.add_buff(2, 4)
      PassiveManager.decir("¡Los tormentos de la celda enfurecen a #{duenio.name}! Su Ataque sube.")
    end
  })

  registrar("Sangre Consagrada", :rareza => 2,
            :inmune_estados => [PassiveConfig::ESTADO_VENENO, PassiveConfig::ESTADO_PARALISIS])

  # ---- RARAS (Rareza 3) ----
  registrar("Vínculo Vampírico", :rareza => 3,
            :on_hit_dealt => proc { |duenio, objetivo, habilidad|
    if habilidad.magical? && duenio.alive?
      curado = [(objetivo.result.hp_damage * 0.12).to_i, 1].max
      antes = duenio.hp
      duenio.hp = [duenio.hp + curado, duenio.mhp].min
      ganado = duenio.hp - antes
      PassiveManager.decir("¡El Vínculo Vampírico transfiere #{ganado} PV a #{duenio.name}!") if ganado > 0
    end
  })

  registrar("Frenesí del Azote", :rareza => 3,
            :on_hit_received => proc { |duenio, atacante, habilidad|
    if duenio.alive? && duenio.hp * 100 <= duenio.mhp * 30 && !duenio.passive_flags[:frenesi_azote]
      duenio.passive_flags[:frenesi_azote] = true
      duenio.add_buff(2, 5)
      duenio.add_buff(4, 5)
      PassiveManager.decir("¡El castigo desata el Frenesí del Azote en #{duenio.name}!")
    end
  })

  registrar("Sello del Vacío", :rareza => 3, :absorbe => "Vacío", :absorbe_cura => 0.25)
  registrar("Dogma Tiránico", :rareza => 3, :stab_rate => 1.45)
  registrar("Coraza del Osario", :rareza => 3, :param_rate => { 3 => 1.20, 5 => 1.20 })

  # ---- MUY RARAS Y LEGENDARIAS (Rarezas 4 y 5) ----
  registrar("Pacto del Cadalso", :rareza => 4,
            :on_lethal => proc { |duenio, resultado|
    if duenio.hp > 0 && resultado.hp_damage >= duenio.hp
      resultado.aviso = "¡El Pacto del Cadalso estalla al quebrarse el sello de #{duenio.name}!"
    end
  },
  :on_damage_taken => proc { |duenio, atacante|
    if duenio.dead? && atacante && atacante.alive? && !duenio.passive_flags[:cadalso_usado]
      duenio.passive_flags[:cadalso_usado] = true
      dano = [(atacante.mhp * 0.20).to_i, 1].max
      atacante.hp = [atacante.hp - dano, 1].max
      atacante.add_debuff(2, 5)
      atacante.add_debuff(2, 5)
      PassiveManager.decir("¡El Cadalso drena #{dano} PV y destruye el Ataque de #{atacante.name}!")
    end
  })

  registrar("Runas de Subyugación", :rareza => 4,
            :attack_rate => proc { |duenio, objetivo, habilidad, tipo|
    buffs_rival = objetivo.instance_variable_get(:@buffs) rescue nil
    if buffs_rival
      debuffs_count = buffs_rival.count { |stage| stage < 0 }
      1.0 + [debuffs_count * 0.15, 0.45].min
    else
      1.0
    end
  })

  registrar("Sigil del Ocaso", :rareza => 5,
            :on_lethal => proc { |duenio, resultado|
    sano = duenio.hp * 100 > duenio.mhp * 40
    if sano && !duenio.passive_flags[:sigil_ocaso]
      duenio.passive_flags[:sigil_ocaso] = true
      resultado.hp_damage = duenio.hp - 1
      resultado.aviso = "¡El Sigil del Ocaso rechaza la muerte! ¡#{duenio.name} sobrevive atado al yugo!"
    end
  })

  #--------------------------------------------------------------------------
  # Mensajes y Utilidades
  #--------------------------------------------------------------------------
  def self.con_salida(salida)
    anterior = @salida
    @salida = salida
    yield
  ensure
    @salida = anterior
  end

  def self.decir(texto)
    @salida.call(texto) if @salida
  end

  def self.contacto?(habilidad)
    return false unless habilidad.is_a?(RPG::Skill) && habilidad.physical?
    !Etiquetas.flag?(habilidad.note, "sin_contacto")
  end

  def self.aplicar_estado(victima, origen, nombre_pasiva, state_id, verbo)
    return false unless victima && victima.alive? && $data_states[state_id]
    return false if victima.state?(state_id)
    victima.add_state(state_id)
    return false unless victima.state?(state_id)
    decir("¡#{nombre_pasiva} de #{origen.name} #{verbo} a #{victima.name}!")
    true
  end

  def self.quemar(victima, origen, nombre_pasiva)
    if victima.respond_to?(:monster_types)
      return false if (victima.monster_types & PassiveConfig::INMUNES_A_QUEMADURA).any?
    end
    aplicar_estado(victima, origen, nombre_pasiva, PassiveConfig::ESTADO_QUEMADURA, "quemó")
  end

  def self.herir(victima, origen, nombre_pasiva, fraccion)
    return false unless victima && victima.alive?
    danio = [(victima.mhp * fraccion).to_i, 1].max
    victima.hp = [victima.hp - danio, 0].max
    decir("¡#{nombre_pasiva} de #{origen.name} hirió a #{victima.name}!")
    if victima.dead? && victima.respond_to?(:perform_collapse_effect)
      victima.perform_collapse_effect
    end
    true
  end

  def self.sufre_estado?(battler)
    PassiveConfig::ESTADOS_DANINOS.any? { |id| battler.state?(id) }
  end

  def self.ataque_con_danio?(item)
    item.is_a?(RPG::Skill) && item.for_opponent? &&
      item.damage.to_hp? && !item.damage.recover?
  end

  def self.param_rate_passive(actor, param_id)
    datos = datos_de(actor)
    return 1.0 unless datos && datos[:param_rate]
    datos[:param_rate][param_id] || 1.0
  end

  def self.attack_rate(atacante, objetivo, item)
    return 1.0 unless ataque_con_danio?(item)
    datos = datos_de(atacante)
    return 1.0 unless datos && datos[:attack_rate]
    tipo = MonsterTypes.skill_element(item)
    datos[:attack_rate].call(atacante, objetivo, item, tipo) || 1.0
  end

  def self.defend_rate(defensor, atacante, item)
    return 1.0 unless ataque_con_danio?(item)
    datos = datos_de(defensor)
    return 1.0 unless datos && datos[:defend_rate]
    tipo = MonsterTypes.skill_element(item)
    datos[:defend_rate].call(defensor, atacante, item, tipo) || 1.0
  end

  def self.absorbe?(defensor, atacante, item)
    return false unless item.is_a?(RPG::Skill) && !atacante.equal?(defensor)
    datos = datos_de(defensor)
    return false unless datos && datos[:absorbe]
    return false unless item.damage.to_hp? && !item.damage.recover?
    MonsterTypes.skill_element(item) == datos[:absorbe]
  end

  def self.absorber(objetivo, log)
    datos = datos_de(objetivo)
    return unless datos
    verbo = datos[:absorbe_verbo] || "absorbió el ataque"
    texto = "¡#{objetivo.passive_ability} de #{objetivo.name} #{verbo}"
    if datos[:absorbe_cura] && objetivo.alive?
      antes = objetivo.hp
      objetivo.hp += (objetivo.mhp * datos[:absorbe_cura]).to_i
      ganado = objetivo.hp - antes
      texto += " y recuperó #{ganado} PV" if ganado > 0
    end
    if datos[:absorbe_potencia]
      objetivo.absorb_boost = true
      texto += " y potenció sus ataques de #{datos[:absorbe]}"
    end
    log.add_text(texto + "!")
    log.wait
  end

  def self.antes_de_danio(battler)
    datos = datos_de(battler)
    return unless datos && datos[:on_lethal]
    res = battler.result
    return unless battler.hp > 0 && res.hp_damage >= battler.hp
    datos[:on_lethal].call(battler, res)
  end

  def self.rivales_de(battler)
    if battler.actor?
      $game_troop.alive_members
    else
      $game_party.battle_members.select { |m| m.alive? }
    end
  end

  def self.entrar(battler, salida)
    datos = datos_de(battler)
    return unless datos && datos[:on_enter] && battler.alive?
    con_salida(salida) { datos[:on_enter].call(battler, rivales_de(battler)) }
  end

  def self.al_iniciar_combate
    ($game_party.all_members.compact + $game_troop.members).each do |b|
      b.absorb_boost = false
      b.passive_flags.clear
    end
    salida = lambda { |texto| $game_message.add(texto) }
    entrantes = [$game_party.battle_members[0]] + $game_troop.members
    entrantes.compact.each { |b| entrar(b, salida) }
  end

  def self.encolar_entrada(battler)
    @entradas ||= []
    @entradas.push(battler) if battler
  end

  def self.vaciar_entradas(log)
    lista = @entradas || []
    @entradas = []
    return if lista.empty?
    salida = lambda { |texto| log.add_text(texto); log.wait }
    lista.each { |b| entrar(b, salida) }
    log.wait_and_clear
  end

  def self.after_hit(atacante, objetivo, item, log)
    return unless atacante && objetivo && item.is_a?(RPG::Skill)
    res = objetivo.result
    salida = lambda { |texto| log.add_text(texto); log.wait }

    if res.absorbed
      absorber(objetivo, log)
      return
    end

    salida.call(res.aviso) if res.aviso
    return unless res.hit? && res.hp_damage > 0

    datos_atq = datos_de(atacante)
    if datos_atq && datos_atq[:on_hit_dealt]
      con_salida(salida) { datos_atq[:on_hit_dealt].call(atacante, objetivo, item) }
    end

    datos_obj = datos_de(objetivo)
    if datos_obj && datos_obj[:on_hit_received] && objetivo.alive?
      con_salida(salida) { datos_obj[:on_hit_received].call(objetivo, atacante, item) }
    end
  end

  def self.fin_de_turno(log)
    salida = lambda { |texto| log.add_text(texto); log.wait }
    ([$game_party.battle_members[0]] + $game_troop.members).compact.each do |b|
      datos = datos_de(b)
      next unless datos && datos[:on_turn_end] && b.alive?
      con_salida(salida) { datos[:on_turn_end].call(b, rivales_de(b)) }
    end
    log.wait_and_clear
  end

  def self.presion(sujeto, escena)
    return unless sujeto.is_a?(Game_Actor)
    accion = sujeto.current_action
    item = accion ? accion.item : nil
    return unless item.is_a?(RPG::Skill) && item.for_opponent?
    rival = $game_troop.alive_members.find do |e|
      d = datos_de(e)
      d && d[:presion]
    end
    return unless rival
    usos = escena.instance_variable_get(:@skill_uses)
    tabla = usos ? usos[sujeto.id] : nil
    return unless tabla && tabla[item.id] && tabla[item.id] > 0
    tabla[item.id] -= 1
    log = escena.instance_variable_get(:@log_window)
    return unless log
    log.add_text("¡Presión de #{rival.name} gastó un uso extra de #{item.name}!")
    log.wait
  end

  def self.on_damage_taken(target, attacker)
    return unless target && target.respond_to?(:passive_ability)

    if target.hp <= target.mhp * 0.30 && target.respond_to?(:furia_activada) && !target.furia_activada
      target.furia_activada = true
    end

    datos = datos_de(target)
    datos[:on_damage_taken].call(target, attacker) if datos && datos[:on_damage_taken]
  end
end

class Game_ActionResult
  attr_accessor :absorbed
  attr_accessor :aviso

  alias passive_result_clear clear
  def clear
    passive_result_clear
    @absorbed = false
    @aviso = nil
  end
end

class Game_BattlerBase
  alias passive_state_resist? state_resist?
  def state_resist?(state_id)
    datos = PassiveManager.datos_de(self)
    if datos && datos[:inmune_estados] && datos[:inmune_estados].include?(state_id)
      return true
    end
    passive_state_resist?(state_id)
  end
end

class Game_Actor < Game_Battler
  attr_accessor :furia_activada

  alias passive_param_rate param_rate
  def param_rate(param_id)
    rate = passive_param_rate(param_id)
    rate *= PassiveManager.param_rate_passive(self, param_id)
    rate
  end

  alias passive_item_apply item_apply
  def item_apply(user, item)
    passive_item_apply(user, item)
    PassiveManager.on_damage_taken(self, user)
  end

  alias passive_battler_setup setup
  def setup(actor_id)
    passive_battler_setup(actor_id)
    @furia_activada = false
  end
end

class Game_Battler < Game_BattlerBase
  attr_accessor :absorb_boost

  def passive_flags
    @passive_flags ||= {}
  end

  alias passive_item_element_rate item_element_rate
  def item_element_rate(user, item)
    if PassiveManager.absorbe?(self, user, item)
      @result.absorbed = true
      return 0.0
    end
    rate = passive_item_element_rate(user, item)
    rate *= PassiveManager.attack_rate(user, self, item)
    rate * PassiveManager.defend_rate(self, user, item)
  end

  alias passive_item_effect_apply item_effect_apply
  def item_effect_apply(user, item, effect)
    return if @result.absorbed
    passive_item_effect_apply(user, item, effect)
  end

  alias passive_execute_damage execute_damage
  def execute_damage(user)
    PassiveManager.antes_de_danio(self)
    passive_execute_damage(user)
  end

  alias passive_stab stab
  def stab(tipo_str)
    rate = passive_stab(tipo_str)
    datos = PassiveManager.datos_de(self)
    rate = datos[:stab_rate] if rate > 1.0 && datos && datos[:stab_rate]
    rate
  end

  alias passive_limpiar_buffs limpiar_buffs_tacticos
  def limpiar_buffs_tacticos
    passive_limpiar_buffs
    @absorb_boost = false
  end

  alias passive_ejecutar_relevo ejecutar_relevo_tactico
  def ejecutar_relevo_tactico(entrante = nil, forzado = false)
    hecho = passive_ejecutar_relevo(entrante, forzado)
    PassiveManager.encolar_entrada($game_party.battle_members[0]) if hecho
    hecho
  end
end

class << BattleManager
  alias passive_battle_start battle_start
  def battle_start
    passive_battle_start
    PassiveManager.al_iniciar_combate
  end
end

class Scene_Battle < Scene_Base
  alias passive_apply_item_effects apply_item_effects
  def apply_item_effects(target, item)
    passive_apply_item_effects(target, item)
    PassiveManager.after_hit(@subject, target, item, @log_window)
  end

  alias passive_use_item use_item
  def use_item
    passive_use_item
    PassiveManager.presion(@subject, self)
  end

  alias passive_turn_end turn_end
  def turn_end
    PassiveManager.fin_de_turno(@log_window) unless scene_changing?
    passive_turn_end
  end

  alias passive_turn_start turn_start
  def turn_start
    passive_turn_start
    PassiveManager.vaciar_entradas(@log_window)
  end

  alias passive_terminar_relevo_forzado terminar_relevo_forzado
  def terminar_relevo_forzado
    PassiveManager.vaciar_entradas(@log_window)
    passive_terminar_relevo_forzado
  end
end
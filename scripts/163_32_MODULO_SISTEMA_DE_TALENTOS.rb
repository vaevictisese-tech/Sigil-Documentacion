# VERSIÓN 2.0.0 | 2026-11-27 | Interfaz con el diseño del inventario (talentos y efectos intactos)
#==============================================================================
# ■ 32 - MODULO_SISTEMA_DE_TALENTOS (Senderos de Condena)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 - Ruby 1.9.2)
# Resolución de pantalla adaptada: 640 x 480 px
#
# REGISTRO DE CAMBIOS:
# - v1.9.2: Iluminación de comando en menú principal.
# - v1.9.3: Corrección NoMethodError en Window_MenuCommand:
#           * Reemplazado método inexistente command_symbol por la lectura nativa
#             de RGSS3 (@list[index][:symbol]).
# - v2.0.0: Nueva interfaz con el mismo diseño del inventario (fondo gótico, paneles
#           con marco de hierro y filete dorado, cabecera y barra de controles).
#           Limpieza: se quitó la imagen de fondo "Talentos_BG" (IMAGEN_FONDO), el
#           texto oscuro pensado para pergamino y un método vacío (update_arrows).
#           NO se tocó nada de los talentos, sus efectos ni el motor de combate.
#           Requiere 08_MODULO_UI_DARK_FANTASY_GLOBAL v5.5 (fondo y paneles).
#==============================================================================

module Sigil_Talents
  NIVEL_MINIMO_PUNTOS   = 10
  INTERVALO_NIVEL       = 2
  NIVEL_MAXIMO          = 100

  RAMAS = {
    :martir => {
      :nombre      => "Sendero del Mártir",
      :descripcion => "Mitigación, aguante extremo y sacrificios tácticos de relevo.",
      :color       => Color.new(245, 205, 75),
      :glow        => Color.new(255, 230, 120),
      :bg_active   => Color.new(45, 38, 15, 180)
    },
    :verdugo => {
      :nombre      => "Sendero del Verdugo",
      :descripcion => "Burst ofensivo, remates fulminantes y golpes críticos letales.",
      :color       => Color.new(245, 75, 75),
      :glow        => Color.new(255, 120, 120),
      :bg_active   => Color.new(48, 18, 18, 180)
    },
    :hereje => {
      :nombre      => "Sendero del Hereje",
      :descripcion => "Aceleración de Awakening (PH), estados alterados y disrupción.",
      :color       => Color.new(195, 95, 245),
      :glow        => Color.new(225, 140, 255),
      :bg_active   => Color.new(38, 18, 50, 180)
    }
  }

  TALENTOS = {
    :piel_ceniza => {
      :rama => :martir, :tier => 1, :col => 0, :req_puntos => 0, :max_rango => 3, :icono => 16,
      :nombre => "Piel de Ceniza",
      :desc => [
        "Reduce un 10% el daño recibido del primer golpe en combate.",
        "Reduce un 20% el daño recibido del primer golpe en combate.",
        "Reduce un 30% el daño recibido del primer golpe en combate."
      ]
    },
    :baluarte_runico => {
      :rama => :martir, :tier => 1, :col => 1, :req_puntos => 0, :max_rango => 2, :icono => 16,
      :nombre => "Baluarte Rúnico",
      :desc => [
        "Al usar Protección con éxito, restaura un 3% de los PV máximos.",
        "Al usar Protección con éxito, restaura un 6% de los PV máximos."
      ]
    },
    :barrera_espiritual => {
      :rama => :martir, :tier => 1, :col => 2, :req_puntos => 0, :max_rango => 3, :icono => 16,
      :nombre => "Barrera Espiritual",
      :desc => [
        "Reduce un 5% el daño de ataques mágicos recibidos.",
        "Reduce un 10% el daño de ataques mágicos recibidos.",
        "Reduce un 15% el daño de ataques mágicos recibidos."
      ]
    },
    :espinas_penitencia => {
      :rama => :martir, :tier => 2, :col => 0, :req_puntos => 5, :max_rango => 3, :icono => 16,
      :nombre => "Espinas de Penitencia",
      :desc => [
        "Devuelve un 10% del daño físico de contacto al atacante.",
        "Devuelve un 20% del daño físico de contacto al atacante.",
        "Devuelve un 30% del daño físico de contacto al atacante."
      ]
    },
    :vinculo_relevo => {
      :rama => :martir, :tier => 2, :col => 1, :req_puntos => 5, :max_rango => 2, :icono => 16,
      :nombre => "Vínculo de Relevo",
      :desc => [
        "Al salir por relevo, cura un 8% de PV al monstruo entrante.",
        "Al salir por relevo, cura un 15% de PV al monstruo entrante."
      ]
    },
    :fortaleza_ferrea => {
      :rama => :martir, :tier => 2, :col => 3, :req_puntos => 5, :max_rango => 2, :icono => 16,
      :nombre => "Fortaleza Férrea",
      :desc => [
        "Inmune a bajadas de Defensa física provocadas por el rival.",
        "Inmune a bajadas de Defensa física y Defensa Mágica rivales."
      ]
    },
    :sangre_obstinada => {
      :rama => :martir, :tier => 3, :col => 1, :req_puntos => 10, :max_rango => 3, :icono => 16,
      :nombre => "Sangre Obstinada",
      :desc => [
        "20% de probabilidad de resistir con 1 PV un golpe letal si aún conserva sellos de vida.",
        "40% de probabilidad de resistir con 1 PV un golpe letal si aún conserva sellos de vida.",
        "60% de probabilidad de resistir con 1 PV un golpe letal si aún conserva sellos de vida."
      ]
    },
    :remanente_vital => {
      :rama => :martir, :tier => 3, :col => 2, :req_puntos => 10, :max_rango => 3, :icono => 16,
      :nombre => "Remanente Vital",
      :desc => [
        "Al recibir daño supereficaz, regenera un 4% de PV el siguiente turno.",
        "Al recibir daño supereficaz, regenera un 8% de PV el siguiente turno.",
        "Al recibir daño supereficaz, regenera un 12% de PV el siguiente turno."
      ]
    },
    :armadura_martirio => {
      :rama => :martir, :tier => 4, :col => 0, :req_puntos => 15, :max_rango => 3, :icono => 16,
      :nombre => "Armadura de Martirio",
      :desc => [
        "Si sus PV caen por debajo del 40%, gana +1 etapa de Defensa física inmediatamente.",
        "Si sus PV caen por debajo del 40%, gana +1 etapa de Defensa física y Def. Mágica.",
        "Si sus PV caen por debajo del 40%, gana +2 etapas de Defensa física y Def. Mágica."
      ]
    },
    :purificacion_celeste => {
      :rama => :martir, :tier => 4, :col => 2, :req_puntos => 15, :max_rango => 2, :icono => 16,
      :nombre => "Purificación Celeste",
      :desc => [
        "25% de probabilidad de disipar estados alterados al terminar el turno.",
        "50% de probabilidad de disipar estados alterados al terminar el turno."
      ]
    },
    :custodia_eterna => {
      :rama => :martir, :tier => 5, :col => 1, :req_puntos => 20, :max_rango => 2, :icono => 16,
      :nombre => "Custodia Eterna",
      :desc => [
        "Reduce un 20% el daño recibido por golpes críticos rivales.",
        "Anula por completo la bonificación de daño de los golpes críticos rivales."
      ]
    },
    :aura_sagrada => {
      :rama => :martir, :tier => 5, :col => 2, :req_puntos => 20, :max_rango => 2, :icono => 16,
      :nombre => "Aura Sagrada",
      :desc => [
        "Los efectos de curación recibidos aumentan un 20%.",
        "Los efectos de curación recibidos aumentan un 40%."
      ]
    },
    :alma_inquebrantable => {
      :rama => :martir, :tier => 6, :col => 1, :req_puntos => 25, :max_rango => 1, :icono => 16,
      :nombre => "★ Alma Inquebrantable",
      :desc => [
        "Al caer en combate, si debilitó al menos a un rival en la batalla, no pierde Sello de Condena y otorga 100% de PH al relevo."
      ]
    },

    # RAMA: VERDUGO
    :sed_de_ruina => {
      :rama => :verdugo, :tier => 1, :col => 0, :req_puntos => 0, :max_rango => 3, :icono => 16,
      :nombre => "Sed de Ruina",
      :desc => [
        "Asestar un golpe crítico genera +5 PH adicionales.",
        "Asestar un golpe crítico genera +10 PH adicionales.",
        "Asestar un golpe crítico genera +15 PH adicionales."
      ]
    },
    :instinto_asesino => {
      :rama => :verdugo, :tier => 1, :col => 1, :req_puntos => 0, :max_rango => 2, :icono => 16,
      :nombre => "Instinto Asesino",
      :desc => [
        "Inflige un +8% de daño si ataca primero en el turno.",
        "Inflige un +15% de daño si ataca primero en el turno."
      ]
    },
    :filo_sangriento => {
      :rama => :verdugo, :tier => 1, :col => 3, :req_puntos => 0, :max_rango => 3, :icono => 16,
      :nombre => "Filo Sangriento",
      :desc => [
        "Aumenta la probabilidad de golpe crítico base en +3%.",
        "Aumenta la probabilidad de golpe crítico base en +6%.",
        "Aumenta la probabilidad de golpe crítico base en +10%."
      ]
    },
    :oportunismo_cruel => {
      :rama => :verdugo, :tier => 2, :col => 0, :req_puntos => 5, :max_rango => 3, :icono => 16,
      :nombre => "Oportunismo Cruel",
      :desc => [
        "Inflige +10% de daño a rivales que sufran estados alterados o debuffs.",
        "Inflige +20% de daño a rivales que sufran estados alterados o debuffs.",
        "Inflige +30% de daño a rivales que sufran estados alterados o debuffs."
      ]
    },
    :impetu_asesino => {
      :rama => :verdugo, :tier => 2, :col => 2, :req_puntos => 5, :max_rango => 2, :icono => 16,
      :nombre => "Ímpetu Asesino",
      :desc => [
        "Derrotar a un enemigo otorga inmediatamente +1 etapa de Velocidad.",
        "Derrotar a un enemigo otorga inmediatamente +2 etapas de Velocidad."
      ]
    },
    :corte_preciso => {
      :rama => :verdugo, :tier => 2, :col => 3, :req_puntos => 5, :max_rango => 2, :icono => 16,
      :nombre => "Corte Preciso",
      :desc => [
        "Aumenta la Precisión de todas las habilidades en un +8%.",
        "Aumenta la Precisión de todas las habilidades en un +15%."
      ]
    },
    :filo_implacable => {
      :rama => :verdugo, :tier => 3, :col => 1, :req_puntos => 10, :max_rango => 3, :icono => 16,
      :nombre => "Filo Implacable",
      :desc => [
        "Ignora un 10% de las defensas rivales si el objetivo tiene menos del 40% de PV.",
        "Ignora un 20% de las defensas rivales si el objetivo tiene menos del 40% de PV.",
        "Ignora un 30% de las defensas rivales si el objetivo tiene menos del 40% de PV."
      ]
    },
    :colera_fria => {
      :rama => :verdugo, :tier => 3, :col => 2, :req_puntos => 10, :max_rango => 3, :icono => 16,
      :nombre => "Cólera Fría",
      :desc => [
        "Recibir un golpe crítico aumenta su propio Ataque 1 etapa.",
        "Recibir un golpe crítico aumenta su propio Ataque 2 etapas.",
        "Recibir un golpe crítico asegura que su próximo ataque sea crítico garantizado."
      ]
    },
    :desgarro_mortal => {
      :rama => :verdugo, :tier => 4, :col => 0, :req_puntos => 15, :max_rango => 3, :icono => 16,
      :nombre => "Desgarro Mortal",
      :desc => [
        "Aumenta el multiplicador de daño crítico de x1.5 a x1.65.",
        "Aumenta el multiplicador de daño crítico de x1.5 a x1.80.",
        "Aumenta el multiplicador de daño crítico de x1.5 a x2.00."
      ]
    },
    :embate_brutal => {
      :rama => :verdugo, :tier => 4, :col => 2, :req_puntos => 15, :max_rango => 2, :icono => 16,
      :nombre => "Embate Brutal",
      :desc => [
        "15% de probabilidad de que los ataques ofensivos perforen la Protección rival.",
        "30% de probabilidad de que los ataques ofensivos perforen la Protección rival."
      ]
    },
    :festin_de_almas => {
      :rama => :verdugo, :tier => 5, :col => 1, :req_puntos => 20, :max_rango => 2, :icono => 16,
      :nombre => "Festín de Almas",
      :desc => [
        "Derrotar a un rival restaura inmediatamente un 20% del PH total.",
        "Derrotar a un rival restaura inmediatamente un 40% del PH total."
      ]
    },
    :sed_insaciable => {
      :rama => :verdugo, :tier => 5, :col => 3, :req_puntos => 20, :max_rango => 2, :icono => 16,
      :nombre => "Sed Insaciable",
      :desc => [
        "Los ataques con bonificación de tipo propio (STAB) causan un 10% más de daño.",
        "Los ataques con bonificación de tipo propio (STAB) causan un 20% más de daño."
      ]
    },
    :sentencia_capital => {
      :rama => :verdugo, :tier => 6, :col => 1, :req_puntos => 25, :max_rango => 1, :icono => 16,
      :nombre => "★ Sentencia Capital",
      :desc => [
        "Cualquier ataque contra un enemigo que esté por debajo del 25% de PV se convierte en un golpe crítico fulminante que fuerza bonificación de STAB."
      ]
    },

    # RAMA: HEREJE
    :canalizacion_rapida => {
      :rama => :hereje, :tier => 1, :col => 0, :req_puntos => 0, :max_rango => 3, :icono => 16,
      :nombre => "Canalización Rápida",
      :desc => [
        "Genera un 10% más de PH por cualquier acción o golpe recibido.",
        "Genera un 20% más de PH por cualquier acción o golpe recibido.",
        "Genera un 30% más de PH por cualquier acción o golpe recibido."
      ]
    },
    :miasma_persistente => {
      :rama => :hereje, :tier => 1, :col => 1, :req_puntos => 0, :max_rango => 2, :icono => 16,
      :nombre => "Miasma Persistente",
      :desc => [
        "Los estados alterados aplicados tienen un +10% de probabilidad de acierto.",
        "Los estados alterados aplicados tienen un +20% de probabilidad de acierto."
      ]
    },
    :toque_profano => {
      :rama => :hereje, :tier => 1, :col => 2, :req_puntos => 0, :max_rango => 3, :icono => 16,
      :nombre => "Toque Profano",
      :desc => [
        "10% de probabilidad de infundir Miedo al golpear una debilidad elemental.",
        "20% de probabilidad de infundir Miedo al golpear una debilidad elemental.",
        "30% de probabilidad de infundir Miedo al golpear una debilidad elemental."
      ]
    },
    :sifon_voluntad => {
      :rama => :hereje, :tier => 2, :col => 0, :req_puntos => 5, :max_rango => 3, :icono => 16,
      :nombre => "Sifón de Voluntad",
      :desc => [
        "Al golpear una debilidad elemental, drena 5 PH del objetivo.",
        "Al golpear una debilidad elemental, drena 10 PH del objetivo.",
        "Al golpear una debilidad elemental, drena 15 PH del objetivo."
      ]
    },
    :sintonia_climatica => {
      :rama => :hereje, :tier => 2, :col => 1, :req_puntos => 5, :max_rango => 2, :icono => 16,
      :nombre => "Sintonía Climática",
      :desc => [
        "Bajo cualquier clima adverso activo, regenera un 4% de PV al final de cada turno.",
        "Bajo cualquier clima adverso activo, regenera un 8% de PV al final de cada turno."
      ]
    },
    :tormento_lento => {
      :rama => :hereje, :tier => 2, :col => 3, :req_puntos => 5, :max_rango => 2, :icono => 16,
      :nombre => "Tormento Lento",
      :desc => [
        "El daño residual de estados dañinos y drenadoras en el rival aumenta un 20%.",
        "El daño residual de estados dañinos y drenadoras en el rival aumenta un 40%."
      ]
    },
    :transfusion_relevo => {
      :rama => :hereje, :tier => 3, :col => 1, :req_puntos => 10, :max_rango => 2, :icono => 16,
      :nombre => "Transfusión de Relevo",
      :desc => [
        "Al salir por relevo, transfiere el 75% del PH actual en lugar del 50% estándar.",
        "Al salir por relevo, transfiere el 100% del PH actual íntegramente al aliado."
      ]
    },
    :despertar_acelerado => {
      :rama => :hereje, :tier => 3, :col => 2, :req_puntos => 10, :max_rango => 3, :icono => 16,
      :nombre => "Despertar Acelerado",
      :desc => [
        "Permite activar el Despertar (Awakening) a partir del 90% de la barra de PH.",
        "Permite activar el Despertar (Awakening) a partir del 80% de la barra de PH.",
        "Permite activar el Despertar (Awakening) a partir del 70% de la barra de PH."
      ]
    },
    :castigo_hereje => {
      :rama => :hereje, :tier => 4, :col => 0, :req_puntos => 15, :max_rango => 3, :icono => 16,
      :nombre => "Castigo Hereje",
      :desc => [
        "Si el rival se aplica un buff, sufre daño residual de tipo Vacío igual al 5% de sus PV.",
        "Si el rival se aplica un buff, sufre daño residual de tipo Vacío igual al 10% de sus PV.",
        "Si el rival se aplica un buff, recibe daño residual de tipo Vacío igual al 15% de sus PV."
      ]
    },
    :sello_corrupto => {
      :rama => :hereje, :tier => 4, :col => 3, :req_puntos => 15, :max_rango => 2, :icono => 16,
      :nombre => "Sello Corrupto",
      :desc => [
        "Al acertar un golpe, 15% de probabilidad de reducir 1 etapa de Atq. Mágico al objetivo.",
        "Al acertar un golpe, 30% de probabilidad de reducir 1 etapa de Atq. Mágico al objetivo."
      ]
    },
    :ecos_del_despertar => {
      :rama => :hereje, :tier => 5, :col => 1, :req_puntos => 20, :max_rango => 2, :icono => 16,
      :nombre => "Ecos del Despertar",
      :desc => [
        "Los efectos pasivos únicos de Despertar (Awakening) duran 1 turno adicional.",
        "Los efectos pasivos únicos de Despertar (Awakening) duran 2 turnos adicionales."
      ]
    },
    :vacio_abismal => {
      :rama => :hereje, :tier => 5, :col => 2, :req_puntos => 20, :max_rango => 2, :icono => 16,
      :nombre => "Vacío Abismal",
      :desc => [
        "Reduce el consumo de PH de todas las habilidades y definitivas en un 15%.",
        "Reduce el consumo de PH de todas las habilidades y definitivas en un 30%."
      ]
    },
    :herejia_trascendente => {
      :rama => :hereje, :tier => 6, :col => 1, :req_puntos => 25, :max_rango => 1, :icono => 16,
      :nombre => "★ Herejía Trascendente",
      :desc => [
        "Al entrar en Despertar (Awakening), el monstruo puede actuar dos veces en su primer turno y disipa inmediatamente todos los climas adversos."
      ]
    }
  }

  BUILDS_PREDEFINIDAS = {
    :coloso_tanque => {
      :piel_ceniza => 3, :espinas_penitencia => 3, :sangre_obstinada => 3, :baluarte_runico => 2
    },
    :verdugo_sangriento => {
      :sed_de_ruina => 3, :instinto_asesino => 2, :oportunismo_cruel => 3, :filo_implacable => 3
    },
    :hereje_sombras => {
      :canalizacion_rapida => 3, :sifon_voluntad => 3, :transfusion_relevo => 2
    }
  }
end

#==============================================================================
# ■ GESTIÓN EN GAME_BATTLER
#==============================================================================
class Game_Battler < Game_BattlerBase
  attr_writer :talentos
  attr_accessor :primer_golpe_recibido_en_batalla
  attr_accessor :armadura_martirio_activada
  attr_accessor :colera_fria_garantizado
  attr_accessor :remanente_vital_pendiente
  attr_accessor :rivales_debilitados_este_combate

  def talentos
    @talentos ||= {}
  end

  alias sigil_talents_initialize initialize
  def initialize(*args)
    sigil_talents_initialize(*args)
    @talentos = {}
    reset_talent_battle_flags
  end

  def reset_talent_battle_flags
    @primer_golpe_recibido_en_batalla = false
    @armadura_martirio_activada = false
    @colera_fria_garantizado = false
    @remanente_vital_pendiente = 0
    @rivales_debilitados_este_combate = 0
  end

  def tiene_talento?(id_talento)
    talentos.key?(id_talento) && talentos[id_talento] > 0
  end

  def rango_talento(id_talento)
    talentos[id_talento] || 0
  end

  def puntos_en_rama(rama_id)
    total = 0
    talentos.each do |t_id, rank|
      info = Sigil_Talents::TALENTOS[t_id]
      total += rank if info && info[:rama] == rama_id
    end
    total
  end

  def puntos_totales_gastados
    talentos.values.inject(0, :+) || 0
  end

  def puede_aprender_talento?(id_talento)
    info = Sigil_Talents::TALENTOS[id_talento]
    return false unless info
    return false if rango_talento(id_talento) >= info[:max_rango]
    return false if puntos_en_rama(info[:rama]) < info[:req_puntos]
    true
  end

  def aprender_talento(id_talento)
    return false unless puede_aprender_talento?(id_talento)
    talentos[id_talento] ||= 0
    talentos[id_talento] += 1
    true
  end

  def resetear_talentos
    @talentos = {}
  end
end

#==============================================================================
# ■ EXTENSIÓN DE GAME_ACTOR
#==============================================================================
class Game_Actor < Game_Battler
  def puntos_talento_totales
    return 0 if self.level < Sigil_Talents::NIVEL_MINIMO_PUNTOS
    ((self.level - Sigil_Talents::NIVEL_MINIMO_PUNTOS) / Sigil_Talents::INTERVALO_NIVEL) + 1
  end

  def puntos_talento_disponibles
    [puntos_talento_totales - puntos_totales_gastados, 0].max
  end
end

#==============================================================================
# ■ EXTENSIÓN DE GAME_ENEMY
#==============================================================================
class Game_Enemy < Game_Battler
  alias sigil_talents_enemy_initialize initialize
  def initialize(index, enemy_id)
    sigil_talents_enemy_initialize(index, enemy_id)
    inicializar_talentos_rival
  end

  def inicializar_talentos_rival
    @talentos = {}
    return if self.enemy.nil?
    notas = self.enemy.note
    return if notas =~ /\[sin_talentos\]/i

    if notas =~ /\[build:\s*(.*?)\]/i
      clave = $1.strip.to_sym
      if Sigil_Talents::BUILDS_PREDEFINIDAS.key?(clave)
        @talentos = Sigil_Talents::BUILDS_PREDEFINIDAS[clave].dup
        return
      end
    end

    if notas =~ /\[talentos:\s*(.*?)\]/i
      $1.split(',').each do |entrada|
        parts = entrada.strip.split(':')
        next if parts.empty?
        t_id  = parts[0].strip.to_sym
        rango = parts[1] ? parts[1].strip.to_i : 1
        @talentos[t_id] = rango if Sigil_Talents::TALENTOS.key?(t_id)
      end
      return
    end

    generar_talentos_salvajes_procedural
  end

  def generar_talentos_salvajes_procedural
    lvl = respond_to?(:level) ? self.level : 1
    return if lvl < Sigil_Talents::NIVEL_MINIMO_PUNTOS

    pts = ((lvl - Sigil_Talents::NIVEL_MINIMO_PUNTOS) / Sigil_Talents::INTERVALO_NIVEL) + 1
    return if pts <= 0

    ramas = Sigil_Talents::RAMAS.keys.shuffle
    rama_p, rama_s = ramas[0], ramas[1]

    pts.times do
      r_obj = (rand(100) < 75) ? rama_p : rama_s
      candidatos = Sigil_Talents::TALENTOS.select { |id, info| info[:rama] == r_obj && puede_aprender_talento?(id) }
      candidatos = Sigil_Talents::TALENTOS.select { |id, _| puede_aprender_talento?(id) } if candidatos.empty?
      break if candidatos.empty?
      aprender_talento(candidatos.keys.sample)
    end
  end
end

#==============================================================================
# ■ MOTOR DE COMBATE: EJECUCIÓN TOTAL DE TALENTOS
#==============================================================================
module TalentCombatEngine
  def self.log(msg)
    if SceneManager.scene_is?(Scene_Battle)
      win = SceneManager.scene.instance_variable_get(:@log_window)
      if win
        win.add_text(msg)
        win.wait if win.respond_to?(:wait)
      end
    end
  end
end

class Game_BattlerBase
  alias sigil_talents_xparam xparam
  def xparam(xparam_id)
    val = sigil_talents_xparam(xparam_id)
    if xparam_id == 0 && tiene_talento?(:corte_preciso)
      r = rango_talento(:corte_preciso)
      val += (r == 1 ? 0.08 : 0.15)
    end
    if xparam_id == 2 && tiene_talento?(:filo_sangriento)
      r = rango_talento(:filo_sangriento)
      val += [0.03, 0.06, 0.10][r - 1] || 0.03
    end
    val
  end

  alias sigil_talents_aplicar_cambio_etapa aplicar_cambio_etapa if method_defined?(:aplicar_cambio_etapa)
  def aplicar_cambio_etapa(stat_key, delta, turnos = 5)
    if delta < 0 && tiene_talento?(:fortaleza_ferrea)
      r = rango_talento(:fortaleza_ferrea)
      if stat_key == :def || (r >= 2 && stat_key == :mdf)
        TalentCombatEngine.log("¡'Fortaleza Férrea' de #{self.name} anuló la bajada de #{stat_key.upcase}!")
        return :tope_min
      end
    end
    sigil_talents_aplicar_cambio_etapa(stat_key, delta, turnos) if respond_to?(:sigil_talents_aplicar_cambio_etapa)
  end
end

class Game_Battler < Game_BattlerBase
  alias sigil_talents_add_debuff add_debuff
  def add_debuff(param_id, turns)
    if tiene_talento?(:fortaleza_ferrea)
      r = rango_talento(:fortaleza_ferrea)
      if param_id == 3 || (r >= 2 && param_id == 5)
        TalentCombatEngine.log("¡'Fortaleza Férrea' de #{self.name} anuló la bajada de estadística!")
        return
      end
    end
    sigil_talents_add_debuff(param_id, turns)
  end

  alias sigil_talents_charge_tp_by_damage charge_tp_by_damage
  def charge_tp_by_damage(damage_rate)
    mult = 1.0
    if tiene_talento?(:canalizacion_rapida)
      r = rango_talento(:canalizacion_rapida)
      mult += (r * 0.10)
    end
    self.tp += (50 * damage_rate * tcr * mult).to_i
  end

  alias sigil_talents_skill_tp_cost skill_tp_cost
  def skill_tp_cost(skill)
    cost = sigil_talents_skill_tp_cost(skill)
    if tiene_talento?(:vacio_abismal) && cost > 0
      r = rango_talento(:vacio_abismal)
      descuento = (r == 1 ? 0.85 : 0.70)
      cost = (cost * descuento).round
    end
    cost
  end

  alias sigil_talents_make_damage_value make_damage_value
  def make_damage_value(user, item)
    if user.colera_fria_garantizado
      @result.critical = true
      user.colera_fria_garantizado = false
    end

    sigil_talents_make_damage_value(user, item)
    return unless item.is_a?(RPG::Skill) && @result.hp_damage > 0

    dano = @result.hp_damage.to_f

    if user.tiene_talento?(:instinto_asesino)
      if BattleManager.instance_variable_get(:@action_battlers) && BattleManager.instance_variable_get(:@action_battlers).first == user
        r = user.rango_talento(:instinto_asesino)
        dano *= (r == 1 ? 1.08 : 1.15)
      end
    end

    if user.tiene_talento?(:oportunismo_cruel)
      tiene_estados = !self.states.empty? || (self.instance_variable_get(:@buffs) && self.instance_variable_get(:@buffs).any? { |b| b < 0 })
      if tiene_estados
        r = user.rango_talento(:oportunismo_cruel)
        dano *= (1.0 + (r * 0.10))
      end
    end

    if user.tiene_talento?(:filo_implacable) && (self.hp.to_f / self.mhp) < 0.40
      r = user.rango_talento(:filo_implacable)
      dano *= (1.0 + (r * 0.10))
    end

    if user.tiene_talento?(:sed_insaciable)
      tipo_habilidad = defined?(MonsterTypes) ? MonsterTypes.skill_element(item) : nil
      if tipo_habilidad && user.respond_to?(:monster_types) && user.monster_types.include?(tipo_habilidad)
        r = user.rango_talento(:sed_insaciable)
        dano *= (1.0 + (r * 0.10))
      end
    end

    if user.tiene_talento?(:sentencia_capital) && (self.hp.to_f / self.mhp) < 0.25
      @result.critical = true
      dano *= 1.30
      TalentCombatEngine.log("¡'Sentencia Capital' ejecuta un golpe fulminante sobre #{self.name}!")
    end

    if self.tiene_talento?(:piel_ceniza) && !@primer_golpe_recibido_en_batalla
      @primer_golpe_recibido_en_batalla = true
      r = self.rango_talento(:piel_ceniza)
      mitigacion = 1.0 - (r * 0.10)
      dano *= mitigacion
      TalentCombatEngine.log("¡'Piel de Ceniza' de #{self.name} amortiguó el golpe inicial!")
    end

    if self.tiene_talento?(:barrera_espiritual) && (item.magical? || (defined?(SkillPool) && SkillPool.magical?(item.id)))
      r = self.rango_talento(:barrera_espiritual)
      mitigacion = 1.0 - (r * 0.05)
      dano *= mitigacion
    end

    if @result.critical
      if user.tiene_talento?(:desgarro_mortal)
        r = user.rango_talento(:desgarro_mortal)
        bonus_crit = [1.10, 1.20, 1.33][r - 1] || 1.10
        dano *= bonus_crit
      end
      if self.tiene_talento?(:custodia_eterna)
        r = self.rango_talento(:custodia_eterna)
        dano *= (r == 1 ? 0.80 : 0.67)
        TalentCombatEngine.log("¡'Custodia Eterna' mitigó el impacto crítico!")
      end
    end

    @result.hp_damage = [dano.round, 1].max
  end

  alias sigil_talents_execute_damage execute_damage
  def execute_damage(user)
    sigil_talents_execute_damage(user)

    if self.alive? && self.tiene_talento?(:armadura_martirio) && !@armadura_martirio_activada
      if (self.hp.to_f / self.mhp) <= 0.40
        @armadura_martirio_activada = true
        r = self.rango_talento(:armadura_martirio)
        etapas = (r == 3 ? 2 : 1)
        self.add_buff(3, 5)
        self.add_buff(5, 5) if r >= 2
        TalentCombatEngine.log("¡'Armadura de Martirio' se activa en #{self.name}! (+#{etapas} Defensa)")
      end
    end

    if @result.critical && user && user.tiene_talento?(:sed_de_ruina)
      r = user.rango_talento(:sed_de_ruina)
      ph_extra = r * 5
      user.tp = [user.tp + ph_extra, 100].min
      TalentCombatEngine.log("¡'Sed de Ruina' otorga +#{ph_extra} PH a #{user.name}!")
    end

    if @result.critical && self.alive? && self.tiene_talento?(:colera_fria)
      r = self.rango_talento(:colera_fria)
      self.add_buff(2, 5)
      self.add_buff(2, 5) if r >= 2
      self.colera_fria_garantizado = true if r >= 3
      TalentCombatEngine.log("¡'Cólera Fría' enfurece a #{self.name} tras el golpe crítico!")
    end

    if self.tiene_talento?(:espinas_penitencia) && user && user != self && user.alive?
      if @result.hp_damage > 0
        r = self.rango_talento(:espinas_penitencia)
        dano_espinas = [(@result.hp_damage * (r * 0.10)).round, 1].max
        user.hp = [user.hp - dano_espinas, 0].max
        TalentCombatEngine.log("¡'Espinas de Penitencia' hirió a #{user.name} con #{dano_espinas} de daño!")
        user.perform_collapse_effect if user.dead?
      end
    end

    if self.dead? && user && user.alive? && user != self
      user.rivales_debilitados_este_combate += 1

      if user.tiene_talento?(:festin_de_almas)
        r = user.rango_talento(:festin_de_almas)
        rec_ph = (r == 1 ? 20 : 40)
        user.tp = [user.tp + rec_ph, 100].min
        TalentCombatEngine.log("¡'Festín de Almas' restaura +#{rec_ph} PH a #{user.name}!")
      end

      if user.tiene_talento?(:impetu_asesino)
        r = user.rango_talento(:impetu_asesino)
        user.add_buff(6, 4)
        user.add_buff(6, 4) if r >= 2
        TalentCombatEngine.log("¡'Ímpetu Asesino' aumenta la Velocidad de #{user.name}!")
      end
    end
  end
end

class Game_Battler < Game_BattlerBase
  alias sigil_talents_item_apply item_apply
  def item_apply(user, item)
    vida_antes = self.hp
    sigil_talents_item_apply(user, item)

    if vida_antes > 0 && self.hp == 0 && self.tiene_talento?(:sangre_obstinada)
      if self.respond_to?(:sellos_actuales) && self.sellos_actuales > 1
        r = self.rango_talento(:sangre_obstinada)
        chance = r * 20
        if rand(100) < chance
          self.hp = 1
          @result.hp_damage = vida_antes - 1
          TalentCombatEngine.log("¡'Sangre Obstinada': #{self.name} resistió el golpe mortal con 1 PV!")
        end
      end
    end

    if @result.hit? && @result.hp_damage > 0 && user && user != self
      rate = @result.element_rate rescue 1.0
      if rate && rate > 1.0
        if user.tiene_talento?(:sifon_voluntad)
          r = user.rango_talento(:sifon_voluntad)
          robo_ph = r * 5
          self.tp = [self.tp - robo_ph, 0].max
          user.tp = [user.tp + robo_ph, 100].min
          TalentCombatEngine.log("¡'Sifón de Voluntad' drena #{robo_ph} PH de #{self.name} para #{user.name}!")
        end

        if user.tiene_talento?(:toque_profano)
          r = user.rango_talento(:toque_profano)
          if rand(100) < (r * 10) && self.alive?
            self.add_despertar_buff(:miedo, true, 3) if self.respond_to?(:add_despertar_buff)
            TalentCombatEngine.log("¡'Toque Profano' infunde Miedo en #{self.name}!")
          end
        end

        if self.alive? && self.tiene_talento?(:remanente_vital)
          self.remanente_vital_pendiente = self.rango_talento(:remanente_vital)
        end
      end
    end
  end
end

class Game_Battler < Game_BattlerBase
  alias sigil_talents_ejecutar_relevo ejecutar_relevo_tactico
  def ejecutar_relevo_tactico(entrante = nil, forzado = false)
    entrante_obj = entrante || ($game_party ? $game_party.reservas_vivas[0] : nil)

    if self.tiene_talento?(:transfusion_relevo) && entrante_obj
      r = self.rango_talento(:transfusion_relevo)
      pct = (r == 1 ? 0.75 : 1.00)
      entrante_obj.tp = [(self.tp * pct).round, 100].min
      TalentCombatEngine.log("¡'Transfusión de Relevo' transfirió #{(pct * 100).to_i}% de PH a #{entrante_obj.name}!")
    end

    hecho = sigil_talents_ejecutar_relevo(entrante, forzado)

    if hecho && self.tiene_talento?(:vinculo_relevo) && entrante_obj && entrante_obj.alive?
      r = self.rango_talento(:vinculo_relevo)
      cura = [(entrante_obj.mhp * (r == 1 ? 0.08 : 0.15)).round, 1].max
      entrante_obj.hp = [entrante_obj.hp + cura, entrante_obj.mhp].min
      TalentCombatEngine.log("¡'Vínculo de Relevo' sanó #{cura} PV a #{entrante_obj.name}!")
    end

    hecho
  end
end

class Game_Actor < Game_Battler
  alias sigil_talents_perder_sello! perder_sello!
  def perder_sello!
    if tiene_talento?(:alma_inquebrantable) && @rivales_debilitados_este_combate > 0
      TalentCombatEngine.log("¡'Alma Inquebrantable' salvó el Sello de Condena de #{name}!")
      return
    end
    sigil_talents_perder_sello!
  end
end

class << BattleManager
  alias sigil_talents_turn_end turn_end
  def turn_end
    sigil_talents_turn_end
    todos = ($game_party.battle_members + $game_troop.members).compact
    todos.each do |b|
      next unless b.alive?

      if b.tiene_talento?(:purificacion_celeste) && !b.states.empty?
        r = b.rango_talento(:purificacion_celeste)
        if rand(100) < (r == 1 ? 25 : 50)
          st_danino = b.states.find { |s| s.id != b.death_state_id }
          if st_danino
            b.remove_state(st_danino.id)
            TalentCombatEngine.log("¡'Purificación Celeste' disipó #{st_danino.name} de #{b.name}!")
          end
        end
      end

      if b.tiene_talento?(:sintonia_climatica)
        clima_on = false
        if defined?(WeatherManager)
          if WeatherManager.respond_to?(:activo?)
            clima_on = WeatherManager.activo?
          elsif WeatherManager.respond_to?(:cfg_actual)
            clima_on = !WeatherManager.cfg_actual.nil?
          elsif WeatherManager.respond_to?(:clima_actual)
            clima_on = (WeatherManager.clima_actual != :ninguno && WeatherManager.clima_actual != nil)
          end
        end

        if clima_on
          r = b.rango_talento(:sintonia_climatica)
          rec = [(b.mhp * (r == 1 ? 0.04 : 0.08)).round, 1].max
          b.hp = [b.hp + rec, b.mhp].min
          TalentCombatEngine.log("¡'Sintonía Climática' restaura #{rec} PV a #{b.name} bajo el clima!")
        end
      end

      if b.remanente_vital_pendiente > 0
        r = b.remanente_vital_pendiente
        rec = [(b.mhp * (r * 0.04)).round, 1].max
        b.hp = [b.hp + rec, b.mhp].min
        b.remanente_vital_pendiente = 0
        TalentCombatEngine.log("¡'Remanente Vital' restaura #{rec} PV a #{b.name}!")
      end
    end
  end
end

class Scene_Battle < Scene_Base
  alias sigil_talents_use_item use_item
  def use_item
    item = @subject ? @subject.current_action.item : nil
    sigil_talents_use_item
    if item && item.note =~ /\[proteccion\]/i && @subject.tiene_talento?(:baluarte_runico)
      if @subject.proteccion_activa?
        r = @subject.rango_talento(:baluarte_runico)
        cura = [(@subject.mhp * (r == 1 ? 0.03 : 0.06)).round, 1].max
        @subject.hp = [@subject.hp + cura, @subject.mhp].min
        @log_window.add_text("¡'Baluarte Rúnico' restaura #{cura} PV a #{@subject.name}!") if @log_window
      end
    end
  end
end

class << BattleManager
  alias sigil_talents_battle_start battle_start
  def battle_start
    sigil_talents_battle_start
    ($game_party.all_members.compact + $game_troop.members).each do |b|
      b.reset_talent_battle_flags if b.respond_to?(:reset_talent_battle_flags)
    end
  end
end

#==============================================================================
# ■ MENÚ PRINCIPAL: 'Senderos (!)' Iluminado en Púrpura (Sintaxis RGSS3 Limpia)
#==============================================================================
class Window_MenuCommand < Window_Command
  alias sigil_talents_add_original_commands add_original_commands
  def add_original_commands
    sigil_talents_add_original_commands
    return if $game_switches && defined?(BLOQUEO_MENU_SWITCH) && $game_switches[BLOQUEO_MENU_SWITCH]
    hay_pts = $game_party.all_members.any? { |m| m.puntos_talento_disponibles > 0 }
    add_command(hay_pts ? "Senderos (!)" : "Senderos", :talentos, true)
  end

  # Lectura segura mediante @list[index][:symbol]
  alias sigil_talents_draw_item draw_item
  def draw_item(index)
    sym = @list[index] ? @list[index][:symbol] : nil
    if sym == :talentos
      hay_pts = $game_party.all_members.any? { |m| m.puntos_talento_disponibles > 0 }
      if hay_pts
        change_color(Color.new(225, 135, 255), command_enabled?(index))
        draw_text(item_rect_for_text(index), command_name(index), alignment)
        change_color(normal_color)
        return
      end
    end
    sigil_talents_draw_item(index)
  end
end

class Window_MenuStatus < Window_Selectable
  alias sigil_talents_draw_item draw_item rescue nil
  def draw_item(index)
    sigil_talents_draw_item(index) if respond_to?(:sigil_talents_draw_item)
    actor = $game_party.members[index]
    if actor && actor.respond_to?(:puntos_talento_disponibles) && actor.puntos_talento_disponibles > 0
      rect = item_rect(index)
      pts = actor.puntos_talento_disponibles
      contents.font.size   = 12
      contents.font.bold   = true
      contents.font.shadow = true
      change_color(Color.new(205, 125, 255))
      texto = pts == 1 ? "★ #{pts} Pto (!)" : "★ #{pts} Pts (!)"
      draw_text(rect.x + rect.width - 110, rect.y + 36, 100, 18, texto, 2)
      change_color(normal_color)
    end
  end
end

class Scene_Menu < Scene_MenuBase
  alias sigil_talents_create_command_window create_command_window
  def create_command_window
    sigil_talents_create_command_window
    @command_window.set_handler(:talentos, method(:command_talentos))
  end

  def command_talentos
    @status_window.select_last
    @status_window.activate
    @status_window.set_handler(:ok,     method(:on_talento_actor_ok))
    @status_window.set_handler(:cancel, method(:on_talento_actor_cancel))
  end

  def on_talento_actor_ok
    SceneManager.call(Scene_Talents)
  end

  def on_talento_actor_cancel
    @status_window.deactivate
    @command_window.activate
  end
end

#==============================================================================
# ■ PALETA Y PANELES DE LA INTERFAZ (mismo diseño del inventario, 640x480)
#==============================================================================
module Sigil_TalentsUI
  P_CAB   = [14,  12, 612,  54]   # cabecera
  P_GRID  = [14,  70, 612, 250]   # cuadrícula de talentos
  P_AYUDA = [14, 324, 612, 112]   # descripción del talento
  P_CTRL  = [14, 440, 612,  28]   # barra de controles

  C_ORO        = Color.new(200, 160, 64)
  C_ORO_CLARO  = Color.new(236, 205, 120)
  C_ORO_OSC    = Color.new(120, 92, 34)
  C_HIERRO     = Color.new(78, 80, 92)
  C_PANEL      = Color.new(12, 9, 17)
  C_TEXTO      = Color.new(232, 226, 214)
  C_SUAVE      = Color.new(160, 152, 140)
  C_SIGUIENTE  = Color.new(110, 205, 255)
  C_BLOQUEADO  = Color.new(220, 60, 60)
end

#==============================================================================
# ■ CABECERA: monstruo, nivel, tipos, puntos libres y sendero
#==============================================================================
class Window_TalentHeader2D < Window_Base
  def initialize(x, y, width, height)
    super(x, y, width, height)
    self.opacity = 0
    self.z = 450
    @actor = nil
    @rama = :martir
  end

  def standard_padding
    3
  end

  def set_data(actor, rama)
    @actor = actor
    @rama = rama
    refresh
  end

  def refresh
    contents.clear
    return unless @actor

    cw = contents_width
    contents.font.outline = true
    contents.font.size    = 20
    contents.font.bold    = true
    change_color(Sigil_TalentsUI::C_ORO_CLARO)
    draw_text(8, 0, 150, 24, @actor.name)

    change_color(Sigil_TalentsUI::C_ORO)
    contents.font.size = 15
    draw_text(162, 1, 50, 22, "Nv. #{@actor.level}")

    tipos = DarkFantasyGlobalUI.get_battler_types(@actor) rescue ["Normal"]
    draw_types(tipos, 216, 1)

    pts = @actor.puntos_talento_disponibles
    c_pts = pts > 0 ? Color.new(255, 225, 80) : Color.new(140, 145, 155)

    contents.font.size = 14
    change_color(Sigil_TalentsUI::C_SUAVE)
    draw_text(cw - 240, 1, 150, 22, "Puntos Libres:", 2)

    change_color(c_pts)
    contents.font.size = 19
    draw_text(cw - 86, 0, 78, 24, "[ #{pts} ]", 1)

    info = Sigil_Talents::RAMAS[@rama]
    pts_rama = @actor.puntos_en_rama(@rama)

    contents.font.size = 16
    change_color(info[:color])
    draw_text(0, 24, cw, 22, "◄   #{info[:nombre]} (#{pts_rama} pts invertidos)   ►", 1)
    change_color(normal_color)
  end

  def draw_types(types, x, y)
    cx = x
    types.each_with_index do |t, i|
      if i > 0
        change_color(normal_color)
        draw_text(cx, y, 10, 20, "/")
        cx += 10
      end
      change_color(defined?(BattleHUD) ? BattleHUD.type_color(t) : normal_color)
      tw = contents.text_size(t).width
      draw_text(cx, y, tw + 2, 20, t)
      cx += tw + 4
    end
    change_color(normal_color)
  end
end

#==============================================================================
# ■ CUADRÍCULA 2D: CERO SCROLL Y NODOS COMPACTOS (36x36 px)
#==============================================================================
class Window_TalentGrid2D < Window_Selectable
  CELL_W   = 36
  CELL_H   = 36
  START_X  = 190
  GAP_X    = 95
  START_Y  = 6
  GAP_Y    = 38

  def initialize(x, y, width, height)
    @nodes = []
    super(x, y, width, height)
    self.opacity = 0
    self.z = 450
    @actor = nil
    @rama = :martir
    refresh
    select(0)
    activate
  end

  def standard_padding
    6
  end

  def item_max
    @nodes ? @nodes.size : 0
  end

  def set_data(actor, rama)
    @actor = actor
    @rama = rama
    make_node_list
    refresh
    select(0) if @index >= item_max
  end

  def current_talent_id
    (@nodes && index >= 0) ? @nodes[index] : nil
  end

  def current_item_enabled?
    return false unless @actor && current_talent_id
    return false if @actor.puntos_talento_disponibles <= 0
    @actor.puede_aprender_talento?(current_talent_id)
  end

  def make_node_list
    return unless @actor
    @nodes = Sigil_Talents::TALENTOS.select { |_, info| info[:rama] == @rama }
             .sort_by { |_, info| [info[:tier], info[:col]] }.map(&:first)
  end

  def item_rect(index)
    return Rect.new(0, 0, 0, 0) unless @nodes && @nodes[index]
    t_id = @nodes[index]
    info = Sigil_Talents::TALENTOS[t_id]
    return Rect.new(0, 0, 0, 0) unless info
    x = START_X + (info[:col] * GAP_X)
    y = START_Y + ((info[:tier] - 1) * GAP_Y)
    Rect.new(x, y, CELL_W, CELL_H)
  end

  def update_cursor
    if @index < 0
      cursor_rect.empty
    else
      rect = item_rect(@index)
      cursor_rect.set(rect.x - 3, rect.y - 3, rect.width + 6, rect.height + 6)
    end
  end

  def select(index)
    super(index)
    refresh
  end

  def refresh
    create_contents
    contents.font.outline = true
    return unless @actor && @nodes
    draw_tier_labels
    draw_all_nodes
  end

  def draw_tier_labels
    pts_rama = @actor.puntos_en_rama(@rama)
    rama_color = Sigil_Talents::RAMAS[@rama][:color]

    6.times do |t_idx|
      tier = t_idx + 1
      req  = [0, 5, 10, 15, 20, 25][t_idx]
      y    = START_Y + (t_idx * GAP_Y) + 8

      # Filete tenue que separa cada nivel (tier)
      if t_idx < 5
        contents.fill_rect(8, START_Y + (t_idx * GAP_Y) + GAP_Y - 1,
                           contents_width - 16, 1, Color.new(120, 92, 34, 90))
      end

      bloqueado = pts_rama < req
      contents.font.size = 13
      contents.font.bold = true

      if bloqueado
        change_color(Sigil_TalentsUI::C_BLOQUEADO)
        draw_text(24, y, 150, 20, "Tier #{tier} (Req: #{req}p)")
      else
        change_color(rama_color)
        draw_text(24, y, 150, 20, "Tier #{tier}")
      end
    end
    change_color(normal_color)
  end

  def draw_all_nodes
    @nodes.each_with_index do |t_id, i|
      draw_node(t_id, i)
    end
  end

  def draw_node(t_id, index)
    info = Sigil_Talents::TALENTOS[t_id]
    return unless info
    rect = item_rect(index)
    pts_rama  = @actor.puntos_en_rama(@rama)
    bloqueado = pts_rama < info[:req_puntos]
    rango_act = @actor.rango_talento(t_id)
    completo  = rango_act >= info[:max_rango]
    seleccionado = (index == @index)

    rama_cfg = Sigil_Talents::RAMAS[@rama]

    if seleccionado
      c_border = rama_cfg[:glow]
      c_bg     = rama_cfg[:bg_active]
    elsif bloqueado
      c_border = Color.new(48, 48, 58)
      c_bg     = Color.new(12, 9, 17, 220)
    elsif completo
      c_border = rama_cfg[:color]
      c_bg     = Color.new(30, 24, 22)
    elsif rango_act > 0
      c_border = rama_cfg[:color]
      c_bg     = Color.new(22, 17, 28)
    else
      c_border = Sigil_TalentsUI::C_HIERRO
      c_bg     = Color.new(18, 14, 24)
    end

    contents.fill_rect(rect.x - 2, rect.y - 2, rect.width + 4, rect.height + 4, Color.new(7, 6, 10))
    contents.fill_rect(rect.x - 1, rect.y - 1, rect.width + 2, rect.height + 2, c_border)
    contents.fill_rect(rect.x, rect.y, rect.width, rect.height, c_bg)

    contents.fill_rect(rect.x, rect.y, rect.width, 1, Color.new(255, 255, 255, 140)) if seleccionado

    draw_icon(info[:icono], rect.x + (CELL_W - 24) / 2, rect.y + 1, !bloqueado)

    badge_w = 24
    badge_h = 12
    bx = rect.x + rect.width - badge_w + 1
    by = rect.y + rect.height - badge_h + 1

    contents.fill_rect(bx - 1, by - 1, badge_w + 1, badge_h + 1, Color.new(7, 6, 10))
    contents.fill_rect(bx, by, badge_w, badge_h, Color.new(16, 12, 22, 240))

    contents.font.size   = 10
    contents.font.bold   = true
    contents.font.shadow = false

    if completo
      change_color(rama_cfg[:color])
    elsif rango_act > 0
      change_color(rama_cfg[:glow])
    else
      change_color(Color.new(135, 140, 150))
    end

    draw_text(bx, by - 3, badge_w, badge_h, "#{rango_act}/#{info[:max_rango]}", 1)
    change_color(normal_color)
  end

  def process_cursor_move
    return unless cursor_movable?
    last_idx = @index
    if Input.repeat?(:DOWN)
      move_node_direction(1, 0)
    elsif Input.repeat?(:UP)
      move_node_direction(-1, 0)
    elsif Input.repeat?(:RIGHT)
      move_node_direction(0, 1)
    elsif Input.repeat?(:LEFT)
      move_node_direction(0, -1)
    end
    Sound.play_cursor if @index != last_idx
  end

  def move_node_direction(d_tier, d_col)
    cur_t = Sigil_Talents::TALENTOS[current_talent_id]
    return unless cur_t
    candidates = []

    @nodes.each_with_index do |t_id, idx|
      next if idx == @index
      info = Sigil_Talents::TALENTOS[t_id]

      if d_tier != 0
        tier_diff = (info[:tier] - cur_t[:tier]) * d_tier
        if tier_diff > 0
          col_diff = (info[:col] - cur_t[:col]).abs
          score = tier_diff * 100 + col_diff * 15
          candidates << [idx, score]
        end
      elsif d_col != 0
        if info[:tier] == cur_t[:tier]
          col_diff = (info[:col] - cur_t[:col]) * d_col
          candidates << [idx, col_diff * 10] if col_diff > 0
        else
          col_diff = (info[:col] - cur_t[:col]) * d_col
          if col_diff > 0
            score = col_diff * 15 + (info[:tier] - cur_t[:tier]).abs * 40
            candidates << [idx, score]
          end
        end
      end
    end

    return if candidates.empty?

    best = candidates.min_by { |item| item[1] }
    select(best[0]) if best
  end

  def update_help
    @help_window.set_talent(@actor, current_talent_id) if @help_window
  end
end

#==============================================================================
# ■ DESCRIPCIÓN DEL TALENTO (efecto actual y siguiente rango)
#==============================================================================
class Window_TalentHelp2D < Window_Base
  def initialize(x, y, width, height)
    super(x, y, width, height)
    self.opacity = 0
    self.z = 450
    @actor = nil
    @talent_id = nil
  end

  def standard_padding
    6
  end

  def set_talent(actor, talent_id)
    @actor = actor
    @talent_id = talent_id
    refresh
  end

  def draw_wrapped_effect(prefix, text, x, y, max_w, line_h, color_p, color_t)
    contents.font.size = 14
    contents.font.bold = true

    lineas = []
    linea_actual = prefix.to_s
    palabras = text.to_s.split(" ")

    palabras.each do |palabra|
      prueba = linea_actual.empty? ? palabra : "#{linea_actual} #{palabra}"
      if contents.text_size(prueba).width > max_w
        lineas << linea_actual
        linea_actual = "  " + palabra
      else
        linea_actual = prueba
      end
    end
    lineas << linea_actual unless linea_actual.empty?

    lineas.first(3).each_with_index do |lin, i|
      if i == 0 && !prefix.empty?
        change_color(color_p)
        pw = contents.text_size(prefix).width
        draw_text(x, y + (i * line_h), pw + 4, line_h, prefix)

        change_color(color_t)
        resto = lin[prefix.length..-1].to_s.strip
        draw_text(x + pw + 4, y + (i * line_h), max_w - pw - 4, line_h, resto)
      else
        change_color(color_t)
        draw_text(x, y + (i * line_h), max_w, line_h, lin)
      end
    end

    y + (lineas.size * line_h)
  end

  def refresh
    contents.clear
    return unless @actor && @talent_id
    info = Sigil_Talents::TALENTOS[@talent_id]
    return unless info

    rango = @actor.rango_talento(@talent_id)
    completo = rango >= info[:max_rango]

    contents.font.outline = true

    draw_icon(info[:icono], 8, 6)

    contents.font.size = 18
    contents.font.bold = true
    change_color(Sigil_TalentsUI::C_ORO_CLARO)
    draw_text(40, 4, 340, 26, info[:nombre])

    contents.font.size = 15
    if completo
      change_color(Sigil_TalentsUI::C_ORO)
      draw_text(contents_width - 190, 6, 180, 22, "★ [Max #{info[:max_rango]}/#{info[:max_rango]}]", 2)
    else
      change_color(Sigil_TalentsUI::C_SUAVE)
      draw_text(contents_width - 190, 6, 180, 22, "Rango [ #{rango} / #{info[:max_rango]} ]", 2)
    end

    ancho_util = contents_width - 20
    line_h = 20

    c_prefijo   = Sigil_TalentsUI::C_ORO
    c_texto     = Sigil_TalentsUI::C_TEXTO
    c_siguiente = Sigil_TalentsUI::C_SIGUIENTE

    if rango == 0
      draw_wrapped_effect("Efecto: ", info[:desc][0], 10, 34, ancho_util, line_h, c_prefijo, c_texto)
    elsif rango < info[:max_rango]
      sig_y = draw_wrapped_effect("Efecto actual: ", info[:desc][rango - 1], 10, 32, ancho_util, line_h, c_prefijo, c_texto)
      draw_wrapped_effect("Siguiente rango: ", info[:desc][rango], 10, [sig_y + 2, 56].max, ancho_util, line_h, c_siguiente, c_siguiente)
    else
      draw_wrapped_effect("Efecto: ", info[:desc][rango - 1], 10, 34, ancho_util, line_h, c_prefijo, c_texto)
    end

    change_color(normal_color)
  end
end

#==============================================================================
# ■ BARRA INFERIOR DE CONTROLES
#==============================================================================
class Window_TalentControles < Window_Base
  def initialize(x, y, width, height)
    super(x, y, width, height)
    self.opacity = 0
    self.z = 450
    refresh
  end

  def standard_padding
    2
  end

  def refresh
    contents.clear
    contents.font.outline = true
    contents.font.size = 16
    contents.font.bold = true
    change_color(Sigil_TalentsUI::C_SUAVE)
    draw_text(0, 0, contents_width, 24,
              "[Q/W] Cambiar Sendero   [Shift] Otro Monstruo   [Z] Aprender   [X] Volver", 1)
    change_color(normal_color)
  end
end

#==============================================================================
# ■ ESCENA: SCENE_TALENTS
#==============================================================================
class Scene_Talents < Scene_MenuBase
  def start
    super
    create_background_image

    @ramas = Sigil_Talents::RAMAS.keys
    @rama_idx = 0
    @actor_idx = $game_party.menu_actor ? $game_party.all_members.index($game_party.menu_actor) : 0
    @actor_idx ||= 0

    x, y, w, h = Sigil_TalentsUI::P_CAB
    @header_window = Window_TalentHeader2D.new(x, y, w, h)
    x, y, w, h = Sigil_TalentsUI::P_GRID
    @grid_window   = Window_TalentGrid2D.new(x, y, w, h)
    x, y, w, h = Sigil_TalentsUI::P_AYUDA
    @help_window   = Window_TalentHelp2D.new(x, y, w, h)
    x, y, w, h = Sigil_TalentsUI::P_CTRL
    @controles_window = Window_TalentControles.new(x, y, w, h)

    @grid_window.help_window = @help_window
    @grid_window.set_handler(:ok,     method(:on_learn_talent))
    @grid_window.set_handler(:cancel, method(:return_scene))

    refresh_all
  end

  # Fondo gótico del tema + los paneles de la pantalla (un solo sprite).
  def create_background_image
    w = Graphics.width
    h = Graphics.height
    bmp = Bitmap.new(w, h)
    bmp.blt(0, 0, DarkFantasyTheme.fondo_gotico, Rect.new(0, 0, w, h))
    [Sigil_TalentsUI::P_CAB, Sigil_TalentsUI::P_GRID,
     Sigil_TalentsUI::P_AYUDA, Sigil_TalentsUI::P_CTRL].each do |x, y, pw, ph|
      tmp = Bitmap.new(pw, ph)
      DarkFantasyTheme.draw_panel(tmp, pw, ph)
      bmp.blt(x, y, tmp, tmp.rect)
      tmp.dispose
    end
    @bg_sprite = Sprite.new
    @bg_sprite.bitmap = bmp
    @bg_sprite.z = 100
  end

  def terminate
    if @bg_sprite
      @bg_sprite.bitmap.dispose if @bg_sprite.bitmap
      @bg_sprite.dispose
      @bg_sprite = nil
    end
    super
  end

  def actor
    $game_party.all_members[@actor_idx]
  end

  def current_rama
    @ramas[@rama_idx]
  end

  def refresh_all
    @header_window.set_data(actor, current_rama)
    @grid_window.set_data(actor, current_rama)
  end

  def cambiar_rama(dir)
    Sound.play_cursor
    @rama_idx = (@rama_idx + dir) % @ramas.size
    refresh_all
    @grid_window.activate
  end

  def update
    super
    update_inputs
  end

  def update_inputs
    return unless @grid_window.active

    if Input.trigger?(:L)
      cambiar_rama(-1)
    elsif Input.trigger?(:R)
      cambiar_rama(1)
    end

    if Input.trigger?(:A)
      if $game_party.all_members.size > 1
        Sound.play_cursor
        @actor_idx = (@actor_idx + 1) % $game_party.all_members.size
        refresh_all
      end
    end
  end

  def on_learn_talent
    t_id = @grid_window.current_talent_id
    if actor && t_id && actor.aprender_talento(t_id)
      Sound.play_use_item
      @header_window.refresh
      @grid_window.refresh
      @help_window.refresh
    else
      Sound.play_buzzer
    end
    @grid_window.activate
  end
end
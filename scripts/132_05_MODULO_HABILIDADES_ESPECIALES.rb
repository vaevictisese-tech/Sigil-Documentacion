# VERSIÓN 2.3 | 2026-11-23 | Auto-Limpieza de Mensaje de Escudo en Turn End (Cero Errores)
#==============================================================================
# ■ 05 - MODULO_HABILIDADES_ESPECIALES
#------------------------------------------------------------------------------
# Métodos ejecutados desde la casilla de FÓRMULA DE DAÑO de la Base de Datos,
# Sistema de Drenadoras y Lógica Universal de Barreras / Escudos Tácticos.
#
# ORDEN EN EL EDITOR: Después de MODULO_PASIVAS. Requiere el Módulo 19 (BALANCE).
#
# =============================================================================
# ■ GUÍA DE USO EN LA CASILLA "FÓRMULA DE DAÑO" (Database -> Habilidades)
# =============================================================================
# Escribir tal cual en la casilla de fórmula según la categoría de la técnica:
#
#   1) ATAQUE FÍSICO COMÚN:
#      a.usar_fisico(b, potencia, "Tipo")
#      Ejemplo: a.usar_fisico(b, 16, "Fuego")
#
#   2) ATAQUE MÁGICO COMÚN:
#      a.usar_magico(b, potencia, "Tipo")
#      Ejemplo: a.usar_magico(b, 15, "Oscuridad")
#
#   3) DEFINITIVA FÍSICA (Slot 6 / 100% PH):
#      a.usar_definitivo_fisico(b, potencia, "Tipo")
#      Ejemplo: a.usar_definitivo_fisico(b, 35, "Tierra")
#
#   4) DEFINITIVA MÁGICA (Slot 6 / 100% PH):
#      a.usar_definitivo_magico(b, potencia, "Tipo")
#      Ejemplo: a.usar_definitivo_magico(b, 35, "Vacío")
#
#   5) TÉCNICAS ESPECIALES PREDEFINIDAS:
#      a.usar_erupcion_fatuas(b, "Tipo")   -> Cuesta 10% PV actuales; potencia 70.
#      a.usar_hidroimpacto(b, "Tipo")      -> Impacto físico de Agua; potencia 35.
#
# NOTA SOBRE EL BALANCE DE DAÑO:
# El daño no se inventa aquí: lo calcula Game_Battler#dano_base (Módulo 19 BALANCE)
# utilizando la estadística ofensiva del atacante, la defensiva del defensor, el
# factor de nivel dinámico tipo Pokémon, el STAB (x1.2 o pasivas) y la DUREZA global.
#
# =============================================================================
# ■ GUÍA DE ETIQUETAS EN CASILLA "NOTAS" (Habilidades y Objetos)
# =============================================================================
# 1) ESCUDOS TÁCTICOS POR DAÑO (En Habilidades Ofensivas):
#    [user_escudo_dano:N]  -> Forja un escudo igual al N% del daño real infligido.
#                             Ejemplo: [tipo:Tierra] [potencia:16] [user_escudo_dano:50]
#
# 2) ESCUDOS FIJOS AL USUARIO (En Habilidades de Estado / Auto-Buffs):
#    [user_escudo:N]       -> Otorga N puntos planos de escudo al usuario de la técnica.
#                             Ejemplo: [tipo:Luz] [categoria:estado] [user_escudo:50]
#
# 3) ESCUDOS EN OBJETOS CONSUMIBLES (Pociones / Bálsamos):
#    [escudo:N]            -> Otorga N puntos planos de escudo al objetivo del objeto.
#                             Ejemplo: [escudo:60] [escudo_turnos:2]
#
# 4) MODIFICADORES DE TIEMPO (Opcionales, por defecto duran 2 turnos):
#    [escudo_turnos:T]     -> Duración en turnos del escudo antes de disiparse (def: 2).
#    [escudo_cooldown:C]   -> Turnos de enfriamiento antes de poder generar otro (def: 2).
#
# 5) DRENADORAS:
#    El Estado con ID 30 drena automáticamente 12.5% de PV por turno al afectado
#    y se los transfiere al rival al final de cada turno.
#==============================================================================

class Game_Battler < Game_BattlerBase

  # -----------------------------------------------------------------
  # FÓRMULAS ESTÁNDAR
  # -----------------------------------------------------------------
  def usar_fisico(b, pot, tipo_str)
    d = [b.def, 1].max
    dmg = self.dano_base(self.atk, d, pot.to_f) * self.stab(tipo_str)
    [dmg, 1].max.to_i
  end

  def usar_magico(b, pot, tipo_str)
    d = [b.mdf, 1].max
    dmg = self.dano_base(self.mat, d, pot.to_f) * self.stab(tipo_str)
    [dmg, 1].max.to_i
  end

  def estimar_fisico(b, pot, tipo_str)
    d = [b.def, 1].max
    dmg = self.dano_base(self.atk, d, pot.to_f) * self.stab(tipo_str)
    [dmg, 1].max.to_i
  end

  def estimar_magico(b, pot, tipo_str)
    d = [b.mdf, 1].max
    dmg = self.dano_base(self.mat, d, pot.to_f) * self.stab(tipo_str)
    [dmg, 1].max.to_i
  end

  # -----------------------------------------------------------------
  # FÓRMULAS DEFINITIVAS ESCALONADAS (Potencias 35, 50, 70, 90, 95)
  # -----------------------------------------------------------------
  def usar_definitivo_fisico(b, pot, tipo_str)
    d = [b.def, 1].max
    factor = case pot.to_i
             when 35 then 1.25
             when 50 then 1.35
             when 70 then 1.48
             when 90 then 1.62
             when 95 then 1.85
             else 1.30
             end
    dmg = self.dano_base(self.atk, d, pot.to_f) * factor * self.stab(tipo_str)
    [dmg, 1].max.to_i
  end

  def estimar_definitivo_fisico(b, pot, tipo_str)
    usar_definitivo_fisico(b, pot, tipo_str)
  end

  def usar_definitivo_magico(b, pot, tipo_str)
    d = [b.mdf, 1].max
    factor = case pot.to_i
             when 35 then 1.25
             when 50 then 1.35
             when 70 then 1.48
             when 90 then 1.62
             when 95 then 1.85
             else 1.30
             end
    dmg = self.dano_base(self.mat, d, pot.to_f) * factor * self.stab(tipo_str)
    [dmg, 1].max.to_i
  end

  def estimar_definitivo_magico(b, pot, tipo_str)
    usar_definitivo_magico(b, pot, tipo_str)
  end

  # -----------------------------------------------------------------
  # Habilidades Especiales Previas
  # -----------------------------------------------------------------
  def usar_erupcion_fatuas(b, tipo_str)
    costo = [(self.hp * 0.10).round, 1].max
    self.hp -= costo
    self.perform_damage_effect
    d = [b.def, 1].max
    dmg = self.dano_base(self.atk, d, 70.0) * self.stab(tipo_str)
    [dmg, 1].max.to_i
  end

  def estimar_erupcion_fatuas(b, tipo_str)
    d = [b.def, 1].max
    dmg = self.dano_base(self.atk, d, 70.0) * self.stab(tipo_str)
    [dmg, 1].max.to_i
  end

  def usar_hidroimpacto(b, tipo_str)
    usar_fisico(b, 35, tipo_str)
  end

  def estimar_hidroimpacto(b, tipo_str)
    estimar_fisico(b, 35, tipo_str)
  end
end

# ==============================================================================
# ■ SISTEMA DE DRENADORAS (ESTADO ID 30)
# ==============================================================================
class Game_Battler
  STATE_DRENADORAS_ID = 30
  PORCENTAJE_DRENADO = 0.125

  alias drenadoras_on_turn_end on_turn_end rescue nil
  def on_turn_end
    drenadoras_on_turn_end if respond_to?(:drenadoras_on_turn_end)
    procesar_efecto_drenadoras if alive? && state?(STATE_DRENADORAS_ID)
  end

  def procesar_efecto_drenadoras
    drenado = [(mhp * PORCENTAJE_DRENADO).round, 1].max
    self.hp -= drenado
    rivales = opponents_unit.alive_members
    if rivales.any?
      beneficiario = rivales.first
      beneficiario.hp += drenado
    end
  end
end

#==============================================================================
# ■ SISTEMA UNIVERSAL DE ESCUDOS TÁCTICOS (Game_Battler)
#==============================================================================
class Game_Battler < Game_BattlerBase
  attr_writer :escudo
  attr_writer :escudo_turnos
  attr_writer :escudo_cooldown

  alias sigil_escudos_v23_init initialize
  def initialize(*args)
    sigil_escudos_v23_init(*args)
    init_escudo_tactico
  end

  def init_escudo_tactico
    @escudo          = 0
    @escudo_turnos   = 0
    @escudo_cooldown = 0
  end

  def escudo
    @escudo ||= 0
  end

  def escudo_turnos
    @escudo_turnos ||= 0
  end

  def escudo_cooldown
    @escudo_cooldown ||= 0
  end

  def tiene_escudo?
    escudo > 0
  end

  def en_cooldown_escudo?
    escudo_cooldown > 0
  end

  def aplicar_escudo(cantidad, duracion = 2, cooldown = 2)
    return if cantidad <= 0
    @escudo          = cantidad
    @escudo_turnos   = duracion
    @escudo_cooldown = cooldown
    Sound.play_recovery rescue nil

    if SceneManager.scene_is?(Scene_Battle)
      SceneManager.scene.refresh_status if SceneManager.scene.respond_to?(:refresh_status)
    end
  end

  def disipar_escudo!
    @escudo        = 0
    @escudo_turnos = 0
    if SceneManager.scene_is?(Scene_Battle)
      SceneManager.scene.refresh_status if SceneManager.scene.respond_to?(:refresh_status)
    end
  end

  # --- Absorción de Daño con Daño Elemental Aplicado ---
  alias sigil_v23_escudo_execute_damage execute_damage
  def execute_damage(user)
    dano_inicial = @result.hp_damage

    if dano_inicial > 0 && tiene_escudo?
      if dano_inicial <= escudo
        @escudo -= dano_inicial
        absorbido = dano_inicial
        @result.hp_damage = 0

        anunciar_escudo_log("¡La barrera de #{name} absorbió #{absorbido} de daño! (Resta: #{@escudo})")
      else
        absorbido = escudo
        sobrante  = dano_inicial - escudo
        @escudo        = 0
        @escudo_turnos = 0
        @result.hp_damage = sobrante

        Sound.play_boss_collapse rescue nil
        anunciar_escudo_log("¡El escudo de #{name} absorbió #{absorbido} de daño y se hizo añicos!")
      end

      if SceneManager.scene_is?(Scene_Battle)
        SceneManager.scene.refresh_status if SceneManager.scene.respond_to?(:refresh_status)
      end
    end

    sigil_v23_escudo_execute_damage(user)

    # --- Generación de Escudo por Daño ([user_escudo_dano:N]) ---
    if user && user.alive? && dano_inicial > 0
      action = user.current_action
      item = action ? action.item : nil
      if item && item.note =~ /\[user_escudo_dano:\s*(\d+)\]/i
        pct = $1.to_i
        turnos = item.note =~ /\[escudo_turnos:\s*(\d+)\]/i ? $1.to_i : 2
        cooldown = item.note =~ /\[escudo_cooldown:\s*(\d+)\]/i ? $1.to_i : 2

        if user.en_cooldown_escudo?
          user.anunciar_escudo_log("¡#{user.name} causó daño, pero su escudo está en enfriamiento! (#{user.escudo_cooldown} t.)")
        else
          pts_escudo = [(dano_inicial * (pct / 100.0)).round, 1].max
          user.aplicar_escudo(pts_escudo, turnos, cooldown)
          user.anunciar_escudo_log("¡#{user.name} forja una barrera rúnica de #{pts_escudo} PV!")
        end
      end
    end
  end

  # --- Aplicación de Escudos Fijos por Objetos o Habilidades de Estado ---
  alias sigil_v23_escudo_item_apply item_apply
  def item_apply(user, item)
    sigil_v23_escudo_item_apply(user, item)
    return unless item.is_a?(RPG::UsableItem)

    turnos   = item.note =~ /\[escudo_turnos:\s*(\d+)\]/i ? $1.to_i : 2
    cooldown = item.note =~ /\[escudo_cooldown:\s*(\d+)\]/i ? $1.to_i : 2

    if item.note =~ /\[escudo(?:_fijo)?:\s*(\d+)\]/i
      pts = $1.to_i
      if en_cooldown_escudo?
        anunciar_escudo_log("¡#{name} no puede recibir escudo todavía! (Enfriamiento: #{escudo_cooldown} t.)")
      else
        aplicar_escudo(pts, turnos, cooldown)
        anunciar_escudo_log("¡#{name} recibe una barrera protectora de #{pts} PV!")
      end
    end

    if user && item.note =~ /\[user_escudo(?:_fijo)?:\s*(\d+)\]/i
      pts = $1.to_i
      if user.en_cooldown_escudo?
        user.anunciar_escudo_log("¡#{user.name} no puede generar escudo todavía! (Enfriamiento: #{user.escudo_cooldown} t.)")
      else
        user.aplicar_escudo(pts, turnos, cooldown)
        user.anunciar_escudo_log("¡#{user.name} levanta una barrera de #{pts} PV!")
      end
    end
  end

  def anunciar_escudo_log(msg)
    return unless SceneManager.scene_is?(Scene_Battle)
    log = SceneManager.scene.instance_variable_get(:@log_window)
    if log
      log.add_text(msg)
      log.wait if log.respond_to?(:wait)
    end
  end

  # --- Avance de Turnos de Duración y Enfriamiento ---
  def actualizar_turnos_escudo
    if escudo_turnos > 0
      @escudo_turnos -= 1
      if @escudo_turnos == 0 && tiene_escudo?
        disipar_escudo!
        anunciar_escudo_disipado
      end
    end

    if escudo_cooldown > 0
      @escudo_cooldown -= 1
    end
  end

  # Muestra el aviso y limpia la ventana sin dejar el cartel colgado
  def anunciar_escudo_disipado
    return unless SceneManager.scene_is?(Scene_Battle)
    log = SceneManager.scene.instance_variable_get(:@log_window)
    if log
      log.add_text("¡El escudo de #{name} se ha disipado!")
      frames = ($game_system && $game_system.respond_to?(:sigil_opt_batalla_rapida) && $game_system.sigil_opt_batalla_rapida) ? 30 : 60
      frames.times do
        Graphics.update
        log.update if log.respond_to?(:update)
      end
      log.clear if log.respond_to?(:clear)
    end
  end
end

#==============================================================================
# ■ BattleManager: Descuento de Turnos y Limpieza entre Combates
#==============================================================================
class << BattleManager
  alias sigil_v23_escudos_turn_end turn_end rescue nil
  def turn_end
    sigil_v23_escudos_turn_end if respond_to?(:sigil_v23_escudos_turn_end)
    todos = ($game_party.battle_members + $game_troop.members).compact
    todos.each do |b|
      b.actualizar_turnos_escudo if b.alive? && b.respond_to?(:actualizar_turnos_escudo)
    end
  end

  alias sigil_v23_escudos_battle_start battle_start rescue nil
  def battle_start
    sigil_v23_escudos_battle_start if respond_to?(:sigil_v23_escudos_battle_start)
    ($game_party.all_members.compact + $game_troop.members).each do |b|
      b.init_escudo_tactico if b.respond_to?(:init_escudo_tactico)
    end
  end

  alias sigil_v23_escudos_battle_end battle_end rescue nil
  def battle_end(result)
    ($game_party.all_members.compact + $game_troop.members).each do |b|
      b.disipar_escudo! if b.respond_to?(:disipar_escudo!)
    end
    sigil_v23_escudos_battle_end(result) if respond_to?(:sigil_v23_escudos_battle_end)
  end
end
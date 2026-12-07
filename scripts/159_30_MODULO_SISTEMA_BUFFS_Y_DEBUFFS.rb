#==============================================================================
# ■ 30 - MODULO_SISTEMA_BUFFS_Y_DEBUFFS (v2.0 - Animaciones Automáticas)
#------------------------------------------------------------------------------
# Sistema táctico universal de etapas de Buffs y Debuffs (-4 a +4).
# Dispara automáticamente la animación universal de subida o bajada de stats
# sobre el objetivo correspondiente al finalizar el ataque, estilo Pokémon.
#
# =============================================================================
# GUÍA DE ETIQUETAS PARA HABILIDADES / OBJETOS (Database -> Habilidades -> Nota):
# =============================================================================
#
# 1) EFECTO SOBRE EL OBJETIVO:
#    [buff:stat:etapas]       -> Sube 'etapas' a la estadística del objetivo.
#    [debuff:stat:etapas]     -> Baja 'etapas' a la estadística del objetivo.
#
# 2) AUTO-BUFFS AL ATACAR (Sobre quien usó la habilidad):
#    [user_buff:stat:etapas]   -> Aplica la subida al atacante (usuario).
#    [user_debuff:stat:etapas] -> Aplica la bajada al atacante.
#
# 3) PARÁMETROS DISPONIBLES:
#    atk (Ataque)      def (Defensa)      mat (Atq. Mágico)
#    mdf (Def. Mágica) vel (Velocidad)    sue (Suerte)
#    pre (Precisión)   esq (Evasión)
#==============================================================================

module TacticalBuffs
  # ---------------------------------------------------------------------------
  # CONFIGURACIÓN DE ANIMACIONES UNIVERSALES (Pestaña "Animaciones" en la BD)
  # ---------------------------------------------------------------------------
  ANIM_BUFF_SUBIDA   = 43   # <-- Poné acá el ID de la animación de subida de stats
  ANIM_DEBUFF_BAJADA = 45   # <-- Poné acá el ID de la animación de bajada de stats

  TURNOS_DEFAULT   = 5
  XPARAM_POR_NIVEL = 0.15
  MOSTRAR_NOMBRE   = true

  STATS_MAP = {
    :atk => { :tipo => :param,  :id => 2, :nombre => "Ataque" },
    :def => { :tipo => :param,  :id => 3, :nombre => "Defensa" },
    :mat => { :tipo => :param,  :id => 4, :nombre => "Atq. Mágico" },
    :mdf => { :tipo => :param,  :id => 5, :nombre => "Def. Mágica" },
    :vel => { :tipo => :param,  :id => 6, :nombre => "Velocidad" },
    :sue => { :tipo => :param,  :id => 7, :nombre => "Suerte" },
    :pre => { :tipo => :xparam, :id => 0, :nombre => "Precisión" },
    :esq => { :tipo => :xparam, :id => 1, :nombre => "Evasión" }
  }

  def self.determinar_objetivo(user, item)
    return user if item.for_user?
    if item.for_opponent?
      return user.opponents_unit.alive_members.first
    elsif item.for_friend?
      return user.friends_unit.alive_members.first
    end
    user
  end

  def self.buff_tags_utiles?(user, target, skill)
    note = skill.note.to_s
    return nil unless note =~ /\[(?:user_)?(?:buff|debuff):/i

    note.scan(/\[(buff|debuff):\s*([a-zA-Z]+)\s*:\s*([+-]?\d+)\]/i).each do |tipo, stat, cant|
      st = stat.downcase.to_sym
      delta = cant.to_i
      delta = -delta.abs if tipo.downcase == "debuff"
      if delta > 0
        return true unless target.stat_buff_max?(st)
      elsif delta < 0
        return true unless target.stat_debuff_max?(st)
      end
    end

    note.scan(/\[user_(buff|debuff):\s*([a-zA-Z]+)\s*:\s*([+-]?\d+)\]/i).each do |tipo, stat, cant|
      st = stat.downcase.to_sym
      delta = cant.to_i
      delta = -delta.abs if tipo.downcase == "user_debuff"
      if delta > 0
        return true unless user.stat_buff_max?(st)
      elsif delta < 0
        return true unless user.stat_debuff_max?(st)
      end
    end

    false
  end

  def self.habilidad_bloqueada_por_tope?(user, target, skill)
    return false unless $game_party && $game_party.in_battle
    return false unless user && target && skill.is_a?(RPG::Skill)

    return false if skill.damage.to_hp? || skill.damage.to_mp?
    return false if skill.damage.recover? || skill.effects.any? { |ef| ef.code == 11 }

    if skill.effects.any? { |ef| ef.code == 21 && ef.data_id > 0 && !target.state?(ef.data_id) }
      return false
    end
    if skill.note =~ /\[aplica_estado:\s*([^\]]+)\]/i
      estados_ids = $1.split(",").map(&:to_i)
      return false if estados_ids.any? { |id| id > 0 && !target.state?(id) }
    end

    return false if skill.note =~ /\[(?:proteccion|invoca_clima)/i

    utilidad = buff_tags_utiles?(user, target, skill)
    return false if utilidad.nil?

    !utilidad
  end
end

#==============================================================================
# ■ Game_ActionResult
#==============================================================================
class Game_ActionResult
  attr_accessor :tac_buff_applied

  alias tac_buffs_result_clear clear
  def clear
    tac_buffs_result_clear
    @tac_buff_applied = false
  end

  alias tac_buffs_result_status_affected? status_affected?
  def status_affected?
    return true if @tac_buff_applied
    tac_buffs_result_status_affected?
  end

  alias tac_buffs_result_success success
  def success
    return true if @tac_buff_applied
    tac_buffs_result_success
  end
end

#==============================================================================
# ■ Game_BattlerBase
#==============================================================================
class Game_BattlerBase
  def xparam_buffs
    @xparam_buffs ||= [0, 0]
  end

  def xparam_buff_turns
    @xparam_buff_turns ||= [0, 0]
  end

  alias tac_buffs_clear_buffs clear_buffs
  def clear_buffs
    tac_buffs_clear_buffs
    @xparam_buffs = [0, 0]
    @xparam_buff_turns = [0, 0]
  end

  def stat_buff_max?(stat_sym)
    info = TacticalBuffs::STATS_MAP[stat_sym]
    return true unless info
    max_lv = defined?(BuffConfig::BUFF_MAX) ? BuffConfig::BUFF_MAX : 4
    if info[:tipo] == :param
      @buffs[info[:id]] >= max_lv
    elsif info[:tipo] == :xparam
      xparam_buffs[info[:id]] >= max_lv
    end
  end

  def stat_debuff_max?(stat_sym)
    info = TacticalBuffs::STATS_MAP[stat_sym]
    return true unless info
    max_lv = defined?(BuffConfig::BUFF_MAX) ? BuffConfig::BUFF_MAX : 4
    if info[:tipo] == :param
      @buffs[info[:id]] <= -max_lv
    elsif info[:tipo] == :xparam
      xparam_buffs[info[:id]] <= -max_lv
    end
  end

  def aplicar_cambio_etapa(stat_key, delta, turnos = TacticalBuffs::TURNOS_DEFAULT)
    info = TacticalBuffs::STATS_MAP[stat_key]
    return nil unless info
    max_lv = defined?(BuffConfig::BUFF_MAX) ? BuffConfig::BUFF_MAX : 4

    if info[:tipo] == :param
      param_id = info[:id]
      actual = @buffs[param_id]
      nuevo = [[actual + delta, max_lv].min, -max_lv].max
      cambio_real = nuevo - actual

      if cambio_real == 0
        return :tope_max if delta > 0 && actual >= max_lv
        return :tope_min if delta < 0 && actual <= -max_lv
        return :sin_cambio
      end

      @buffs[param_id] = nuevo
      @buff_turns[param_id] = [turnos, @buff_turns[param_id].to_i].max
      refresh
      return { :stat => info[:nombre], :delta => cambio_real, :nivel => nuevo }

    elsif info[:tipo] == :xparam
      x_id = info[:id]
      actual = xparam_buffs[x_id]
      nuevo = [[actual + delta, max_lv].min, -max_lv].max
      cambio_real = nuevo - actual

      if cambio_real == 0
        return :tope_max if delta > 0 && actual >= max_lv
        return :tope_min if delta < 0 && actual <= -max_lv
        return :sin_cambio
      end

      xparam_buffs[x_id] = nuevo
      xparam_buff_turns[x_id] = [turnos, xparam_buff_turns[x_id].to_i].max
      refresh
      return { :stat => info[:nombre], :delta => cambio_real, :nivel => nuevo }
    end
  end

  alias tac_buffs_xparam xparam unless method_defined?(:tac_buffs_xparam)
  def xparam(xparam_id)
    valor = tac_buffs_xparam(xparam_id)
    if xparam_id <= 1
      valor += xparam_buffs[xparam_id] * TacticalBuffs::XPARAM_POR_NIVEL
    end
    valor
  end

  alias tac_buffs_usable? usable?
  def usable?(item)
    return false unless tac_buffs_usable?(item)
    if $game_party && $game_party.in_battle && item.is_a?(RPG::Skill)
      target = TacticalBuffs.determinar_objetivo(self, item)
      return false if TacticalBuffs.habilidad_bloqueada_por_tope?(self, target, item)
    end
    true
  end
end

#==============================================================================
# ■ Game_Battler
#==============================================================================
class Game_Battler < Game_BattlerBase
  alias tac_buffs_item_test item_test unless method_defined?(:tac_buffs_item_test)
  def item_test(user, item)
    return true if item.is_a?(RPG::UsableItem) && item.note =~ /\[(?:user_)?(?:buff|debuff):/i
    tac_buffs_item_test(user, item)
  end

  alias tac_buffs_update_buff_turns update_buff_turns
  def update_buff_turns
    tac_buffs_update_buff_turns
    xparam_buff_turns.each_with_index do |turns, i|
      if turns > 0
        xparam_buff_turns[i] -= 1
        if xparam_buff_turns[i] == 0 && xparam_buffs[i] != 0
          xparam_buffs[i] = 0
        end
      end
    end
  end

  alias tac_buffs_item_apply item_apply
  def item_apply(user, item)
    tac_buffs_item_apply(user, item)
    if item.is_a?(RPG::UsableItem)
      procesar_etiquetas_buffs(user, item)
    end
  end

  def procesar_etiquetas_buffs(user, item)
    note = item.note.to_s
    return if note.empty?

    if note =~ /\[buff_chance:\s*(\d+)\]/i
      return if rand(100) >= $1.to_i
    end

    turnos = note =~ /\[buff_turnos:\s*(\d+)\]/i ? $1.to_i : TacticalBuffs::TURNOS_DEFAULT

    hubo_buff_self   = false
    hubo_debuff_self = false
    hubo_buff_user   = false
    hubo_debuff_user = false

    # 1. Buffs/Debuffs al OBJETIVO (self)
    note.scan(/\[(buff|debuff):\s*([a-zA-Z]+)\s*:\s*([+-]?\d+)\]/i).each do |tipo, stat, cant|
      st_sym = stat.downcase.to_sym
      delta = cant.to_i
      delta = -delta.abs if tipo.downcase == "debuff"
      res = self.aplicar_cambio_etapa(st_sym, delta, turnos)
      if res.is_a?(Hash) || res == :tope_max || res == :tope_min
        @result.used = true
        @result.tac_buff_applied = true
      end
      if res.is_a?(Hash)
        hubo_buff_self   = true if res[:delta] > 0
        hubo_debuff_self = true if res[:delta] < 0
      end
      anunciar_mensaje_buff(self, res, delta, st_sym)
    end

    # 2. Buffs/Debuffs al USUARIO (user)
    note.scan(/\[user_(buff|debuff):\s*([a-zA-Z]+)\s*:\s*([+-]?\d+)\]/i).each do |tipo, stat, cant|
      st_sym = stat.downcase.to_sym
      delta = cant.to_i
      delta = -delta.abs if tipo.downcase == "user_debuff"
      res = user.aplicar_cambio_etapa(st_sym, delta, turnos)
      if res.is_a?(Hash) || res == :tope_max || res == :tope_min
        @result.used = true
        @result.tac_buff_applied = true
      end
      if res.is_a?(Hash)
        hubo_buff_user   = true if res[:delta] > 0
        hubo_debuff_user = true if res[:delta] < 0
      end
      anunciar_mensaje_buff(user, res, delta, st_sym)
    end

    # 3. REPRODUCIR ANIMACIONES VISUALES ESTILO POKÉMON (Una sola vez por afectado)
    reproducir_animacion_tactica(self, :buff)   if hubo_buff_self
    reproducir_animacion_tactica(self, :debuff) if hubo_debuff_self
    reproducir_animacion_tactica(user, :buff)   if hubo_buff_user
    reproducir_animacion_tactica(user, :debuff) if hubo_debuff_user
  end

  def reproducir_animacion_tactica(battler, tipo)
    return unless SceneManager.scene_is?(Scene_Battle)
    scene = SceneManager.scene
    return unless scene.respond_to?(:show_animation)

    anim_id = (tipo == :buff) ? TacticalBuffs::ANIM_BUFF_SUBIDA : TacticalBuffs::ANIM_DEBUFF_BAJADA
    return unless anim_id && anim_id > 0
    return unless $data_animations && $data_animations[anim_id]

    scene.show_animation([battler], anim_id)
  end

  def anunciar_mensaje_buff(battler, res, delta_original, st_sym)
    return unless SceneManager.scene_is?(Scene_Battle)
    stat_nombre = TacticalBuffs::STATS_MAP[st_sym] ? TacticalBuffs::STATS_MAP[st_sym][:nombre] : "Estadística"
    sujeto = TacticalBuffs::MOSTRAR_NOMBRE ? " de #{battler.name}" : ""

    if res == :tope_max
      msg = "¡#{stat_nombre}#{sujeto} no puede subir más!"
    elsif res == :tope_min
      msg = "¡#{stat_nombre}#{sujeto} no puede bajar más!"
    elsif res.is_a?(Hash)
      d = res[:delta]
      if d > 1
        msg = "¡#{res[:stat]}#{sujeto} subió drásticamente! (+#{d})"
      elsif d == 1
        msg = "¡#{res[:stat]}#{sujeto} aumentó! (+1)"
      elsif d < -1
        msg = "¡#{res[:stat]}#{sujeto} cayó en picada! (#{d})"
      elsif d == -1
        msg = "¡#{res[:stat]}#{sujeto} disminuyó! (-1)"
      end
    else
      return
    end

    log_win = SceneManager.scene.instance_variable_get(:@log_window)
    if log_win
      log_win.add_text(msg)
      log_win.wait if log_win.respond_to?(:wait)
    end
  end
end

#==============================================================================
# ■ Game_Actor
#==============================================================================
class Game_Actor < Game_Battler
  alias tac_buffs_actor_item_test item_test
  def item_test(user, item)
    return true if item.is_a?(RPG::UsableItem) && item.note =~ /\[(?:user_)?(?:buff|debuff):/i
    tac_buffs_actor_item_test(user, item)
  end

  alias tac_buffs_actor_item_apply item_apply
  def item_apply(user, item)
    tac_buffs_actor_item_apply(user, item)
    if item.is_a?(RPG::UsableItem) && !@result.tac_buff_applied
      procesar_etiquetas_buffs(user, item)
    end
  end
end

#==============================================================================
# ■ Window_BattleLog
#==============================================================================
class Window_BattleLog < Window_Selectable
  alias tac_buffs_display_failure display_failure
  def display_failure(target, item)
    return if target.result.tac_buff_applied
    tac_buffs_display_failure(target, item)
  end
end

#==============================================================================
# ■ Integración con IA Enemiga
#==============================================================================
module EnemyAI
  class << self
    alias tac_buffs_redundante? redundante? unless method_defined?(:tac_buffs_redundante?)
    def redundante?(enemy, rival, skill)
      if TacticalBuffs.habilidad_bloqueada_por_tope?(enemy, skill.for_opponent? ? rival : enemy, skill)
        return true
      end
      tac_buffs_redundante?(enemy, rival, skill)
    end
  end
end

#==============================================================================
# ■ Conexión con el HUD 28
#==============================================================================
module Modificadores
  class << self
    alias tac_buffs_delta_xparam delta_xparam
    def delta_xparam(b, id)
      d = tac_buffs_delta_xparam(b, id)
      if b.respond_to?(:xparam_buffs) && b.xparam_buffs && b.xparam_buffs[id]
        d += b.xparam_buffs[id] * TacticalBuffs::XPARAM_POR_NIVEL
      end
      d
    end
  end
end
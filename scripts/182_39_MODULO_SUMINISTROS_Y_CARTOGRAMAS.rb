#==============================================================================
# ■ 39_MODULO_SUMINISTROS_Y_CARTOGRAMAS (v2.3 - Candado de Jefes & PH Real)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# REGISTRO DE MEJORAS (v2.3):
# - Tiza de Exorcismo bloqueada contra Élites y Bosses (solo combate normal/Verdugo).
# - Escape real sin matar al enemigo: el enemigo sobrevive en el mapa/pasillo.
# - Ceniza de Penitente: preserva el PH al entrar a batalla y permite uso en combate.
# - Cartogramas y suministros de mazmorra 100% calibrados.
#==============================================================================

module SuministrosConfig
  # =========================================================================
  # PANEL DE BALANCE FÁCIL
  # =========================================================================
  PASOS_TREGUA_CAMPANA   = 80     # Pasos de respiro sumados al Verdugo
  PASOS_INMUNE_TRAMPAS   = 80     # Pasos donde las trampas se desactivan solas
  PASOS_CONGELAR_LUZ     = 60     # Pasos donde el Candil NO pierde combustible
  PH_CENIZA              = 50     # Puntos de PH otorgados al líder
  PCT_RETIRO_ORO         = 0.50   # 50% del oro de la bolsa rescatado
  PCT_RETIRO_FRAG        = 0.50   # 50% de los fragmentos rescatados
  EXTRAER_MITAD_RELIQUIAS= false  # FALSE: las reliquias se pierden al huir
end

#==============================================================================
# ■ CartogramasSystem (Lógica de Mapas)
#==============================================================================
module CartogramasSystem
  SE_DESPLEGAR_MAPA = "Book1"

  def self.puede_revelar?(tipo)
    return false unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
    g = DungeonManager.graph
    return false unless g

    case tipo
    when :jefes
      g.rooms.any? { |r| [:boss, :elite].include?(r.tipo) && !r.visitada }
    when :altares
      g.rooms.any? { |r| r.tipo == :altar && !r.visitada }
    when :cripta
      g.rooms.any? { |r| [:combate, :ejecutor].include?(r.tipo) && !r.visitada }
    when :tesoros
      g.rooms.any? { |r| r.tipo == :tesoro && !r.visitada }
    when :todo
      g.rooms.any? { |r| !r.visitada } || g.hallways.any? { |h| !h.visitado }
    else
      false
    end
  end

  def self.ejecutar_revelado(tipo)
    g = DungeonManager.graph
    return unless g

    RPG::SE.new(SE_DESPLEGAR_MAPA, 85, 100).play rescue nil

    case tipo
    when :jefes
      g.rooms.each { |r| r.visitada = true if [:boss, :elite].include?(r.tipo) }
      $game_message.add("\\C[2]¡Despliegas el Cartograma del Cazador!\\C[0]")
      $game_message.add("Las guaridas de los Élites y del Jefe quedan grabadas en tu mapa.")
    when :altares
      g.rooms.each { |r| r.visitada = true if r.tipo == :altar }
      $game_message.add("\\C[2]¡Despliegas el Cartograma Sagrado!\\C[0]")
      $game_message.add("Las salas con Altares de consagración se iluminan en tu mapa.")
    when :cripta
      g.rooms.each { |r| r.visitada = true if [:combate, :ejecutor].include?(r.tipo) }
      $game_message.add("\\C[2]¡Despliegas el Cartograma de Sangre!\\C[0]")
      $game_message.add("Las salas de peligro y la Cripta del Verdugo quedan señaladas.")
    when :tesoros
      g.rooms.each { |r| r.visitada = true if r.tipo == :tesoro }
      $game_message.add("\\C[2]¡Despliegas el Cartograma de la Fortuna!\\C[0]")
      $game_message.add("Las cámaras con cofres y reliquias brillan en tu mapa.")
    when :todo
      g.rooms.each { |r| r.visitada = true }
      g.hallways.each { |h| h.visitado = true }
      $game_message.add("\\C[2]¡Despliegas el Cartograma del Agrimensor!\\C[0]")
      $game_message.add("Toda la estructura de las catacumbas ha quedado al descubierto.")
    end
  end
end

#==============================================================================
# ■ Preservación de PH Inyectado en Batalla
#==============================================================================
class Game_Battler < Game_BattlerBase
  alias ceniza_ph_init_tp init_tp
  def init_tp
    # Si ya tiene PH cargado por la Ceniza de Penitente, NO lo resetea
    if @tp && @tp > 25
      return
    end
    ceniza_ph_init_tp
  end
end

#==============================================================================
# ■ Integración con Candil, Trampas y Retirada
#==============================================================================
module CandilInquisidor
  class << self
    attr_accessor :pasos_congelados
    alias suministros_avanzar_paso avanzar_paso rescue nil
    def avanzar_paso
      if @pasos_congelados && @pasos_congelados > 0
        @pasos_congelados -= 1
        return
      end
      suministros_avanzar_paso if respond_to?(:suministros_avanzar_paso)
    end
  end
end

class Game_Player < Game_Character
  attr_accessor :pasos_inmune_trampas

  alias suministros_comprobar_trampa comprobar_trampa_region rescue nil
  def comprobar_trampa_region
    if @pasos_inmune_trampas && @pasos_inmune_trampas > 0
      @pasos_inmune_trampas -= 1
      RPG::SE.new("Metal", 60, 120).play rescue nil if Graphics.frame_count % 30 == 0
      return
    end
    suministros_comprobar_trampa if respond_to?(:suministros_comprobar_trampa)
  end
end

module DungeonManager
  def self.ejecutar_retirada_emergencia
    return unless @graph
    oro = ((@bolsa_oro || 0) * SuministrosConfig::PCT_RETIRO_ORO).round
    frag = ((@bolsa_fragmentos || 0) * SuministrosConfig::PCT_RETIRO_FRAG).round
    
    $game_party.gain_gold(oro) if oro > 0
    if frag > 0 && defined?(AltarConfig::ITEM_FRAGMENTO_ID) && AltarConfig::ITEM_FRAGMENTO_ID > 0
      item_f = $data_items[AltarConfig::ITEM_FRAGMENTO_ID]
      $game_party.gain_item(item_f, frag) if item_f
    end

    if SuministrosConfig::EXTRAER_MITAD_RELIQUIAS && @bolsa_items && !@bolsa_items.empty?
      mitad = (@bolsa_items.size / 2.0).ceil
      @bolsa_items.shuffle.first(mitad).each do |it, cant|
        $game_party.gain_item(it, cant)
      end
    end

    vaciar_bolsa_por_derrota
    @graph = nil
    @current_room = nil
    @current_hallway = nil

    Sound.play_shop rescue nil
    $game_map.screen.start_flash(Color.new(180, 220, 255, 200), 45)
    $game_message.add("\\C[2]¡El Amuleto se quiebra y rompe el espacio!\\C[0]")
    $game_message.add(sprintf("Escapas al campamento rescatando el 50%% de tus riquezas (+%d$ | +%d Frag.).", oro, frag))
    $game_message.add("Las reliquias que no lograste extraer se desvanecieron en el abismo.")
    transferir(@retorno_mapa_id, @retorno_x, @retorno_y, 2)
  end
end

#==============================================================================
# ■ SuministrosHandler: Filtros con Candados de Jefes
#==============================================================================
module SuministrosHandler
  def self.suministro_tactico?(note)
    return true if note =~ /\[revelar:[^\]]+\]/i
    note =~ /\[(?:campana_verdugo|cuna_trampas|sebo_luz|tiza_escape|ceniza_ph|amuleto_retirada)\]/i
  end

  def self.usable_segun_contexto?(note)
    en_m = defined?(DungeonManager) && DungeonManager.en_mazmorra?
    
    # 1. Cartogramas
    if note =~ /\[revelar:\s*([a-z]+)\]/i
      return false unless en_m
      return CartogramasSystem.puede_revelar?($1.downcase.to_sym)
    end

    # 2. Suministros exclusivos de Menú
    if note =~ /\[(?:campana_verdugo|cuna_trampas|sebo_luz|amuleto_retirada)\]/i
      return false unless en_m
      return false if $game_party.in_battle
      return true
    end

    # 3. Ceniza de Penitente (usable en menú y en batalla si falta PH)
    if note =~ /\[ceniza_ph\]/i
      return false unless en_m
      lider = $game_party.battle_members.first
      return false if lider.nil? || (lider.respond_to?(:tp) && lider.tp >= 100)
      return true
    end

    # 4. Tiza de Exorcismo (Huida táctica con Candado de Jefes)
    if note =~ /\[tiza_escape\]/i
      return false unless en_m
      return false unless $game_party.in_battle

      # BLOQUEO ABSOLUTO CONTRA BOSS Y ÉLITE
      if defined?(DungeonManager) && DungeonManager.current_room
        tipo = DungeonManager.current_room.tipo
        return false if tipo == :boss || tipo == :elite
      end

      # Bloqueo si el enemigo en tropa tiene etiqueta de jefe
      if $game_troop && $game_troop.members.any? { |e| e.enemy.note =~ /\[(?:jefe|boss|elite)\]/i }
        return false
      end

      return true
    end

    true
  end

  def self.aplicar_efecto(item)
    note = item.note.to_s

    # 1. Cartogramas
    if note =~ /\[revelar:\s*([a-z]+)\]/i
      CartogramasSystem.ejecutar_revelado($1.downcase.to_sym)

    # 2. Campana de Plomo
    elsif note =~ /\[campana_verdugo\]/i
      if defined?(EjecutorManager)
        EjecutorManager.dar_tregua(SuministrosConfig::PASOS_TREGUA_CAMPANA)
        RPG::SE.new("Bell2", 80, 80).play rescue nil
        $game_message.add("\\C[2]Haces sonar la Campana de Plomo...\\C[0]")
        $game_message.add(sprintf("El eco de tus pasos se apaga. El Verdugo pierde tu rastro (+%d pasos).", SuministrosConfig::PASOS_TREGUA_CAMPANA))
      end

    # 3. Cuña de Hierro
    elsif note =~ /\[cuna_trampas\]/i
      $game_player.pasos_inmune_trampas = SuministrosConfig::PASOS_INMUNE_TRAMPAS
      RPG::SE.new("Item1", 80, 100).play rescue nil
      $game_message.add("\\C[2]Ajustas la Cuña de Hierro en tu calzado.\\C[0]")
      $game_message.add(sprintf("Tus pasos no activarán trampas rúnicas durante %d pasos.", SuministrosConfig::PASOS_INMUNE_TRAMPAS))

    # 4. Sebo Alquímico
    elsif note =~ /\[sebo_luz\]/i
      if defined?(CandilInquisidor)
        CandilInquisidor.pasos_congelados = SuministrosConfig::PASOS_CONGELAR_LUZ
        RPG::SE.new("Recovery", 80, 90).play rescue nil
        $game_message.add("\\C[2]Viertes el Sebo Alquímico en el quemador.\\C[0]")
        $game_message.add(sprintf("La llama se densifica: el combustible NO se desgastará durante %d pasos.", SuministrosConfig::PASOS_CONGELAR_LUZ))
      end

    # 5. Ceniza de Penitente (Funciona en menú y en batalla)
    elsif note =~ /\[ceniza_ph\]/i
      lider = $game_party.battle_members.first
      if lider
        lider.tp = [lider.tp + SuministrosConfig::PH_CENIZA, 100].min
        RPG::SE.new("Saint3", 85, 110).play rescue nil
        unless $game_party.in_battle
          $game_message.add(sprintf("\\C[2]Las Cenizas encienden la furia de %s (+%d PH).\\C[0]", lider.name, SuministrosConfig::PH_CENIZA))
          $game_message.add("El Despertar rúnico está listo para desatarse.")
        end
      end

    # 6. Tiza de Exorcismo (Fuga limpia)
    elsif note =~ /\[tiza_escape\]/i
      if $game_party.in_battle
        $game_temp.combate_tiza_escape = true
      end

    # 7. Amuleto de Retirada
    elsif note =~ /\[amuleto_retirada\]/i
      DungeonManager.ejecutar_retirada_emergencia
    end
  end
end

#==============================================================================
# ■ Usabilidad Limpia
#==============================================================================
class Game_BattlerBase
  alias suministros_item_conditions_met? item_conditions_met?
  def item_conditions_met?(item)
    if item.is_a?(RPG::Item)
      note = item.note.to_s
      return false unless SuministrosHandler.usable_segun_contexto?(note)
    end
    suministros_item_conditions_met?(item)
  end

  alias suministros_usable? usable?
  def usable?(item)
    if item.is_a?(RPG::Item)
      note = item.note.to_s
      if SuministrosHandler.suministro_tactico?(note)
        return SuministrosHandler.usable_segun_contexto?(note)
      end
    end
    suministros_usable?(item)
  end
end

class Game_Battler < Game_BattlerBase
  alias suministros_item_test item_test
  def item_test(user, item)
    if item.is_a?(RPG::Item)
      note = item.note.to_s
      return true if SuministrosHandler.suministro_tactico?(note)
    end
    suministros_item_test(user, item)
  end
end

class Game_Party < Game_Unit
  alias suministros_consume_item consume_item
  def consume_item(item)
    suministros_consume_item(item)
    if item.is_a?(RPG::Item) && SuministrosHandler.suministro_tactico?(item.note)
      SuministrosHandler.aplicar_efecto(item)
    end
  end
end

class Game_Temp
  attr_accessor :combate_tiza_escape
  attr_accessor :evento_combate_actual
end

#==============================================================================
# ■ Fuga Segura en Escena de Batalla
#==============================================================================
class Scene_Battle < Scene_Base
  alias tiza_execute_action execute_action
  def execute_action
    tiza_execute_action
    if $game_temp && $game_temp.combate_tiza_escape
      $game_temp.combate_tiza_escape = false
      RPG::SE.new("Saint2", 85, 120).play rescue nil
      Sound.play_escape rescue nil
      
      # Salida limpia registrando escape (resultado 1) sin matar al enemigo
      BattleManager.replay_bgm_and_bgs rescue nil
      BattleManager.battle_end(1)
      SceneManager.return
    end
  end
end
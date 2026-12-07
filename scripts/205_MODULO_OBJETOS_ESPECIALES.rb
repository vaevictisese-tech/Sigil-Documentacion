# VERSIÓN 2.1 | 2026-11-27 | Campamento + Farol/Aceite + Campana del Penitente (Teleport a Santuario)
#==============================================================================
# ■ 46_MODULO_OBJETOS_ESPECIALES
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# REGISTRO DE CAMBIOS:
# - v1.0 a v1.3: Kits de campamento con fundido limpio y ME 'Inn'.
# - v2.0: Farol de mano (12 hs) y Aceite con alerta de recarga en mapa.
# - v2.1: Incorporación de la 'Campana del Penitente' ([retorno_santuario]):
#         * Retorna al último Santuario registrado en 18_MODULO_SANTUARIO.
#         * Sin penalización del 25% de oro y sin pérdida de sellos.
#         * Si no hay santuario atado, avisa con buzzer y no consume el ítem.
#
# =============================================================================
# ■ GUÍA DE ETIQUETAS EN NOTAS (Base de Datos -> Pestaña Objetos):
# =============================================================================
# 1) KITS DE CAMPAMENTO:
#    [kit_campamento]            -> Descanso común (cura PV a conscientes).
#    [kit_campamento_consagrado] -> Descanso sagrado (cura PV y revive con sellos).
#    * Configuración en BD: Consumible: SÍ | Ocasión: Sólo Menú | Objetivo: El Usuario
#
# 2) FAROL Y COMBUSTIBLE:
#    [farol]                     -> Herramienta eterna (Consumible: NO | Ocasión: Sólo Menú).
#    [aceite_farol]              -> Recarga 12hs de farol (Consumible: SÍ | Ocasión: Sólo Menú).
#    * Ambos llevan en la BD: Objetivo: El Usuario | Efecto: Recuperar PV 0
#
# 3) TELEPORT AL SANTUARIO:
#    [retorno_santuario]         -> Campana del Penitente. Teletransporta a salvo.
#    * Configuración en BD: Consumible: SÍ | Ocasión: Sólo Menú | Objetivo: El Usuario
#      Efecto: Recuperar PV 0 (para hacerlo cliqueable en el inventario).
#==============================================================================

module ObjetosEspecialesConfig
  # Campamento
  ME_CAMPAMENTO          = "Inn"
  VOL_ME                 = 100
  PITCH_ME               = 100
  FRAMES_ESPERA_DESCANSO = 160

  # Campana del Penitente
  SE_CAMPANA_RETORNO     = "Bell1"
  VOL_CAMPANA            = 95
  PITCH_CAMPANA          = 80
end

module FarolConfig
  DURACION_HORAS   = 12
  DURACION_MINUTOS = DURACION_HORAS * 60

  RADIO_LUZ        = 130
  TIPO_LUZ         = :farol

  SE_ENCENDER      = "Fire1"
  SE_APAGAR        = "Blow1"
  SE_RECARGA       = "Recovery"
end

#==============================================================================
# ■ Game_Temp: Órdenes de Mapa
#==============================================================================
class Game_Temp
  attr_accessor :campamento_pendiente
end

#==============================================================================
# ■ Game_System: Memoria de Farol
#==============================================================================
class Game_System
  attr_accessor :farol_encendido
  attr_accessor :farol_minutos_restantes
  attr_accessor :farol_alerta_agotado

  alias farol_sys_init initialize
  def initialize
    farol_sys_init
    @farol_encendido         = false
    @farol_minutos_restantes = FarolConfig::DURACION_MINUTOS
    @farol_alerta_agotado    = false
  end

  def farol_encendido?
    @farol_encendido && farol_minutos_restantes > 0
  end

  def farol_minutos_restantes
    @farol_minutos_restantes ||= FarolConfig::DURACION_MINUTOS
    @farol_minutos_restantes
  end

  def farol_tiempo_texto
    h = farol_minutos_restantes / 60
    m = farol_minutos_restantes % 60
    sprintf("%d hs %02d min", h, m)
  end

  def recargar_farol_completo
    @farol_minutos_restantes = FarolConfig::DURACION_MINUTOS
  end

  def apagar_farol
    @farol_encendido = false
  end

  alias farol_avanzar_tiempo avanzar_tiempo rescue nil
  def avanzar_tiempo
    minuto_previo = @minuto_actual
    farol_avanzar_tiempo if respond_to?(:farol_avanzar_tiempo)

    if @minuto_actual != minuto_previo && @farol_encendido
      @farol_minutos_restantes = [farol_minutos_restantes - 1, 0].max
      if @farol_minutos_restantes <= 0
        @farol_encendido = false
        @farol_alerta_agotado = true
      end
    end
  end
end

#==============================================================================
# ■ Spriteset_Map: Luz del Farol
#==============================================================================
class Spriteset_Map
  def refrescar_luces
    vigentes = []

    farol_on = $game_system && $game_system.farol_encendido?
    luz_activa = LightingConfig::LUZ_JUGADOR_ACTIVA || farol_on

    if luz_activa && $game_player
      tipo_jugador   = farol_on ? FarolConfig::TIPO_LUZ : LightingConfig::TIPO_LUZ_JUGADOR
      radio_jugador  = farol_on ? FarolConfig::RADIO_LUZ : LightingConfig::RADIO_JUGADOR
      estilo_jugador = LightingConfig::PERFIL_POR_TIPO[tipo_jugador] || :aceite

      registrar_luz(0, $game_player, radio_jugador, tipo_jugador, estilo_jugador)
      vigentes.push(0)
    end

    if $game_map && $game_map.events
      $game_map.events.each_value do |ev|
        next unless ev
        next if ev.instance_variable_get(:@erased)
        radio, tipo, estilo = ev.datos_luz_comentario
        next unless radio > 0
        registrar_luz(ev.id, ev, radio, tipo, estilo)
        vigentes.push(ev.id)
      end
    end

    @luces.keys.each do |clave|
      next if vigentes.include?(clave)
      @luces[clave].dispose
      @luces.delete(clave)
      @dark_sucia = true
    end
  end
end

#==============================================================================
# ■ Ventana de Selección de Horas de Descanso
#==============================================================================
class Window_CampamentoHoras < Window_Base
  include DarkFantasyWindow
  attr_accessor :ok_handler, :cancel_handler
  attr_reader   :horas, :item

  def initialize
    w = 340; h = 180
    x = (Graphics.width - w) / 2
    y = (Graphics.height - h) / 2
    super(x, y, w, h)
    self.z = 999
    self.visible = false
    self.active  = false
    @horas = 6
    @item  = nil
  end

  def abrir(item)
    @item  = item
    @horas = 6
    refresh
    show
    activate
  end

  def cerrar
    hide
    deactivate
  end

  def refresh
    contents.clear
    return unless @item

    consagrado = @item.note =~ /\[kit_campamento_consagrado\]/i

    contents.font.size   = 15
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(DarkFantasyTheme::COLOR_ORO)
    titulo = consagrado ? "CAMPAMENTO SAGRADO" : "ASENTAR CAMPAMENTO"
    draw_text(0, 4, contents_width, 22, titulo, 1)

    contents.fill_rect(8, 28, contents_width - 16, 1, DarkFantasyTheme::COLOR_HIERRO)

    contents.font.size   = 13
    change_color(Color.new(195, 200, 210))
    draw_text(0, 36, contents_width, 20, "Horas de Reposo:", 1)

    contents.font.size   = 22
    contents.font.bold   = true
    change_color(DarkFantasyTheme::COLOR_REMACHE)
    draw_text(0, 60, contents_width, 28, "◄   #{@horas} hs   ►", 1)

    contents.font.size   = 11
    contents.font.bold   = false
    change_color(Color.new(145, 155, 170))
    desc_efecto = consagrado ? "Restaura PV y revive caídos con sellos intactos" : "Restaura PV de los monstruos conscientes"
    draw_text(0, 96, contents_width, 18, desc_efecto, 1)

    contents.fill_rect(8, 118, contents_width - 16, 1, DarkFantasyTheme::COLOR_HIERRO)
    draw_text(0, 124, contents_width, 18, "[◄ / ►] Horas   |   [ENTER / C] Descansar", 1)
  end

  def update
    super
    return unless active && visible

    if Input.repeat?(:RIGHT)
      if @horas < 12
        @horas += 1
        Sound.play_cursor
        refresh
      end
    elsif Input.repeat?(:LEFT)
      if @horas > 1
        @horas -= 1
        Sound.play_cursor
        refresh
      end
    elsif Input.trigger?(:C)
      Sound.play_ok
      @ok_handler.call if @ok_handler
    elsif Input.trigger?(:B)
      Sound.play_cancel
      @cancel_handler.call if @cancel_handler
    end
  end
end

#==============================================================================
# ■ Integración en Scene_ItemBase (Campamento, Farol, Aceite y Campana)
#==============================================================================
class Scene_ItemBase < Scene_MenuBase
  alias obj_esp_v21_on_actor_ok on_actor_ok rescue nil
  def on_actor_ok
    if item && (item.note =~ /\[kit_campamento(?:_consagrado)?\]/i)
      abrir_campamento_selector
    elsif item && (item.note =~ /\[(?:farol|aceite_farol)\]/i)
      procesar_uso_farol_o_aceite(item)
    elsif item && (item.note =~ /\[retorno_santuario\]/i)
      procesar_retorno_santuario(item)
    else
      obj_esp_v21_on_actor_ok if respond_to?(:obj_esp_v21_on_actor_ok)
    end
  end

  alias obj_esp_v21_use_item use_item rescue nil
  def use_item
    if item && (item.note =~ /\[kit_campamento(?:_consagrado)?\]/i)
      abrir_campamento_selector
    elsif item && (item.note =~ /\[(?:farol|aceite_farol)\]/i)
      procesar_uso_farol_o_aceite(item)
    elsif item && (item.note =~ /\[retorno_santuario\]/i)
      procesar_retorno_santuario(item)
    else
      obj_esp_v21_use_item if respond_to?(:obj_esp_v21_use_item)
    end
  end

  # --- CAMPAMENTO ---
  def abrir_campamento_selector
    @campamento_window ||= Window_CampamentoHoras.new
    @campamento_window.ok_handler     = method(:on_campamento_confirmar)
    @campamento_window.cancel_handler = method(:on_campamento_cancelar)
    deactivate_current_item_window
    @campamento_window.abrir(item)
  end

  def deactivate_current_item_window
    @actor_window.deactivate if @actor_window && @actor_window.active
    @item_window.deactivate if @item_window && @item_window.active
    @lista.deactivate if defined?(@lista) && @lista && @lista.active
  end

  def on_campamento_cancelar
    @campamento_window.cerrar
    if @actor_window && @actor_window.visible
      @actor_window.activate
    elsif @item_window && @item_window.visible
      @item_window.activate
    elsif defined?(@lista) && @lista
      @lista.activate
    end
  end

  def on_campamento_confirmar
    horas = @campamento_window.horas
    it    = @campamento_window.item
    consagrado = it.note =~ /\[kit_campamento_consagrado\]/i
    @campamento_window.cerrar

    $game_party.consume_item(it)

    @bg_sprite.visible = false if @bg_sprite
    Graphics.fadeout(15)

    $game_temp.campamento_pendiente = [horas, consagrado]
    SceneManager.goto(Scene_Map)
  end

  # --- FAROL Y ACEITE ---
  def procesar_uso_farol_o_aceite(it)
    if it.note =~ /\[farol\]/i
      conmutar_farol(it)
    elsif it.note =~ /\[aceite_farol\]/i
      rellenar_con_aceite(it)
    end
  end

  def conmutar_farol(it)
    if $game_system.farol_encendido?
      $game_system.apagar_farol
      RPG::SE.new(FarolConfig::SE_APAGAR, 85, 90).play rescue nil
      $game_message.add("Has apagado el farol.")
      $game_message.add(sprintf("Combustible restante: %s.", $game_system.farol_tiempo_texto))
    else
      if $game_system.farol_minutos_restantes > 0
        $game_system.farol_encendido = true
        RPG::SE.new(FarolConfig::SE_ENCENDER, 85, 100).play rescue nil
        $game_message.add("Enciendes el farol con una chispa de pedernal.")
        $game_message.add(sprintf("Luz de aceite activa (%s de autonomía).", $game_system.farol_tiempo_texto))
      else
        Sound.play_buzzer
        $game_message.add("El farol está completamente seco. Necesitas verter Aceite de Farol.")
      end
    end
    finalizar_accion_menu
  end

  def rellenar_con_aceite(it)
    if $game_system.farol_minutos_restantes >= FarolConfig::DURACION_MINUTOS
      Sound.play_buzzer
      $game_message.add("El depósito del farol ya está lleno al máximo (12 horas).")
      finalizar_accion_menu(false)
      return
    end

    $game_party.consume_item(it)
    $game_system.recargar_farol_completo
    RPG::SE.new(FarolConfig::SE_RECARGA, 85, 100).play rescue nil

    $game_message.add("Viertes el aceite viscoso en el depósito.")
    $game_message.add("El farol ha sido recargado a su capacidad máxima (12 horas).")
    finalizar_accion_menu
  end

  # --- CAMPANA DEL PENITENTE (RETORNO A SANTUARIO) ---
  def procesar_retorno_santuario(it)
    destino = defined?(Santuario) ? Santuario.destino : nil

    if destino.nil?
      Sound.play_buzzer
      $game_message.add("Tu alma no está atada a ningún Santuario todavía.")
      finalizar_accion_menu(false)
      return
    end

    $game_party.consume_item(it)

    @bg_sprite.visible = false if @bg_sprite
    Graphics.fadeout(20)

    RPG::SE.new(ObjetosEspecialesConfig::SE_CAMPANA_RETORNO, 
                ObjetosEspecialesConfig::VOL_CAMPANA, 
                ObjetosEspecialesConfig::PITCH_CAMPANA).play rescue nil

    mapa, x, y, dir = destino
    $game_player.reserve_transfer(mapa, x, y, dir)
    SceneManager.goto(Scene_Map)

    $game_message.add("\\C[2]El tañido de la campana resuena con la ceniza sagrada.\\C[0]")
    $game_message.add("Has regresado a salvo al Santuario sin sufrir pérdidas.")
  end

  def finalizar_accion_menu(recargar_listas = true)
    if recargar_listas
      refrescar_datos(item) if respond_to?(:refrescar_datos)
      @item_window.refresh if @item_window
      @actor_window.refresh if @actor_window
    end
    if @actor_window && @actor_window.visible
      @actor_window.activate
    elsif @item_window && @item_window.visible
      @item_window.activate
    elsif defined?(@lista) && @lista
      @lista.activate
    end
  end
end

#==============================================================================
# ■ Scene_Map: Alerta de Farol y Campamento
#==============================================================================
class Scene_Map < Scene_Base
  alias obj_esp_v21_map_start start
  def start
    obj_esp_v21_map_start
    comprobar_campamento_pendiente
  end

  alias obj_esp_v21_map_update update
  def update
    obj_esp_v21_map_update
    comprobar_campamento_pendiente
    comprobar_alerta_farol_agotado
  end

  def comprobar_campamento_pendiente
    if $game_temp && $game_temp.campamento_pendiente
      datos = $game_temp.campamento_pendiente
      $game_temp.campamento_pendiente = nil
      ejecutar_descanso_campamento(datos[0], datos[1])
    end
  end

  def comprobar_alerta_farol_agotado
    return unless $game_system && $game_system.farol_alerta_agotado
    return if $game_message.busy?

    $game_system.farol_alerta_agotado = false
    item_aceite = $game_party.all_items.find { |i| i.note =~ /\[aceite_farol\]/i }

    if item_aceite && $game_party.item_number(item_aceite) > 0
      $game_message.add("\\C[2]La mecha del farol languidece: el combustible se ha agotado.\\C[0]")
      $game_message.add("¿Deseas consumir 1 Aceite de Farol para renovar la luz?")
      $game_message.choices.concat(["Sí, recargar", "No, apagar"])
      $game_message.choice_proc = Proc.new do |idx|
        if idx == 0
          $game_party.consume_item(item_aceite)
          $game_system.recargar_farol_completo
          $game_system.farol_encendido = true
          RPG::SE.new(FarolConfig::SE_ENCENDER, 85, 100).play rescue nil
          $game_message.add("Has vertido el aceite a tiempo. La luz permanece encendida (12 hs).")
        else
          $game_system.apagar_farol
          RPG::SE.new(FarolConfig::SE_APAGAR, 85, 80).play rescue nil
          $game_message.add("La llama del farol se ha extinguido.")
        end
        $game_map.refresh if $game_map
      end
    else
      $game_system.apagar_farol
      RPG::SE.new(FarolConfig::SE_APAGAR, 85, 80).play rescue nil
      $game_map.refresh if $game_map
      $game_message.add("\\C[2]El farol se ha quedado sin aceite y la llama se ha extinguido.\\C[0]")
    end
  end

  def ejecutar_descanso_campamento(horas, consagrado)
    Graphics.brightness = 0

    begin
      RPG::ME.new(ObjetosEspecialesConfig::ME_CAMPAMENTO, 
                  ObjetosEspecialesConfig::VOL_ME, 
                  ObjetosEspecialesConfig::PITCH_ME).play
    rescue
    end

    ObjetosEspecialesConfig::FRAMES_ESPERA_DESCANSO.times do
      Graphics.update
      Input.update
    end

    horas.times do
      60.times do
        $game_system.contador_tiempo = 0
        $game_system.minuto_actual += 1
        if $game_system.minuto_actual >= 60
          $game_system.minuto_actual = 0
          $game_system.hora_actual += 1
          if $game_system.hora_actual >= 24
            $game_system.hora_actual = 0
            $game_system.avanzar_dia_calendario if $game_system.respond_to?(:avanzar_dia_calendario)
          end
        end
      end
    end

    $game_system.actualizar_interruptor_noche if $game_system.respond_to?(:actualizar_interruptor_noche)
    $game_map.refresh if $game_map

    pct_cura = [horas * 0.10, 1.0].min
    $game_party.all_members.compact.each do |actor|
      next if actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?

      if actor.dead? && consagrado
        actor.revive
        actor.hp = [(actor.mhp * pct_cura).round, 1].max
      elsif actor.alive?
        cura = (actor.mhp * pct_cura).round
        actor.hp = [actor.hp + cura, actor.mhp].min
      end
    end

    Graphics.wait(15)
    Graphics.fadein(30)

    msg = consagrado ? "El fuego sagrado renueva el vigor y despierta a los caídos con sellos intactos." : "El campamento reconforta a los monstruos conscientes (+#{(pct_cura * 100).to_i}% PV)."
    $game_message.add("Has descansado #{horas} horas.")
    $game_message.add(msg)
  end
end
#==============================================================================
# ■ 34_MODULO_CANDIL_Y_SUMINISTROS (v3.1 - Placa Gótica Unificada & Letras HD)
#------------------------------------------------------------------------------
# Fecha de actualización: 01/11/2026
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9)
# Resolución: 640 x 480
#
# REGISTRO DE CAMBIOS (v3.1):
# - Rediseño Total del HUD: Placa de hierro y obsidiana unificada (cero cajones
#   desconectados) con corona de antorcha, filetes dorados y remaches.
# - Fin del aplastamiento de texto: Información dividida en 2 líneas espaciosas
#   (Estado/Porcentaje arriba, Modificadores tácticos abajo).
# - Tipografía con contorno HD (font.outline): letras ultra legibles a simple vista.
# - Rango de luz ampliado: Radiante 150 px, Tenue 110 px, Penumbra 75 px.
# - Persistencia de Antorchas de pared y consumibles [suministro] a la mano.
#==============================================================================
# ■ GUÍA DE ETIQUETAS Y COMANDOS (Eventos y Base de Datos)
#------------------------------------------------------------------------------
# 1) EN EL MAPA (Eventos en Pasillos o Salas de Mazmorra):
#
#    [cadaver] o [esqueleto]
#      Para qué sirve: Convierte el evento en un cuerpo saqueable en tiempo real.
#      Tira ruleta: 40% Vacío / 35% Suministro (Aceite/Pociones) / 25% Emboscada.
#      Ejemplo: Nombre del evento "Esqueleto [cadaver]" (Iniciador: Botón de Acción).
#
#    [antorcha_recarga]
#      Para qué sirve: Antorcha de pared que recarga +20% de combustible al candil.
#      (Persistente: no vuelve a dar fuego al cambiar de sala).
#      Ejemplo: Nombre del evento "Antorcha [light:110:fuego:llama] [antorcha_recarga]"
#
# 2) OBJETOS DE CONSUMO DE LUZ Y MAZMORRA (En Base de Datos -> Objetos -> Nota):
#
#    [suministro]
#      Para qué sirve: Marca el objeto como suministro exclusivo de catacumba.
#      (Bloqueado en el pueblo/exterior; utilizable adentro de las mazmorras).
#      Ejemplo: [suministro] en el "Extracto de Abismo".
#
#    [aceite:N]
#      Para qué sirve: Al consumirlo en la mazmorra, recarga N% de luz al candil.
#      Ejemplo: [suministro] [aceite:40] en el objeto "Aceite".
#
# 3) COMANDOS DE PRUEBA RÁPIDA (En eventos de script para testear):
#    CandilInquisidor.dar_combustible(50)  # Suma 50% de aceite
#    CandilInquisidor.fijar_luz(20)        # Deja la luz al 20% (Penumbra)
#    CandilInquisidor.fijar_luz(0)         # Apaga la luz al 0% (Oscuridad Total)
#==============================================================================

module CandilConfig
  # --- POSICIÓN VISUAL DEL HUD EN PANTALLA ---
  HUD_X              = 8      # Posición horizontal izquierda
  HUD_Y              = 6      # Posición vertical superior
  HUD_W              = 270    # Ancho de la placa gótica unificada
  HUD_H              = 56     # Alto de la placa unificada

  # --- AJUSTES DEL DESGASTE DE COMBUSTIBLE ---
  PASOS_POR_DESGASTE = 2      # Cada 2 pasos pierde 1% de luz
  COMBUSTIBLE_INICIAL= 100    # Luz al entrar a la mazmorra (100%)

  # --- RADIOS VISUALES AMPLIADOS (En píxeles) ---
  RADIO_RADIANTE     = 150    # 76% a 100% (Luz amplia y cómoda)
  RADIO_TENUE        = 110    # 26% a 75%  (Luz equilibrada)
  RADIO_PENUMBRA     = 75     #  1% a 25%  (Luz corta y tensa)
  RADIO_OSCURIDAD    = 45     #  0%        (Apagada, solo los pies)

  # --- MULTIPLICADORES DE BOTÍN SEGÚN LA LUZ ---
  BONUS_ORO_PENUMBRA    = 1.20 # +20% de oro en Penumbra
  BONUS_ORO_OSCURIDAD   = 1.50 # +50% de oro en Oscuridad Total
  MULT_SHINY_OSCURIDAD  = 4.0  # Cuadruplica chance de Shinys (1% -> 4%)

  # --- PROBABILIDADES DE LOS CADÁVERES ---
  CHANCE_CADAVER_VACIO     = 40 # 40%: Huesos vacíos
  CHANCE_CADAVER_BOTIN     = 35 # 35%: Suministros (Aceite, Pociones) o Fragmentos
  CHANCE_CADAVER_EMBOSCADA = 25 # 25%: Combate sorpresa

  RECARGA_ANTORCHA_PARED   = 20

  # IDs de consumibles para cadáveres:
  ITEM_ACEITE_ID           = 24
  CONSUMIBLES_CADAVER      = [23, 24] # 23 = Extracto de Abismo, 24 = Aceite

  # Lista de tropas para emboscadas de cadáveres (IDs 58 a 85):
  TROPAS_CADAVER = [
    58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71,
    72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85
  ]
end

#==============================================================================
# ■ CandilInquisidor (Motor de Combustible)
#==============================================================================
module CandilInquisidor
  @combustible = CandilConfig::COMBUSTIBLE_INICIAL
  @contador_pasos = 0

  def self.combustible; @combustible ||= CandilConfig::COMBUSTIBLE_INICIAL; end
  def self.combustible=(val); @combustible = [[val.to_i, 0].max, 100].min; end

  def self.reset_expedicion
    @combustible = CandilConfig::COMBUSTIBLE_INICIAL
    @contador_pasos = 0
  end

  def self.dar_combustible(cant)
    self.combustible += cant
    Sound.play_recovery rescue nil
  end

  def self.fijar_luz(val)
    self.combustible = val
  end

  def self.fase_luz
    c = combustible
    if c >= 76
      :radiante
    elsif c >= 26
      :tenue
    elsif c >= 1
      :penumbra
    else
      :oscuridad
    end
  end

  def self.radio_actual
    case fase_luz
    when :radiante  then CandilConfig::RADIO_RADIANTE
    when :tenue     then CandilConfig::RADIO_TENUE
    when :penumbra  then CandilConfig::RADIO_PENUMBRA
    else CandilConfig::RADIO_OSCURIDAD
    end
  end

  def self.avanzar_paso
    return unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
    @contador_pasos ||= 0
    @contador_pasos += 1
    if @contador_pasos >= CandilConfig::PASOS_POR_DESGASTE
      @contador_pasos = 0
      if combustible > 0
        self.combustible -= 1
        RPG::SE.new("Wind1", 60, 150).play rescue nil if combustible == 0
      end
    end
  end
end

if defined?(DungeonManager)
  class << DungeonManager
    alias candil_v31_iniciar_expedicion iniciar_expedicion rescue nil
    def iniciar_expedicion(nivel = 1)
      CandilInquisidor.reset_expedicion
      candil_v31_iniciar_expedicion(nivel) if respond_to?(:candil_v31_iniciar_expedicion)
    end
  end
end

class Game_Player < Game_Character
  alias candil_v31_increase_steps increase_steps
  def increase_steps
    candil_v31_increase_steps
    CandilInquisidor.avanzar_paso
  end
end

class Spriteset_Map
  alias candil_v31_refrescar_luces refrescar_luces
  def refrescar_luces
    candil_v31_refrescar_luces
    if defined?(DungeonManager) && DungeonManager.en_mazmorra? && $game_player
      radio = CandilInquisidor.radio_actual
      tipo_luz = (CandilInquisidor.fase_luz == :oscuridad) ? :rojo : :fuego
      estilo   = (CandilInquisidor.fase_luz == :penumbra) ? :pulso : :llama
      registrar_luz(0, $game_player, radio, tipo_luz, estilo)
    end
  end
end

class Game_BattlerBase
  alias candil_v31_suministro_usable? usable?
  def usable?(item)
    if item.is_a?(RPG::Item) && item.note =~ /\[suministro\]/i
      return false unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
    end
    candil_v31_suministro_usable?(item)
  end
end

class Game_Party < Game_Unit
  alias candil_v31_party_suministro_usable? usable?
  def usable?(item)
    if item.is_a?(RPG::Item) && item.note =~ /\[suministro\]/i
      return false unless defined?(DungeonManager) && DungeonManager.en_mazmorra?
    end
    candil_v31_party_suministro_usable?(item)
  end
end

#==============================================================================
# ■ Sprite_CandilHUD (Placa Gótica Unificada HD)
#==============================================================================
class Sprite_CandilHUD < Sprite
  def initialize(viewport = nil)
    super(viewport)
    @w = CandilConfig::HUD_W
    @h = CandilConfig::HUD_H
    self.x = CandilConfig::HUD_X
    self.y = CandilConfig::HUD_Y
    self.z = 210
    self.bitmap = Bitmap.new(@w, @h)
    @last_val = -1
    @last_phase = nil
    refrescar
  end

  def update
    super
    return unless visible
    c = CandilInquisidor.combustible
    f = CandilInquisidor.fase_luz
    if @last_val != c || @last_phase != f
      @last_val = c
      @last_phase = f
      refrescar
    end
  end

  def refrescar
    self.bitmap.clear
    return unless defined?(DungeonManager) && DungeonManager.en_mazmorra?

    c = CandilInquisidor.combustible
    fase = CandilInquisidor.fase_luz
    cx = @w / 2

    # --- 1. PLACA GÓTICA UNIFICADA DE FONDO ---
    c_base  = Color.new(10, 12, 16, 245) # Obsidiana pura sólida
    c_iron  = Color.new(45, 52, 64, 255) # Hierro exterior
    c_gold  = Color.new(185, 145, 60, 255) # Filete dorado
    c_rivet = Color.new(230, 195, 80, 255) # Remache

    # Cuerpo y marcos
    self.bitmap.fill_rect(0, 0, @w, @h, c_base)
    self.bitmap.fill_rect(0, 0, @w, 1, c_iron)
    self.bitmap.fill_rect(0, @h - 1, @w, 1, c_iron)
    self.bitmap.fill_rect(0, 0, 1, @h, c_iron)
    self.bitmap.fill_rect(@w - 1, 0, 1, @h, c_iron)

    # Filete dorado interior
    self.bitmap.fill_rect(2, 2, @w - 4, 1, c_gold)
    self.bitmap.fill_rect(2, @h - 3, @w - 4, 1, c_gold)
    self.bitmap.fill_rect(2, 2, 1, @h - 4, c_gold)
    self.bitmap.fill_rect(@w - 3, 2, 1, @h - 4, c_gold)

    # Remaches dorados en las 4 esquinas
    [[4, 4], [@w - 7, 4], [4, @h - 7], [@w - 7, @h - 7]].each do |rx, ry|
      self.bitmap.fill_rect(rx, ry, 3, 3, c_rivet)
      self.bitmap.fill_rect(rx + 1, ry + 1, 1, 1, Color.new(255, 255, 255))
    end

    # --- 2. BARRA DE COMBUSTIBLE EN EL RIEL SUPERIOR ---
    bar_w = 210
    bar_h = 7
    bx = (@w - bar_w) / 2
    by = 7

    self.bitmap.fill_rect(bx - 2, by - 1, bar_w + 4, bar_h + 2, Color.new(35, 40, 50, 255))
    self.bitmap.fill_rect(bx, by, bar_w, bar_h, Color.new(16, 20, 26, 255))

    fill_w = ((c / 100.0) * bar_w).to_i
    if fill_w > 0
      case fase
      when :radiante
        c1 = Color.new(255, 220, 65);  c2 = Color.new(185, 120, 25)
      when :tenue
        c1 = Color.new(245, 155, 35);  c2 = Color.new(160, 80, 15)
      when :penumbra
        c1 = Color.new(255, 65, 65);   c2 = Color.new(160, 20, 20)
      else
        c1 = Color.new(120, 35, 35);   c2 = Color.new(60, 15, 15)
      end
      self.bitmap.gradient_fill_rect(bx, by, fill_w, bar_h, c1, c2)
      self.bitmap.fill_rect(bx, by, fill_w, 1, Color.new(255, 255, 255, 90))
    end

    # Cuadrantes
    [0.25, 0.50, 0.75].each do |pct|
      div_x = bx + (bar_w * pct).to_i
      self.bitmap.fill_rect(div_x - 1, by - 1, 2, bar_h + 2, Color.new(8, 10, 14, 255))
      self.bitmap.fill_rect(div_x, by, 1, bar_h, Color.new(190, 150, 65, 220))
    end

    # Corona central con llama
    c_corona = (fase == :oscuridad) ? Color.new(70, 75, 85) : Color.new(215, 175, 70)
    self.bitmap.fill_rect(cx - 8, by - 4, 16, 15, Color.new(10, 12, 16, 255))
    self.bitmap.fill_rect(cx - 8, by - 4, 16, 1, c_corona)
    self.bitmap.fill_rect(cx - 8, by + 10, 16, 1, c_corona)
    self.bitmap.fill_rect(cx - 8, by - 4, 1, 15, c_corona)
    self.bitmap.fill_rect(cx + 7, by - 4, 1, 15, c_corona)

    self.bitmap.font.size = 12
    self.bitmap.font.bold = true
    if fase == :oscuridad
      self.bitmap.font.color = Color.new(190, 70, 70)
      self.bitmap.draw_text(cx - 7, by - 5, 14, 16, "☠", 1)
    else
      self.bitmap.font.color = (fase == :penumbra) ? Color.new(255, 90, 90) : Color.new(255, 230, 80)
      self.bitmap.draw_text(cx - 7, by - 5, 14, 16, "🔥", 1)
    end

    # Divisor horizontal interior
    self.bitmap.fill_rect(12, by + 12, @w - 24, 1, Color.new(65, 55, 40, 200))

    # --- 3. TEXTOS NÍFIDOS EN 2 LÍNEAS (CERO APLASTAMIENTO) ---
    self.bitmap.font.outline   = true
    self.bitmap.font.out_color = Color.new(0, 0, 0, 255)
    self.bitmap.font.shadow    = false

    # LÍNEA 1: ESTADO Y PORCENTAJE (13pt, Grande y Nítido)
    self.bitmap.font.size = 13
    self.bitmap.font.bold = true

    case fase
    when :radiante
      self.bitmap.font.color = Color.new(255, 230, 120)
      titulo = sprintf("★ LUZ RADIANTE (%d%%)", c)
    when :tenue
      self.bitmap.font.color = Color.new(255, 185, 80)
      titulo = sprintf("▲ LUZ TENUE (%d%%)", c)
    when :penumbra
      self.bitmap.font.color = Color.new(255, 95, 95)
      titulo = sprintf("⚠️ PENUMBRA (%d%%)", c)
    else
      self.bitmap.font.color = Color.new(230, 65, 65)
      titulo = "☠ OSCURIDAD TOTAL (0%)"
    end
    self.bitmap.draw_text(0, by + 13, @w, 18, titulo, 1)

    # LÍNEA 2: MODIFICADORES TÁCTICOS (11pt, Espacioso)
    self.bitmap.font.size = 11
    self.bitmap.font.bold = false

    case fase
    when :radiante
      self.bitmap.font.color = Color.new(200, 220, 235)
      subtexto = "+10% Precisión   •   Sin Emboscadas"
    when :tenue
      self.bitmap.font.color = Color.new(185, 195, 210)
      subtexto = "Visibilidad Estable   •   Sin Penalizadores"
    when :penumbra
      self.bitmap.font.color = Color.new(255, 180, 180)
      subtexto = "+20% Botín   •   -10% Evasión   •   +5% Crítico Rival"
    else
      self.bitmap.font.color = Color.new(240, 140, 140)
      subtexto = "+50% Botín   •   Shinys x4   •   ¡Riesgo de Emboscada!"
    end
    self.bitmap.draw_text(0, by + 28, @w, 16, subtexto, 1)
  end
end

class Scene_Map < Scene_Base
  alias candil_v31_create_all_windows create_all_windows
  def create_all_windows
    candil_v31_create_all_windows
    create_candil_hud
  end

  def create_candil_hud
    @candil_hud = Sprite_CandilHUD.new(@viewport1)
    @candil_hud.visible = defined?(DungeonManager) && DungeonManager.en_mazmorra?
  end

  alias candil_v31_update update
  def update
    candil_v31_update
    if @candil_hud
      en_m = defined?(DungeonManager) && DungeonManager.en_mazmorra?
      @candil_hud.visible = en_m
      @candil_hud.update if en_m
    end
  end

  alias candil_v31_terminate terminate
  def terminate
    if @candil_hud
      @candil_hud.bitmap.dispose if @candil_hud.bitmap
      @candil_hud.dispose
      @candil_hud = nil
    end
    candil_v31_terminate
  end
end

#==============================================================================
# ■ Bonificaciones Tácticas de Combate & Botín según la Luz
#==============================================================================
class Game_BattlerBase
  alias candil_v31_xparam xparam
  def xparam(xparam_id)
    val = candil_v31_xparam(xparam_id)
    if defined?(DungeonManager) && DungeonManager.en_mazmorra?
      fase = CandilInquisidor.fase_luz
      if is_a?(Game_Actor)
        val += 0.10 if xparam_id == 0 && fase == :radiante
        val -= 0.10 if xparam_id == 1 && fase == :penumbra
      elsif is_a?(Game_Enemy)
        val += 0.05 if xparam_id == 2 && fase == :penumbra
      end
    end
    val
  end
end

module DungeonManager
  class << self
    alias candil_v31_agregar_oro_bolsa agregar_oro_bolsa
    def agregar_oro_bolsa(cant)
      mult = case CandilInquisidor.fase_luz
             when :penumbra  then CandilConfig::BONUS_ORO_PENUMBRA
             when :oscuridad then CandilConfig::BONUS_ORO_OSCURIDAD
             else 1.0 end
      candil_v31_agregar_oro_bolsa((cant * mult).round)
    end
  end
end

class Game_Actor < Game_Battler
  alias candil_v31_roll_nature roll_nature
  def roll_nature
    res = candil_v31_roll_nature
    if defined?(DungeonManager) && DungeonManager.en_mazmorra? && CandilInquisidor.fase_luz == :oscuridad
      res[:rare] = (rand * 100) < (NaturalezaConfig::RARO_CHANCE * CandilConfig::MULT_SHINY_OSCURIDAD)
    end
    res
  end
end

#==============================================================================
# ■ Consumo de Frascos de Aceite en Mazmorra
#==============================================================================
class Game_BattlerBase
  alias candil_v31_item_apply item_apply rescue nil
  def item_apply(user, item)
    candil_v31_item_apply(user, item) if respond_to?(:candil_v31_item_apply)
    if item.is_a?(RPG::Item) && item.note =~ /\[aceite:\s*(\d+)\]/i
      cant = $1.to_i
      CandilInquisidor.dar_combustible(cant)
      $game_message.add("¡Viertes el aceite en el candil! (+#{cant}% Combustible de Luz)")
    end
  end
end

#==============================================================================
# ■ Interacción con Cadáveres y Antorchas (Persistentes)
#==============================================================================
class Game_Event < Game_Character
  alias candil_v31_event_start start
  def start
    if procesar_interaccion_candil_y_suministros
      return
    end
    candil_v31_event_start
  end

  def procesar_interaccion_candil_y_suministros
    info = dungeon_event_text
    return false if info.empty?

    # 1. ANTORCHA DE PARED INTERACTIVA PERSISTENTE
    if info =~ /\[antorcha_recarga\]/i
      clave = DungeonManager.clave_antorcha_actual(self.id)
      if DungeonManager.antorcha_usada?(clave)
        $game_message.add("Las brasas de esta antorcha apenas humean. No queda fuego para tu candil.")
        return true
      end
      DungeonManager.marcar_antorcha_usada(clave)
      CandilInquisidor.dar_combustible(CandilConfig::RECARGA_ANTORCHA_PARED)
      $game_message.add("Acercas tu candil al fuego del muro.")
      $game_message.add("Recuperas +#{CandilConfig::RECARGA_ANTORCHA_PARED}% de combustible de luz.")
      return true
    end

    # 2. CADÁVER DE INQUISIDOR SAQUEABLE
    if info =~ /\[(?:cadaver|esqueleto)\]/i
      clave = DungeonManager.clave_antorcha_actual(self.id)
      if DungeonManager.antorcha_usada?(clave)
        $game_message.add("Solo quedan huesos calcinados y polvo. El cuerpo ya ha sido despojado.")
        return true
      end
      DungeonManager.marcar_antorcha_usada(clave)
      procesar_ruleta_cadaver
      return true
    end

    false
  end

  def procesar_ruleta_cadaver
    tirada = rand(100) + 1
    p_vacio = CandilConfig::CHANCE_CADAVER_VACIO
    p_botin = p_vacio + CandilConfig::CHANCE_CADAVER_BOTIN

    if tirada <= p_vacio
      Sound.play_buzzer rescue nil
      $game_message.add("Rebuscas entre las vestiduras del caído...")
      $game_message.add("No queda nada útil; el Cadalso ya devoró sus pertenencias.")

    elsif tirada <= p_botin
      Sound.play_shop rescue nil
      $game_message.add("¡Encuentras provisiones intactas en el morral del caído!")

      sub_t = rand(3)
      case sub_t
      when 0
        item_aceite = $data_items[CandilConfig::ITEM_ACEITE_ID]
        if item_aceite
          $game_party.gain_item(item_aceite, 1)
          $game_message.add("Encuentras un [#{item_aceite.name}] en el morral.")
          $game_message.add("(Puedes usarlo desde tu menú de Objetos para recargar luz).")
        else
          CandilInquisidor.dar_combustible(40)
          $game_message.add("Encuentras un Frasco de Brea y recargas tu candil (+40% Luz).")
        end

      when 1
        id_item = CandilConfig::CONSUMIBLES_CADAVER.sample
        item = $data_items[id_item] if id_item
        if item
          $game_party.gain_item(item, 1)
          $game_message.add("Recoges un suministro del caído: [#{item.name}].")
          $game_message.add("(Listo para usarse desde tu inventario).")
        else
          CandilInquisidor.dar_combustible(30)
          $game_message.add("Encuentras aceite y recargas tu candil (+30% Luz).")
        end

      when 2
        oro = 150 + rand(151)
        frags = 1 + rand(3)
        DungeonManager.agregar_oro_bolsa(oro)
        DungeonManager.agregar_fragmentos_bolsa(frags)
        $game_message.add("Recuperas #{oro}$ y #{frags} Fragmentos del Vacío (Guardados en la Bolsa).")
      end

    else
      Sound.play_actor_damage rescue nil
      $game_message.add("¡Al remover el cráneo, una abominación surge de las costillas!")
      tropas = CandilConfig::TROPAS_CADAVER
      tropa_id = tropas.empty? ? 1 : tropas.sample
      BattleManager.setup(tropa_id, true, false)
      SceneManager.call(Scene_Battle)
    end
  end
end
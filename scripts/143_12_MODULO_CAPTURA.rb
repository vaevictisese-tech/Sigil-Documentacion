#==============================================================================
# ■ MODULO_CAPTURA (v2.4 - Texto de lanzamiento de Sigil; el ritual visual está en el módulo 27)
#------------------------------------------------------------------------------
# Script INDEPENDIENTE. Reemplaza el "50% fijo" por la fórmula estilo Pokémon,
# agrega el ritual visual Dark Fantasy, suprime la sacudida del medallón
# aliado y personaliza el mensaje de lanzamiento en primera persona.
#
# ORDEN EN EL EDITOR: Después de 08 DESPERTAR, 09 SISTEMA_PC y módulos de UI.
#==============================================================================
#==============================================================================
# ETIQUETAS QUE USA (casilla NOTAS de la base de datos)
#   ENEMIGOS
#     [captura:N]          tasa de captura de 0 a 255 (0 = no se puede capturar).
#                          Sin etiqueta: DEFAULT_CAPTURA
#   OBJETOS
#     [capsula]            el objeto es una cápsula (multiplicador x1)
#     [capsula:x]          multiplicador de captura, por ejemplo [capsula:1.5]
#   ESTADOS
#     [captura_bonus:x]    multiplicador de captura mientras el rival tiene el estado
#                          (también se pueden poner en ESTADOS_BONUS, más abajo)
# La animación y el sonido de la captura están en el módulo 27.


module CapturaConfig
  #--------------------------------------------------------------------------
  # AJUSTES GENERALES
  #--------------------------------------------------------------------------
  DEFAULT_CAPTURA = 120      # Tasa base de captura (0 a 255) si no tiene etiqueta

  ESTADOS_BONUS = {}         # ID de estado => Multiplicador (Ej: 4 => 2.0)

  VARIABLE_CHANCE    = 0     # Variable del juego para guardar la % (0 = desactivado)
  VARIABLE_SACUDIDAS = 0     # Variable para guardar sacudidas superadas (0 a 4)

  #--------------------------------------------------------------------------
  # TEXTOS DE BATALLA (Dark Fantasy)
  #--------------------------------------------------------------------------
  # Texto al lanzar la cápsula (el primer %s es el rival, el segundo la cápsula)
  TEXTO_LANZAR_CAPSULA = "¡Estampas un Sigil sobre %s con %s!"

  # Mensajes de fracaso según las sacudidas que resistió el alma (0, 1, 2, 3)
  MENSAJES_FALLO = [
    "¡El espíritu repelió el confinamiento al instante!",
    "¡El monstruo quebró las ataduras arcanas!",
    "¡Las runas cedieron ante la furia del monstruo!",
    "¡Por un suspiro! ¡El alma logró zafarse del receptáculo!"
  ]
  MENSAJE_IMPOSIBLE = "¡La presencia de esta criatura es inmune al confinamiento!"

  # Aviso opcional cuando el monstruo va a la PC por tener el equipo lleno
  AVISAR_ENVIO_PC      = true
  MENSAJE_EQUIPO_LLENO = "¡El equipo de combate está lleno!"
  MENSAJE_ENVIADO_PC   = "¡El monstruo fue transferido a la Caja del Almacén!"

  #--------------------------------------------------------------------------
  # EFECTOS VISUALES Y SONOROS (Dark Fantasy)
  #--------------------------------------------------------------------------
  HABILITAR_ANIMACION = true   # Activa la animación del ritual en combate

  SE_INICIO_SELLO   = RPG::SE.new("Darkness1", 80, 90)
  SE_PULSO_FORCEJEO = RPG::SE.new("Magic2", 85, 75)
  SE_QUIEBRO_FALLO  = RPG::SE.new("Collapse1", 90, 130)
  SE_SELLADO_EXITO  = RPG::SE.new("Saint1", 90, 85)

  COLOR_RUNA_EXTERIOR = Color.new(160,  80, 220, 240)
  COLOR_RUNA_INTERIOR = Color.new(212, 175,  55, 230)
end

#==============================================================================
# ■ CapturaVisual: Renderizado Procedural y Animación de Batalla
#==============================================================================
module CapturaVisual
  def self.ejecutar(enemigo, sacudidas_exitosas, capturado)
    return unless SceneManager.scene_is?(Scene_Battle)
    scene = SceneManager.scene
    return unless scene.respond_to?(:spriteset_capture_target)

    target_sprite = scene.spriteset_capture_target(enemigo)
    return unless target_sprite

    seal_sprite = Sprite.new
    seal_sprite.bitmap = generar_circulo_runico(160)
    seal_sprite.ox = 80
    seal_sprite.oy = 80
    seal_sprite.x = target_sprite.x
    seal_sprite.y = target_sprite.y - (target_sprite.bitmap ? target_sprite.bitmap.height / 2 : 40)
    seal_sprite.z = target_sprite.z + 10
    seal_sprite.zoom_x = 2.0
    seal_sprite.zoom_y = 2.0
    seal_sprite.opacity = 0

    CapturaConfig::SE_INICIO_SELLO.play rescue nil

    # Fase 1: Descenso y fijación del sello
    20.times do
      seal_sprite.zoom_x = [seal_sprite.zoom_x - 0.05, 1.0].max
      seal_sprite.zoom_y = seal_sprite.zoom_x
      seal_sprite.angle += 6
      seal_sprite.opacity = [seal_sprite.opacity + 15, 255].min
      target_sprite.color.set(130, 40, 180, seal_sprite.opacity / 2)
      Graphics.update
      scene.update_basic
    end

    # Fase 2: Forcejeo del espíritu
    total_intentos = capturado ? 4 : [sacudidas_exitosas + 1, 4].min
    total_intentos.times do |i|
      es_el_fallo = (!capturado && i == sacudidas_exitosas)
      CapturaConfig::SE_PULSO_FORCEJEO.play rescue nil

      16.times do |f|
        seal_sprite.angle += (es_el_fallo ? 12 : 4)
        vibracion = ((f % 2 == 0 ? 1 : -1) * (es_el_fallo ? 7 : 4))
        target_sprite.ox += vibracion
        
        if es_el_fallo
          target_sprite.color.set(240, 50, 50, 180)
        else
          target_sprite.color.set(170, 70, 240, 150)
        end

        Graphics.update
        scene.update_basic
      end
      target_sprite.ox = (target_sprite.bitmap ? target_sprite.bitmap.width / 2 : 0)

      12.times do
        seal_sprite.angle += 2
        Graphics.update
        scene.update_basic
      end

      break if es_el_fallo
    end

    # Fase 3: Conclusión
    if capturado
      CapturaConfig::SE_SELLADO_EXITO.play rescue nil
      30.times do
        target_sprite.zoom_x = [target_sprite.zoom_x - 0.035, 0.0].max
        target_sprite.zoom_y = target_sprite.zoom_x
        target_sprite.opacity = [target_sprite.opacity - 10, 0].max
        seal_sprite.angle += 8
        seal_sprite.color.set(255, 220, 80, 180)
        Graphics.update
        scene.update_basic
      end
      15.times do
        seal_sprite.opacity -= 18
        seal_sprite.zoom_x += 0.05
        seal_sprite.zoom_y += 0.05
        Graphics.update
        scene.update_basic
      end
      
      # Ocultamos el sprite visualmente sin modificar el estado lógico del enemigo
      target_sprite.opacity = 0
      target_sprite.visible = false
    else
      CapturaConfig::SE_QUIEBRO_FALLO.play rescue nil
      seal_sprite.color.set(255, 80, 80, 240)
      20.times do
        seal_sprite.zoom_x += 0.08
        seal_sprite.zoom_y += 0.08
        seal_sprite.opacity = [seal_sprite.opacity - 15, 0].max
        target_sprite.color.set(0, 0, 0, 0)
        Graphics.update
        scene.update_basic
      end
      target_sprite.color.set(0, 0, 0, 0)
      target_sprite.zoom_x = 1.0
      target_sprite.zoom_y = 1.0
    end

    seal_sprite.bitmap.dispose if seal_sprite.bitmap
    seal_sprite.dispose
  end

  def self.generar_circulo_runico(size)
    bmp = Bitmap.new(size, size)
    cx = size / 2
    cy = size / 2
    r_ext = (size / 2) - 4
    r_int = r_ext - 14

    c_ext = CapturaConfig::COLOR_RUNA_EXTERIOR
    c_int = CapturaConfig::COLOR_RUNA_INTERIOR

    dibujar_circulo(bmp, cx, cy, r_ext, c_ext)
    dibujar_circulo(bmp, cx, cy, r_ext - 2, c_ext)
    dibujar_circulo(bmp, cx, cy, r_int, c_int)

    8.times do |i|
      ang = i * (Math::PI / 4.0)
      x1 = (cx + Math.cos(ang) * (r_int - 8)).to_i
      y1 = (cy + Math.sin(ang) * (r_int - 8)).to_i
      x2 = (cx + Math.cos(ang) * (r_ext - 2)).to_i
      y2 = (cy + Math.sin(ang) * (r_ext - 2)).to_i
      bmp.fill_rect(x1, y1, 2, 2, c_int)
      bmp.fill_rect(x2, y2, 3, 3, c_ext)
    end

    dibujar_circulo(bmp, cx, cy, 18, c_int)
    bmp.fill_rect(cx - 3, cy - 3, 6, 6, c_ext)
    bmp
  end

  def self.dibujar_circulo(bmp, cx, cy, radio, color)
    (0...360).step(2) do |deg|
      rad = deg * Math::PI / 180.0
      px = (cx + Math.cos(rad) * radio).to_i
      py = (cy + Math.sin(rad) * radio).to_i
      bmp.fill_rect(px, py, 1, 1, color)
    end
  end
end

class Spriteset_Battle
  def battler_sprite_of(battler)
    @enemy_sprites.find { |s| s.instance_variable_get(:@battler) == battler }
  end
end

class Scene_Battle < Scene_Base
  def spriteset_capture_target(battler)
    return nil unless @spriteset
    @spriteset.battler_sprite_of(battler)
  end
end

#==============================================================================
# ■ Captura: Lógica y Probabilidades
#==============================================================================
module Captura
  @ultimo = nil

  def self.ultimo
    @ultimo
  end

  def self.objetivo
    $game_troop.members.find { |e| e.alive? }
  end

  def self.capsula?(item)
    return false unless item.is_a?(RPG::Item)
    item.note.to_s =~ /\[capsula/i
  end

  def self.tasa_base(enemigo)
    nota = enemigo.enemy ? enemigo.enemy.note : ""
    v = Etiquetas.leer_int(nota, "captura")
    v.nil? ? CapturaConfig::DEFAULT_CAPTURA : v
  end

  def self.mult_capsula(mult = nil)
    return mult.to_f if mult
    item = nil
    if $game_party.respond_to?(:last_item) && $game_party.last_item
      item = $game_party.last_item.object
    end
    return 1.0 unless item
    t = Etiquetas.leer(item.note, "capsula", '(\d+(?:[.,]\d+)?)')
    t ? t.tr(",", ".").to_f : 1.0
  end

  def self.bonus_estado(enemigo)
    mejor = 1.0
    enemigo.states.each do |st|
      m = CapturaConfig::ESTADOS_BONUS[st.id]
      t = Etiquetas.leer(st.note, "captura_bonus", '(\d+(?:[.,]\d+)?)')
      m = t.tr(",", ".").to_f if t
      mejor = m if m && m > mejor
    end
    mejor
  end

  def self.valor_a(enemigo, mult = nil)
    tasa = tasa_base(enemigo)
    return 0.0 if tasa <= 0
    pv_max = [enemigo.mhp, 1].max
    pv     = [enemigo.hp, 1].max
    a = ((3.0 * pv_max - 2.0 * pv) * tasa * mult_capsula(mult)) / (3.0 * pv_max)
    a *= bonus_estado(enemigo)
    a = 255.0 if a > 255.0
    a
  end

  def self.prob_sacudida(a)
    return 1.0 if a >= 255.0
    return 0.0 if a <= 0.0
    b = 1048560.0 / Math.sqrt(Math.sqrt(16711680.0 / a))
    p = b / 65536.0
    p > 1.0 ? 1.0 : p
  end

  def self.chance(enemigo = nil, mult = nil)
    enemigo ||= objetivo
    return 0.0 unless enemigo
    prob_sacudida(valor_a(enemigo, mult)) ** 4
  end

  def self.intentar(mult = nil)
    enemigo = objetivo
    @ultimo = { :exito => false, :sacudidas => 0, :chance => 0.0,
                :a => 0.0, :imposible => false }
    return false unless enemigo

    if tasa_base(enemigo) <= 0
      @ultimo[:imposible] = true
      return false
    end

    a = valor_a(enemigo, mult)
    p = prob_sacudida(a)
    sacudidas = 0
    if a >= 255.0
      sacudidas = 4
    elsif a > 0.0
      4.times do
        break unless rand < p
        sacudidas += 1
      end
    end

    exito = (sacudidas >= 4)
    @ultimo[:exito]     = exito
    @ultimo[:sacudidas] = sacudidas
    @ultimo[:a]         = a
    @ultimo[:chance]    = p ** 4

    vc = CapturaConfig::VARIABLE_CHANCE
    vs = CapturaConfig::VARIABLE_SACUDIDAS
    $game_variables[vc] = (@ultimo[:chance] * 100).round if vc > 0
    $game_variables[vs] = sacudidas if vs > 0

    if CapturaConfig::HABILITAR_ANIMACION
      CapturaVisual.ejecutar(enemigo, sacudidas, exito)
    end

    exito
  end

  def self.mensaje_fallo
    return CapturaConfig::MENSAJE_IMPOSIBLE if @ultimo && @ultimo[:imposible]
    sac = @ultimo ? @ultimo[:sacudidas] : 0
    sac = 3 if sac > 3
    CapturaConfig::MENSAJES_FALLO[sac] || CapturaConfig::MENSAJES_FALLO[0]
  end

  def self.informe(mult = nil)
    enemigo = objetivo
    return "No hay un rival vivo." unless enemigo
    tasa = tasa_base(enemigo)
    return "#{enemigo.name}: tasa 0, no se puede capturar." if tasa <= 0
    pct = (chance(enemigo, mult) * 100).round(1)
    "#{enemigo.name}: tasa #{tasa}, vida #{enemigo.hp}/#{enemigo.mhp}, " +
    "cápsula x#{mult_capsula(mult)}, estado x#{bonus_estado(enemigo)} = #{pct}%"
  end
end

#==============================================================================
# ■ Anula la sacudida y parpadeo del aliado al usar una Cápsula
#==============================================================================
class Scene_Battle < Scene_Base
  alias df_captura_execute_action execute_action
  def execute_action
    action = @subject ? @subject.current_action : nil
    item = action ? action.item : nil
    if item && Captura.capsula?(item)
      # Al usar una cápsula no se activa :whiten ni la sacudida en el medallón
      use_item
      @log_window.pace(BattlePacing::PAUSE_AFTER_ACTION) if defined?(BattlePacing) && @log_window.respond_to?(:pace)
      return
    end
    df_captura_execute_action
  end
end

#==============================================================================
# ■ Mensaje en Primera Persona en el Registro de Combate
#==============================================================================
class Window_BattleLog < Window_Selectable
  alias df_captura_display_use_item display_use_item
  def display_use_item(subject, item)
    if Captura.capsula?(item)
      rival = Captura.objetivo ? Captura.objetivo.name : "al rival"
      texto = sprintf(CapturaConfig::TEXTO_LANZAR_CAPSULA, rival, item.name)
      add_text(texto)
      pace(BattlePacing::PAUSE_AFTER_SKILL) if respond_to?(:pace) && defined?(BattlePacing)
      return
    end
    df_captura_display_use_item(subject, item)
  end
end

#==============================================================================
# ■ Notificación limpia al enviar a la PC (Sin alterar la lógica del Core)
#==============================================================================
if defined?(MonsterCloner)
  module MonsterCloner
    class << self
      alias df_captura_aviso_capturar capturar rescue nil
      def capturar(*args)
        res = df_captura_aviso_capturar(*args)
        if res == 0 && CapturaConfig::AVISAR_ENVIO_PC
          $game_message.add(CapturaConfig::MENSAJE_EQUIPO_LLENO)
          $game_message.add(CapturaConfig::MENSAJE_ENVIADO_PC)
        end
        res
      end
    end
  end
end
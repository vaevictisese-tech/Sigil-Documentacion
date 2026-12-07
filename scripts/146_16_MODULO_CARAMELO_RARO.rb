# VERSIÓN 2.4 | 2026-11-25 | Integración con LevelCap (Techo de Nivel de Variable 20)
#==============================================================================
# ■ 16_MODULO_CARAMELO_RARO
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# REGISTRO DE CAMBIOS:
# - v2.3: Blindaje Anti-Duplicado y suma de Puntos de Sendero.
# - v2.4: Integración con LevelCap (33_MODULO_EXP_TACTICA):
#         * Los caramelos y ungüentos respetan el Level Cap actual (Variable 20).
#         * El selector de cantidad limita el máximo al techo permitido.
#         * Si el monstruo ya está en el Level Cap, prohíbe el uso con Buzzer.
#==============================================================================
# ■ GUÍA DE ETIQUETAS (Casilla NOTAS de Objetos en BD)
#------------------------------------------------------------------------------
#   [caramelo_raro]      -> Sube 1 nivel al consumidor (abre selector de cantidad).
#   [caramelo_raro:N]    -> Sube N niveles por cada unidad consumida.
#==============================================================================

module CarameloRaro
  MOSTRAR_SUBIDA = false

  TXT_CANTIDAD = "Cantidad"
  TXT_NIVEL    = "Nv"
  TXT_AYUDA    = "Izq/Der: 1   Arriba/Abajo: 10"

  REGEX = /\[caramelo_raro(?::(\d+))?\]/i

  def self.niveles_por_unidad(item)
    return 0 unless item.is_a?(RPG::Item)
    return 0 unless item.note =~ REGEX
    [($1 ? $1.to_i : 1), 1].max
  end

  def self.es_caramelo?(item)
    niveles_por_unidad(item) > 0
  end

  # Consulta el tope real respetando el Level Cap del juego
  def self.tope_nivel(actor)
    return 99 unless actor
    if defined?(LevelCap) && LevelCap.respond_to?(:actual)
      [actor.max_level, LevelCap.actual].min
    else
      actor.max_level
    end
  end
end

#==============================================================================
# ■ Window_CarameloCantidad
#==============================================================================
class Window_CarameloCantidad < Window_Base
  attr_accessor :ok_handler, :cancel_handler
  attr_reader   :cantidad, :actor, :item, :por_unidad

  def initialize
    super(0, 0, 400, fitting_height(4))
    self.x = (Graphics.width  - width)  / 2
    self.y = (Graphics.height - height) / 2
    self.z = 400
    self.visible = false
    self.active  = false
    @cantidad = 1
    @maximo   = 1
    @por_unidad = 1
    @ignorar  = false
  end

  def abrir(actor, item, por_unidad, maximo)
    @actor      = actor
    @item       = item
    @por_unidad = por_unidad
    @maximo     = maximo
    @cantidad   = 1
    @ignorar    = true
    refresh
    show
    activate
  end

  def cerrar
    hide
    deactivate
  end

  def nivel_resultante
    tope = CarameloRaro.tope_nivel(@actor)
    [@actor.level + @cantidad * @por_unidad, tope].min
  end

  def update
    super
    return unless active && visible
    if @ignorar
      @ignorar = false
      return
    end
    cambio = 0
    cambio += 1  if Input.repeat?(:RIGHT)
    cambio -= 1  if Input.repeat?(:LEFT)
    cambio += 10 if Input.repeat?(:UP)
    cambio -= 10 if Input.repeat?(:DOWN)
    if cambio != 0
      nuevo = [[@cantidad + cambio, 1].max, @maximo].min
      if nuevo != @cantidad
        @cantidad = nuevo
        Sound.play_cursor
        refresh
      end
    end
    if Input.trigger?(:C)
      Sound.play_ok
      @ok_handler.call if @ok_handler
    elsif Input.trigger?(:B)
      Sound.play_cancel
      @cancel_handler.call if @cancel_handler
    end
  end
end

#==============================================================================
# ■ Window_LevelUpStats
#==============================================================================
class Window_LevelUpStats < Window_Base
  include DarkFantasyWindow if defined?(DarkFantasyWindow)

  attr_accessor :ok_handler

  def initialize
    super(0, 0, 320, 280)
    self.x = (Graphics.width - width) / 2
    self.y = (Graphics.height - height) / 2
    self.z = 999
    self.visible = false
    self.active  = false
    @espera_input = 0
    @delta_pts    = 0
  end

  def abrir(actor, old_lvl, new_lvl, old_stats, new_stats, delta_pts = 0)
    @actor        = actor
    @old_lvl      = old_lvl
    @new_lvl      = new_lvl
    @old_stats    = old_stats
    @new_stats    = new_stats
    @delta_pts    = delta_pts
    @espera_input = 15
    refresh
    Sound.play_recovery rescue nil
    show
    activate
  end

  def cerrar
    hide
    deactivate
  end

  def refresh
    contents.clear
    return unless @actor

    draw_cameo_portrait(@actor, 6, 6)

    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(normal_color)
    draw_text(60, 6, contents_width - 64, 20, @actor.name)

    contents.font.size = 14
    change_color(Color.new(225, 195, 115))
    draw_text(60, 28, contents_width - 64, 20, "Nv. #{@old_lvl} ──► Nv. #{@new_lvl}")

    contents.fill_rect(4, 54, contents_width - 8, 1, Color.new(70, 82, 98, 200))

    stats = [
      [0, "Salud (PV)"],
      [2, "Ataque"],
      [3, "Defensa"],
      [4, "Atq. Mág."],
      [5, "Def. Mág."],
      [6, "Velocidad"],
      [7, "Suerte"]
    ]

    stats.each_with_index do |data, i|
      param_id, label = data
      y_pos = 58 + (i * 21)

      val_act = @new_stats[param_id] || @actor.param(param_id)
      val_ant = @old_stats[param_id] || val_act
      diff    = val_act - val_ant

      contents.font.size   = 13
      contents.font.bold   = true
      contents.font.shadow = true
      change_color(system_color)
      draw_text(8, y_pos, 95, 20, label)

      change_color(normal_color)
      contents.font.size = 14
      draw_text(130, y_pos, 50, 20, val_act.to_s, 2)

      if diff > 0
        contents.font.bold = true
        col_gain = (param_id == 0) ? Color.new(120, 240, 140) : Color.new(255, 215, 80)
        change_color(col_gain)
        draw_text(contents_width - 65, y_pos, 55, 20, "+#{diff}", 2)
      end
    end

    contents.fill_rect(4, contents_height - 38, contents_width - 8, 1, Color.new(70, 82, 98, 200))

    if @delta_pts > 0
      contents.font.size   = 12
      contents.font.bold   = true
      change_color(Color.new(205, 125, 255))
      t_pts = @delta_pts == 1 ? "+1 Punto de Sendero" : "+#{@delta_pts} Puntos de Sendero"
      draw_text(4, contents_height - 36, contents_width - 8, 16, "★ #{t_pts}", 1)
    end

    contents.font.size = 11
    contents.font.bold = false
    change_color(Color.new(180, 185, 195))
    draw_text(0, contents_height - 18, contents_width, 16, "[ENTER / C / ESPACIO] Continuar", 1)
  end

  def draw_cameo_portrait(actor, mx, my)
    mw = 46
    mh = 46
    border_color = (actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?) ? Color.new(220, 50, 50) : Color.new(212, 175, 55)

    contents.fill_rect(mx - 2, my - 2, mw + 4, mh + 4, Color.new(7, 9, 12))
    contents.fill_rect(mx - 1, my - 1, mw + 2, mh + 2, border_color)
    contents.fill_rect(mx, my, mw, mh, Color.new(18, 22, 28))

    begin
      face = Cache.face(actor.face_name)
      src_rect  = Rect.new((actor.face_index % 4) * 96, (actor.face_index / 4) * 96, 96, 96)
      dest_rect = Rect.new(mx, my, mw, mh)
      contents.stretch_blt(dest_rect, face, src_rect)
    rescue
    end

    rivet = border_color
    contents.fill_rect(mx, my, 4, 1, rivet); contents.fill_rect(mx, my + 1, 1, 3, rivet)
    contents.fill_rect(mx + mw - 4, my, 4, 1, rivet); contents.fill_rect(mx + mw - 1, my + 1, 1, 3, rivet)
    contents.fill_rect(mx, my + mh - 1, 4, 1, rivet); contents.fill_rect(mx, my + mh - 4, 1, 3, rivet)
    contents.fill_rect(mx + mw - 4, my + mh - 1, 4, 1, rivet); contents.fill_rect(mx + mw - 1, my + mh - 4, 1, 3, rivet)
  end

  def update
    super
    return unless visible && active
    if @espera_input > 0
      @espera_input -= 1
      return
    end

    if Input.trigger?(:C) || Input.trigger?(:B) || Input.trigger?(:A)
      Sound.play_ok
      @ok_handler.call if @ok_handler
    end
  end
end

#==============================================================================
# ■ Conexión con Scene_ItemBase (Con Respeto Estricto al LevelCap)
#==============================================================================
class Scene_ItemBase
  alias caramelo_on_actor_ok on_actor_ok
  def on_actor_ok
    if CarameloRaro.es_caramelo?(item)
      caramelo_abrir
    else
      caramelo_on_actor_ok
    end
  end

  def caramelo_abrir
    actor = $game_party.members[@actor_window.index]
    if actor.nil?
      Sound.play_buzzer
      return
    end
    por   = CarameloRaro.niveles_por_unidad(item)
    tope  = CarameloRaro.tope_nivel(actor)
    falta = tope - actor.level
    if falta <= 0
      Sound.play_buzzer
      return
    end
    maximo = [$game_party.item_number(item), (falta + por - 1) / por].min
    if maximo <= 0
      Sound.play_buzzer
      return
    end
    @caramelo_window ||= Window_CarameloCantidad.new
    @caramelo_window.ok_handler     = method(:caramelo_confirmar)
    @caramelo_window.cancel_handler = method(:caramelo_cancelar)
    @actor_window.deactivate
    @caramelo_window.abrir(actor, item, por, maximo)
  end

  def caramelo_cancelar
    @caramelo_window.cerrar
    @actor_window.activate
  end

  def caramelo_confirmar
    actor = @caramelo_window.actor
    obj   = @caramelo_window.item
    n     = @caramelo_window.cantidad
    nuevo = @caramelo_window.nivel_resultante
    @caramelo_window.cerrar

    old_lvl   = actor.level
    old_stats = {}
    [0, 2, 3, 4, 5, 6, 7].each { |pid| old_stats[pid] = actor.param(pid) }
    pts_antes = actor.respond_to?(:puntos_talento_totales) ? actor.puntos_talento_totales : 0

    $game_party.lose_item(obj, n)

    $bloqueo_toast_subida = true
    actor.change_exp(actor.exp_for_level(nuevo), false)
    $bloqueo_toast_subida = false

    Sound.play_use_item

    new_lvl   = actor.level
    new_stats = {}
    [0, 2, 3, 4, 5, 6, 7].each { |pid| new_stats[pid] = actor.param(pid) }
    pts_despues = actor.respond_to?(:puntos_talento_totales) ? actor.puntos_talento_totales : 0
    delta_pts = [pts_despues - pts_antes, 0].max

    @levelup_window ||= Window_LevelUpStats.new
    @levelup_window.ok_handler = method(:caramelo_terminar_subida)
    @levelup_window.abrir(actor, old_lvl, new_lvl, old_stats, new_stats, delta_pts)
  end

  def caramelo_terminar_subida
    @levelup_window.cerrar
    @actor_window.refresh
    @item_window.refresh
    obj = @caramelo_window.item
    if $game_party.item_number(obj) <= 0
      hide_sub_window(@actor_window)
    else
      @actor_window.activate
    end
  end
end
#==============================================================================
# ■ MODULO_SISTEMA_PC_POKEMON_DARK_FANTASY (v3.8 - Indicadores de Habilidad & Gestión de Pendientes)
#------------------------------------------------------------------------------
# Fecha de actualización: 20/11/2026
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
# Resolución: 640 x 480
#
# REGISTRO DE CAMBIOS:
# - v3.7: Depósitos y capturas ordenados al primer hueco libre de la caja.
# - v3.8: Monitoreo visual de Habilidades Pendientes:
#         * Insignia dorada [▲HAB] en la cuadrícula de la PC si el monstruo
#           acumuló elecciones de habilidad por subir de nivel en la caja.
#         * Alerta en Window_PCMiniPreview indicando habilidades por resolver.
#         * Comando prioritario "★ Aprender Habilidad" en el menú contextual que
#           abre Scene_SkillChoice para ese monstruo específico.
#==============================================================================
# ■ GUÍA DE ETIQUETAS Y NOTAS (En Base de Datos)
#------------------------------------------------------------------------------
#   ENEMIGOS
#     [actor:N]            ID del actor del que toma aspecto, gráficos y tipos.
#                          Ejemplo: [actor:5]
#   HABILIDADES
#     [tipo:Elemento]      Tipo de la técnica (Fuego, Agua, Tierra, etc.).
#     [max_usos:N]         Límite de usos (PP) por descanso. Ejemplo: [max_usos:15]
#==============================================================================

module PCBoxConfig
  BOX_COLS       = 5         # Columnas por caja
  BOX_ROWS       = 5         # Filas por caja (25 monstruos por caja)
  BOX_CAPACITY   = BOX_COLS * BOX_ROWS
  TOTAL_BOXES    = 8         # Total de cajas (200 monstruos)
  MAX_NAME_CHAR  = 10        # Máximo de letras permitidas para el mote
end

#==============================================================================
# ■ Diccionario de Habilidades Pasivas
#==============================================================================
module DarkFantasyPassives
  DESCRIPCIONES = {
    # Comunes
    "Cuerpo Llama"         => "30% de probabilidad de quemar al rival si ataca con contacto.",
    "Piel Tosca"           => "El atacante pierde 1/8 de sus PV máximos si golpea con contacto.",
    "Mar Llamas"           => "Potencia ataques de Fuego x1.5 al tener 1/3 o menos de sus PV.",
    "Presión"              => "Los ataques rivales con usos limitados gastan 1 uso extra.",
    "Mente Hueca"          => "Inmunidad total a los estados de Sueño y Confusión.",
    "Cadenas Reactivas"    => "30% de probabilidad de reducir la Velocidad del atacante con contacto.",
    # Poco Comunes
    "Intimidación"         => "Al entrar al combate, reduce el Ataque de todos los rivales.",
    "Efecto Espora"        => "10% de envenenar, paralizar o dormir al atacante con contacto.",
    "Levitación"           => "Inmunidad total a los ataques de tipo Tierra.",
    "Adaptable"            => "Aumenta la bonificación de daño por tipo propio (STAB) a x1.4.",
    "Verdugo"              => "Causa +25% de daño a rivales que tengan 30% o menos de sus PV.",
    "Rabia Encadenada"     => "Si recibe un golpe de 25% o más de sus PV, su Ataque sube 1 nivel.",
    "Sudario del Vacío"    => "Reduce un 20% el daño recibido de ataques de tipo Vacío y Espectro.",
    # Raras
    "Robustez"             => "Aumenta la Defensa física en un +35% de forma permanente.",
    "Potencia"             => "Aumenta el Ataque físico en un +20% de forma permanente.",
    "Absorbe Agua"         => "Inmune a Agua; recupera un 25% de sus PV máximos al recibirlo.",
    "Absorbe Fuego"        => "Inmune a Fuego; potencia sus ataques de Fuego x1.5 tras absorberlo.",
    "Furia del Cautivo"     => "Aumenta el daño infligido cuanto menos PV tenga (hasta un +30%).",
    "Colmillos Hambrientos" => "Los ataques físicos curan al usuario un 10% del daño infligido.",
    "Marca del Inquisidor"  => "El primer ataque con daño de cada combate reduce la Defensa del rival.",
    # Muy Raras y Legendarias
    "Absorbe Luz"          => "Inmune a Luz; recupera un 25% de sus PV máximos al recibirlo.",
    "Festín de Agonía"     => "Cura 6% de PV al final del turno si el rival sufre un estado alterado.",
    "Sello Resistente"     => "Resiste un golpe letal con 1 PV una vez por combate si tenía >50% PV.",
    "Nado Rápido"          => "Aumenta la Velocidad bajo clima de lluvia.",

    # --- PASIVAS TEMÁTICAS "SIGIL" ---
    "Yugo del Penitente"   => "Inmunidad total a los estados de Confusión y Silencio.",
    "Hierro Candente"      => "25% de quemar al rival si golpea con un ataque de contacto.",
    "Carne Quebrantada"    => "Aumenta la Defensa física en un +15% de forma permanente.",
    "Espuelas del Hereje"  => "El atacante con contacto pierde 1/12 de sus PV máximos.",
    "Terror al Inquisidor" => "Al entrar al combate, su Velocidad sube 1 nivel por 3 turnos.",
    "Polvo de Celda"       => "25% de reducir la Precisión del atacante con contacto.",
    "Marca de Condena"     => "Al entrar al combate, reduce la Def. Mágica del rival 1 nivel.",
    "Voluntad Rota"        => "Causa +20% de daño a rivales que tengan 50% o menos de PV.",
    "Sello de Plomo"       => "Reduce un 20% el daño recibido de tipos Viento y Tierra.",
    "Grillete Asfixiante"  => "30% de probabilidad de bajar la Velocidad del rival al dañarlo.",
    "Ecos del Tormento"    => "Al final del turno, si tiene <50% de PV, sube su Ataque 1 nivel.",
    "Sangre Consagrada"    => "Inmunidad total a los estados de Veneno y Parálisis.",
    "Vínculo Vampírico"    => "Los ataques mágicos curan al usuario un 12% del daño infligido.",
    "Frenesí del Azote"    => "Si un golpe reduce sus PV a <30%, su Ataque y Magia suben 1 nivel.",
    "Sello del Vacío"      => "Inmune a Vacío; recupera un 25% de sus PV máximos al recibirlo.",
    "Dogma Tiránico"       => "Aumenta la bonificación de daño por tipo propio (STAB) a x1.45.",
    "Coraza del Osario"    => "Aumenta la Defensa física y Mágica en un +20% permanente.",
    "Pacto del Cadalso"    => "Al caer debilitado, el atacante pierde 20% PV y -2 niveles de Ataque.",
    "Runas de Subyugación" => "Inflige +15% de daño extra por cada debuff que sufra el rival (hasta +45%).",
    "Sigil del Ocaso"      => "Resiste un golpe letal con 1 PV y anula el daño restante del turno."
  }

  def self.desc(nombre)
    DESCRIPCIONES[nombre.to_s.strip] || "Efecto pasivo misterioso o sin registrar."
  end
end

#==============================================================================
# ■ Window_PCMiniPreview: Ficha izquierda de la caja
#==============================================================================
class Window_PCMiniPreview < Window_Base
  include DarkFantasyWindow

  def initialize(x, y, width, height)
    super(x, y, width, height)
    @actor = nil
  end

  def set_actor(actor)
    return if @actor == actor
    @actor = actor
    refresh
  end

  def refresh
    contents.clear
    return unless @actor

    draw_medallion_portrait(@actor, (contents_width - 76) / 2, 6)

    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 255, 255))
    draw_text(4, 88, contents_width - 8, 20, @actor.name, 1)

    # Nivel a la izquierda y Sellos a la derecha
    contents.font.size = 13
    change_color(Color.new(212, 175, 55))
    draw_text(8, 108, 60, 18, "Nv. #{@actor.level}", 0)

    if @actor.respond_to?(:sellos_actuales)
      glifos = ""
      @actor.sellos_max.times { |idx| glifos << (idx < @actor.sellos_actuales ? "◆ " : "◇ ") }
      c_sello = @actor.alma_quebrada? ? Color.new(255, 75, 75) : Color.new(245, 215, 60)
      contents.font.size   = 13
      contents.font.bold   = true
      contents.font.shadow = true
      change_color(c_sello)
      draw_text(68, 108, contents_width - 76, 18, glifos.strip, 2)
      change_color(normal_color)
    end

    tipos = DarkFantasyGlobalUI.get_battler_types(@actor) rescue ["Normal"]
    draw_adaptive_types(tipos, 128)

    draw_actor_hp(@actor, 10, 150, contents_width - 20)

    y_info = 176

    # Alerta de Habilidad Pendiente
    if @actor.respond_to?(:pending_skill_choices) && !@actor.pending_skill_choices.empty?
      contents.fill_rect(8, y_info, contents_width - 16, 20, Color.new(120, 95, 20, 200))
      contents.fill_rect(8, y_info, contents_width - 16, 1, Color.new(245, 215, 60))
      contents.fill_rect(8, y_info + 19, contents_width - 16, 1, Color.new(245, 215, 60))
      contents.font.size   = 12
      contents.font.bold   = true
      change_color(Color.new(255, 240, 140))
      draw_text(10, y_info + 1, contents_width - 20, 18, "¡Habilidad Pendiente!", 1)
      change_color(normal_color)
      y_info += 24
    end

    if @actor.respond_to?(:etapa) && @actor.etapa
      d = EtapaIconos.datos(@actor) rescue nil
      if d
        ancho = EtapaIconos.draw(contents, 10, y_info + 2, d[0], d[1], d[2])
        color_etapa = EtapaIconos::COLORES[d[0]] || normal_color
        change_color(color_etapa)
        contents.font.size   = 13
        contents.font.bold   = true
        contents.font.shadow = true
        draw_text(14 + ancho, y_info, contents_width - 20 - ancho, 18, RangoConfig::NOMBRES_ETAPA[d[0]])
      end
      y_info += 20

      change_color(Color.new(195, 205, 220))
      contents.font.size   = 13
      contents.font.bold   = true
      contents.font.shadow = true
      draw_text(10, y_info, 50, 18, "Rango:")
      change_color(Color.new(255, 255, 255))
      rango_txt = @actor.rango > 0 ? "#{RangoConfig.romano(@actor.rango)} - #{RangoConfig.nombre_rango(@actor.rango)}" : "Sin rango"
      draw_text(62, y_info, contents_width - 70, 18, rango_txt)
      y_info += 20
    end

    if respond_to?(:draw_iv_rating)
      contents.font.size   = 14
      contents.font.bold   = true
      contents.font.shadow = true
      draw_iv_rating(@actor, 10, y_info, "Pot.:", 40, contents_width - 50, false)
      y_info += 22
    end

    hab_nombre = @actor.respond_to?(:passive_ability) && @actor.passive_ability ? @actor.passive_ability.to_s : "Ninguna"
    draw_passive_box(10, y_info, contents_width - 20, hab_nombre)

    contents.font.size   = 11
    contents.font.bold   = false
    contents.font.shadow = false
    contents.font.color  = Color.new(160, 170, 185)
    draw_text(4, contents_height - 30, contents_width - 8, 14, "[Q/W] Cambiar Caja", 1)
    draw_text(4, contents_height - 16, contents_width - 8, 14, "[Shift] Alternar Equipo", 1)
  end

  def draw_medallion_portrait(actor, x, y)
    face = Cache.face(actor.face_name)
    rect = Rect.new(actor.face_index % 4 * 96, actor.face_index / 4 * 96, 96, 96)
    dest_rect = Rect.new(x, y, 76, 76)
    
    contents.fill_rect(x - 2, y - 2, 80, 80, Color.new(7, 9, 12))
    contents.fill_rect(x - 1, y - 1, 78, 78, Color.new(212, 175, 55))
    contents.fill_rect(x, y, 76, 76, Color.new(20, 24, 30))
    contents.stretch_blt(dest_rect, face, rect)
  end

  def draw_adaptive_types(types, y)
    return unless types
    usar_cortos = types.size > 1 && types.any? { |t| t.size > 6 }
    nombres = types.map { |t| usar_cortos ? t[0, 3] : t }
    
    total_w = 0
    nombres.each_with_index do |t, i|
      total_w += contents.text_size(t).width
      total_w += contents.text_size(" / ").width if i < nombres.size - 1
    end

    cx = (contents_width - total_w) / 2
    nombres.each_with_index do |t, i|
      change_color(element_color(types[i]))
      contents.font.size   = 14
      contents.font.bold   = true
      contents.font.shadow = true
      tw = contents.text_size(t).width
      draw_text(cx, y, tw + 2, 18, t)
      cx += tw
      if i < nombres.size - 1
        change_color(normal_color)
        sw = contents.text_size(" / ").width
        draw_text(cx, y, sw + 2, 18, " / ")
        cx += sw
      end
    end
    change_color(normal_color)
  end

  def draw_passive_box(x, y, w, hab_nombre)
    h = 80
    contents.fill_rect(x, y, w, h, Color.new(16, 20, 26, 240))
    contents.fill_rect(x, y, w, 1, Color.new(70, 82, 98))
    contents.fill_rect(x, y + h - 1, w, 1, Color.new(70, 82, 98))

    contents.font.size   = 13
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 130, 130))
    draw_text(x + 5, y + 3, w - 10, 16, "★ #{hab_nombre}")

    contents.font.size   = 12
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 255, 255))
    texto_desc = DarkFantasyPassives.desc(hab_nombre)
    draw_text_wrapped(texto_desc, x + 5, y + 20, w - 10)
  end

  def draw_text_wrapped(text, x, y, max_w)
    lines = []
    current = ""
    text.to_s.split(" ").each do |palabra|
      prueba = current.empty? ? palabra : "#{current} #{palabra}"
      if contents.text_size(prueba).width > max_w
        lines << current
        current = palabra
      else
        current = prueba
      end
    end
    lines << current unless current.empty?

    lines.first(3).each_with_index do |linea, i|
      draw_text(x, y + (i * 16), max_w, 16, linea)
    end
  end
end

#==============================================================================
# ■ Window_PCBoxHeader: Barra superior de navegación de cajas
#==============================================================================
class Window_PCBoxHeader < Window_Base
  include DarkFantasyWindow

  def initialize(x, y, width, height)
    super(x, y, width, height)
    @box_index = 1
    @mode = :box
    refresh
  end

  def set_data(box_index, mode, count)
    return if @box_index == box_index && @mode == mode && @count == count
    @box_index = box_index
    @mode = mode
    @count = count
    refresh
  end

  def refresh
    contents.clear
    contents.font.bold   = true
    contents.font.shadow = true
    if @mode == :box
      change_color(Color.new(212, 175, 55))
      draw_text(0, 0, contents_width, line_height, "◄  Caja #{@box_index}  ►", 1)
      change_color(normal_color)
      contents.font.size = 12
      draw_text(8, 0, 100, line_height, "#{@count}/#{PCBoxConfig::BOX_CAPACITY}")
    else
      change_color(Color.new(110, 180, 255))
      draw_text(0, 0, contents_width, line_height, "★  Equipo Actual  ★", 1)
      change_color(normal_color)
      contents.font.size = 12
      draw_text(8, 0, 100, line_height, "#{@count}/#{MonsterCloner::MAX_PARTY_SIZE}")
    end
    change_color(system_color)
    contents.font.size = 12
    mode_text = (@mode == :box) ? "[Shift: Equipo]" : "[Shift: Caja]"
    draw_text(contents_width - 110, 0, 106, line_height, mode_text, 2)
  end
end

#==============================================================================
# ■ Window_PCGrid: Cuadrícula con Alerta de Habilidad Pendiente
#==============================================================================
class Window_PCGrid < Window_Selectable
  include DarkFantasyWindow
  attr_reader :mode

  def initialize(x, y, width, height)
    super(x, y, width, height)
    @mode = :box
    @box_index = 1
    @holding_slot = nil
    refresh
    select(0)
    activate
  end

  def col_max
    PCBoxConfig::BOX_COLS
  end

  def item_max
    @mode == :box ? PCBoxConfig::BOX_CAPACITY : MonsterCloner::MAX_PARTY_SIZE
  end

  def spacing
    8
  end

  def item_height
    [((height - standard_padding * 2) / PCBoxConfig::BOX_ROWS).to_i, 60].max
  end

  def box_index=(val)
    @box_index = [[val, 1].max, PCBoxConfig::TOTAL_BOXES].min
    refresh
  end
  def box_index; @box_index; end

  def mode=(val)
    @mode = val
    refresh
    select(0)
  end

  def holding_slot=(slot)
    @holding_slot = slot
    refresh
  end
  def holding_slot; @holding_slot; end

  def current_actor
    actor_at(index)
  end

  def actor_at(slot_index)
    if @mode == :box
      global_idx = (@box_index - 1) * PCBoxConfig::BOX_CAPACITY + slot_index
      box = $game_monster_box || []
      actor_id = box[global_idx]
      actor_id ? $game_actors[actor_id] : nil
    else
      $game_party.all_members[slot_index]
    end
  end

  def monster_count
    if @mode == :box
      start_i = (@box_index - 1) * PCBoxConfig::BOX_CAPACITY
      box = $game_monster_box || []
      slice = box[start_i, PCBoxConfig::BOX_CAPACITY] || []
      slice.compact.size
    else
      $game_party.all_members.compact.size
    end
  end

  def draw_item(slot_index)
    rect = item_rect(slot_index)
    actor = actor_at(slot_index)
    cx = rect.x + (rect.width - 44) / 2
    cy = rect.y + 4

    tiene_hab_pendiente = actor && actor.respond_to?(:pending_skill_choices) && !actor.pending_skill_choices.empty?

    # Borde dinámico según el estado inquisitorial
    if @holding_slot == slot_index
      contents.fill_rect(cx - 2, cy - 2, 48, 48, Color.new(245, 215, 60))
    elsif tiene_hab_pendiente
      # Borde dorado intermitente para aprendizaje pendiente
      contents.fill_rect(cx - 2, cy - 2, 48, 48, Color.new(255, 210, 40))
    elsif actor && actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?
      contents.fill_rect(cx - 2, cy - 2, 48, 48, Color.new(220, 50, 50))
    elsif actor && actor.respond_to?(:sellos_actuales) && actor.sellos_actuales < actor.sellos_max
      contents.fill_rect(cx - 2, cy - 2, 48, 48, Color.new(220, 160, 40))
    else
      contents.fill_rect(cx - 1, cy - 1, 46, 46, Color.new(65, 75, 88, 180))
    end
    contents.fill_rect(cx, cy, 44, 44, Color.new(18, 22, 28))

    if actor
      draw_mini_face(actor, cx + 2, cy + 2, 40)
      contents.font.size   = 11
      contents.font.bold   = true
      contents.font.shadow = true

      # Insignia superior si tiene habilidad por aprender
      if tiene_hab_pendiente
        contents.fill_rect(cx + 26, cy + 2, 16, 12, Color.new(10, 12, 16, 220))
        contents.font.size = 10
        change_color(Color.new(255, 225, 60))
        draw_text(cx + 24, cy + 1, 20, 12, "▲", 1)
      end
      
      contents.font.size = 11
      if actor.respond_to?(:alma_quebrada?) && actor.alma_quebrada?
        change_color(Color.new(255, 75, 75))
        draw_text(rect.x, cy + 48, rect.width, 16, "CADALSO", 1)
      elsif actor.hp == 0
        change_color(Color.new(255, 120, 120))
        draw_text(rect.x, cy + 48, rect.width, 16, "K.O.", 1)
      elsif tiene_hab_pendiente
        change_color(Color.new(255, 220, 60))
        draw_text(rect.x, cy + 48, rect.width, 16, "▲ Nv.#{actor.level}", 1)
      else
        change_color(Color.new(235, 235, 240))
        draw_text(rect.x, cy + 48, rect.width, 16, "Nv.#{actor.level}", 1)
      end
    end
  end

  def draw_mini_face(actor, x, y, size)
    face = Cache.face(actor.face_name)
    rect = Rect.new(actor.face_index % 4 * 96, actor.face_index / 4 * 96, 96, 96)
    dest_rect = Rect.new(x, y, size, size)
    contents.stretch_blt(dest_rect, face, rect)
  end
end

#==============================================================================
# ■ Window_PCActionMenu: Menú flotante de acciones
#==============================================================================
class Window_PCActionMenu < Window_Command
  include DarkFantasyWindow

  def initialize
    super(0, 0)
    self.z = 450
    self.visible = false
    deactivate
  end

  def window_width
    184
  end

  def set_context(mode, actor)
    @mode = mode
    @actor = actor
    refresh
    self.height = fitting_height(item_max)
    self.x = (Graphics.width - self.width) / 2
    self.y = (Graphics.height - self.height) / 2
    create_contents
    recreate_dark_background if respond_to?(:recreate_dark_background)
    refresh
  end

  def make_command_list
    return unless @actor

    # Si acumuló subidas en la PC, la primera opción es aprender la habilidad
    if @actor.respond_to?(:pending_skill_choices) && !@actor.pending_skill_choices.empty?
      add_command("★ Aprender Hab.", :learn_skill_pending)
    end

    add_command("Ver Datos", :summary)
    add_command("Mover",     :move)
    if @mode == :box
      can_withdraw = $game_party.all_members.size < MonsterCloner::MAX_PARTY_SIZE
      add_command("Sacar al Equipo", :withdraw, can_withdraw)
    else
      can_deposit = $game_party.all_members.size > 1 && $game_party.all_members.any? { |m| m != @actor && m.alive? }
      add_command("Dejar en Caja",   :deposit,  can_deposit)
    end
    add_command("Cambiar Mote", :rename)
    can_release = (@mode == :box) || ($game_party.all_members.size > 1 && $game_party.all_members.any? { |m| m != @actor && m.alive? })
    add_command("Liberar",      :release, can_release)
    add_command("Cancelar",     :cancel)
  end
end

#==============================================================================
# ■ Window_PCReleaseConfirm: Ventana de confirmación segura para Liberar
#==============================================================================
class Window_PCReleaseConfirm < Window_Command
  include DarkFantasyWindow

  def initialize
    super(0, 0)
    self.z = 500
    self.visible = false
    deactivate
  end

  def window_width
    270
  end

  def set_actor(actor)
    @actor = actor
    refresh
    self.height = fitting_height(item_max + 2)
    self.x = (Graphics.width - self.width) / 2
    self.y = (Graphics.height - self.height) / 2
    create_contents
    recreate_dark_background if respond_to?(:recreate_dark_background)
    refresh
  end

  def item_max
    2
  end

  def item_rect(index)
    rect = super(index)
    rect.y += line_height * 2
    rect
  end

  def draw_all_items
    if @actor
      change_color(Color.new(255, 110, 110))
      contents.font.size   = 15
      contents.font.bold   = true
      contents.font.shadow = true
      draw_text(0, 4, contents_width, line_height, "¿Liberar a #{@actor.name}?", 1)
      change_color(Color.new(180, 190, 205))
      contents.font.size   = 12
      contents.font.bold   = false
      draw_text(0, 4 + line_height, contents_width, line_height, "No se podrá recuperar.", 1)
      change_color(normal_color)
    end
    super
  end

  def make_command_list
    add_command("No, cancelar", :cancel)
    add_command("Sí, liberar",  :confirm)
  end
end

#==============================================================================
# ■ PANTALLA DE "DATOS": Estadísticas y Pasiva (Lado Izquierdo, 240px)
#==============================================================================
class Window_PCDetailStats < Window_Base
  include DarkFantasyWindow

  def initialize(x, y, width, height)
    super(x, y, width, height)
    self.z = 400
    self.visible = false
    @actor = nil
  end

  def set_actor(actor)
    return if @actor == actor
    @actor = actor
    refresh
  end

  def refresh
    contents.clear
    return unless @actor

    contents.font.size   = 20
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 255, 255))
    draw_text(6, 2, 140, 26, @actor.name)

    change_color(Color.new(212, 175, 55))
    contents.font.size = 16
    draw_text(contents_width - 64, 4, 58, 22, "Nv. #{@actor.level}", 2)

    # Sellos del Alma debajo del nombre
    if @actor.respond_to?(:sellos_actuales)
      glifos = ""
      @actor.sellos_max.times { |idx| glifos << (idx < @actor.sellos_actuales ? "◆ " : "◇ ") }
      c_sello = @actor.alma_quebrada? ? Color.new(255, 75, 75) : Color.new(245, 215, 60)
      contents.font.size   = 14
      contents.font.bold   = true
      contents.font.shadow = true
      change_color(c_sello)
      draw_text(contents_width - 86, 26, 80, 20, glifos.strip, 2)
      change_color(normal_color)
    end

    draw_actor_hp(@actor, 6, 28, contents_width - 96)

    y_info = 56
    if respond_to?(:draw_iv_rating)
      contents.font.size   = 15
      contents.font.bold   = true
      contents.font.shadow = true
      draw_iv_rating(@actor, 6, y_info, "Potencial:", 75, contents_width - 80, false)
      y_info += 22
    end

    tipos = DarkFantasyGlobalUI.get_battler_types(@actor) rescue ["Normal"]
    change_color(Color.new(205, 215, 230))
    contents.font.size   = 15
    contents.font.bold   = true
    contents.font.shadow = true
    draw_text(6, y_info, 48, 22, "Tipo:")
    draw_monster_types(tipos, 54, y_info, contents_width - 58, false)
    y_info += 23

    stats = [
      [2, "Ataque:"], [3, "Defensa:"], [4, "Atq. Mág.:"],
      [5, "Def. Mág.:"], [6, "Velocidad:"], [7, "Suerte:"]
    ]
    stats.each do |param_id, label|
      change_color(Color.new(205, 215, 230))
      contents.font.size   = 15
      contents.font.bold   = true
      contents.font.shadow = true
      draw_text(6, y_info, 95, 22, label)

      change_color(nature_stat_color(@actor, param_id))
      contents.font.size = 16
      draw_text(contents_width - 52, y_info, 46, 22, @actor.param(param_id).to_s, 2)
      y_info += 21
    end

    if @actor.respond_to?(:ev_total)
      change_color(Color.new(205, 215, 230))
      contents.font.size   = 15
      contents.font.bold   = true
      contents.font.shadow = true
      draw_text(6, y_info, 75, 22, "EVs:")
      change_color(Color.new(255, 255, 255))
      contents.font.size   = 16
      draw_text(contents_width - 92, y_info, 86, 22, "#{@actor.ev_total}/#{EVConfig::EV_MAX_TOTAL}", 2)
      y_info += 22
    end

    hab_nombre = @actor.respond_to?(:passive_ability) && @actor.passive_ability ? @actor.passive_ability.to_s : "Ninguna"
    draw_passive_box(6, y_info + 2, contents_width - 12, hab_nombre)

    contents.font.size   = 12
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(150, 160, 175))
    draw_text(6, contents_height - 22, contents_width - 12, 18, "[Q/W] Cambiar de monstruo", 1)
    change_color(normal_color)
  end

  def draw_passive_box(x, y, w, hab_nombre)
    h = 88
    contents.fill_rect(x, y, w, h, Color.new(16, 20, 26, 240))
    contents.fill_rect(x, y, w, 1, Color.new(70, 82, 98))
    contents.fill_rect(x, y + h - 1, w, 1, Color.new(70, 82, 98))

    contents.font.size   = 13
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 130, 130))
    draw_text(x + 5, y + 3, w - 10, 16, "★ #{hab_nombre}")

    contents.font.size   = 12
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 255, 255))
    desc = DarkFantasyPassives.desc(hab_nombre)
    draw_text_wrapped(desc, x + 5, y + 22, w - 10)
  end

  def draw_text_wrapped(text, x, y, max_w)
    lines = []
    current = ""
    text.to_s.split(" ").each do |palabra|
      prueba = current.empty? ? palabra : "#{current} #{palabra}"
      if contents.text_size(prueba).width > max_w
        lines << current
        current = palabra
      else
        current = prueba
      end
    end
    lines << current unless current.empty?

    lines.first(3).each_with_index do |linea, i|
      draw_text(x, y + (i * 17), max_w, 18, linea)
    end
  end
end

#==============================================================================
# ■ PANTALLA DE "DATOS": Lista Interactiva de Ataques
#==============================================================================
class Window_PCDetailSkillList < Window_Selectable
  include DarkFantasyWindow

  def initialize(x, y, width, height)
    super(x, y, width, height)
    self.z = 400
    self.visible = false
    @actor = nil
    @data = []
  end

  def item_height
    28
  end

  def set_actor(actor)
    return if @actor == actor
    @actor = actor
    refresh
    select(0)
  end

  def item_max
    @data ? @data.size : 0
  end

  def item
    @data && index >= 0 ? @data[index] : nil
  end

  def refresh
    make_item_list
    create_contents
    draw_all_items
  end

  def make_item_list
    @data = @actor ? @actor.skills : []
  end

  def draw_item(index)
    skill = @data[index]
    return unless skill
    rect = item_rect_for_text(index)

    contents.font.size   = 15
    contents.font.bold   = true
    contents.font.shadow = true

    draw_item_name(skill, rect.x, rect.y, true, rect.width - 112)

    contents.font.size = 13
    change_color(Color.new(150, 205, 255))
    draw_text(rect.x + rect.width - 112, rect.y, 46, line_height, "#{skill.success_rate}%", 2)

    tipo = DarkFantasyGlobalUI.get_skill_type(skill)
    if tipo
      change_color(element_color(tipo))
      contents.font.size   = 13
      contents.font.bold   = true
      draw_text(rect.x + rect.width - 60, rect.y, 60, line_height, tipo, 2)
    end
  end

  def update_help
    @help_window.set_item(item) if @help_window
  end
end

#==============================================================================
# ■ PANTALLA DE "DATOS": Descripción del Ataque Seleccionado
#==============================================================================
class Window_PCDetailSkillHelp < Window_Base
  include DarkFantasyWindow

  def initialize(x, y, width, height)
    super(x, y, width, height)
    self.z = 400
    self.visible = false
    @skill = nil
  end

  def set_item(skill)
    return if @skill == skill
    @skill = skill
    refresh
  end

  def refresh
    contents.clear
    return unless @skill

    draw_icon(@skill.icon_index, 4, 3) if @skill.icon_index > 0
    x_off = @skill.icon_index > 0 ? 32 : 6

    contents.font.size   = 16
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 255, 255))
    name_w = contents.text_size(@skill.name).width
    draw_text(x_off, 2, name_w + 6, 22, @skill.name)

    tipo = DarkFantasyGlobalUI.get_skill_type(@skill)
    x_meta = x_off + name_w + 12
    if tipo
      change_color(element_color(tipo))
      contents.font.size = 14
      draw_text(x_meta, 3, 65, 20, tipo)
      x_meta += contents.text_size(tipo).width + 8
    end

    if @skill.respond_to?(:potencia) && @skill.potencia
      change_color(Color.new(212, 175, 55))
      contents.font.size = 14
      txt_pot = "Pot. #{@skill.potencia}"
      draw_text(x_meta, 3, 80, 20, txt_pot)
      x_meta += contents.text_size(txt_pot).width + 10
    end

    change_color(Color.new(150, 205, 255))
    contents.font.size = 14
    draw_text(x_meta, 3, 100, 20, "Prec. #{@skill.success_rate}%")

    contents.fill_rect(4, 27, contents_width - 8, 1, Color.new(70, 82, 98))

    contents.font.size   = 13
    contents.font.bold   = true
    contents.font.shadow = true
    change_color(Color.new(255, 255, 255))
    draw_wrapped_desc(@skill.description, 6, 32, contents_width - 12)
  end

  def draw_wrapped_desc(text, x, y, max_w)
    lines = []
    current = ""
    text.to_s.gsub(/\r\n|\r|\n/, " ").split(" ").each do |palabra|
      prueba = current.empty? ? palabra : "#{current} #{palabra}"
      if contents.text_size(prueba).width > max_w
        lines << current
        current = palabra
      else
        current = prueba
      end
    end
    lines << current unless current.empty?

    lines.first(3).each_with_index do |linea, i|
      draw_text(x, y + (i * 18), max_w, 18, linea)
    end
  end
end

#==============================================================================
# ■ Scene_MonsterPC: Escena Principal
#==============================================================================
class Scene_MonsterPC < Scene_MenuBase
  def start
    super
    create_preview_window
    create_top_bar
    create_grid_window
    create_action_menu
    create_release_confirm_window
    create_detail_windows
    update_preview
  end

  def post_start
    super
    if @grid_window
      @grid_window.refresh
      if @preview_window
        @preview_window.instance_variable_set(:@actor, nil)
        @preview_window.set_actor(@grid_window.current_actor)
      end
      sync_top_bar if respond_to?(:sync_top_bar)
      @grid_window.activate
    end
  end

  def create_preview_window
    @preview_window = Window_PCMiniPreview.new(0, 0, 184, Graphics.height)
  end

  def create_top_bar
    @top_bar = Window_PCBoxHeader.new(184, 0, Graphics.width - 184, 48)
  end

  def create_grid_window
    @grid_window = Window_PCGrid.new(184, 48, Graphics.width - 184, Graphics.height - 48)
    @grid_window.set_handler(:ok,     method(:on_grid_ok))
    @grid_window.set_handler(:cancel, method(:return_scene))
  end

  def create_action_menu
    @action_window = Window_PCActionMenu.new
    @action_window.set_handler(:learn_skill_pending, method(:on_action_learn_pending))
    @action_window.set_handler(:summary,             method(:on_action_summary))
    @action_window.set_handler(:move,                method(:on_action_move))
    @action_window.set_handler(:withdraw,            method(:on_action_withdraw))
    @action_window.set_handler(:deposit,             method(:on_action_deposit))
    @action_window.set_handler(:rename,              method(:on_action_rename))
    @action_window.set_handler(:release,             method(:on_action_release))
    @action_window.set_handler(:cancel,              method(:on_action_cancel))
  end

  def create_release_confirm_window
    @release_confirm_window = Window_PCReleaseConfirm.new
    @release_confirm_window.set_handler(:cancel,  method(:on_release_cancel))
    @release_confirm_window.set_handler(:confirm, method(:on_release_confirm))
  end

  def create_detail_windows
    w_stats = 240
    w_right = Graphics.width - w_stats
    h_help  = 116
    h_list  = Graphics.height - h_help

    @detail_stats = Window_PCDetailStats.new(0, 0, w_stats, Graphics.height)
    @detail_skills_list = Window_PCDetailSkillList.new(w_stats, 0, w_right, h_list)
    @detail_skills_help = Window_PCDetailSkillHelp.new(w_stats, h_list, w_right, h_help)
    @detail_skills_list.help_window = @detail_skills_help
    @detail_skills_list.set_handler(:cancel,   method(:close_detail_view))
    @detail_skills_list.set_handler(:pagedown, method(:detail_siguiente))
    @detail_skills_list.set_handler(:pageup,   method(:detail_anterior))
  end

  def update
    super
    update_controls
    update_preview
  end

  def update_controls
    return if @detail_stats.visible
    return if @release_confirm_window && @release_confirm_window.active
    return unless @grid_window.active

    if @grid_window.mode == :box
      if Input.trigger?(:L)
        Sound.play_cursor
        @grid_window.box_index -= 1
        sync_top_bar
      elsif Input.trigger?(:R)
        Sound.play_cursor
        @grid_window.box_index += 1
        sync_top_bar
      end
    end

    if Input.trigger?(:A)
      Sound.play_cursor
      new_mode = (@grid_window.mode == :box) ? :party : :box
      @grid_window.mode = new_mode
      sync_top_bar
    end
  end

  def update_preview
    return unless @grid_window
    @preview_window.set_actor(@grid_window.current_actor)
  end

  def sync_top_bar
    @top_bar.set_data(@grid_window.box_index, @grid_window.mode, @grid_window.monster_count)
  end

  def on_grid_ok
    if @moving_actor_data
      execute_move_drop
      return
    end

    actor = @grid_window.current_actor
    if actor.nil?
      Sound.play_buzzer
      @grid_window.activate
      return
    end

    Sound.play_ok
    @action_window.set_context(@grid_window.mode, actor)
    @action_window.show
    @action_window.activate
    @action_window.select(0)
    @grid_window.deactivate
  end

  def on_action_cancel
    @action_window.hide
    @action_window.deactivate
    @grid_window.activate
  end

  # Dispara la pantalla de aprender habilidades para el monstruo elegido
  def on_action_learn_pending
    actor = @grid_window.current_actor
    if actor && actor.respond_to?(:pending_skill_choices) && !actor.pending_skill_choices.empty?
      Sound.play_ok
      @action_window.hide
      @action_window.deactivate
      SceneManager.call(Scene_SkillChoice)
      SceneManager.scene.prepare(actor)
    else
      Sound.play_buzzer
      @action_window.activate
    end
  end

  def on_action_summary
    actor = @grid_window.current_actor
    @action_window.hide
    @action_window.deactivate

    @preview_window.hide
    @grid_window.hide
    @top_bar.hide

    @detail_stats.set_actor(actor)
    @detail_skills_list.set_actor(actor)
    @detail_stats.show
    @detail_skills_list.show
    @detail_skills_list.activate
    @detail_skills_help.show
  end

  def close_detail_view
    Sound.play_cancel
    @detail_stats.hide
    @detail_skills_list.hide
    @detail_skills_list.deactivate
    @detail_skills_help.hide

    @preview_window.show
    @grid_window.show
    @top_bar.show
    @grid_window.activate
  end

  def detail_siguiente
    detail_cambiar(1)
  end

  def detail_anterior
    detail_cambiar(-1)
  end

  def detail_cambiar(paso)
    total = @grid_window.item_max
    idx = @grid_window.index
    total.times do
      idx = (idx + paso) % total
      actor = @grid_window.actor_at(idx)
      next unless actor
      Sound.play_cursor
      @grid_window.select(idx)
      @detail_stats.set_actor(actor)
      @detail_skills_list.set_actor(actor)
      break
    end
    @detail_skills_list.activate
  end

  def on_action_move
    @moving_actor_data = {
      :mode => @grid_window.mode,
      :box  => @grid_window.box_index,
      :slot => @grid_window.index
    }
    @grid_window.holding_slot = @grid_window.index
    @action_window.hide
    @action_window.deactivate
    @grid_window.activate
  end

  def execute_move_drop
    src = @moving_actor_data
    dst = {
      :mode => @grid_window.mode,
      :box  => @grid_window.box_index,
      :slot => @grid_window.index
    }

    perform_swap(src, dst)

    Sound.play_use_item
    @moving_actor_data = nil
    @grid_window.holding_slot = nil
    @grid_window.refresh
    sync_top_bar
    @grid_window.activate
  end

  def perform_swap(src, dst)
    $game_monster_box ||= []

    src_actor_id = get_slot_actor_id(src)
    dst_actor_id = get_slot_actor_id(dst)

    set_slot_actor_id(dst, src_actor_id)
    set_slot_actor_id(src, dst_actor_id)

    $game_party.instance_variable_get(:@actors).compact!
    $game_player.refresh
  end

  def get_slot_actor_id(pos)
    if pos[:mode] == :party
      actor = $game_party.all_members[pos[:slot]]
      actor ? actor.id : nil
    else
      idx = (pos[:box] - 1) * PCBoxConfig::BOX_CAPACITY + pos[:slot]
      $game_monster_box[idx]
    end
  end

  def set_slot_actor_id(pos, actor_id)
    if pos[:mode] == :party
      party_actors = $game_party.instance_variable_get(:@actors)
      if actor_id
        party_actors[pos[:slot]] = actor_id
      else
        party_actors.delete_at(pos[:slot])
      end
    else
      idx = (pos[:box] - 1) * PCBoxConfig::BOX_CAPACITY + pos[:slot]
      $game_monster_box[idx] = actor_id
    end
  end

  def on_action_withdraw
    actor = @grid_window.current_actor
    if actor && $game_party.all_members.size < MonsterCloner::MAX_PARTY_SIZE
      idx = (@grid_window.box_index - 1) * PCBoxConfig::BOX_CAPACITY + @grid_window.index
      $game_monster_box[idx] = nil
      $game_party.instance_variable_get(:@actors).push(actor.id)
      $game_player.refresh
      Sound.play_use_item
    else
      Sound.play_buzzer
    end
    @action_window.hide
    @action_window.deactivate
    @grid_window.refresh
    sync_top_bar
    @grid_window.activate
  end

  def on_action_deposit
    actor = @grid_window.current_actor
    members = $game_party.all_members.compact
    if actor && members.size > 1 && members.any? { |m| m != actor && m.alive? }
      idx = $game_party.all_members.index(actor)
      if MonsterCloner.deposit(idx, @grid_window.box_index) == false
        Sound.play_buzzer
      else
        Sound.play_use_item
      end
    else
      Sound.play_buzzer
    end
    @action_window.hide
    @action_window.deactivate
    @grid_window.refresh
    sync_top_bar
    @grid_window.activate
  end

  def on_action_rename
    actor = @grid_window.current_actor
    if actor
      Sound.play_ok
      @action_window.hide
      @action_window.deactivate
      SceneManager.call(Scene_Name)
      SceneManager.scene.prepare(actor.id, PCBoxConfig::MAX_NAME_CHAR)
    else
      Sound.play_buzzer
      @action_window.activate
    end
  end

  def on_action_release
    actor = @grid_window.current_actor
    if actor
      Sound.play_ok
      @action_window.hide
      @action_window.deactivate
      @release_confirm_window.set_actor(actor)
      @release_confirm_window.show
      @release_confirm_window.activate
      @release_confirm_window.select(0)
    else
      Sound.play_buzzer
      @action_window.activate
    end
  end

  def on_release_cancel
    Sound.play_cancel
    @release_confirm_window.hide
    @release_confirm_window.deactivate
    @action_window.show
    @action_window.activate
  end

  def on_release_confirm
    actor = @grid_window.current_actor
    if actor
      Sound.play_use_item
      if @grid_window.mode == :box
        idx = (@grid_window.box_index - 1) * PCBoxConfig::BOX_CAPACITY + @grid_window.index
        $game_monster_box[idx] = nil
      else
        $game_party.remove_actor(actor.id)
        $game_player.refresh
      end

      @release_confirm_window.hide
      @release_confirm_window.deactivate
      @grid_window.refresh
      if @preview_window
        @preview_window.instance_variable_set(:@actor, nil)
        @preview_window.set_actor(@grid_window.current_actor)
      end
      sync_top_bar
      @grid_window.activate
    else
      Sound.play_buzzer
      on_release_cancel
    end
  end
end

#==============================================================================
# ■ Orden de la PC: Primer hueco libre
#==============================================================================
module MonsterCloner
  class << self
    def primer_hueco(desde_caja = 1)
      $game_monster_box ||= []
      cap    = PCBoxConfig::BOX_CAPACITY
      total  = PCBoxConfig::TOTAL_BOXES * cap
      inicio = [[desde_caja.to_i - 1, 0].max, PCBoxConfig::TOTAL_BOXES - 1].min * cap
      (inicio...total).each { |i| return i if $game_monster_box[i].nil? }
      (0...inicio).each { |i| return i if $game_monster_box[i].nil? }
      nil
    end

    alias orden_pc_deposit deposit
    def deposit(party_index, caja = 1)
      return false if $game_party.all_members.size <= 1
      return false if party_index >= $game_party.all_members.size
      actor = $game_party.all_members[party_index]
      return false if actor.nil?
      hueco = primer_hueco(caja)
      return false if hueco.nil?
      $game_monster_box ||= []
      $game_monster_box[hueco] = actor.id
      $game_party.remove_actor(actor.id)
      $game_player.refresh
      true
    end

    alias orden_pc_clone_and_add clone_and_add
    def clone_and_add(*args)
      resultado = orden_pc_clone_and_add(*args)
      if resultado == 0 && $game_monster_box && !$game_monster_box.empty?
        nuevo = $game_monster_box.pop
        hueco = primer_hueco(1)
        if hueco
          $game_monster_box[hueco] = nuevo
        else
          $game_monster_box.push(nuevo)
        end
      end
      resultado
    end
  end
end
#==============================================================================
# ■ 41_SISTEMA_CONTRATOS_INQUISITORIALES (v3.3 - Guía de Etiquetas Integrada)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
# Resolución: 640 x 480
#
# =============================================================================
# ■ GUÍA RÁPIDA DE ETIQUETAS Y REGLAS DE USO
# =============================================================================
#
# 1) EN EL NOMBRE DEL EVENTO EN EL MAPA (Para Jefes / Alfas / Eventos de Misión):
#    [mision:X]  o  [quest:X]
#      * Para qué sirve: Vincula el evento físicamente a la misión con ID 'X'.
#      * Reglas automáticas que activa:
#        a) Invisibilidad: El monstruo NO aparece en el mapa si el jugador no juró
#           la misión en el tablón (o si es de día en misiones con :solo_noche).
#        b) Inmunidad al Sigil: Durante esa batalla el monstruo no se puede
#           capturar a menos que la misión tenga :capturable => true.
#        c) Reset diario: Al matarlo desaparece, y a las 06:00 AM el script le
#           apaga el Interruptor Local A para que reaparezca al día siguiente.
#      * Ejemplo de nombre: "Caldur [mision:1]"
#
# 2) EN LA CONFIGURACIÓN DE EDICTOS DENTRO DE ESTE SCRIPT:
#    - :tipo           -> :caza (para matar monstruos) o :entrega (para recursos).
#    - :enemigo_id     -> ID del monstruo en BD (Pestaña "Enemigos").
#    - :item_id        -> ID del objeto a entregar en BD (Pestaña "Objetos").
#    - :cantidad       -> Cantidad requerida para completar la misión.
#    - :solo_noche     -> true / false (requiere Toque de Queda nocturno / Switch 5).
#    - :solo_con_quest -> true / false (Para hierba/región: el bicho SOLO saldrá
#                         caminando en los encuentros aleatorios si la quest está jurada).
#    - :capturable     -> true / false (false = inmune al confinamiento; true = capturable).
#    - Recompensas:
#        :oro          -> Cantidad de monedas.
#        :frag_vacio   -> Cantidad de Fragmentos del Vacío (Item 26).
#        :items        -> [[item_id, cantidad], ...]
#        :armas        -> [[arma_id, cantidad], ...]      (Tormentos)
#        :armaduras    -> [[armadura_id, cantidad], ...]  (Mortajas / Talismanes)
#
# 3) EN EVENTOS INTERACTIVOS (Para abrir el Tablón de la Posada):
#    ◆ Insertar comando -> Avanzado -> Llamar Script:
#        TablonContratos.abrir
#==============================================================================

module ContratosConfig
  SWITCH_NOCHE    = 5          # Switch del Toque de Queda / Noche continua
  HORA_NUEVO_DIA  = 6          # 06:00 AM renueva los contratos
  MAX_ACTIVOS     = 3          # Máximo de contratos activos a la vez

  EDICTOS = {
    # -------------------------------------------------------------------------
    # MISIÓN 1: Monstruo de Cueva Nocturno (Evento con [mision:1])
    # -------------------------------------------------------------------------
    1 => {
      :titulo         => "El Aullador de la Cueva",
      :rango          => "I",
      :lugar          => "Cueva Negra (Sureste)",
      :tipo           => :caza,
      :enemigo_id     => 31,          # ID de Calur en BD (Pestaña Enemigos)
      :cantidad       => 1,
      :solo_noche     => true,        # Solo sale de noche (Switch 5)
      :capturable     => false,       # Inmune al confinamiento en el evento
      :oro            => 280,
      :frag_vacio     => 15,          # Item 26
      :items          => [[24, 1]],   # 1 Aceite (Item 24)
      :desc           => [
        "Los exploradores reportan una bestia espectral en la cueva.",
        "La criatura solo sale de su foso durante el Toque de Queda.",
        "Desciende a las profundidades y purga al monstruo."
      ]
    },

    # -------------------------------------------------------------------------
    # MISIÓN 2: Entrega de Recursos en la Posada
    # -------------------------------------------------------------------------
    2 => {
      :titulo         => "Suministros para la Guardia",
      :rango          => "I",
      :lugar          => "Posada del Pueblo",
      :tipo           => :entrega,
      :item_id        => 24,          # ID del Aceite de Candil (Pestaña Objetos)
      :cantidad       => 2,
      :solo_noche     => false,
      :oro            => 180,
      :frag_vacio     => 25,
      :items          => [],
      :desc           => [
        "El vigía nocturno precisa reservas de combustible.",
        "Los faroles deben resistir las horas más oscuras.",
        "Entrega 2 frascos de aceite sellados."
      ]
    },

    # -------------------------------------------------------------------------
    # MISIÓN 3: Caza de Alimañas Comunes del Camino
    # -------------------------------------------------------------------------
    3 => {
      :titulo         => "Purga de Alimañas Exteriores",
      :rango          => "I",
      :lugar          => "Camino del Bosque / Ruinas",
      :tipo           => :caza,
      :enemigo_id     => 33,           # ID del enemigo común en BD
      :cantidad       => 3,
      :solo_noche     => false,
      :capturable     => true,        # Se puede capturar normalmente
      :oro            => 220,
      :frag_vacio     => 10,
      :items          => [[44, 1]],   # 1 Ceniza de Penitente (Item 44)
      :desc           => [
        "La plaga en los senderos fuera del pueblo sigue creciendo.",
        "Erradica 3 criaturas corruptas que merodean el camino",
        "para asegurar el paso de los viajeros hacia el sur."
      ]
    },

    # -------------------------------------------------------------------------
    # MISIÓN 4: Caza en el Bosque Norte por Región
    # -------------------------------------------------------------------------
    4 => {
      :titulo         => "La Bestia del Bosque Norte",
      :rango          => "I",
      :lugar          => "Bosque del Inicio (Región 2)",
      :tipo           => :caza,
      :enemigo_id     => 100,         # ID del bicho especial en BD
      :cantidad       => 1,
      :solo_con_quest => true,        # Solo sale en Región 2 si juraste la quest
      :solo_noche     => false,
      :capturable     => false,       # Inmune durante la quest
      :oro            => 200,
      :frag_vacio     => 10,
      :items          => [[24, 1]],
      :desc           => [
        "Un ejemplar salvaje merodea la arboleda al norte del pueblo.",
        "Se oculta entre la maleza espesa de la colina.",
        "Patrulla la zona y dale caza."
      ]
    }
  }
end

#==============================================================================
# ■ ContratosManager (Lógica Central y Memoria Interna)
#==============================================================================
module ContratosManager
  @mision_en_combate = nil
  @avisos_pendientes = []

  def self.mision_en_combate; @mision_en_combate; end
  def self.mision_en_combate=(val); @mision_en_combate = val; end

  def self.progreso
    $game_system.contratos_progreso ||= inicializar_datos
  end

  def self.inicializar_datos
    datos = {}
    ContratosConfig::EDICTOS.each_key do |id|
      datos[id] = { :estado => :disponible, :progreso => 0 }
    end
    datos
  end

  def self.activos_count
    progreso.count { |_, v| v[:estado] == :activo || v[:estado] == :cumplido }
  end

  def self.mision_activa?(mision_id)
    datos = progreso[mision_id]
    return false unless datos && datos[:estado] == :activo
    cfg = ContratosConfig::EDICTOS[mision_id]
    return false unless cfg
    if cfg[:solo_noche]
      return false unless $game_switches[ContratosConfig::SWITCH_NOCHE]
    end
    true
  end

  def self.renovar_dia!
    progreso.each do |id, datos|
      if datos[:estado] == :cobrado
        datos[:estado] = :disponible
        datos[:progreso] = 0
      end
    end

    if $game_system && $game_system.eventos_mision_completados
      $game_system.eventos_mision_completados.each do |ubicacion|
        map_id, event_id = ubicacion
        $game_self_switches[[map_id, event_id, "A"]] = false
      end
      $game_system.eventos_mision_completados.clear
    end

    $game_map.need_refresh = true if $game_map
  end

  def self.registrar_muerte_enemigo(enemy_id)
    es_noche = $game_switches[ContratosConfig::SWITCH_NOCHE]

    progreso.each do |id, datos|
      next unless datos[:estado] == :activo
      cfg = ContratosConfig::EDICTOS[id]
      next unless cfg[:tipo] == :caza && cfg[:enemigo_id] == enemy_id
      next if cfg[:solo_noche] && !es_noche

      datos[:progreso] += 1
      if datos[:progreso] >= cfg[:cantidad]
        datos[:progreso] = cfg[:cantidad]
        datos[:estado] = :cumplido

        if $game_map && $game_map.interpreter && $game_map.interpreter.event_id > 0
          $game_system.eventos_mision_completados ||= []
          $game_system.eventos_mision_completados << [$game_map.map_id, $game_map.interpreter.event_id]
        end

        if $game_party.in_battle
          @avisos_pendientes << cfg[:titulo]
        else
          Sound.play_recovery rescue nil
          $game_message.add("\\C[2]◈ EDICTO CUMPLIDO: #{cfg[:titulo]} ◈\\C[0]")
          $game_message.add("Objetivo purgado. Vuelve al tablón de la posada a cobrar.")
        end
      end
    end
  end

  def self.despachar_avisos_mapa
    return if @avisos_pendientes.empty?
    return if $game_message.busy?
    return if $game_map && $game_map.interpreter && $game_map.interpreter.running?

    titulo = @avisos_pendientes.shift
    Sound.play_recovery rescue nil
    $game_message.add("\\C[2]◈ EDICTO CUMPLIDO: #{titulo} ◈\\C[0]")
    $game_message.add("Objetivo purgado. Vuelve al tablón de la posada a cobrar.")
  end

  def self.actualizar_entregas
    progreso.each do |id, datos|
      next unless datos[:estado] == :activo
      cfg = ContratosConfig::EDICTOS[id]
      next unless cfg[:tipo] == :entrega

      item = $data_items[cfg[:item_id]]
      cant = item ? $game_party.item_number(item) : 0
      if cant >= cfg[:cantidad]
        datos[:progreso] = cfg[:cantidad]
        datos[:estado] = :cumplido
      else
        datos[:progreso] = cant
        datos[:estado] = :activo
      end
    end
  end

  def self.bloquea_captura?(enemigo)
    return false unless enemigo

    if @mision_en_combate
      cfg = ContratosConfig::EDICTOS[@mision_en_combate]
      if cfg
        return false if cfg[:capturable] == true
        return true
      end
    end

    ContratosConfig::EDICTOS.each_value do |cfg|
      if cfg[:solo_con_quest] && cfg[:enemigo_id] == enemigo.enemy_id
        return false if cfg[:capturable] == true
        return true
      end
    end

    false
  end

  def self.tropa_permitida_en_encuentro?(troop_id)
    tropa = $data_troops[troop_id]
    return true unless tropa
    enemigos_tropa = tropa.members.map(&:enemy_id)

    ContratosConfig::EDICTOS.each do |id, cfg|
      next unless cfg[:solo_con_quest]
      if cfg[:enemigo_id] && enemigos_tropa.include?(cfg[:enemigo_id])
        estado = progreso[id] ? progreso[id][:estado] : :disponible
        return false unless estado == :activo
      end
    end
    true
  end
end

#==============================================================================
# ■ Integración con el Módulo de Captura
#==============================================================================
if defined?(Captura)
  module Captura
    class << self
      alias sigil_contratos_tasa_base tasa_base
      def tasa_base(enemigo)
        if ContratosManager.bloquea_captura?(enemigo)
          return 0
        end
        sigil_contratos_tasa_base(enemigo)
      end
    end
  end
end

if defined?(MonsterCloner)
  module MonsterCloner
    class << self
      alias sigil_contratos_capturar capturar rescue nil
      def capturar(*args)
        enemigo = $game_troop.members.find { |e| e.alive? } rescue nil
        res = sigil_contratos_capturar(*args)
        if res && res >= 0 && enemigo
          ContratosManager.registrar_muerte_enemigo(enemigo.enemy_id)
        end
        res
      end
    end
  end
end

#==============================================================================
# ■ Game_Event: Detección por Nombre [mision:N] y Registro de Combate
#==============================================================================
class Game_Event < Game_Character
  alias sigil_mision_setup_page_settings setup_page_settings
  def setup_page_settings
    sigil_mision_setup_page_settings
    chequear_presencia_mision_tag
  end

  def chequear_presencia_mision_tag
    nombre = @event ? @event.name.to_s : ""
    if nombre =~ /\[(?:mision|quest|alfa):\s*(\d+)\]/i
      mision_id = $1.to_i
      erase unless ContratosManager.mision_activa?(mision_id)
    end
  end

  alias sigil_mision_start start
  def start
    nombre = @event ? @event.name.to_s : ""
    if nombre =~ /\[(?:mision|quest|alfa):\s*(\d+)\]/i
      ContratosManager.mision_en_combate = $1.to_i
    end
    sigil_mision_start
  end
end

#==============================================================================
# ■ BattleManager: Limpieza al Salir de Batalla
#==============================================================================
class << BattleManager
  alias sigil_contratos_battle_end battle_end
  def battle_end(result)
    ContratosManager.mision_en_combate = nil
    sigil_contratos_battle_end(result)
  end
end

#==============================================================================
# ■ Scene_Map: Despacho de Avisos
#==============================================================================
class Scene_Map < Scene_Base
  alias sigil_contratos_map_update update
  def update
    sigil_contratos_map_update
    ContratosManager.despachar_avisos_mapa
  end
end

#==============================================================================
# ■ Hooks al Reloj y Enemigos
#==============================================================================
class Game_System
  attr_accessor :contratos_progreso
  attr_accessor :eventos_mision_completados

  alias sigil_contratos_avanzar avanzar_tiempo rescue nil
  def avanzar_tiempo
    hora_previa = @hora_actual
    sigil_contratos_avanzar if respond_to?(:sigil_contratos_avanzar)
    if hora_previa != @hora_actual && @hora_actual == ContratosConfig::HORA_NUEVO_DIA
      ContratosManager.renovar_dia!
    end
  end
end

class Game_Enemy < Game_Battler
  alias sigil_contratos_enemy_die die
  def die
    sigil_contratos_enemy_die
    ContratosManager.registrar_muerte_enemigo(self.enemy_id)
  end
end

class Game_Player < Game_Character
  alias sigil_contratos_encounter_ok? encounter_ok?
  def encounter_ok?(encounter)
    return false unless sigil_contratos_encounter_ok?(encounter)
    ContratosManager.tropa_permitida_en_encuentro?(encounter.troop_id)
  end
end

#==============================================================================
# ■ Window_ContratosList
#==============================================================================
class Window_ContratosList < Window_Selectable
  def initialize(x, y, w, h)
    @data = []
    super(x, y, w, h)
    self.opacity = 0
    self.z = 450
    refresh
    select(0)
    activate
  end

  def item; @data[self.index]; end
  def item_height; 58; end

  def refresh
    @data.clear
    ContratosConfig::EDICTOS.each_key do |id|
      @data << id
    end
    create_contents
    draw_all_items
  end

  def item_max; @data ? @data.size : 0; end

  def draw_item(index)
    id = @data[index]
    return unless id
    cfg  = ContratosConfig::EDICTOS[id]
    st   = ContratosManager.progreso[id][:estado]
    rect = item_rect(index)

    c_card_bg = Color.new(20, 24, 30, 255)
    c_border  = (self.index == index) ? Color.new(215, 175, 60, 255) : Color.new(45, 52, 64, 255)

    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, rect.height - 4, c_card_bg)
    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, 1, c_border)
    contents.fill_rect(rect.x + 2, rect.y + rect.height - 3, rect.width - 4, 1, c_border)
    contents.fill_rect(rect.x + 2, rect.y + 2, 1, rect.height - 4, c_border)
    contents.fill_rect(rect.x + rect.width - 3, rect.y + 2, 1, rect.height - 4, c_border)

    contents.font.outline   = true
    contents.font.out_color = Color.new(0, 0, 0, 255)

    contents.font.size = 14
    contents.font.bold = true
    change_color(Color.new(215, 175, 60))
    draw_text(rect.x + 8, rect.y + 5, 45, 22, "[#{cfg[:rango]}]")

    change_color(Color.new(240, 240, 245))
    draw_text(rect.x + 50, rect.y + 5, rect.width - 55, 22, cfg[:titulo])

    contents.font.size = 12
    contents.font.bold = false
    case st
    when :disponible
      change_color(Color.new(160, 215, 160))
      draw_text(rect.x + 10, rect.y + 29, rect.width - 20, 20, "◆ Disponible para jurar")
    when :activo
      change_color(Color.new(245, 155, 65))
      draw_text(rect.x + 10, rect.y + 29, rect.width - 20, 20, "⚠️ En curso...")
    when :cumplido
      change_color(Color.new(120, 240, 140))
      draw_text(rect.x + 10, rect.y + 29, rect.width - 20, 20, "★ ¡LISTO PARA COBRAR!")
    when :cobrado
      change_color(Color.new(125, 135, 145))
      draw_text(rect.x + 10, rect.y + 29, rect.width - 20, 20, "✓ Cumplido en este ciclo")
    end
  end
end

#==============================================================================
# ■ Window_ContratoDetalle
#==============================================================================
class Window_ContratoDetalle < Window_Base
  def initialize(x, y, w, h)
    super(x, y, w, h)
    self.opacity = 0
    self.z = 450
    @edicto_id = nil
  end

  def set_edicto(id)
    return if @edicto_id == id
    @edicto_id = id
    refresh
  end

  def refresh
    contents.clear
    return unless @edicto_id
    cfg  = ContratosConfig::EDICTOS[@edicto_id]
    prog = ContratosManager.progreso[@edicto_id]

    contents.font.outline   = true
    contents.font.out_color = Color.new(0, 0, 0, 255)

    contents.font.size = 16
    contents.font.bold = true
    change_color(Color.new(225, 195, 115))
    draw_text(0, 0, contents_width, 24, "EDICTO INQUISITORIAL — RANGO #{cfg[:rango]}", 1)
    contents.fill_rect(10, 26, contents_width - 20, 1, Color.new(90, 75, 55, 255))

    contents.font.size = 13
    y_pos = 34

    contents.font.bold = true
    change_color(Color.new(180, 150, 85))
    draw_text(8, y_pos, 85, 20, "Objetivo:")
    contents.font.bold = false
    change_color(Color.new(245, 245, 250))
    draw_text(90, y_pos, contents_width - 95, 20, cfg[:titulo])

    y_pos += 22
    contents.font.bold = true
    change_color(Color.new(180, 150, 85))
    draw_text(8, y_pos, 85, 20, "Zona:")
    contents.font.bold = false
    change_color(Color.new(245, 245, 250))
    draw_text(90, y_pos, contents_width - 95, 20, cfg[:lugar])

    y_pos += 22
    contents.font.bold = true
    change_color(Color.new(180, 150, 85))
    draw_text(8, y_pos, 85, 20, "Horario:")
    contents.font.bold = false
    str_h = cfg[:solo_noche] ? "Toque de Queda (19:00 a 06:00)" : "Cualquier Hora"
    change_color(cfg[:solo_noche] ? Color.new(255, 110, 110) : Color.new(140, 215, 240))
    draw_text(90, y_pos, contents_width - 95, 20, str_h)

    y_pos += 26
    contents.fill_rect(10, y_pos, contents_width - 20, 1, Color.new(50, 56, 68, 255))
    y_pos += 8

    contents.font.size = 13
    contents.font.bold = false
    change_color(Color.new(195, 200, 210))
    cfg[:desc].each_with_index do |lin, i|
      draw_text(10, y_pos + (i * 20), contents_width - 20, 20, lin)
    end

    y_pos += (cfg[:desc].size * 20) + 12
    contents.fill_rect(10, y_pos, contents_width - 20, 1, Color.new(50, 56, 68, 255))
    y_pos += 8

    contents.font.bold = true
    change_color(Color.new(180, 150, 85))
    draw_text(8, y_pos, 160, 20, "Progreso de Purga:")

    max_v = cfg[:cantidad] || 1
    act_v = [prog[:progreso], max_v].min
    txt_p = "#{act_v} / #{max_v}"

    col_p = (prog[:estado] == :cumplido || prog[:estado] == :cobrado) ? Color.new(130, 235, 140) : Color.new(245, 160, 75)
    change_color(col_p)
    draw_text(contents_width - 100, y_pos, 90, 20, txt_p, 2)

    y_pos += 22
    bw = contents_width - 20
    contents.fill_rect(10, y_pos, bw, 6, Color.new(25, 30, 38, 255))
    pct = max_v > 0 ? (act_v.to_f / max_v.to_f) : 0.0
    fill_w = (bw * pct).to_i
    if fill_w > 0
      contents.fill_rect(10, y_pos, fill_w, 6, col_p)
      contents.fill_rect(10, y_pos, fill_w, 1, Color.new(255, 255, 255, 100))
    end

    y_pos += 16
    contents.fill_rect(10, y_pos, contents_width - 20, 1, Color.new(90, 75, 55, 255))
    y_pos += 8

    contents.font.size = 14
    contents.font.bold = true
    change_color(Color.new(225, 195, 115))
    draw_text(8, y_pos, contents_width - 16, 22, "Recompensas del Cadalso:")

    y_pos += 24
    recs = []
    recs << sprintf("+%d$ Oro", cfg[:oro]) if cfg[:oro] && cfg[:oro] > 0
    recs << sprintf("+%d Frag. Vacío", cfg[:frag_vacio]) if cfg[:frag_vacio] && cfg[:frag_vacio] > 0

    if cfg[:items]
      cfg[:items].each do |it_d|
        it = $data_items[it_d[0]]
        recs << "+#{it_d[1]} #{it.name}" if it
      end
    end
    if cfg[:armas]
      cfg[:armas].each do |w_d|
        w = $data_weapons[w_d[0]]
        recs << "+#{w_d[1]} #{w.name}" if w
      end
    end
    if cfg[:armaduras]
      cfg[:armaduras].each do |a_d|
        a = $data_armors[a_d[0]]
        recs << "+#{a_d[1]} #{a.name}" if a
      end
    end

    change_color(Color.new(255, 225, 90))
    draw_text(16, y_pos, contents_width - 24, 22, recs.join("   |   "))
  end
end

#==============================================================================
# ■ Scene_TablonContratos
#==============================================================================
class Scene_TablonContratos < Scene_MenuBase
  def start
    super
    ContratosManager.actualizar_entregas
    crear_fondo_gotico
    crear_ventanas
  end

  def crear_fondo_gotico
    @bg_sprite = Sprite.new
    @bg_sprite.z = 400
    @bg_sprite.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    bmp = @bg_sprite.bitmap
    w = Graphics.width; h = Graphics.height

    bmp.fill_rect(0, 0, w, h, Color.new(12, 14, 18, 255))
    c_gold  = Color.new(195, 155, 65, 255)
    c_iron  = Color.new(45, 50, 60, 255)
    c_rivet = Color.new(240, 205, 90, 255)

    bmp.fill_rect(0, 0, w, 3, c_iron); bmp.fill_rect(0, h - 3, w, 3, c_iron)
    bmp.fill_rect(0, 0, 3, h, c_iron); bmp.fill_rect(w - 3, 0, 3, h, c_iron)
    bmp.fill_rect(5, 5, w - 10, 1, c_gold); bmp.fill_rect(5, h - 6, w - 10, 1, c_gold)
    bmp.fill_rect(5, 5, 1, h - 10, c_gold); bmp.fill_rect(w - 6, 5, 1, h - 10, c_gold)

    [[7, 7], [w - 11, 7], [7, h - 11], [w - 11, h - 11]].each do |rx, ry|
      bmp.fill_rect(rx, ry, 4, 4, c_rivet)
      bmp.fill_rect(rx + 1, ry + 1, 2, 2, Color.new(255, 255, 255))
    end

    bmp.font.outline   = true
    bmp.font.out_color = Color.new(0, 0, 0, 255)
    bmp.font.size = 15; bmp.font.bold = true
    bmp.font.color = Color.new(225, 195, 115)
    draw_title = "◈  TABLÓN DE EDICTOS DE LA POSADA  ◈"
    bmp.draw_text(0, 10, w, 22, draw_title, 1)

    bmp.font.size = 11; bmp.font.bold = false
    bmp.font.color = Color.new(165, 175, 185)
    bmp.draw_text(0, 30, w, 18, "Cacerías y encargos diarios renovados al amanecer (06:00 hs)", 1)

    bmp.fill_rect(24, 52, w - 48, 1, Color.new(85, 70, 50, 255))

    bmp.fill_rect(12, h - 30, w - 24, 22, Color.new(18, 22, 28, 255))
    bmp.font.size = 11; bmp.font.color = Color.new(180, 165, 135)
    bmp.draw_text(0, h - 30, w, 22, "[ENTER / C] Aceptar Edicto / Cobrar   |   [ESC / X] Salir del Tablón", 1)
  end

  def crear_ventanas
    w_list = 270
    h_body = Graphics.height - 90
    y_body = 56

    @win_lista = Window_ContratosList.new(12, y_body, w_list, h_body)
    @win_lista.set_handler(:ok,     method(:on_ok))
    @win_lista.set_handler(:cancel, method(:return_scene))

    @win_detalle = Window_ContratoDetalle.new(12 + w_list + 6, y_body, Graphics.width - w_list - 30, h_body)
  end

  def update
    super
    if @win_lista.active && @win_lista.item
      @win_detalle.set_edicto(@win_lista.item)
    end
  end

  def on_ok
    id = @win_lista.item
    return @win_lista.activate unless id
    prog = ContratosManager.progreso[id]
    cfg  = ContratosConfig::EDICTOS[id]

    case prog[:estado]
    when :disponible
      if ContratosManager.activos_count >= ContratosConfig::MAX_ACTIVOS
        Sound.play_buzzer rescue nil
      else
        Sound.play_equip rescue nil
        prog[:estado] = :activo
        ContratosManager.actualizar_entregas if cfg[:tipo] == :entrega
      end
    when :cumplido
      cobrar_recompensa(id, cfg, prog)
    else
      Sound.play_buzzer rescue nil
    end

    @win_lista.refresh
    @win_detalle.refresh
    @win_lista.activate
  end

  def cobrar_recompensa(id, cfg, prog)
    if cfg[:tipo] == :entrega
      item = $data_items[cfg[:item_id]]
      $game_party.lose_item(item, cfg[:cantidad]) if item
    end

    Sound.play_shop rescue nil
    $game_party.gain_gold(cfg[:oro]) if cfg[:oro]
    $game_party.gain_item($data_items[26], cfg[:frag_vacio]) if cfg[:frag_vacio] && cfg[:frag_vacio] > 0

    if cfg[:items]
      cfg[:items].each do |it_d|
        it = $data_items[it_d[0]]
        $game_party.gain_item(it, it_d[1]) if it
      end
    end
    if cfg[:armas]
      cfg[:armas].each do |w_d|
        w = $data_weapons[w_d[0]]
        $game_party.gain_item(w, w_d[1]) if w
      end
    end
    if cfg[:armaduras]
      cfg[:armaduras].each do |a_d|
        a = $data_armors[a_d[0]]
        $game_party.gain_item(a, a_d[1]) if a
      end
    end

    prog[:estado] = :cobrado
  end

  def terminate
    super
    if @bg_sprite
      @bg_sprite.bitmap.dispose if @bg_sprite.bitmap
      @bg_sprite.dispose
      @bg_sprite = nil
    end
  end
end

module TablonContratos
  def self.abrir
    SceneManager.call(Scene_TablonContratos)
  end
end
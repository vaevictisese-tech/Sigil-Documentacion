#==============================================================================
# ■ SISTEMA_MAZMORRA_NODAL (v3.1 - Suministros a Mochila & Persistencia de Antorchas)
#------------------------------------------------------------------------------
# Fecha de actualización: 01/11/2026
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9)
# Resolución: 640 x 480
#
# REGISTRO DE CAMBIOS (v3.1):
# - Suministros directos: Objetos con [suministro] entran al inventario del jugador
#   para poder usarse de inmediato (Aceite, Pociones). Solo Reliquias, Oro y
#   Fragmentos van a la Bolsa bloqueada del Cadalso.
# - Persistencia de Antorchas: DungeonManager recuerda qué antorchas de pared
#   fueron consumidas en cada sala/pasillo para evitar recargas infinitas.
# - Salvoconducto de equipo propio, Teclas [Q]/[W], Mochila Sellada y Peaje.
#==============================================================================
# ■ GUÍA DE ETIQUETAS Y COMANDOS (Notas de eventos y Base de Datos)
#------------------------------------------------------------------------------
# 1. EN LAS PUERTAS DE LAS SALAS:
#    [puerta:norte]  |  [puerta:sur]  |  [puerta:este]  |  [puerta:oeste]
#
# 2. EN LOS EXTREMOS DE LOS PASILLOS:
#    - Pasillo Horizontal:  [pasillo:oeste] (izq)  |  [pasillo:este] (der)
#    - Pasillo Vertical:    [pasillo:norte] (arr)  |  [pasillo:sur] (aba)
#
# 3. EN PORTALES:
#    [portal_centro] -> Vuelve al campamento central (activado tras matar al Élite).
#    [portal_salida] -> Extrae el botín de la bolsa y vuelve al mundo (al vencer Boss).
#
# 4. COMANDOS DE VICTORIA EN COMBATES (Abajo de la batalla):
#    ◆ Llamar script: DungeonManager.limpiar_sala      # Combates comunes
#    ◆ Llamar script: DungeonManager.derrotar_elite    # Élite / Miniboss
#    ◆ Llamar script: DungeonManager.derrotar_boss     # Jefe del Cadalso
#
# 5. COFRES Y RECOMPENSAS EN MAZMORRA:
#    Puedes usar los comandos normales de RPG Maker:
#    "Cambiar Oro", "Cambiar Armas", "Cambiar Armaduras".
#    El script los enviará automáticamente a la Bolsa del Cadalso.
#
# 6. OBJETOS CURATIVOS DE MAZMORRA (En BD -> Pestaña Objetos -> Nota):
#    [suministro]    -> Permite que este objeto se pueda usar adentro de la mazmorra.
#                       (Sin esta etiqueta, las pociones comunes estarán bloqueadas).
#
# 7. INICIAR EXPEDICIÓN (Desde NPC / Monolito en el mundo exterior):
#    DungeonManager.iniciar_expedicion(1)  # Nivel 1 (Pide 1 Sello de Peaje)
#    DungeonManager.iniciar_expedicion(2)  # Nivel 2 (Pide Llave 1)
#    DungeonManager.iniciar_expedicion(3)  # Nivel 3 (Pide Llave 2)
#
# 8. CONTROLES EN EL MAPA DE MAZMORRA:
#    - Tecla [Q]     -> Ocultar / Mostrar Minimapa.
#    - Tecla [W]     -> Abrir la Bolsa del Cadalso.
#    - Tecla [Shift] -> Correr / Desplazamiento rápido normal.
#==============================================================================

module DungeonConfig
  VARIABLE_TIER           = 25
  INTERRUPTOR_SALA_LIMPIA = 26

  NIVELES = {
    1 => {
      :nombre          => "Catacumbas Inferiores",
      :subtitulo       => "ESTRATO I",
      :grid_w          => 5,
      :grid_h          => 5,
      :center_x        => 2,
      :center_y        => 2,
      :min_salas       => 9,
      :max_salas       => 12,
      :dist_boss       => 3,
      :num_elites      => 1,
      :num_altares     => 1,
      :num_tesoros     => 1,
      :item_desbloqueo => 0,
      :mapa_centro     => 22,
      :mapas_combate   => [26],
      :mapas_tesoro    => [27],
      :mapas_altar     => [28],
      :mapa_elite      => 24,
      :mapa_boss       => 29,
      :mapa_ejecutor   => 36
    },
    2 => {
      :nombre          => "Abismo Intermedio",
      :subtitulo       => "ESTRATO II",
      :grid_w          => 6,
      :grid_h          => 6,
      :center_x        => 2,
      :center_y        => 2,
      :min_salas       => 13,
      :max_salas       => 16,
      :dist_boss       => 4,
      :num_elites      => 2,
      :num_altares     => 2,
      :num_tesoros     => 2,
      :item_desbloqueo => 30,
      :mapa_centro     => 22,
      :mapas_combate   => [26],
      :mapas_tesoro    => [27],
      :mapas_altar     => [28],
      :mapa_elite      => 24,
      :mapa_boss       => 29,
      :mapa_ejecutor   => 36
    },
    3 => {
      :nombre          => "Cadalso Superior",
      :subtitulo       => "ESTRATO III",
      :grid_w          => 6,
      :grid_h          => 6,
      :center_x        => 3,
      :center_y        => 3,
      :min_salas       => 17,
      :max_salas       => 21,
      :dist_boss       => 5,
      :num_elites      => 2,
      :num_altares     => 3,
      :num_tesoros     => 3,
      :item_desbloqueo => 31,
      :mapa_centro     => 22,
      :mapas_combate   => [26],
      :mapas_tesoro    => [27],
      :mapas_altar     => [28],
      :mapa_elite      => 24,
      :mapa_boss       => 29,
      :mapa_ejecutor   => 36
    }
  }

  PASILLOS_H = [
    { :id => 23, :spawn_oeste => [2, 6, 6], :spawn_este => [48, 6, 4] },
    { :id => 30, :spawn_oeste => [2, 6, 6], :spawn_este => [22, 6, 4] }
  ]

  PASILLOS_V = [
    { :id => 25, :spawn_norte => [8, 4, 2], :spawn_sur => [8, 46, 8] },
    { :id => 31, :spawn_norte => [8, 3, 2], :spawn_sur => [8, 23, 8] }
  ]

  SALA_SPAWN_DESDE_NORTE = [9, 2, 2]
  SALA_SPAWN_DESDE_SUR   = [9, 12, 8]
  SALA_SPAWN_DESDE_OESTE = [2, 7, 6]
  SALA_SPAWN_DESDE_ESTE  = [17, 7, 4]
  SALA_CENTRO_SPAWN      = [9, 7, 2]

  MINIMAP_VISIBLE_INICIO = true
  MINIMAP_X              = 468
  MINIMAP_Y              = 8
  MINIMAP_W              = 164
  MINIMAP_H              = 174
end

class RPG::Event
  def note; @note || ""; end
end

class RPG::Item < RPG::UsableItem
  def es_objeto_curativo_exterior?
    tiene_cura_pv = effects.any? { |e| e.code == 11 && (e.value1 > 0 || e.value2 > 0) }
    return true if tiene_cura_pv
    tiene_cura_pm = effects.any? { |e| e.code == 12 && (e.value1 > 0 || e.value2 > 0) }
    return true if tiene_cura_pm
    tiene_cura_estado = effects.any? { |e| e.code == 22 }
    return true if tiene_cura_estado
    return true if damage && (damage.type == 3 || damage.type == 4)
    return true if note =~ /\[(?:restaurar_sello|romper_cadalso|absolucion)\]/i
    false
  end

  def permitido_en_mazmorra?
    return true if note =~ /\[(?:suministro|mazmorra)\]/i
    return true if note =~ /\[(?:capsula|sigil)\]/i || name =~ /sigil|capsula/i
    return true unless es_objeto_curativo_exterior?
    false
  end
end

class DungeonRoom
  attr_accessor :x, :y, :tipo, :visitada, :limpia, :conexiones, :distancia_inicio
  attr_accessor :mapa_id, :altar_tipo, :altar_usado

  def initialize(x, y)
    @x = x; @y = y; @tipo = :combate; @mapa_id = nil; @visitada = false
    @limpia = false; @distancia_inicio = 0; @conexiones = {}
    @altar_tipo = nil; @altar_usado = false
  end

  def id_str; "#{@x}_#{@y}"; end
  def extremo?; @conexiones.keys.size == 1; end

  def asignar_mapa(tier_data)
    case @tipo
    when :inicio  then @mapa_id = tier_data[:mapa_centro]
    when :elite   then m = tier_data[:mapa_elite];  @mapa_id = m.is_a?(Array) ? m.sample : m
    when :boss    then m = tier_data[:mapa_boss];   @mapa_id = m.is_a?(Array) ? m.sample : m
    when :altar   then m = tier_data[:mapas_altar];  @mapa_id = m.is_a?(Array) ? m.sample : m
    when :tesoro  then m = tier_data[:mapas_tesoro]; @mapa_id = m.is_a?(Array) ? m.sample : m
    when :ejecutor  then @mapa_id = tier_data[:mapa_ejecutor] || 36 
    else               m = tier_data[:mapas_combate];@mapa_id = m.is_a?(Array) ? m.sample : m
    end
  end
end

class DungeonHallway
  attr_accessor :orientacion, :limpio, :visitado, :template
  attr_accessor :sala_norte, :sala_sur, :sala_este, :sala_oeste

  def initialize(sala_1, sala_2, orientacion)
    @orientacion = orientacion; @limpio = false; @visitado = false
    if orientacion == :horizontal
      @template = DungeonConfig::PASILLOS_H.sample
      if sala_1.x < sala_2.x
        @sala_oeste = sala_1; @sala_este = sala_2
      else
        @sala_oeste = sala_2; @sala_este = sala_1
      end
    else
      @template = DungeonConfig::PASILLOS_V.sample
      if sala_1.y < sala_2.y
        @sala_norte = sala_1; @sala_sur = sala_2
      else
        @sala_norte = sala_2; @sala_sur = sala_1
      end
    end
  end

  def mapa_id; @template[:id]; end

  def conecta?(ra, rb)
    (@sala_oeste == ra && @sala_este == rb) || (@sala_oeste == rb && @sala_este == ra) ||
    (@sala_norte == ra && @sala_sur == rb)  || (@sala_norte == rb && @sala_sur == ra)
  end

  def sala_en(extremo)
    case extremo
    when :norte then @sala_norte
    when :sur   then @sala_sur
    when :este  then @sala_este
    when :oeste then @sala_oeste
    end
  end
end

class DungeonGraph
  attr_reader :grid, :rooms, :hallways, :room_boss, :rooms_elite, :room_inicio, :tier_data

  def initialize(tier_id = 1)
    @tier_id = tier_id
    @tier_data = DungeonConfig::NIVELES[tier_id] || DungeonConfig::NIVELES[1]
    @grid = {}; @rooms = []; @hallways = []; @rooms_elite = []
  end

  def generate
    intentos = 0
    loop do
      intentos += 1
      @grid.clear; @rooms.clear; @hallways.clear; @rooms_elite.clear

      cx = @tier_data[:center_x]; cy = @tier_data[:center_y]
      @room_inicio = DungeonRoom.new(cx, cy)
      @room_inicio.tipo = :inicio; @room_inicio.visitada = true; @room_inicio.limpia = true
      add_room(@room_inicio)

      construir_arbol
      calcular_distancias

      dist_minima = (intentos > 60) ? [@tier_data[:dist_boss] - 1, 2].max : @tier_data[:dist_boss]
      candidatos_boss = @rooms.select { |r| r != @room_inicio && r.extremo? && r.distancia_inicio >= dist_minima }
      next if candidatos_boss.empty?

      candidatos_boss.sort_by! { |r| -r.distancia_inicio }
      @room_boss = candidatos_boss.first
      @room_boss.tipo = :boss

      candidatos_elite = @rooms.select { |r| r != @room_inicio && r != @room_boss && r.extremo? }
      num_elites = @tier_data[:num_elites] || 1
      num_elites.times do
        break if candidatos_elite.empty?
        elite = candidatos_elite.delete(candidatos_elite.sample)
        if elite
          elite.tipo = :elite
          @rooms_elite << elite
        end
      end

      asignar_especiales
      @rooms.each { |r| r.asignar_mapa(@tier_data) }
      break
    end
  end

  def add_room(room); @grid[room.id_str] = room; @rooms << room; end
  def room_at(x, y); @grid["#{x}_#{y}"]; end
  def hallway_between(ra, rb); @hallways.find { |h| h.conecta?(ra, rb) }; end

  private

  def construir_arbol
    gw = @tier_data[:grid_w]; gh = @tier_data[:grid_h]
    rango = @tier_data[:max_salas] - @tier_data[:min_salas] + 1
    total = @tier_data[:min_salas] + rand(rango)

    frontera = [@room_inicio]
    direcciones = [[0, -1, :norte, :sur], [0, 1, :sur, :norte], [1, 0, :este, :oeste], [-1, 0, :oeste, :este]]

    while @rooms.size < total && !frontera.empty?
      origen = frontera.sample
      dirs = direcciones.shuffle
      extendida = false

      dirs.each do |dx, dy, dir_hacia, dir_vuelta|
        nx = origen.x + dx; ny = origen.y + dy
        next if nx < 0 || nx >= gw || ny < 0 || ny >= gh || room_at(nx, ny)

        nueva_sala = DungeonRoom.new(nx, ny)
        add_room(nueva_sala)

        origen.conexiones[dir_hacia] = nueva_sala
        nueva_sala.conexiones[dir_vuelta] = origen
        orientacion = (dx != 0) ? :horizontal : :vertical
        @hallways << DungeonHallway.new(origen, nueva_sala, orientacion)

        frontera << nueva_sala
        extendida = true
        break
      end
      frontera.delete(origen) if !extendida && origen.conexiones.size >= 4
    end
  end

  def calcular_distancias
    cola = [@room_inicio]; visitados = { @room_inicio => 0 }
    until cola.empty?
      actual = cola.shift; d = visitados[actual]
      actual.distancia_inicio = d
      actual.conexiones.values.each do |vecina|
        unless visitados.key?(vecina)
          visitados[vecina] = d + 1
          cola << vecina
        end
      end
    end
  end

  def asignar_especiales
    disponibles = @rooms.select { |r| r.tipo == :combate && r != @room_inicio }
    return if disponibles.empty?

    if @tier_data[:mapa_ejecutor] && !disponibles.empty?
      verdugo = disponibles.delete(disponibles.sample)
      if verdugo
        verdugo.tipo = :ejecutor
        verdugo.limpia = true
        @room_ejecutor = verdugo
      end
    end

    (@tier_data[:num_altares] || 1).times do
      break if disponibles.empty?
      altar = disponibles.delete(disponibles.sample)
      if altar
        altar.tipo = :altar
        altar.limpia = true
      end
    end

    (@tier_data[:num_tesoros] || 1).times do
      break if disponibles.empty?
      tesoro = disponibles.delete(disponibles.sample)
      if tesoro
        tesoro.tipo = :tesoro
        tesoro.limpia = true
      end
    end
  end
end

#==============================================================================
# ■ DungeonManager (Controlador Global con Bolsa, Suministros y Antorchas)
#==============================================================================
module DungeonManager
  @graph = nil
  @current_room = nil
  @current_hallway = nil
  @nivel_actual = 1
  @retorno_mapa_id = 1
  @retorno_x = 0
  @retorno_y = 0
  @minimap_enabled = DungeonConfig::MINIMAP_VISIBLE_INICIO

  @bolsa_oro = 0
  @bolsa_fragmentos = 0
  @bolsa_items = []
  @extrayendo_botin = false
  @antorchas_usadas = []

  def self.graph; @graph; end
  def self.current_room; @current_room; end
  def self.current_hallway; @current_hallway; end
  def self.nivel_actual; @nivel_actual; end
  def self.minimap_enabled; @minimap_enabled; end
  def self.extrayendo_botin?; @extrayendo_botin ||= false; end

  def self.en_mazmorra?
    return false if @graph.nil?
    return false unless $game_map && $game_map.map_id > 0
    mapa_actual_es_de_mazmorra?
  end

  def self.mapa_actual_es_de_mazmorra?
    return false unless $game_map
    m_id = $game_map.map_id
    return true if DungeonConfig::PASILLOS_H.any? { |p| p[:id] == m_id }
    return true if DungeonConfig::PASILLOS_V.any? { |p| p[:id] == m_id }
    DungeonConfig::NIVELES.each_value do |n|
      return true if n[:mapa_centro] == m_id
      return true if n[:mapa_boss] == m_id
      return true if n[:mapa_elite] == m_id
      return true if n[:mapa_ejecutor] == m_id
      return true if Array(n[:mapas_combate]).include?(m_id)
      return true if Array(n[:mapas_tesoro]).include?(m_id)
      return true if Array(n[:mapas_altar]).include?(m_id)
    end
    false
  end

  def self.bolsa_oro; @bolsa_oro ||= 0; end
  def self.bolsa_fragmentos; @bolsa_fragmentos ||= 0; end
  def self.bolsa_items; @bolsa_items ||= []; end

  # Persistencia de Antorchas de Pared
  def self.clave_antorcha_actual(event_id)
    zona_id = @current_room ? @current_room.id_str : (@current_hallway ? @current_hallway.object_id.to_s : "test")
    "#{zona_id}_#{event_id}"
  end

  def self.antorcha_usada?(clave)
    @antorchas_usadas ||= []
    @antorchas_usadas.include?(clave)
  end

  def self.marcar_antorcha_usada(clave)
    @antorchas_usadas ||= []
    @antorchas_usadas << clave
  end

  def self.toggle_minimapa
    @minimap_enabled = !@minimap_enabled
    Sound.play_cursor rescue nil
  end

  def self.nivel_referencia_expedicion
    @nivel_referencia_expedicion ||= begin
      niveles = $game_party ? $game_party.all_members.map(&:level) : [1]
      niveles.empty? ? 1 : niveles.max
    end
  end

  def self.agregar_oro_bolsa(cant)
    @bolsa_oro ||= 0
    @bolsa_oro += cant
  end

  def self.agregar_fragmentos_bolsa(cant)
    @bolsa_fragmentos ||= 0
    @bolsa_fragmentos += cant
  end

  def self.agregar_item_bolsa(item, cant = 1)
    return unless item
    @bolsa_items ||= []
    existente = @bolsa_items.find { |it, _| it == item }
    if existente
      existente[1] += cant
    else
      @bolsa_items << [item, cant]
    end
  end

  def self.vaciar_bolsa_por_derrota
    @bolsa_oro = 0
    @bolsa_fragmentos = 0
    @bolsa_items = []
    @antorchas_usadas = []
  end

  def self.extraer_botin_a_inventario
    @extrayendo_botin = true
    total_oro = @bolsa_oro || 0
    total_frag = @bolsa_fragmentos || 0
    items_extraidos = @bolsa_items ? @bolsa_items.dup : []

    $game_party.gain_gold(total_oro) if total_oro > 0

    if total_frag > 0 && defined?(AltarConfig::ITEM_FRAGMENTO_ID) && AltarConfig::ITEM_FRAGMENTO_ID > 0
      frag_item = $data_items[AltarConfig::ITEM_FRAGMENTO_ID]
      $game_party.gain_item(frag_item, total_frag) if frag_item
    end

    items_extraidos.each do |it, cant|
      $game_party.gain_item(it, cant)
    end

    vaciar_bolsa_por_derrota
    @extrayendo_botin = false
    [total_oro, total_frag, items_extraidos]
  end

  def self.nivel_desbloqueado?(nivel)
    cfg = DungeonConfig::NIVELES[nivel]
    return false unless cfg
    req = cfg[:item_desbloqueo]
    return true if req == 0
    $game_party.has_item?($data_items[req])
  end

  def self.iniciar_expedicion(nivel = 1)
    cfg = DungeonConfig::NIVELES[nivel]
    unless cfg
      $game_message.add("Ese estrato no existe.")
      return
    end

    if !nivel_desbloqueado?(nivel)
      item_name = $data_items[cfg[:item_desbloqueo]] ? $data_items[cfg[:item_desbloqueo]].name : "un orbe sellado"
      $game_message.add("El acceso al estrato #{nivel} está sellado.")
      $game_message.add("Se requiere poseer: #{item_name}.")
      return
    end

    if nivel == 1
      candidatos = $game_party.all_members.compact.select do |m|
        s = m.respond_to?(:sellos_actuales) ? m.sellos_actuales : 3
        s >= 2
      end

      if candidatos.empty?
        Sound.play_buzzer rescue nil
        $game_message.add("El umbral del Estrato I exige un Peaje de Sangre.")
        $game_message.add("Ningún monstruo de tu equipo posee 2 o más Sellos para pagar.")
        $game_message.add("El Cadalso no acepta almas al borde de la muerte.")
        return
      end

      SceneManager.call(Scene_PeajeSangre)
      return
    end

    consumar_entrada_mazmorra(nivel)
  end

  def self.consumar_entrada_mazmorra(nivel)
    @nivel_actual = nivel
    $game_variables[DungeonConfig::VARIABLE_TIER] = nivel if DungeonConfig::VARIABLE_TIER > 0

    niveles = $game_party ? $game_party.all_members.map(&:level) : [1]
    @nivel_referencia_expedicion = niveles.empty? ? 1 : niveles.max

    @retorno_mapa_id = $game_map.map_id
    @retorno_x = $game_player.x
    @retorno_y = $game_player.y

    vaciar_bolsa_por_derrota

    @graph = DungeonGraph.new(nivel)
    @graph.generate
    @current_room = @graph.room_inicio
    @current_hallway = nil

    actualizar_switch_sala
    c = DungeonConfig::SALA_CENTRO_SPAWN
    transferir(@current_room.mapa_id, c[0], c[1], c[2])
  end

  def self.elites_totales_count; @graph ? @graph.rooms_elite.size : 0; end
  def self.elites_derrotados_count; @graph ? @graph.rooms_elite.count { |r| r.limpia } : 0; end
  def self.elites_vencidos?; @graph ? elites_derrotados_count >= elites_totales_count : true; end

  def self.limpiar_sala
    return unless @current_room
    @current_room.limpia = true
    actualizar_switch_sala
  end

  def self.derrotar_elite
    return unless @current_room && @current_room.tipo == :elite
    @current_room.limpia = true
    actualizar_switch_sala
    Sound.play_recovery rescue nil
    v = elites_derrotados_count; t = elites_totales_count
    $game_message.add("¡El alma del Élite ha sido purgada! (#{v}/#{t} Élites)")
    $game_message.add("La runa de retorno al centro se ha encendido.")
    if elites_vencidos?
      $game_message.add("¡Un estruendo sacude la mazmorra!")
      $game_message.add("Las runas del Cadalso se quiebran. El paso al Jefe está abierto.")
    end
  end

  def self.derrotar_boss
    return unless @current_room && @current_room.tipo == :boss
    @current_room.limpia = true
    actualizar_switch_sala
    Sound.play_recovery rescue nil
    $game_message.add("¡El Señor del Cadalso ha caído!")
    $game_message.add("El portal de extracción hacia el exterior ha despertado.")
  end

  def self.actualizar_switch_sala
    if DungeonConfig::INTERRUPTOR_SALA_LIMPIA > 0
      estado = @current_room ? @current_room.limpia : false
      $game_switches[DungeonConfig::INTERRUPTOR_SALA_LIMPIA] = estado
    end
  end

  def self.camino_abierto?(direccion)
    return false unless @current_room
    @current_room.conexiones.key?(direccion)
  end

  def self.cruzar_puerta(direccion)
    return unless @current_room

    if !@current_room.limpia && [:combate, :elite, :boss].include?(@current_room.tipo)
      $game_message.add("Un cerco rúnico hostil bloquea la salida.")
      $game_message.add("Debes purgar al enemigo de la sala antes de continuar.")
      return
    end

    destino = @current_room.conexiones[direccion]
    if destino.nil?
      $game_message.add("El paso está bloqueado por piedra sellada.")
      return
    end

    if destino == @graph.room_boss && !elites_vencidos?
      # --- LÍNEA NUEVA: Revela la sala del Boss en el minimapa ---
      destino.visitada = true
      hallway = @graph.hallway_between(@current_room, destino)
      hallway.visitado = true if hallway
      # -----------------------------------------------------------
      v = elites_derrotados_count; t = elites_totales_count
      $game_message.add("Un sello carmesí impenetrable bloquea el Cadalso.")
      $game_message.add("Debes purgar a todos los Élites primero (#{v}/#{t} eliminados).")
      return
    end

    hallway = @graph.hallway_between(@current_room, destino)
    return unless hallway
    
@current_room = nil 
    @current_hallway = hallway
    @current_hallway.visitado = true

    tpl = hallway.template
    case direccion
    when :este  then transferir(hallway.mapa_id, tpl[:spawn_oeste][0], tpl[:spawn_oeste][1], tpl[:spawn_oeste][2])
    when :oeste then transferir(hallway.mapa_id, tpl[:spawn_este][0],  tpl[:spawn_este][1],  tpl[:spawn_este][2])
    when :sur   then transferir(hallway.mapa_id, tpl[:spawn_norte][0], tpl[:spawn_norte][1], tpl[:spawn_norte][2])
    when :norte then transferir(hallway.mapa_id, tpl[:spawn_sur][0],   tpl[:spawn_sur][1],   tpl[:spawn_sur][2])
    end
  end

  def self.salir_pasillo(extremo)
    return unless @current_hallway
    sala_objetivo = @current_hallway.sala_en(extremo)
    return unless sala_objetivo

    if sala_objetivo == @graph.room_boss && !elites_vencidos?
      sala_objetivo.visitada = true # <-- Añade esta línea
      $game_message.add("El sello del Cadalso permanece cerrado.")
      return
    end

    @current_room = sala_objetivo
    @current_room.visitada = true
    @current_hallway = nil
    actualizar_switch_sala

    coords = case extremo
             when :oeste then DungeonConfig::SALA_SPAWN_DESDE_ESTE
             when :este  then DungeonConfig::SALA_SPAWN_DESDE_OESTE
             when :norte then DungeonConfig::SALA_SPAWN_DESDE_SUR
             when :sur   then DungeonConfig::SALA_SPAWN_DESDE_NORTE
             else DungeonConfig::SALA_CENTRO_SPAWN
             end

    transferir(sala_objetivo.mapa_id, coords[0], coords[1], coords[2])
  end

  def self.usar_portal_centro
    return unless @graph
    if @current_room && @current_room.tipo == :elite && !@current_room.limpia
      $game_message.add("La runa de retorno está apagada.")
      $game_message.add("Debes destruir al Élite para despertar el portal.")
      return
    end

    $game_message.add("La runa de retorno despierta. Eres transportado al campamento central.")
    @current_room = @graph.room_inicio
    @current_hallway = nil
    actualizar_switch_sala
    c = DungeonConfig::SALA_CENTRO_SPAWN
    transferir(@current_room.mapa_id, c[0], c[1], c[2])
  end

  def self.usar_portal_salida
    if @current_room && @current_room.tipo == :boss && !@current_room.limpia
      $game_message.add("El umbral del Cadalso está sellado.")
      $game_message.add("Debes vencer al Gran Jefe para abrir la salida.")
      return
    end

    oro, frags, reliquias = extraer_botin_a_inventario
    Sound.play_shop rescue nil

    $game_message.add("¡HAS ESCAPADO CON VIDA DEL CADALSO!")
    $game_message.add("El botín de la bolsa se transfiere a tus arcas:")
    $game_message.add(sprintf("Oro: +%d$  |  Fragmentos: +%d", oro, frags)) if oro > 0 || frags > 0
    if reliquias.any?
      nombres = reliquias.map { |it, c| "#{it.name} (x#{c})" }.join(", ")
      $game_message.add("Reliquias: #{nombres}")
    end

    @graph = nil
    @current_room = nil
    @current_hallway = nil
    transferir(@retorno_mapa_id, @retorno_x, @retorno_y, 2)
  end

  private

  def self.transferir(map_id, x, y, dir = 2)
    $game_player.reserve_transfer(map_id, x, y, dir)
  end
end

#==============================================================================
# ■ Mochila Sellada (Bloqueo en Menú y Batalla)
#==============================================================================
class Game_BattlerBase
  alias sigil_dungeon_usable? usable?
  def usable?(item)
    return false unless item
    if defined?(DungeonManager) && DungeonManager.en_mazmorra? && item.is_a?(RPG::Item)
      return false unless item.permitido_en_mazmorra?
    end
    sigil_dungeon_usable?(item)
  end
end

#==============================================================================
# ■ Desvío de Botín a la Bolsa (Los Suministros van directo al Jugador)
#==============================================================================
class Game_Party < Game_Unit
  attr_accessor :swapping_equip

  alias sigil_dungeon_party_usable? usable?
  def usable?(item)
    return false unless item
    if defined?(DungeonManager) && DungeonManager.en_mazmorra? && item.is_a?(RPG::Item)
      return false unless item.permitido_en_mazmorra?
    end
    sigil_dungeon_party_usable?(item)
  end

  alias sigil_dungeon_party_gain_gold gain_gold
  def gain_gold(amount)
    if amount > 0 && defined?(DungeonManager) && DungeonManager.en_mazmorra? && !DungeonManager.extrayendo_botin?
      DungeonManager.agregar_oro_bolsa(amount)
      return
    end
    sigil_dungeon_party_gain_gold(amount)
  end

  alias sigil_dungeon_party_gain_item gain_item
  def gain_item(item, amount, include_equip = false)
    es_cambio_equipo = @swapping_equip || (defined?(SceneManager) && SceneManager.scene_is?(Scene_Equip))

    # REGLA: Los objetos [suministro] VAN DIRECTO AL JUGADOR para usarlos en mazmorra
    es_suministro_usable = item && item.is_a?(RPG::Item) && (item.note =~ /\[suministro\]/i)

    if amount > 0 && item && defined?(DungeonManager) && DungeonManager.en_mazmorra? &&
       !DungeonManager.extrayendo_botin? && !es_cambio_equipo && !es_suministro_usable
      DungeonManager.agregar_item_bolsa(item, amount)
      return
    end
    sigil_dungeon_party_gain_item(item, amount, include_equip)
  end
end

class Game_Actor < Game_Battler
  alias sigil_dungeon_swap_change_equip change_equip
  def change_equip(slot_id, item)
    $game_party.swapping_equip = true if $game_party
    sigil_dungeon_swap_change_equip(slot_id, item)
  ensure
    $game_party.swapping_equip = false if $game_party
  end
end

class << BattleManager
  alias sigil_dungeon_gain_drop_items gain_drop_items
  def gain_drop_items
    if defined?(DungeonManager) && DungeonManager.en_mazmorra?
      $game_troop.make_drop_items.each do |item|
        # Suministros a la mano, el resto a la bolsa
        if item.is_a?(RPG::Item) && item.note =~ /\[suministro\]/i
          $game_party.gain_item(item, 1)
        else
          DungeonManager.agregar_item_bolsa(item, 1)
        end
      end
      return
    end
    sigil_dungeon_gain_drop_items
  end
end

#==============================================================================
# ■ Scene_PeajeSangre
#==============================================================================
class Scene_PeajeSangre < Scene_MenuBase
  def start
    super
    create_gothic_background
    create_party_window
  end

  def create_gothic_background
    @bg_sprite = Sprite.new
    @bg_sprite.z = 400
    @bg_sprite.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    bmp = @bg_sprite.bitmap
    w = Graphics.width; h = Graphics.height

    bmp.fill_rect(0, 0, w, h, Color.new(12, 14, 18, 255))
    c_red = Color.new(205, 45, 55, 255)

    bmp.fill_rect(0, 0, w, 3, c_red); bmp.fill_rect(0, h - 3, w, 3, c_red)
    bmp.fill_rect(0, 0, 3, h, c_red); bmp.fill_rect(w - 3, 0, 3, h, c_red)

    bmp.font.size = 15; bmp.font.bold = true
    bmp.font.color = Color.new(255, 120, 120)
    bmp.draw_text(0, 12, w, 22, "◈  PEAJE DE SANGRE - ESTRATO I  ◈", 1)

    bmp.font.size = 12; bmp.font.bold = false
    bmp.font.color = Color.new(200, 205, 220)
    bmp.draw_text(0, 32, w, 20, "El umbral exige 1 Sello de vida para abrirse. Elige qué monstruo lo entrega.", 1)

    bmp.fill_rect(24, 56, w - 48, 1, Color.new(90, 35, 45, 255))
    bmp.fill_rect(12, h - 30, w - 24, 22, Color.new(18, 22, 28, 255))
    bmp.font.size = 11; bmp.font.color = Color.new(180, 165, 135)
    bmp.draw_text(0, h - 30, w, 22, "[ENTER / C] Pagar Peaje y Entrar   |   [ESC / X] Cancelar", 1)
  end

  def create_party_window
    @party_window = Window_AltarParty.new(16, 64, Graphics.width - 32, Graphics.height - 102)
    @party_window.set_handler(:ok,     method(:on_monster_ok))
    @party_window.set_handler(:cancel, method(:return_scene))
  end

  def on_monster_ok
    actor = @party_window.current_actor
    return unless actor

    sellos = actor.respond_to?(:sellos_actuales) ? actor.sellos_actuales : 3
    if sellos < 2
      Sound.play_buzzer rescue nil
      @party_window.activate
      return
    end

    actor.perder_sello! if actor.respond_to?(:perder_sello!)
    Sound.play_actor_damage rescue nil

    $game_message.add("¡El umbral del Cadalso bebe la sangre de #{actor.name}!")
    $game_message.add("#{actor.name} entregó 1 Sello de vida (#{actor.sellos_actuales} restantes).")
    $game_message.add("Las puertas del Estrato I se abren...")

    return_scene
    DungeonManager.consumar_entrada_mazmorra(1)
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

#==============================================================================
# ■ Scene_BolsaExpedicion
#==============================================================================
class Scene_BolsaExpedicion < Scene_MenuBase
  def start
    super
    create_gothic_background
    create_items_window
  end

  def create_gothic_background
    @bg_sprite = Sprite.new
    @bg_sprite.z = 400
    @bg_sprite.bitmap = Bitmap.new(Graphics.width, Graphics.height)
    bmp = @bg_sprite.bitmap
    w = Graphics.width; h = Graphics.height

    bmp.fill_rect(0, 0, w, h, Color.new(12, 14, 18, 255))
    c_gold = Color.new(195, 155, 65, 255); c_iron = Color.new(45, 50, 60, 255); c_rivet = Color.new(240, 205, 90, 255)

    bmp.fill_rect(0, 0, w, 3, c_iron); bmp.fill_rect(0, h - 3, w, 3, c_iron)
    bmp.fill_rect(0, 0, 3, h, c_iron); bmp.fill_rect(w - 3, 0, 3, h, c_iron)
    bmp.fill_rect(5, 5, w - 10, 1, c_gold); bmp.fill_rect(5, h - 6, w - 10, 1, c_gold)
    bmp.fill_rect(5, 5, 1, h - 10, c_gold); bmp.fill_rect(w - 6, 5, 1, h - 10, c_gold)

    [[7, 7], [w - 11, 7], [7, h - 11], [w - 11, h - 11]].each do |rx, ry|
      bmp.fill_rect(rx, ry, 4, 4, c_rivet); bmp.fill_rect(rx + 1, ry + 1, 2, 2, Color.new(255, 255, 255))
    end

    bmp.font.size = 15; bmp.font.bold = true
    bmp.font.color = Color.new(225, 195, 115)
    bmp.draw_text(0, 10, w, 22, "■  BOLSA DEL CADALSO (BOTÍN EN RIESGO)  ■", 1)

    oro = DungeonManager.bolsa_oro
    frags = DungeonManager.bolsa_fragmentos
    bmp.font.size = 12; bmp.font.bold = false
    bmp.font.color = Color.new(245, 215, 75)
    bmp.draw_text(24, 32, 200, 20, sprintf("Oro Retenido: +%d$", oro), 0)

    bmp.font.color = Color.new(205, 95, 245)
    bmp.draw_text(240, 32, 220, 20, sprintf("Fragmentos del Vacío: +%d", frags), 0)

    bmp.font.color = Color.new(225, 80, 80)
    bmp.draw_text(w - 200, 32, 175, 20, "[SE PIERDE SI CAES]", 2)

    bmp.fill_rect(24, 54, w - 48, 1, Color.new(85, 70, 50, 255))
    bmp.fill_rect(12, h - 30, w - 24, 22, Color.new(18, 22, 28, 255))
    bmp.font.size = 11; bmp.font.color = Color.new(180, 165, 135)
    bmp.draw_text(0, h - 30, w, 22, "[ESC / X] Cerrar Bolsa   |   El botín solo se extrae al derrotar al Jefe", 1)
  end

  def create_items_window
    @items_window = Window_BolsaExpedicionList.new(16, 60, Graphics.width - 32, Graphics.height - 96)
    @items_window.set_handler(:cancel, method(:return_scene))
    @items_window.activate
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

class Window_BolsaExpedicionList < Window_Selectable
  def initialize(x, y, w, h)
    @data = DungeonManager.bolsa_items || []
    super(x, y, w, h)
    self.z = 450; self.opacity = 0; select(0); refresh
  end

  def item_max; @data.empty? ? 1 : @data.size; end
  def item_height; 54; end

  def draw_item(index)
    rect = item_rect(index)
    if @data.empty?
      contents.font.size = 13; contents.font.bold = false
      change_color(Color.new(140, 150, 165))
      draw_text(rect.x, rect.y + 14, rect.width, 24, "La bolsa del Cadalso está vacía. Explora cofres y derrota alimañas.", 1)
      return
    end

    item_data = @data[index]
    return unless item_data
    item, cant = item_data

    c_card_bg = Color.new(20, 24, 30, 255)
    c_border = (self.index == index) ? Color.new(215, 175, 60, 255) : Color.new(45, 52, 64, 255)

    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, rect.height - 4, c_card_bg)
    contents.fill_rect(rect.x + 2, rect.y + 2, rect.width - 4, 1, c_border)
    contents.fill_rect(rect.x + 2, rect.y + rect.height - 3, rect.width - 4, 1, c_border)
    contents.fill_rect(rect.x + 2, rect.y + 2, 1, rect.height - 4, c_border)
    contents.fill_rect(rect.x + rect.width - 3, rect.y + 2, 1, rect.height - 4, c_border)

    contents.font.size = 13; contents.font.bold = true
    draw_item_name(item, rect.x + 8, rect.y + 4, true, 230)

    change_color(Color.new(245, 215, 75))
    draw_text(rect.x + 245, rect.y + 4, 60, 20, "x#{cant}")

    cat_txt = if item.is_a?(RPG::Weapon)
                "[RELIQUIA - TORMENTO]"
              elsif item.is_a?(RPG::Armor)
                item.etype_id == 4 ? "[RELIQUIA - TALISMÁN]" : "[RELIQUIA - MORTAJA]"
              else
                "[BOTÍN DE EXTRACCIÓN]"
              end

    contents.font.size = 11
    change_color(Color.new(120, 205, 235))
    draw_text(rect.x + 315, rect.y + 4, 180, 20, cat_txt)

    change_color(Color.new(235, 140, 50))
    draw_text(rect.x + rect.width - 150, rect.y + 4, 140, 20, "[BLOQUEADO]", 2)

    contents.font.size = 11; contents.font.bold = false
    change_color(Color.new(165, 175, 185))
    draw_text(rect.x + 10, rect.y + 26, rect.width - 20, 20, item.description)
  end
end

class Sprite_DungeonMinimap < Sprite
  def initialize(viewport = nil)
    super(viewport)
    self.x = DungeonConfig::MINIMAP_X; self.y = DungeonConfig::MINIMAP_Y; self.z = 200
    @w = DungeonConfig::MINIMAP_W; @h = DungeonConfig::MINIMAP_H
    self.bitmap = Bitmap.new(@w, @h)
    @pulse_frame = 0; @last_sig = nil; refrescar_completo
  end

  def update
    super
    return unless visible
    @pulse_frame += 1
    if @pulse_frame % 3 == 0 || @last_sig != signature
      @last_sig = signature; refrescar_completo
    end
  end

  def signature
    g = DungeonManager.graph
    return nil unless g
    [DungeonManager.current_room ? DungeonManager.current_room.id_str : nil,
     DungeonManager.current_hallway ? DungeonManager.current_hallway.object_id : nil,
     DungeonManager.elites_derrotados_count,
     g.rooms.count { |r| r.visitada },
     (@pulse_frame / 4) % 10]
  end

  def refrescar_completo
    self.bitmap.clear
    g = DungeonManager.graph
    return unless g && DungeonManager.minimap_enabled

    c_fondo = Color.new(12, 14, 18, 255); c_iron = Color.new(45, 50, 60, 255); c_gold = Color.new(190, 150, 65, 255); c_rivet = Color.new(240, 205, 90, 255)

    self.bitmap.fill_rect(0, 0, @w, @h, c_fondo)
    self.bitmap.fill_rect(0, 0, @w, 2, c_iron); self.bitmap.fill_rect(0, @h - 2, @w, 2, c_iron)
    self.bitmap.fill_rect(0, 0, 2, @h, c_iron); self.bitmap.fill_rect(@w - 2, 0, 2, @h, c_iron)
    self.bitmap.fill_rect(3, 3, @w - 6, 1, c_gold); self.bitmap.fill_rect(3, @h - 4, @w - 6, 1, c_gold)
    self.bitmap.fill_rect(3, 3, 1, @h - 6, c_gold); self.bitmap.fill_rect(@w - 4, 3, 1, @h - 6, c_gold)

    [[4, 4], [@w - 7, 4], [4, @h - 7], [@w - 7, @h - 7]].each do |rx, ry|
      self.bitmap.fill_rect(rx, ry, 3, 3, c_rivet); self.bitmap.fill_rect(rx + 1, ry + 1, 1, 1, Color.new(255, 255, 255))
    end

    self.bitmap.font.size = 12; self.bitmap.font.bold = true
    self.bitmap.font.color = Color.new(215, 185, 110)
    sub = g.tier_data[:subtitulo] || "CATACUMBAS"
    self.bitmap.draw_text(6, 6, @w - 12, 14, sub, 1)
    self.bitmap.fill_rect(16, 21, @w - 32, 1, Color.new(75, 65, 50, 255))

    gw = g.tier_data[:grid_w]; gh = g.tier_data[:grid_h]
    area_y = 26; area_h = @h - 50
    cell_w = (@w - 24) / gw; cell_h = area_h / gh
    ox = 12; oy = area_y

    g.hallways.each do |h|
      ra = h.sala_oeste || h.sala_norte; rb = h.sala_este || h.sala_sur
      next unless ra && rb && (ra.visitada || rb.visitada || h.visitado)
      ax = ox + ra.x * cell_w + cell_w / 2; ay = oy + ra.y * cell_h + cell_h / 2
      bx = ox + rb.x * cell_w + cell_w / 2; by = oy + rb.y * cell_h + cell_h / 2

      es_activo = (DungeonManager.current_hallway == h)
      col_linea = es_activo ? Color.new(255, 220, 70, 255) : Color.new(65, 75, 90, 255)
      col_borde = Color.new(20, 25, 32, 255)
      dibujar_tunel(ax, ay, bx, by, col_linea, col_borde)

      if es_activo
        dibujar_diamante_jugador((ax + bx) / 2, (ay + by) / 2)
      end
    end

    rw = 14; rh = 14
    g.rooms.each do |r|
      next unless r.visitada || r.conexiones.values.any? { |v| v.visitada }
      rx = ox + r.x * cell_w + (cell_w - rw) / 2
      ry = oy + r.y * cell_h + (cell_h - rh) / 2

      if !r.visitada
        self.bitmap.fill_rect(rx, ry, rw, rh, Color.new(58, 64, 76, 255))
        next
      end

      c_core, c_high, c_shadow = case r.tipo
      when :inicio     then [Color.new(40, 95, 175), Color.new(90, 160, 245), Color.new(18, 45, 90)]
      when :altar      then [Color.new(30, 155, 145), Color.new(75, 220, 210), Color.new(12, 70, 65)]
      when :tesoro     then [Color.new(215, 165, 30), Color.new(255, 210, 85), Color.new(95, 65, 12)]
      when :elite      then r.limpia ? [Color.new(75, 40, 40), Color.new(120, 65, 65), Color.new(35, 15, 15)] : [Color.new(205, 35, 45), Color.new(255, 90, 100), Color.new(95, 15, 20)]
      when :boss       then DungeonManager.elites_vencidos? ? [Color.new(150, 40, 185), Color.new(225, 95, 255), Color.new(75, 15, 95)] : [Color.new(80, 25, 35), Color.new(130, 45, 60), Color.new(40, 10, 15)]
      when :ejecutor   then [Color.new(45, 20, 60), Color.new(85, 40, 110), Color.new(20, 8, 30)]
      else                  [Color.new(32, 36, 44), Color.new(50, 56, 68), Color.new(18, 20, 26)]
      end

      self.bitmap.fill_rect(rx + 1, ry + 1, rw - 2, rh - 2, c_core)
      self.bitmap.fill_rect(rx, ry, rw, 1, c_high); self.bitmap.fill_rect(rx, ry, 1, rh, c_high)
      self.bitmap.fill_rect(rx, ry + rh - 1, rw, 1, c_shadow); self.bitmap.fill_rect(rx + rw - 1, ry, 1, rh, c_shadow)

      self.bitmap.font.size = 11; self.bitmap.font.bold = true
      if r.tipo == :elite
        self.bitmap.font.color = r.limpia ? Color.new(170, 170, 170) : Color.new(255, 255, 255)
        self.bitmap.draw_text(rx - 1, ry - 3, rw + 2, rh + 2, r.limpia ? "✓" : "E", 1)
      elsif r.tipo == :boss
        self.bitmap.font.color = DungeonManager.elites_vencidos? ? Color.new(255, 255, 255) : Color.new(255, 80, 80)
        self.bitmap.draw_text(rx - 1, ry - 3, rw + 2, rh + 2, DungeonManager.elites_vencidos? ? "☠" : "X", 1)
      elsif r.tipo == :ejecutor
        self.bitmap.font.color = Color.new(190, 120, 240)
        self.bitmap.draw_text(rx - 1, ry - 3, rw + 2, rh + 2, "V", 1)
      end

      if DungeonManager.current_room == r && DungeonManager.current_hallway.nil?
        dibujar_diamante_jugador(rx + rw / 2, ry + rh / 2)
      end
    end

    self.bitmap.fill_rect(8, @h - 22, @w - 16, 15, Color.new(18, 22, 28, 255))
    self.bitmap.fill_rect(8, @h - 22, @w - 16, 1, Color.new(70, 60, 45, 255))
    self.bitmap.font.size = 10; self.bitmap.font.bold = false
    self.bitmap.font.color = Color.new(180, 165, 135)
    self.bitmap.draw_text(8, @h - 23, @w - 16, 15, "[Q] Mapa  |  [W] Bolsa", 1)
  end

  def dibujar_diamante_jugador(cx, cy)
    rad = 3 + ((Math.sin(@pulse_frame * 0.28) + 1.0) * 1.5).to_i
    c_glow = Color.new(80, 230, 255, 255); c_core = Color.new(255, 255, 255, 255)
    (-rad..rad).each do |dy|
      w_span = rad - dy.abs
      (-w_span..w_span).each do |dx|
        col = (dx.abs <= 1 && dy.abs <= 1) ? c_core : c_glow
        self.bitmap.set_pixel(cx + dx, cy + dy, col)
      end
    end
    self.bitmap.set_pixel(cx, cy - rad - 1, c_glow); self.bitmap.set_pixel(cx, cy + rad + 1, c_glow)
    self.bitmap.set_pixel(cx - rad - 1, cy, c_glow); self.bitmap.set_pixel(cx + rad + 1, cy, c_glow)
  end

  def dibujar_tunel(x1, y1, x2, y2, col_linea, col_borde)
    dibujar_linea_raw(x1 - 1, y1, x2 - 1, y2, col_borde); dibujar_linea_raw(x1 + 1, y1, x2 + 1, y2, col_borde)
    dibujar_linea_raw(x1, y1 - 1, x2, y2 - 1, col_borde); dibujar_linea_raw(x1, y1 + 1, x2, y2 + 1, col_borde)
    dibujar_linea_raw(x1, y1, x2, y2, col_linea)
  end

  def dibujar_linea_raw(x1, y1, x2, y2, color)
    dx = (x2 - x1).abs; dy = (y2 - y1).abs
    sx = x1 < x2 ? 1 : -1; sy = y1 < y2 ? 1 : -1
    err = dx - dy
    loop do
      self.bitmap.set_pixel(x1, y1, color)
      break if x1 == x2 && y1 == y2
      e2 = 2 * err
      if e2 > -dy; err -= dy; x1 += sx; end
      if e2 < dx; err += dx; y1 += sy; end
    end
  end
end

class Scene_Map < Scene_Base
  alias dg_create_all_windows create_all_windows
  def create_all_windows; dg_create_all_windows; create_dungeon_minimap; end

  def create_dungeon_minimap
    @dungeon_minimap = Sprite_DungeonMinimap.new(@viewport1)
    @dungeon_minimap.visible = DungeonManager.en_mazmorra? && DungeonManager.minimap_enabled
  end

  alias dg_update update
  def update
    dg_update
    if DungeonManager.en_mazmorra?
      if Input.trigger?(:R)
        Sound.play_ok rescue nil
        SceneManager.call(Scene_BolsaExpedicion)
        return
      end

      if Input.trigger?(:L)
        DungeonManager.toggle_minimapa
      end

      if @dungeon_minimap
        @dungeon_minimap.visible = DungeonManager.minimap_enabled
        @dungeon_minimap.update if @dungeon_minimap.visible
      end
    elsif @dungeon_minimap
      @dungeon_minimap.visible = false
    end
  end

  alias dg_terminate terminate
  def terminate
    if @dungeon_minimap
      @dungeon_minimap.bitmap.dispose if @dungeon_minimap.bitmap
      @dungeon_minimap.dispose; @dungeon_minimap = nil
    end
    dg_terminate
  end
end

class Game_Event < Game_Character
  alias dg_setup_page_settings setup_page_settings
  def setup_page_settings; dg_setup_page_settings; actualizar_bloqueo_puertas; end

  def dungeon_event_text
    texto = ""
    texto << @event.name.to_s if @event && @event.name
    if @page && @page.list
      @page.list.each { |cmd| texto << " " << cmd.parameters[0].to_s if cmd.code == 108 || cmd.code == 408 }
    end
    texto
  end

  def actualizar_bloqueo_puertas
    info = dungeon_event_text
    if info =~ /\[puerta:\s*(norte|sur|este|oeste)\]/i
      dir = $1.downcase.to_sym
      @through = false unless DungeonManager.camino_abierto?(dir)
    end
  end

  alias dg_start start
  def start
    return if procesar_interaccion_mazmorra
    dg_start
  end

  def procesar_interaccion_mazmorra
    info = dungeon_event_text
    return false if info.empty?

    if info =~ /\[puerta:\s*(norte|sur|este|oeste)\]/i
      DungeonManager.cruzar_puerta($1.downcase.to_sym)
      return true
    elsif info =~ /\[pasillo:\s*(norte|sur|este|oeste)\]/i
      DungeonManager.salir_pasillo($1.downcase.to_sym)
      return true
    elsif info =~ /\[portal_centro\]/i
      DungeonManager.usar_portal_centro
      return true
    elsif info =~ /\[portal_salida\]/i
      DungeonManager.usar_portal_salida
      return true
    end
    false
  end
end
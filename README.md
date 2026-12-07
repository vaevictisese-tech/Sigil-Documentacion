# Documentación Técnica Maestra del Proyecto: *Sigil*

**Motor:** RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)  
**Resolución:** 640 × 480 px (Viewport panorámico corregido)  
**Estilo:** Dark Fantasy / Monster-Taming Táctico / Dungeon Crawler Roguelite

---

## 1. Visión General y Arquitectura del Sistema

El proyecto *Sigil* redefine por completo el motor base de RPG Maker VX Ace mediante una arquitectura modular escrita en RGSS3. Transforma el JRPG clásico por turnos en un RPG de domesticación de monstruos de fantasía oscura con mecánicas tácticas de 1 contra 1, muerte castigada por sellos de alma, exploración nodal de mazmorras y una interfaz acorazada de estilo gótico inquisitorial.

```text
+---------------------------------------------------------------------------------------+
|                                ARQUITECTURA GENERAL                                   |
+---------------------------------------------------------------------------------------+
|  [EXPLORACIÓN Y TIEMPO]                                                               |
|  Ciclo Día/Noche (17) <---> Climas (15) <---> Nieblas/Nubes (171)                     |
|         │                                                                             |
|         ▼                                                                             |
|  [MAZMORRA NODAL] (176)                                                              |
|  ├── Grafo Procedural (Salas + Pasillos dinámicos 180)                                |
|  ├── Candil & Desgaste de Luz (177) ──> Modifica Combate / Botín                      |
|  ├── El Ejecutor (181) ──> Acechador por pasos según nivel de luz                     |
|  └── Bolsa de Botín ──> Retención en riesgo hasta vencer al Jefe                     |
|         │                                                                             |
|         ▼                                                                             |
|  [SISTEMA DE MONSTRUOS]                                                               |
|  ├── Core Monstruos (128): Clonación dinámica, Naturalezas, IVs, EVs, Rangos (134)    |
|  ├── Sellos de Condena (3 vidas): Alma Quebrada <---> Rescate en Santuario (147)      |
|  ├── Árbol de Pasivas (164/165/166) & Senderos de Talentos (163)                      |
|  └── Progresión: Escalado Zonas (135), Exp Táctica (136) y Level Cap                  |
|         │                                                                             |
|         ▼                                                                             |
|  [COMBATE TÁCTICO 1v1]                                                                |
|  ├── Arena: Visual Battler (207) en Pedestales Rúnicos + Cámara + Popups              |
|  ├── Motor de Daño: Balance (173), Tipos Duales (129), Críticos por Suerte            |
|  ├── Relevo Táctico: Traspaso del 50% PH, Limpieza de estados no persistentes        |
|  ├── Awakening / Despertar (142): Barra de PH al 100% activa habilidad elemental    |
|  ├── IA Enemiga Predictiva (130): Anti-predict de kill, cálculo de daño y clima       |
|  └── Captura por Sigil (143, 156): Fórmula probabilística y sellado ritual           |
|         │                                                                             |
|         ▼                                                                             |
|  [ECONOMÍA Y GESTIÓN]                                                                 |
|  ├── Inventario Gótico Vertical (201): Filtro estricto sin dependencias BD            |
|  ├── Mercaderes con Liquidez (203): Fondos limitados, excedente y stock dinámico     |
|  └── Minería con Minijuego (196): 3 etapas, gemas y materiales de forja               |
+---------------------------------------------------------------------------------------+
```

### 1.1. Ciclo de Vida del Monstruo

* **Generación / Captura:** Cuando un enemigo es sellado con un Sigil (`MonsterCloner.capturar` / `clone_and_add`), se crea una instancia única en `$game_actors` duplicando la plantilla de la BD indicada por `[actor:ID]`. Se le asignan de forma procedural su Naturaleza (+/- stats y variante Shiny/Élite con estrella `★`), sus IVs (0 a 31), su habilidad pasiva inicial (ordenada por rareza) y su pool de habilidades. Sus Sellos de Condena (vidas) inician al máximo (3 o 4 si es raro).
* **Combate Activo:** La batalla es estrictamente 1v1 en el frente con hasta 3 reservas vivas en la retaguardia (`$game_party.battle_members[0, 1]`). Si el monstruo activo es debilitado, pierde 1 Sello de Condena. Si llega a 0 sellos, entra en estado de **Alma Quebrada**: no puede pelear ni ser revivido por objetos estándar, y el sistema fuerza un relevo táctico.
* **Progresión Dual:**
  * **Senderos de Condena (Módulo 32):** Tres árboles de especialización temática (*Mártir*, *Verdugo*, *Hereje*) donde se invierten Puntos de Sendero obtenidos por subir de nivel a partir del nivel 10.
  * **Árbol de Pasivas Rúnico (Módulos 32B, 32C, 32D):** Un macro-grafo orbital de 200 nodos distribuido en 4 cuadrantes (*ATQ*, *DEF*, *MAT*, *MDF*) con compuertas excluyentes de 3 opciones, nodos puente y topes de estadística.
  * **Forja de Rangos (Módulo 06):** Reemplazo de evoluciones. El monstruo sube de rango (0 a III) en el Yunque consumiendo Fragmentos del Vacío para aumentar permanentemente su BST y grabar Runas de atributo.

### 1.2. Exploración y Mazmorras

* **El Mundo Exterior:** Rige el ciclo día/noche (15 días por mes, 6 meses por año). Pisando regiones específicas o durante el Toque de Queda (19:00 a 06:00 hs), los enemigos y los niveles escalan dinámicamente (`ZonaEscalado`). Los monstruos salvajes patrullan en tiempo real mediante `46_MODULO_ENCUENTROS_ROAMING` con radios de acción y respawn vinculado al calendario.
* **Las Catacumbas del Cadalso (`DungeonManager`):** Estructura roguelite basada en grafos generados por código. Cada estrato define salas de combate, cofres, élites, verdugo y altares. La mochila exterior queda sellada: solo se pueden usar objetos etiquetados con `[suministro]`. El oro y las reliquias obtenidas no van al inventario del jugador, sino a la **Bolsa del Cadalso (en riesgo)**; si el equipo cae derrotado, el botín se pierde por completo.
* **Mecánica de Candil y Luz (`CandilInquisidor`):** La luz disminuye 1% cada 2 pasos. Moverse en *Penumbra* o en *Oscuridad Total* aumenta drásticamente el oro y la probabilidad de monstruos Shinys, pero reduce la evasión del grupo, aumenta el crítico rival y acelera los pasos para que despierte **El Ejecutor** (el verdugo acechador del estrato).

2. Catálogo de Scripts en Orden de Carga
 

| N.º | Nombre del Script | Importancia | Conexiones y Dependencias Principales |
| :--- | :--- | :--- | :--- |
| 126 | [`00_BASE_PANTALLA`](scripts/126_00_BASE_PANTALLA.rb) | Crítico / Núcleo | `Graphics`, `Spriteset_Battle`, `Scene_Title`, `Scene_Map` |
| 127 | [`00_BASE_ETIQUETAS`](scripts/127_00_BASE_ETIQUETAS.rb) | Crítico / Núcleo | Módulo `Etiquetas` (utilizado por el 100% de los scripts) |
| 128 | [`01_MODULO_CORE_MONSTRUOS`](scripts/128_01_MODULO_CORE_MONSTRUOS.rb) | Crítico / Núcleo | `Game_Actor`, `Game_Enemy`, `MonsterCloner`, `DataManager` |
| 129 | [`02_MODULO_MOTOR_COMBATE`](scripts/129_02_MODULO_MOTOR_COMBATE.rb) | Crítico / Núcleo | `Scene_Battle`, `BattleManager`, `MonsterTypes`, `CombatLog` |
| 130 | [`03_MODULO_IA_ENEMIGO`](scripts/130_03_MODULO_IA_ENEMIGO.rb) | Sistema importante | `EnemyAI`, `Game_Enemy`, `BattleManager`, `MonsterTypes` |
| 131 | [`04_MODULO_PASIVAS`](scripts/131_04_MODULO_PASIVAS.rb) | Sistema importante | `PassiveManager`, `PassiveConfig`, `Game_BattlerBase`, `BattleManager` |
| 132 | [`05_MODULO_HABILIDADES_ESPECIALES`](scripts/132_05_MODULO_HABILIDADES_ESPECIALES.rb) | Sistema importante | `Game_Battler`, `Game_BattlerBase`, `BattleManager`, `BalanceConfig` |
| 134 | [`06_MODULO_RANGOS_Y_ETAPAS`](scripts/134_06_MODULO_RANGOS_Y_ETAPAS.rb) | Sistema importante | `RangoConfig`, `RangoSystem`, `Game_Actor`, `Game_Enemy` |
| 135 | [`31_MODULO_ESCALADO_ZONAS`](scripts/135_31_MODULO_ESCALADO_ZONAS.rb) | Sistema importante | `ZonaEscalado`, `Game_Player`, `Game_Enemy`, `DungeonManager` |
| 136 | [`33_MODULO_EXP_TACTICA`](scripts/136_33_MODULO_EXP_TACTICA.rb) | Sistema importante | `LevelCap`, `Game_Actor`, `BattleManager`, `Sigil_LevelUpNotice` |
| 138 | [`07_MODULO_UI_Y_GRAFICOS_DARK_FANTASY`](scripts/138_07_MODULO_UI_Y_GRAFICOS_DARK_FANTASY.rb) | UI / Ambientación | `BattleHUD`, `EtapaIconos`, `Window_Help`, `Sprite_BattlePanel` |
| 139 | [`08_MODULO_UI_DARK_FANTASY_GLOBAL`](scripts/139_08_MODULO_UI_DARK_FANTASY_GLOBAL.rb) | UI / Ambientación | `DarkFantasyTheme`, `DarkFantasyWindow`, `Scene_MenuBase` |
| 141 | [`09_MODULO_SISTEMA_PC_POKEMON_DARK_FANTAS`](scripts/141_09_MODULO_SISTEMA_PC_POKEMON_DARK_FANTAS.rb) | Sistema importante | `PCBoxConfig`, `Scene_MonsterPC`, `MonsterCloner` |
| 142 | [`10_MODULO_DESPERTAR`](scripts/142_10_MODULO_DESPERTAR.rb) | Sistema importante | `DespertarConfig`, `Despertar`, `Game_Battler`, `Scene_Battle` |
| 143 | [`12_MODULO_CAPTURA`](scripts/143_12_MODULO_CAPTURA.rb) | Sistema importante | `CapturaConfig`, `Captura`, `CapturaVisual`, `Scene_Battle` |
| 144 | [`14_MODULO_RELIQUIAS_Y_EQUIPAMIENTO`](scripts/144_14_MODULO_RELIQUIAS_Y_EQUIPAMIENTO.rb) | Sistema importante | `ReliquiasConfig`, `ReliquiaPool`, `Game_Actor`, `Scene_Equip` |
| 145 | [`15_MODULO_CLIMAS`](scripts/145_15_MODULO_CLIMAS.rb) | Sistema importante | `WeatherConfig`, `Sigil_FXGen`, `WeatherManager`, `Scene_Battle` |
| 146 | [`16_MODULO_CARAMELO_RARO`](scripts/146_16_MODULO_CARAMELO_RARO.rb) | Sistema importante | `CarameloRaro`, `Scene_ItemBase`, `LevelCap` |
| 147 | [`18_MODULO_SANTUARIO`](scripts/147_18_MODULO_SANTUARIO.rb) | Sistema importante | `SantuarioConfig`, `Santuario`, `BattleManager`, `Scene_Map` |
| 149 | [`20_MODULO_PANTALLAS_OSCURAS`](scripts/149_20_MODULO_PANTALLAS_OSCURAS.rb) | UI / Ambientación | `PantallasConfig`, `Window_TitleCommand`, `Window_CarameloCantidad` |
| 150 | [`21_MODULO_COMODIDAD`](scripts/150_21_MODULO_COMODIDAD.rb) | Utilidad / Debug | `Window_BattleLog`, `Scene_Skill`, `Scene_Equip` |
| 151 | [`22_MODULO_ESTADOS_VISIBLES`](scripts/151_22_MODULO_ESTADOS_VISIBLES.rb) | UI / Ambientación | `BattleHUD`, `Sprite_BattlePanel` |
| 152 | [`23_MODULO_REGLAS_DE_ESTADOS`](scripts/152_23_MODULO_REGLAS_DE_ESTADOS.rb) | Sistema importante | `ParalisisConfig`, `Paralisis`, `Game_Battler` |
| 153 | [`24_MODULO_AWAKENING_FX`](scripts/153_24_MODULO_AWAKENING_FX.rb) | UI / Ambientación | `AwakeningFX`, `Sigil_FXGen`, `Scene_Battle` |
| 155 | [`26_MODULO_FLUIDEZ_Y_ANIMACIONES`](scripts/155_26_MODULO_FLUIDEZ_Y_ANIMACIONES.rb) | Utilidad / Debug | `AyudaCache`, `Window_Help`, `Scene_Battle` |
| 156 | [`27_MODULO_CAPTURA_SIGIL`](scripts/156_27_MODULO_CAPTURA_SIGIL.rb) | UI / Ambientación | `CapturaSigilConfig`, `CapturaVisual`, `Sigil_FXGen` |
| 157 | [`28_MODULO_MODIFICADORES`](scripts/157_28_MODULO_MODIFICADORES.rb) | UI / Ambientación | `BuffConfig`, `Modificadores`, `Sprite_BattlePanel` |
| 158 | [`29_MODULO_PASIVAS_NUEVAS`](scripts/158_29_MODULO_PASIVAS_NUEVAS.rb) | Sistema importante | `PassiveManager`, `Game_Battler` (Transmutación Rúnica) |
| 159 | [`30_MODULO_SISTEMA_BUFFS_Y_DEBUFFS`](scripts/159_30_MODULO_SISTEMA_BUFFS_Y_DEBUFFS.rb) | Sistema importante | `TacticalBuffs`, `Game_BattlerBase`, `Game_Battler` |
| 160 | [`13_MODULO_PRIORIDAD_Y_PROTECCION`](scripts/160_13_MODULO_PRIORIDAD_Y_PROTECCION.rb) | Sistema importante | `Prioridad`, `Proteccion`, `BattleManager`, `Scene_Battle` |
| 163 | [`32_MODULO_SISTEMA_DE_TALENTOS`](scripts/163_32_MODULO_SISTEMA_DE_TALENTOS.rb) | Sistema importante | `Sigil_Talents`, `Game_Actor`, `Scene_Talents`, `Scene_Menu` |
| 164 | [`32B_MODULO_ARBOL_DE_PASIVAS`](scripts/164_32B_MODULO_ARBOL_DE_PASIVAS.rb) | Sistema importante | `Sigil_Arbol` (Grafo estático, 200 nodos, validador) |
| 165 | [`32D_MODULO_ARBOL_COMPRAS`](scripts/165_32D_MODULO_ARBOL_COMPRAS.rb) | Sistema importante | `Sigil_Arbol`, `Game_Actor` (Reglas y gasto de puntos) |
| 166 | [`32C_MODULO_ARBOL_VISOR`](scripts/166_32C_MODULO_ARBOL_VISOR.rb) | UI / Ambientación | `Sigil_ArbolUI`, `Scene_ArbolPasivas`, Viewport virtual |
| 170 | [`MODULO_LUCES_Y_CICLOS_DIA_NOCHE`](scripts/170_MODULO_LUCES_Y_CICLOS_DIA_NOCHE.rb) | UI / Ambientación | `LightingConfig`, `LightTextureCache`, `Game_System`, `Spriteset_Map` |
| 171 | [`MODULO_NIEBLAS_Y_NUBES`](scripts/171_MODULO_NIEBLAS_Y_NUBES.rb) | UI / Ambientación | `NieblaConfig`, `NieblaProcedural`, `Spriteset_Map` |
| 173 | [`19_MODULO_BALANCE`](scripts/173_19_MODULO_BALANCE.rb) | Crítico / Núcleo | `BalanceConfig`, `Game_Actor#param_base`, `Game_Battler#dano_base` |
| 174 | [`MODULO_ALTAR_RUNICO`](scripts/174_MODULO_ALTAR_RUNICO.rb) | Sistema importante | `AltarConfig`, `DungeonAltar`, `DungeonRoom`, `Sprite_Character` |
| 175 | [`43_MODULO_INSPECCION`](scripts/175_43_MODULO_INSPECCION.rb) | UI / Ambientación | `InspeccionConfig`, `Inspeccion`, `Window_PartyCommand` |
| 176 | [`SISTEMA_MAZMORRA_NODAL`](scripts/176_SISTEMA_MAZMORRA_NODAL.rb) | Crítico / Núcleo | `DungeonConfig`, `DungeonManager`, `DungeonGraph`, `Game_Party` |
| 177 | [`34_MODULO_CANDIL_Y_SUMINISTROS`](scripts/177_34_MODULO_CANDIL_Y_SUMINISTROS.rb) | Sistema importante | `CandilConfig`, `CandilInquisidor`, `Sprite_CandilHUD` |
| 178 | [`35_PARCHE_RETORNO_MENU_Y_LUZ_LIMPIA`](scripts/178_35_PARCHE_RETORNO_MENU_Y_LUZ_LIMPIA.rb) | Utilidad / Debug | `Spriteset_Map`, `Scene_Map` (Eliminación de parpadeo 0 frames) |
| 179 | [`36_MODULO_GUARDADO_TACTICO`](scripts/179_36_MODULO_GUARDADO_TACTICO.rb) | Sistema importante | `SaveConfig`, `PuntoGuardado`, `Window_MenuCommand` |
| 180 | [`37_MODULO_PASILLOS_DINAMICOS`](scripts/180_37_MODULO_PASILLOS_DINAMICOS.rb) | Sistema importante | `PasillosConfig`, `DungeonHallway`, `Game_Event`, `Game_Player` |
| 181 | [`38_MODULO_EL_EJECUTOR`](scripts/181_38_MODULO_EL_EJECUTOR.rb) | Sistema importante | `EjecutorConfig`, `EjecutorManager`, `Game_Ejecutor` |
| 182 | [`39_MODULO_SUMINISTROS_Y_CARTOGRAMAS`](scripts/182_39_MODULO_SUMINISTROS_Y_CARTOGRAMAS.rb) | Sistema importante | `SuministrosHandler`, `CartogramasSystem`, `DungeonManager` |
| 183 | [`40_MODULO_GAME_FEEL_Y_TENSION`](scripts/183_40_MODULO_GAME_FEEL_Y_TENSION.rb) | UI / Ambientación | `GameFeelConfig`, `Game_Actor#perder_sello!` |
| 185 | [`44_MODULO_SISTEMAS_DE_JEFES`](scripts/185_44_MODULO_SISTEMAS_DE_JEFES.rb) | Sistema importante | `BossSystemConfig`, `Game_Enemy` (Fases, multi-hit blindado) |
| 186 | [`45_MODULO_REVANCHAS_BOSSES`](scripts/186_45_MODULO_REVANCHAS_BOSSES.rb) | Sistema importante | `RevanchasConfig`, `RevanchasBoss`, `ZonaEscalado` |
| 190 | [`41_SISTEMA_CONTRATOS_INQUISITORIALES`](scripts/190_41_SISTEMA_CONTRATOS_INQUISITORIALES.rb) | Sistema importante | `ContratosConfig`, `ContratosManager`, `Scene_TablonContratos` |
| 192 | [`42_MODULO_MENU_AJUSTES`](scripts/192_42_MODULO_MENU_AJUSTES.rb) | UI / Ambientación | `Game_System`, `Scene_SigilAjustes`, `Window_SigilRelojMenu` |
| 194 | [`46_MODULO_ENCUENTROS_ROAMING`](scripts/194_46_MODULO_ENCUENTROS_ROAMING.rb) | Sistema importante | `RoamingConfig`, `RoamingSystem`, `Game_Event` |
| 196 | [`MODULO_MINERIA`](scripts/196_MODULO_MINERIA.rb) | Sistema importante | `Mineria`, `Scene_Mineria`, `Sprite_MineriaNodo` |
| 201 | [`MODULO_INVENTARIO`](scripts/201_MODULO_INVENTARIO.rb) | Crítico / Núcleo | `Inventario`, `Scene_Inventario`, `Scene_MenuBase` |
| 203 | [`MODULO_MERCADERES`](scripts/203_MODULO_MERCADERES.rb) | Sistema importante | `Mercaderes`, `Scene_TiendaMercader` |
| 205 | [`MODULO_OBJETOS_ESPECIALES`](scripts/205_MODULO_OBJETOS_ESPECIALES.rb) | Sistema importante | `FarolConfig`, `Window_CampamentoHoras`, `Scene_ItemBase` |
| 207 | [`17_MODULO_VISUAL_BATTLER`](scripts/207_17_MODULO_VISUAL_BATTLER.rb) | UI / Ambientación | `VisualBattlerConfig`, `VisualBattler`, `Sprite_Battler` |



Descripción Detallada por Script


**126.** `00_BASE_PANTALLA`

* **Función:** Redimensiona el buffer de gráficos a 640 × 480 px mediante `Graphics.resize_screen` al cargar el motor.
  Escala fondos de combate y título para evitar bandas negras (`escala_cubrir`).
  Configura la transición gráfica personalizada de inicio de combate (`BattleStart_640`).
* **Importancia:** Crítico / Núcleo. Debe cargar antes que cualquier script de interfaz.

---

**127.** `00_BASE_ETIQUETAS`

* **Función:** Motor de lectura unificada de expresiones regulares para etiquetas en notas de la BD.
  Soporta corchetes `[etiqueta:valor]` (con flag para rechazar sintaxis obsoleta `<>`).
  Provee métodos helpers: `Etiquetas.leer`, `leer_int`, `todas` y `flag?`.
* **Importancia:** Crítico / Núcleo. Dependencia de todo el proyecto.

---

**128.** `01_MODULO_CORE_MONSTRUOS`

* **Función:**
  * Sistema de clonación de monstruos (`MonsterCloner`): instancia duplicados dinámicos en `$game_actors` y gestiona la caja de almacenamiento (`$game_monster_box`).
  * Asignación de Naturalezas con modificadores porcentuales y variante rara/Shiny (★ con tono cromático desfasado).
  * Generación de IVs (0-31) y rating descriptivo de potencial.
  * Sistema de EVs por derrota de rivales.
  * Gestión de Sellos de Condena (3 vidas base, 4 en Shiny).
  * Escalado por arquetipos (reparto ponderado del BST).
* **Importancia:** Crítico / Núcleo.

---

**129.** `02_MODULO_MOTOR_COMBATE`

* **Función:**
  * Motor de habilidades con contador de usos máximos (PP).
  * Soporte de ataques multi-hit (`[golpes:min-max]`).
  * Matriz de 10 elementos elementales duales (`MonsterTypes`) y multiplicadores de efectividad.
  * Sistema de Relevo táctico (`Window_RelevoList`): relevo forzado al morir, traspaso del 50% del PH acumulado y purga de buffs temporales.
  * Ranura de Habilidad Definitiva (Slot 6, dependiente del nivel).
  * Combat Log avanzado a 18pt con tokens de color para aliados, enemigos, números y tipos.
* **Importancia:** Crítico / Núcleo.

---

**130.** `03_MODULO_IA_ENEMIGO`

* **Función:** Inteligencia Artificial táctica para monstruos rivales.
  Evalúa daño real (STAB, efectividades, defensas físicas/mágicas), evita habilidades redundantes o auto-debuffs inútiles y detecta ventanas de remate (kill range) de forma impredecible entre opciones letales para evitar predicts de relevo.
  Prioriza curación en peligro (PV ≤ 50%) y aprende inmunidades del jugador si absorbe un elemento durante el combate.
* **Importancia:** Sistema importante.

---

**131.** `04_MODULO_PASIVAS`

* **Función:** Gestor del pool de 44 pasivas base e inquisitoriales (rareza 1 a 5).
  Inyecta ganchos en `Game_Battler` para responder a entradas al combate (`:on_enter`), recepción de daño (`:on_hit_received`), golpes asestados (`:on_hit_dealt`), turnos finales (`:on_turn_end`), golpes letales (`:on_lethal`) y absorciones elementales.
* **Importancia:** Sistema importante.

---

**132.** `05_MODULO_HABILIDADES_ESPECIALES`

* **Función:** Fórmulas evaluables en la base de datos (`usar_fisico`, `usar_magico`, `usar_definitivo_fisico/magico`).
  Control del estado Drenadoras (ID 30: 12.5% PV transferidos por turno).
  Sistema universal de Escudos Tácticos (absorben daño antes que el HP, poseen duración y turnos de enfriamiento).
* **Importancia:** Sistema importante.

---

**134.** `06_MODULO_RANGOS_Y_ETAPAS`

* **Función:** Sustituto de evoluciones por Forja de Rango (0 a III: Marcado, Encadenado, Forjado).
  Cada etapa de especie (Inicial, Intermedio, Adulto, Mítico) posee un tope de rango.
  Forjar en el yunque consume Fragmentos del Vacío y nivel mínimo, incrementando el BST (+10%/rango), los PV (+5%/rango) y grabando Runas de estadística.
* **Importancia:** Sistema importante.

---

**135.** `31_MODULO_ESCALADO_ZONAS`

* **Función:** Motor de cálculo de nivel de enemigos exteriores y mazmorras.
  Toma como referencia el monstruo más alto del grupo para evitar exploits de nivel.
  Soporta desvío nocturno por regiones (`[region_noche_X: Y]`), offsets fijos y márgenes aleatorios.
  En mazmorras de Sigil congela la escala al entrar por Estrato (I: ±1; II: +3/+4; III: +3..+5).
* **Importancia:** Sistema importante.

---

**136.** `33_MODULO_EXP_TACTICA`

* **Función:** Reparto de experiencia con bono de catch-up para monstruos rezagados.
  Concede 50% de EXP a reservas y 25% a la PC (hasta un tope de nivel).
  Aplica y respeta el Level Cap (leído de la Variable 20 o notas del mapa).
  Genera las notificaciones visuales centradas de subida de nivel y desarrollo de atributos (`Sigil_LevelUpNotice`).
* **Importancia:** Sistema importante.

---

**138.** `07_MODULO_UI_Y_GRAFICOS_DARK_FANTASY`

* **Función:** Estructura visual de paneles de combate (`BattleHUD`), glifos de rangos y etapas (`EtapaIconos`), desglose de habilidades en ventana de ayuda con iconos y precisión (`Window_Help`), fichas de estado en menús y cortina oscura inicial de combate para transiciones fluidas.
* **Importancia:** UI / Ambientación.

---

**139.** `08_MODULO_UI_DARK_FANTASY_GLOBAL`

* **Función:** Marco gótico inquisitorial universal (`DarkFantasyWindow`, `DarkFantasyTheme`).
  Implementa paneles con bordes de hierro, filete dorado y remaches en todas las ventanas del motor.
  Sustituye el fondo borroso del menú por el lienzo gótico oscuro con columnas y textura de trama (`fondo_gotico`).
  Integra indicadores `[SELLADO]` cuando el nivel alcanza el Level Cap.
* **Importancia:** UI / Ambientación.

---

**141.** `09_MODULO_SISTEMA_PC_POKEMON_DARK_FANTAS`

* **Función:** Almacenamiento en PC de 8 cajas con 25 ranuras cada una (200 monstruos).
  Incluye cuadrícula visual con cameos de cara, ventana de datos con desglose de ataques/pasivas, menú de acciones (mover, sacar, depositar, renombrar, liberar) y detección de habilidades pendientes acumuladas en la caja con insignia dorada `[▲HAB]`.
* **Importancia:** Sistema importante.

---

**142.** `10_MODULO_DESPERTAR`

* **Función:** Mecánica de Awakening alimentada por la barra de PH (TP) al 100%.
  Se activa pulsando la tecla `[R]` o mediante el comando Despertar.
  Aplica un efecto temporal según el elemento primario del monstruo (o transmutado): Furia Ígnea (+30% daño), Piel de Roca (-30% daño recibido), Marea Vital (cura 40% PV), Ráfaga (prioridad de acción absoluta), etc.
* **Importancia:** Sistema importante.

---

**143.** `12_MODULO_CAPTURA`

* **Función:** Mecánica probabilística de captura estilo Pokémon modificada para Sigil.
  Evalúa PV máximos, PV actuales, tasa de captura del enemigo (`[captura:N]`), multiplicador de la cápsula (`[capsula:X]`) y bonificación por estados alterados.
  Calcula sacudidas (0 a 4) y suprime animaciones falsas de fallo al arrojar cápsulas.
* **Importancia:** Sistema importante.

---

**144.** `14_MODULO_RELIQUIAS_Y_EQUIPAMIENTO`

* **Función:** Sistema de equipamiento en 3 ranuras únicas: Tormento (Arma), Mortaja (Armadura cuerpo) y Talismán (Accesorio).
  Aplica modificadores porcentuales de stats, drenajes de turno, curación de turno y prioridad en turno 1.
  Permite a los enemigos portar reliquias aleatorias o forzadas por notas (`[reliquia_arma:ID]`), anunciándolas al inicio del combate si no son jefes.
* **Importancia:** Sistema importante.

---

**145.** `15_MODULO_CLIMAS`

* **Función:** Sistema de 10 anomalías climáticas (Ceniza, Abismo, Inquisitorial, Eclipse, Yermo, Diluvio, Vendaval, Vacío, Calma, Espectral).
  Modifica potencias elementales, inflige daño o drenajes residuales por turno a elementos no afines, altera parámetros (velocidad, evasión) y genera capas gráficas procedurales (niebla con `Plane`, lluvia, relámpagos, polvo, sol y estrellas con `Sigil_FXGen`).
* **Importancia:** Sistema importante.

---

**146.** `16_MODULO_CARAMELO_RARO`

* **Función:** Gestión de ítems de subida de nivel múltiple (`[caramelo_raro:N]`).
  Incorpora selector de cantidad que respeta el techo del Level Cap actual de la Variable 20.
  Despliega la ventana gótica `Window_LevelUpStats` con el desglose de ganancias de estadísticas y puntos de sendero.
* **Importancia:** Sistema importante.

---

**147.** `18_MODULO_SANTUARIO`

* **Función:** Red de seguridad anti-derrota definitiva. Si todos los monstruos con sellos caen:
  * Se retiene una penalización de oro (25%).
  * El grupo es transportado al último Santuario registrado.
  * Si era el último monstruo útil del jugador (tanto en equipo como en PC), el Santuario le restaura 1 Sello de Condena y lo cura por completo para evitar bloqueos suaves (soft-locks).
  * Los monstruos de Alma Quebrada permanecen caídos.
* **Importancia:** Sistema importante.

---

**149.** `20_MODULO_PANTALLAS_OSCURAS`

* **Función:** Rediseño estético del menú de título (letras doradas y cursor de luz flotante suave sin caja rectangular) y estilización gótica de la ventana de selección de cantidad de Caramelo Raro (`Window_CarameloCantidad`).
* **Importancia:** UI / Ambientación.

---

**150.** `21_MODULO_COMODIDAD`

* **Función:**
  * Registra el contexto del bando actuante en el Combat Log para colorear correctamente los nombres idénticos (aliado en celeste, rival en rojo).
  * Permite ciclar de monstruo con las teclas `[Q]` y `[W]` en las escenas de Habilidades (`Scene_Skill`) y Equipamiento (`Scene_Equip`).
* **Importancia:** Utilidad / Debug.

---

**151.** `22_MODULO_ESTADOS_VISIBLES`

* **Función:** Despliega en el panel de combate etiquetas visuales compactas (chips de color con turnos restantes) para estados sin icono de la BD, efectos de Awakening (`MIEDO`, `RÁFAGA`, `BARRERA`, `ROCA`, `BENDITO`, `CEGUERA`, `SOBRECARGA`, `2º AIRE`, `FUROR`) y el estado de Protección activa.
* **Importancia:** UI / Ambientación.

---

**152.** `23_MODULO_REGLAS_DE_ESTADOS`

* **Función:** Rediseña la Parálisis (reduce la velocidad a la mitad y aplica 25% de probabilidad de perder el turno por bloqueo motor) y el Miedo de Awakening (40% de probabilidad de no actuar).
  Afecta únicamente al uso de habilidades ofensivas, preservando el uso de objetos.
* **Importancia:** Sistema importante.

---

**153.** `24_MODULO_AWAKENING_FX`

* **Función:** Animaciones y efectos sonoros procedurales únicos para el Awakening de cada elemento (brasas ascendentes en Fuego, rayos y estrellas en Luz, escombros en Tierra, remolinos en Vacío, etc.).
  Bloquea las ventanas de interfaz durante su ejecución para evitar desincronizaciones de entrada.
* **Importancia:** UI / Ambientación.

---

**155.** `26_MODULO_FLUIDEZ_Y_ANIMACIONES`

* **Función:**
  * Sistema de caché palabra por palabra para descripciones largas en `Window_Help`, eliminando el lag y tirones al navegar menús.
  * Fuerza la repetición de la animación gráfica en cada impacto de habilidades multi-hit (salvo si el objetivo está protegido).
* **Importancia:** Utilidad / Debug.

---

**156.** `27_MODULO_CAPTURA_SIGIL`

* **Función:** Puesta en escena cinematográfica del ritual de confinamiento de Sigil.
  Dibuja un círculo rúnico en el suelo, pilar de luz violeta, 4 cadenas procedurales que sujetan al rival y pulsos rúnicos por cada sacudida.
  Si tiene éxito, el monstruo no se encoge: se impregna de dorado y es arrastrado como sombra hacia el bando del jugador.
* **Importancia:** UI / Ambientación.

---

**157.** `28_MODULO_MODIFICADORES`

* **Función:**
  * Amplía el sistema de buffs/debuffs hasta etapa ±4 (multiplicadores de `x0.33` a `x2.00`).
  * Rediseña el panel de combate inferior mostrando modificadores en dos columnas con sus valores matemáticos reales en vivo (`ATK ▲2 ×1.50`, `VEL ×1.20`, etc.).
  * Integra la barra grande de PV con números y la barra de PH con el rótulo reactivo `[R] AWAKENING`.
* **Importancia:** UI / Ambientación.

---

**158.** `29_MODULO_PASIVAS_NUEVAS`

* **Función:** Registra 14 pasivas avanzadas adicionales (absorciones de Viento, Oscuridad, Psíquico, Espectro, interacción con climas, generación de PH y pactos de daño).
  Implementa el motor de Transmutación Rúnica (mutatipo): cambia el tipo del monstruo, sus debilidades, su STAB y su Awakening al elemento de la técnica empleada antes del impacto.
* **Importancia:** Sistema importante.

---

**159.** `30_MODULO_SISTEMA_BUFFS_Y_DEBUFFS`

* **Función:** Motor de etiquetas tácticas para habilidades y objetos (`[buff:stat:etapa]`, `[user_buff:stat:etapa]`).
  Dispara automáticamente animaciones universales de subida (ID 43) o bajada (ID 45) sobre los objetivos afectados y bloquea el uso de auto-buffs si la estadística ya alcanzó su tope máximo (+4).
* **Importancia:** Sistema importante.

---

**160.** `13_MODULO_PRIORIDAD_Y_PROTECCION`

* **Función:**
  * Sistema de prioridad de turnos (`[prioridad:N]`), actuando antes de la velocidad del monstruo.
  * Mecánica de Protección (`[proteccion]`): anula todo daño y estado en el turno. Su probabilidad de éxito decae exponencialmente al usarse en turnos consecutivos (`100% -> 33% -> 11% -> 4%`).
* **Importancia:** Sistema importante. Debe cargar después de `10_MODULO_DESPERTAR` para resolver el orden de acción de la Ráfaga de Viento.

---

**163.** `32_MODULO_SISTEMA_DE_TALENTOS`

* **Función:** Sistema de árboles de talentos (Senderos de Condena: Mártir, Verdugo, Hereje).
  Otorga puntos cada 2 niveles desde el nivel 10.
  Implementa la escena 2D en cuadrícula `Scene_Talents` con paneles góticos del inventario y ejecuta efectos en batalla (mitigación en primer golpe, robo de PH al acertar debilidad, contraataque de espinas, etc.).
* **Importancia:** Sistema importante.

---

**164.** `32B_MODULO_ARBOL_DE_PASIVAS`

* **Función:** Definición estructural del Macro-Árbol de Pasivas (200 nodos).
  Distribuye 4 cuadrantes con compuertas simétricas de 3 opciones, nodos puente y cálculo de rutas mínimas (30 puntos por keystone).
  Incluye validador automático al iniciar en modo prueba que exporta el diagnóstico a `Arbol_validacion.txt`.
* **Importancia:** Sistema importante.

---

**165.** `32D_MODULO_ARBOL_COMPRAS`

* **Función:** Capa lógica de compra para el Árbol de Pasivas en `Game_Actor`.
  Verifica conectividad con nodos adquiridos, límites de puntos por cuadrante (máx. 30), límites globales de Notables (máx. 2) y Keystones (máx. 1).
  Controla el reinicio total de puntos mediante el ítem etiquetado con `<reinicio_arbol>`.
* **Importancia:** Sistema importante.

---

**166.** `32C_MODULO_ARBOL_VISOR`

* **Función:** Visor interactivo 2D del Macro-Árbol (`Scene_ArbolPasivas`).
  Gestiona un plano virtual de 3028 × 3028 px a través de un `Viewport` con cámara suave que persigue al nodo activo, renderizado de aristas doradas para conexiones compradas y ventana de confirmación de compra con tecla `[Z]`.
* **Importancia:** UI / Ambientación.

---

**170.** `MODULO_LUCES_Y_CICLOS_DIA_NOCHE`

* **Función:** Motor de reloj ambiental y calendario inquisitorial (15 días por mes, 6 meses por año).
  Oscuridad dinámica mediante sustracción en `Spriteset_Map` (`@dark_sprite`), fuentes de luz en eventos (`[light:radio:tipo:estilo]`), toque de queda a las 19:00 hs con campanas y control del interruptor de noche (Switch 5).
* **Importancia:** UI / Ambientación.

---

**171.** `MODULO_NIEBLAS_Y_NUBES`

* **Función:** Capas de niebla procedurale y nubes ancladas al mapa con parallax propio y variación de viento (`Plane`).
  Soporta estilos temáticos (ceniza, espectral, pantano, nubes), sombra proyectada en el suelo y tinte nocturno automático sincronizado con el ciclo de iluminación.
* **Importancia:** UI / Ambientación.

---

**173.** `19_MODULO_BALANCE`

* **Función:** Eje matemático central del combate:
  * Nueva fórmula de estadísticas base con identidad desde nivel 1 (`BASE_OFFSET = 20`, `LEVEL_BIAS = 9`, `STAT_FLOOR = 3`).
  * Fórmula de daño tipo Pokémon con multiplicador global de `DUREZA = 0.70`.
  * Mecánica de crítico absoluto: los golpes críticos ignoran debuffs ofensivos del atacante y buffs defensivos del defensor.
  * Multiplicador de balance por arquetipo (`PODER_ARQUETIPO`).
* **Importancia:** Crítico / Núcleo.

---

**174.** `MODULO_ALTAR_RUNICO`

* **Función:** Control de salas de altar en mazmorras (`DungeonAltar`).
  Sortea 10 tipos temáticos de altares independientes por sala con auras de color dinámicas (`Sprite_AltarGlow`).
  Gestiona altares de Bálsamo (cura 100%), Despertar (PH al 100%), Bendición (+2 ATQ/MAT por 3 combates), Maldiciones, Reroll de Naturaleza y el Altar del Sacrificio (sacrifica 1 sello de vida para aprender habilidades prohibidas).
* **Importancia:** Sistema importante.


**175.** `43_MODULO_INSPECCION`

* **Función:** Comando Inspeccionar en el menú de combate (`Window_PartyCommand`).
  Despliega una ficha del rival con sus estadísticas base proyectadas a nivel 50 y nivel 100 en rangos aproximados (±10%), barras relativas, resumen de tendencia ofensiva/defensiva y retrato del enemigo.
* **Importancia:** UI / Ambientación.

---

**176.** `SISTEMA_MAZMORRA_NODAL`

* **Función:** Generador procedural de mazmorras roguelite (`DungeonGraph`).
  Crea estrados con salas de combate, cofres, altares, élites y boss conectados por pasillos horizontales y verticales.
  Bloquea el uso de objetos no etiquetados con `[suministro]`, desvía el oro y reliquias a la Bolsa del Cadalso, implementa minimapa táctico interactivo (tecla `[Q]`) y visor de bolsa (tecla `[W]`).
* **Importancia:** Crítico / Núcleo.

---

**177.** `34_MODULO_CANDIL_Y_SUMINISTROS`

* **Función:** Motor del Candil del Inquisidor. Desgasta 1% de luz cada 2 pasos.
  Muestra el HUD superior acorazado con 4 fases (Radiante, Tenue, Penumbra, Oscuridad Total).
  Controla bonificaciones tácticas y de botín según la luz (en Oscuridad: +50% oro, Shinys x4, pero riesgo crítico rival y emboscadas).
  Gestiona saqueo de cadáveres y recarga en pebeteros.
* **Importancia:** Sistema importante.

---

**178.** `35_PARCHE_RETORNO_MENU_Y_LUZ_LIMPIA`

* **Función:** Elimina el flash de pantalla blanca y la transición congelada de 30 frames al salir de cualquier menú hacia un mapa oscuro.
  Fuerza el pre-renderizado de iluminación y niebla en el fotograma 0 (`fadein_speed = 0`).
* **Importancia:** Utilidad / Debug.

---

**179.** `36_MODULO_GUARDADO_TACTICO`

* **Función:** Control estricto de guardado anti-save-scumming.
  Prohíbe totalmente guardar dentro de mazmorras.
  En el exterior gasta un consumible (Ítem 25, ej: Kit de Acampada) descontándolo solo si el guardado se completa con éxito, o permite guardado gratuito en monolitos (`[punto_guardado]`).
* **Importancia:** Sistema importante.

---

**180.** `37_MODULO_PASILLOS_DINAMICOS`

* **Función:** Generación de contenido interactivo en pasillos de mazmorras: pebeteros góticos de hierro (emiten luz real y pueden consumirse para recargar el candil), cadáveres saqueables con tirada de ruleta y sombras acechantes que persiguen al jugador al contacto.
  Gestiona trampas rúnicas en suelo (Región 5).
* **Importancia:** Sistema importante.

---

**181.** `38_MODULO_EL_EJECUTOR`

* **Función:** Controlador del Verdugo Acechador (`Game_Ejecutor`).
  Funciona mediante un contador de pasos regresivo por estrato.
  El ritmo de luz modula el avance del verdugo: en luz radiante descuenta 1 paso cada 3 reales; en oscuridad total descuenta 4 por paso.
  Al llegar a 0, el verdugo desciende en el mapa persiguiendo al jugador a paso vivo.
* **Importancia:** Sistema importante.

---

**182.** `39_MODULO_SUMINISTROS_Y_CARTOGRAMAS`

* **Función:** Manejador de suministros tácticos exclusivos de mazmorra: Cartogramas de revelado de minimapa, Campana de Plomo (+80 pasos de respiro al Ejecutor), Cuña de Hierro (inmunidad a trampas), Sebo Alquímico (congela el desgaste de luz), Ceniza de Penitente (+50 PH) y Tiza de Exorcismo (escape en combate con candado estricto que prohíbe huir de Jefes o Élites).
* **Importancia:** Sistema importante.

---

**183.** `40_MODULO_GAME_FEEL_Y_TENSION`

* **Función:** Refuerzo de impacto físico y sensorial al romperse un Sello de Condena: ejecuta temblor violento de pantalla, destello rojo sangre y efectos sonoros de impacto pesado y cadenas quebradas (`SE_QUIEBRE_SELLO`, `SE_CADENA_ROTA`).
* **Importancia:** UI / Ambientación.

---

**185.** `44_MODULO_SISTEMAS_DE_JEFES`

* **Función:** Motor de combate para Jefes y Élites (`[boss]`, `[elite]`).
  Gestiona combates con múltiples fases de vida (`[fases_vida: N]`), asignación de pasivas fijas o por fase (`[pasiva_fase_N: Nombre]`) y blindaje multi-hit para que ataques repetidos no salteen transiciones de fase cuando el jefe llega a 0 PV.
* **Importancia:** Sistema importante.

---

**186.** `45_MODULO_REVANCHAS_BOSSES`

* **Función:** Sistema de revanchas para jefes derrotados.
  Fija un piso de nivel mínimo base (`[nivel_base: N]`); si el jugador lo supera, el jefe escala a la par del nivel máximo del equipo.
  Exige un peaje de invocación previo (Ítem 50, Efigie de Convocación) y entrega botín ponderado configurable.
* **Importancia:** Sistema importante.

---

**190.** `41_SISTEMA_CONTRATOS_INQUISITORIALES`

* **Función:** Tablón de edictos diarios en la posada (`Scene_TablonContratos`).
  Contratos de caza y entrega clasificados por rango, con restricciones de horario nocturno (`:solo_noche`), bloqueo de captura en el objetivo y renovación diaria automática a las 06:00 hs.
* **Importancia:** Sistema importante.

---

**192.** `42_MODULO_MENU_AJUSTES`

* **Función:** Menú de opciones de configuración (`Scene_SigilAjustes`) con paneles góticos: velocidad de combate (x2), modo de carrera por defecto, volumen maestro de BGM y SE, formato de reloj (12h/24h) y formato de fecha del calendario.
  Incluye el reloj analógico/digital del menú principal.
* **Importancia:** UI / Ambientación.

---

**194.** `46_MODULO_ENCUENTROS_ROAMING`

* **Función:** Monstruos visibles que patrullan en el mapa con conductas de IA (normal, agresivo, cauto, emboscada, huidizo).
  Al ser derrotados, se registran en `$game_system` y reaparecen según los días de respawn estipulados por mapa o evento (`[respawn: N]`), respetando el calendario del juego.
* **Importancia:** Sistema importante.

---

**196.** `MODULO_MINERIA`

* **Función:** Sistema de explotación de recursos minerales y gemas.
  Controla menas fijas y menas procedurales por región en mapas configurados con `[mineria_rangoN]`.
  Incorpora el minijuego de agilidad y reflejos de 3 etapas en barra oscilante con ventanas de acierto reducidas y doble tirada de gemas.
* **Importancia:** Sistema importante.

---

**201.** `MODULO_INVENTARIO`

* **Función:** Rediseño integral del inventario gótico vertical (`Scene_Inventario`).
  Clasifica los ítems en 5 categorías (Reliquias, Profesiones, Dungeon, Consumibles, Objetos Clave) sin depender de efectos de la BD.
  Soporta 4 criterios de ordenación interactiva, control de peso por ítem y prevención de cierres indeseados al usar objetos sobre monstruos.
* **Importancia:** Crítico / Núcleo.

---

**203.** `MODULO_MERCADERES`

* **Función:** Tienda gótica personalizada (`Scene_TiendaMercader`).
  Cada mercader posee capital de oro finito, acepta únicamente ciertos rubros de compra (`<rubro: ores>`), acumula excedente en sacos con riesgo de asalto por bandidos al reponer, y maneja stock limitado por bien con reposición cada X días y stock rotativo por calendario.
* **Importancia:** Sistema importante.

---

**205.** `MODULO_OBJETOS_ESPECIALES`

* **Función:** Gestión de ítems tácticos de campo:
  * Kits de Campamento: descanso configurable de 1 a 12 horas con avance del reloj y recuperación de PV.
  * Farol de Mano y Aceite: herramienta de iluminación manual con 12 horas de combustible.
  * Campana del Penitente (`[retorno_santuario]`): teletransporte inmediato al último santuario sin penalización de oro ni rotura de sellos.
* **Importancia:** Sistema importante.

---

**207.** `17_MODULO_VISUAL_BATTLER`

* **Función:** Controlador gráfico definitivo de combate. Dibuja los monstruos sobre los pedestales de la arena de batalla.
  Controla la respiración idle, embestidas cinéticas, retroceso por impacto, números flotantes con rebote físico (daño, crítico, cura, residual de estados, cambios directos de HP), cámara dinámica con zoom al atacar, hit-stop y partículas de ceniza ambiental.
* **Importancia:** UI / Ambientación. Debe ser el último script de la lista de carga.


## 3. Mapa de Ítems, Inventario y Escenas

### 3.1. Flujo de Ejecución e Intercepción de Ítems

Para lograr que objetos tácticos, cartogramas, suministros y kits de campamento funcionen dentro del menú y en batalla sin depender de efectos dummy (como "Cura 0 PV"), el proyecto implementa un protocolo de intercepción en cascada sobre `Game_BattlerBase`, `Game_Party` y `Scene_ItemBase`:


```text
[Selección en Menú/Inventario]
       │
       ▼
Game_BattlerBase#usable?
 ├── Si está en mazmorra: ¿Tiene [suministro] o [mazmorra]?
 │    NO ──> Bloqueado (Gris / Buzzer)
 └── SuministrosHandler#usable_segun_contexto?
      ├── Cartogramas: ¿Hay salas ocultas por revelar?
      ├── Suministros tácticos: ¿Está fuera de combate?
      └── Tiza de escape: ¿Está en batalla Y NO es Boss/Élite?
           │
           ▼ (Pasa filtros)
Game_Battler#item_test
 └── Devuelve TRUE si tiene etiquetas de suministro, aceite, caramelo, etc.
       │
       ▼
Scene_ItemBase#use_item / Scene_Inventario#use_item
 ├── Ejecuta efectos nativos
 ├── SuministrosHandler.aplicar_efecto(item)
 └── ¿Cerrar escena? (Tags <mapa>, <cerrar> o sin objetivo aliado ──> Scene_Map)
```

### 3.2. Catálogo Maestro de Etiquetas en Notas

#### A. En Objetos (Database -> Items)

| Etiqueta | Función | Script Responsable |
| :--- | :--- | :--- |
| `[suministro]` o `<suministro>` | Permite usar el objeto dentro de las mazmorras del Cadalso. | 176, 177, 201 |
| `[aceite:N]` | Al usarse en mazmorra, recarga N% de combustible al Candil del Inquisidor. | 177, 180 |
| `[aceite_farol]` | Recarga 12 horas completas de autonomía al Farol de Mano. | 205 |
| `[farol]` | Herramienta reutilizable para encender/apagar la luz del jugador en el mapa. | 205 |
| `[kit_campamento]` | Asienta campamento exterior: cura PV a monstruos vivos conscientes. | 205 |
| `[kit_campamento_consagrado]` | Campamento sagrado: cura PV y revive a caídos que conserven sellos. | 205 |
| `[retorno_santuario]` | Campana del Penitente: teleport al Santuario sin pérdida de oro. | 205 |
| `[revelar:TIPO]` | Cartograma: revela salas en minimapa (`jefes`, `altares`, `cripta`, `tesoros`, `todo`). | 182 |
| `[campana_verdugo]` | Otorga +80 pasos de respiro antes de que despierte El Ejecutor. | 182 |
| `[cuna_trampas]` | Otorga 80 pasos de inmunidad total a trampas rúnicas de suelo. | 182 |
| `[sebo_luz]` | Congela el desgaste de combustible del candil durante 60 pasos. | 182 |
| `[ceniza_ph]` | Concede +50 PH (TP) al líder del equipo dentro o fuera de combate. | 182 |
| `[tiza_escape]` | Fuga garantizada de batallas (bloqueada contra Jefes y Élites). | 182 |
| `[amuleto_retirada]` | Evacuación de emergencia: rescata el 50% del oro y fragmentos de la bolsa. | 182 |
| `[caramelo_raro]` o `[:N]` | Sube 1 o N niveles respetando el Level Cap de la Variable 20. | 146 |
| `[reroll_naturaleza]` | Re-sortea la inclinación de estadísticas del monstruo en el menú. | 128 |
| `<reinicio_arbol>` | Reinicia todos los nodos del Árbol de Pasivas y devuelve los puntos. | 165 |
| `[capsula]` o `[capsula:X]` | Sigil de confinamiento: activa la fórmula y ritual de captura con bonus X. | 143, 156 |
| `[restaurar_sello:N]` | Restaura N Sellos de Condena perdidos a un monstruo vivo. | 128, 129 |
| `[romper_cadalso]` | Purificación milagrosa: revive a un monstruo de Alma Quebrada. | 128, 129 |
| `<clave>` | Objeto clave de inventario (`itype_id = 2`). | 201 |
| `<herramienta>` | Clasifica el objeto en la pestaña de Profesiones -> Herramientas. | 201 |
| `<rubro: ores/gemas/etc>` | Clasifica el recurso para venta exclusiva a mercaderes interesados. | 196, 201, 203 |
| `<peso: X.X>` | Define el peso individual del objeto para la ordenación del inventario. | 201 |
| `<cerrar>` | Fuerza el cierre automático de la escena de inventario tras usarse. | 201 |

#### B. En Habilidades (Database -> Skills)

| Etiqueta | Función | Script Responsable |
| :--- | :--- | :--- |
| `[tipo:Elemento]` | Elemento de la habilidad (*Fuego, Tierra, Agua, Viento, Luz, Oscuridad, Vacío, Psíquico, Normal, Espectro*). | 129 |
| `[potencia:N]` | Potencia base para el cálculo de daño escalado y filtros de IA. | 129, 130, 173 |
| `[categoria:estado]` o `[es_estado]` | Identifica técnicas de soporte/debuff que no causan daño directo. | 129, 130 |
| `[definitiva]` o `[ultimate]` | Habilidad definitiva de Slot 6 (requiere 100% de PH / Despertar). | 129 |
| `[max_usos:N]` | Límite máximo de usos (PP) antes de requerir descanso. | 129 |
| `[golpes:A-B]` | Ataque multi-hit con cantidad de golpes aleatoria entre A y B. | 129, 155 |
| `[prioridad:N]` | Modificador de velocidad de turno (+1 veloz, -1 lento, +4 protección). | 160 |
| `[proteccion]` | Bloqueo absoluto de ataques en el turno actual con decaimiento por uso continuo. | 160 |
| `[sin_contacto]` | Ataque físico que no activa pasivas de contacto (*Piel Tosca, Cuerpo Llama*). | 131 |
| `[invoca_clima:nombre]` | Invoca una anomalía climática por 5 turnos. | 145 |
| `[buff:stat:etapa]` | Aplica incremento de etapas (-4 a +4) sobre el objetivo. | 159 |
| `[user_buff:stat:etapa]` | Aplica incremento de etapas sobre el propio usuario al atacar. | 159 |
| `[user_escudo_dano:N]` | Forja un escudo protector igual al N% del daño real infligido. | 132 |
| `[user_escudo:N]` / `[escudo:N]` | Otorga una barrera rúnica de N puntos de absorción planos. | 132 |

#### C. En Monstruos y Enemigos (Database -> Enemies & Actors)

| Etiqueta | Función | Script Responsable |
| :--- | :--- | :--- |
| `[actor:ID]` | Asigna el ID del actor base que define apariencia, stats y tipos del enemigo. | 128 |
| `[nivel:N]` o `[nivel:A-B]` | Fija el nivel del enemigo o un rango aleatorio (inmune al escalado de zona). | 128, 135 |
| `[nivel_base:N]` | Piso mínimo garantizado para un Jefe en combates de historia y revanchas. | 186 |
| `[bst:N]` | Base Stat Total del monstruo (por defecto 300). | 128, 173 |
| `[arquetipo:nombre]` | Distribución porcentual de estadísticas base (*coloso, tanque, berserker, etc.*). | 128, 173 |
| `[etapa:nombre]` | Etapa evolutiva (*inicial, intermedio, adulto, mitico*) y tope de forja de rango. | 134 |
| `[rango:N]` | Rango de forja rúnica del enemigo (0 a III). | 134 |
| `[boss]` o `[jefe]` | Aplica zoom de jefe, lógica de fases múltiples y oculta anuncios de reliquias. | 144, 185, 207 |
| `[elite]` | Identifica al enemigo como Élite (aumenta escala de EXP y botín). | 136, 185 |
| `[fases_vida:N]` | Cantidad de sellos/barras de vida consecutivas del combate de Jefe. | 185 |
| `[pasiva_fija:Nombre]` | Pasiva garantizada durante todo el encuentro del Jefe. | 185 |
| `[pasiva_fase_N:Nombre]` | Pasiva específica que se activa al entrar en la Fase N. | 185 |
| `[reliquia_arma:ID]` | Fuerza al enemigo a portar el arma con ese ID exacto. | 144 |
| `[reliquia_armadura:ID]` | Fuerza al enemigo a portar la armadura/talismán con ese ID exacto. | 144 |
| `[ia_manual]` | Desactiva la IA táctica avanzada y usa la toma de decisiones por defecto de VX Ace. | 130 |
| `[captura:N]` | Tasa base de captura (0 a 255). 0 hace al monstruo inmune a Sigils. | 143 |

#### D. En Propiedades del Mapa y Eventos

| Etiqueta | Ubicación | Función | Script Responsable |
| :--- | :--- | :--- | :--- |
| `[clima:nombre]` | Nota del Mapa | Fija un clima atmosférico continuo en exploración y batallas. | 145 |
| `[dark:N]` o `[:tinte]` | Nota del Mapa | Oscuridad ambiental fija (0-255) y tinte (*frio, calido, verde, rojo, violeta*). | 170 |
| `[toque_de_queda]` | Nota del Mapa | Activa campanas y transición cinematográfica nocturna a las 19:00 hs. | 170 |
| `[niebla:estilo]` | Nota del Mapa | Capa procedural de niebla (*ceniza, pantano, espectral, nubes*). | 171 |
| `[niebla_fija]` | Nota del Mapa | Niebla permanente activa las 24 horas sin sorteo diario de clima. | 171 |
| `[pool_salvaje:ID:peso]` | Nota del Mapa | Tropas de combate que aparecen en el mapa con ponderación de peso. | 194 |
| `[respawn:N]` / `[N m]` | Mapa / Evento | Días o meses (15 días) para que reaparezcan los monstruos roaming derrotados. | 194 |
| `[mineria_rangoN]` | Nota del Mapa | Activa el mapa como zona minera habilitando menas de rango 1 a N. | 196 |
| `[mineria_max:N]` | Nota del Mapa | Cupo máximo de menas activas simultáneas en el mapa. | 196 |
| `[roaming]` o `[salvaje]` | Nota de Evento | Convierte al evento en un monstruo visible con IA de patrulla y persecución. | 194 |
| `[conducta:tipo]` | Mapa / Evento | Comportamiento del roaming (*normal, agresivo, cauto, emboscada, huidizo*). | 194 |
| `[light:radio:tipo:est]` | Nombre / Comentario | Fuente de luz en evento (radio en px, color y estilo de parpadeo). | 170 |
| `[puerta:direccion]` | Nombre de Evento | Puerta nodal de mazmorra (*norte, sur, este, oeste*). | 176 |
| `[pasillo:direccion]` | Nombre de Evento | Salida de extremo de pasillo de mazmorra. | 176 |
| `[slot_antorcha]` | Nombre de Evento | Hueco de pasillo que genera un pebetero interactivo de hierro. | 180 |
| `[slot_cadaver]` | Nombre de Evento | Hueco de pasillo que genera un cadáver saqueable. | 180 |
| `[slot_sombra]` | Nombre de Evento | Hueco de pasillo que genera una sombra acechante hostil. | 180 |
| `[mision:ID]` | Nombre de Evento | Vincula la presencia del evento al estado activo del contrato ID. | 190 |
| `[punto_guardado]` | Nombre de Evento | Monolito de guardado táctico gratuito. | 179 |

## 4. Reglas del Proyecto y Puntos Sensibles

### 4.1. Orden de Carga Estricto y Conflictos Potenciales

El orden numérico de los archivos `.txt` debe respetarse rigurosamente en el Editor de Scripts de RPG Maker VX Ace:

1. **`00_BASE_PANTALLA` y `00_BASE_ETIQUETAS` deben ir primero:** Cualquier script que inicialice buffers gráficos (como `17_MODULO_VISUAL_BATTLER`) o lea notas al compilarse fallará si la pantalla no tiene su resolución de 640 × 480 px o si el módulo `Etiquetas` no está instanciado.
2. **`13_MODULO_PRIORIDAD_Y_PROTECCION` debe cargar después de `10_MODULO_DESPERTAR`:** Ambos scripts intervienen en `BattleManager.make_action_orders`. El Despertar de Viento (*Ráfaga*) otorga prioridad absoluta; el módulo 13 debe ser el último en ejecutar el ordenamiento para superponer la Ráfaga sobre las prioridades nativas (`[prioridad:N]`) y la velocidad pura.
3. **`19_MODULO_BALANCE` redefine el daño base:** Sustituye la fórmula de estadísticas del módulo 01 y la fórmula de daño de `Game_Battler`. Todo módulo que calcule o estime daño (`EnemyAI`, `Habilidades Especiales`, `VisualBattler`) depende de los métodos `dano_base` y `param_base` de este script.
4. **`17_MODULO_VISUAL_BATTLER` debe ser el último script de la lista:** Realiza hooks sobre el ciclo completo de animación, reemplaza el dibujo de sprites de batalla, intercepta el daño para coordinar la cámara, hit-stop, destellos y números flotantes.

### 4.2. Convenciones de Sobrescritura y Patrón Alias

* **Protección de partidas guardadas:** Al añadir nuevas variables a `Game_System` o `Game_Actor`, siempre utilizar lectores con operador de asignación condicional o fallback:

  ```ruby
  def variable_propia
    @variable_propia ||= VALOR_POR_DEFECTO
  end
  ```

* **Evitar re-alias en caliente:** Todo hook que utilice `alias` en clases cuyos métodos puedan ser recargados en pruebas de batalla (`$BTEST`) debe protegerse comprobando que el alias no exista previamente:

  ```ruby
  alias nuevo_metodo metodo_original unless method_defined?(:nuevo_metodo)
  ```

* **Intercepción de uso de ítems custom:** Para crear un consumible que no dependa de la base de datos de RPG Maker, **no** le asignes efectos mágicos artificiales. Debe tener:
  * En la BD: Ocasión correspondiente (*Solo en Menú* o *Siempre*), Alcance (*El Usuario* o *1 Aliado*).
  * En el código: Hookear `Game_BattlerBase#item_conditions_met?`, `Game_Battler#item_test` (para que devuelva `true` cuando detecte la etiqueta en la nota) y aplicar el efecto dentro de `item_apply` o `consume_item`.

### 4.3. Reglas Inviolables de los Sellos de Condena (Muerte)

* **Monstruos capturados y transferidos:** Un enemigo capturado en batalla que entra al equipo o se guarda en la PC mediante `MonsterCloner.clone_and_add` se inicializa con todos sus sellos intactos mediante `actor.init_sellos_alma`.
* **Pérdida estricta de sellos:** La pérdida de sellos al morir (`add_new_state(death_state_id)`) está condicionada estrictamente a que el actor sea el **monstruo activo en el frente de batalla** (`$game_party.battle_members[0] == self`). Los monstruos en la reserva o en la PC que reciban daño indirecto o caigan debilitados fuera del combate activo **nunca** deben perder sellos de vida.
* **Alma Quebrada:** Si `sellos_actuales <= 0`, el método `alma_quebrada?` devuelve `true`. Esta condición inhabilita al monstruo para participar en combates, aprender en el yunque, recibir curación de campamentos comunes o ser revivido con pociones convencionales. La única excepción son los objetos que contengan la etiqueta `[romper_cadalso]` o la red de seguridad del **Santuario** cuando no quedan más monstruos útiles en toda la partida.

## 5. Tabla de Integración de Escenas y Ventanas

La siguiente matriz documenta las escenas creadas o reescritas por los módulos del proyecto y las ventanas que componen su interfaz:

| Escena | Módulos Involucrados | Ventanas Principales | Propósito y Controles Clave |
| :--- | :--- | :--- | :--- |
| `Scene_Battle` | 129, 130, 138, 139, 142, 144, 145, 175, 207 | `Window_BattleLog`, `Window_ActorCommand`, `Window_RelevoList`, `Window_CombatLogList`, `Window_InspeccionRival`, `Sprite_BattlePanel` | Combate 1v1 con relevos, menú contextual, registro histórico a 18pt, inspección del rival y visualización de pedestales. |
| `Scene_MonsterPC` | 141 | `Window_PCBoxHeader`, `Window_PCGrid`, `Window_PCMiniPreview`, `Window_PCActionMenu`, `Window_PCDetailStats`, `Window_PCDetailSkillList` | Gestión de 200 monstruos en 8 cajas. `[Q/W]` cambia caja, `[Shift]` conmuta con equipo, `[Z]` abre menú contextual. |
| `Scene_SkillChoice` | 129, 141 | `Window_SkillChoiceBanner`, `Window_SkillChoiceHelp`, `Window_SkillChoiceList`, `Window_SkillChoiceStats` | Aprendizaje de habilidades al subir de nivel (límite 5 técnicas). Permite olvidar una técnica existente o rechazar la nueva. |
| `Scene_Talents` | 163 | `Window_TalentHeader2D`, `Window_TalentGrid2D`, `Window_TalentHelp2D`, `Window_TalentControles` | Asignación de puntos en los 3 Senderos (*Mártir, Verdugo, Hereje*). `[Q/W]` cambia sendero, `[Shift]` cambia monstruo, `[Z]` aprende. |
| `Scene_ArbolPasivas` | 164, 165, 166 | `Window_ArbolCabecera`, `Window_ArbolDetalle`, `Window_ArbolControles`, `Window_ArbolConfirmar`, Viewport virtual (3028×3028) | Navegación 2D y compra en el Macro-Árbol de 200 nodos. `[Flechas]` mueven cursor, `[Q/W]` saltan cuadrante, `[Z]` compra. |
| `Scene_Inventario` | 201 | `Window_InvCabecera`, `Window_InvCategorias`, `Window_InvLista`, `Window_InvDetalle`, `Window_InvControles`, `Window_InvActores` | Inventario gótico vertical con 5 categorías. `[Shift]` conmuta criterio de orden, `[A]` invierte sentido, `[Z]` usa consumible. |
| `Scene_TiendaMercader` | 203 | `Window_TiendaCabecera`, `Window_TiendaComandos`, `Window_TiendaMercader`, `Window_TiendaLista`, `Window_TiendaDetalle`, `Window_TiendaCantidad` | Comercio temático. Solo lista lo que el mercader compra/vende. Muestra liquidez, carga de excedente y stock limitado. |
| `Scene_Mineria` | 196 | `Window_MineriaJuego` | Minijuego de extracción en 3 fases de dificultad creciente. `[Z]` para detener el marcador en la zona de impacto verde. |
| `Scene_TablonContratos` | 190 | `Window_ContratosList`, `Window_ContratoDetalle` | Gestión de misiones inquisitoriales de caza y entrega. `[Z]` jura el edicto o cobra la recompensa si los objetivos fueron purgados. |
| `Scene_SigilAjustes` | 192 | `Window_SigilAjustesCabecera`, `Window_SigilAjustesList`, `Window_SigilAjustesDetalle`, `Window_SigilAjustesControles` | Menú de ajustes: ritmo de combate, carrera automática, volumen BGM/SE, formato de hora (12h/24h) y notación de calendario. |
| `Scene_PeajeSangre` | 176, 183 | `Window_AltarParty` | Ritual obligatorio de entrada al Estrato I: elige qué monstruo del equipo entrega 1 Sello de Condena para cruzar el umbral. |
| `Scene_BolsaExpedicion` | 176 | `Window_BolsaExpedicionList` | Consulta en tiempo real (tecla `[W]`) del oro, fragmentos y reliquias retenidos en riesgo dentro del Cadalso. |
| `Scene_AltarSacrificio` | 174 | `Window_AltarParty`, `Window_AltarSkillPool`, `Window_AltarForgetSkill` | Pacto de sangre: sacrifica permanentemente 1 sello de vida para aprender artes prohibidas y coberturas avanzadas. |
| `Scene_AltarReroll` | 174 | `Window_AltarParty` | Altar de la Esencia: muta proceduralmente la Naturaleza del monstruo seleccionado alterando sus bonificaciones de estadísticas. |
| `Scene_AltarSagrado` | 174 | `Window_AltarParty` | Altar milagroso (1% de aparición): restaura 1 Sello de Condena perdido a un monstruo que conserve su vínculo vital. |

---

*Fin del documento de arquitectura maestra.*

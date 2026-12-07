Documentación Técnica Maestra del Proyecto: Sigil

Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
Resolución: 640 × 480 px (Viewport panorámico corregido)
Estilo: Dark Fantasy / Monster-Taming Táctico / Dungeon Crawler Roguelite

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
| 126 | `00_BASE_PANTALLA` | Crítico / Núcleo | `Graphics`, `Spriteset_Battle`, `Scene_Title`, `Scene_Map` |
| 127 | `00_BASE_ETIQUETAS` | Crítico / Núcleo | Módulo `Etiquetas` (utilizado por el 100% de los scripts) |
| 128 | `01_MODULO_CORE_MONSTRUOS` | Crítico / Núcleo | `Game_Actor`, `Game_Enemy`, `MonsterCloner`, `DataManager` |
| 129 | `02_MODULO_MOTOR_COMBATE` | Crítico / Núcleo | `Scene_Battle`, `BattleManager`, `MonsterTypes`, `CombatLog` |
| 130 | `03_MODULO_IA_ENEMIGO` | Sistema importante | `EnemyAI`, `Game_Enemy`, `BattleManager`, `MonsterTypes` |
| 131 | `04_MODULO_PASIVAS` | Sistema importante | `PassiveManager`, `PassiveConfig`, `Game_BattlerBase`, `BattleManager` |
| 132 | `05_MODULO_HABILIDADES_ESPECIALES` | Sistema importante | `Game_Battler`, `Game_BattlerBase`, `BattleManager`, `BalanceConfig` |
| 134 | `06_MODULO_RANGOS_Y_ETAPAS` | Sistema importante | `RangoConfig`, `RangoSystem`, `Game_Actor`, `Game_Enemy` |
| 135 | `31_MODULO_ESCALADO_ZONAS` | Sistema importante | `ZonaEscalado`, `Game_Player`, `Game_Enemy`, `DungeonManager` |
| 136 | `33_MODULO_EXP_TACTICA` | Sistema importante | `LevelCap`, `Game_Actor`, `BattleManager`, `Sigil_LevelUpNotice` |
| 138 | `07_MODULO_UI_Y_GRAFICOS_DARK_FANTASY` | UI / Ambientación | `BattleHUD`, `EtapaIconos`, `Window_Help`, `Sprite_BattlePanel` |
| 139 | `08_MODULO_UI_DARK_FANTASY_GLOBAL` | UI / Ambientación | `DarkFantasyTheme`, `DarkFantasyWindow`, `Scene_MenuBase` |
| 141 | `09_MODULO_SISTEMA_PC_POKEMON_DARK_FANTAS` | Sistema importante | `PCBoxConfig`, `Scene_MonsterPC`, `MonsterCloner` |
| 142 | `10_MODULO_DESPERTAR` | Sistema importante | `DespertarConfig`, `Despertar`, `Game_Battler`, `Scene_Battle` |
| 143 | `12_MODULO_CAPTURA` | Sistema importante | `CapturaConfig`, `Captura`, `CapturaVisual`, `Scene_Battle` |
| 144 | `14_MODULO_RELIQUIAS_Y_EQUIPAMIENTO` | Sistema importante | `ReliquiasConfig`, `ReliquiaPool`, `Game_Actor`, `Scene_Equip` |
| 145 | `15_MODULO_CLIMAS` | Sistema importante | `WeatherConfig`, `Sigil_FXGen`, `WeatherManager`, `Scene_Battle` |
| 146 | `16_MODULO_CARAMELO_RARO` | Sistema importante | `CarameloRaro`, `Scene_ItemBase`, `LevelCap` |
| 147 | `18_MODULO_SANTUARIO` | Sistema importante | `SantuarioConfig`, `Santuario`, `BattleManager`, `Scene_Map` |
| 149 | `20_MODULO_PANTALLAS_OSCURAS` | UI / Ambientación | `PantallasConfig`, `Window_TitleCommand`, `Window_CarameloCantidad` |
| 150 | `21_MODULO_COMODIDAD` | Utilidad / Debug | `Window_BattleLog`, `Scene_Skill`, `Scene_Equip` |
| 151 | `22_MODULO_ESTADOS_VISIBLES` | UI / Ambientación | `BattleHUD`, `Sprite_BattlePanel` |
| 152 | `23_MODULO_REGLAS_DE_ESTADOS` | Sistema importante | `ParalisisConfig`, `Paralisis`, `Game_Battler` |
| 153 | `24_MODULO_AWAKENING_FX` | UI / Ambientación | `AwakeningFX`, `Sigil_FXGen`, `Scene_Battle` |
| 155 | `26_MODULO_FLUIDEZ_Y_ANIMACIONES` | Utilidad / Debug | `AyudaCache`, `Window_Help`, `Scene_Battle` |
| 156 | `27_MODULO_CAPTURA_SIGIL` | UI / Ambientación | `CapturaSigilConfig`, `CapturaVisual`, `Sigil_FXGen` |
| 157 | `28_MODULO_MODIFICADORES` | UI / Ambientación | `BuffConfig`, `Modificadores`, `Sprite_BattlePanel` |
| 158 | `29_MODULO_PASIVAS_NUEVAS` | Sistema importante | `PassiveManager`, `Game_Battler` (Transmutación Rúnica) |
| 159 | `30_MODULO_SISTEMA_BUFFS_Y_DEBUFFS` | Sistema importante | `TacticalBuffs`, `Game_BattlerBase`, `Game_Battler` |
| 160 | `13_MODULO_PRIORIDAD_Y_PROTECCION` | Sistema importante | `Prioridad`, `Proteccion`, `BattleManager`, `Scene_Battle` |
| 163 | `32_MODULO_SISTEMA_DE_TALENTOS` | Sistema importante | `Sigil_Talents`, `Game_Actor`, `Scene_Talents`, `Scene_Menu` |
| 164 | `32B_MODULO_ARBOL_DE_PASIVAS` | Sistema importante | `Sigil_Arbol` (Grafo estático, 200 nodos, validador) |
| 165 | `32D_MODULO_ARBOL_COMPRAS` | Sistema importante | `Sigil_Arbol`, `Game_Actor` (Reglas y gasto de puntos) |
| 166 | `32C_MODULO_ARBOL_VISOR` | UI / Ambientación | `Sigil_ArbolUI`, `Scene_ArbolPasivas`, Viewport virtual |
| 170 | `MODULO_LUCES_Y_CICLOS_DIA_NOCHE` | UI / Ambientación | `LightingConfig`, `LightTextureCache`, `Game_System`, `Spriteset_Map` |
| 171 | `MODULO_NIEBLAS_Y_NUBES` | UI / Ambientación | `NieblaConfig`, `NieblaProcedural`, `Spriteset_Map` |
| 173 | `19_MODULO_BALANCE` | Crítico / Núcleo | `BalanceConfig`, `Game_Actor#param_base`, `Game_Battler#dano_base` |
| 174 | `MODULO_ALTAR_RUNICO` | Sistema importante | `AltarConfig`, `DungeonAltar`, `DungeonRoom`, `Sprite_Character` |
| 175 | `43_MODULO_INSPECCION` | UI / Ambientación | `InspeccionConfig`, `Inspeccion`, `Window_PartyCommand` |
| 176 | `SISTEMA_MAZMORRA_NODAL` | Crítico / Núcleo | `DungeonConfig`, `DungeonManager`, `DungeonGraph`, `Game_Party` |
| 177 | `34_MODULO_CANDIL_Y_SUMINISTROS` | Sistema importante | `CandilConfig`, `CandilInquisidor`, `Sprite_CandilHUD` |
| 178 | `35_PARCHE_RETORNO_MENU_Y_LUZ_LIMPIA` | Utilidad / Debug | `Spriteset_Map`, `Scene_Map` (Eliminación de parpadeo 0 frames) |
| 179 | `36_MODULO_GUARDADO_TACTICO` | Sistema importante | `SaveConfig`, `PuntoGuardado`, `Window_MenuCommand` |
| 180 | `37_MODULO_PASILLOS_DINAMICOS` | Sistema importante | `PasillosConfig`, `DungeonHallway`, `Game_Event`, `Game_Player` |
| 181 | `38_MODULO_EL_EJECUTOR` | Sistema importante | `EjecutorConfig`, `EjecutorManager`, `Game_Ejecutor` |
| 182 | `39_MODULO_SUMINISTROS_Y_CARTOGRAMAS` | Sistema importante | `SuministrosHandler`, `CartogramasSystem`, `DungeonManager` |
| 183 | `40_MODULO_GAME_FEEL_Y_TENSION` | UI / Ambientación | `GameFeelConfig`, `Game_Actor#perder_sello!` |
| 185 | `44_MODULO_SISTEMAS_DE_JEFES` | Sistema importante | `BossSystemConfig`, `Game_Enemy` (Fases, multi-hit blindado) |
| 186 | `45_MODULO_REVANCHAS_BOSSES` | Sistema importante | `RevanchasConfig`, `RevanchasBoss`, `ZonaEscalado` |
| 190 | `41_SISTEMA_CONTRATOS_INQUISITORIALES` | Sistema importante | `ContratosConfig`, `ContratosManager`, `Scene_TablonContratos` |
| 192 | `42_MODULO_MENU_AJUSTES` | UI / Ambientación | `Game_System`, `Scene_SigilAjustes`, `Window_SigilRelojMenu` |
| 194 | `46_MODULO_ENCUENTROS_ROAMING` | Sistema importante | `RoamingConfig`, `RoamingSystem`, `Game_Event` |
| 196 | `MODULO_MINERIA` | Sistema importante | `Mineria`, `Scene_Mineria`, `Sprite_MineriaNodo` |
| 201 | `MODULO_INVENTARIO` | Crítico / Núcleo | `Inventario`, `Scene_Inventario`, `Scene_MenuBase` |
| 203 | `MODULO_MERCADERES` | Sistema importante | `Mercaderes`, `Scene_TiendaMercader` |
| 205 | `MODULO_OBJETOS_ESPECIALES` | Sistema importante | `FarolConfig`, `Window_CampamentoHoras`, `Scene_ItemBase` |
| 207 | `17_MODULO_VISUAL_BATTLER` | UI / Ambientación | `VisualBattlerConfig`, `VisualBattler`, `Sprite_Battler` |

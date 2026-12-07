# VERSIÓN 0.4.0 | 2026-12-02 | ETAPA 1: grafo del árbol (datos + validador). 3 carriles + compuertas de 3 opciones.
#==============================================================================
# ■ 32B_MODULO_ARBOL_DE_PASIVAS  (ETAPA 1 de 5)
#------------------------------------------------------------------------------
# Motor: RPG Maker VX Ace (RGSS3 / Ruby 1.9.2)
#
# QUÉ HACE ESTA ETAPA
#   Define el árbol como un GRAFO (200 nodos) y lo VALIDA contra las reglas de
#   diseño. NO cambia nada del juego: no toca el módulo 32, ni el combate, ni
#   los menús. Solo se carga, y en modo prueba escribe "Arbol_validacion.txt".
#
# ETAPAS
#   1) Grafo + validador (esta)          4) Conexión con el motor (módulo 32)
#   2) Visor 2D con cámara               5) Presets de BOSS / ELITE
#   3) Compra de nodos y reinicio
#
# COMPUERTAS: EN CADA NODO ESPECIAL, NOTABLE O KEYSTONE HAY 3 OPCIONES
#   Una compuerta son 3 nodos paralelos (misma distancia al centro, mismo
#   :grupo). Se pasa por UNO de ellos (en la etapa 3 solo se podrá comprar 1
#   por compuerta). Los 3 se unen antes y después con un nodo menor.
#
# ESTRUCTURA DE CADA CUADRANTE (72 nodos, iguales en los 4)
#   Entre compuertas el camino NO es de un solo carril: hay 3 CARRILES paralelos.
#     carril a = estadística principal del cuadrante
#     carril b = PV y VEL
#     carril c = estadística secundaria y daño crítico
#   En cada paso se elige entre 3 nodos distintos. Los carriles se juntan en un
#   nodo único, pasan por una COMPUERTA de 3 opciones y se vuelven a abrir.
#
#   centro -> nodo (d1) -> carriles d2-d5 -> nodo (d6)
#   -> COMPUERTA 1 (d7): 3 especiales de ESTADÍSTICA distintos
#   -> nodo (d8)  -> carriles d9-d11  -> nodo (d12)
#   -> COMPUERTA 2 (d13): 3 notables
#   -> nodo (d14) -> carriles d15-d17 -> nodo (d18)
#   -> COMPUERTA 3 (d19): 3 notables
#   -> nodo (d20) -> carriles d21-d23 -> nodo (d24)
#   -> COMPUERTA 4 (d25): 3 especiales de TALENTO
#   -> nodo (d26) -> carriles d27-d29 -> 3 KEYSTONES (d30), una al final de cada carril
#   Ruta más corta a cualquier keystone: 25 menores + 2 especiales + 2 notables
#   + 1 keystone = 30 puntos.
#   Además hay 16 PUENTES entre cuadrantes vecinos (ATQ-DEF-MAT-MDF-ATQ). Salen
#   de costado desde los nodos únicos de los niveles 6 y 14 y nunca acortan la
#   ruta a una keystone.
#
# TALENTOS SIN RANGOS: en este árbol los talentos no suben de rango. Cada nodo
#   da el RANGO MEDIO entre 1 y el máximo del talento (el .5 redondea hacia
#   arriba): máx. 1 -> 1, máx. 2 -> 2, máx. 3 -> 2. Se ve en :rango y se puede
#   cambiar a mano. Los especiales de talento usan siempre rango 1.
#
# POSICIONES (:pos => [x, y]) EN EL PLANO VIRTUAL (usadas por el visor 2D)
#   Plano de 3028 x 3028 px con el centro en (1514, 1514). ATQ crece hacia el
#   Sur, MAT al Norte, DEF al Este y MDF al Oeste (46 px por punto de ruta, 64 px
#   entre carriles). Si agregás un nodo, ponele :pos; el validador revisa que no
#   se pisen.
#
# LÍMITES DE COMPRA (se aplican en la etapa 3)
#   45 puntos totales (Nv. 10 y cada 2 niveles) | 30 por cuadrante
#   máx. 2 notables en TODO el árbol | máx. 1 keystone en TODO el árbol
#   máx. 2 especiales por cuadrante   | 1 opción por compuerta | menores sin límite
#
# CÓMO EDITAR
#   Cada nodo de NODOS es una línea editable:
#     :tipo    => :menor / :especial / :notable / :keystone / :puente
#     :efecto  => { :atk_pct => 2 }  (estadística)  o  { :talento => :id, :rango => n }
#     :pos     => [x, y] en el plano (el visor 2D usa esto)
#     :grupo   => nombre de la compuerta (las 3 opciones comparten el mismo)
#     :relleno => true  (talento repetido a propósito: es un hueco para cambiar luego)
#     :vec     => ids de los nodos vecinos (tienen que ser recíprocos)
#   Estadísticas: :atk_pct :mat_pct :def_pct :mdf_pct :cdmg_pct (daño crítico)
#                 (en %), :mhp_flat (PV), :agi_flat (VEL)
#   PARA REEMPLAZAR UN RELLENO: cambiá el :talento (y el :rango y el :nombre) de
#   ese nodo por otro que exista en el módulo 32. Nada más.
#   Después de editar, probá el juego en modo prueba (F12): se regenera
#   Arbol_validacion.txt y avisa si algo rompe una regla.
#
# DÓNDE PEGARLO: justo debajo del módulo 32 (talentos), como script nuevo.
#==============================================================================

module Sigil_Arbol
  CENTRO = "centro"

  #----------------------------------------------------------------------------
  # REGLAS DE DISEÑO (el validador las comprueba)
  #----------------------------------------------------------------------------
  PUNTOS_TOTALES                  = 45   # a Nv. 99 (módulo 32: desde Nv. 10, cada 2 niveles)
  PUNTOS_POR_CUADRANTE            = 30
  LIMITE_NOTABLES                 = 2    # de COMPRA, en todo el árbol
  LIMITE_KEYSTONES                = 1    # de COMPRA, en todo el árbol
  LIMITE_ESPECIALES_POR_CUADRANTE = 2    # de COMPRA
  RUTA_KEYSTONE                   = 30   # costo de la ruta más corta a una keystone
  COMPOSICION_RUTA                = [25, 2, 2, 1, 0]  # menores, especiales, notables, keystone, puentes
  NODOS_POR_CUADRANTE             = 70..75
  OPCIONES_POR_COMPUERTA          = 3
  ESPECIALES_POR_CUADRANTE        = 6    # 2 compuertas de 3
  NOTABLES_POR_CUADRANTE          = 6    # 2 compuertas de 3
  KEYSTONES_POR_CUADRANTE         = 3    # 1 compuerta de 3
  TOPE_PORCENTAJE                 = 50   # máx. de % de una misma estadística en una ruta a una keystone
  TOPE_PV_PLANO                   = 300
  TOPE_VEL_PLANA                  = 30

  # Plano virtual del visor 2D
  PLANO            = [3028, 3028]
  CENTRO_POS       = [1514, 1514]
  DIST_MIN_NODOS   = 40     # distancia mínima entre dos nodos (px)

  # Escribir Arbol_validacion.txt al iniciar el juego en modo prueba (F12)
  VALIDAR_AL_INICIAR = true
  ARCHIVO_REPORTE    = "Arbol_validacion.txt"

  CUADRANTES = [:atk, :mat, :def, :mdf]   # Sur, Norte, Este, Oeste
  TIPOS      = [:menor, :especial, :notable, :keystone, :puente]
  NOMBRE_CUADRANTE = { :atk => "ATQ (Sur)", :mat => "MAT (Norte)", :def => "DEF (Este)", :mdf => "MDF (Oeste)" }
  NOMBRE_STAT = { :atk_pct => "ATQ", :mat_pct => "MAT", :def_pct => "DEF", :mdf_pct => "MDF",
                  :cdmg_pct => "Daño Crítico", :mhp_flat => "PV", :agi_flat => "VEL" }

  #----------------------------------------------------------------------------
  # LOS NODOS
  #----------------------------------------------------------------------------
  NODOS = {
    # ---- CUADRANTE ATQ (Sur) ----
    "atk_d01" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1514, 1604], :vec => ["centro", "atk_a02", "atk_b02", "atk_c02"] },
    "atk_d06" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 1834], :vec => ["atk_a05", "atk_b05", "atk_c05", "atk_s0a", "atk_s0b", "atk_s0c", "puente_atk_def_1", "puente_mdf_atk_2"] },
    "atk_d08" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1514, 1926], :vec => ["atk_s0a", "atk_s0b", "atk_s0c", "atk_a09", "atk_b09", "atk_c09"] },
    "atk_d12" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 2110], :vec => ["atk_a11", "atk_b11", "atk_c11", "atk_n0a", "atk_n0b", "atk_n0c"] },
    "atk_d14" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1514, 2202], :vec => ["atk_n0a", "atk_n0b", "atk_n0c", "atk_a15", "atk_b15", "atk_c15", "puente_atk_def_3", "puente_mdf_atk_4"] },
    "atk_d18" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 2386], :vec => ["atk_a17", "atk_b17", "atk_c17", "atk_n1a", "atk_n1b", "atk_n1c"] },
    "atk_d20" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1514, 2478], :vec => ["atk_n1a", "atk_n1b", "atk_n1c", "atk_a21", "atk_b21", "atk_c21"] },
    "atk_d24" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 2662], :vec => ["atk_a23", "atk_b23", "atk_c23", "atk_s1a", "atk_s1b", "atk_s1c"] },
    "atk_d26" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1514, 2754], :vec => ["atk_s1a", "atk_s1b", "atk_s1c", "atk_a27", "atk_b27", "atk_c27"] },
    "atk_a02" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 1650], :vec => ["atk_d01", "atk_a03"] },
    "atk_b02" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 1650], :vec => ["atk_d01", "atk_b03"] },
    "atk_c02" => { :q => :atk, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1578, 1650], :vec => ["atk_d01", "atk_c03"] },
    "atk_a03" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 1696], :vec => ["atk_a02", "atk_a04"] },
    "atk_b03" => { :q => :atk, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 1696], :vec => ["atk_b02", "atk_b04"] },
    "atk_c03" => { :q => :atk, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 1696], :vec => ["atk_c02", "atk_c04"] },
    "atk_a04" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 1742], :vec => ["atk_a03", "atk_a05"] },
    "atk_b04" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 1742], :vec => ["atk_b03", "atk_b05"] },
    "atk_c04" => { :q => :atk, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1578, 1742], :vec => ["atk_c03", "atk_c05"] },
    "atk_a05" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 1788], :vec => ["atk_a04", "atk_d06"] },
    "atk_b05" => { :q => :atk, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 1788], :vec => ["atk_b04", "atk_d06"] },
    "atk_c05" => { :q => :atk, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 1788], :vec => ["atk_c04", "atk_d06"] },
    "atk_a09" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 1972], :vec => ["atk_d08", "atk_a10"] },
    "atk_b09" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 1972], :vec => ["atk_d08", "atk_b10"] },
    "atk_c09" => { :q => :atk, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1578, 1972], :vec => ["atk_d08", "atk_c10"] },
    "atk_a10" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2018], :vec => ["atk_a09", "atk_a11"] },
    "atk_b10" => { :q => :atk, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 2018], :vec => ["atk_b09", "atk_b11"] },
    "atk_c10" => { :q => :atk, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 2018], :vec => ["atk_c09", "atk_c11"] },
    "atk_a11" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2064], :vec => ["atk_a10", "atk_d12"] },
    "atk_b11" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 2064], :vec => ["atk_b10", "atk_d12"] },
    "atk_c11" => { :q => :atk, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1578, 2064], :vec => ["atk_c10", "atk_d12"] },
    "atk_a15" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2248], :vec => ["atk_d14", "atk_a16"] },
    "atk_b15" => { :q => :atk, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 2248], :vec => ["atk_d14", "atk_b16"] },
    "atk_c15" => { :q => :atk, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 2248], :vec => ["atk_d14", "atk_c16"] },
    "atk_a16" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2294], :vec => ["atk_a15", "atk_a17"] },
    "atk_b16" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 2294], :vec => ["atk_b15", "atk_b17"] },
    "atk_c16" => { :q => :atk, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1578, 2294], :vec => ["atk_c15", "atk_c17"] },
    "atk_a17" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2340], :vec => ["atk_a16", "atk_d18"] },
    "atk_b17" => { :q => :atk, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 2340], :vec => ["atk_b16", "atk_d18"] },
    "atk_c17" => { :q => :atk, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 2340], :vec => ["atk_c16", "atk_d18"] },
    "atk_a21" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2524], :vec => ["atk_d20", "atk_a22"] },
    "atk_b21" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 2524], :vec => ["atk_d20", "atk_b22"] },
    "atk_c21" => { :q => :atk, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1578, 2524], :vec => ["atk_d20", "atk_c22"] },
    "atk_a22" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2570], :vec => ["atk_a21", "atk_a23"] },
    "atk_b22" => { :q => :atk, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 2570], :vec => ["atk_b21", "atk_b23"] },
    "atk_c22" => { :q => :atk, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 2570], :vec => ["atk_c21", "atk_c23"] },
    "atk_a23" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2616], :vec => ["atk_a22", "atk_d24"] },
    "atk_b23" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 2616], :vec => ["atk_b22", "atk_d24"] },
    "atk_c23" => { :q => :atk, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1578, 2616], :vec => ["atk_c22", "atk_d24"] },
    "atk_a27" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2800], :vec => ["atk_d26", "atk_a28"] },
    "atk_b27" => { :q => :atk, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 2800], :vec => ["atk_d26", "atk_b28"] },
    "atk_c27" => { :q => :atk, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 2800], :vec => ["atk_d26", "atk_c28"] },
    "atk_a28" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2846], :vec => ["atk_a27", "atk_a29"] },
    "atk_b28" => { :q => :atk, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 2846], :vec => ["atk_b27", "atk_b29"] },
    "atk_c28" => { :q => :atk, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1578, 2846], :vec => ["atk_c27", "atk_c29"] },
    "atk_a29" => { :q => :atk, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1450, 2892], :vec => ["atk_a28", "atk_key_a"] },
    "atk_b29" => { :q => :atk, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 2892], :vec => ["atk_b28", "atk_key_b"] },
    "atk_c29" => { :q => :atk, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 2892], :vec => ["atk_c28", "atk_key_c"] },
    "atk_s0a" => { :q => :atk, :tipo => :especial, :efecto => { :atk_pct => 5 }, :grupo => "atk_s0",
                 :pos => [1450, 1880], :vec => ["atk_d06", "atk_d08"] },
    "atk_s0b" => { :q => :atk, :tipo => :especial, :efecto => { :mhp_flat => 30 }, :grupo => "atk_s0",
                 :pos => [1514, 1880], :vec => ["atk_d06", "atk_d08"] },
    "atk_s0c" => { :q => :atk, :tipo => :especial, :efecto => { :cdmg_pct => 6 }, :grupo => "atk_s0",
                 :pos => [1578, 1880], :vec => ["atk_d06", "atk_d08"] },
    "atk_n0a" => { :q => :atk, :tipo => :notable, :efecto => { :talento => :oportunismo_cruel, :rango => 2 }, :grupo => "atk_n0", :nombre => "Oportunismo Cruel",
                 :pos => [1450, 2156], :vec => ["atk_d12", "atk_d14"] },
    "atk_n0b" => { :q => :atk, :tipo => :notable, :efecto => { :talento => :colera_fria, :rango => 2 }, :grupo => "atk_n0", :nombre => "Cólera Fría",
                 :pos => [1514, 2156], :vec => ["atk_d12", "atk_d14"] },
    "atk_n0c" => { :q => :atk, :tipo => :notable, :efecto => { :talento => :impetu_asesino, :rango => 2 }, :grupo => "atk_n0", :nombre => "Ímpetu Asesino",
                 :pos => [1578, 2156], :vec => ["atk_d12", "atk_d14"] },
    "atk_n1a" => { :q => :atk, :tipo => :notable, :efecto => { :talento => :filo_implacable, :rango => 2 }, :grupo => "atk_n1", :nombre => "Filo Implacable",
                 :pos => [1450, 2432], :vec => ["atk_d18", "atk_d20"] },
    "atk_n1b" => { :q => :atk, :tipo => :notable, :efecto => { :talento => :desgarro_mortal, :rango => 2 }, :grupo => "atk_n1", :nombre => "Desgarro Mortal",
                 :pos => [1514, 2432], :vec => ["atk_d18", "atk_d20"] },
    "atk_n1c" => { :q => :atk, :tipo => :notable, :efecto => { :talento => :embate_brutal, :rango => 2 }, :grupo => "atk_n1", :nombre => "Embate Brutal",
                 :pos => [1578, 2432], :vec => ["atk_d18", "atk_d20"] },
    "atk_s1a" => { :q => :atk, :tipo => :especial, :efecto => { :talento => :sed_de_ruina, :rango => 1 }, :grupo => "atk_s1", :nombre => "Sed de Ruina",
                 :pos => [1450, 2708], :vec => ["atk_d24", "atk_d26"] },
    "atk_s1b" => { :q => :atk, :tipo => :especial, :efecto => { :talento => :instinto_asesino, :rango => 1 }, :grupo => "atk_s1", :nombre => "Instinto Asesino",
                 :pos => [1514, 2708], :vec => ["atk_d24", "atk_d26"] },
    "atk_s1c" => { :q => :atk, :tipo => :especial, :efecto => { :talento => :corte_preciso, :rango => 1 }, :grupo => "atk_s1", :nombre => "Corte Preciso",
                 :pos => [1578, 2708], :vec => ["atk_d24", "atk_d26"] },
    "atk_key_a" => { :q => :atk, :tipo => :keystone, :efecto => { :talento => :sentencia_capital, :rango => 1 }, :grupo => "atk_key", :nombre => "★ Sentencia Capital",
                   :pos => [1450, 2938], :vec => ["atk_a29"] },
    "atk_key_b" => { :q => :atk, :tipo => :keystone, :efecto => { :talento => :festin_de_almas, :rango => 2 }, :grupo => "atk_key", :nombre => "Festín de Almas",
                   :pos => [1514, 2938], :vec => ["atk_b29"] },
    "atk_key_c" => { :q => :atk, :tipo => :keystone, :efecto => { :talento => :sed_insaciable, :rango => 2 }, :grupo => "atk_key", :nombre => "Sed Insaciable",
                   :pos => [1578, 2938], :vec => ["atk_c29"] },

    # ---- CUADRANTE MAT (Norte) ----
    "mat_d01" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1514, 1424], :vec => ["centro", "mat_a02", "mat_b02", "mat_c02"] },
    "mat_d06" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 1194], :vec => ["mat_a05", "mat_b05", "mat_c05", "mat_s0a", "mat_s0b", "mat_s0c", "puente_def_mat_2", "puente_mat_mdf_1"] },
    "mat_d08" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1514, 1102], :vec => ["mat_s0a", "mat_s0b", "mat_s0c", "mat_a09", "mat_b09", "mat_c09"] },
    "mat_d12" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 918], :vec => ["mat_a11", "mat_b11", "mat_c11", "mat_n0a", "mat_n0b", "mat_n0c"] },
    "mat_d14" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1514, 826], :vec => ["mat_n0a", "mat_n0b", "mat_n0c", "mat_a15", "mat_b15", "mat_c15", "puente_def_mat_4", "puente_mat_mdf_3"] },
    "mat_d18" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 642], :vec => ["mat_a17", "mat_b17", "mat_c17", "mat_n1a", "mat_n1b", "mat_n1c"] },
    "mat_d20" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1514, 550], :vec => ["mat_n1a", "mat_n1b", "mat_n1c", "mat_a21", "mat_b21", "mat_c21"] },
    "mat_d24" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 366], :vec => ["mat_a23", "mat_b23", "mat_c23", "mat_s1a", "mat_s1b", "mat_s1c"] },
    "mat_d26" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1514, 274], :vec => ["mat_s1a", "mat_s1b", "mat_s1c", "mat_a27", "mat_b27", "mat_c27"] },
    "mat_a02" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 1378], :vec => ["mat_d01", "mat_a03"] },
    "mat_b02" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 1378], :vec => ["mat_d01", "mat_b03"] },
    "mat_c02" => { :q => :mat, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1578, 1378], :vec => ["mat_d01", "mat_c03"] },
    "mat_a03" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 1332], :vec => ["mat_a02", "mat_a04"] },
    "mat_b03" => { :q => :mat, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 1332], :vec => ["mat_b02", "mat_b04"] },
    "mat_c03" => { :q => :mat, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 1332], :vec => ["mat_c02", "mat_c04"] },
    "mat_a04" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 1286], :vec => ["mat_a03", "mat_a05"] },
    "mat_b04" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 1286], :vec => ["mat_b03", "mat_b05"] },
    "mat_c04" => { :q => :mat, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1578, 1286], :vec => ["mat_c03", "mat_c05"] },
    "mat_a05" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 1240], :vec => ["mat_a04", "mat_d06"] },
    "mat_b05" => { :q => :mat, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 1240], :vec => ["mat_b04", "mat_d06"] },
    "mat_c05" => { :q => :mat, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 1240], :vec => ["mat_c04", "mat_d06"] },
    "mat_a09" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 1056], :vec => ["mat_d08", "mat_a10"] },
    "mat_b09" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 1056], :vec => ["mat_d08", "mat_b10"] },
    "mat_c09" => { :q => :mat, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1578, 1056], :vec => ["mat_d08", "mat_c10"] },
    "mat_a10" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 1010], :vec => ["mat_a09", "mat_a11"] },
    "mat_b10" => { :q => :mat, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 1010], :vec => ["mat_b09", "mat_b11"] },
    "mat_c10" => { :q => :mat, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 1010], :vec => ["mat_c09", "mat_c11"] },
    "mat_a11" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 964], :vec => ["mat_a10", "mat_d12"] },
    "mat_b11" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 964], :vec => ["mat_b10", "mat_d12"] },
    "mat_c11" => { :q => :mat, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1578, 964], :vec => ["mat_c10", "mat_d12"] },
    "mat_a15" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 780], :vec => ["mat_d14", "mat_a16"] },
    "mat_b15" => { :q => :mat, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 780], :vec => ["mat_d14", "mat_b16"] },
    "mat_c15" => { :q => :mat, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 780], :vec => ["mat_d14", "mat_c16"] },
    "mat_a16" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 734], :vec => ["mat_a15", "mat_a17"] },
    "mat_b16" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 734], :vec => ["mat_b15", "mat_b17"] },
    "mat_c16" => { :q => :mat, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1578, 734], :vec => ["mat_c15", "mat_c17"] },
    "mat_a17" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 688], :vec => ["mat_a16", "mat_d18"] },
    "mat_b17" => { :q => :mat, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 688], :vec => ["mat_b16", "mat_d18"] },
    "mat_c17" => { :q => :mat, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 688], :vec => ["mat_c16", "mat_d18"] },
    "mat_a21" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 504], :vec => ["mat_d20", "mat_a22"] },
    "mat_b21" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 504], :vec => ["mat_d20", "mat_b22"] },
    "mat_c21" => { :q => :mat, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1578, 504], :vec => ["mat_d20", "mat_c22"] },
    "mat_a22" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 458], :vec => ["mat_a21", "mat_a23"] },
    "mat_b22" => { :q => :mat, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 458], :vec => ["mat_b21", "mat_b23"] },
    "mat_c22" => { :q => :mat, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 458], :vec => ["mat_c21", "mat_c23"] },
    "mat_a23" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 412], :vec => ["mat_a22", "mat_d24"] },
    "mat_b23" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 412], :vec => ["mat_b22", "mat_d24"] },
    "mat_c23" => { :q => :mat, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1578, 412], :vec => ["mat_c22", "mat_d24"] },
    "mat_a27" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 228], :vec => ["mat_d26", "mat_a28"] },
    "mat_b27" => { :q => :mat, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 228], :vec => ["mat_d26", "mat_b28"] },
    "mat_c27" => { :q => :mat, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 228], :vec => ["mat_d26", "mat_c28"] },
    "mat_a28" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 182], :vec => ["mat_a27", "mat_a29"] },
    "mat_b28" => { :q => :mat, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1514, 182], :vec => ["mat_b27", "mat_b29"] },
    "mat_c28" => { :q => :mat, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1578, 182], :vec => ["mat_c27", "mat_c29"] },
    "mat_a29" => { :q => :mat, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1450, 136], :vec => ["mat_a28", "mat_key_a"] },
    "mat_b29" => { :q => :mat, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1514, 136], :vec => ["mat_b28", "mat_key_b"] },
    "mat_c29" => { :q => :mat, :tipo => :menor, :efecto => { :cdmg_pct => 3 },
                 :pos => [1578, 136], :vec => ["mat_c28", "mat_key_c"] },
    "mat_s0a" => { :q => :mat, :tipo => :especial, :efecto => { :mat_pct => 5 }, :grupo => "mat_s0",
                 :pos => [1450, 1148], :vec => ["mat_d06", "mat_d08"] },
    "mat_s0b" => { :q => :mat, :tipo => :especial, :efecto => { :mhp_flat => 30 }, :grupo => "mat_s0",
                 :pos => [1514, 1148], :vec => ["mat_d06", "mat_d08"] },
    "mat_s0c" => { :q => :mat, :tipo => :especial, :efecto => { :cdmg_pct => 6 }, :grupo => "mat_s0",
                 :pos => [1578, 1148], :vec => ["mat_d06", "mat_d08"] },
    "mat_n0a" => { :q => :mat, :tipo => :notable, :efecto => { :talento => :sifon_voluntad, :rango => 2 }, :grupo => "mat_n0", :nombre => "Sifón de Voluntad",
                 :pos => [1450, 872], :vec => ["mat_d12", "mat_d14"] },
    "mat_n0b" => { :q => :mat, :tipo => :notable, :efecto => { :talento => :tormento_lento, :rango => 2 }, :grupo => "mat_n0", :nombre => "Tormento Lento",
                 :pos => [1514, 872], :vec => ["mat_d12", "mat_d14"] },
    "mat_n0c" => { :q => :mat, :tipo => :notable, :efecto => { :talento => :sintonia_climatica, :rango => 2 }, :grupo => "mat_n0", :nombre => "Sintonía Climática",
                 :pos => [1578, 872], :vec => ["mat_d12", "mat_d14"] },
    "mat_n1a" => { :q => :mat, :tipo => :notable, :efecto => { :talento => :despertar_acelerado, :rango => 2 }, :grupo => "mat_n1", :nombre => "Despertar Acelerado",
                 :pos => [1450, 596], :vec => ["mat_d18", "mat_d20"] },
    "mat_n1b" => { :q => :mat, :tipo => :notable, :efecto => { :talento => :castigo_hereje, :rango => 2 }, :grupo => "mat_n1", :nombre => "Castigo Hereje",
                 :pos => [1514, 596], :vec => ["mat_d18", "mat_d20"] },
    "mat_n1c" => { :q => :mat, :tipo => :notable, :efecto => { :talento => :sello_corrupto, :rango => 2 }, :grupo => "mat_n1", :nombre => "Sello Corrupto",
                 :pos => [1578, 596], :vec => ["mat_d18", "mat_d20"] },
    "mat_s1a" => { :q => :mat, :tipo => :especial, :efecto => { :talento => :canalizacion_rapida, :rango => 1 }, :grupo => "mat_s1", :nombre => "Canalización Rápida",
                 :pos => [1450, 320], :vec => ["mat_d24", "mat_d26"] },
    "mat_s1b" => { :q => :mat, :tipo => :especial, :efecto => { :talento => :miasma_persistente, :rango => 1 }, :grupo => "mat_s1", :nombre => "Miasma Persistente",
                 :pos => [1514, 320], :vec => ["mat_d24", "mat_d26"] },
    "mat_s1c" => { :q => :mat, :tipo => :especial, :efecto => { :talento => :toque_profano, :rango => 1 }, :grupo => "mat_s1", :nombre => "Toque Profano",
                 :pos => [1578, 320], :vec => ["mat_d24", "mat_d26"] },
    "mat_key_a" => { :q => :mat, :tipo => :keystone, :efecto => { :talento => :herejia_trascendente, :rango => 1 }, :grupo => "mat_key", :nombre => "★ Herejía Trascendente",
                   :pos => [1450, 90], :vec => ["mat_a29"] },
    "mat_key_b" => { :q => :mat, :tipo => :keystone, :efecto => { :talento => :vacio_abismal, :rango => 2 }, :grupo => "mat_key", :nombre => "Vacío Abismal",
                   :pos => [1514, 90], :vec => ["mat_b29"] },
    "mat_key_c" => { :q => :mat, :tipo => :keystone, :efecto => { :talento => :ecos_del_despertar, :rango => 2 }, :grupo => "mat_key", :nombre => "Ecos del Despertar",
                   :pos => [1578, 90], :vec => ["mat_c29"] },

    # ---- CUADRANTE DEF (Este) ----
    "def_d01" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1604, 1514], :vec => ["centro", "def_a02", "def_b02", "def_c02"] },
    "def_d06" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1834, 1514], :vec => ["def_a05", "def_b05", "def_c05", "def_s0a", "def_s0b", "def_s0c", "puente_atk_def_2", "puente_def_mat_1"] },
    "def_d08" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1926, 1514], :vec => ["def_s0a", "def_s0b", "def_s0c", "def_a09", "def_b09", "def_c09"] },
    "def_d12" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2110, 1514], :vec => ["def_a11", "def_b11", "def_c11", "def_n0a", "def_n0b", "def_n0c"] },
    "def_d14" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2202, 1514], :vec => ["def_n0a", "def_n0b", "def_n0c", "def_a15", "def_b15", "def_c15", "puente_atk_def_4", "puente_def_mat_3"] },
    "def_d18" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2386, 1514], :vec => ["def_a17", "def_b17", "def_c17", "def_n1a", "def_n1b", "def_n1c"] },
    "def_d20" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2478, 1514], :vec => ["def_n1a", "def_n1b", "def_n1c", "def_a21", "def_b21", "def_c21"] },
    "def_d24" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2662, 1514], :vec => ["def_a23", "def_b23", "def_c23", "def_s1a", "def_s1b", "def_s1c"] },
    "def_d26" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2754, 1514], :vec => ["def_s1a", "def_s1b", "def_s1c", "def_a27", "def_b27", "def_c27"] },
    "def_a02" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1650, 1450], :vec => ["def_d01", "def_a03"] },
    "def_b02" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1650, 1514], :vec => ["def_d01", "def_b03"] },
    "def_c02" => { :q => :def, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1650, 1578], :vec => ["def_d01", "def_c03"] },
    "def_a03" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1696, 1450], :vec => ["def_a02", "def_a04"] },
    "def_b03" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1696, 1514], :vec => ["def_b02", "def_b04"] },
    "def_c03" => { :q => :def, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1696, 1578], :vec => ["def_c02", "def_c04"] },
    "def_a04" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1742, 1450], :vec => ["def_a03", "def_a05"] },
    "def_b04" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1742, 1514], :vec => ["def_b03", "def_b05"] },
    "def_c04" => { :q => :def, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1742, 1578], :vec => ["def_c03", "def_c05"] },
    "def_a05" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1788, 1450], :vec => ["def_a04", "def_d06"] },
    "def_b05" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1788, 1514], :vec => ["def_b04", "def_d06"] },
    "def_c05" => { :q => :def, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1788, 1578], :vec => ["def_c04", "def_d06"] },
    "def_a09" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [1972, 1450], :vec => ["def_d08", "def_a10"] },
    "def_b09" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1972, 1514], :vec => ["def_d08", "def_b10"] },
    "def_c09" => { :q => :def, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1972, 1578], :vec => ["def_d08", "def_c10"] },
    "def_a10" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [2018, 1450], :vec => ["def_a09", "def_a11"] },
    "def_b10" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [2018, 1514], :vec => ["def_b09", "def_b11"] },
    "def_c10" => { :q => :def, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [2018, 1578], :vec => ["def_c09", "def_c11"] },
    "def_a11" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2064, 1450], :vec => ["def_a10", "def_d12"] },
    "def_b11" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2064, 1514], :vec => ["def_b10", "def_d12"] },
    "def_c11" => { :q => :def, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [2064, 1578], :vec => ["def_c10", "def_d12"] },
    "def_a15" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2248, 1450], :vec => ["def_d14", "def_a16"] },
    "def_b15" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [2248, 1514], :vec => ["def_d14", "def_b16"] },
    "def_c15" => { :q => :def, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [2248, 1578], :vec => ["def_d14", "def_c16"] },
    "def_a16" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2294, 1450], :vec => ["def_a15", "def_a17"] },
    "def_b16" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2294, 1514], :vec => ["def_b15", "def_b17"] },
    "def_c16" => { :q => :def, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [2294, 1578], :vec => ["def_c15", "def_c17"] },
    "def_a17" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2340, 1450], :vec => ["def_a16", "def_d18"] },
    "def_b17" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [2340, 1514], :vec => ["def_b16", "def_d18"] },
    "def_c17" => { :q => :def, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [2340, 1578], :vec => ["def_c16", "def_d18"] },
    "def_a21" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2524, 1450], :vec => ["def_d20", "def_a22"] },
    "def_b21" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2524, 1514], :vec => ["def_d20", "def_b22"] },
    "def_c21" => { :q => :def, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [2524, 1578], :vec => ["def_d20", "def_c22"] },
    "def_a22" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [2570, 1450], :vec => ["def_a21", "def_a23"] },
    "def_b22" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [2570, 1514], :vec => ["def_b21", "def_b23"] },
    "def_c22" => { :q => :def, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [2570, 1578], :vec => ["def_c21", "def_c23"] },
    "def_a23" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2616, 1450], :vec => ["def_a22", "def_d24"] },
    "def_b23" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2616, 1514], :vec => ["def_b22", "def_d24"] },
    "def_c23" => { :q => :def, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [2616, 1578], :vec => ["def_c22", "def_d24"] },
    "def_a27" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2800, 1450], :vec => ["def_d26", "def_a28"] },
    "def_b27" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [2800, 1514], :vec => ["def_d26", "def_b28"] },
    "def_c27" => { :q => :def, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [2800, 1578], :vec => ["def_d26", "def_c28"] },
    "def_a28" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2846, 1450], :vec => ["def_a27", "def_a29"] },
    "def_b28" => { :q => :def, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [2846, 1514], :vec => ["def_b27", "def_b29"] },
    "def_c28" => { :q => :def, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [2846, 1578], :vec => ["def_c27", "def_c29"] },
    "def_a29" => { :q => :def, :tipo => :menor, :efecto => { :def_pct => 2.5 },
                 :pos => [2892, 1450], :vec => ["def_a28", "def_key_a"] },
    "def_b29" => { :q => :def, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [2892, 1514], :vec => ["def_b28", "def_key_b"] },
    "def_c29" => { :q => :def, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [2892, 1578], :vec => ["def_c28", "def_key_c"] },
    "def_s0a" => { :q => :def, :tipo => :especial, :efecto => { :def_pct => 5 }, :grupo => "def_s0",
                 :pos => [1880, 1450], :vec => ["def_d06", "def_d08"] },
    "def_s0b" => { :q => :def, :tipo => :especial, :efecto => { :mhp_flat => 40 }, :grupo => "def_s0",
                 :pos => [1880, 1514], :vec => ["def_d06", "def_d08"] },
    "def_s0c" => { :q => :def, :tipo => :especial, :efecto => { :agi_flat => 4 }, :grupo => "def_s0",
                 :pos => [1880, 1578], :vec => ["def_d06", "def_d08"] },
    "def_n0a" => { :q => :def, :tipo => :notable, :efecto => { :talento => :espinas_penitencia, :rango => 2 }, :grupo => "def_n0", :nombre => "Espinas de Penitencia",
                 :pos => [2156, 1450], :vec => ["def_d12", "def_d14"] },
    "def_n0b" => { :q => :def, :tipo => :notable, :efecto => { :talento => :remanente_vital, :rango => 2 }, :grupo => "def_n0", :nombre => "Remanente Vital",
                 :pos => [2156, 1514], :vec => ["def_d12", "def_d14"] },
    "def_n0c" => { :q => :def, :tipo => :notable, :efecto => { :talento => :espinas_penitencia, :rango => 2 }, :grupo => "def_n0", :nombre => "Espinas de Penitencia", :relleno => true,
                 :pos => [2156, 1578], :vec => ["def_d12", "def_d14"] },
    "def_n1a" => { :q => :def, :tipo => :notable, :efecto => { :talento => :purificacion_celeste, :rango => 2 }, :grupo => "def_n1", :nombre => "Purificación Celeste",
                 :pos => [2432, 1450], :vec => ["def_d18", "def_d20"] },
    "def_n1b" => { :q => :def, :tipo => :notable, :efecto => { :talento => :purificacion_celeste, :rango => 2 }, :grupo => "def_n1", :nombre => "Purificación Celeste", :relleno => true,
                 :pos => [2432, 1514], :vec => ["def_d18", "def_d20"] },
    "def_n1c" => { :q => :def, :tipo => :notable, :efecto => { :talento => :purificacion_celeste, :rango => 2 }, :grupo => "def_n1", :nombre => "Purificación Celeste", :relleno => true,
                 :pos => [2432, 1578], :vec => ["def_d18", "def_d20"] },
    "def_s1a" => { :q => :def, :tipo => :especial, :efecto => { :talento => :baluarte_runico, :rango => 1 }, :grupo => "def_s1", :nombre => "Baluarte Rúnico",
                 :pos => [2708, 1450], :vec => ["def_d24", "def_d26"] },
    "def_s1b" => { :q => :def, :tipo => :especial, :efecto => { :talento => :piel_ceniza, :rango => 1 }, :grupo => "def_s1", :nombre => "Piel de Ceniza",
                 :pos => [2708, 1514], :vec => ["def_d24", "def_d26"] },
    "def_s1c" => { :q => :def, :tipo => :especial, :efecto => { :talento => :vinculo_relevo, :rango => 1 }, :grupo => "def_s1", :nombre => "Vínculo de Relevo",
                 :pos => [2708, 1578], :vec => ["def_d24", "def_d26"] },
    "def_key_a" => { :q => :def, :tipo => :keystone, :efecto => { :talento => :custodia_eterna, :rango => 2 }, :grupo => "def_key", :nombre => "Custodia Eterna",
                   :pos => [2938, 1450], :vec => ["def_a29"] },
    "def_key_b" => { :q => :def, :tipo => :keystone, :efecto => { :talento => :fortaleza_ferrea, :rango => 2 }, :grupo => "def_key", :nombre => "Fortaleza Férrea",
                   :pos => [2938, 1514], :vec => ["def_b29"] },
    "def_key_c" => { :q => :def, :tipo => :keystone, :efecto => { :talento => :armadura_martirio, :rango => 2 }, :grupo => "def_key", :nombre => "Armadura de Martirio",
                   :pos => [2938, 1578], :vec => ["def_c29"] },

    # ---- CUADRANTE MDF (Oeste) ----
    "mdf_d01" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1424, 1514], :vec => ["centro", "mdf_a02", "mdf_b02", "mdf_c02"] },
    "mdf_d06" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1194, 1514], :vec => ["mdf_a05", "mdf_b05", "mdf_c05", "mdf_s0a", "mdf_s0b", "mdf_s0c", "puente_mat_mdf_2", "puente_mdf_atk_1"] },
    "mdf_d08" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1102, 1514], :vec => ["mdf_s0a", "mdf_s0b", "mdf_s0c", "mdf_a09", "mdf_b09", "mdf_c09"] },
    "mdf_d12" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [918, 1514], :vec => ["mdf_a11", "mdf_b11", "mdf_c11", "mdf_n0a", "mdf_n0b", "mdf_n0c"] },
    "mdf_d14" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [826, 1514], :vec => ["mdf_n0a", "mdf_n0b", "mdf_n0c", "mdf_a15", "mdf_b15", "mdf_c15", "puente_mat_mdf_4", "puente_mdf_atk_3"] },
    "mdf_d18" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [642, 1514], :vec => ["mdf_a17", "mdf_b17", "mdf_c17", "mdf_n1a", "mdf_n1b", "mdf_n1c"] },
    "mdf_d20" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [550, 1514], :vec => ["mdf_n1a", "mdf_n1b", "mdf_n1c", "mdf_a21", "mdf_b21", "mdf_c21"] },
    "mdf_d24" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [366, 1514], :vec => ["mdf_a23", "mdf_b23", "mdf_c23", "mdf_s1a", "mdf_s1b", "mdf_s1c"] },
    "mdf_d26" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [274, 1514], :vec => ["mdf_s1a", "mdf_s1b", "mdf_s1c", "mdf_a27", "mdf_b27", "mdf_c27"] },
    "mdf_a02" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1378, 1450], :vec => ["mdf_d01", "mdf_a03"] },
    "mdf_b02" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1378, 1514], :vec => ["mdf_d01", "mdf_b03"] },
    "mdf_c02" => { :q => :mdf, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1378, 1578], :vec => ["mdf_d01", "mdf_c03"] },
    "mdf_a03" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1332, 1450], :vec => ["mdf_a02", "mdf_a04"] },
    "mdf_b03" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1332, 1514], :vec => ["mdf_b02", "mdf_b04"] },
    "mdf_c03" => { :q => :mdf, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1332, 1578], :vec => ["mdf_c02", "mdf_c04"] },
    "mdf_a04" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1286, 1450], :vec => ["mdf_a03", "mdf_a05"] },
    "mdf_b04" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1286, 1514], :vec => ["mdf_b03", "mdf_b05"] },
    "mdf_c04" => { :q => :mdf, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1286, 1578], :vec => ["mdf_c03", "mdf_c05"] },
    "mdf_a05" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1240, 1450], :vec => ["mdf_a04", "mdf_d06"] },
    "mdf_b05" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1240, 1514], :vec => ["mdf_b04", "mdf_d06"] },
    "mdf_c05" => { :q => :mdf, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1240, 1578], :vec => ["mdf_c04", "mdf_d06"] },
    "mdf_a09" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [1056, 1450], :vec => ["mdf_d08", "mdf_a10"] },
    "mdf_b09" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [1056, 1514], :vec => ["mdf_d08", "mdf_b10"] },
    "mdf_c09" => { :q => :mdf, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [1056, 1578], :vec => ["mdf_d08", "mdf_c10"] },
    "mdf_a10" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1010, 1450], :vec => ["mdf_a09", "mdf_a11"] },
    "mdf_b10" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [1010, 1514], :vec => ["mdf_b09", "mdf_b11"] },
    "mdf_c10" => { :q => :mdf, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [1010, 1578], :vec => ["mdf_c09", "mdf_c11"] },
    "mdf_a11" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [964, 1450], :vec => ["mdf_a10", "mdf_d12"] },
    "mdf_b11" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [964, 1514], :vec => ["mdf_b10", "mdf_d12"] },
    "mdf_c11" => { :q => :mdf, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [964, 1578], :vec => ["mdf_c10", "mdf_d12"] },
    "mdf_a15" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [780, 1450], :vec => ["mdf_d14", "mdf_a16"] },
    "mdf_b15" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [780, 1514], :vec => ["mdf_d14", "mdf_b16"] },
    "mdf_c15" => { :q => :mdf, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [780, 1578], :vec => ["mdf_d14", "mdf_c16"] },
    "mdf_a16" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [734, 1450], :vec => ["mdf_a15", "mdf_a17"] },
    "mdf_b16" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [734, 1514], :vec => ["mdf_b15", "mdf_b17"] },
    "mdf_c16" => { :q => :mdf, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [734, 1578], :vec => ["mdf_c15", "mdf_c17"] },
    "mdf_a17" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [688, 1450], :vec => ["mdf_a16", "mdf_d18"] },
    "mdf_b17" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [688, 1514], :vec => ["mdf_b16", "mdf_d18"] },
    "mdf_c17" => { :q => :mdf, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [688, 1578], :vec => ["mdf_c16", "mdf_d18"] },
    "mdf_a21" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [504, 1450], :vec => ["mdf_d20", "mdf_a22"] },
    "mdf_b21" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [504, 1514], :vec => ["mdf_d20", "mdf_b22"] },
    "mdf_c21" => { :q => :mdf, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [504, 1578], :vec => ["mdf_d20", "mdf_c22"] },
    "mdf_a22" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [458, 1450], :vec => ["mdf_a21", "mdf_a23"] },
    "mdf_b22" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [458, 1514], :vec => ["mdf_b21", "mdf_b23"] },
    "mdf_c22" => { :q => :mdf, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [458, 1578], :vec => ["mdf_c21", "mdf_c23"] },
    "mdf_a23" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [412, 1450], :vec => ["mdf_a22", "mdf_d24"] },
    "mdf_b23" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [412, 1514], :vec => ["mdf_b22", "mdf_d24"] },
    "mdf_c23" => { :q => :mdf, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [412, 1578], :vec => ["mdf_c22", "mdf_d24"] },
    "mdf_a27" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [228, 1450], :vec => ["mdf_d26", "mdf_a28"] },
    "mdf_b27" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [228, 1514], :vec => ["mdf_d26", "mdf_b28"] },
    "mdf_c27" => { :q => :mdf, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [228, 1578], :vec => ["mdf_d26", "mdf_c28"] },
    "mdf_a28" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [182, 1450], :vec => ["mdf_a27", "mdf_a29"] },
    "mdf_b28" => { :q => :mdf, :tipo => :menor, :efecto => { :mhp_flat => 15 },
                 :pos => [182, 1514], :vec => ["mdf_b27", "mdf_b29"] },
    "mdf_c28" => { :q => :mdf, :tipo => :menor, :efecto => { :atk_pct => 2 },
                 :pos => [182, 1578], :vec => ["mdf_c27", "mdf_c29"] },
    "mdf_a29" => { :q => :mdf, :tipo => :menor, :efecto => { :mdf_pct => 2.5 },
                 :pos => [136, 1450], :vec => ["mdf_a28", "mdf_key_a"] },
    "mdf_b29" => { :q => :mdf, :tipo => :menor, :efecto => { :agi_flat => 2 },
                 :pos => [136, 1514], :vec => ["mdf_b28", "mdf_key_b"] },
    "mdf_c29" => { :q => :mdf, :tipo => :menor, :efecto => { :mat_pct => 2 },
                 :pos => [136, 1578], :vec => ["mdf_c28", "mdf_key_c"] },
    "mdf_s0a" => { :q => :mdf, :tipo => :especial, :efecto => { :mdf_pct => 5 }, :grupo => "mdf_s0",
                 :pos => [1148, 1450], :vec => ["mdf_d06", "mdf_d08"] },
    "mdf_s0b" => { :q => :mdf, :tipo => :especial, :efecto => { :mhp_flat => 40 }, :grupo => "mdf_s0",
                 :pos => [1148, 1514], :vec => ["mdf_d06", "mdf_d08"] },
    "mdf_s0c" => { :q => :mdf, :tipo => :especial, :efecto => { :agi_flat => 4 }, :grupo => "mdf_s0",
                 :pos => [1148, 1578], :vec => ["mdf_d06", "mdf_d08"] },
    "mdf_n0a" => { :q => :mdf, :tipo => :notable, :efecto => { :talento => :transfusion_relevo, :rango => 2 }, :grupo => "mdf_n0", :nombre => "Transfusión de Relevo",
                 :pos => [872, 1450], :vec => ["mdf_d12", "mdf_d14"] },
    "mdf_n0b" => { :q => :mdf, :tipo => :notable, :efecto => { :talento => :transfusion_relevo, :rango => 2 }, :grupo => "mdf_n0", :nombre => "Transfusión de Relevo", :relleno => true,
                 :pos => [872, 1514], :vec => ["mdf_d12", "mdf_d14"] },
    "mdf_n0c" => { :q => :mdf, :tipo => :notable, :efecto => { :talento => :transfusion_relevo, :rango => 2 }, :grupo => "mdf_n0", :nombre => "Transfusión de Relevo", :relleno => true,
                 :pos => [872, 1578], :vec => ["mdf_d12", "mdf_d14"] },
    "mdf_n1a" => { :q => :mdf, :tipo => :notable, :efecto => { :talento => :remanente_vital, :rango => 2 }, :grupo => "mdf_n1", :nombre => "Remanente Vital", :relleno => true,
                 :pos => [596, 1450], :vec => ["mdf_d18", "mdf_d20"] },
    "mdf_n1b" => { :q => :mdf, :tipo => :notable, :efecto => { :talento => :remanente_vital, :rango => 2 }, :grupo => "mdf_n1", :nombre => "Remanente Vital", :relleno => true,
                 :pos => [596, 1514], :vec => ["mdf_d18", "mdf_d20"] },
    "mdf_n1c" => { :q => :mdf, :tipo => :notable, :efecto => { :talento => :remanente_vital, :rango => 2 }, :grupo => "mdf_n1", :nombre => "Remanente Vital", :relleno => true,
                 :pos => [596, 1578], :vec => ["mdf_d18", "mdf_d20"] },
    "mdf_s1a" => { :q => :mdf, :tipo => :especial, :efecto => { :talento => :barrera_espiritual, :rango => 1 }, :grupo => "mdf_s1", :nombre => "Barrera Espiritual",
                 :pos => [320, 1450], :vec => ["mdf_d24", "mdf_d26"] },
    "mdf_s1b" => { :q => :mdf, :tipo => :especial, :efecto => { :talento => :filo_sangriento, :rango => 1 }, :grupo => "mdf_s1", :nombre => "Filo Sangriento",
                 :pos => [320, 1514], :vec => ["mdf_d24", "mdf_d26"] },
    "mdf_s1c" => { :q => :mdf, :tipo => :especial, :efecto => { :talento => :barrera_espiritual, :rango => 1 }, :grupo => "mdf_s1", :nombre => "Barrera Espiritual", :relleno => true,
                 :pos => [320, 1578], :vec => ["mdf_d24", "mdf_d26"] },
    "mdf_key_a" => { :q => :mdf, :tipo => :keystone, :efecto => { :talento => :alma_inquebrantable, :rango => 1 }, :grupo => "mdf_key", :nombre => "★ Alma Inquebrantable",
                   :pos => [90, 1450], :vec => ["mdf_a29"] },
    "mdf_key_b" => { :q => :mdf, :tipo => :keystone, :efecto => { :talento => :aura_sagrada, :rango => 2 }, :grupo => "mdf_key", :nombre => "Aura Sagrada",
                   :pos => [90, 1514], :vec => ["mdf_b29"] },
    "mdf_key_c" => { :q => :mdf, :tipo => :keystone, :efecto => { :talento => :sangre_obstinada, :rango => 2 }, :grupo => "mdf_key", :nombre => "Sangre Obstinada",
                   :pos => [90, 1578], :vec => ["mdf_c29"] },

    # ---- PUENTES entre cuadrantes vecinos (salen de los nodos únicos 6 y 14) ----
    "puente_atk_def_1" => { :q => nil, :tipo => :puente, :efecto => { :atk_pct => 2 },
                          :pos => [1610, 1834], :vec => ["atk_d06", "puente_atk_def_2"] },
    "puente_atk_def_2" => { :q => nil, :tipo => :puente, :efecto => { :def_pct => 2.5 },
                          :pos => [1834, 1610], :vec => ["puente_atk_def_1", "def_d06"] },
    "puente_atk_def_3" => { :q => nil, :tipo => :puente, :efecto => { :mhp_flat => 15 },
                          :pos => [1610, 2202], :vec => ["atk_d14", "puente_atk_def_4"] },
    "puente_atk_def_4" => { :q => nil, :tipo => :puente, :efecto => { :agi_flat => 2 },
                          :pos => [2202, 1610], :vec => ["puente_atk_def_3", "def_d14"] },
    "puente_def_mat_1" => { :q => nil, :tipo => :puente, :efecto => { :def_pct => 2.5 },
                          :pos => [1834, 1418], :vec => ["def_d06", "puente_def_mat_2"] },
    "puente_def_mat_2" => { :q => nil, :tipo => :puente, :efecto => { :mat_pct => 2 },
                          :pos => [1610, 1194], :vec => ["puente_def_mat_1", "mat_d06"] },
    "puente_def_mat_3" => { :q => nil, :tipo => :puente, :efecto => { :mhp_flat => 15 },
                          :pos => [2202, 1418], :vec => ["def_d14", "puente_def_mat_4"] },
    "puente_def_mat_4" => { :q => nil, :tipo => :puente, :efecto => { :agi_flat => 2 },
                          :pos => [1610, 826], :vec => ["puente_def_mat_3", "mat_d14"] },
    "puente_mat_mdf_1" => { :q => nil, :tipo => :puente, :efecto => { :mat_pct => 2 },
                          :pos => [1418, 1194], :vec => ["mat_d06", "puente_mat_mdf_2"] },
    "puente_mat_mdf_2" => { :q => nil, :tipo => :puente, :efecto => { :mdf_pct => 2.5 },
                          :pos => [1194, 1418], :vec => ["puente_mat_mdf_1", "mdf_d06"] },
    "puente_mat_mdf_3" => { :q => nil, :tipo => :puente, :efecto => { :mhp_flat => 15 },
                          :pos => [1418, 826], :vec => ["mat_d14", "puente_mat_mdf_4"] },
    "puente_mat_mdf_4" => { :q => nil, :tipo => :puente, :efecto => { :agi_flat => 2 },
                          :pos => [826, 1418], :vec => ["puente_mat_mdf_3", "mdf_d14"] },
    "puente_mdf_atk_1" => { :q => nil, :tipo => :puente, :efecto => { :mdf_pct => 2.5 },
                          :pos => [1194, 1610], :vec => ["mdf_d06", "puente_mdf_atk_2"] },
    "puente_mdf_atk_2" => { :q => nil, :tipo => :puente, :efecto => { :atk_pct => 2 },
                          :pos => [1418, 1834], :vec => ["puente_mdf_atk_1", "atk_d06"] },
    "puente_mdf_atk_3" => { :q => nil, :tipo => :puente, :efecto => { :mhp_flat => 15 },
                          :pos => [826, 1610], :vec => ["mdf_d14", "puente_mdf_atk_4"] },
    "puente_mdf_atk_4" => { :q => nil, :tipo => :puente, :efecto => { :agi_flat => 2 },
                          :pos => [1418, 2202], :vec => ["puente_mdf_atk_3", "atk_d14"] },
  }

  #----------------------------------------------------------------------------
  # CONSULTAS
  #----------------------------------------------------------------------------
  def self.nodo(id)
    NODOS[id]
  end

  def self.tipo_de(id)
    n = NODOS[id]
    n ? n[:tipo] : nil
  end

  # Vecinos de un nodo (el centro conoce el primer nodo de cada cuadrante).
  def self.vecinos_de(id)
    return CUADRANTES.map { |q| "#{q}_d01" } if id == CENTRO
    n = NODOS[id]
    n ? n[:vec] : []
  end

  # Posición de un nodo en el plano ([x, y]); el centro está en CENTRO_POS.
  def self.pos_de(id)
    return CENTRO_POS if id == CENTRO
    n = NODOS[id]
    n ? n[:pos] : nil
  end

  def self.nodos_de(cuadrante)
    NODOS.keys.select { |k| NODOS[k][:q] == cuadrante }
  end

  # Compuertas: { "atk_s0" => ["atk_s0a", "atk_s0b", "atk_s0c"], ... }
  def self.grupos
    g = {}
    NODOS.each do |id, n|
      next unless n[:grupo]
      (g[n[:grupo]] ||= []) << id
    end
    g
  end

  def self.numero(v)
    v == v.to_i ? v.to_i.to_s : v.to_s
  end

  # Texto del efecto de un nodo ("+2% ATQ", "Talento: ...").
  def self.descripcion_efecto(ef)
    if ef[:talento]
      "Talento #{ef[:talento]} (rango #{ef[:rango]})"
    else
      ef.map do |k, v|
        pct = k.to_s.end_with?("_pct") ? "%" : ""
        "+#{numero(v)}#{pct} #{NOMBRE_STAT[k]}"
      end.join(", ")
    end
  end

  def self.nombre_de(id)
    n = NODOS[id]
    return id.to_s unless n
    n[:nombre] || descripcion_efecto(n[:efecto])
  end

  #----------------------------------------------------------------------------
  # VALIDADOR
  #----------------------------------------------------------------------------
  # Distancia (puntos) más corta desde el centro a cada nodo.
  def self.distancias
    dist = { CENTRO => 0 }
    cola = [CENTRO]
    until cola.empty?
      id = cola.shift
      vecinos_de(id).each do |v|
        next if dist.has_key?(v)
        dist[v] = dist[id] + 1
        cola << v
      end
    end
    dist
  end

  # Composición (menores, especiales, notables, keystone, puentes) de las rutas
  # más cortas a cada nodo: [mínima, máxima]. Si coinciden, todas las rutas
  # más cortas llevan exactamente lo mismo.
  def self.composiciones(dist)
    minimo = { CENTRO => [0, 0, 0, 0, 0] }
    maximo = { CENTRO => [0, 0, 0, 0, 0] }
    dist.keys.sort_by { |k| dist[k] }.each do |id|
      next if id == CENTRO
      idx = TIPOS.index(NODOS[id][:tipo])
      padres = vecinos_de(id).select { |v| dist[v] && dist[v] == dist[id] - 1 }
      a = (0..4).map { |k| padres.map { |p| minimo[p][k] }.min }
      b = (0..4).map { |k| padres.map { |p| maximo[p][k] }.max }
      a[idx] += 1
      b[idx] += 1
      minimo[id] = a
      maximo[id] = b
    end
    [minimo, maximo]
  end

  def self.validar
    r = { :errores => [], :avisos => [], :info => [], :rellenos => [] }
    dist = distancias
    validar_enlaces(r)
    validar_alcance(r, dist)
    validar_rutas(r, dist)
    validar_compuertas(r, dist)
    validar_cuadrantes(r)
    validar_posiciones(r)
    validar_topes(r, dist)
    validar_talentos(r)
    r[:info] << "Puntos: #{PUNTOS_TOTALES} totales, tope #{PUNTOS_POR_CUADRANTE} por cuadrante " +
                "(quedan #{PUNTOS_TOTALES - PUNTOS_POR_CUADRANTE} libres para puentes y rutas secundarias)."
    r[:info] << "Nodos totales: #{NODOS.size}. Se puede comprar el " +
                "#{(PUNTOS_TOTALES * 100.0 / NODOS.size).round(1)}% del árbol."
    r[:dist] = dist
    r
  end

  def self.validar_enlaces(r)
    NODOS.each do |id, n|
      unless TIPOS.include?(n[:tipo])
        r[:errores] << "#{id}: tipo desconocido #{n[:tipo].inspect}"
      end
      n[:vec].each do |v|
        if v != CENTRO && !NODOS[v]
          r[:errores] << "#{id}: enlace a un nodo que no existe (#{v})"
        elsif !vecinos_de(v).include?(id)
          r[:errores] << "#{id}: el enlace con #{v} no es recíproco"
        end
      end
    end
  end

  def self.validar_alcance(r, dist)
    NODOS.keys.each do |id|
      r[:errores] << "#{id}: no se puede llegar desde el centro" unless dist[id]
    end
  end

  # La ruta más corta a cada keystone cuesta 30 y lleva 25/2/2/1.
  def self.validar_rutas(r, dist)
    minimo, maximo = composiciones(dist)
    NODOS.each do |id, n|
      next unless n[:tipo] == :keystone && dist[id]
      costo = dist[id]
      if costo != RUTA_KEYSTONE
        r[:errores] << "#{id}: la ruta más corta cuesta #{costo} (debe ser #{RUTA_KEYSTONE})"
      elsif minimo[id] != COMPOSICION_RUTA || maximo[id] != COMPOSICION_RUTA
        r[:errores] << "#{id}: composición de la ruta #{minimo[id].inspect} / #{maximo[id].inspect} " +
                       "(debe ser #{COMPOSICION_RUTA.inspect} en todas las rutas)"
      else
        c = minimo[id]
        r[:info] << "#{id}: ruta más corta = #{costo} pts (#{c[0]} menores + #{c[1]} especiales + " +
                    "#{c[2]} notables + #{c[3]} keystone)"
      end
    end
  end

  # Cada especial, notable y keystone pertenece a una compuerta de 3 opciones
  # del mismo tipo y a la misma distancia del centro.
  def self.validar_compuertas(r, dist)
    NODOS.each do |id, n|
      if [:especial, :notable, :keystone].include?(n[:tipo]) && !n[:grupo]
        r[:errores] << "#{id}: un nodo #{n[:tipo]} debe pertenecer a una compuerta (:grupo)"
      end
    end
    grupos.each do |nombre, ids|
      if ids.size != OPCIONES_POR_COMPUERTA
        r[:errores] << "Compuerta #{nombre}: tiene #{ids.size} opciones (deben ser #{OPCIONES_POR_COMPUERTA})"
      end
      if ids.map { |i| NODOS[i][:tipo] }.uniq.size != 1
        r[:errores] << "Compuerta #{nombre}: mezcla tipos de nodo"
      end
      if ids.map { |i| dist[i] }.uniq.size != 1
        r[:errores] << "Compuerta #{nombre}: las opciones no están a la misma distancia"
      end
    end
    r[:info] << "Compuertas: #{grupos.size}, todas con #{OPCIONES_POR_COMPUERTA} opciones a elegir."
  end

  def self.validar_cuadrantes(r)
    CUADRANTES.each do |q|
      ids = nodos_de(q)
      cuenta = {}
      TIPOS.each { |t| cuenta[t] = ids.select { |i| NODOS[i][:tipo] == t }.size }
      unless NODOS_POR_CUADRANTE.include?(ids.size)
        r[:errores] << "#{NOMBRE_CUADRANTE[q]}: tiene #{ids.size} nodos (deben ser #{NODOS_POR_CUADRANTE})"
      end
      if cuenta[:especial] != ESPECIALES_POR_CUADRANTE
        r[:errores] << "#{NOMBRE_CUADRANTE[q]}: #{cuenta[:especial]} especiales (deben ser #{ESPECIALES_POR_CUADRANTE})"
      end
      if cuenta[:notable] != NOTABLES_POR_CUADRANTE
        r[:errores] << "#{NOMBRE_CUADRANTE[q]}: #{cuenta[:notable]} notables (deben ser #{NOTABLES_POR_CUADRANTE})"
      end
      if cuenta[:keystone] != KEYSTONES_POR_CUADRANTE
        r[:errores] << "#{NOMBRE_CUADRANTE[q]}: #{cuenta[:keystone]} keystones (deben ser #{KEYSTONES_POR_CUADRANTE})"
      end
      r[:info] << "#{NOMBRE_CUADRANTE[q]}: #{ids.size} nodos = #{cuenta[:menor]} menores, " +
                  "#{cuenta[:especial]} especiales, #{cuenta[:notable]} notables, #{cuenta[:keystone]} keystones"
    end
    puentes = NODOS.keys.select { |i| NODOS[i][:tipo] == :puente }
    r[:info] << "Puentes entre cuadrantes: #{puentes.size}"
  end

  # Posiciones: todos tienen :pos dentro del plano y no se pisan.
  def self.validar_posiciones(r)
    ids = NODOS.keys
    ids.each do |id|
      pos = NODOS[id][:pos]
      if !pos.is_a?(Array) || pos.size != 2
        r[:errores] << "#{id}: falta :pos => [x, y]"
      elsif pos[0] < 20 || pos[1] < 20 || pos[0] > PLANO[0] - 20 || pos[1] > PLANO[1] - 20
        r[:errores] << "#{id}: la posición #{pos.inspect} queda fuera del plano #{PLANO.inspect}"
      end
    end
    return unless r[:errores].select { |e| e.include?(":pos") }.empty?
    todos = ids.map { |i| [i, NODOS[i][:pos]] } + [[CENTRO, CENTRO_POS]]
    minimo = nil
    todos.each_with_index do |(a, pa), i|
      todos[(i + 1)..-1].each do |(b, pb)|
        d = Math.sqrt((pa[0] - pb[0]) ** 2 + (pa[1] - pb[1]) ** 2)
        minimo = d if minimo.nil? || d < minimo
        if d < DIST_MIN_NODOS
          r[:errores] << "#{a} y #{b} están muy juntos (#{d.round(1)} px, mínimo #{DIST_MIN_NODOS})"
        end
      end
    end
    r[:info] << "Plano #{PLANO[0]} x #{PLANO[1]} px; distancia mínima entre nodos: #{minimo.round(1)} px"
  end

  # Regla del crítico y topes de estadísticas. Para cada cuadrante se calcula la
  # MÁXIMA suma de cada estadística que se puede juntar en una ruta más corta
  # hasta una keystone (eligiendo siempre el mejor carril y la mejor opción).
  def self.validar_topes(r, dist)
    NODOS.each do |id, n|
      next if n[:efecto][:talento]
      n[:efecto].each_key do |k|
        if k.to_s.include?("crit")
          r[:errores] << "#{id}: un nodo de estadística NO puede dar probabilidad de crítico (#{k})"
        elsif !NOMBRE_STAT.has_key?(k)
          r[:errores] << "#{id}: estadística desconocida #{k.inspect}"
        end
      end
    end
    CUADRANTES.each do |q|
      partes = []
      maximos_por_ruta(q, dist).each do |k, v|
        next if v == 0
        partes << "#{NOMBRE_STAT[k]} #{numero(v)}#{k.to_s.end_with?('_pct') ? '%' : ''}"
        if k.to_s.end_with?("_pct") && v > TOPE_PORCENTAJE
          r[:errores] << "#{NOMBRE_CUADRANTE[q]}: #{NOMBRE_STAT[k]} llega a #{numero(v)}% (tope #{TOPE_PORCENTAJE}%)"
        elsif k == :mhp_flat && v > TOPE_PV_PLANO
          r[:errores] << "#{NOMBRE_CUADRANTE[q]}: PV llega a #{numero(v)} (tope #{TOPE_PV_PLANO})"
        elsif k == :agi_flat && v > TOPE_VEL_PLANA
          r[:errores] << "#{NOMBRE_CUADRANTE[q]}: VEL llega a #{numero(v)} (tope #{TOPE_VEL_PLANA})"
        end
      end
      r[:info] << "#{NOMBRE_CUADRANTE[q]} (máximo en una ruta a una keystone): " + partes.join(", ")
    end
  end

  # Máxima suma de cada estadística a lo largo de una ruta más corta hasta una
  # keystone del cuadrante (programación dinámica sobre las rutas más cortas).
  def self.maximos_por_ruta(q, dist)
    ids = nodos_de(q).select { |i| dist[i] }.sort_by { |i| dist[i] }
    claves = NOMBRE_STAT.keys
    mejor = {}
    ids.each do |id|
      n = NODOS[id]
      padres = vecinos_de(id).select { |v| dist[v] && dist[v] == dist[id] - 1 }
      base = {}
      claves.each do |k|
        previos = padres.map { |pd| mejor[pd] ? mejor[pd][k] : 0 }
        base[k] = previos.empty? ? 0 : previos.max
      end
      unless n[:efecto][:talento]
        n[:efecto].each { |k, v| base[k] = base[k] + v if base.has_key?(k) }
      end
      mejor[id] = base
    end
    res = {}
    claves.each do |k|
      valores = ids.select { |i| NODOS[i][:tipo] == :keystone }.map { |i| mejor[i][k] }
      res[k] = valores.empty? ? 0 : valores.max
    end
    res
  end

  # Talentos: que existan en el módulo 32, rangos válidos y sin repetir (salvo rellenos).
  def self.validar_talentos(r)
    unless defined?(Sigil_Talents)
      r[:avisos] << "No se encontró el módulo 32 (Sigil_Talents): no se verificaron los talentos."
      return
    end
    usados = {}
    NODOS.each do |id, n|
      t = n[:efecto][:talento]
      next unless t
      if usados[t]
        unless n[:relleno]
          r[:errores] << "#{id}: el talento #{t} ya está en #{usados[t]} (si es un relleno, agregá :relleno => true)"
        end
      else
        usados[t] = id
      end
      r[:rellenos] << id if n[:relleno]
      info = Sigil_Talents::TALENTOS[t]
      if info
        if n[:efecto][:rango] > info[:max_rango]
          r[:errores] << "#{id}: rango #{n[:efecto][:rango]} mayor al máximo de #{t} (#{info[:max_rango]})"
        end
      elsif n[:pendiente]
        r[:avisos] << "#{id}: #{n[:nombre]} está PENDIENTE de programar en el motor (etapa 4)"
      else
        r[:errores] << "#{id}: el talento #{t} no existe en el módulo 32"
      end
    end
    libres = Sigil_Talents::TALENTOS.keys.reject { |k| usados[k] }
    r[:info] << "Talentos distintos del módulo 32 en el árbol: #{usados.keys.select { |k| Sigil_Talents::TALENTOS[k] }.size} " +
                "de #{Sigil_Talents::TALENTOS.size}"
    unless libres.empty?
      nombres = libres.map { |k| Sigil_Talents::TALENTOS[k][:nombre] }
      r[:info] << "Talentos del módulo 32 SIN nodo (#{libres.size}): " + nombres.join(", ")
    end
    unless r[:rellenos].empty?
      r[:avisos] << "#{r[:rellenos].size} nodo(s) de RELLENO (talento repetido, para reemplazar luego): " +
                    "ver la sección NODOS DE RELLENO del reporte."
    end
  end

  #----------------------------------------------------------------------------
  # REPORTE
  #----------------------------------------------------------------------------
  def self.reporte_lineas(r)
    l = []
    l << "ÁRBOL DE PASIVAS - REPORTE DE VALIDACIÓN (etapa 1)"
    l << "=" * 60
    l << (r[:errores].empty? ? "RESULTADO: TODO CORRECTO" : "RESULTADO: #{r[:errores].size} ERROR(ES)")
    l << ""
    unless r[:errores].empty?
      l << "ERRORES"
      r[:errores].each { |e| l << "  - " + e }
      l << ""
    end
    unless r[:avisos].empty?
      l << "AVISOS"
      r[:avisos].each { |e| l << "  - " + e }
      l << ""
    end
    l << "RESUMEN"
    r[:info].each { |e| l << "  - " + e }
    l << ""
    unless r[:rellenos].empty?
      l << "NODOS DE RELLENO (talento repetido; cambiá :talento, :rango y :nombre del nodo)"
      r[:rellenos].each { |id| l << "  - #{id} (#{NODOS[id][:grupo]}): #{nombre_de(id)}" }
      l << ""
    end
    l << "LISTADO DE NODOS (d = puntos desde el centro, [compuerta] = grupo de 3 opciones)"
    dist = r[:dist]
    (CUADRANTES + [nil]).each do |q|
      l << ""
      l << (q ? NOMBRE_CUADRANTE[q] : "PUENTES")
      ids = NODOS.keys.select { |k| NODOS[k][:q] == q }
      ids.sort_by { |k| [dist[k] || 999, k] }.each do |id|
        n = NODOS[id]
        marca = n[:grupo] ? "[#{n[:grupo]}]" : ""
        l << sprintf("  d%02d  %-18s %-9s %-10s %s%s", dist[id] || 0, id, n[:tipo].to_s, marca,
                     nombre_de(id), n[:relleno] ? "  (relleno)" : "")
      end
    end
    l
  end

  def self.escribir_reporte(r)
    File.open(ARCHIVO_REPORTE, "w") { |f| f.puts(reporte_lineas(r)) }
  end

  # Valida, escribe el reporte y avisa si hay errores.
  def self.validar_y_reportar
    r = validar
    escribir_reporte(r)
    unless r[:errores].empty?
      msgbox("ÁRBOL DE PASIVAS: #{r[:errores].size} error(es) de validación.\n" +
             r[:errores].first(5).join("\n") + "\nVer #{ARCHIVO_REPORTE}")
    end
    r
  end
end

# Al iniciar el juego en modo prueba (F12): valida el árbol y genera el reporte.
if Sigil_Arbol::VALIDAR_AL_INICIAR && $TEST
  begin
    Sigil_Arbol.validar_y_reportar
  rescue StandardError => e
    msgbox("ÁRBOL DE PASIVAS: falló la validación: #{e.message}")
  end
end
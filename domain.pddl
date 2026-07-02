(define (domain unidad-300d)

  (:requirements :strips :typing)

  (:types
    destilador      - object   ; C-300D-1 — recipiente principal de proceso
    recipiente      - object   ; V-300D-1 — receptor de producto destilado
    bomba           - object   ; P-300D-1, P-300D-2, P-300D-3, VP-300D-1
    valvula         - object   ; supertipo para todos los elementos de corte
    valvula-onoff   - valvula  ; XV-300D1, XV-300D2, XV-300D4, XV-300D5, XV-300D6
    valvula-control - valvula  ; FV-300D1 — válvula de control de aceite térmico
  )

  ; Todos los equipos se declaran como constantes del dominio.
  ; Esto permite referenciarlos directamente en precondiciones y efectos
  ; sin necesidad de parámetros, manteniendo las acciones legibles y seguras.
  (:constants
    C-300D-1                              - destilador
    V-300D-1                              - recipiente
    VP-300D-1 P-300D-1 P-300D-2 P-300D-3 - bomba
    XV-300D1 XV-300D2 XV-300D4
    XV-300D5 XV-300D6                     - valvula-onoff
    FV-300D1                              - valvula-control
  )

  (:predicates

    ; --- Estado de equipos rotativos (bomba) ---
    (parada    ?b - bomba)
    (en-marcha ?b - bomba)

    ; --- Estado de válvulas (valvula-onoff y valvula-control heredan este predicado) ---
    (cerrada ?v - valvula)
    (abierta ?v - valvula)

    ; --- Nivel en C-300D-1 (destilador) — 4 estados mutuamente excluyentes ---
    ; nivel-minimo → LSLL-300D5 activo  (protección marcha en seco P-300D-1)
    ; nivel-bajo   → LSL-300D2/LSL-300D3 activos
    ; nivel-operativo → estado intermedio
    ; nivel-alto   → LSH-300D1 activo   (batch cargado, listo para arrancar)
    (nivel-minimo    ?d - destilador)
    (nivel-bajo      ?d - destilador)
    (nivel-operativo ?d - destilador)
    (nivel-alto      ?d - destilador)

    ; --- Temperatura en C-300D-1 — 4 estados mutuamente excluyentes ---
    ; temp-fria       → sistema en reposo
    ; temp-calentando → elevación en curso
    ; temp-operativa  → vaporización activa, destilación en marcha
    ; temp-fin-batch  → TT-300D3 indica agotamiento de fracción destilable
    (temp-fria       ?d - destilador)
    (temp-calentando ?d - destilador)
    (temp-operativa  ?d - destilador)
    (temp-fin-batch  ?d - destilador)

    ; --- Vacío en C-300D-1 — 3 estados mutuamente excluyentes ---
    ; vacio-atmosferico → presión atmosférica
    ; vacio-parcial     → vacío estableciéndose
    ; alto-vacio        → vacío de proceso establecido (condición para destilar)
    (vacio-atmosferico ?d - destilador)
    (vacio-parcial     ?d - destilador)
    (alto-vacio        ?d - destilador)

    ; --- Nivel en V-300D-1 (recipiente receptor) — 3 estados mutuamente excluyentes ---
    ; nivel-bajo-receptor      → LSL-300D4 activo  (receptor vacío)
    ; nivel-operativo-receptor → colección en curso
    ; nivel-alto-receptor      → LSH-300D3 activo  (receptor lleno, requiere extracción)
    (nivel-bajo-receptor      ?r - recipiente)
    (nivel-operativo-receptor ?r - recipiente)
    (nivel-alto-receptor      ?r - recipiente)

  )

  ; ===========================================================
  ; ACCIONES — BOMBAS
  ; ===========================================================

  ; --- VP-300D-1 (bomba de vacío DOL) ---

  (:action arrancar-VP-300D-1
    :parameters ()
    :precondition (parada VP-300D-1)
    :effect (and (en-marcha VP-300D-1)
                 (not (parada VP-300D-1))))

  ; I-300D5: VP-300D-1 parada → FV-300D1 cierra + XV-300D2 cierra
  (:action parar-VP-300D-1
    :parameters ()
    :precondition (en-marcha VP-300D-1)
    :effect (and (parada VP-300D-1)
                 (not (en-marcha VP-300D-1))
                 (cerrada FV-300D1) (not (abierta FV-300D1))
                 (cerrada XV-300D2) (not (abierta XV-300D2))))

  ; --- P-300D-1 (bomba de circulación softstarter) ---

  ; I-300D2: P-300D-1 no puede arrancar con nivel-minimo (LSLL-300D5 activo)
  ; Pyperplan no soporta precondiciones negativas → tres variantes, una por nivel seguro
  (:action arrancar-P-300D-1-nivel-bajo
    :parameters ()
    :precondition (and (parada P-300D-1) (nivel-bajo C-300D-1))
    :effect (and (en-marcha P-300D-1) (not (parada P-300D-1))))

  (:action arrancar-P-300D-1-nivel-operativo
    :parameters ()
    :precondition (and (parada P-300D-1) (nivel-operativo C-300D-1))
    :effect (and (en-marcha P-300D-1) (not (parada P-300D-1))))

  (:action arrancar-P-300D-1-nivel-alto
    :parameters ()
    :precondition (and (parada P-300D-1) (nivel-alto C-300D-1))
    :effect (and (en-marcha P-300D-1) (not (parada P-300D-1))))

  ; I-300D3: P-300D-1 parada → FV-300D1 cierra
  (:action parar-P-300D-1
    :parameters ()
    :precondition (en-marcha P-300D-1)
    :effect (and (parada P-300D-1)
                 (not (en-marcha P-300D-1))
                 (cerrada FV-300D1) (not (abierta FV-300D1))))

  ; --- P-300D-2 (bomba de producto DOL) ---

  ; I-300D6: P-300D-2 no puede correr con XV-300D2 cerrada
  (:action arrancar-P-300D-2
    :parameters ()
    :precondition (and (parada P-300D-2)
                       (abierta XV-300D2))
    :effect (and (en-marcha P-300D-2)
                 (not (parada P-300D-2))))

  (:action parar-P-300D-2
    :parameters ()
    :precondition (en-marcha P-300D-2)
    :effect (and (parada P-300D-2)
                 (not (en-marcha P-300D-2))))

  ; --- P-300D-3 (bomba de residuo variador) ---

  ; I-300D6: P-300D-3 necesita XV-300D4 abierta O XV-300D5 abierta
  ; Se modelan dos acciones para cubrir ambas posibilidades sin disjunción
  (:action arrancar-P-300D-3-por-XV4
    :parameters ()
    :precondition (and (parada P-300D-3)
                       (abierta XV-300D4))
    :effect (and (en-marcha P-300D-3)
                 (not (parada P-300D-3))))

  (:action arrancar-P-300D-3-por-XV5
    :parameters ()
    :precondition (and (parada P-300D-3)
                       (abierta XV-300D5))
    :effect (and (en-marcha P-300D-3)
                 (not (parada P-300D-3))))

  ; I-300D4: P-300D-3 parada → XV-300D4 abre (posición de reposo) + XV-300D5 cierra
  (:action parar-P-300D-3
    :parameters ()
    :precondition (en-marcha P-300D-3)
    :effect (and (parada P-300D-3)
                 (not (en-marcha P-300D-3))
                 (abierta XV-300D4) (not (cerrada XV-300D4))
                 (cerrada XV-300D5) (not (abierta XV-300D5))))

  ; ===========================================================
  ; ACCIONES — VÁLVULAS ON/OFF
  ; ===========================================================

  ; --- XV-300D1 (válvula de entrada al destilador) ---
  (:action abrir-XV-300D1
    :parameters ()
    :precondition (cerrada XV-300D1)
    :effect (and (abierta XV-300D1) (not (cerrada XV-300D1))))

  (:action cerrar-XV-300D1
    :parameters ()
    :precondition (abierta XV-300D1)
    :effect (and (cerrada XV-300D1) (not (abierta XV-300D1))))

  ; --- XV-300D2 (línea de extracción de producto a V-300D-1) ---
  (:action abrir-XV-300D2
    :parameters ()
    :precondition (cerrada XV-300D2)
    :effect (and (abierta XV-300D2) (not (cerrada XV-300D2))))

  ; I-300D6: cerrar XV-300D2 con P-300D-2 en marcha dispara la bomba
  (:action cerrar-XV-300D2
    :parameters ()
    :precondition (and (abierta XV-300D2)
                       (parada P-300D-2))
    :effect (and (cerrada XV-300D2) (not (abierta XV-300D2))))

  ; --- XV-300D4 (línea de residuo principal — posición de reposo: abierta) ---
  (:action abrir-XV-300D4
    :parameters ()
    :precondition (cerrada XV-300D4)
    :effect (and (abierta XV-300D4) (not (cerrada XV-300D4))))

  ; I-300D6: cerrar XV-300D4 solo si P-300D-3 está parada (evita disparo de la bomba)
  (:action cerrar-XV-300D4
    :parameters ()
    :precondition (and (abierta XV-300D4)
                       (parada P-300D-3))
    :effect (and (cerrada XV-300D4) (not (abierta XV-300D4))))

  ; --- XV-300D5 (línea de residuo secundaria) ---
  (:action abrir-XV-300D5
    :parameters ()
    :precondition (cerrada XV-300D5)
    :effect (and (abierta XV-300D5) (not (cerrada XV-300D5))))

  ; I-300D6: cerrar XV-300D5 solo si P-300D-3 está parada
  (:action cerrar-XV-300D5
    :parameters ()
    :precondition (and (abierta XV-300D5)
                       (parada P-300D-3))
    :effect (and (cerrada XV-300D5) (not (abierta XV-300D5))))

  ; --- XV-300D6 (válvula auxiliar / purga de vacío) ---
  (:action abrir-XV-300D6
    :parameters ()
    :precondition (cerrada XV-300D6)
    :effect (and (abierta XV-300D6) (not (cerrada XV-300D6))))

  (:action cerrar-XV-300D6
    :parameters ()
    :precondition (abierta XV-300D6)
    :effect (and (cerrada XV-300D6) (not (abierta XV-300D6))))

  ; ===========================================================
  ; ACCIONES — FV-300D1 (válvula de control de aceite térmico)
  ; ===========================================================

  ; I-300D3: FV-300D1 requiere P-300D-1 en marcha
  ; I-300D5: FV-300D1 requiere VP-300D-1 en marcha
  ; I-300D1: FV-300D1 no puede abrirse si V-300D-1 está en nivel-alto (High-High)
  ; Pyperplan no soporta precondiciones negativas → dos variantes, una por nivel seguro del receptor
  ; alto-vacio requerido: no se aplica calor sin vacío de proceso establecido
  (:action abrir-FV-300D1-receptor-bajo
    :parameters ()
    :precondition (and (cerrada FV-300D1)
                       (en-marcha P-300D-1)
                       (en-marcha VP-300D-1)
                       (alto-vacio C-300D-1)
                       (nivel-bajo-receptor V-300D-1))
    :effect (and (abierta FV-300D1) (not (cerrada FV-300D1))))

  (:action abrir-FV-300D1-receptor-operativo
    :parameters ()
    :precondition (and (cerrada FV-300D1)
                       (en-marcha P-300D-1)
                       (en-marcha VP-300D-1)
                       (alto-vacio C-300D-1)
                       (nivel-operativo-receptor V-300D-1))
    :effect (and (abierta FV-300D1) (not (cerrada FV-300D1))))

  (:action cerrar-FV-300D1
    :parameters ()
    :precondition (abierta FV-300D1)
    :effect (and (cerrada FV-300D1) (not (abierta FV-300D1))))

  ; ===========================================================
  ; TRANSICIONES DE VACÍO EN C-300D-1
  ; ===========================================================

  (:action establecer-vacio-parcial
    :parameters ()
    :precondition (and (vacio-atmosferico C-300D-1)
                       (en-marcha VP-300D-1))
    :effect (and (vacio-parcial C-300D-1)
                 (not (vacio-atmosferico C-300D-1))))

  (:action establecer-alto-vacio
    :parameters ()
    :precondition (and (vacio-parcial C-300D-1)
                       (en-marcha VP-300D-1))
    :effect (and (alto-vacio C-300D-1)
                 (not (vacio-parcial C-300D-1))))

  ; Ventilación a atmósfera — requiere VP-300D-1 parada (dos acciones según estado de vacío)
  (:action romper-vacio-desde-alto
    :parameters ()
    :precondition (and (alto-vacio C-300D-1)
                       (parada VP-300D-1))
    :effect (and (vacio-atmosferico C-300D-1)
                 (not (alto-vacio C-300D-1))))

  (:action romper-vacio-desde-parcial
    :parameters ()
    :precondition (and (vacio-parcial C-300D-1)
                       (parada VP-300D-1))
    :effect (and (vacio-atmosferico C-300D-1)
                 (not (vacio-parcial C-300D-1))))

  ; ===========================================================
  ; TRANSICIONES DE TEMPERATURA EN C-300D-1
  ; ===========================================================

  (:action iniciar-calentamiento
    :parameters ()
    :precondition (and (temp-fria C-300D-1)
                       (en-marcha P-300D-1)
                       (abierta FV-300D1))
    :effect (and (temp-calentando C-300D-1)
                 (not (temp-fria C-300D-1))))

  ; Regla operativa 6: temp-operativa requiere alto-vacio + P-300D-1 en marcha + FV-300D1 abierta
  (:action alcanzar-temp-operativa
    :parameters ()
    :precondition (and (temp-calentando C-300D-1)
                       (en-marcha P-300D-1)
                       (abierta FV-300D1)
                       (alto-vacio C-300D-1))
    :effect (and (temp-operativa C-300D-1)
                 (not (temp-calentando C-300D-1))))

  ; Enfriamiento tras cortar el calor — tres variantes según estado de partida
  (:action enfriar-desde-calentando
    :parameters ()
    :precondition (and (temp-calentando C-300D-1)
                       (cerrada FV-300D1))
    :effect (and (temp-fria C-300D-1)
                 (not (temp-calentando C-300D-1))))

  (:action enfriar-desde-operativa
    :parameters ()
    :precondition (and (temp-operativa C-300D-1)
                       (cerrada FV-300D1))
    :effect (and (temp-fria C-300D-1)
                 (not (temp-operativa C-300D-1))))

  (:action enfriar-desde-fin-batch
    :parameters ()
    :precondition (and (temp-fin-batch C-300D-1)
                       (cerrada FV-300D1))
    :effect (and (temp-fria C-300D-1)
                 (not (temp-fin-batch C-300D-1))))

  ; ===========================================================
  ; TRANSICIONES DE NIVEL EN C-300D-1 (destilador)
  ; ===========================================================

  ; El batch se consume durante la destilación activa (nivel-alto → nivel-operativo)
  (:action consumir-batch
    :parameters ()
    :precondition (and (nivel-alto C-300D-1)
                       (temp-operativa C-300D-1))
    :effect (and (nivel-operativo C-300D-1)
                 (not (nivel-alto C-300D-1))))

  ; Fracción destilable agotada (nivel-operativo → nivel-bajo)
  (:action agotar-batch
    :parameters ()
    :precondition (and (nivel-operativo C-300D-1)
                       (temp-operativa C-300D-1))
    :effect (and (nivel-bajo C-300D-1)
                 (not (nivel-operativo C-300D-1))))

  ; P-300D-3 descarga el residuo restante (nivel-operativo → nivel-bajo)
  (:action descargar-residuo
    :parameters ()
    :precondition (and (nivel-operativo C-300D-1)
                       (en-marcha P-300D-3))
    :effect (and (nivel-bajo C-300D-1)
                 (not (nivel-operativo C-300D-1))))

  ; ===========================================================
  ; TRANSICIONES DE NIVEL EN V-300D-1 (recipiente receptor)
  ; ===========================================================

  ; Producto destilado se acumula en el receptor (nivel-bajo → nivel-operativo)
  (:action recolectar-producto
    :parameters ()
    :precondition (and (nivel-bajo-receptor V-300D-1)
                       (temp-operativa C-300D-1))
    :effect (and (nivel-operativo-receptor V-300D-1)
                 (not (nivel-bajo-receptor V-300D-1))))

  ; Receptor alcanza nivel alto — I-300D1: FV-300D1 cierra automáticamente
  (:action llenar-receptor
    :parameters ()
    :precondition (and (nivel-operativo-receptor V-300D-1)
                       (temp-operativa C-300D-1))
    :effect (and (nivel-alto-receptor V-300D-1)
                 (not (nivel-operativo-receptor V-300D-1))
                 (cerrada FV-300D1) (not (abierta FV-300D1))))

  ; P-300D-2 extrae producto: nivel-alto → nivel-operativo
  (:action vaciar-receptor-parcial
    :parameters ()
    :precondition (and (nivel-alto-receptor V-300D-1)
                       (en-marcha P-300D-2))
    :effect (and (nivel-operativo-receptor V-300D-1)
                 (not (nivel-alto-receptor V-300D-1))))

  ; P-300D-2 termina el vaciado: nivel-operativo → nivel-bajo
  ; S-300D1: al activar LSL-300D4 → P-300D-2 para + XV-300D2 cierra automáticamente
  (:action vaciar-receptor-total
    :parameters ()
    :precondition (and (nivel-operativo-receptor V-300D-1)
                       (en-marcha P-300D-2))
    :effect (and (nivel-bajo-receptor V-300D-1)
                 (not (nivel-operativo-receptor V-300D-1))
                 (parada P-300D-2)  (not (en-marcha P-300D-2))
                 (cerrada XV-300D2) (not (abierta XV-300D2))))

)

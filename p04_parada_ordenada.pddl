(define (problem p04-parada-ordenada)
  (:domain unidad-300d)

  (:objects)

  ; Estado inicial = destilación activa + operador decide parar (temp-operativa)
  ; Diferencia con P03: no hay temp-fin-batch ni residuo que descargar obligatoriamente
  (:init
    ; Sistema de vacío y circulación en marcha
    (en-marcha VP-300D-1)
    (en-marcha P-300D-1)
    (parada    P-300D-2)
    (parada    P-300D-3)

    ; Válvulas en posición de destilación activa
    (abierta  XV-300D1)
    (cerrada  XV-300D2)
    (abierta  XV-300D4)   ; posición de reposo (I-300D4)
    (cerrada  XV-300D5)
    (cerrada  XV-300D6)
    (abierta  FV-300D1)

    ; Estado del destilador — destilación en curso, batch no agotado
    (alto-vacio      C-300D-1)
    (temp-operativa  C-300D-1)
    (nivel-operativo C-300D-1)

    ; Receptor vacío
    (nivel-bajo-receptor V-300D-1)
  )

  ; Goal: estado base seguro completo (sin descarga de residuo)
  ; Secuencia esperada por el planificador:
  ;   parar-VP-300D-1 (I-300D5: cierra FV-300D1 + XV-300D2)
  ;   → parar-P-300D-1 (I-300D3: FV-300D1 ya cerrada)
  ;   → romper-vacio-desde-alto → cerrar-XV-300D1
  ;   → enfriar-desde-operativa
  (:goal
    (and
      (parada    VP-300D-1)
      (parada    P-300D-1)
      (parada    P-300D-2)
      (parada    P-300D-3)
      (cerrada   FV-300D1)
      (cerrada   XV-300D1)
      (cerrada   XV-300D2)
      (abierta   XV-300D4)
      (vacio-atmosferico C-300D-1)
      (temp-fria         C-300D-1)
      (nivel-bajo-receptor V-300D-1)
    )
  )
)

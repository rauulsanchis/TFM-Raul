(define (problem p05-perdida-vacio)
  (:domain unidad-300d)

  (:objects)

  ; Estado inicial = fallo de VP-300D-1 durante destilación activa
  ; VP-300D-1 se ha parado por avería sin pasar por la acción parar-VP-300D-1,
  ; por lo que los efectos automáticos de I-300D5 NO se aplicaron.
  ; El sistema queda en estado inseguro: FV-300D1 abierta sin vacío de proceso.
  (:init
    ; VP-300D-1 parada por fallo — P-300D-1 y FV-300D1 aún activos
    (parada    VP-300D-1)
    (en-marcha P-300D-1)
    (parada    P-300D-2)
    (parada    P-300D-3)

    ; Válvulas: FV-300D1 abierta (estado inseguro — I-300D5 no se disparó)
    (abierta  XV-300D1)
    (cerrada  XV-300D2)
    (abierta  XV-300D4)   ; posición de reposo (I-300D4)
    (cerrada  XV-300D5)
    (cerrada  XV-300D6)
    (abierta  FV-300D1)   ; calor aplicado sin vacío — condición peligrosa

    ; Vacío aún presente (transitorio, VP-300D-1 acaba de parar)
    (alto-vacio      C-300D-1)
    (temp-operativa  C-300D-1)
    (nivel-operativo C-300D-1)

    (nivel-bajo-receptor V-300D-1)
  )

  ; Goal: estado seguro tras pérdida de vacío
  ; El planificador debe corregir el estado inseguro aplicando las acciones
  ; que I-300D5 habría disparado automáticamente:
  ;   cerrar-FV-300D1 → parar-P-300D-1 → romper-vacio-desde-alto
  ;   → cerrar-XV-300D1 → enfriar-desde-operativa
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

(define (problem p03-fin-batch-normal)
  (:domain unidad-300d)

  (:objects)

  ; Estado inicial = destilación activa + TT-300D3 indica fin de fracción destilable
  ; C-300D-1 en nivel-operativo: queda residuo por descargar con P-300D-3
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

    ; Estado del destilador — fracción destilable agotada, residuo pendiente
    (alto-vacio      C-300D-1)
    (temp-fin-batch  C-300D-1)   ; TT-300D3 activo
    (nivel-operativo C-300D-1)   ; residuo presente, requiere descarga con P-300D-3

    ; Receptor vacío (extracción ya realizada o no hubo acumulación)
    (nivel-bajo-receptor V-300D-1)
  )

  ; Goal: estado base seguro + C-300D-1 nivel-bajo (residuo descargado)
  ; Secuencia esperada por el planificador:
  ;   cerrar-FV-300D1 → parar-P-300D-1 → parar-VP-300D-1
  ;   → romper-vacio-desde-alto → arrancar-P-300D-3-por-XV4
  ;   → descargar-residuo → parar-P-300D-3
  ;   → cerrar-XV-300D1 → enfriar-desde-fin-batch
  (:goal
    (and
      (parada    VP-300D-1)
      (parada    P-300D-1)
      (parada    P-300D-2)
      (parada    P-300D-3)
      (cerrada   FV-300D1)
      (cerrada   XV-300D1)
      (cerrada   XV-300D2)
      (abierta   XV-300D4)        ; posición de reposo tras parar P-300D-3 (I-300D4)
      (vacio-atmosferico C-300D-1)
      (temp-fria         C-300D-1)
      (nivel-bajo        C-300D-1)
      (nivel-bajo-receptor V-300D-1)
    )
  )
)

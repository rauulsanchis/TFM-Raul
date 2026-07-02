(define (problem p02-extraccion-producto)
  (:domain unidad-300d)

  (:objects)

  ; Estado inicial = destilación activa + V-300D-1 lleno (LSH-300D3 activo)
  (:init
    ; Sistema de vacío y circulación en marcha
    (en-marcha VP-300D-1)
    (en-marcha P-300D-1)
    (parada    P-300D-2)
    (parada    P-300D-3)

    ; Válvulas en posición de destilación activa
    (abierta  XV-300D1)
    (cerrada  XV-300D2)   ; aún no iniciada la extracción
    (abierta  XV-300D4)   ; posición de reposo (I-300D4)
    (cerrada  XV-300D5)
    (cerrada  XV-300D6)
    (abierta  FV-300D1)   ; calor aplicado

    ; Estado del destilador
    (alto-vacio      C-300D-1)
    (temp-operativa  C-300D-1)
    (nivel-alto      C-300D-1)   ; batch en proceso

    ; Receptor lleno — LSH-300D3 activo, requiere extracción
    (nivel-alto-receptor V-300D-1)
  )

  ; Goal: receptor vaciado manteniendo destilación activa
  ; Secuencia esperada por el planificador:
  ;   abrir-XV-300D2 → arrancar-P-300D-2
  ;   → vaciar-receptor-parcial → vaciar-receptor-total
  ;   (vaciar-receptor-total aplica S-300D1: para P-300D-2 + cierra XV-300D2)
  (:goal
    (and
      (nivel-bajo-receptor V-300D-1)
      (en-marcha VP-300D-1)
      (en-marcha P-300D-1)
      (abierta   FV-300D1)
      (alto-vacio     C-300D-1)
      (temp-operativa C-300D-1)
    )
  )
)

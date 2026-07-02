(define (problem p01-arranque-batch)
  (:domain unidad-300d)

  (:objects)

  ; Estado inicial = estado base seguro + C-300D-1 cargado (nivel-alto)
  (:init
    ; Equipos parados
    (parada VP-300D-1)
    (parada P-300D-1)
    (parada P-300D-2)
    (parada P-300D-3)

    ; Válvulas en posición segura
    (cerrada XV-300D1)
    (cerrada XV-300D2)
    (abierta  XV-300D4)   ; posición de reposo (I-300D4)
    (cerrada XV-300D5)
    (cerrada XV-300D6)
    (cerrada FV-300D1)

    ; Estado del sistema
    (vacio-atmosferico C-300D-1)
    (temp-fria         C-300D-1)
    (nivel-alto        C-300D-1)   ; batch cargado — LSH-300D1 activo

    ; Receptor vacío
    (nivel-bajo-receptor V-300D-1)
  )

  ; Goal: sistema en destilación activa
  ; Secuencia esperada por el planificador:
  ;   arrancar-VP-300D-1 → establecer-vacio-parcial → establecer-alto-vacio
  ;   → arrancar-P-300D-1-nivel-alto → abrir-XV-300D1
  ;   → abrir-FV-300D1-receptor-bajo → iniciar-calentamiento
  ;   → alcanzar-temp-operativa
  (:goal
    (and
      (en-marcha VP-300D-1)
      (alto-vacio        C-300D-1)
      (en-marcha P-300D-1)
      (abierta   XV-300D1)
      (abierta   FV-300D1)
      (temp-operativa    C-300D-1)
    )
  )
)

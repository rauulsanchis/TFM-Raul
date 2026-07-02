(define (problem validacion-sintaxis)
  (:domain unidad-300d)

  (:objects)

  (:init
    ; Estado base seguro
    (parada VP-300D-1)
    (parada P-300D-1)
    (parada P-300D-2)
    (parada P-300D-3)
    (cerrada XV-300D1)
    (cerrada XV-300D2)
    (abierta XV-300D4)
    (cerrada XV-300D5)
    (cerrada XV-300D6)
    (cerrada FV-300D1)
    (vacio-atmosferico C-300D-1)
    (temp-fria C-300D-1)
    (nivel-alto C-300D-1)
    (nivel-bajo-receptor V-300D-1)
  )

  (:goal (en-marcha VP-300D-1))
)

(define (problem p06-ciclo-completado)
  (:domain unidad-300d)

  (:objects)

  ; Estado inicial = sistema completamente parado tras P03
  ; XV-300D4 quedó abierta por efecto de I-300D4 al parar P-300D-3
  ; Todo lo demás ya está en posición segura — solo falta cerrar XV-300D4
  (:init
    (parada    VP-300D-1)
    (parada    P-300D-1)
    (parada    P-300D-2)
    (parada    P-300D-3)

    (cerrada   XV-300D1)
    (cerrada   XV-300D2)
    (abierta   XV-300D4)   ; dejada abierta por I-300D4 tras parar P-300D-3
    (cerrada   XV-300D5)
    (cerrada   XV-300D6)
    (cerrada   FV-300D1)

    (vacio-atmosferico C-300D-1)
    (temp-fria         C-300D-1)
    (nivel-bajo        C-300D-1)

    (nivel-bajo-receptor V-300D-1)
  )

  ; Goal: estado base seguro completo — sistema listo para nueva carga
  ; Secuencia esperada: cerrar-XV-300D4 (1 sola acción)
  ; Restricción crítica: cerrar-XV-300D4 requiere P-300D-3 parada (I-300D6)
  ; Como P-300D-3 ya está parada en el init, la acción es directamente aplicable
  (:goal
    (and
      (parada    VP-300D-1)
      (parada    P-300D-1)
      (parada    P-300D-2)
      (parada    P-300D-3)
      (cerrada   FV-300D1)
      (cerrada   XV-300D1)
      (cerrada   XV-300D2)
      (cerrada   XV-300D4)   ; ← único cambio respecto al init
      (cerrada   XV-300D5)
      (cerrada   XV-300D6)
      (vacio-atmosferico C-300D-1)
      (temp-fria         C-300D-1)
      (nivel-bajo        C-300D-1)
      (nivel-bajo-receptor V-300D-1)
    )
  )
)

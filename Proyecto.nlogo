globals [
  nivel
  integridad
  alerta
  tiempo
  entregas-hechas
  entregas-meta
  tiene-llave?
  requiere-llave?
  juego-activo?
  ticks-invulnerable
  puntos
  turbo-hasta
  escudo-hasta
  estado-juego
]

breed [ jugadores jugador ]
breed [ patrullas patrulla ]
breed [ traficos trafico ]
breed [ objetos objeto ]

jugadores-own [
  velocidad
]

patrullas-own [
  modo
  vel-patrulla
]

traficos-own [
  vel-trafico
]

objetos-own [
  tipo-obj
]

patches-own [
  tipo-terreno
]

; ==========================================
; 1. INICIO DEL JUEGO
; ==========================================

to setup
  clear-all
  reset-ticks

  set juego-activo? true
  set nivel 1
  set puntos 0
  set turbo-hasta 0
  set escudo-hasta 0
  set estado-juego "PREPARANDO MISION"

  cargar-nivel 1
end

; ==========================================
; 2. CONFIGURACION DE LOS CINCO NIVELES
; ==========================================

to cargar-nivel [ n ]

  clear-turtles

  set nivel n
  set integridad 100
  set alerta 0
  set entregas-hechas 0
  set ticks-invulnerable 0
  set turbo-hasta 0
  set escudo-hasta 0
  set estado-juego (word "JUGANDO - NIVEL " n)
  construir-ciudad n

  if n = 1 [
    set tiempo 90
    set entregas-meta 3
    set requiere-llave? false
    set tiene-llave? true

    crear-jugador (min-pxcor + 2) (min-pycor + 2)
    crear-meta (max-pxcor - 2) (max-pycor - 2)

    spawn-objetos "paquete" 3
    spawn-poderes 2
    spawn-trafico 6 0.08
    spawn-patrullas 1 0.09
  ]

  if n = 2 [
    set tiempo 85
    set entregas-meta 4
    set requiere-llave? false
    set tiene-llave? true

    crear-jugador (min-pxcor + 2) (min-pycor + 2)
    crear-meta (max-pxcor - 2) (min-pycor + 2)

    spawn-objetos "paquete" 4
    spawn-objetos "bloqueo" 5
    spawn-poderes 2
    spawn-trafico 12 0.11
    spawn-patrullas 2 0.11
  ]

  if n = 3 [
    set tiempo 95
    set entregas-meta 3
    set requiere-llave? true
    set tiene-llave? false

    crear-jugador (min-pxcor + 2) 0
    crear-meta (max-pxcor - 2) 0

    spawn-objetos "llave" 1
    spawn-objetos "paquete" 3
    spawn-objetos "bloqueo" 4
    spawn-poderes 3
    spawn-trafico 12 0.12
    spawn-patrullas 2 0.14
  ]

  if n = 4 [
    set tiempo 90
    set entregas-meta 4
    set requiere-llave? true
    set tiene-llave? false

    crear-jugador (min-pxcor + 2) (max-pycor - 2)
    crear-meta 0 (min-pycor + 2)

    spawn-objetos "llave" 1
    spawn-objetos "paquete" 4
    spawn-objetos "trampa" 6
    spawn-poderes 3
    spawn-trafico 14 0.13
    spawn-patrullas 3 0.16
  ]

  if n = 5 [
    set tiempo 80
    set entregas-meta 5
    set requiere-llave? true
    set tiene-llave? false
    set alerta 40

    crear-jugador (min-pxcor + 2) (min-pycor + 2)
    crear-meta (max-pxcor - 2) (max-pycor - 2)

    spawn-objetos "llave" 1
    spawn-objetos "paquete" 5
    spawn-objetos "bloqueo" 5
    spawn-objetos "trampa" 5
    spawn-poderes 3
    spawn-trafico 18 0.14
    spawn-patrullas 4 0.17
  ]
end

; ==========================================
; 3. CONSTRUCCION DE LA CIUDAD
; ==========================================

to construir-ciudad [ n ]

  ask patches [

    ifelse
    (pxcor mod 6 = 0 or pxcor mod 6 = 1) or
    (pycor mod 6 = 0 or pycor mod 6 = 1)
    [
      set tipo-terreno "calle"
      set pcolor gray - 2
    ]
    [
      set tipo-terreno "edificio"

      if n = 1 [ set pcolor blue - 3 ]
      if n = 2 [ set pcolor brown ]
      if n = 3 [ set pcolor violet - 2 ]
      if n = 4 [ set pcolor gray + 1 ]
      if n = 5 [ set pcolor black ]
    ]
  ]

  ask patches with [
    pxcor = min-pxcor or
    pxcor = max-pxcor or
    pycor = min-pycor or
    pycor = max-pycor
  ] [
    set tipo-terreno "edificio"
    set pcolor black
  ]
end

; ==========================================
; 4. CREACION DEL JUGADOR
; ==========================================

to crear-jugador [ x y ]
  let objetivo patch x y
  let p-calle min-one-of (patches with [ tipo-terreno = "calle" and not any? turtles-here ]) [ distance objetivo ]

  if p-calle != nobody [
    ask p-calle [
      sprout-jugadores 1 [
        set shape "car"
        set color cyan
        set size 1.5
        set heading 90
        set velocidad 1
      ]
    ]
  ]
end

; ==========================================
; 5. CREACION DEL PUNTO DE EXTRACCION
; ==========================================

to crear-meta [ x y ]

  let objetivo patch x y
  let j one-of jugadores

  let candidatos patches with [
    tipo-terreno = "calle" and
    not any? turtles-here and
    (j = nobody or distance j > 6)
  ]

  if not any? candidatos [
    set candidatos patches with [
      tipo-terreno = "calle" and
      not any? turtles-here
    ]
  ]

  let p-calle min-one-of candidatos [ distance objetivo ]

  if p-calle != nobody [
    ask p-calle [
      sprout-objetos 1 [
        set tipo-obj "meta"
        set shape "flag"
        set color turquoise
        set size 1.8
      ]
    ]
  ]
end

; ==========================================
; 6. CREACION DE PAQUETES Y OBSTACULOS
; ==========================================

to spawn-objetos [ tipo cantidad ]

  let j one-of jugadores

  repeat cantidad [

    let p one-of patches with [
      tipo-terreno = "calle" and
      not any? turtles-here and
      (j = nobody or distance j > 5)
    ]

    if p != nobody [
      ask p [
        sprout-objetos 1 [

          set tipo-obj tipo

          if tipo = "paquete" [
            set shape "box"
            set color yellow
            set size 1.2
          ]

          if tipo = "llave" [
            set shape "key"
            set color magenta
            set size 1.5
          ]

          if tipo = "bloqueo" [
            set shape "x"
            set color orange
            set size 1.5
          ]

          if tipo = "trampa" [
            set shape "target"
            set color red
            set size 1.4
          ]
        ]
      ]
    ]
  ]
end

; ==========================================
; 7. PODERES ESPECIALES
; ==========================================

to spawn-poderes [ cantidad ]

  let j one-of jugadores

  repeat cantidad [

    let p one-of patches with [
      tipo-terreno = "calle" and
      not any? turtles-here and
      (j = nobody or distance j > 5)
    ]

    if p != nobody [
      ask p [
        sprout-objetos 1 [

          set tipo-obj one-of [
            "turbo"
            "reparacion"
            "escudo"
          ]

          if tipo-obj = "turbo" [
            set shape "arrow"
            set color lime
            set size 1.5
          ]

          if tipo-obj = "reparacion" [
            set shape "heart"
            set color green
            set size 1.4
          ]

          if tipo-obj = "escudo" [
            set shape "circle"
            set color sky
            set size 1.5
          ]
        ]
      ]
    ]
  ]
end
; ==========================================
; 8. CREACION DEL TRAFICO CIVIL
; ==========================================

to spawn-trafico [ cantidad vel ]

  repeat cantidad [

    let p one-of patches with [
      tipo-terreno = "calle" and
      not any? turtles-here
    ]

    if p != nobody [
      ask p [
        sprout-traficos 1 [

          set shape "car"
          set color white
          set size 1.2
          set vel-trafico vel
          set heading one-of [0 90 180 270]
        ]
      ]
    ]
  ]
end

; ==========================================
; 9. CREACION DE PATRULLAS
; ==========================================

to spawn-patrullas [ cantidad vel ]

  let j one-of jugadores

  repeat cantidad [

    let p one-of patches with [
      tipo-terreno = "calle" and
      not any? turtles-here and
      (j = nobody or distance j > 10)
    ]

    if p != nobody [
      ask p [
        sprout-patrullas 1 [

          set shape "car"
          set color red
          set size 1.4
          set vel-patrulla vel
          set modo "patrulla"
          set heading one-of [0 90 180 270]
        ]
      ]
    ]
  ]
end

; ==========================================
; 10. BUCLE PRINCIPAL
; ==========================================

to go

  if not juego-activo? [ stop ]

  set tiempo max (list 0 (tiempo - 0.03))

  if ticks-invulnerable > 0 [
    set ticks-invulnerable ticks-invulnerable - 1
  ]

  mover-trafico
  mover-patrullas
  verificar-colisiones
  verificar-estado-juego
  actualizar-apariencia

  tick
  wait 0.03
end

; ==========================================
; 11. MOVIMIENTO DEL JUGADOR
; ==========================================

to mover-jugador [ dir ]

  if not juego-activo? [ stop ]

  let pasos 1
  ask jugadores [
    set heading dir
    set pasos ifelse-value (ticks < turbo-hasta) [ 2 ] [ 1 ]
  ]

  let i 0
  while [ i < pasos and juego-activo? ] [
    let seguir? true

    ask jugadores [
      let sig-patch patch-ahead 1
      ifelse sig-patch != nobody and [ tipo-terreno ] of sig-patch = "calle" [
        let hay-bloqueo? any? ((objetos-on sig-patch) with [
          tipo-obj = "bloqueo"
        ])
        ifelse hay-bloqueo? [
          recibir-danio 5
          set seguir? false
        ] [
          fd 1
        ]
      ] [
        set seguir? false
      ]
    ]

    verificar-colisiones

    if not seguir? [ set i pasos ]
    set i i + 1
  ]

end

to mover-norte
  mover-jugador 0
end

to mover-sur
  mover-jugador 180
end

to mover-izquierda
  mover-jugador 270
end

to mover-derecha
  mover-jugador 90
end
; ==========================================
; 12. MOVIMIENTO DEL TRAFICO
; ==========================================

to mover-trafico

  ask traficos [

    let frente patch-ahead 1

    ifelse frente != nobody and
    [tipo-terreno] of frente = "calle" and
    not any? ((objetos-on frente) with [
      tipo-obj = "bloqueo"
    ])
    [
      fd vel-trafico

      if random 100 < 5 [
        set heading one-of [0 90 180 270]
      ]
    ]
    [
      set heading one-of [0 90 180 270]
    ]
  ]
end

; ==========================================
; 13. INTELIGENCIA ARTIFICIAL POLICIAL
; ==========================================

to mover-patrullas

  let jugador-actual one-of jugadores

  if jugador-actual = nobody [ stop ]

  ask patrullas [

    let distancia distance jugador-actual

    ifelse
    ((nivel >= 3 and distancia < 11) or
    (alerta >= 60 and distancia < 14))
    [
      set modo "persecucion"

      set color ifelse-value
        (ticks mod 6 < 3)
        [red]
        [blue]

      face jugador-actual

      set heading 90 * round (heading / 90)

      let frente patch-ahead 1

      ifelse frente != nobody and
      [tipo-terreno] of frente = "calle" and
      not any? ((objetos-on frente) with [
        tipo-obj = "bloqueo"
      ])
      [
        fd vel-patrulla * 1.25
      ]
      [
        rt one-of [90 -90]
      ]
    ]
    [
      set modo "patrulla"
      set color red

      let frente patch-ahead 1

      ifelse frente != nobody and
      [tipo-terreno] of frente = "calle" and
      not any? ((objetos-on frente) with [
        tipo-obj = "bloqueo"
      ])
      [
        fd vel-patrulla

        if random 100 < 4 [
          set heading one-of [0 90 180 270]
        ]
      ]
      [
        set heading one-of [0 90 180 270]
      ]
    ]
  ]
end

; ==========================================
; 14. COLISIONES Y RECOLECCION
; ==========================================

to verificar-colisiones

  let completar-nivel? false

  ask jugadores [

    ; RECOGER PAQUETES

    let paq one-of objetos-here with [
      tipo-obj = "paquete"
    ]

    if paq != nobody [
      ask paq [ die ]

      set entregas-hechas entregas-hechas + 1
      set puntos puntos + 100
      set alerta min (list 100 (alerta + 15))
    ]

    ; RECOGER LLAVE

    let llav one-of objetos-here with [
      tipo-obj = "llave"
    ]

    if llav != nobody [
      ask llav [ die ]

      set tiene-llave? true
      set puntos puntos + 150
      set alerta min (list 100 (alerta + 20))
    ]

    ; TRAMPAS

    let trmp one-of objetos-here with [
      tipo-obj = "trampa"
    ]

    if trmp != nobody [
      recibir-danio 20
      set alerta min (list 100 (alerta + 25))
      ask trmp [ die ]
    ]

    ; TURBO

    let turbo one-of objetos-here with [
      tipo-obj = "turbo"
    ]

    if turbo != nobody [
      ask turbo [ die ]

      set turbo-hasta ticks + 100
      set puntos puntos + 50
    ]

    ; REPARACION

    let reparacion one-of objetos-here with [
      tipo-obj = "reparacion"
    ]

    if reparacion != nobody [
      ask reparacion [ die ]

      set integridad min (list 100 (integridad + 25))
      set puntos puntos + 50
    ]

    ; ESCUDO

    let escudo one-of objetos-here with [
      tipo-obj = "escudo"
    ]

    if escudo != nobody [
      ask escudo [ die ]

      set escudo-hasta ticks + 100
      set puntos puntos + 50
    ]

    ; CHOQUE CON TRAFICO

    if any? traficos-here [
      recibir-danio 15
    ]

    ; CONTACTO CON PATRULLAS

    if any? patrullas-here [
      recibir-danio 25
      set alerta min (list 100 (alerta + 15))
    ]

    ; PUNTO DE EXTRACCION

    if any? objetos-here with [
      tipo-obj = "meta"
    ] [

      if entregas-hechas >= entregas-meta and
      tiene-llave? [
        set completar-nivel? true
      ]
    ]
  ]

  if completar-nivel? [
    avanzar-nivel
  ]
end

; ==========================================
; 15. RECIBIR DAÑO
; ==========================================

to recibir-danio [ cantidad ]

  if ticks-invulnerable = 0 and
  ticks >= escudo-hasta [

    set integridad max (list 0 (integridad - cantidad))

    set ticks-invulnerable 15
  ]
end

; ==========================================
; 16. AVANZAR DE NIVEL
; ==========================================

to avanzar-nivel

  set puntos puntos + (tiempo * 10) + (integridad * 2)

  ifelse nivel < 5 [

    set estado-juego "MISION COMPLETADA"

    user-message
      (word "¡NIVEL " nivel " COMPLETADO!"
        "\n\nPuntuacion acumulada: " puntos
        "\n\nPreparando el siguiente nivel...")

    cargar-nivel (nivel + 1)

  ]
  [

    set juego-activo? false
    set estado-juego "VICTORIA TOTAL"

    user-message
      (word "¡FUGA TOTAL COMPLETADA!"
        "\n\nVEX HA ESCAPADO DE SECTOR CERO"
        "\n\nPuntuacion final: " puntos
        "\n\n¡FELICITACIONES!")
  ]
end

; ==========================================
; 17. VERIFICAR DERROTA
; ==========================================

to verificar-estado-juego

  if tiempo <= 0 [

    set juego-activo? false
    set estado-juego "DERROTA - TIEMPO AGOTADO"

    user-message
      (word "DERROTA"
        "\n\nSe agoto el tiempo de la mision."
        "\n\nPuntuacion: " puntos)
  ]

  if integridad <= 0 [

    set juego-activo? false
    set estado-juego "DERROTA - VEHICULO DESTRUIDO"

    user-message
      (word "VEHICULO DESTRUIDO"
        "\n\nLa mision ha terminado."
        "\n\nPuntuacion: " puntos)
  ]

  if alerta >= 100 [

    set juego-activo? false
    set estado-juego "DERROTA - ALERTA MAXIMA"

    user-message
      (word "ALERTA MAXIMA"
        "\n\nLa policia ha acorralado a Vex."
        "\n\nPuntuacion: " puntos)
  ]
end

; ==========================================
; 18. APARIENCIA DEL JUGADOR
; ==========================================

to actualizar-apariencia

  ask jugadores [

    ifelse ticks < escudo-hasta [
      set color yellow
    ]
    [
      ifelse ticks < turbo-hasta [
        set color orange
      ]
      [
        ifelse ticks-invulnerable > 0 [
          set color white
        ]
        [
          set color cyan
        ]
      ]
    ]
  ]
end

; ==========================================
; 19. REINICIAR PARTIDA
; ==========================================

to reiniciar-juego
  setup
end

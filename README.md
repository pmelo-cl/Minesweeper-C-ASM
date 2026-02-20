# Minesweeper

Implementación del clásico juego del Buscaminas para terminal, desarrollada en **C** y **ensamblador x86_64 (NASM)**. El código C actúa como capa de E/S y referencia de alto nivel, mientras que toda la lógica del juego está implementada en ensamblador.

---

## Índice

- [Descripción](#descripción)
- [Controles](#controles)
- [Arquitectura](#arquitectura)
- [Requisitos](#requisitos)
- [Compilación y ejecución](#compilación-y-ejecución)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Subrutinas implementadas](#subrutinas-implementadas)
- [Convención de llamada](#convención-de-llamada)

---

## Descripción

El juego se desarrolla en un tablero 9×9 con 20 minas ocultas. El jugador debe marcar todas las minas con la tecla `m` y abrir el resto de casillas con la barra espaciadora sin pisar ninguna mina.

El estado del juego puede ser:

| Valor | Significado |
|-------|-------------|
| `0`   | Salir (ESC pulsado) |
| `1`   | Jugando |
| `2`   | Victoria — todas las minas marcadas y casillas abiertas |
| `3`   | Explosión — se abrió una casilla con mina |

---

## Controles

| Tecla     | Acción                        |
|-----------|-------------------------------|
| `i`       | Mover cursor arriba           |
| `k`       | Mover cursor abajo            |
| `j`       | Mover cursor izquierda        |
| `l`       | Mover cursor derecha          |
| `m`       | Marcar / desmarcar mina       |
| `Espacio` | Abrir casilla                 |
| `ESC`     | Salir del juego               |

---

## Arquitectura

```
BMp2c-es.c          ←──── Código C: E/S, lógica de referencia, main()
     │
     │  llama a subrutinas de ensamblador:
     ▼
BMp2-es.asm         ←──── Ensamblador x86_64: motor del juego
     │
     │  llama a funciones C auxiliares:
     ▼
  gotoxyP2_C        Posicionar cursor en pantalla
  printchP2_C       Mostrar carácter
  getchP2_C         Leer tecla sin eco
  printBoardP2_C    Dibujar tablero
  printMessageP2_C  Mostrar mensaje de resultado
```

La comunicación entre C y ensamblador sigue la **convención System V AMD64 ABI**:
- Parámetros: `rdi`, `rsi`, `rdx`, `rcx`, `r8`, `r9`
- Valor de retorno: `rax`
- Registros preservados por el llamado: `rbx`, `rbp`, `r12`–`r15`

---

## Requisitos

| Herramienta | Versión mínima | Instalación (Debian/Ubuntu)     |
|-------------|----------------|---------------------------------|
| NASM        | 2.14           | `sudo apt install nasm`         |
| GCC         | 7.0            | `sudo apt install gcc`          |
| GDB         | Cualquiera     | `sudo apt install gdb` (opcional) |

> **Sistema operativo:** Linux x86_64 (la convención de llamada y los flags del Makefile son específicos de Linux)

Verificar que todas las herramientas están disponibles:

```bash
make check-tools
```

---

## Compilación y ejecución

```bash
# Compilar
make

# Compilar y ejecutar directamente
make run

# Recompilar desde cero
make re

# Depurar con gdb
make debug

# Limpiar objetos
make clean

# Limpiar objetos y ejecutable
make fclean
```

---

## Estructura del proyecto

```
minesweeper/
├── BMp2c-es.c      # Lógica en C: funciones de E/S y motor de referencia
├── BMp2-es.asm     # Subrutinas en ensamblador x86_64 (motor del juego)
├── Makefile        # Sistema de compilación
└── README.md       # Este archivo
```

---

## Subrutinas implementadas

Todas las subrutinas están implementadas en `BMp.asm` y son llamadas desde `main()` en el código C:

| Subrutina        | Descripción                                                    |
|------------------|----------------------------------------------------------------|
| `countMinesP2`   | Cuenta el total de minas en la matriz `mines`                  |
| `showNumMinesP2` | Muestra el contador de minas restantes en el tablero           |
| `posCursorP2`    | Convierte coordenadas de matriz a posición de pantalla         |
| `showMarkP2`     | Muestra el contenido de una casilla en el tablero              |
| `moveCursorP2`   | Calcula la nueva posición del cursor según la tecla pulsada    |
| `markMineP2`     | Marca o desmarca una mina en la posición actual                |
| `searchMinesP2`  | Abre una casilla y cuenta minas adyacentes (o detona)          |
| `checkEndP2`     | Comprueba si la partida ha finalizado (victoria)               |
| `playP2`         | Bucle principal del juego                                      |

Las subrutinas auxiliares de E/S (`gotoxyP2`, `printchP2`, `getchP2`) están también en el archivo ASM y actúan como wrappers de las funciones C, preservando el estado de los registros.

---

## Convención de llamada

Cada subrutina guarda y restaura los registros que modifica, siguiendo la ABI x86_64. Las funciones C no preservan registros, por lo que los wrappers (`gotoxyP2`, `printchP2`, `getchP2`) hacen push/pop de todos los registros antes y después de cada llamada a C.

Ejemplo de paso de parámetros:

```asm
; searchMinesP2(marks, row, col, mines, state)
; rdi = marks  (puntero a la matriz de marcas)
; rsi = row    (int, 4 bytes → esi)
; rdx = col    (int, 4 bytes → edx)
; rcx = mines  (puntero a la matriz de minas)
; r8w = state  (short, 2 bytes)
; → rax(ax) = state actualizado
```

---

## Autor

**Pau Meló**
<div align="center">

# Minesweeper C + ASM

**Buscaminas de terminal con toda la lógica en ensamblador x86_64**

![C](https://img.shields.io/badge/C-A8B9CC?logo=c&logoColor=black) ![NASM](https://img.shields.io/badge/NASM-x86__64-525252)

</div>

| | |
|:--|:--|
| **Tipo** | Proyecto universitario / bajo nivel |
| **Lenguajes** | C (E/S y referencia) · NASM x86_64 (motor del juego) |
| **Plataforma** | Linux x86_64 |
| **Archivos** | `BMp2c-es.c`, `BMp2-es.asm`, `Makefile` |

## Índice

- [Descripción](#descripción)
- [Controles](#controles)
- [Arquitectura](#arquitectura)
- [Instrucciones](#instrucciones)
- [Subrutinas](#subrutinas-implementadas)
- [Convención de llamada](#convención-de-llamada)

## Descripción

Implementación del Buscaminas para terminal sobre un tablero **9×9 con 20 minas**. El código C actúa como capa de entrada/salida y como motor de referencia; **toda la lógica del juego** (movimiento del cursor, marcado, apertura de casillas, cuenta de minas adyacentes y comprobación de victoria) está escrita en ensamblador x86_64 con NASM.

Estado de la partida:

| Valor | Significado |
|:--:|:--|
| `0` | Salir (ESC) |
| `1` | Jugando |
| `2` | Victoria: todas las minas marcadas y casillas abiertas |
| `3` | Explosión: se abrió una casilla con mina |

## Controles

| Tecla | Acción |
|:--:|:--|
| `i` `k` `j` `l` | Mover el cursor (arriba, abajo, izquierda, derecha) |
| `m` | Marcar / desmarcar mina |
| `Espacio` | Abrir casilla |
| `ESC` | Salir |

## Arquitectura

```
BMp2c-es.c     Código C: E/S, motor de referencia, main()
     │  llama a las subrutinas ASM
     ▼
BMp2-es.asm    Ensamblador x86_64: motor del juego
     │  llama a funciones C auxiliares
     ▼
gotoxyP2_C · printchP2_C · getchP2_C · printBoardP2_C · printMessageP2_C
```

La comunicación C ↔ ASM sigue la **ABI System V AMD64**: parámetros en `rdi, rsi, rdx, rcx, r8, r9`, retorno en `rax` y registros preservados por el llamado `rbx, rbp, r12–r15`.

## Instrucciones

Requisitos: `nasm` ≥ 2.14, `gcc` ≥ 7, `gdb` (opcional) en Linux x86_64.

```bash
make check-tools   # verifica herramientas
make               # compila
make run           # compila y ejecuta
make debug         # depura con gdb
make re            # recompila desde cero
make clean         # borra objetos
make fclean        # borra objetos y ejecutable
```

## Subrutinas implementadas

| Subrutina | Descripción |
|:--|:--|
| `countMinesP2` | Cuenta las minas de la matriz |
| `showNumMinesP2` | Muestra las minas restantes |
| `posCursorP2` | Convierte coordenadas de matriz a posición de pantalla |
| `showMarkP2` | Muestra el contenido de una casilla |
| `moveCursorP2` | Calcula la nueva posición del cursor según la tecla |
| `markMineP2` | Marca o desmarca una mina |
| `searchMinesP2` | Abre una casilla y cuenta minas adyacentes (o detona) |
| `checkEndP2` | Comprueba si se ha ganado |
| `playP2` | Bucle principal |

Los wrappers `gotoxyP2`, `printchP2` y `getchP2` también están en ASM.

## Convención de llamada

Cada subrutina guarda y restaura los registros que modifica. Como las funciones C no preservan todos los registros, los wrappers hacen `push`/`pop` completo antes y después de cada llamada a C.

```asm
; searchMinesP2(marks, row, col, mines, state)
; rdi = marks (puntero)   rsi = row (int)   rdx = col (int)
; rcx = mines (puntero)   r8w = state (short)
; -> ax = estado actualizado
```

## Autoría

**Pau Meló Climent** · [@pmelo-cl](https://github.com/pmelo-cl) · [LinkedIn](https://linkedin.com/in/pau-mel%C3%B3-climent-b6b42b254)

## Licencia

MIT — ver [LICENSE](LICENSE).

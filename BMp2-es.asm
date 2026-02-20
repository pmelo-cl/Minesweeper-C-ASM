;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @file BMp2-es.asm
;; @brief Minesweeper 2.0 — Implementación en ensamblador x86_64 (NASM).
;;
;; Contiene todas las subrutinas del motor del juego del Buscaminas,
;; implementadas en ensamblador x86_64. Son llamadas desde el código C
;; (BMp2c-es.c) y a su vez llaman a funciones auxiliares de C para E/S.
;;
;; Convención de llamada: System V AMD64 ABI
;;   Parámetros de entrada : rdi, rsi, rdx, rcx, r8, r9
;;   Valor de retorno      : rax
;;   Registros preservados : rbx, rbp, r12-r15
;;   Registros volátiles   : rax, rcx, rdx, rsi, rdi, r8-r11
;;
;; IMPORTANTE: Antes de llamar a cualquier función C desde ensamblador,
;; se deben guardar TODOS los registros en uso, ya que las funciones C
;; no preservan el estado de los registros del procesador.
;;
;; Tipos de datos y registros correspondientes:
;;   char  (1 byte)  → al, ah, bl, ..., r15b
;;   short (2 bytes) → ax, bx, ..., r15w
;;   int   (4 bytes) → eax, ebx, ..., r15d
;;   long  (8 bytes) → rax, rbx, ..., r15
;;
;; @author Pau Meló
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

section .note.GNU-stack noalloc noexec nowrite progbits

section .data
    ;; Nombre del desarrollador (cadena terminada en null).
    ;; Exportada como variable global accesible desde C mediante 'extern int developer'.
    developer db "Pau Melo", 0

    ;; Dimensión de la matriz cuadrada del tablero (9x9).
    DIMMATRIX  equ 9

    ;; Número total de casillas del tablero (9*9 = 81).
    SIZEMATRIX equ 81

section .text

;; ── Exportaciones (símbolos accesibles desde C) ───────────────────────────
global developer
global countMinesP2
global showNumMinesP2
global posCursorP2
global showMarkP2
global moveCursorP2
global markMineP2
global searchMinesP2
global checkEndP2
global playP2

;; ── Importaciones (funciones C llamadas desde ensamblador) ────────────────
extern clearScreen_C
extern gotoxyP2_C
extern getchP2_C
extern printchP2_C
extern printBoardP2_C
extern printMessageP2_C


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Posiciona el cursor en pantalla según fila y columna dadas.
;;
;; Llama a gotoxyP2_C preservando todos los registros del procesador,
;; ya que las funciones C no mantienen el estado de los registros.
;;
;; @param rdi(edi) rowScreen — Fila de pantalla donde situar el cursor.
;; @param rsi(esi) colScreen — Columna de pantalla donde situar el cursor.
;;
;; @note Esta subrutina se da implementada. No modificar.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
gotoxyP2:
    push rbp
    mov  rbp, rsp

    ;; Guardar todos los registros (las funciones C no los preservan)
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push r12
    push r13
    push r14
    push r15

    ;; rdi(edi) = rowScreen, rsi(esi) = colScreen  (ya están en los registros correctos)
    call gotoxyP2_C

    ;; Restaurar registros en orden inverso
    pop r15
    pop r14
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax

    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Muestra un carácter en la posición actual del cursor.
;;
;; Llama a printchP2_C preservando todos los registros.
;;
;; @param rdi(dil) c — Carácter a mostrar.
;;
;; @note Esta subrutina se da implementada. No modificar.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
printchP2:
    push rbp
    mov  rbp, rsp

    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push r12
    push r13
    push r14
    push r15

    ;; rdi(dil) = c  (ya está en el registro correcto)
    call printchP2_C

    pop r15
    pop r14
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax

    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Lee una tecla del teclado sin mostrarla en pantalla.
;;
;; Llama a getchP2_C preservando todos los registros excepto rax,
;; que es donde se devuelve el resultado.
;;
;; @return rax(al) — Carácter leído del teclado.
;;
;; @note Esta subrutina se da implementada. No modificar.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
getchP2:
    push rbp
    mov  rbp, rsp

    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push r12
    push r13
    push r14
    push r15

    mov rax, 0
    call getchP2_C          ;; rax(al) = carácter leído

    pop r15
    pop r14
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx

    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Cuenta el número de minas ('*') en la matriz mines.
;;
;; Recorre las 81 casillas de la matriz secuencialmente usando un índice
;; lineal. Incrementa el contador cada vez que encuentra una mina ('*').
;;
;; @param rdi — Dirección base de la matriz mines[9][9].
;; @return rax — Número total de minas encontradas.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
countMinesP2:
    push rbp
    mov  rbp, rsp

    push rbx
    push rcx
    push rdx
    push rsi

    mov rsi, rdi            ;; rsi = dirección base de mines
    mov rcx, 0              ;; rcx = contador de minas
    mov rbx, 0              ;; rbx = índice lineal (0..80)

cm_loop:
    cmp rbx, SIZEMATRIX
    jge cm_end

    mov al, BYTE [rsi + rbx]
    cmp al, '*'
    jne cm_next
    inc rcx                 ;; mina encontrada → incrementar contador

cm_next:
    inc rbx
    jmp cm_loop

cm_end:
    mov rax, rcx            ;; retornar número de minas

    pop rsi
    pop rdx
    pop rcx
    pop rbx
    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Muestra el contador de minas restantes en el tablero.
;;
;; Convierte numMines (0-99) a dos dígitos ASCII (decenas y unidades)
;; y los muestra en las posiciones fijas (fila 3, columnas 40-41).
;; Si las decenas son 0 muestra un espacio en su lugar.
;;
;; @param rdi — numMines: minas pendientes de marcar (se limita a 99 si excede).
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
showNumMinesP2:
    push rbp
    mov  rbp, rsp

    push rax
    push rbx
    push rcx
    push rdx
    push r8
    push r9

    mov rax, rdi            ;; rax = numMines

    cmp rax, 99
    jle snm_convert
    mov rax, 99             ;; limitar a 99

snm_convert:
    mov rdx, 0
    mov rbx, 10
    div rbx                 ;; rax = decenas, rdx = unidades

    mov r8b, al             ;; r8b = decenas
    mov r9b, dl             ;; r9b = unidades

    ;; Convertir decenas a ASCII (espacio si son 0)
    add r8b, '0'
    cmp r8b, '0'
    jne snm_show_tens
    mov r8b, ' '

snm_show_tens:
    mov edi, 3              ;; fila 3
    mov esi, 40             ;; columna 40
    call gotoxyP2

    mov dil, r8b
    call printchP2

    ;; Convertir unidades a ASCII y mostrar
    add r9b, '0'

    mov edi, 3              ;; fila 3
    mov esi, 41             ;; columna 41
    call gotoxyP2

    mov dil, r9b
    call printchP2

snm_end:
    pop r9
    pop r8
    pop rdx
    pop rcx
    pop rbx
    pop rax

    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Posiciona el cursor en el tablero según coordenadas de matriz.
;;
;; Convierte (row, col) de la matriz a posición de pantalla:
;;   rowScreen = row * 2 + 8
;;   colScreen = col * 4 + 7
;;
;; @param rdi(edi) row — Fila en la matriz (0-8).
;; @param rsi(esi) col — Columna en la matriz (0-8).
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
posCursorP2:
    push rbp
    mov  rbp, rsp

    push rax
    push rbx

    ;; rowScreen = row * 2 + 8
    mov eax, edi
    shl eax, 1              ;; * 2
    add eax, 8              ;; + 8

    ;; colScreen = col * 4 + 7
    mov ebx, esi
    shl ebx, 2              ;; * 4
    add ebx, 7              ;; + 7

    mov edi, eax            ;; edi = rowScreen
    mov esi, ebx            ;; esi = colScreen
    call gotoxyP2

    pop rbx
    pop rax
    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Muestra el contenido de marks[row][col] en el tablero.
;;
;; Calcula la posición lineal (row*9 + col), obtiene el carácter de la
;; matriz marks, posiciona el cursor y lo muestra en pantalla.
;;
;; @param rdi       marks — Dirección base de la matriz de marcas.
;; @param rsi(esi)  row   — Fila de la casilla (0-8).
;; @param rdx(edx)  col   — Columna de la casilla (0-8).
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
showMarkP2:
    push rbp
    mov  rbp, rsp

    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9

    mov r8, rdi             ;; r8  = dirección base de marks
    mov r9d, esi            ;; r9d = row
    mov ecx, edx            ;; ecx = col

    ;; Calcular posición lineal: row * DIMMATRIX + col
    mov eax, r9d
    mov ebx, DIMMATRIX
    mul ebx                 ;; eax = row * 9
    add eax, ecx            ;; eax = row*9 + col

    mov dl, BYTE [r8 + rax] ;; dl = carácter en marks[row][col]

    ;; Posicionar cursor en (row, col) del tablero
    mov edi, r9d
    mov esi, ecx
    push rdx
    call posCursorP2
    pop rdx

    ;; Mostrar carácter
    mov dil, dl
    call printchP2

    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax

    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Calcula la nueva posición del cursor según la tecla pulsada.
;;
;; Teclas válidas y su efecto:
;;   'i' → arriba    (row--)
;;   'j' → izquierda (col--)
;;   'k' → abajo     (row++)
;;   'l' → derecha   (col++)
;; No actualiza si el movimiento saldría fuera del tablero (0..DIMMATRIX-1).
;;
;; @param rdi(dil)  c   — Carácter de la tecla pulsada.
;; @param rsi(esi)  row — Fila actual del cursor (0-8).
;; @param rdx(edx)  col — Columna actual del cursor (0-8).
;; @return rax(eax) — Índice lineal: row * DIMMATRIX + col.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
moveCursorP2:
    push rbp
    mov  rbp, rsp

    push rbx

    mov eax, esi            ;; eax = row
    mov ebx, edx            ;; ebx = col

    cmp dil, 'i'
    je  move_up
    cmp dil, 'j'
    je  move_left
    cmp dil, 'k'
    je  move_down
    cmp dil, 'l'
    je  move_right
    jmp mc_end

move_up:
    cmp eax, 0
    jle mc_end
    dec eax
    jmp mc_end

move_left:
    cmp ebx, 0
    jle mc_end
    dec ebx
    jmp mc_end

move_down:
    cmp eax, DIMMATRIX-1
    jge mc_end
    inc eax
    jmp mc_end

move_right:
    cmp ebx, DIMMATRIX-1
    jge mc_end
    inc ebx

mc_end:
    ;; Calcular índice lineal = row * DIMMATRIX + col
    mov edx, DIMMATRIX
    mul edx                 ;; eax = row * 9
    add eax, ebx            ;; eax = row*9 + col

    pop rbx
    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Marca o desmarca una mina en la posición del cursor.
;;
;; Lógica:
;;   - marks[row][col] == ' ' y numMines > 0  →  pone 'M', decrementa numMines.
;;   - marks[row][col] == 'M'                 →  pone ' ', incrementa numMines.
;;   - Cualquier otro valor                   →  no hace nada.
;; Llama a showMarkP2 para reflejar el cambio en pantalla.
;;
;; @param rdi       marks    — Dirección base de la matriz de marcas.
;; @param rsi(esi)  row      — Fila del cursor (0-8).
;; @param rdx(edx)  col      — Columna del cursor (0-8).
;; @param rcx       numMines — Minas pendientes de marcar.
;; @return rax      numMines actualizado.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
markMineP2:
    push rbp
    mov  rbp, rsp

    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11

    mov r8, rdi             ;; r8   = dirección base de marks
    mov r9d, esi            ;; r9d  = row
    mov r10d, edx           ;; r10d = col
    mov r11, rcx            ;; r11  = numMines

    ;; Calcular posición lineal: row * DIMMATRIX + col
    mov eax, r9d
    mov ebx, DIMMATRIX
    mul ebx                 ;; eax = row * 9
    add eax, r10d           ;; eax = row*9 + col
    mov rbx, rax            ;; rbx = índice lineal

    mov cl, BYTE [r8 + rbx] ;; cl = marks[row][col]

    cmp cl, ' '
    je  try_mark_mine
    cmp cl, 'M'
    je  try_unmark_mine
    jmp mm_end              ;; Otro valor → no hacer nada

try_mark_mine:
    cmp r11, 0
    jle mm_end              ;; No quedan minas por marcar
    mov BYTE [r8 + rbx], 'M'
    dec r11
    jmp show_change

try_unmark_mine:
    mov BYTE [r8 + rbx], ' '
    inc r11

show_change:
    mov rdi, r8             ;; marks
    mov esi, r9d            ;; row
    mov edx, r10d           ;; col
    call showMarkP2

mm_end:
    mov rax, r11            ;; retornar numMines actualizado

    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx

    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Abre la casilla (row, col) y comprueba si hay mina.
;;
;; Solo actúa si marks[row][col] == ' ' (casilla cerrada):
;;   - Si mines[row][col] == '*'  →  state = 3 (explosión).
;;   - En caso contrario          →  cuenta minas adyacentes (8 vecinos),
;;                                   guarda el dígito en marks y lo muestra.
;; Utiliza dos bucles anidados (-1..1) para recorrer los 8 vecinos,
;; saltando la casilla central (0,0) y verificando límites del tablero.
;;
;; @param rdi       marks — Dirección base de la matriz de marcas.
;; @param rsi(esi)  row   — Fila del cursor (0-8).
;; @param rdx(edx)  col   — Columna del cursor (0-8).
;; @param rcx       mines — Dirección base de la matriz de minas.
;; @param r8(r8w)   state — Estado actual del juego.
;; @return rax(ax)  state — Estado actualizado (3 si explosión).
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
searchMinesP2:
    push rbp
    mov  rbp, rsp

    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9
    push r10
    push r11
    push r12
    push r13

    mov r12, rdi            ;; r12  = marks
    mov r13, rcx            ;; r13  = mines
    mov r10w, r8w           ;; r10w = state (copia preservada)
    mov r8d, esi            ;; r8d  = row
    mov r9d, edx            ;; r9d  = col

    ;; Calcular posición lineal
    mov eax, r8d
    mov ebx, DIMMATRIX
    mul ebx                 ;; eax = row * 9
    add eax, r9d            ;; eax = row*9 + col
    mov r11, rax            ;; r11 = índice lineal

    ;; Comprobar si la casilla está cerrada
    mov cl, BYTE [r12 + r11]
    cmp cl, ' '
    je  check_mine
    mov ax, r10w            ;; Casilla ya abierta/marcada → retornar state sin cambios
    jmp sm_end

check_mine:
    mov cl, BYTE [r13 + r11]
    cmp cl, '*'
    jne count_adjacent_mines

    mov ax, 3               ;; ¡Explosión! state = 3
    jmp sm_end

count_adjacent_mines:
    mov ebx, 0              ;; ebx = contador de minas adyacentes
    mov ecx, -1             ;; i = -1 (recorre filas vecinas)

adjacent_rows:
    cmp ecx, 1
    jg  end_count

    mov edx, -1             ;; j = -1 (recorre columnas vecinas)

adjacent_cols:
    cmp edx, 1
    jg  next_adjacent_row

    ;; Saltar casilla central (i=0, j=0)
    test ecx, ecx
    jnz check_bounds
    test edx, edx
    jz  next_adjacent_col

check_bounds:
    ;; Calcular fila vecina: row + i
    mov eax, r8d
    add eax, ecx
    cmp eax, 0
    jl  next_adjacent_col
    cmp eax, DIMMATRIX-1
    jg  next_adjacent_col

    ;; Calcular columna vecina: col + j
    mov edi, r9d
    add edi, edx
    cmp edi, 0
    jl  next_adjacent_col
    cmp edi, DIMMATRIX-1
    jg  next_adjacent_col

    ;; Calcular índice lineal del vecino y comprobar mina
    push rcx
    push rdx

    mov edx, eax
    mov eax, edx
    mov ecx, DIMMATRIX
    mul ecx                 ;; eax = (row+i) * 9
    add eax, edi            ;; eax = (row+i)*9 + (col+j)

    mov dl, BYTE [r13 + rax]
    cmp dl, '*'
    jne no_mine
    inc ebx                 ;; incrementar contador de adyacentes

no_mine:
    pop rdx
    pop rcx

next_adjacent_col:
    inc edx
    jmp adjacent_cols

next_adjacent_row:
    inc ecx
    jmp adjacent_rows

end_count:
    ;; Guardar número de minas adyacentes como carácter ASCII en marks
    add bl, '0'
    mov BYTE [r12 + r11], bl

    ;; Mostrar el cambio en pantalla
    mov rdi, r12            ;; marks
    mov esi, r8d            ;; row
    mov edx, r9d            ;; col
    call showMarkP2

    mov ax, r10w            ;; retornar state sin cambios

sm_end:
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx

    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Comprueba si el jugador ha ganado la partida.
;;
;; Condición de victoria:
;;   - numMines == 0  (todas las minas marcadas).
;;   - No hay ningún ' ' en marks (todas las casillas abiertas o marcadas).
;; Si se cumple, devuelve state = 2. En caso contrario devuelve state sin cambios.
;;
;; @param rdi       marks    — Dirección base de la matriz de marcas.
;; @param rsi       numMines — Minas pendientes de marcar.
;; @param rdx(dx)   state    — Estado actual del juego.
;; @return rax(ax)  state    — Estado actualizado (2 si victoria).
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
checkEndP2:
    push rbp
    mov  rbp, rsp

    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push r8
    push r9

    mov ax, dx              ;; ax = state actual
    mov rbx, rdi            ;; rbx = marks
    mov rcx, rsi            ;; rcx = numMines

    ;; Si ya se ha perdido (state=3) o salido (state=0) → no comprobar
    cmp ax, 3
    je  che_end
    cmp ax, 0
    je  che_end

    ;; Si quedan minas por marcar → no ha ganado
    cmp rcx, 0
    jne che_end

    ;; Recorrer marks buscando casillas cerradas (' ')
    mov rdx, 0              ;; rdx = índice lineal

check_spaces_loop:
    cmp rdx, SIZEMATRIX
    jge win_game

    mov al, BYTE [rbx + rdx]
    cmp al, ' '
    je  che_end             ;; Hay casilla cerrada → no ha ganado aún

    inc rdx
    jmp check_spaces_loop

win_game:
    mov ax, 2               ;; state = 2 (victoria)

che_end:
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx

    mov rsp, rbp
    pop rbp
    ret


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; @brief Bucle principal del juego (implementación en ensamblador).
;;
;; Flujo completo:
;;   1. Dibuja el tablero y cuenta las minas.
;;   2. Premark la posición (8,8) como demostración inicial.
;;   3. Bucle while (state == 1):
;;        - Lee tecla pulsada.
;;        - Ejecuta la acción correspondiente (mover/marcar/abrir/salir).
;;        - Comprueba condición de fin de partida.
;;   4. Si state == 3: revela todas las minas en el tablero.
;;   5. Muestra el mensaje de resultado (victoria/derrota/salida).
;;
;; Teclas:
;;   i/j/k/l  → moveCursorP2  (mover cursor)
;;   m        → markMineP2    (marcar/desmarcar mina)
;;   Espacio  → searchMinesP2 (abrir casilla)
;;   ESC (27) → state = 0     (salir)
;;
;; @param rdi marks — Dirección base de la matriz de marcas (se modifica).
;; @param rsi mines — Dirección base de la matriz de minas (solo lectura).
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
playP2:
    push rbp
    mov  rbp, rsp

    push rax
    push rbx
    push rcx
    push rdx
    push rdi
    push rsi
    push r8
    push r9
    push r10
    push r11
    push r12
    push r13
    push r14

    ;; Dibujar tablero (preservar rdi/rsi que se necesitan después)
    push rdi
    push rsi
    call printBoardP2_C
    pop  rsi
    pop  rdi

    mov  r12, rdi           ;; r12 = marks
    mov  r13, rsi           ;; r13 = mines

    ;; numMines = countMinesP2(mines)
    mov  rdi, r13
    call countMinesP2
    mov  r14, rax           ;; r14 = numMines

    ;; Premark (8,8) como demostración inicial
    mov  r10d, 8            ;; row = 8
    mov  r11d, 8            ;; col = 8
    mov  rdi, r12
    mov  esi, r10d
    mov  edx, r11d
    mov  rcx, r14
    call markMineP2
    mov  r14, rax           ;; r14 = numMines actualizado

    ;; showNumMinesP2(numMines)
    mov  rdi, r14
    call showNumMinesP2

    mov  r9w, 1             ;; state = 1 (jugando)
    mov  r10d, 5            ;; row = 5  (posición inicial del cursor)
    mov  r11d, 4            ;; col = 4

;; ── Bucle principal ───────────────────────────────────────────────────────
p_while:
    cmp  r9w, 1
    jne  p_printMessage

    ;; Posicionar cursor en (row, col)
    mov  edi, r10d
    mov  esi, r11d
    call posCursorP2

    ;; Leer tecla
    call getchP2            ;; al = carácter

p_move:
    cmp al, 'i'
    jl  p_mark
    cmp al, 'l'
    jle p_moveCursor

p_mark:
    cmp al, 'm'
    je  p_mineMarker

p_open:
    cmp al, ' '
    je  p_searchMines

p_esc:
    cmp al, 27
    je  p_exit
    jmp p_check

p_moveCursor:
    mov  dil, al            ;; c = tecla pulsada
    mov  esi, r10d          ;; row
    mov  edx, r11d          ;; col
    call moveCursorP2       ;; eax = índice lineal

    mov  edx, 0
    mov  ebx, DIMMATRIX
    div  ebx                ;; eax = row, edx = col
    mov  r10d, eax
    mov  r11d, edx
    jmp  p_check

p_mineMarker:
    mov  rdi, r12           ;; marks
    mov  esi, r10d          ;; row
    mov  edx, r11d          ;; col
    mov  rcx, r14           ;; numMines
    call markMineP2
    mov  r14, rax           ;; numMines actualizado

    mov  rdi, r14
    call showNumMinesP2
    jmp  p_check

p_searchMines:
    mov  rdi, r12           ;; marks
    mov  esi, r10d          ;; row
    mov  edx, r11d          ;; col
    mov  rcx, r13           ;; mines
    mov  r8w, r9w           ;; state
    call searchMinesP2
    mov  r9w, ax
    jmp  p_check

p_exit:
    mov  r9w, 0             ;; state = 0 (salir)

p_check:
    ;; Comprobar condición de victoria
    mov  rdi, r12           ;; marks
    mov  rsi, r14           ;; numMines
    mov  dx,  r9w           ;; state
    call checkEndP2
    mov  r9w, ax

    jmp  p_while

;; ── Fin del bucle — mostrar resultado ────────────────────────────────────
p_printMessage:
    cmp r9w, 3
    jne p_endif1

    ;; Revelar todas las minas si hubo explosión
    mov r10b, 0             ;; row = 0
p_for1:
    cmp r10b, DIMMATRIX
    jge p_endfor1
    mov r11b, 0             ;; col = 0
p_for2:
    cmp r11b, DIMMATRIX
    jge p_endfor2

    mov  rdi, r13           ;; mines
    mov  esi, r10d          ;; row
    mov  edx, r11d          ;; col
    call showMarkP2

    inc r11b
    jmp p_for2
p_endfor2:
    inc r10b
    jmp p_for1
p_endfor1:
p_endif1:

    ;; Mostrar mensaje de resultado
    mov  di, r9w
    call printMessageP2_C

p_end:
    pop r14
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax

    mov rsp, rbp
    pop rbp
    ret
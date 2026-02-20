/**
 * @file BMp2c-es.c
 * @brief Minesweeper 2.0 — Implementación en C del motor del juego.
 *
 * Este archivo contiene la implementación en C de todas las funciones del
 * juego del Buscaminas, así como las declaraciones de las subrutinas
 * equivalentes implementadas en ensamblador x86_64 (BMp2-es.asm).
 *
 * Arquitectura:
 *   - Las funciones C (sufijo _C) son la referencia de alto nivel.
 *   - Las subrutinas de ensamblador (sin sufijo) son llamadas desde main().
 *   - La comunicación C ↔ ensamblador sigue la convención de llamada
 *     System V AMD64 ABI (rdi, rsi, rdx, rcx, r8, r9 para parámetros;
 *     rax para valor de retorno).
 *
 * Tablero 9x9:
 *   - mines[][]: matriz con las minas ('*' = mina, ' ' = libre).
 *   - marks[][]: matriz visible al jugador (' ' = cerrada, 'M' = marcada,
 *                '0'-'8' = abierta con N minas adyacentes).
 *
 * Controles de juego:
 *   - i/j/k/l : mover cursor (arriba/izquierda/abajo/derecha)
 *   - m        : marcar/desmarcar mina
 *   - Espacio  : abrir casilla
 *   - ESC      : salir
 *
 * @author Pau Meló
 */

#include <stdio.h>
#include <termios.h>    /* termios, TCSANOW, ECHO, ICANON */
#include <unistd.h>     /* STDIN_FILENO */

/* ── Constantes ─────────────────────────────────────────────────────────── */

/** Dimensión de la matriz cuadrada del tablero (filas = columnas). */
#define DIMMATRIX   9

/** Número total de casillas del tablero (DIMMATRIX²). */
#define SIZEMATRIX  (DIMMATRIX * DIMMATRIX)


/* ── Variables globales externas (definidas en ensamblador) ─────────────── */

/**
 * Nombre del desarrollador, declarado en la sección .data del archivo .asm.
 * Se usa para mostrarlo en el encabezado del tablero.
 */
extern int developer;


/* ── Prototipos de funciones C internas ─────────────────────────────────── */

void  clearScreen_C(void);
void  gotoxyP2_C(int rowScreen, int colScreen);
void  printchP2_C(char c);
char  getchP2_C(void);

void  printBoardP2_C(void);

long  countMinesP2_C(char mines[DIMMATRIX][DIMMATRIX]);
void  showNumMinesP2_C(long numMines);
void  posCursorP2_C(int row, int col);
void  showMarkP2_C(char marks[DIMMATRIX][DIMMATRIX], int row, int col);
int   moveCursorP2_C(char c, int row, int col);
long  markMineP2_C(char marks[DIMMATRIX][DIMMATRIX], int row, int col, long numMines);
short searchMinesP2_C(char marks[DIMMATRIX][DIMMATRIX], int row, int col,
                      char mines[DIMMATRIX][DIMMATRIX], short state);
short checkEndP2_C(char marks[DIMMATRIX][DIMMATRIX], long numMines, short state);

void  printMessageP2_C(short state);
void  playP2_C(char marks[DIMMATRIX][DIMMATRIX], char mines[DIMMATRIX][DIMMATRIX]);


/* ── Prototipos de subrutinas de ensamblador ────────────────────────────── */

long  countMinesP2(char mines[DIMMATRIX][DIMMATRIX]);
void  showNumMinesP2(long numMines);
void  posCursorP2(int row, int col);
void  showMarkP2(char marks[DIMMATRIX][DIMMATRIX], int row, int col);
int   moveCursorP2(char c, int row, int col);
long  markMineP2(char marks[DIMMATRIX][DIMMATRIX], int row, int col, long numMines);
char  searchMinesP2(char marks[DIMMATRIX][DIMMATRIX], int row, int col,
                    char mines[DIMMATRIX][DIMMATRIX], char state);
short checkEndP2(char marks[DIMMATRIX][DIMMATRIX], long numMines, short state);
void  playP2(char marks[DIMMATRIX][DIMMATRIX], char mines[DIMMATRIX][DIMMATRIX]);


/* ══════════════════════════════════════════════════════════════════════════
 * FUNCIONES DE E/S BÁSICAS
 * ══════════════════════════════════════════════════════════════════════════ */

/**
 * @brief Limpia la pantalla del terminal usando secuencia de escape ANSI.
 */
void clearScreen_C(void) {
    printf("\x1B[2J");
}


/**
 * @brief Posiciona el cursor en una fila y columna de la pantalla.
 *
 * Usa la secuencia de escape ANSI CSI <row>;<col>H.
 *
 * @param rowScreen Fila de la pantalla (1 = primera fila).
 * @param colScreen Columna de la pantalla (1 = primera columna).
 *
 * @note Equivalente ensamblador: gotoxyP2 (preserva registros del procesador).
 *       Convención: rdi(edi)=rowScreen, rsi(esi)=colScreen.
 */
void gotoxyP2_C(int rowScreen, int colScreen) {
    printf("\x1B[%d;%dH", rowScreen, colScreen);
}


/**
 * @brief Muestra un carácter en la posición actual del cursor.
 *
 * @param c Carácter a mostrar.
 *
 * @note Equivalente ensamblador: printchP2 (preserva registros).
 *       Convención: rdi(dil)=c.
 */
void printchP2_C(char c) {
    printf("%c", c);
}


/**
 * @brief Lee una tecla del teclado sin eco en pantalla.
 *
 * Configura el terminal en modo raw (sin buffering de línea ni eco),
 * lee un carácter y restaura la configuración original.
 *
 * @return El carácter leído del teclado.
 *
 * @note Equivalente ensamblador: getchP2 (preserva registros).
 *       Convención de retorno: rax(al)=carácter leído.
 */
char getchP2_C(void) {
    int c;
    static struct termios oldt, newt;

    /* Guardar configuración actual del terminal */
    tcgetattr(STDIN_FILENO, &oldt);
    newt = oldt;

    /* Desactivar buffering de línea (~ICANON) y eco (~ECHO) */
    newt.c_lflag &= ~(ICANON | ECHO);
    tcsetattr(STDIN_FILENO, TCSANOW, &newt);

    /* Leer un carácter */
    c = getchar();

    /* Restaurar configuración original */
    tcsetattr(STDIN_FILENO, TCSANOW, &oldt);

    return (char)c;
}


/* ══════════════════════════════════════════════════════════════════════════
 * FUNCIONES DE PRESENTACIÓN DEL TABLERO
 * ══════════════════════════════════════════════════════════════════════════ */

/**
 * @brief Dibuja el tablero completo del juego en pantalla.
 *
 * Muestra una cuadrícula 9x9 con etiquetas de filas (0-8) y columnas (0-8),
 * y una leyenda de controles en la parte inferior.
 */
void printBoardP2_C(void) {
    gotoxyP2_C(1, 1);
    printf(" _________________________________________ \n");   /* 01 */
    printf("|                     |                   |\n");   /* 02 */
    printf("|    MINESWEEPER 2.0  | Mines to Mark: __ |\n");   /* 03 */
    printf("|_____________________|___________________|\n");   /* 04 */
    printf("|                                         |\n");   /* 05 */
    printf("|     0   1   2   3   4   5   6   7   8   |\n");   /* 06 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 07 */
    printf("| 0 |   |   |   |   |   |   |   |   |   | |\n");   /* 08 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 09 */
    printf("| 1 |   |   |   |   |   |   |   |   |   | |\n");   /* 10 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 11 */
    printf("| 2 |   |   |   |   |   |   |   |   |   | |\n");   /* 12 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 13 */
    printf("| 3 |   |   |   |   |   |   |   |   |   | |\n");   /* 14 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 15 */
    printf("| 4 |   |   |   |   |   |   |   |   |   | |\n");   /* 16 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 17 */
    printf("| 5 |   |   |   |   |   |   |   |   |   | |\n");   /* 18 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 19 */
    printf("| 6 |   |   |   |   |   |   |   |   |   | |\n");   /* 20 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 21 */
    printf("| 7 |   |   |   |   |   |   |   |   |   | |\n");   /* 22 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 23 */
    printf("| 8 |   |   |   |   |   |   |   |   |   | |\n");   /* 24 */
    printf("|   +---+---+---+---+---+---+---+---+---+ |\n");   /* 25 */
    printf("|_________________________________________|\n");    /* 26 */
    printf("|                                         |\n");    /* 27 */
    printf("|  (m)Mark Mine   (Space)Open  (ESC)Exit  |\n");   /* 28 */
    printf("|  (i)Up   (j)Left   (k)Down   (l)Right   |\n");   /* 29 */
    printf("|_________________________________________|\n");    /* 30 */
}


/* ══════════════════════════════════════════════════════════════════════════
 * LÓGICA DEL JUEGO
 * ══════════════════════════════════════════════════════════════════════════ */

/**
 * @brief Cuenta el número de minas ('*') en la matriz mines.
 *
 * Recorre todas las casillas de la matriz y suma las que contienen '*'.
 *
 * @param mines Matriz 9x9 con la distribución de minas.
 * @return Número total de minas encontradas.
 *
 * @note Equivalente ensamblador: countMinesP2.
 *       Convención: rdi=mines → rax=numMines.
 */
long countMinesP2_C(char mines[DIMMATRIX][DIMMATRIX]) {
    int i, j;
    long numMines = 0;

    for (i = 0; i < DIMMATRIX; i++) {
        for (j = 0; j < DIMMATRIX; j++) {
            if (mines[i][j] == '*') numMines++;
        }
    }
    return numMines;
}


/**
 * @brief Muestra el contador de minas restantes en el tablero.
 *
 * Convierte numMines (0-99) a dos dígitos ASCII y los muestra en la
 * posición fija (fila 3, columnas 40-41). Si las decenas son 0, muestra
 * un espacio en su lugar.
 *
 * @param numMines Número de minas pendientes de marcar (0-99).
 *                 Si es mayor de 99 se limita a 99.
 *
 * @note Equivalente ensamblador: showNumMinesP2.
 *       Convención: rdi=numMines (no hay retorno).
 */
void showNumMinesP2_C(long numMines) {
    long tens, units;
    char charac;

    if (numMines > 99) numMines = 99;

    tens  = numMines / 10;
    units = numMines % 10;

    /* Mostrar decenas (o espacio si son 0) */
    charac = (tens > 0) ? (char)tens + '0' : ' ';
    gotoxyP2_C(3, 40);
    printchP2_C(charac);

    /* Mostrar unidades */
    charac = (char)units + '0';
    gotoxyP2_C(3, 41);
    printchP2_C(charac);
}


/**
 * @brief Posiciona el cursor en el tablero según la fila y columna de la matriz.
 *
 * Convierte coordenadas de matriz (0-8, 0-8) a coordenadas de pantalla
 * usando las fórmulas:
 *   rowScreen = row * 2 + 8
 *   colScreen = col * 4 + 7
 *
 * @param row Fila en la matriz (0-8).
 * @param col Columna en la matriz (0-8).
 *
 * @note Equivalente ensamblador: posCursorP2.
 *       Convención: rdi(edi)=row, rsi(esi)=col.
 */
void posCursorP2_C(int row, int col) {
    int rowScreen = (row * 2) + 8;
    int colScreen = (col * 4) + 7;
    gotoxyP2_C(rowScreen, colScreen);
}


/**
 * @brief Muestra el contenido de marks[row][col] en la posición del tablero.
 *
 * Posiciona el cursor en la celda (row, col) del tablero y muestra el
 * carácter correspondiente de la matriz marks.
 *
 * @param marks Matriz 9x9 de marcas del jugador.
 * @param row   Fila de la casilla a mostrar (0-8).
 * @param col   Columna de la casilla a mostrar (0-8).
 *
 * @note Equivalente ensamblador: showMarkP2.
 *       Convención: rdi=marks, rsi(esi)=row, rdx(edx)=col.
 */
void showMarkP2_C(char marks[DIMMATRIX][DIMMATRIX], int row, int col) {
    posCursorP2_C(row, col);
    printchP2_C(marks[row][col]);
}


/**
 * @brief Calcula la nueva posición del cursor según la tecla pulsada.
 *
 * Teclas válidas: i (arriba), j (izquierda), k (abajo), l (derecha).
 * No actualiza la posición si el movimiento saldría fuera del tablero.
 *
 * @param c   Carácter leído del teclado ('i', 'j', 'k' o 'l').
 * @param row Fila actual del cursor (0-8).
 * @param col Columna actual del cursor (0-8).
 * @return Índice lineal de la nueva posición: row * DIMMATRIX + col.
 *
 * @note Equivalente ensamblador: moveCursorP2.
 *       Convención: rdi(dil)=c, rsi(esi)=row, rdx(edx)=col → rax(eax)=index.
 */
int moveCursorP2_C(char c, int row, int col) {
    switch (c) {
        case 'i': if (row > 0)            row--; break; /* Arriba    */
        case 'j': if (col > 0)            col--; break; /* Izquierda */
        case 'k': if (row < DIMMATRIX-1)  row++; break; /* Abajo     */
        case 'l': if (col < DIMMATRIX-1)  col++; break; /* Derecha   */
    }
    return row * DIMMATRIX + col;
}


/**
 * @brief Marca o desmarca una mina en la posición del cursor.
 *
 * Lógica:
 *   - Si marks[row][col] == ' ' y quedan minas por marcar (numMines > 0):
 *       pone 'M' y decrementa numMines.
 *   - Si marks[row][col] == 'M':
 *       pone ' ' e incrementa numMines.
 *   - En cualquier otro caso: no hace nada.
 * Después actualiza la pantalla llamando a showMarkP2_C.
 *
 * @param marks    Matriz 9x9 de marcas del jugador (se modifica).
 * @param row      Fila del cursor (0-8).
 * @param col      Columna del cursor (0-8).
 * @param numMines Número actual de minas pendientes de marcar.
 * @return Nuevo valor de numMines tras la operación.
 *
 * @note Equivalente ensamblador: markMineP2.
 *       Convención: rdi=marks, rsi(esi)=row, rdx(edx)=col, rcx=numMines → rax=numMines.
 */
long markMineP2_C(char marks[DIMMATRIX][DIMMATRIX], int row, int col, long numMines) {
    if (marks[row][col] == ' ' && numMines > 0) {
        marks[row][col] = 'M';
        numMines--;
    } else if (marks[row][col] == 'M') {
        marks[row][col] = ' ';
        numMines++;
    }
    showMarkP2_C(marks, row, col);
    return numMines;
}


/**
 * @brief Abre la casilla (row, col) y comprueba si hay mina.
 *
 * Solo actúa si marks[row][col] == ' ' (casilla cerrada):
 *   - Si mines[row][col] == '*': explosión → state = 3.
 *   - En caso contrario: cuenta las minas en las 8 casillas adyacentes,
 *     guarda el dígito en marks[row][col] y lo muestra en pantalla.
 * Si la casilla ya está abierta o marcada ('M'), no hace nada.
 *
 * @param marks Matriz 9x9 de marcas del jugador (se modifica).
 * @param row   Fila del cursor (0-8).
 * @param col   Columna del cursor (0-8).
 * @param mines Matriz 9x9 de minas (solo lectura).
 * @param state Estado actual del juego.
 * @return Estado del juego actualizado (3 si explosión, sin cambio en otro caso).
 *
 * @note Equivalente ensamblador: searchMinesP2.
 *       Convención: rdi=marks, rsi(esi)=row, rdx(edx)=col,
 *                   rcx=mines, r8(r8w)=state → rax(ax)=state.
 */
short searchMinesP2_C(char marks[DIMMATRIX][DIMMATRIX], int row, int col,
                      char mines[DIMMATRIX][DIMMATRIX], short state) {
    int neighbors = 0;

    if (marks[row][col] != ' ') return state; /* Casilla ya abierta o marcada */

    if (mines[row][col] != ' ') {
        return 3; /* Explosión */
    }

    /* Contar minas en las 8 casillas adyacentes */
    if (row > 0) {
        if (col > 0          && mines[row-1][col-1] == '*') neighbors++; /* ↖ */
        if (                    mines[row-1][col]   == '*') neighbors++; /* ↑ */
        if (col < DIMMATRIX-1 && mines[row-1][col+1] == '*') neighbors++; /* ↗ */
    }
    if (col > 0          && mines[row][col-1] == '*') neighbors++; /* ← */
    if (col < DIMMATRIX-1 && mines[row][col+1] == '*') neighbors++; /* → */
    if (row < DIMMATRIX-1) {
        if (col > 0          && mines[row+1][col-1] == '*') neighbors++; /* ↙ */
        if (                    mines[row+1][col]   == '*') neighbors++; /* ↓ */
        if (col < DIMMATRIX-1 && mines[row+1][col+1] == '*') neighbors++; /* ↘ */
    }

    marks[row][col] = (char)(neighbors + '0');
    showMarkP2_C(marks, row, col);

    return state;
}


/**
 * @brief Comprueba si el jugador ha ganado la partida.
 *
 * Condición de victoria:
 *   - numMines == 0 (todas las minas marcadas).
 *   - No queda ningún espacio ' ' en marks (todas las casillas abiertas o marcadas).
 * Si se cumple, devuelve state = 2 (victoria).
 *
 * @param marks    Matriz 9x9 de marcas del jugador.
 * @param numMines Número de minas pendientes de marcar.
 * @param state    Estado actual del juego.
 * @return Estado actualizado (2 si victoria, sin cambio en otro caso).
 *
 * @note Equivalente ensamblador: checkEndP2.
 *       Convención: rdi=marks, rsi=numMines, rdx(dx)=state → rax(ax)=state.
 */
short checkEndP2_C(char marks[DIMMATRIX][DIMMATRIX], long numMines, short state) {
    int i, j;
    short notOpenMarks = 0;

    if (numMines != 0) return state;

    for (i = 0; i < DIMMATRIX; i++) {
        for (j = 0; j < DIMMATRIX; j++) {
            if (marks[i][j] == ' ') notOpenMarks++;
        }
    }

    if (notOpenMarks == 0) state = 2;

    return state;
}


/**
 * @brief Muestra el mensaje de resultado al finalizar la partida.
 *
 * Mensajes según el estado:
 *   - 0: EXIT (el jugador pulsó ESC).
 *   - 2: YOU WIN!
 *   - 3: BOOOM!!! (explosión).
 * Después espera que el jugador pulse una tecla.
 *
 * @param state Estado final del juego (0, 2 o 3).
 *
 * @note Esta función es llamada tanto desde C como desde ensamblador.
 *       Convención: rdi(dil)=state.
 */
void printMessageP2_C(short state) {
    gotoxyP2_C(32, 14);

    switch (state) {
        case 0: printf("<<<< EXIT: ESC >>>>"); break;
        case 2: printf("++++ YOU WIN ! ++++"); break;
        case 3: printf("---- BOOOM !!! ----"); break;
    }

    getchP2_C();
}


/**
 * @brief Bucle principal del juego (implementación en C).
 *
 * Flujo completo:
 *   1. Dibuja el tablero y cuenta las minas iniciales.
 *   2. Premark una mina en (8,8) como demostración.
 *   3. Bucle while (state == 1):
 *        - Lee tecla y ejecuta la acción correspondiente.
 *        - Comprueba si la partida ha terminado.
 *   4. Si state == 3: revela todas las minas.
 *   5. Muestra el mensaje de resultado.
 *
 * @param marks Matriz 9x9 de marcas del jugador (se modifica).
 * @param mines Matriz 9x9 con la distribución de minas (solo lectura).
 *
 * @note Equivalente ensamblador: playP2.
 *       Convención: rdi=marks, rsi=mines.
 */
void playP2_C(char marks[DIMMATRIX][DIMMATRIX], char mines[DIMMATRIX][DIMMATRIX]) {
    long  numMines;
    short state;
    int   row, col;
    char  charac;
    int   indexMat;

    printBoardP2_C();
    numMines = countMinesP2_C(mines);

    /* Marcar posición inicial (8,8) como demostración */
    row = 8; col = 8;
    numMines = markMineP2_C(marks, row, col, numMines);
    showNumMinesP2_C(numMines);

    state = 1;
    row   = 5;
    col   = 4;

    while (state == 1) {
        posCursorP2_C(row, col);
        charac = getchP2_C();

        if (charac >= 'i' && charac <= 'l') {
            indexMat = moveCursorP2_C(charac, row, col);
            row = indexMat / DIMMATRIX;
            col = indexMat % DIMMATRIX;
        }
        if (charac == 'm') {
            numMines = markMineP2_C(marks, row, col, numMines);
            showNumMinesP2_C(numMines);
        }
        if (charac == ' ') {
            state = searchMinesP2_C(marks, row, col, mines, state);
        }
        if (charac == 27) { /* ESC */
            state = 0;
        }

        state = checkEndP2_C(marks, numMines, state);
    }

    /* Revelar todas las minas si hubo explosión */
    if (state == 3) {
        for (row = 0; row < DIMMATRIX; row++) {
            for (col = 0; col < DIMMATRIX; col++) {
                showMarkP2_C(mines, row, col);
            }
        }
    }

    printMessageP2_C(state);
}


/* ══════════════════════════════════════════════════════════════════════════
 * PROGRAMA PRINCIPAL
 * ══════════════════════════════════════════════════════════════════════════ */

/**
 * @brief Punto de entrada del programa.
 *
 * Inicializa las matrices del juego y lanza la partida llamando a la
 * subrutina de ensamblador playP2, que implementa el bucle principal
 * del buscaminas.
 *
 * Distribución de minas (20 en total):
 * @code
 *   . . . . . . . . .
 *   . * . . . . . . .
 *   . . . . . . . . .
 *   . . . * . * . . .
 *   . * * * * * * * .
 *   . . . * . * . . .
 *   . * * * * * * . .
 *   . . . * . . . . .
 *   . . . . . . . . *
 * @endcode
 *
 * @return 0 al salir correctamente.
 */
int main(void) {
    int row, col;

    /* Distribución de minas: '*' = mina, ' ' = casilla libre */
    char mines[DIMMATRIX][DIMMATRIX] = {
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', '*', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', '*', ' ', '*', ' ', ' ', ' '},
        {' ', '*', '*', '*', '*', '*', '*', '*', ' '},
        {' ', ' ', ' ', '*', ' ', '*', ' ', ' ', ' '},
        {' ', '*', '*', '*', '*', '*', '*', ' ', ' '},
        {' ', ' ', ' ', '*', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', '*'}
    };

    /* Tablero visible: todas las casillas cerradas al inicio */
    char marks[DIMMATRIX][DIMMATRIX] = {
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '},
        {' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '}
    };

    /* Resetear marks por si el jugador vuelve a jugar */
    for (row = 0; row < DIMMATRIX; row++) {
        for (col = 0; col < DIMMATRIX; col++) {
            marks[row][col] = ' ';
        }
    }

    /* Lanzar juego mediante la subrutina de ensamblador */
    playP2(marks, mines);

    printf("\n\n");
    return 0;
}
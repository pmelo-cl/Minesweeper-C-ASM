# ══════════════════════════════════════════════════════════════════════════
# Makefile — Minesweeper 2.0 (C + x86_64 Assembly)
# ══════════════════════════════════════════════════════════════════════════
#
# Uso rápido:
#   make          → compilar
#   make run      → compilar y ejecutar
#   make clean    → eliminar objetos
#   make fclean   → eliminar objetos y ejecutable
#   make re       → recompilar desde cero
#   make debug    → depurar con gdb
#   make help     → mostrar esta ayuda
#
# Requisitos:
#   nasm  >= 2.14  (ensamblador x86_64)
#   gcc   >= 7.0   (compilador C)
#   gdb            (opcional, para depuración)
# ══════════════════════════════════════════════════════════════════════════

# ── Herramientas ──────────────────────────────────────────────────────────
ASM     = nasm
CC      = gcc

# ── Flags ─────────────────────────────────────────────────────────────────
#   -f elf64                   : formato ELF 64 bits (Linux)
#   -g                         : información de depuración (DWARF)
ASMFLAGS = -f elf64 -g

#   -no-pie                    : deshabilitar Position Independent Executable
#                                (necesario para mezclar C y ASM con direcciones fijas)
#   -mincoming-stack-boundary=3: alinea la pila a 8 bytes en lugar de 16
#                                (compatibilidad con la convención de llamada del ASM)
#   -g                         : información de depuración
#   -Wall                      : activar advertencias del compilador
CFLAGS  = -no-pie -mincoming-stack-boundary=3 -g -Wall -Wextra -Werror

# ── Archivos ──────────────────────────────────────────────────────────────
TARGET  = minesweeper
SRC_C   = BMp2c-es.c
SRC_ASM = BMp2-es.asm
OBJ_C   = BMp2c-es.o
OBJ_ASM = BMp2-es.o
OBJS    = $(OBJ_ASM) $(OBJ_C)

# ══════════════════════════════════════════════════════════════════════════
# TARGETS PRINCIPALES
# ══════════════════════════════════════════════════════════════════════════

.DEFAULT_GOAL := all

## all: Compilar el proyecto completo (por defecto).
all: $(TARGET)

## Enlazar los objetos C y ASM en el ejecutable final.
$(TARGET): $(OBJS)
	@echo "[ LINK ] $(OBJS) → $(TARGET)"
	$(CC) $(CFLAGS) -o $(TARGET) $(OBJS)
	@echo "[ OK   ] Ejecutable generado: ./$(TARGET)"

## Compilar el código C.
$(OBJ_C): $(SRC_C)
	@echo "[ CC   ] $(SRC_C) → $(OBJ_C)"
	$(CC) $(CFLAGS) -c $(SRC_C) -o $(OBJ_C)

## Ensamblar el código x86_64.
$(OBJ_ASM): $(SRC_ASM)
	@echo "[ ASM  ] $(SRC_ASM) → $(OBJ_ASM)"
	$(ASM) $(ASMFLAGS) $(SRC_ASM) -o $(OBJ_ASM)

# ══════════════════════════════════════════════════════════════════════════
# TARGETS DE LIMPIEZA
# ══════════════════════════════════════════════════════════════════════════

## clean: Eliminar archivos objeto generados.
clean:
	@echo "[ RM   ] Eliminando objetos..."
	rm -f $(OBJS)

## fclean: Eliminar objetos y ejecutable.
fclean: clean
	@echo "[ RM   ] Eliminando ejecutable..."
	rm -f $(TARGET)

## re: Recompilar todo desde cero.
re: fclean all

# ══════════════════════════════════════════════════════════════════════════
# TARGETS DE EJECUCIÓN Y DEPURACIÓN
# ══════════════════════════════════════════════════════════════════════════

## run: Compilar (si es necesario) y ejecutar el juego.
run: $(TARGET)
	@echo "[ RUN  ] Iniciando $(TARGET)..."
	./$(TARGET)

## debug: Compilar y abrir el depurador gdb.
debug: $(TARGET)
	@echo "[ GDB  ] Iniciando depuración..."
	gdb -q ./$(TARGET)

## valgrind: Comprobar fugas de memoria (requiere valgrind instalado).
valgrind: $(TARGET)
	@echo "[ VAL  ] Analizando memoria..."
	valgrind --leak-check=full --track-origins=yes ./$(TARGET)

# ══════════════════════════════════════════════════════════════════════════
# UTILIDADES
# ══════════════════════════════════════════════════════════════════════════

## check-tools: Verificar que las herramientas necesarias están instaladas.
check-tools:
	@echo "Verificando herramientas necesarias..."
	@which $(ASM) > /dev/null 2>&1 \
		&& echo "  [OK] nasm: $$($(ASM) --version | head -1)" \
		|| echo "  [!!] nasm no encontrado — instalar con: sudo apt install nasm"
	@which $(CC) > /dev/null 2>&1 \
		&& echo "  [OK] gcc:  $$($(CC) --version | head -1)" \
		|| echo "  [!!] gcc no encontrado  — instalar con: sudo apt install gcc"
	@which gdb > /dev/null 2>&1 \
		&& echo "  [OK] gdb:  $$(gdb --version | head -1)" \
		|| echo "  [--] gdb no encontrado  — instalar con: sudo apt install gdb (opcional)"

## help: Mostrar ayuda de todos los targets disponibles.
help:
	@echo ""
	@echo "  Minesweeper 2.0 — C + x86_64 Assembly"
	@echo "  ══════════════════════════════════════"
	@echo ""
	@echo "  Targets:"
	@echo "    make              Compilar el proyecto"
	@echo "    make run          Compilar y ejecutar"
	@echo "    make clean        Eliminar archivos objeto"
	@echo "    make fclean       Eliminar objetos y ejecutable"
	@echo "    make re           Recompilar desde cero"
	@echo "    make debug        Compilar y depurar con gdb"
	@echo "    make valgrind     Analizar memoria con valgrind"
	@echo "    make check-tools  Verificar herramientas instaladas"
	@echo "    make help         Mostrar esta ayuda"
	@echo ""
	@echo "  Archivos fuente:"
	@echo "    $(SRC_C)   — Lógica del juego en C"
	@echo "    $(SRC_ASM)  — Subrutinas en ensamblador x86_64"
	@echo ""

# ── Declarar targets que no generan archivos ──────────────────────────────
.PHONY: all clean fclean re run debug valgrind check-tools help
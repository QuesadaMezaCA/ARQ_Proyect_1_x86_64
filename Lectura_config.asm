%include "Linux64.inc"
;al es los ultimos 8 bits de rax
;bl es los ultimos 8 bits de rbx

global _start

section .data
	filename db "configuration.ini",0

	buffer times 256 db 0 ;asumo que hay 128 bytes en el archivo y eso voy a ir a leer

	barra times 4 db 0 ;el caracter de barra negra es un utf-8 que puede ser de 4 bytes
	color  db '0','0','0' ;estos pueden ser 0-255 asi que leo cada uno de esos como un byte y luego se lo paso
	color_f  db '0','0','0' ;al esc_seq para cambiar los colores de consola de comando
	esc_seq times 20 db 0 ;la secuencia de escape se usa para que la consola de comandos interprete un codigo y cambie los colores
section .text

_start:
	;abrir archivo
	mov rax, SYS_OPEN
	lea rdi, [rel filename]
	mov rsi, 0
	mov rdx, 0
	syscall
	mov r12, rax

.leer_contenido:
	;hay que leer cada linea de larchivo, buscar el ':' y guardar  el valor de la derecha para la configuracion
	mov rax, 0	;preparamos leer los bytes que tiene el archivo
	mov rdi, r12	;este es el file descriptor 
	lea rsi, [rel buffer]
	mov rdx, 128 ;maxima cantidad de bytes que vamos a leer
	syscall ;una vez se hace syscall, en rax se sobreescribe el 0 y se guarda cuantos bytes hay

	xor rcx, rcx ;rcx = 0 para usarlo como contador
	
.buscar_dos_puntos_1:
	mov al, [buffer+rcx] ;con esto vamos a recorrer el buffer que contiene la informacion de configuracion.ini
	cmp al, ':' 	
	je .encontro_1	;si ya lo encontramos, no hay que seguir buscandolo

	inc rcx ; si no lo hemos encontrado, vamos al siguiente byte
	jmp .buscar_dos_puntos_1 ;volvemos a empezar el ciclo de busqueda

.encontro_1:
	inc rcx	;ok, ya encontro : entonces el siguiente valor debe ser un caracter
	mov al, [buffer+rcx]
	mov [barra], al
	xor rdx, rdx
.leer_barra:
;el siguiente dato importante esta en la siguiente linea, vamos a la siguiente linea primero que nada
	cmp rdx, 4
	je .listo_barra ;si ya leimos 4 bytes, ya terminamos de fijo
	mov al, [buffer+rcx] ;con el offset aqui y de barra+rdx nos aseguramos de que nunca reescribimos los bytes que almacenamos temporalmente con al
	cmp al, 10 ;10 es 0A que es el valor del comando para siguiente linea
	je .listo_barra ;si ya termino la linea, toca ver el color del caracter
	mov [barra+rdx], al
	inc rcx ;si no, seguimos buscando a ver donde esta la siguiente linea
	inc rdx
	jmp .leer_barra

.listo_barra:
	inc rcx; si ya encontramos el 0A, vamos pa la siguiente linea

.buscar_dos_puntos_2:
	mov al, [buffer+rcx]
	cmp al, ':' 
	je .encontro_2
	inc rcx
	jmp .buscar_dos_puntos_2

.encontro_2:
	inc rcx ;si ya encontramos el : los siguientes 3 bytes podrian ser de numeros, el primero fijo, los otros quiza
	xor rdx, rdx
.maybe_dos_digitos_1:
	mov al, [buffer+rcx] 
	cmp al, 10 ;si al volver a este loop, encontramos la \newline, saltamos
	je .listo_color_1
	cmp bl, 0 ;si esta vacio, tambien saltamos
	je .listo_color_1
	mov [color+rcx], al
	inc rcx
	inc rdx
	jmp .maybe_dos_digitos_1;tenemos que ver si hay otro digito y si si, sumarlo

.listo_color_1:
	;si son menos de 3 bytes, toca rellenar con 0 a la izquierda para luego poder cambiar color con esc_seq
	cmp rdx, 3
	je .buscar_dos_puntos_3
	mov ecx, 3

.rellenar_color:
	cmp ecx, edx
	je .buscar_dos_puntos_3
	mov byte [color+(ecx-1)], '0'
	dec ecx
	jmp .rellenar_color

.buscar_dos_puntos_3:

	mov al, [buffer+rcx]
	cmp al, ':' 
	je .encontro_3
	inc rcx
	jmp .buscar_dos_puntos_3 ;misma logica que buscar_dos_puntos_2
	
.encontro_3: ;misma logica que encontro_2
	inc rcx
	xor rdx, rdx
	
.maybe_dos_digitos_2:

	mov al, [buffer+rcx]
	cmp al, 10
	je .listo_fondo
	cmp al, 0
	je .listo_fondo
	mov [color_f+rdx] ,al
	inc rcx
	inc rdx
	jmp .maybe_dos_digitos_2

.listo_fondo:
	cmp rdx, 3
	je .listo_listo_fondo
	mov ecx, 3

.rellenar_color_f:
	cmp ecx, edx
	je .listo_listo_fondo
	mov byte [color_f+(ecx-1)], '0'
	dec ecx
	jmp .rellenar_color_f

.listo_listo_fondo:	


.preparar_colores:	;esta vara es del diablo

	mov byte [esc_seq+0], 0x1B 
	mov byte [esc_seq+1], '['

	mov byte [esc_seq+2], '3'
	mov byte [esc_seq+3], '8'
	mov byte [esc_seq+4], ';'
	mov byte [esc_seq+5], '5'
	mov byte [esc_seq+6], ';'

	mov al, [color+0]
	mov byte [esc_seq+7], al
	mov al, [color+1] 
	mov byte [esc_seq+8], al
	mov al, [color+2]
	mov byte [esc_seq+9], al

	mov byte [esc_seq+10], ';'
	mov byte [esc_seq+11], '4'
	mov byte [esc_seq+12], '8'
	mov byte [esc_seq+13], ';'
	mov byte [esc_seq+14], '5'
	mov byte [esc_seq+15], ';'

	mov al, [color_f+0]
	mov byte [esc_seq+16], al
	mov al, [color_f+1] 
	mov byte [esc_seq+17], al
	mov al, [color_f+2] 
	mov byte [esc_seq+18], al

	mov byte [esc_seq+19],'m'

	mov rax, SYS_WRITE
	mov rdi, 1
	lea rsi, [esc_seq]
	mov rdx, 20
	syscall



.print_prueba: ;todo quitar esto todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo
	mov rax, SYS_WRITE ;print barra
	mov rdi, 1
	lea rsi, [barra]
	mov rdx, rdx
	syscall

	mov rax, SYS_WRITE
	mov rdi, 1
	lea rsi, [color]
	mov rdx, 1
	syscall

	mov rax, 1
	mov rdi, 1
	lea rsi, [color_f]
	mov rdx, 1
	syscall

	;cerrar el archivo
	mov rax, SYS_CLOSE
	mov rdi, 0
	syscall
	
	;salir del programa
	mov rax, 60
	mov rdi, rdi
	syscall

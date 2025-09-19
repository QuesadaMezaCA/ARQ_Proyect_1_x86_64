%include "Linux64.inc"
;al es los ultimos 8 bits de rax
;bl es los ultimos 8 bits de rbx

global _start, _fin
section .data
	filename db "configuration.ini",0

	buffer times 128 db 0 ;asumo que hay 128 bytes en el archivo y eso voy a ir a leer

	barra times 4 db 0 ;el caracter de barra negra es un utf-8 que puede ser de 4 bytes
	color times 3 db 0 ;estos pueden ser 0-255 asi que leo cada uno de esos como un byte y luego se lo paso
	color_f times 3 db 0 ;al esc_seq para cambiar los colores de consola de comando
	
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
	cmp al, 0 ;si esta vacio, tambien saltamos
	je .listo_color_1
	mov [color+rdx], al
	inc rcx
	inc rdx
	jmp .maybe_dos_digitos_1;tenemos que ver si hay otro digito y si si, sumarlo

.listo_color_1:
	;si son menos de 3 bytes, toca rellenar con 0 a la izquierda para luego poder cambiar color con esc_seq
	cmp rdx, 3
	je .buscar_dos_puntos_3
	mov r8, 3

.rellenar_color:
	cmp r8, rdx
	je .buscar_dos_puntos_3
	mov byte [color+(r8-1)], '0'
	dec r8
	jmp .rellenar_color

.buscar_dos_puntos_3:

	mov al, [buffer+rcx]
	cmp al, ':' 
	je .encontro_3
	inc rcx
	jmp .buscar_dos_puntos_3 ;misma logica que buscar_dos_puntos_2
	
.encontro_3: ;misma logica que encontro_2
	inc rcx
	mov r14, rdx ;el registro 14 ahora tiene cuantos bytes hay de color todo todo todo todo todo todo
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
	mov r8, 3

.rellenar_color_f:
	cmp r8, rdx
	je .listo_listo_fondo
	mov byte [color_f+(r8-1)], '0'
	dec r8
	jmp .rellenar_color_f

.listo_listo_fondo:

.print_prueba: ;todo quitar esto todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo


	mov r15, rdx ;el registro 15 ahora tiene cuantos bytes hay de color_f

	mov rax, SYS_WRITE
	mov rdi, 1
	lea rsi, [barra]
	mov rdx, 4
	syscall
	
	mov rax, SYS_WRITE
	mov rdi, 1
	lea rsi, [color]
	mov rdx, r14
	syscall

	mov rax, SYS_WRITE
	mov rdi, 1
	lea rsi, [color_f]
	mov rdx, r15
	syscall

_fin:
	;cerrar el archivo
	mov rax, SYS_CLOSE
	mov rdi, r12
	syscall
	
	;salir del programa
	mov rax, 60
	mov rdi, 0
	syscall

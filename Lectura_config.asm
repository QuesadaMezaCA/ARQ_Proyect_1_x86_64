%include "Linux64.inc"
;al es los ultimos 8 bits de rax
;bl es los ultimos 8 bits de rbx

global _start

section .data
	filename db "configuration.ini",0

	buffer times 128 db 0 ;asumo que hay 128 bytes en el archivo y eso voy a ir a leer

	barra times 4 db 0 ;el caracter de barra negra es un utf-8 que puede ser de 4 bytes
	color times 4 db 0 ;estos pueden ser 0-255 pero vale madre le pongo 4 pq si ya barra lo hice de 4
	color_f times 4  db 0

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
	inc rcx ;si ya encontramos el : los siguientes 2 bytes podrian ser de numeros, el primero fijo, el segundo quiza
	xor rax, rax ;vamos a usar esto como un acumulador, por aquello de que hayan 2 numeros
	
.maybe_dos_digitos_1:
	movzx rbx, byte [buffer+rcx] ;antes solo nos importaban los ultimos 8 bits, pero como mas adelante vamos a sumar, los bits superiores de rbx podrian tener basura. mov zero extend se encarga de limpiarlos
	cmp bl, 10 ;si al volver a este loop, encontramos la \newline, saltamos
	je .listo_color
	cmp bl, 0 ;si esta vacio, tambien saltamos
	je .listo_color
	sub bl, '0' ;el texto en ascii tiene los binarios 48 a 57 para los numeros 0 al 9. pero eso es texto, no numeral, para hacerlos numeral, se les baja el binario 9_57 - 0_48 = 9_9, de esa forma tenemos un numero, no texto
	imul rax, rax, 10 ;immediate_multiply destino fuente inmediato, como es el primer digito hay que multiplicarlo por 10, inicialmente rax esta en valor de 0 porque hicimos xor arriba, asi que si solo hay un digito, 0*10 = 0 y no pasa nada, mientras que si ejecutamos el ciclo una segunda vez, podriamos encontrar que aun no esta vacio y entonces el digito que le sumamos con rbx hay que multiplicarlo por 10
	add rax, rbx ;en rax acumulamos el valor en digitos
	inc rcx
	jmp .maybe_dos_digitos_1;tenemos que ver si hay otro digito y si si, sumarlo

.listo_color:
	mov [color], al; guarde los ultimos 8 bits de rax, que pueden ser de 0 a 255

.buscar_dos_puntos_3:
	mov al, [buffer+rcx]
	cmp al, ':' 
	je .encontro_3
	inc rcx
	jmp .buscar_dos_puntos_3 ;misma logica que buscar_dos_puntos_2

.encontro_3: ;misma logica que encontro_2
	inc rcx
	xor rax, rax

.maybe_dos_digitos_2: ;quiza podria reutilizar la misma funcion de arriba si le implemento una bandera al tercer dos puntos, y la verdad creo que seria lo mejor para un archivo de texto que contenga cantidad variable de elementos, pero hasta donde veo del instructivo, ,inventario.txt siempre es el mismo, asi que podria implementar la logica de busqueda de : cuatro veces y ya. incomodo, si, pero de que puedo puedo

	movzx rbx, byte [buffer+rcx]
	cmp bl, 10
	je .listo_fondo
	cmp bl, 0
	je .listo_fondo
	sub bl, '0'
	imul rax, rax, 10
	add rax, rbx
	inc rcx
	jmp .maybe_dos_digitos_2

.listo_fondo:
	mov [color_f], al


.print_prueba: ;todo quitar esto todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo todo
	mov rax, SYS_WRITE ;print barra
	mov rdi, 1
	lea rsi, [barra]
	mov rdx, rdx
	syscall

	mov rax, 1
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

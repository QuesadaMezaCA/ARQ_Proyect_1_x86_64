%include "Linux64.inc"
%define buf_size 4096
%define max_lines 128

;al es los ultimos 8 bits de rax
;bl es los ultimos 8 bits de rbx

global _start, _fin


;archivos BubbleTest
section .bss
	buffer      resb buf_size
	lineptrs    resq max_lines
	linecount   resd 1
	esc_buffer resb 8
section .data
	filename db "configuration.ini",0

	buffer_1 times 128 db 0 ;asumo que hay 128 bytes en el archivo y eso voy a ir a leer

	barra times 4 db 0 ;el caracter de barra negra es un utf-8 que puede ser de 4 bytes
	color times 3 db 0 ;estos pueden ser 0-255 asi que leo cada uno de esos como un byte y luego se lo paso
	color_f times 3 db 0 ;al esc_seq para cambiar los colores de consola de comando
	
	;archivos para BubbleTest
	
	file db "inventario.txt", 0
	
	;esto es pa imprimir nueva linea
	nl db 10

	;estas son las varas para construir el string del commando de cambiar el color
	esc db 27
	brack db "["
	ptcoma db ";"
	m db "m"
	dos_pts db ":"	
	reset_seq db "[0m"
	rst_len equ $ - reset_seq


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
	lea rsi, [rel buffer_1]
	mov rdx, 128 ;maxima cantidad de bytes que vamos a leer
	syscall ;una vez se hace syscall, en rax se sobreescribe el 0 y se guarda cuantos bytes hay

	xor rcx, rcx ;rcx = 0 para usarlo como contador
	
.buscar_dos_puntos_1:
	mov al, [buffer_1+rcx] ;con esto vamos a recorrer el buffer que contiene la informacion de configuracion.ini
	cmp al, ':' 	
	je .encontro_1	;si ya lo encontramos, no hay que seguir buscandolo

	inc rcx ; si no lo hemos encontrado, vamos al siguiente byte
	jmp .buscar_dos_puntos_1 ;volvemos a empezar el ciclo de busqueda

.encontro_1:
	inc rcx	;ok, ya encontro : entonces el siguiente valor debe ser un caracter
	mov al, [buffer_1+rcx]
	mov [barra], al
	xor rdx, rdx
.leer_barra:
;el siguiente dato importante esta en la siguiente linea, vamos a la siguiente linea primero que nada
	cmp rdx, 4
	je .listo_barra ;si ya leimos 4 bytes, ya terminamos de fijo
	mov al, [buffer_1+rcx] ;con el offset aqui y de barra+rdx nos aseguramos de que nunca reescribimos los bytes que almacenamos temporalmente con al
	cmp al, 10 ;10 es 0A que es el valor del comando para siguiente linea
	je .listo_barra ;si ya termino la linea, toca ver el color del caracter
	mov [barra+rdx], al
	inc rcx ;si no, seguimos buscando a ver donde esta la siguiente linea
	inc rdx
	jmp .leer_barra

.listo_barra:
	inc rcx; si ya encontramos el 0A, vamos pa la siguiente linea

.buscar_dos_puntos_2:
	mov al, [buffer_1+rcx]
	cmp al, ':' 
	je .encontro_2
	inc rcx
	jmp .buscar_dos_puntos_2

.encontro_2:
	inc rcx ;si ya encontramos el : los siguientes 3 bytes podrian ser de numeros, el primero fijo, los otros quiza
	xor rdx, rdx
.maybe_dos_digitos_1:
	mov al, [buffer_1+rcx] 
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

	mov al, [buffer_1+rcx]
	cmp al, ':' 
	je .encontro_3
	inc rcx
	jmp .buscar_dos_puntos_3 ;misma logica que buscar_dos_puntos_2
	
.encontro_3: ;misma logica que encontro_2
	inc rcx
	mov r14, rdx ;el registro 14 ahora tiene cuantos bytes hay de color todo todo todo todo todo todo
	xor rdx, rdx
	
.maybe_dos_digitos_2:

	mov al, [buffer_1+rcx]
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








;copypaste del codigo de bubble sort, necesito revisar que funcionen antes que nada
	mov rdi, [rsp]
	cmp rdi, 2
	jl .exit
	mov rsi, [rsp+16]

	mov rdi, lineptrs
	mov rcx, max_lines

.zero_loop:;zero loop inicializa lineptrs a 0 porque antes si no lo hacia daba problemas de intentar buscar una direccion basura y tiraba segfault

	mov qword [rdi], 0 ;quardword de 0, word es 2byte, quadword son 8 byte, es decir, haga 0 toda la linea de memoria
	add rdi, 8 ;suma 8 para appuntar a los siguientes 8 bytes
	loop .zero_loop

;abrir archivo
	mov rax, 2
	mov rdi, rsi
	xor rsi, rsi	
	syscall

	mov rdi, rax 
;leer archivo
	mov rax, 0
	mov rsi, buffer ;lo que lea guardelo en buffer
	mov rdx, buf_size; maximo vamos a guardar 4096 bytes
	syscall

	mov rcx, rax

;recorrer las lineas
	mov rbx, buffer
	mov rdi, lineptrs
	xor r8, r8
	
	mov r9, rcx
	xor r10b, r10b

.parse_loop:
	;revisar si ya no hay lineas
	cmp r9, 0
	je .parsedone

	cmp r8, max_lines
	jge .parsedone

	;revisar si ya terminamos la linea actual
	mov al, [rbx]

	cmp al, 10
	je .sig_caracter

	cmp al, 0
	je .sig_caracter

	mov [rdi], rbx
	add rdi, 8 ;denuevo, los siguientes 8 bytes, sale 1 linea
	inc r8

.sig_caracter:
	cmp r9, 0
	je .parsedone
	mov al, [rbx]

	cmp al, 10
	je .sig_linea
	
	inc rbx
	dec r9
	jmp .sig_caracter

.sig_linea:
	mov byte [rbx], 0
	inc rbx
	dec r9

	;si hay dos lineas vacias consecutivas, asumo que ya terminamos de recorrer el texto, asi no desperdicio tiempo ni me arriesgo a los hijos de su madre problemas de segfault por querer leer fuera del rango

	mov al, [rbx]

	cmp al, 0
	sete r11b ;este comando hace que el registro de 8bits r11b se haga 1 si son iguales y 0 si no, se va a usar para revisar si dos lineas continuas del archivo (buffer) son vacias

	cmp r10b, 1
	jne .no_dos_vacias
	
	cmp r11b, 1
	je .exit


.no_dos_vacias:
	mov r10b, r11b
	jmp .parse_loop



.parsedone:
	cmp r9, 0
	je .parse_fin
	lea rax, [buffer+rcx]

	cmp rbx, rax
	jae .parse_fin
	mov byte [rbx], 0


.parse_fin:
	mov [linecount], r8d

	cmp r8d, max_lines
	ja .exit

	;a partir de aqui ya ahora si se vino lo chido del sort

	mov ecx, [linecount]
	dec ecx ;ecx es el contador de cuantas lineas hay y se usa para no pasarse del archivo porque eso da segfault

.outer_loop:
	cmp ecx, 0
	jle .sorted ;listo
	mov edx, ecx
	xor r8d, r8d ;el outer loop recorre 1 por 1, dentro del inner loop tmb se recorre 1 por 1

.inner_loop: ;son equivalentes a tener un for dentro de otro, y use usan los contaodres rcx y r8d
	cmp r8d, edx
	jge .next_outer

	mov rsi, [lineptrs +r8*8] ;vamos a comparar la linea actual y la linea siguiente
	mov rdi, [lineptrs +r8*8+8] ;r8*8 porque cada elemento de lineptrs son 8bytes que apuntan a una direccion de memoria asociada a su vez al buffer del archivo de texto leido

	call .cmp_nombre

	cmp eax, 0
	jle .noswap ;si no hay que hacer swap, pues nos saltamos el cambio

	mov rax, [lineptrs+r8*8]	;si tenemos que hacer swap, guardamos en dos registros por mientras
	mov rbx, [lineptrs +r8*8+8]
	mov [lineptrs+r8*8], rbx
	mov [lineptrs+r8*8+8], rax
	
	
.noswap:
	inc r8d
	jmp .inner_loop ;si no hay que hacer ningun sort, entonces seguimos a comparar los siguientes

.next_outer:
	dec ecx
	jmp .outer_loop 

.sorted:
	mov ecx, [linecount]

	cmp ecx, max_lines
	ja .exit
	xor r8d, r8d

.print_loop:
	cmp r8d, ecx
	jge .fin_progra
	
	cmp r8d, [linecount]
	jae .fin_progra
	mov rsi, [lineptrs+r8*8]
	
	cmp rsi, 0
	je .skip_line
	
	cmp rsi, buffer
	jb .skip_line
	
	lea rax, [buffer+buf_size]
	cmp rsi, rax
	jae .skip_line
	
	cmp byte [rsi], 0
	je .skip_line

	
	;ahora necesitamos ver el tamano de la linea
	mov rax, 0

.find_len:
	cmp rax, buf_size ;si estamos al final del bufer, ya ni podemos leer nada mas y seguro se acabo el archivo
	je .got_len
	
	cmp byte [rsi+rax], 0 ;si estamos al final de la linea, ya se acabo la linea, siguiente
	je .got_len 

	inc rax
	jmp .find_len

.got_len:
	
	mov rsi, [lineptrs +r8*8]
	xor rax, rax


.find_obj_len: ;saber cuantos bytes hay del nombre del objeto
	cmp byte [rsi+rax], ":"
	je .got_obj_len

	cmp byte [rsi+rax], 0
	je .got_obj_len
	
	inc rax
	jmp .find_obj_len


.got_obj_len:
	mov rdx, rax ;como diablos es que esto hace nada? no entiendo. si lo quito solo me imprime las primeras letras de cada linea
	;pero no tiene sentido que lo deje
	;al rato rax le cambio el valor a 1
	;pero luego se lo hago tambien a rdx
	;que diablos logre con hacer esa linea. no se, y no quiero esforzarme mas por entender	

	mov rax, 1
	mov rdi, 1
	mov rsi, [lineptrs+r8*8],
	syscall

	;imprima el dos puntos
	mov rax, 1
	mov rdi, 1
	lea rsi, [dos_pts]
	mov rdx, 1
	syscall

	;no sirvio hacer el cambio de color uno por uno, hay que llamar un solo syscall, toco armar legos
	lea rdi, [esc_buffer]
	mov byte [rdi], 0x1B
	
	mov byte [rdi+1], '['

	mov al, [color]
	mov [rdi+2], al
	
	mov al, [color+1]
	mov [rdi+3], al

	mov byte [rdi+4], ';'
	mov al, [color_f]
	
	mov [rdi+5], al
	
	mov al, [color_f+1]
	mov [rdi+6], al

	mov byte [rdi+7], 'm'	

	mov rax, 1
	mov rdi, 1
	lea rsi, [esc_buffer]
	mov rdx, 8
	syscall


	;leer el numero despues del :

	mov rsi, [lineptrs+r8*8]
	

.busca_dspts:
	cmp byte [rsi], ":"
	je .desp_dspts

	inc rsi
	jmp .busca_dspts

.desp_dspts:
	inc rsi	
	xor r13, r13


.leer_num:
	movzx rax, byte [rsi] ;hay que usar cero extend para asegurarse que la basura de los syscall se borra
	cmp al, 0
	je .listo_num
	
	cmp al, 10
	je .listo_num

	sub al, '0'
	imul r13, r13, 10 ;la logica de leer los numeros y pasarlos de texto a digito para hacer un loop. esto lo intente en la primer prueba de leer configuracion. imul es immediate multiply 

	add r13, rax ;en rcx vamos a guardar cuantas veces hay que imprimir
	inc rsi
	jmp .leer_num


.listo_num:

.print_barras:
	cmp r13, 0
	je .listo_barras
	
	mov rax, 1
	mov rdi, 1
	lea rsi, [barra]
	mov rdx, 4       ;barra son 4 bytes
	syscall

	dec r13
	jmp .print_barras

.listo_barras:
	;volver a poner el color normal
	
	mov rax, 1
	mov rdi, 1
	lea rsi, [esc]
	mov rdx, 1
	syscall

	mov rax, 1
	mov rdi, 1
	lea rsi, [reset_seq]
	mov rdx, rst_len
	syscall

	mov rax, 1
	mov rdi, 1
	mov rsi, nl
	mov rdx, 1
	syscall

	
.skip_line:
	inc r8d
	jmp .print_loop


.fin_progra:
	mov rax, 60
	xor rdi, rdi
	syscall
;son redundantes, pero ya ni me acuerdo de cual llama a cual desde donde, asi que aqui quedaron
.exit:
	mov rax, 60
	mov rdi, 1
	syscall

.trap:
	int3




.cmp_nombre:
.cmp_loop:
	mov al, [rsi]
	mov bl, [rdi]

	cmp al, ':'
	je .fin1

	cmp bl, ':'
	je .fin2
	
	cmp al, 0
	je .fin1

	cmp bl, 0
	je .fin2

	cmp al, bl
	jne .diff

	inc rsi
	inc rdi
	jmp .cmp_loop


.fin1: ;como comparamos primero el al, pueda ser que en verdad los dos si eran el mismo, no hemos revisado bl, hay que asegurarse
	cmp bl, ':'
	je .equal

	mov eax, -1
	ret

.fin2:
	cmp al, ':'
	je .equal

	mov eax, 1
	ret

.diff:
	movzx eax, al
	movzx ebx, bl
	sub eax, ebx
	ret

.equal:
	xor eax, eax
	ret


	

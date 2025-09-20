%define buf_size 4096
%define max_lines 128

section .bss
	buffer resb buf_size
	lineptrs resq max_lines ;los punteros de linea apuntan al inicio de cada linea leida
	linecount resd 1
	

section .data
	file db "inventario.txt", 0
	nl db 10
section .text


global _start


_start:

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

	mov rdi, rax ;GUARDAR EL FIELD DESCRIPTOR TODO TODO TODO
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
	xor r8d, r8d

.inner_loop:
	cmp r8d, edx
	jge .next_outer

	mov rsi, [lineptrs +r8*8]
	mov rdi, [lineptrs +r8*8+8]

	call .cmp_nombre

	cmp eax, 0
	jle .noswap 

	mov rax, [lineptrs+r8*8]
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
	mov rdx, rax

	mov rax, 1
	mov rdi, 1
	mov rsi, [lineptrs+r8*8]
	syscall

	mov rax, 1 ;imprima una siguiente linea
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


	

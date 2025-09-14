%include "Linux64.inc"

section .data
	filename db "inventario.txt",0


section .bss
	text resb 128

section .text
	global _start


_start:
	;abrir el archivo
	mov rax, SYS_OPEN
	mov rdi, filename
	mov rsi, O_RDONLY
	mov rdx,0
	syscall

	;leer el archivo
	push rax
	mov rdi, rax
	mov rax, SYS_READ
	mov rsi, text
	mov rdx, 128
	syscall

	;cerrar el archivo
	mov rax, SYS_CLOSE
	pop rdi
	print text
	exit
	syscall









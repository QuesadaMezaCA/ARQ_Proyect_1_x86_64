section .data
        esc_seq db 0x1B, '[' , '3' , '0' , ';' , '4' , '7' , 'm'
        msg db "Estoy cansado profe. Llevo como 5 horas peleandome con esta basura y resulta que es que a mi pantalla no le gusta usar 0-255 por alguna razon. Que 0-255 ahora me doy cuenta que ni 8-16 solo 0-7", 0x0A
        reset db 0x1B, '[' , '3' , '7', ';' , '4' , '0' ,  'm'

section .text
        global _start


_start:
        mov rax, 1
        mov rdi, 1
        mov rsi, esc_seq
        mov rdx, 8
        syscall


        mov rax, 1
        mov rdi, 1
        mov rsi, msg
        mov rdx, 200
        syscall

	;reset
	mov rax, 1
	mov rdi, 1
	mov rsi, reset
	mov rdx, 8
	syscall

        mov rax, 60
        mov rdi, rdi
        syscall


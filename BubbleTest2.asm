; bubble_sort_file_fixed.asm
; Compile: nasm -f elf64 bubble_sort_file_fixed.asm -o bubble_sort_file_fixed.o
; Link:    ld bubble_sort_file_fixed.o -o bubble_sort_file_fixed
; Run:     ./bubble_sort_file_fixed input.txt

%define BUF_SIZE   4096
%define MAX_LINES  128

section .data
nl      db 10

section .bss
buffer      resb BUF_SIZE
lineptrs    resq MAX_LINES
linecount   resd 1

section .text
global _start

_start:
    ; Check argc
    mov rdi, [rsp]
    cmp rdi, 2
    jl exit_err
    mov rsi, [rsp+16]       ; argv[1]

    ; Zero out lineptrs
    mov rdi, lineptrs
    mov rcx, MAX_LINES
.zero_loop:
    mov qword [rdi], 0
    add rdi, 8
    loop .zero_loop

    ; Open file
    mov rax, 2              ; sys_open
    mov rdi, rsi
    xor rsi, rsi            ; O_RDONLY
    syscall
    cmp rax, 0
    js exit_err
    mov rdi, rax            ; fd

    ; Read file
    mov rax, 0              ; sys_read
    mov rsi, buffer
    mov rdx, BUF_SIZE
    syscall
    cmp rax, 0
    jle exit_err
    mov rcx, rax            ; bytes read

    ; Parse lines safely
    mov rbx, buffer
    mov rdi, lineptrs
    xor r8, r8              ; line count
    mov r9, rcx             ; remaining bytes
    xor r10b, r10b          ; previous line empty flag

parse_loop:
    cmp r9, 0
    je parsedone
    cmp r8, MAX_LINES
    jge parsedone

    ; Check if current line is empty
    mov al, [rbx]
    cmp al, 10
    je skip_store
    cmp al, 0
    je skip_store

    ; Store pointer
    mov [rdi], rbx
    add rdi, 8
    inc r8

skip_store:
next_char:
    cmp r9, 0
    je parsedone
    mov al, [rbx]
    cmp al, 10
    je new_line
    inc rbx
    dec r9
    jmp next_char

new_line:
    mov byte [rbx], 0
    inc rbx
    dec r9

    ; Check for two consecutive empty lines
    mov al, [rbx]
    cmp al, 0
    sete r11b
    cmp r10b, 1
    jne .not_two_empty
    cmp r11b, 1
    je exit_err

.not_two_empty:
    mov r10b, r11b
    jmp parse_loop

parsedone:
    ; Null-terminate last line safely
    cmp r9, 0
    je finish_parse
    lea rax, [buffer + rcx]
    cmp rbx, rax
    jae finish_parse
    mov byte [rbx], 0

finish_parse:
    mov [linecount], r8d
    cmp r8d, MAX_LINES
    ja exit_err

    ; Bubble sort
    mov ecx, [linecount]
    dec ecx
outer_loop:
    cmp ecx, 0
    jle sorted
    mov edx, ecx
    xor r8d, r8d
inner_loop:
    cmp r8d, edx
    jge next_outer
    mov rsi, [lineptrs + r8*8]
    mov rdi, [lineptrs + r8*8 + 8]

    call cmp_names
    cmp eax, 0
    jle noswap
    mov rax, [lineptrs + r8*8]
    mov rbx, [lineptrs + r8*8 + 8]
    mov [lineptrs + r8*8], rbx
    mov [lineptrs + r8*8 + 8], rax

noswap:
    inc r8d
    jmp inner_loop

next_outer:
    dec ecx
    jmp outer_loop

sorted:
    mov ecx, [linecount]
    cmp ecx, MAX_LINES
    ja exit_err
    xor r8d, r8d

print_loop:
    cmp r8d, ecx
    jge program_end

    cmp r8d, [linecount]
    jae program_end

    mov rsi, [lineptrs + r8*8]
    cmp rsi, 0
    je skip_line
    cmp rsi, buffer
    jb skip_line
    lea rax, [buffer + BUF_SIZE]
    cmp rsi, rax
    jae skip_line
    cmp byte [rsi], 0
    je skip_line

    ; Compute length
    mov rax, 0
findlen:
    cmp rax, BUF_SIZE
    je gotlen
    cmp byte [rsi + rax], 0
    je gotlen
    inc rax
    jmp findlen

gotlen:
    mov rdx, rax
    mov rax, 1
    mov rdi, 1
    mov rsi, [lineptrs + r8*8]
    syscall

    ; Print newline
    mov rax, 1
    mov rdi, 1
    mov rsi, nl
    mov rdx, 1
    syscall

skip_line:
    inc r8d
    jmp print_loop

program_end:
    mov rax, 60
    xor rdi, rdi
    syscall

exit_err:
    mov rax, 60
    mov rdi, 1
    syscall

trap:
    int3

; -----------------------------
; cmp_names(rsi=str1, rdi=str2)
; returns eax <0 if str1<str2,
;         eax =0 if equal,
;         eax >0 if str1>str2
; compares alphabetically up to ':'
; -----------------------------
cmp_names:
.cmp_loop:
    mov al, [rsi]
    mov bl, [rdi]

    cmp al, ':'
    je .end1
    cmp bl, ':'
    je .end2
    cmp al, 0
    je .end1
    cmp bl, 0
    je .end2

    cmp al, bl
    jne .diff

    inc rsi
    inc rdi
    jmp .cmp_loop

.end1:
    cmp bl, ':'
    je .equal
    mov eax, -1
    ret

.end2:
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

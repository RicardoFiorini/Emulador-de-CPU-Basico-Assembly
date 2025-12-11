; gem8_vm.asm
; Autor: Ricardo Fiorini Cuato
; GitHub: https://github.com/RicardoFiorini
;
; Descrição: Uma Máquina Virtual/Emulador para a CPU fictícia "GEM-8".
;            Este programa lê um bytecode e executa suas instruções.

section .data
    ; --- Definição do Programa (ROM) para a GEM-8 ---
    ; Este programa calcula 5 + 10, armazena o resultado no endereço de memória 0x50,
    ; depois o lê de volta e o imprime na tela.
    rom db 0x01, 0, 5       ; LOAD_CONST R0, 5
        db 0x01, 1, 10      ; LOAD_CONST R1, 10
        db 0x10, 0, 1       ; ADD R0, R1         (R0 = R0 + R1 = 15)
        db 0x03, 0, 0x50    ; STORE_MEM R0, 0x50 (Salva 15 no endereço 80)
        db 0x02, 2, 0x50    ; LOAD_MEM R2, 0x50  (Carrega o valor de volta em R2)
        db 0x40, 2          ; OUT R2             (Imprime o valor de R2)
        db 0x00             ; HALT
    rom_end:

    ; --- Tabela de Salto (Jump Table) para o Decode ---
    ; Mapeia opcodes para suas rotinas de tratamento.
    jump_table:
        dq handle_halt          ; 0x00
        dq handle_load_const    ; 0x01
        dq handle_load_mem      ; 0x02
        dq handle_store_mem     ; 0x03
        dq handle_mov           ; 0x04
        dq handle_invalid       ; 0x05 - 0x0F (Inválido)
        times 10 dq handle_invalid
        dq handle_add           ; 0x10
        dq handle_sub           ; 0x11
        dq handle_invalid       ; 0x12 - 0x1F (Inválido)
        times 14 dq handle_invalid
        dq handle_cmp           ; 0x20
        dq handle_invalid       ; 0x21 - 0x2F (Inválido)
        times 15 dq handle_invalid
        dq handle_jmp           ; 0x30
        dq handle_jz            ; 0x31
        dq handle_jnz           ; 0x32
        dq handle_invalid       ; 0x33 - 0x3F (Inválido)
        times 13 dq handle_invalid
        dq handle_out           ; 0x40
        times 191 dq handle_invalid ; O resto até 0xFF

    ; Strings para UI
    reg_title db "--- CPU State ---", 0xA
    reg_title_len equ $ - reg_title
    reg_dump_fmt db "PC: ", 0
    reg_name db " R", 0
    flag_name db " ZF: ", 0
    newline db 0xA

section .bss
    ; --- Estado da CPU GEM-8 ---
    registers resb 4        ; R0, R1, R2, R3
    pc resb 1               ; Program Counter
    zero_flag resb 1        ; Zero Flag
    
    ; --- Memória (RAM) da CPU GEM-8 ---
    memory resb 256

section .text
    global _start

_start:
    ; Inicializa o estado da CPU
    mov byte [pc], 0
    mov byte [zero_flag], 0
    xor rax, rax
    mov [registers], rax

; --- O Ciclo Principal: Fetch-Decode-Execute ---
main_loop:
    ; --- 1. Fetch ---
    mov r12, 0              ; Limpa r12
    mov r12b, [pc]          ; Carrega o valor do PC
    mov rbx, rom            ; Endereço base da ROM
    add rbx, r12            ; Aponta para a instrução atual
    mov r13, 0              ; Limpa r13
    mov r13b, [rbx]         ; r13b = opcode
    inc byte [pc]           ; Incrementa PC para o próximo byte

    ; --- 2. Decode & 3. Execute ---
    mov rax, jump_table     ; Endereço base da jump table
    mov rdx, 0
    mov dl, r13b            ; opcode
    jmp [rax + rdx*8]       ; Pula para a rotina de tratamento

; --- Rotinas de Tratamento de Instruções ---

handle_halt:
    call print_cpu_state
    ; Sair do programa
    mov rax, 60
    xor rdi, rdi
    syscall

handle_load_const:
    ; Operandos: R, VAL
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r14b, [rbx]     ; R = número do registrador
    inc byte [pc]
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r15b, [rbx]     ; VAL = valor
    inc byte [pc]
    mov [registers + r14], r15b
    jmp main_loop

handle_load_mem:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r14b, [rbx]     ; R
    inc byte [pc]
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r15, 0
    mov r15b, [rbx]     ; ADDR
    inc byte [pc]
    mov sil, [memory + r15] ; Lê da memória
    mov [registers + r14], sil ; Salva no registrador
    jmp main_loop

handle_store_mem:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r14b, [rbx]     ; R
    inc byte [pc]
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r15, 0
    mov r15b, [rbx]     ; ADDR
    inc byte [pc]
    mov sil, [registers + r14] ; Lê do registrador
    mov [memory + r15], sil ; Salva na memória
    jmp main_loop
    
handle_mov:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r14b, [rbx]     ; R_DST
    inc byte [pc]
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r15b, [rbx]     ; R_SRC
    inc byte [pc]
    mov sil, [registers + r15]
    mov [registers + r14], sil
    jmp main_loop
    
handle_add:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r14b, [rbx]     ; R_A (destino)
    inc byte [pc]
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r15b, [rbx]     ; R_B (fonte)
    inc byte [pc]
    mov al, [registers + r14]
    add al, [registers + r15]
    mov [registers + r14], al
    ; Atualiza Zero Flag
    cmp al, 0
    jne .not_zero
    mov byte [zero_flag], 1
    jmp main_loop
.not_zero:
    mov byte [zero_flag], 0
    jmp main_loop
    
handle_sub:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r14b, [rbx]     ; R_A (destino)
    inc byte [pc]
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r15b, [rbx]     ; R_B (fonte)
    inc byte [pc]
    mov al, [registers + r14]
    sub al, [registers + r15]
    mov [registers + r14], al
    ; Atualiza Zero Flag
    cmp al, 0
    jne .not_zero_sub
    mov byte [zero_flag], 1
    jmp main_loop
.not_zero_sub:
    mov byte [zero_flag], 0
    jmp main_loop

handle_cmp:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r14b, [rbx]     ; R_A
    inc byte [pc]
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r15b, [rbx]     ; R_B
    inc byte [pc]
    mov al, [registers + r14]
    cmp al, [registers + r15]
    jne .not_equal
    mov byte [zero_flag], 1
    jmp main_loop
.not_equal:
    mov byte [zero_flag], 0
    jmp main_loop

handle_jmp:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov al, [rbx]
    mov [pc], al
    jmp main_loop

handle_jz:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov al, [rbx]
    cmp byte [zero_flag], 1
    je .do_jump
    inc byte [pc]
    jmp main_loop
.do_jump:
    mov [pc], al
    jmp main_loop

handle_jnz:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov al, [rbx]
    cmp byte [zero_flag], 0
    je .do_jump_jnz
    inc byte [pc]
    jmp main_loop
.do_jump_jnz:
    mov [pc], al
    jmp main_loop

handle_out:
    mov r12b, [pc]
    mov rbx, rom
    add rbx, r12
    mov r14b, [rbx] ; R
    inc byte [pc]
    mov rsi, 0
    mov sil, [registers + r14]
    call print_number
    jmp main_loop

handle_invalid:
    ; Futuramente, poderia imprimir uma mensagem de erro.
    jmp handle_halt

; --- Funções Auxiliares ---

print_cpu_state:
    ; Imprime título
    mov rax, 1
    mov rdi, 1
    mov rsi, reg_title
    mov rdx, reg_title_len
    syscall
    
    ; Imprime PC
    mov rsi, 0
    mov sil, [pc]
    call print_number_prefixed
    
    ; Imprime Registradores
    mov rcx, 0
.reg_loop:
    cmp rcx, 4
    je .end_reg_loop
    ; Imprime ' R'
    mov rax, 1
    mov rdi, 1
    mov rsi, reg_name
    mov rdx, 2
    syscall
    ; Imprime número do registrador
    mov rsi, rcx
    call print_number
    ; Imprime ': '
    mov rax, 1
    mov rdi, 1
    mov rsi, 0x203A ; ': '
    mov rdx, 2
    syscall
    ; Imprime valor do registrador
    mov rsi, 0
    mov sil, [registers + rcx]
    call print_number
    inc rcx
    jmp .reg_loop
.end_reg_loop:
    
    ; Imprime Flag
    mov rax, 1
    mov rdi, 1
    mov rsi, flag_name
    mov rdx, 5
    syscall
    mov rsi, 0
    mov sil, [zero_flag]
    call print_number
    
    mov rax, 1
    mov rdi, 1
    mov rsi, newline
    mov rdx, 1
    syscall
    ret

print_number_prefixed:
    mov rax, 1
    mov rdi, 1
    mov rsi, reg_dump_fmt
    mov rdx, 4
    syscall
    call print_number
    ret
    
print_number:
    mov rax, rsi
    mov rdi, rsp
    sub rdi, 16
    mov byte [rdi+15], 0xA
    mov r10, rdi
    add r10, 14
    
.convert_loop:
    mov rdx, 0
    mov rbx, 10
    div rbx
    add rdx, '0'
    mov [r10], dl
    dec r10
    test rax, rax
    jnz .convert_loop

    inc r10
    mov rsi, r10
    mov rdx, rdi
    add rdx, 16
    sub rdx, rsi
    mov rax, 1
    mov rdi, 1
    syscall
    ret
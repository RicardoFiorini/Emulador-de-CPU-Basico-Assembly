# GEM-8: Um Emulador de CPU de 8 bits em Assembly

Este projeto é a implementação de uma Máquina Virtual (VM) em Assembly (x86-64 NASM) que emula uma CPU fictícia de 8 bits, a "GEM-8". O objetivo é demonstrar os conceitos fundamentais da arquitetura de computadores, como o ciclo de busca-decodificação-execução (Fetch-Decode-Execute), registradores, memória e a execução de um conjunto de instruções customizado (ISA).

Este projeto é estruturado para refletir uma abordagem de nível profissional, com uma clara separação entre a especificação da arquitetura e sua implementação.

**Autor:** Ricardo Fiorini Cuato  
**LinkedIn:** [linkedin.com/in/ricardofiorini](https://www.linkedin.com/in/ricardofiorini/)  
**GitHub:** [github.com/RicardoFiorini](https://github.com/RicardoFiorini)

---

## 🏛️ Arquitetura da CPU GEM-8

A GEM-8 é uma arquitetura de 8 bits projetada para ser simples, mas capaz de executar programas básicos.

* **Memória (RAM)**: 256 bytes (`0x00` a `0xFF`).
* **Registradores**:
    * `R0`, `R1`, `R2`, `R3`: 4 registradores de propósito geral de 8 bits.
    * `PC` (Program Counter): Registrador de 8 bits que contém o endereço da próxima instrução na ROM.
    * `FLAG`: Registrador de flags de 8 bits.
        * `ZF` (Zero Flag, bit 0): Ativado (1) se o resultado de uma operação aritmética ou de comparação for zero.
* **Programa (ROM)**: O código a ser executado é fornecido como um array de bytes (bytecode).

### 📑 Instruction Set Architecture (ISA)

A ISA define as operações que a CPU pode executar. As instruções são compostas por um opcode de 1 byte, seguido por 0, 1 ou 2 bytes de operandos.

| Mnemônico      | Opcode | Bytes | Operandos    | Descrição                                                                         |
| :------------- | :----: | :---: | :----------- | :-------------------------------------------------------------------------------- |
| `HALT`         | `0x00` |   1   | -            | Para a execução da VM.                                                            |
| `LOAD_CONST`   | `0x01` |   3   | `R`, `VAL`   | Carrega o valor constante `VAL` no registrador `R`.                                |
| `LOAD_MEM`     | `0x02` |   3   | `R`, `ADDR`  | Carrega o valor do endereço de memória `ADDR` no registrador `R`.                   |
| `STORE_MEM`    | `0x03` |   3   | `R`, `ADDR`  | Salva o valor do registrador `R` no endereço de memória `ADDR`.                     |
| `MOV`          | `0x04` |   3   | `R_DST`, `R_SRC` | Copia o valor de `R_SRC` para `R_DST`.                                          |
| `ADD`          | `0x10` |   3   | `R_A`, `R_B` | `R_A = R_A + R_B`. Define o `ZF`.                                                   |
| `SUB`          | `0x11` |   3   | `R_A`, `R_B` | `R_A = R_A - R_B`. Define o `ZF`.                                                   |
| `CMP`          | `0x20` |   3   | `R_A`, `R_B` | Compara `R_A` e `R_B`. Define `ZF` se `R_A == R_B`.                                 |
| `JMP`          | `0x30` |   2   | `ADDR`       | Pula a execução para o endereço `ADDR`.                                             |
| `JZ`           | `0x31` |   2   | `ADDR`       | Pula para `ADDR` se o `ZF` estiver ativado.                                         |
| `JNZ`          | `0x32` |   2   | `ADDR`       | Pula para `ADDR` se o `ZF` não estiver ativado.                                     |
| `OUT`          | `0x40` |   2   | `R`          | Imprime o valor numérico do registrador `R` na console.                             |
| `NOP`          | `0xFF` |   1   | -            | Nenhuma operação. Consome um ciclo.                                               |

---

## ⚙️ Design do Emulador

O emulador (`gem8_vm.asm`) é o núcleo do projeto. Ele simula o funcionamento da CPU GEM-8.

### O Ciclo Fetch-Decode-Execute

O programa opera em um loop infinito que simula o ciclo fundamental de uma CPU:
1.  **Fetch**: O emulador lê o byte (`opcode`) da "ROM" no endereço apontado pelo registrador `PC` e incrementa o `PC`.
2.  **Decode**: O `opcode` é usado como um índice para uma **Tabela de Salto (Jump Table)**. Esta tabela contém os endereços das rotinas que implementam cada instrução. Essa abordagem é significativamente mais eficiente e escalável do que uma longa cadeia de comparações (`if/else`).
3.  **Execute**: O programa salta para a rotina correspondente ao opcode. A rotina executa a operação, busca operandos adicionais da ROM (incrementando o `PC` conforme necessário), manipula os registradores e a memória virtuais, e então salta de volta para o início do ciclo.

### Estado da CPU e Memória
O estado da CPU virtual (registradores, PC, flags) e sua memória RAM são alocados na seção `.bss` do programa em Assembly, agindo como as estruturas de hardware que seriam encontradas em uma CPU real.

### Programa de Exemplo (ROM)
O emulador já vem com um programa de exemplo embutido em sua seção `.data`:
```assembly
; Programa: (5 + 10) -> MEM[0x50] -> R2 -> OUT
LOAD_CONST R0, 5
LOAD_CONST R1, 10
ADD R0, R1         ; R0 se torna 15, ZF=0
STORE_MEM R0, 0x50 ; Memória no endereço 80 agora contém 15
LOAD_MEM R2, 0x50  ; R2 agora contém 15
OUT R2             ; Imprime '15' na tela
HALT               ; Para a execução
```

---

## 🚀 Como Compilar e Executar

1.  **Salve o código**: `gem8_vm.asm`.
2.  **Compile e linke**:
    ```bash
    nasm -f elf64 gem8_vm.asm -o gem8_vm.o
    ld gem8_vm.o -o gem8_vm
    ```
3.  **Execute**:
    ```bash
    ./gem8_vm
    ```
A saída será o número `15` seguido por um dump final do estado da CPU no momento da instrução `HALT`.

## 📈 Próximos Passos e Melhorias

Um projeto como este serve como uma excelente base para expansões:
* **Escrever um Assembler**: Criar um programa separado (em Python, C, ou outra linguagem) que converte mnemônicos (ex: `LOAD_CONST R0, 5`) no bytecode correspondente, em vez de escrevê-lo manualmente.
* **Implementar a Pilha (Stack)**: Adicionar um `Stack Pointer` e instruções `PUSH`, `POP`, `CALL`, `RET` para permitir sub-rotinas.
* **Expandir a ISA**: Incluir mais instruções (operações bitwise, multiplicação, etc.).
* **I/O Interativo**: Modificar a instrução `OUT` para imprimir caracteres e adicionar uma instrução `IN` para ler do teclado.
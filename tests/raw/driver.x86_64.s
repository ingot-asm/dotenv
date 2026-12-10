# Standalone Dotenv check (Linux x86-64, no Ingot): every entry of a
# fixed text as "[key]=[value]", then _dotenv_get of three keys (the last one
# absent: "-"), with raw syscalls.
.intel_syntax noprefix
.include "dotenv/api.inc"
.globl _start
.text
_start:
    sub rsp, DOTENV_ITER_SIZE + 8       # 16-aligned for the calls
    lea rax, [rip + text]
    mov qword ptr [rsp + DOTENV_CUR], rax
    lea rax, [rip + text_end]
    mov qword ptr [rsp + DOTENV_END], rax
1:  mov rdi, rsp
    call _dotenv_next
    test eax, eax
    jz 2f
    mov rsi, qword ptr [rsp + DOTENV_KEY]
    mov rdx, qword ptr [rsp + DOTENV_KEY_LEN]
    mov rcx, qword ptr [rsp + DOTENV_VAL]
    mov r8, qword ptr [rsp + DOTENV_VAL_LEN]
    call pair
    jmp 1b
2:  lea rbx, [rip + keys]
3:  cmp byte ptr [rbx], 0
    je 9f
    lea rdi, [rip + text]
    mov esi, text_end - text
    mov rdx, rbx
    call _dotenv_get
    mov rcx, rax
    mov r8, rdx
    test rax, rax
    jnz 4f
    lea rcx, [rip + dash]
    mov r8d, 1
4:  mov rsi, rbx                        # key = the cstr
    xor edx, edx
5:  cmp byte ptr [rbx + rdx], 0
    je 6f
    inc rdx
    jmp 5b
6:  lea rbx, [rbx + rdx + 1]
    call pair
    jmp 3b
9:  mov eax, 60
    xor edi, edi
    syscall

# write "[" key "]=[" value "]\n": rsi/rdx key, rcx/r8 value
pair:
    push rcx
    push r8
    push rsi
    push rdx
    lea rsi, [rip + lb]
    mov edx, 1
    call out
    pop rdx
    pop rsi
    call out
    lea rsi, [rip + mid]
    mov edx, 3
    call out
    pop rdx
    pop rsi
    call out
    lea rsi, [rip + rb]
    mov edx, 2
    call out
    ret
out:
    mov edi, 1
    mov eax, 1
    syscall
    ret
.data
text:
    .ascii "# a comment\n"
    .ascii "APP_NAME=Ingot\n"
    .ascii "  SPACED  =  some value  \n"
    .ascii "\n"
    .ascii "QUOTED=\"hello world\"\n"
    .ascii "no equals here\n"
    .ascii "EMPTY=\n"
    .ascii "EQ=a=b\n"
    .ascii "APP_NAME=second\n"
    .ascii "LAST=no newline"
text_end:
keys: .asciz "APP_NAME"
    .asciz "QUOTED"
    .asciz "MISSING"
    .byte 0
lb: .ascii "["
mid: .ascii "]=["
rb: .ascii "]\n"
dash: .ascii "-"

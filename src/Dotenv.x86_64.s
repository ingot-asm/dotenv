# ============================================================================
#  ingot/dotenv — the .env parser, raw (x86-64). The phpdotenv subset Ingot
#  implements: lines split on LF; each line trimmed (bytes <= ' ' at both
#  ends); empty lines and lines starting with '#' skipped, as are lines
#  without '='; KEY = the trimmed text before the first '=', VALUE = the
#  trimmed text after it, with one pair of surrounding double quotes
#  removed. No escapes, no ${VAR} interpolation, no multi-line values.
#
#  Interface (SysV: rdi, rsi, rdx -> rax, rdx): see dotenv/api.inc and README.md.
#    int _dotenv_next(iter)               1 = an entry (key/value filled),
#                                         0 = the end of the text
#    (ptr, len) _dotenv_get(text, len, key_cstr)
#                                         the FIRST entry whose key equals
#                                         key_cstr; ptr = 0 when there is none
#  Both only touch caller-saved registers; no allocation, no state.
# ============================================================================
.intel_syntax noprefix
.include "dotenv/dotenv.inc"

# DV_TRIM p, n — strip bytes <= ' ' from both ends of (p, n), in place
.macro DV_TRIM p, n
dv_a\@: test \n, \n
    jz dv_z\@
    cmp byte ptr [\p], 32
    ja dv_b\@
    inc \p
    dec \n
    jmp dv_a\@
dv_b\@: cmp byte ptr [\p + \n - 1], 32
    ja dv_z\@
    dec \n
    jnz dv_b\@
dv_z\@:
.endm

SECTION_TEXT

# int _dotenv_next(iter) — leaf
#   rdi iter, r8 cursor, r9 end, r10 line end, rsi/rdx the trimmed line,
#   rcx index of '=', rax/r11 the line saved while trimming the key
.globl _dotenv_next
.p2align 4
_dotenv_next:
    mov r8, qword ptr [rdi + DOTENV_CUR]
    mov r9, qword ptr [rdi + DOTENV_END]
1:  cmp r8, r9
    jae 8f
    mov r10, r8                     # find the end of the line
2:  cmp r10, r9
    jae 3f
    cmp byte ptr [r10], 10
    je 3f
    inc r10
    jmp 2b
3:  mov rsi, r8
    mov rdx, r10
    sub rdx, r8
    lea r8, [r10 + 1]               # the next line
    DV_TRIM rsi, rdx
    test rdx, rdx
    jz 1b
    cmp byte ptr [rsi], 35          # '#'
    je 1b
    xor ecx, ecx                    # find '='
4:  cmp rcx, rdx
    jae 1b
    cmp byte ptr [rsi + rcx], 61
    je 5f
    inc rcx
    jmp 4b
5:  mov rax, rsi
    mov r11, rdx
    mov rdx, rcx
    DV_TRIM rsi, rdx                # the key
    mov qword ptr [rdi + DOTENV_KEY], rsi
    mov qword ptr [rdi + DOTENV_KEY_LEN], rdx
    lea rsi, [rax + rcx + 1]
    mov rdx, r11
    sub rdx, rcx
    dec rdx
    DV_TRIM rsi, rdx                # the value
    cmp rdx, 2                      # strip one pair of double quotes
    jb 6f
    cmp byte ptr [rsi], 34
    jne 6f
    cmp byte ptr [rsi + rdx - 1], 34
    jne 6f
    inc rsi
    sub rdx, 2
6:  mov qword ptr [rdi + DOTENV_VAL], rsi
    mov qword ptr [rdi + DOTENV_VAL_LEN], rdx
    mov qword ptr [rdi + DOTENV_CUR], r8
    mov eax, 1
    ret
8:  mov qword ptr [rdi + DOTENV_CUR], r9
    xor eax, eax
    ret

# (ptr, len) _dotenv_get(text, len, key_cstr)
#   rbx key; the iterator at [rsp]
.globl _dotenv_get
.p2align 4
_dotenv_get:
    push rbx
    sub rsp, DOTENV_ITER_SIZE       # 16-aligned: ret + rbx + 48
    mov rbx, rdx
    mov qword ptr [rsp + DOTENV_CUR], rdi
    add rsi, rdi
    mov qword ptr [rsp + DOTENV_END], rsi
1:  mov rdi, rsp
    call _dotenv_next
    test eax, eax
    jz 8f
    mov rsi, qword ptr [rsp + DOTENV_KEY]   # key slice == key_cstr?
    mov rcx, qword ptr [rsp + DOTENV_KEY_LEN]
    mov rdx, rbx
2:  test rcx, rcx
    jz 3f
    movzx eax, byte ptr [rsi]
    movzx r8d, byte ptr [rdx]
    inc rsi
    inc rdx
    test r8d, r8d
    jz 1b
    cmp eax, r8d
    jne 1b
    dec rcx
    jmp 2b
3:  cmp byte ptr [rdx], 0
    jne 1b
    mov rax, qword ptr [rsp + DOTENV_VAL]
    mov rdx, qword ptr [rsp + DOTENV_VAL_LEN]
    jmp 9f
8:  xor eax, eax
    xor edx, edx
9:  add rsp, DOTENV_ITER_SIZE
    pop rbx
    ret

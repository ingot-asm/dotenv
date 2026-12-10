// Standalone Dotenv check (Linux arm64, no Ingot): every entry of a fixed
// text as "[key]=[value]", then _dotenv_get of three keys (the last one
// absent: "-"), with raw syscalls.
.include "dotenv/api.inc"
.globl _start
.text
_start:
    sub sp, sp, #64
    adrp x0, text
    add x0, x0, :lo12:text
    adrp x1, text_end
    add x1, x1, :lo12:text_end
    stp x0, x1, [sp, #DOTENV_CUR]
1:  mov x0, sp
    bl _dotenv_next
    cbz x0, 2f
    ldr x1, [sp, #DOTENV_KEY]
    ldr x2, [sp, #DOTENV_KEY_LEN]
    ldr x3, [sp, #DOTENV_VAL]
    ldr x4, [sp, #DOTENV_VAL_LEN]
    bl pair
    b 1b
2:  adrp x19, keys
    add x19, x19, :lo12:keys
3:  ldrb w9, [x19]
    cbz w9, 9f
    adrp x0, text
    add x0, x0, :lo12:text
    adrp x1, text_end
    add x1, x1, :lo12:text_end
    sub x1, x1, x0
    mov x2, x19
    bl _dotenv_get
    mov x3, x0
    mov x4, x1
    cbnz x0, 4f
    adrp x3, dash
    add x3, x3, :lo12:dash
    mov x4, #1
4:  mov x1, x19                         // key = the cstr
    mov x2, #0
5:  ldrb w9, [x19, x2]
    cbz w9, 6f
    add x2, x2, #1
    b 5b
6:  add x19, x19, x2
    add x19, x19, #1
    bl pair
    b 3b
9:  mov x0, #0
    mov x8, #93
    svc #0

// write "[" key "]=[" value "]\n": x1/x2 key, x3/x4 value
pair:
    mov x20, x30
    mov x21, x1
    mov x22, x2
    adrp x1, lb
    add x1, x1, :lo12:lb
    mov x2, #1
    bl out
    mov x1, x21
    mov x2, x22
    bl out
    adrp x1, mid
    add x1, x1, :lo12:mid
    mov x2, #3
    bl out
    mov x1, x3
    mov x2, x4
    bl out
    adrp x1, rb
    add x1, x1, :lo12:rb
    mov x2, #2
    bl out
    mov x30, x20
    ret
out:
    mov x0, #1
    mov x8, #64
    svc #0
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

// ============================================================================
//  ingot/dotenv — the .env parser, raw (arm64). The phpdotenv subset Ingot
//  implements: lines split on LF; each line trimmed (bytes <= ' ' at both
//  ends); empty lines and lines starting with '#' skipped, as are lines
//  without '='; KEY = the trimmed text before the first '=', VALUE = the
//  trimmed text after it, with one pair of surrounding double quotes
//  removed. No escapes, no ${VAR} interpolation, no multi-line values.
//
//  Interface (AAPCS64: x0, x1, x2 -> x0, x1): see dotenv/api.inc and README.md.
//    int _dotenv_next(iter)               1 = an entry (key/value filled),
//                                         0 = the end of the text
//    (ptr, len) _dotenv_get(text, len, key_cstr)
//                                         the FIRST entry whose key equals
//                                         key_cstr; ptr = 0 when there is none
//  Both only touch caller-saved registers; no allocation, no state.
// ============================================================================
.include "dotenv/dotenv.inc"

// DV_TRIM p, n, wt, xu — strip bytes <= ' ' from both ends of (p, n), in
// place (clobbers wt, xu)
.macro DV_TRIM p, n, wt, xu
dv_a\@: cbz \n, dv_z\@
    ldrb \wt, [\p]
    cmp \wt, #32
    b.hi dv_b\@
    add \p, \p, #1
    sub \n, \n, #1
    b dv_a\@
dv_b\@: add \xu, \p, \n
    ldurb \wt, [\xu, #-1]
    cmp \wt, #32
    b.hi dv_z\@
    subs \n, \n, #1
    b.ne dv_b\@
dv_z\@:
.endm

SECTION_TEXT

// int _dotenv_next(iter) — leaf
//   x0 iter, x8 cursor, x9 end, x10 line end, x1/x2 the trimmed line,
//   x3 index of '=', x4/x5 the line saved while trimming the key
.globl _dotenv_next
.p2align 2
_dotenv_next:
    ldr x8, [x0, #DOTENV_CUR]
    ldr x9, [x0, #DOTENV_END]
1:  cmp x8, x9
    b.hs 8f
    mov x10, x8                     // find the end of the line
2:  cmp x10, x9
    b.hs 3f
    ldrb w11, [x10]
    cmp w11, #10
    b.eq 3f
    add x10, x10, #1
    b 2b
3:  mov x1, x8
    sub x2, x10, x8
    add x8, x10, #1                 // the next line
    DV_TRIM x1, x2, w11, x12
    cbz x2, 1b
    ldrb w11, [x1]
    cmp w11, #35                    // '#'
    b.eq 1b
    mov x3, #0                      // find '='
4:  cmp x3, x2
    b.hs 1b
    ldrb w11, [x1, x3]
    cmp w11, #61
    b.eq 5f
    add x3, x3, #1
    b 4b
5:  mov x4, x1
    mov x5, x2
    mov x2, x3
    DV_TRIM x1, x2, w11, x12        // the key
    str x1, [x0, #DOTENV_KEY]
    str x2, [x0, #DOTENV_KEY_LEN]
    add x1, x4, x3
    add x1, x1, #1
    sub x2, x5, x3
    sub x2, x2, #1
    DV_TRIM x1, x2, w11, x12        // the value
    cmp x2, #2                      // strip one pair of double quotes
    b.lo 6f
    ldrb w11, [x1]
    cmp w11, #34
    b.ne 6f
    add x12, x1, x2
    ldurb w11, [x12, #-1]
    cmp w11, #34
    b.ne 6f
    add x1, x1, #1
    sub x2, x2, #2
6:  str x1, [x0, #DOTENV_VAL]
    str x2, [x0, #DOTENV_VAL_LEN]
    str x8, [x0, #DOTENV_CUR]
    mov x0, #1
    ret
8:  str x9, [x0, #DOTENV_CUR]
    mov x0, #0
    ret

// (ptr, len) _dotenv_get(text, len, key_cstr)
//   x19 key; the iterator at [sp, #32]
.globl _dotenv_get
.p2align 2
_dotenv_get:
    stp x29, x30, [sp, #-(32 + DOTENV_ITER_SIZE)]!
    mov x29, sp
    str x19, [sp, #16]
    mov x19, x2
    add x1, x0, x1
    stp x0, x1, [sp, #(32 + DOTENV_CUR)]
1:  add x0, sp, #32
    bl _dotenv_next
    cbz x0, 8f
    ldr x1, [sp, #(32 + DOTENV_KEY)]        // key slice == key_cstr?
    ldr x3, [sp, #(32 + DOTENV_KEY_LEN)]
    mov x2, x19
2:  cbz x3, 3f
    ldrb w4, [x1], #1
    ldrb w5, [x2], #1
    cbz w5, 1b
    cmp w4, w5
    b.ne 1b
    sub x3, x3, #1
    b 2b
3:  ldrb w5, [x2]
    cbnz w5, 1b
    ldr x0, [sp, #(32 + DOTENV_VAL)]
    ldr x1, [sp, #(32 + DOTENV_VAL_LEN)]
    b 9f
8:  mov x0, #0
    mov x1, #0
9:  ldr x19, [sp, #16]
    ldp x29, x30, [sp], #(32 + DOTENV_ITER_SIZE)
    ret

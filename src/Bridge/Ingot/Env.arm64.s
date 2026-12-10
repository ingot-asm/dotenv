// ============================================================================
//  Illuminate\Support\Env — ingot/dotenv's Ingot bridge (linked when
//  ingot/core is in the build): reads .env at boot, and env() asks the real
//  environment first (it wins, like Laravel's immutable repository), then the
//  .env text through the raw parser (Dotenv/src/Dotenv.arm64.s).
// ============================================================================
.include "ingot.inc"

SECTION_DATA
.p2align 3
_env_buf: .quad 0                   // the .env text (its own mapping), or 0
_env_len: .quad 0

// void _dotenv_env_load() — the whole .env into a private mapping of its own size
// (no cap; it runs before the memory manager is configured, which reads
// MEMORY_LIMIT from here, so it cannot use the arena or the heap)
FN _dotenv_env_load
    ENTER
    LSTR x0, ".env"
    mov x1, #0                      // O_RDONLY
    bl _open
    sxtw x19, w0
    tbnz x19, #63, 9f
    mov x0, x19
    bl _platform_fstat_size
    mov x20, x0
    cmp x20, #0
    b.le 8f
    mov x0, #0
    add x1, x20, #1
    mov x2, #(PROT_READ | PROT_WRITE)
    mov x3, #(MAP_PRIVATE | MAP_ANON)
    bl _platform_sys_mmap
    tbnz x0, #63, 8f
    mov x21, x0
    mov x22, #0
1:  cmp x22, x20
    b.hs 2f
    mov x0, x19
    add x1, x21, x22
    sub x2, x20, x22
    bl _read
    cmp x0, #0
    b.le 2f
    add x22, x22, x0
    b 1b
2:  strb wzr, [x21, x22]
    STG x21, _env_buf, x9
    STG x22, _env_len, x9
8:  mov x0, x19
    bl _close
9:  LEAVE

// (ptr, len) _dotenv_env(key_cstr) — ptr = 0 when undefined: the real environment,
// then the .env text through the raw parser (_dotenv_get)
FN _dotenv_env
    ENTER
    mov x19, x0
    bl _getenv
    cbz x0, 1f
    mov x20, x0
    bl _core_str_len
    mov x1, x0
    mov x0, x20
    LEAVE
1:  LDG x0, _env_buf
    LDG x1, _env_len
    mov x2, x19
    bl _dotenv_get
    LEAVE

// (ptr, len) _dotenv_env_or(key_cstr, default_cstr)
FN _dotenv_env_or
    ENTER
    mov x19, x1
    bl _dotenv_env
    cbnz x0, 1f
    mov x0, x19
    bl _core_str_len
    mov x1, x0
    mov x0, x19
1:  LEAVE

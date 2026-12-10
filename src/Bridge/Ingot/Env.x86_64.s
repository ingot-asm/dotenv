# ============================================================================
#  Illuminate\Support\Env — ingot/dotenv's Ingot bridge (linked when
#  ingot/core is in the build): reads .env at boot, and env() asks the real
#  environment first (it wins, like Laravel's immutable repository), then the
#  .env text through the raw parser (Dotenv/src/Dotenv.x86_64.s).
#  x86-64 port of Env.arm64.s.
# ============================================================================
.include "ingot.inc"

SECTION_DATA
.p2align 3
_env_buf: .quad 0                   # the .env text (its own mapping), or 0
_env_len: .quad 0

# void _dotenv_env_load() — the whole .env into a private mapping of its own size
# (no cap; it runs before the memory manager is configured, which reads
# MEMORY_LIMIT from here, so it cannot use the arena or the heap)
#   rbx fd, r12 size, r13 buffer, r14 bytes read
FN _dotenv_env_load
    ENTER
    LSTR rdi, ".env"
    xor esi, esi                    # O_RDONLY
    call _open
    movsxd rbx, eax
    test rbx, rbx
    js 9f
    mov rdi, rbx
    call _platform_fstat_size
    mov r12, rax
    test r12, r12
    jle 8f
    xor edi, edi
    lea rsi, [r12 + 1]
    mov edx, PROT_READ | PROT_WRITE
    mov ecx, MAP_PRIVATE | MAP_ANON
    call _platform_sys_mmap
    test rax, rax
    js 8f
    mov r13, rax
    xor r14d, r14d
1:  cmp r14, r12
    jae 2f
    mov rdi, rbx
    lea rsi, [r13 + r14]
    mov rdx, r12
    sub rdx, r14
    call _read
    test rax, rax
    jle 2f
    add r14, rax
    jmp 1b
2:  mov byte ptr [r13 + r14], 0
    mov qword ptr [rip + _env_buf], r13
    mov qword ptr [rip + _env_len], r14
8:  mov rdi, rbx
    call _close
9:  LEAVE

# (ptr, len) _dotenv_env(key_cstr) — ptr = 0 when undefined: the real environment,
# then the .env text through the raw parser (_dotenv_get)
#   rbx key, r12 the getenv result
FN _dotenv_env
    ENTER
    mov rbx, rdi
    call _getenv
    test rax, rax
    jz 1f
    mov r12, rax
    mov rdi, rax
    call _core_str_len
    mov rdx, rax
    mov rax, r12
    LEAVE
1:  mov rdi, qword ptr [rip + _env_buf]
    mov rsi, qword ptr [rip + _env_len]
    mov rdx, rbx
    call _dotenv_get
    LEAVE

# (ptr, len) _dotenv_env_or(key_cstr, default_cstr)
FN _dotenv_env_or
    ENTER
    mov rbx, rsi
    call _dotenv_env
    test rax, rax
    jnz 1f
    mov rdi, rbx
    call _core_str_len
    mov rdx, rax
    mov rax, rbx
1:  LEAVE

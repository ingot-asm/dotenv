# ingot/dotenv

A **raw** package (PACKAGES.md, "Raw packages"): the `.env` parser as plain
leaf code with the platform calling convention, usable without Ingot. It
reads the caller's text in place — no copies, no allocation, no state.

Its PHP-facing side — loading `.env` at boot and `env()` (the real
environment wins, like Laravel's immutable repository) — is
`src/Bridge/Ingot/`, linked only when `ingot/core` is in the build.

## Syntax

The phpdotenv subset Ingot implements: lines split on LF, each trimmed
(bytes ≤ `' '` at both ends); empty lines, lines starting with `#` and lines
without `=` are skipped; the key is the trimmed text before the first `=`,
the value the trimmed text after it, with one pair of surrounding double
quotes removed. No escapes, no `${VAR}` interpolation, no multi-line values.

## Entry points

| Function | x86-64 (System V) | arm64 (AAPCS64) |
|---|---|---|
| `int _dotenv_next(iter)` — the next entry: 1 with its key and value filled in, 0 at the end | `rdi` → `rax` | `x0` → `x0` |
| `(ptr, len) _dotenv_get(text, len, key_cstr)` — the first entry whose key equals `key_cstr`; `ptr = 0` when there is none | `rdi, rsi, rdx` → `rax, rdx` | `x0, x1, x2` → `x0, x1` |

Both preserve the callee-saved registers and touch nothing else.

The iterator is a caller-owned block of `DOTENV_ITER_SIZE` (48) bytes
(`dotenv/api.inc`):

| Offset | Field |
|---|---|
| `DOTENV_CUR` (0) | in/out: the next byte to read |
| `DOTENV_END` (8) | in: one past the text |
| `DOTENV_KEY`, `DOTENV_KEY_LEN` (16, 24) | out: the key |
| `DOTENV_VAL`, `DOTENV_VAL_LEN` (32, 40) | out: the value |

Keys and values point into the text.

## Building standalone

`os.inc` (the sections; from `ingot/platform-linux` or `-darwin`) is the
only header from outside the package. `tests/raw.sh` assembles the sources
with no Ingot header, checks nothing is undefined, and runs
`tests/raw/driver.<arch>.s`, a syscall-only program that lists a sample
file's entries and looks up three keys.

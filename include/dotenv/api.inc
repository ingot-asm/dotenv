// ============================================================================
//  dotenv/api.inc — ingot/dotenv's public interface (README.md: the raw API).
//  Pure constants: usable from any assembly file, either architecture.
//
//  The iterator: a caller-owned block of DOTENV_ITER_SIZE bytes. Set
//  DOTENV_CUR / DOTENV_END to the text, then call _dotenv_next until it
//  returns 0; each entry's key and value point INTO the text (no copies).
// ============================================================================
.equ DOTENV_CUR,       0    /* in/out: the next byte to read */
.equ DOTENV_END,       8    /* in: one past the last byte */
.equ DOTENV_KEY,       16   /* out: the key (trimmed) */
.equ DOTENV_KEY_LEN,   24
.equ DOTENV_VAL,       32   /* out: the value (trimmed, one pair of "" removed) */
.equ DOTENV_VAL_LEN,   40
.equ DOTENV_ITER_SIZE, 48

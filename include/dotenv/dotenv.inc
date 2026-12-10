// ============================================================================
//  dotenv/dotenv.inc — what Dotenv's sources include. Dotenv is a RAW package
//  (PACKAGES.md, "Raw packages"): plain leaf code with the platform ABI, no
//  Ingot value, allocator or function; only the platform's sections
//  (os.inc, ingot/platform) and its own constants.
// ============================================================================
.include "os.inc"
.include "dotenv/api.inc"

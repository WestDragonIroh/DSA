# Copilot Instructions for DSA Workspace

## Big picture

Two parallel efforts live here:

1. **[concepts/](../concepts/)** — per-topic textbook implementations of each DS/algo in both `NN.c` and `NN.zig` (sometimes a `.md` explainer). Self-contained, no shared headers. Used to learn/demo a single concept.
2. **[cache/](../cache/)** — the real project: a **single-header generic DSA macro library** ([cache/a.c](../cache/a.c)) plus its Zig mirror ([cache/a.zig](../cache/a.zig), still nascent). Goal: drop-in toolbox for competitive coding. `c.c`/`zig.zig` are scratchpads, `test.c` is the test harness.

Work primarily in [cache/a.c](../cache/a.c). The Zig port follows once C is stable — they intentionally share the same API shape, struct field names, and naming convention.

## a.c architecture (mandatory reading before edits)

- **Builder-flag pattern.** User `#define`s a flag (e.g. `VectorBuilder`, `GraphBuilder`, `StackSLLBuilder`) *before* `#include "a.c"`. The file's dependency block at the top auto-pulls transitively (`GraphMatrixBuilder` → `Vector` + `StackSLL` + `QueueSLL` → `SLL`). After the flag block, each `#ifdef XBuilder` `#undef`s the flag and redefines it as a **function-like macro** `X(NAME, TYPE, ...)` that emits the typed implementation.
- **Naming**: `NAME##_Type_method` for every emitted symbol. `Vector(IV, int, 0)` produces `IV_Vector`, `IV_Vector_init`, `IV_Vector_getAt`, etc. **Note the capital `V`** — `_vector_` is a common bug.
- **Error model**: every fallible function returns `Error` (enum: `ERR_NONE`, `ERR_EMPTY`, `ERR_OVERFLOW`, `ERR_UNDERFLOW`, `ERR_OUT_OF_BOUND`, `ERR_ALLOC_FAILED`). Out-params via trailing `TYPE* out` (nullable). Propagate with `TRY(expr);` (note the intentional trailing `;` in the macro — `TRY(x);` is the canonical call form, never bare `TRY(x)`).
- **All emitted functions are `static inline`** (single-header, multi-TU safe). Don't omit it.
- **Encapsulation rule**: Graph code accesses Vector only via `_len`/`_getAt`/`_setAt`/`_swapRemove`/`_append`/etc. Never touch `->data`/`->len`/`->size` of a Vector from outside its own macro. SLL internals (`->head`/`->next`/`->len`) are still accessed directly — known debt.
- **Performance > clean code** when they conflict (e.g. `GraphMatrix_numEdges` iterates only the upper triangle; swap-remove uses `Vector_swapRemove` not order-preserving removal).
- **Single-edge "min wins" semantics**: `addEdge(a, b, w)` keeps the smaller of existing and new weight. Both `GraphMatrix` and `GraphList` must behave identically — test both backends when changing edge ops.

## Conventions ([cache/NamingConvention.md](../cache/NamingConvention.md))

Same rules apply to C **and** Zig:

| Kind | Style | Example |
|---|---|---|
| variable | `snake_case` | `node_idx`, `out_self` |
| const / macro | `MACRO_CASE` | `ERR_NONE`, `LOG_LEVEL` |
| function | `camelCase` | `addEdge`, `swapRemove` |
| type-returning macro | `PascalCase` | `Vector`, `GraphMatrix` |
| struct / enum / union | `PascalCase` | `Error`, `GraphListEdge` |
| type-linked function | `Type_camelCase` | `Vector_push`, `Graph_addNode` |

## Logging

Six levels gated by `LOG_LEVEL` (0–6). Use:
- `LOG_ERROR` whenever the function returns a non-`ERR_NONE` `Error`
- `LOG_WARN` for handled no-ops on caller misuse (e.g. addNode on existing node)
- `LOG_INFO` for high-level lifecycle (graph init, test suite summary) — **not per-call**
- `LOG_DEBUG` for internal state changes (Vector grow, struct field updates)
- `LOG_TRACE` for per-iteration detail (sort steps, BFS visits)

Tests run at `LOG_LEVEL 2`. Default dev is `3`. Set via `#define LOG_LEVEL N` **before** including `a.c`.

## Toolchain

- **Compiler**: `zig cc` only (Clang under the hood). Don't suggest GCC-specific flags or MSVC pragmas.
- **Env**: Nix devshell, `nix-shell` in workspace root (see [shell.nix](../shell.nix), pins Zig 0.17.0-dev).
- **Build/run a scratch file**: `zig cc -fsanitize=address,undefined -Wall -Wextra cache/test.c -o vectest && ./vectest`
- **Debug**: `gdb` is in the devshell. UBSan+ASan are the first-line debugging tools — use them before adding prints.

## Patterns to repeat

- **Allocation failure**: every `malloc` must check NULL, `LOG_ERROR("Allocation Failed")`, free anything already allocated for this object, return `ERR_ALLOC_FAILED`.
- **Swap-remove for unordered containers**: use `Vector_swapRemove` (O(1)); maintain parallel-vector consistency by swap-removing the *same index* from every parallel vector (see `GraphList_removeNode`).
- **Dependency auto-pull**: when adding a new structure that builds on Vector/SLL/etc., add its `#ifdef` block to the dependency section at the top of `a.c`.
- **Test additions**: append to [cache/test.c](../cache/test.c), follow `test_xxx()` + `RUN(xxx)` pattern, use `CHECK_OK`/`CHECK_ERR`/`CHECK_EQ` macros.

## Known footguns

- `Vector(NAME, TYPE, CMP)` with `CMP = 0` falls back to `(a > b) - (a < b)` — only valid for numeric `TYPE`. For structs, pass a real comparator.
- `Vector_init(&v, NULL, n)` produces `len=0` (the `n` is treated as source-array length, not capacity hint).
- Builder flags are `#define`d (no value); the generator macro of the same name is created after `#undef` — don't confuse `VectorBuilder` (flag) with `Vector(...)` (macro).
- `Graph` wrapper delegates to `GraphMatrix` or `GraphList` via `IMP` token-pasting (`NAME##_Graph##IMP##_method`). Missing the second `##` silently breaks compilation in obscure ways.

## Out of scope / don't suggest

- `gcc`, `cmake`, `make`, MSVC `#pragma region` portability fixes.
- Renaming `pop`/`push`/`enqueue` etc. — verb inconsistency across types is intentional (standard names per DS).
- Multigraph support — single-edge "min wins" is the chosen semantics.
- Hashmap-backed `nodeIndex` — linear scan is accepted current state.

# Plan for the languages

State of December 2026. Fortran, C, C++, Go and Rust run. The next ones, in this order:

| | Aim | Plan |
|---|---|---|
| 1 | `lua`, all of Lua 5.5, written in Lua | [luaseed](https://github.com/lazy-fortran/luaseed/blob/main/docs/plan.md) |
| 2 | `cc`, all of C23, written in C | [cseed](https://github.com/lazy-fortran/cseed/blob/main/docs/plan.md) |
| 3 | Free Pascal | [passeed](https://github.com/lazy-fortran/passeed#plan) |
| 4 | GNAT, with the GCC of cseed | [adaseed](https://github.com/lazy-fortran/adaseed#plan) |
| 5 | `python`, all of Python, written in Python | [pyseed](https://github.com/lazy-fortran/pyseed#plan) |

## Which languages get a way of their own

A compiler for the language is written in the language itself, an existing one or ours. C++ grows from C. Programs in C, such as the usual Lua and CPython, are built by our GCC. cseed has `make lua` and `make python` for them.

## Names of commands

A finished tool has its usual name: `ffc`, `cc`, `gcc`, `g++`, `go`, `lua`, `python`, `fpc`, `gnat`, `rustc`. The steps before it have short names, such as `l1` and `l2`. The one-line script takes a language only when it works.

## Operating systems

1. The small compilers read and write bytes only and run wherever the table of five operations exists.
2. In a complete tool, everything that needs a system, such as files, time and other programs, stands in one small file for each system: Linux, FortOS.
3. Every repository gets a list `steps`, with which FortOS builds it.
4. What is downloaded has a fixed hash and is not stored in a repository.

What this means for FortOS and its USB stick stands in the [roadmap of FortOS](https://github.com/lazy-fortran/fortos/blob/main/ROADMAP.md).

## Common optimiser

Aim: programs as fast as with `clang -O3` and `flang -O3`, without LLVM. The optimiser is written in Fortran and used by all of our own compilers. The working name of its repository is `fortback`, still to be confirmed.

```text
ffc ── modules in the same program ──┐
cc, lua, others ── bytes in a pipe ──┴─ intermediate language of ffc ─ optimiser ─ machine code
```

- It works on the [intermediate language of ffc](https://github.com/lazy-fortran/ffc/blob/main/docs/ir.md), not on A2, where types, loops and knowledge about overlapping memory are lost.
- Fast mode: one pass to machine code, without assembler and linker, one thread per procedure.
- Optimised mode: registers, inlining, constant and common expressions, loops, vectors.
- Every compiler keeps its simple output in A2, so none needs the optimiser to be built. Go and rustc have their own.
- LLVM serves only as a comparison in tests.

Order:

1. ffc writes machine code directly from its intermediate language.
2. Four things in ffc are solved: calls of C and assembly bypass the intermediate language, the stored library is A2 text, numbers with 16 bytes are calls of the runtime library, and two modules come from FortFront.
3. The back end moves to its own repository together with its history. Nothing is copied before.
   Done on 2026-12-29: [fortback](https://github.com/lazy-fortran/fortback), which ffc pins at a fixed commit.
   Steps 1, 2 and 4 are now items of its [plan](https://github.com/lazy-fortran/fortback/blob/main/PLAN.md).
4. The intermediate language learns what is missing: memory that does not overlap, independent iterations, alignment, local variables without an address, counted loops, properties of functions, places in the source, `volatile` and atomic access. For C also bit-fields, variable
   arguments, computed jumps and `setjmp`.

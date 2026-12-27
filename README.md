# fortseed

Compilers from a few bytes: a seed of 107 to 152 bytes, two assemblers and F0, a small Fortran compiler written in assembly. Every other language
starts here and seeds itself, without C, unless the language is C.

```
seed   pairs of hexadecimal digits → bytes                written in bytes
A1     the same with names for positions                  written for the seed
A2     assembly language, the same for every processor    written for A1
F0     subset of Fortran → A2                             written in A2
```

A starter runs these programs under Linux. It is the only file that knows Linux.

```sh
make -j4 test                 # for this computer: x86-64, ARM64 (aarch64) or RISC-V (riscv64)
make -j4 test ARCH=aarch64    # for another processor, with qemu-user
```

The build needs `sed` and `xxd`, which turn the digits of the seed and the starter into bytes. The seed then checks both. The tests also need `gfortran` and the GNU assembler.

## Size

Lines with code, all of them to be read by somebody who wants to trust the result, and bytes of the program:

| | x86-64 | RISC-V | ARM64 |
|---|---:|---:|---:|
| starter for Linux | 136 (463 bytes) | 120 (548) | 118 (540) |
| seed | 35 (107) | 38 (152) | 37 (148) |
| A1 | 120 (405) | 146 (584) | 125 (500) |
| A2 | 452 (2,286) | 687 (3,313) | 556 (2,827) |
| F0, common to all | 2,106 | 2,106 | 2,106 |

`stage.mk` holds the rules with which the other repositories build and test their stages.

## Languages

`docs/` defines them: [seed format, A1, A2](docs/assembly.md) and [F0](docs/f0.md). What is not defined is rejected.
`runtime.a2` holds the operations that the first compilers of all other languages use, `f0_runtime.a2` those of F0.

## The languages that start here

| Repository | Path | State |
|---|---|---|
| [ffc](https://github.com/lazy-fortran/ffc), Fortran and C | F1 → ffc | runs, F1 still stands in [FortOS](https://github.com/lazy-fortran/fortos) |
| [cseed](https://github.com/lazy-fortran/cseed) | C1 → C2 … → TinyCC → GCC | C2 is built from the seed |
| [goseed](https://github.com/lazy-fortran/goseed) | G1 → G2 … → Go 1.5 → present Go | G2 is built from the seed |
| [pyseed](https://github.com/lazy-fortran/pyseed) | Py1 → Py2 … → PyPy, or a compiler of our own | Py2 translates itself |
| [passeed](https://github.com/lazy-fortran/passeed) | Pa1 → Pa2 … → Free Pascal | plan |
| [luaseed](https://github.com/lazy-fortran/luaseed) | L1 → L2 …, Lua in Lua | plan |
| [adaseed](https://github.com/lazy-fortran/adaseed) | Ad1 → Ad2 …, Ada in Ada | Ad2 translates itself |
| [rustseed](https://github.com/lazy-fortran/rustseed) | R1 → R2 … → rustc | R2 translates itself |

Until its stage 1 exists, as in cseed, stage 2 is built by the usual compiler of its language. [FortOS](https://github.com/lazy-fortran/fortos), the operating system, needs fortseed and ffc only.

### Rules for all of them

1. Stage 1 is written in the Fortran of F0 and translates exactly the language in which stage 2 is written. No other Fortran is used.
2. From stage 2 on, a compiler is written in its own language and translates itself to the same bytes.
3. A stage adds files to the previous one and shares the others unchanged. The shared files stay in the simpler subset.
4. A stage exists only if it saves more lines to read than it costs. The number of stages stays open until that is measured.
5. The first stages have four safety rules: the unknown is rejected, every index and division is checked while the program runs, arguments must match the procedure, memory is
   never freed. The full safety of a language belongs in its last stage.
6. Existing compilers such as TinyCC, Go or Free Pascal are downloaded with a hash and never stored.
7. A stage that becomes a full compiler gets a name of its own, like ffc.
8. A repository contains its own language only: compilers, tools and test programs in C for cseed, in Go for goseed, and so on. Exceptions are stage 1 and the Makefile.
   There are no scripts. Tools of fortseed are written in Fortran, the only language that it contains besides its assembly.

### Licences and names

1. All code here is our own. We do not copy or translate code of other compilers, also not from memory.
2. Languages, interfaces and file formats are reimplemented from their public definitions. Our own programs may offer the same interface as others, such as the functions of a C library.
3. A definition or a test of others is used where its licence allows it, and named with its source. Texts of standards are not stored here.
4. Downloaded programs keep their licence and their name. Changes to a program under the GPL are published under the GPL, in a repository of their own.
5. Rust, Go, Python and other names are trademarks of their owners. We use them to name the languages. Our projects are independent of the owners and not endorsed by them, and our compilers do
   not carry these names.

## Plan

Everything here may be redesigned completely: the number of steps, the languages of A1, A2 and F0, and their technique. Three things are fixed. The start is a program small enough to
check by hand, the input of F0 is valid standard Fortran, and the four safety rules hold for the stages above. The aim is the smallest sum

> lines of starter, seed, A1 and A2, for every processor + F0 + runtime + all first stages F1, C1, G1, Py1, Pa1, L1, Ad1, R1

because this sum is what a reader has to check. Bytes and assembly count more than Fortran, since they take longer to
read. Languages follow from their users and are therefore fixed last, from the top down: first stages, then F0, then A2, then A1.

1. Write a shorter F1 of about 15,000 tokens instead of 26,000, with the present F0. F1 may be redesigned completely, like all stages. C1 (832 lines, 5,800 tokens) and G1 (911 lines, 6,700 tokens) are done.
   What made them short: `c2.c` and `g2.go` were changed so that they need less from stage 1, and all values have 64 bits.
2. Count which constructs they use and how often. For each construct, compare its cost in F0 with the lines that it saves in all first stages together. Records, constant
   tables, `select case` and more than one source file, for a tokenizer and an A2 writer that all first stages share, are the first candidates.
   C1 and G1 have the same profile, here C1 / G1: calls 344 / 341, `if` with one statement 79 / 85, comparisons with 0 or 1 72 / 67, `ichar` of a constant 54 / 61, `do` 27 / 27, functions 8 / 8.
   `logical` functions and symbols written as texts would save most. Neither uses `cycle`, `achar`, `.not.`, arrays of characters or `intent(inout)`.
3. Compare designs of F0 with this sum: the present one, a table-driven parser, and a smaller Fortran in A2 that translates a larger one written in Fortran.
4. Do the same for A2 and A1. A2 lacks a shift to the right that keeps the sign. G1, G2 and R2 need six instructions for it. A2 exists three times, although only its table of instructions depends on the processor. Candidates are a common part written once in A2 and
   translated on every processor by a smaller A2 that knows few instructions, an A2 without A1, and an A1 with conditional jumps to names.
5. Decide on checks of indices in F0. The first stages run only on sources that we have read, but every other stage has the checks.
6. Let ffc and FortOS build from this repository instead of their own copy.

Open:

- A2 has no real numbers, no 16-bit and no unsigned operations, no vectors and no atomic operations. PyPy or a fast compiler needs some of them. ffc writes them as bytes today.
- `call` pushes the return address without the processor's own instruction on RISC-V and ARM64, which costs time and keeps A2 small.
- One command that rebuilds everything and compares the hashes with published ones.

MIT licence. Until December 2026 these files were part of FortOS, and their history came with them.

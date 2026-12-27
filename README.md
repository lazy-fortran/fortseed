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

## Languages

`docs/` defines them: [seed format, A1, A2](docs/assembly.md) and [F0](docs/f0.md). What is not defined is rejected.
`runtime.a2` holds the operations that the first compilers of all other languages use, `f0_runtime.a2` those of F0.

## The languages that start here

| Repository | Path | State |
|---|---|---|
| [ffc](https://github.com/lazy-fortran/ffc), Fortran and C | F1 → ffc | runs, F1 still stands in [FortOS](https://github.com/lazy-fortran/fortos) |
| [cseed](https://github.com/lazy-fortran/cseed) | C1 → C2 … → TinyCC → GCC | C2 translates itself |
| [goseed](https://github.com/lazy-fortran/goseed) | G1 → G2 … → Go 1.5 → present Go | G2 translates itself |
| [pyseed](https://github.com/lazy-fortran/pyseed) | Py1 → Py2 … → PyPy, or a compiler of our own | Py2 translates itself |
| [passeed](https://github.com/lazy-fortran/passeed) | Pa1 → Pa2 … → Free Pascal | plan |
| [luaseed](https://github.com/lazy-fortran/luaseed) | L1 → L2 …, Lua in Lua | plan |
| [adaseed](https://github.com/lazy-fortran/adaseed) | Ad1 → Ad2 …, Ada in Ada | Ad2 translates itself |
| [rustseed](https://github.com/lazy-fortran/rustseed) | R1 → R2 … → rustc | R2 translates itself |

Until its stage 1 exists, stage 2 is built by the usual compiler of its language. [FortOS](https://github.com/lazy-fortran/fortos), the operating system, needs fortseed and ffc only.

### Rules for all of them

1. Stage 1 is written in the Fortran of F0 and translates exactly the language in which stage 2 is written. No other Fortran is used.
2. From stage 2 on, a compiler is written in its own language and translates itself to the same bytes.
3. A stage adds files to the previous one and shares the others unchanged. The shared files stay in the simpler subset.
4. A stage exists only if it saves more lines to read than it costs. The number of stages stays open until that is measured.
5. The first stages have four safety rules: the unknown is rejected, every index and division is checked while the program runs, arguments must match the procedure, memory is
   never freed. The full safety of a language belongs in its last stage.
6. Existing compilers such as TinyCC, Go or Free Pascal are downloaded with a hash and never stored.
7. A stage that becomes a full compiler gets a name of its own, like ffc.

## Plan

The language of F0 follows from its users and is therefore fixed last. Today it is the one that F1 needed.

1. Write C1 and G1, and a shorter F1 of about 15,000 tokens instead of 26,000, with the present F0.
2. Count which constructs F1, C1, G1 and the next first stages use. Remove from F0 what nobody uses, add what saves more lines in all of them together than it costs in F0.
3. Decide on checks of indices in F0. The first stages run only on sources that we have read, but every other stage has them.
4. Let ffc and FortOS build from this repository instead of their own copy.

Open:

- A2 has no real numbers, no 16-bit and no unsigned operations, no vectors and no atomic operations. PyPy or a fast compiler needs some of them. ffc writes them as bytes today.
- `call` pushes the return address without the processor's own instruction on RISC-V and ARM64, which costs time and keeps A2 small.
- One command that rebuilds everything and compares the hashes with published ones.

MIT licence. Until December 2026 these files were part of FortOS, and their history came with them.

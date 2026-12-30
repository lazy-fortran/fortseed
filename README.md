# fortseed

Compilers from a few bytes: a seed of 107 to 152 bytes, two assemblers and F0, a small Fortran compiler written in assembly. Every other language
starts here and seeds itself, without C, unless the language is C.

[Grow a compiler in your browser](https://lazy-fortran.github.io/seed/), or build C, Go and Rust with one command: [seed](https://github.com/lazy-fortran/seed).

```
seed   pairs of hexadecimal digits → bytes                written in bytes
A1     bytes, names and definitions                       written for the seed
A2     assembly language, the same for every processor    written in A2, translated by A1 and then by itself
F0     subset of Fortran → A2                             written in A2
```

A starter runs these programs under Linux. It is the only file that knows Linux.

```sh
sh bootstrap.sh               # for this computer: x86-64, ARM64 (aarch64) or RISC-V (riscv64), into build/x86_64
sh bootstrap.sh aarch64       # for another processor, with qemu-user
fo test                       # tests this processor and all others that qemu-user runs here
```

The build takes less than a second and needs a shell with `cat`, `cmp`, `cksum` and `sed`. The shell turns the digits of the seed and the starter into bytes, and the seed then checks both. The tests are
written in Fortran and need `gfortran`, the GNU assembler and [fo](https://github.com/lazy-fortran/fo) or fpm.

## Size

Lines with code, all of them to be read by somebody who wants to trust the result, and bytes of the program:

| | x86-64 | RISC-V | ARM64 |
|---|---:|---:|---:|
| starter for Linux | 136 (463 bytes) | 120 (548) | 118 (540) |
| seed | 35 (107) | 38 (152) | 37 (148) |
| A1 | 186 (666) | 193 (772) | 189 (756) |
| the 79 instructions that A1 needs for A2 | 79 | 79 | 79 |
| A2, common to all | 351 (3,369) | 351 (5,371) | 351 (4,684) |
| A2, table of the processor | 61 | 67 | 62 |
| F0, common to all | 1,038 | 1,038 | 1,038 |
| `first_stage.f90`, the common part of all first stages | 371 | 371 | 371 |
| `small_language.f90`, the common part of all but F1 | 342 | 342 | 342 |

`language.sh` has what the other repositories need to build their stages, and `library/` what they need to test them.

## Languages

`docs/` defines them: [seed format, A1, A2](docs/assembly.md) and [F0](docs/f0.md). The [rationale](docs/rationale.md) gives the reasons for Fortran. What is not defined is rejected.
`first_stage.f90` is the common part of the first compilers of all languages: source, names, tokens, errors, output. `small_language.f90` adds the
meaning of names, functions and expressions for languages with numbers, truth values and arrays only: C1, G1 and R1. `runtime.a2` holds the operations that every translated
program uses, `f0_runtime.a2` the few more of F0.

## The languages that start here

| Repository | Path | State |
|---|---|---|
| [ffc](https://github.com/lazy-fortran/ffc), Fortran and C | F1 → ffc | runs, built from the seed |
| [cseed](https://github.com/lazy-fortran/cseed) | C1 → C2 → C3 → GCC 4.0.4 → GCC 16.2 | GCC for C and C++ is built from the seed on x86-64 |
| [linuxseed](https://github.com/lazy-fortran/linuxseed) | GCC 4.0.4 of ffc or cseed → GCC 15.3 → Linux 6.12 with musl and BusyBox | runs, build lists under the licences of these programs |
| [goseed](https://github.com/lazy-fortran/goseed) | G1 → G2 → G3 → Go 1.5.4 → Go 1.27.5 | Go 1.27.5 is built from the seed, the same bytes as the official one |
| [pyseed](https://github.com/lazy-fortran/pyseed) | Py2 | translates itself, for the [comparison of languages](https://github.com/lazy-fortran/seedbench) |
| [luaseed](https://github.com/lazy-fortran/luaseed) | L1 → L2 → `lua` | L2 is built from the seed and translates itself. All of Lua is planned |
| [passeed](https://github.com/lazy-fortran/passeed) | Pa1 → Pa2 … → Free Pascal | plan |
| [adaseed](https://github.com/lazy-fortran/adaseed) | Ad1 → Ad2 … → GNAT | Ad2 translates itself |
| [rustseed](https://github.com/lazy-fortran/rustseed) | R1 → R2 → R3 → rustc | rustc 1.100 and `cargo` are built from the seed on x86-64. rustc translates itself to the same bytes, also when the first one comes from the official rustc |

A language gets a way of its own if its usual compiler needs itself. C++ grows from C, as GCC does. For Lua and Python these will be ours. The programs behind Perl or Ruby are written in C, so GCC builds them as usual.

Until its stage 1 exists, stage 2 is built by the usual compiler of its language. FortOS, the operating system, needs fortseed and ffc only.

### Rules for all of them

1. Stage 1 is written in the Fortran of F0, on top of `first_stage.f90` and, except for F1, `small_language.f90`, and translates exactly the language in which stage 2 is written. No other Fortran is used.
2. From stage 2 on, a compiler is written in its own language and translates itself to the same bytes.
3. A stage adds files to the previous one and shares the others unchanged. The shared files stay in the simpler subset.
4. A stage exists only if it saves more lines to read than it costs. The number of stages stays open until that is measured.
5. The first stages have four safety rules: the unknown is rejected, every index and division is checked while the program runs, arguments must match the procedure, memory is
   never freed. The full safety of a language belongs in its last stage.
6. Existing compilers such as TinyCC, Go or Free Pascal are downloaded with a hash and never stored.
7. A stage that becomes a full compiler gets a name of its own, like ffc.
8. A repository contains its own language only: compilers, tools and test programs in C for cseed, in Go for goseed, and so on. Exceptions are stage 1, the scripts, `fpm.toml` and the test programs in `test/`.
   There are no other scripts. Tools of fortseed are written in Fortran, the only language that it contains besides its assembly.

### Licences and names

1. All code here is our own. We do not copy or translate code of other compilers, also not from memory.
2. Languages, interfaces and file formats are reimplemented from their public definitions. Our own programs may offer the same interface as others, such as the functions of a C library.
3. A definition or a test of others is used where its licence allows it, and named with its source. Texts of standards are not stored here.
4. Downloaded programs keep their licence and their name. Changes to a program under the GPL are published under the GPL, in a repository of their own.
5. Rust, Go, Python and other names are trademarks of their owners. We use them to name the languages. Our projects are independent of the owners and not endorsed by them, and our compilers do
   not carry these names.

## Plan

[docs/plan.md](docs/plan.md) has the next languages and the common optimiser. This section is about the steps in this repository.

Everything here may be redesigned completely: the number of steps, the languages of A1, A2 and F0, and their technique. Three things are fixed. The start is a program small enough to
check by hand, the input of F0 is valid standard Fortran, and the four safety rules hold for the stages above. The aim is the smallest sum

> lines of starter, seed, A1 and A2, for every processor + F0 + runtime + all first stages F1, C1, G1, Py1, Pa1, L1, Ad1, R1

because this sum is what a reader has to check. Bytes and assembly count more than Fortran, since they take longer to
read. Languages follow from their users and are therefore fixed last, from the top down: first stages, then F0, then A2, then A1.

1. Done: short first stages for four languages, C1 (384 lines, 2,300 tokens), G1 (412 lines, 2,600 tokens), R1 (548 lines, 3,400 tokens) and F1 (1,394 lines, 10,100 tokens). Py1 and Ad1 are next.
   What C1, G1 and R1 share is written once, which made the three together 17 % shorter. F1 is longer because it translates ffc directly,
   a source of 24,000 lines, and not a small second stage. An F2 in between would add more lines than it saves.
2. Done: F0 designed again for C1, G1 and F1. Its grammar is a table in which every rule also contains the instructions to write. It has half the lines of the first version, checks indices and
   divisions, and learned only what the first stages need: `module` for the file that they share, and `logical`.
3. Use fewer constructs in the sources that the first stages translate, where these stay as readable, and remove them from the first stages.
4. Done: A2 is one program for all processors, written in its own language. Another processor needs a starter, a seed, A1 and two tables. Before, A2 was written three times in machine
   code. From the starter to A2, three processors need 1,830 lines instead of 2,570, of which 1,289 are machine code. Before, all of them were.
5. Done: ffc and FortOS build from this repository.

Open:

- A2 has no real numbers, no 16-bit and no unsigned operations, no vectors and no atomic operations. PyPy or a fast compiler needs some of them. ffc writes them as bytes today.
- `call` pushes the return address without the processor's own instruction on RISC-V and ARM64, which costs time and keeps A2 small.

The licence is [MIT](LICENSE), as is usual for Fortran, unless you choose another one. You may take these files, as you like, under any other licence that the Open Source Initiative has approved, now or later, as long as the copyright notice stays. So every
language that is built on this seed can use its usual licence.

Until December 2026 these files were part of FortOS, and their history came with them. [Origin, prior art and licences](docs/origin.md) names the projects that did this before us, above all
[stage0](https://github.com/oriansj/stage0-posix), [GNU Mes](https://www.gnu.org/software/mes/) and [live-bootstrap](https://github.com/fosslinux/live-bootstrap), what we took from them, and what the files here are made of.

## No warranty, no liability

This applies whichever licence you choose, and in addition to its own terms:

- Everything here is provided free of charge and as it is, without warranty of any kind, whether express or implied. That includes fitness for a purpose, freedom from errors, security and the rights of others.
- As far as the law permits, the authors and contributors are not liable for any damage, direct or indirect, that arises from this software, from its use, from programs made with it, or from the fact that it
  cannot be used. That includes lost data, lost profit, interrupted work, damaged devices and gaps in security.
- Nobody is obliged to give support, corrections or updates.
- You use it at your own risk and check yourself whether it suits your purpose. It is not made for uses where an error could endanger people, property or the environment.

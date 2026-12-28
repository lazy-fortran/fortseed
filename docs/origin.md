# Origin, prior art and licences

Building compilers from a few hand-written bytes is not our idea. Others did it first, and further than we have. This page names them, says what we took, and
what the files here are made of.

## Prior art

| Work | Result | Licence |
|---|---|---|
| Ken Thompson, [Reflections on Trusting Trust](https://doi.org/10.1145/358198.358210), 1984 | A compiler can pass on a change that no source shows. This is the reason for all of the following | |
| David A. Wheeler, [Diverse Double-Compiling](https://dwheeler.com/trusting-trust/), 2005 and 2009 | Build a compiler with a second, independent one and compare the bytes | |
| [bootstrappable.org](https://bootstrappable.org/) | The community that made the subject a common aim of several projects | |
| [stage0](https://github.com/oriansj/stage0-posix) by Jeremiah Orians and others | hex0, a program that translates commented hexadecimal digits, itself included: 181 bytes on x86, 229 on x86-64, 392 on RISC-V. From there to M2-Planet, a compiler for a subset of C | GPL-3.0-or-later |
| [GNU Mes](https://www.gnu.org/software/mes/) by Janneke Nieuwenhuizen and others | a Scheme interpreter and a C compiler that build each other and TinyCC | GPL-3.0-or-later |
| [GNU Guix](https://guix.gnu.org/en/blog/2023/the-full-source-bootstrap-building-from-source-all-the-way-down/), 2023 | the first distribution whose more than 22,000 packages start at one program of 357 bytes | GPL-3.0-or-later |
| [live-bootstrap](https://github.com/fosslinux/live-bootstrap) by Andrius Štikonas, Samuel Tyler, Paul Dersey and others | from hex0 to a present GCC and a working system, automatic and reproducible | its own files GPL-3.0-or-later |
| [builder-hex0](https://github.com/ironmeld/builder-hex0) by Richard Masters | the same start without an operating system, in less than 4,096 bytes | MIT |
| [mrustc](https://github.com/thepowersgang/mrustc) by John Hodge | a Rust compiler in C++ that builds rustc 1.90 and, from it, the same bytes as the official 1.91.1 | MIT |
| [CC500](https://web.archive.org/web/2016/http://homepage.ntlworld.com/edmund.grimley-evans/cc500/) by Edmund Grimley Evans | a C compiler of 750 lines that translates itself and writes the program directly | |
| [TinyCC](https://bellard.org/tcc/) by Fabrice Bellard and others | the small C compiler through which stage0, Mes and live-bootstrap reach GCC | LGPL-2.1-or-later |

## Ideas that we took from them

- The first step reads commented hexadecimal digits: hex0 of stage0. Our seed is shorter (107 bytes on x86-64) because reading, writing and the program header are in a separate starter of 463 bytes. Together both are
  longer than hex0.
- The order of the versions of GCC from 4.0.4 on: live-bootstrap.
- Every compiler here is also built by an independent one, and both have to write the same bytes: Wheeler's method.
- The way to rustc through its Cranelift back end needs no LLVM. [Cranelift](https://cranelift.dev/) comes from the Bytecode Alliance, and its use in rustc from [bjorn3](https://github.com/rust-lang/rustc_codegen_cranelift) and others.

## What is different here

- The first readable language is a subset of ISO Fortran instead of C or Scheme.
- Go, Rust, Ada and Python start directly from it, so that their way contains no C.
- One assembler, written once in its own language, serves x86-64, RISC-V and ARM64.

## Origin of the files

Everything in this repository and in those of the languages was written for it, by Christopher Albert with the help of AI programs, from language definitions, processor manuals and the published interfaces of the
programs in question. No code was copied or translated from another compiler.

This was also measured, in December 2026. Compared were rows of three lines, without blanks and comments:

| Ours | With | Same rows |
|---|---|---|
| cseed | M2-Planet, mrustc, live-bootstrap, TinyCC 0.9.27 | none |
| goseed | the library and tools of Go 1.5.4 | 8, all declarations of `os` and `reflect` that programs rely on |
| rustseed | rustc 1.100 with library, packages and `cargo` | 90, of which 80 are declarations and short access functions of the interfaces `proc_macro` and `panic_abort`, and 10 consist of common words such as `#[derive(Clone, Copy)]`. None is in R3 |

Seed and starter share no more than 4 bytes in a row with hex0, except for the header of a program for Linux (41 bytes on x86-64, 55 on RISC-V), which the format prescribes. The comparison finds copied text. It does not
find a rewritten idea.

Names, order and types in these declarations belong to the interfaces of Go (BSD-3-Clause, © The Go Authors) and Rust (MIT or Apache-2.0, © The Rust Project Contributors).

## Programs of others

They are downloaded when needed, compared with a hash, and not stored here. They keep their names and licences, also in what is built from them: GCC (GPL), TinyCC (LGPL), Go (BSD-3-Clause), rustc, `cargo` and
Cranelift (MIT or Apache-2.0, Cranelift Apache-2.0 with the LLVM exception), rustls and other packages from crates.io (each with its own licence in its source). Whoever passes on a program built this way has to follow these licences.

A mistake or a missing name on this page is an error like any other. Please open an issue.

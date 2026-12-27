# Choice of Fortran for F0

Fortran is the language of F0 because its text states what a procedure reads and writes, because independent compilers check the same text more completely than for the
alternatives of similar length, and because an ISO standard defines it. It is not the shortest choice. A subset of Go comes closest.

## The task

F0 is the first language above assembly. The first compilers of all other languages are written in it, and everybody who wants to trust them has to read F0 and these compilers. So a
language for F0 should have

1. a small translator, since that one is written in assembly,
2. short first compilers,
3. text that can be read without looking elsewhere,
4. a check by compilers that we did not write,
5. a definition that is independent of us and of one implementation, and stays valid for decades.

## Arguments for Fortran

**The text shows what is written.** The head of a procedure states the direction of every argument, and a compiler checks it. Functions are `pure` and change nothing, so `if (is_digit(c))` only asks. Only
`call` changes something, and by rule 3 of [F0](f0.md) the changed arguments stand last:

```fortran
subroutine keep(first, last, name)
  integer, intent(in) :: first, last
  integer, intent(out) :: name
```

All local variables stand at the top of a procedure, and `implicit none` rejects undeclared names.

**Other compilers check the same text.** `gfortran` rejects wrong types, assignments to `intent(in)` and functions that change something. While the program runs, it stops at a wrong index and at a result
outside of 32 bits. Every build compares the output of the program built from the seed with that of the program built by gfortran. Flang and LFortran can be used in the same way.

**The definition is an ISO standard.** What a program means is not decided by us. The [draft of Fortran 2028](https://j3-fortran.org/doc/year/26/26-007r1.pdf) contains Fortran 2023 except for a few listed
differences. It declares the implicit types of undeclared names obsolescent.

**The translator is small.** F0 has 77 lines of grammar and 1,038 lines in total. It needs one pass, no list of types and no optimisation.

**The path has no C in it, unless the language is C.** Go, Ada, Python or Rust can start here without a C compiler.

**Subsets grow into the full language.** The Fortran of F0 is contained in that of [F1](https://github.com/lazy-fortran/ffc), and both in ISO Fortran. Text written for F0 is translated unchanged by
every later compiler. The [standard](https://github.com/lazy-fortran/standard/blob/main/docs/languages.md) repository describes this ladder and Safe Fortran, the subset for programs that need more than F0
offers.

## Arguments against Fortran

- It has more words than needed: `call`, `end subroutine name`, declarations of arguments apart from the head.
- Characters are no numbers, so the programs contain many `ichar('x')`.
- An argument is passed by address. Changing the same variable in two ways within one call is forbidden but not always noticed.
- F0 itself checks neither types nor `intent`. For these the first compilers depend on the check by gfortran.
- Fewer people know Fortran than C, Go or Python.

## Comparison

Length means the number of tokens of the common part of the first stages, C1 and G1. The number for C follows from the constructs counted in these files. All others are estimates.

| Language | Length | Check by other compilers | Definition | Against it |
|---|---|---|---|---|
| Fortran | 10,500 tokens | types, direction of arguments, indices, overflow | ISO | words |
| C | -1 % | types. Indices and overflow with sanitizers | ISO | every language would start from C, arrays do not know their length |
| Go | -8 to -10 % | types, indices, unused variables | specification of one project | overflow is no error, no direction of arguments |
| Pascal, Oberon | -5 % | types, indices | ISO for Pascal | few compilers, weak texts in Pascal |
| Ada with SPARK | +5 % | types, indices, overflow, proofs | ISO | words, larger translator |
| Rust | +10 % | types, indices, overflow, memory | no ISO standard | state in global variables needs `unsafe` |
| Python | -15 % | nearly none before the program runs | manual of one project | a misspelled name is a new variable, index -1 is valid |
| Forth | -20 % | none | ISO | the reader has to follow the stack |
| own notation | shorter | none | none | nobody else can check it |

The ordinary languages differ by 15 % or less. The design of F0 matters more: the second version of F0 has half the lines of the first one, and C1 and G1 became a third shorter by a common part.

A choice for the shortest programs alone would be Python or a notation of our own. A project that wants proofs would choose Ada with SPARK. For short and checked text without a preference for an ISO
standard, Go is as good a choice.

## Open question

F0 follows a grammar in its own notation, which stands in `f0.a2`. C1 and G1 could be such tables, too, with the special cases in Fortran. This could shorten them, but no other compiler could run the
tables. An experiment with C1 has to show whether the gain is worth that.

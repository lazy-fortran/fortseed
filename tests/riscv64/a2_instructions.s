# The file a2_instructions.a2 in the notation of GNU as. The bytes have to be the same
.option norvc
.option norelax
.macro number r, n
 lui \r, %hi(\n)
 addiw \r, \r, %lo(\n)
.endm
.macro place b, n
 lui x5, %hi(\n)
 add x5, x5, \b
.endm
.macro wide r, n
 auipc x5, 0
 lwu \r, 24(x5)
 lw x5, 28(x5)
 slli x5, x5, 32
 add \r, \r, x5
 j .+12
 .quad \n
.endm
.macro far d
1: auipc x5, %pcrel_hi(\d)
 jalr x0, %pcrel_lo(1b)(x5)
.endm
.macro save size
 auipc x1, 0
 addi x1, x1, \size
 addi x2, x2, -8
 sd x1, 0(x2)
.endm
wide x18, 0x123456789abcdef0
li x25, 5
number x21, 0x7ff
number x20, 0x12345fff
wide x24, 0xffffffff
mv x19, x24
add x20, x20, x23
number x5, -8
add x21, x21, x5
sub x22, x22, x19
mul x23, x23, x20
div x24, x24, x21
rem x18, x18, x22
and x19, x19, x25
or x25, x25, x19
xor x20, x20, x21
sll x21, x21, x22
srl x22, x22, x21
sra x23, x23, x20
sext.w x23, x23
xor x24, x24, x19
seqz x24, x24
slt x19, x19, x24
slt x20, x25, x20
xori x20, x20, 1
place x22, 0x10
lbu x19, 0x10(x5)
place x23, -0x10
lw x22, -0x10(x5)
place x19, 0x12345678
ld x23, %lo(0x12345678)(x5)
place x22, 0x10
sb x20, 0x10(x5)
place x18, 0x20
sw x22, 0x20(x5)
place x23, -8
sd x25, -8(x5)
save 20
jalr x0, 0(x21)
addi x5, x22, 3
andi x5, x5, -4
jr x5
ld x1, 0(x2)
addi x2, x2, 8
ret
addi x2, x2, -8
sd x23, 0(x2)
ld x20, 0(x2)
addi x2, x2, 8
mv x24, x2
mv x2, x19
number x5, 0x1234
sub x2, x2, x5
number x5, 0x40
add x2, x2, x5
.byte 0xf4, 0, 0, 0
.zero 4
.ascii "!:"
.byte 0, 0
here:
auipc x21, 0
lw x5, 16(x21)
add x21, x21, x5
j .+8
.long here - (. - 16)
far here
bne x19, x20, .+12
far here
beq x21, x22, .+12
far there
bge x23, x24, .+12
far here
blt x18, x25, .+12
far there
number x5, 0x21
bne x18, x5, .+12
far here
number x5, -1
beq x24, x5, .+12
far there
bltu x19, x24, .+12
far here
number x5, 0x21
bltu x20, x5, .+12
far there
save 24
far there
there:

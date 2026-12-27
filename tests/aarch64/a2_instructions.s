// The file a2_instructions.a2 in the notation of GNU as. The bytes have to be the same
.macro number n
 movz w9, #((\n) & 0xffff)
 movk w9, #(((\n) >> 16) & 0xffff), lsl 16
.endm
.macro save
 adr x9, .+12
 str x9, [x28, -8]!
.endm
movz x19, 0xdef0
movk x19, 0x9abc, lsl 16
movk x19, 0x5678, lsl 32
movk x19, 0x1234, lsl 48
movz w26, 5
movz w22, 0x7ff
movk w22, 0, lsl 16
movz w21, 0x5fff
movk w21, 0x1234, lsl 16
movz x25, 0xffff
movk x25, 0xffff, lsl 16
movk x25, 0, lsl 32
movk x25, 0, lsl 48
mov x20, x25
add x21, x21, x24
number -8
add x22, x22, w9, sxtw
sub x23, x23, x20
mul x24, x24, x21
sdiv x25, x25, x22
sdiv x9, x19, x23
mul x9, x9, x23
sub x19, x19, x9
and x20, x20, x26
orr x26, x26, x20
eor x21, x21, x22
lsl x22, x22, x23
lsr x23, x23, x22
asr x24, x24, x21
sxtw x24, w24
cmp x25, x20
cset x25, eq
cmp x20, x25
cset x20, lt
cmp x21, x26
cset x21, le
number 0x10
ldrb w20, [x23, w9, sxtw]
number -0x10
ldrsw x23, [x24, w9, sxtw]
number 0x12345678
ldr x24, [x20, w9, sxtw]
number 0x10
strb w21, [x23, w9, sxtw]
number 0x20
str w23, [x19, w9, sxtw]
number -8
str x26, [x24, w9, sxtw]
save
br x22
add x9, x23, 3
and x9, x9, -4
br x9
ldr x9, [x28], 8
br x9
str x24, [x28, -8]!
ldr x21, [x28], 8
mov x25, x28
mov x28, x20
number 0x1234
sub x28, x28, w9, sxtw
number 0x40
add x28, x28, w9, sxtw
.byte 0xf4, 0, 0, 0
.zero 4
.ascii "!:"
.byte 0, 0
here:
adr x22, .+16
ldrsw x9, .+12
add x22, x22, x9
b .+8
.long here - .
b here
cmp x20, x21
b.ne .+8
b here
cmp x22, x23
b.eq .+8
b there
cmp x24, x25
b.ge .+8
b here
cmp x26, x19
b.gt .+8
b there
number 0x21
cmp x19, w9, sxtw
b.ne .+8
b here
number -1
cmp x25, w9, sxtw
b.eq .+8
b there
cmp x20, x25
b.lo .+8
b here
number 0x21
cmp x21, w9, sxtw
b.lo .+8
b there
save
b there
there:

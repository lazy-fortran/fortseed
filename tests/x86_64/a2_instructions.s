# The file a2_instructions.a2 in the notation of GNU as
.intel_syntax noprefix
movabs r8, 0x123456789abcdef0
mov r15, 5
mov r11, 0x7ff
mov r10, 0x12345fff
movabs r14, 0xffffffff
mov r9, r14
add r10, r13
add r11, -8
sub r12, r9
imul r13, r10
mov rax, r14
cqo
idiv r11
mov r14, rax
mov rax, r8
cqo
idiv r12
mov r8, rdx
and r9, r15
or r15, r9
xor r10, r11
mov rcx, r12
shl r11, cl
mov rcx, r11
shr r12, cl
mov rcx, r10
sar r13, cl
movsxd r13, r13d
cmp r14, r9
sete al
movzx r14, al
cmp r9, r14
setl al
movzx r9, al
cmp r10, r15
setle al
movzx r10, al
movzx r9, byte ptr [r12+0x10]
movsxd r12, dword ptr [r13-0x10]
mov r13, [r9+0x12345678]
mov [r12+0x10], r10b
mov [r8+0x20], r12d
mov [r13-8], r15
call r11
jmp r12
ret
push r13
pop r10
mov r14, rsp
mov rsp, r9
sub rsp, 0x1234
add rsp, 0x40
hlt
.byte 0,0,0,0
.byte 0x21,0x3a
here:
lea r11, [rip+here]
jmp here
cmp r9, r10
je here
cmp r11, r12
jne there
cmp r13, r14
jl here
cmp r15, r8
jle there
cmp r8, 0x21
je here
cmp r14, -1
jne there
cmp r9, r14
jae here
cmp r10, 0x21
jae there
call there
there:

@ Screens 19 to 28: the CPU rules of GBATEK, on real hardware.
@ See ../README.md, "Screens 19 to 28". Screen 29 is the probe of a misaligned write to R15. It
@ runs a probe only when a person presses Down. See probe_run below.
@
@ Each screen runs one test each time that the screen is drawn. The test writes four words to
@ WRAM_CPU_RESULTS, and the screen shows them as four rows. The tests take no interrupts, and they
@ write no flash. The test data is in WRAM, because FLASH1 permits no 8-bit read.
@
@ The assembler does not accept some of the tested encodings, or it gives a warning for them.
@ Those instructions are .word or .short values, each with the instruction in a comment.
@
@ This code is in the second 8KB block of the app (see link.ld). Thus each routine in the first
@ block keeps its address.
    .syntax unified
    .arm

    .include "constants.inc"

    .section .cpu, "ax"
    .global draw_cpu_screen

@ r0 = screen index (SCREEN_CPU_FIRST to SCREEN_LAST). The caller cleared VRAM.
draw_cpu_screen:
    push {r4, r5, r6, lr}
    mov r5, r0

    @ Clear the four rows. Thus a row that a test does not write shows 0, and not an old value.
    ldr r4, =WRAM_CPU_RESULTS
    mov r1, #0
    str r1, [r4]
    str r1, [r4, #4]
    str r1, [r4, #8]
    str r1, [r4, #12]

    @ Run the test of this screen. Each test gets r0 = WRAM_CPU_RESULTS.
    sub r1, r5, #SCREEN_CPU_FIRST
    ldr r2, =cpu_tests
    ldr r2, [r2, r1, lsl #2]
    mov r0, r4
    mov lr, pc
    bx r2

    @ Row 0: the screen number in hex (13 to 1D).
    mov r0, #1
    mov r1, #0
    mov r2, #0
    bl draw_glyph
    sub r0, r5, #16
    mov r1, #0
    mov r2, #4
    bl draw_glyph

    @ Rows 7, 13, 19, and 25: the four results.
    ldr r4, =WRAM_CPU_RESULTS
    mov r6, #7
dcs_row:
    ldr r0, [r4], #4
    mov r1, r6
    mov r2, #0
    bl draw_hex_u32
    add r6, r6, #6
    cmp r6, #31
    blo dcs_row

    pop {r4, r5, r6, lr}
    bx lr
    .ltorg

@ The tests, in screen order. Each test keeps r4 to r11, and it returns with BX.
cpu_tests:
    .word test_swp              @ 19
    .word test_pc_read          @ 20
    .word test_ldm_base_arm     @ 21
    .word test_ldm_base_thumb   @ 22
    .word test_push_misaligned  @ 23
    .word test_mul_thumb        @ 24
    .word test_mul_long         @ 25
    .word test_empty_list       @ 26
    .word test_misaligned_pc    @ 27
    .word test_undefined        @ 28
    .word probe_view            @ 29

@ r0 = address. Writes the bytes 11 22 33 84 55 66 77 88, which are the data of screens 16 to 18.
@ Uses r1 only.
put_load_data:
    ldr r1, =0x84332211
    str r1, [r0]
    ldr r1, =0x88776655
    str r1, [r0, #4]
    bx lr
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Screen 19: SWP at a misaligned address.
@ GBATEK: SWP reads the same way as LDR, thus it reads the aligned word and rotates it. It writes
@ the aligned word, with no rotation.
@ Row 1: the value that SWP reads at data + 1.
@ Row 2: the aligned word at data + 0 after that SWP. SWP writes A1B2C3D4.
@ Row 3: the aligned word at data + 4 after that SWP.
@ Row 4: the value that SWP reads at data + 3.
test_swp:
    push {r4, r5, lr}
    mov r4, r0
    ldr r5, =WRAM_CPU_DATA
    ldr r2, =0xA1B2C3D4

    mov r0, r5
    bl put_load_data
    add r3, r5, #1
    swp r1, r2, [r3]
    str r1, [r4]
    ldr r1, [r5]
    str r1, [r4, #4]
    ldr r1, [r5, #4]
    str r1, [r4, #8]

    mov r0, r5
    bl put_load_data
    add r3, r5, #3
    swp r1, r2, [r3]
    str r1, [r4, #12]

    pop {r4, r5, lr}
    bx lr
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Screen 20: the value of R15 as an operand, in the ARM state.
@ GBATEK: PC+12 for an ALU operand when the shift amount is in a register, and for the stored
@ register of STR and STRH. PC+8 for the other forms.
@ Each byte of a row is the value minus the address of the instruction.
@ Row 1, from the high byte: ADD r1,PC,r3,LSL r2. MOV r1,PC,LSL r2. ADD r1,PC,r3. MOV r1,PC.
@ Row 2, from the high byte: STR PC. STRH PC. STMIA {PC}. The low byte is not used.
@ Rows 3 and 4 are not used.
test_pc_read:
    push {r4, r5, r6, lr}
    mov r4, r0
    ldr r5, =WRAM_CPU_DATA
    mov r2, #0
    mov r3, #0

    mov r6, #0
    adr r0, 1f
1:  .word 0xE08F1213            @ add r1, pc, r3, lsl r2
    sub r1, r1, r0
    and r1, r1, #0xFF
    orr r6, r6, r1, lsl #24
    adr r0, 1f
1:  .word 0xE1A0121F            @ mov r1, pc, lsl r2
    sub r1, r1, r0
    and r1, r1, #0xFF
    orr r6, r6, r1, lsl #16
    adr r0, 1f
1:  add r1, pc, r3
    sub r1, r1, r0
    and r1, r1, #0xFF
    orr r6, r6, r1, lsl #8
    adr r0, 1f
1:  mov r1, pc
    sub r1, r1, r0
    and r1, r1, #0xFF
    orr r6, r6, r1
    str r6, [r4]

    mov r6, #0
    adr r0, 1f
1:  .word 0xE585F000            @ str pc, [r5]
    ldr r1, [r5]
    sub r1, r1, r0
    and r1, r1, #0xFF
    orr r6, r6, r1, lsl #24
    adr r0, 1f
1:  .word 0xE1C5F0B0            @ strh pc, [r5]
    ldrh r1, [r5]
    sub r1, r1, r0
    and r1, r1, #0xFF
    orr r6, r6, r1, lsl #16
    adr r0, 1f
1:  .word 0xE8858000            @ stmia r5, {pc}
    ldr r1, [r5]
    sub r1, r1, r0
    and r1, r1, #0xFF
    orr r6, r6, r1, lsl #8
    str r6, [r4, #4]

    pop {r4, r5, r6, lr}
    bx lr
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Screen 21: ARM LDM and STM with writeback, where the base register is also in the list.
@ GBATEK (ARMv4): LDM does no writeback. STM stores the old base if the base is the first register
@ of the list, and the new base if not.
@ The data is 11111111 22222222.
@ Row 1: LDMIA r0!,{r0,r1}: the value of r0. The loaded value is 11111111.
@ Row 2: LDMIA r1!,{r0,r1}: the value of r1. The loaded value is 22222222.
@ Row 3: STMIA r0!,{r0,r1}: the stored r0 minus the old base. 0 is the old base, and 8 is the new.
@ Row 4: STMIA r1!,{r0,r1}: the stored r1 minus the old base.
test_ldm_base_arm:
    push {r4, r5, lr}
    mov r4, r0
    ldr r5, =WRAM_CPU_DATA
    ldr r2, =0x11111111
    ldr r3, =0x22222222
    stmia r5, {r2, r3}

    mov r0, r5
    .word 0xE8B00003            @ ldmia r0!, {r0, r1}
    str r0, [r4]
    mov r1, r5
    .word 0xE8B10003            @ ldmia r1!, {r0, r1}
    str r1, [r4, #4]

    mov r0, r5
    mov r1, r3
    .word 0xE8A00003            @ stmia r0!, {r0, r1}
    ldr r1, [r5]
    sub r1, r1, r5
    str r1, [r4, #8]
    mov r0, r2
    mov r1, r5
    .word 0xE8A10003            @ stmia r1!, {r0, r1}
    ldr r1, [r5, #4]
    sub r1, r1, r5
    str r1, [r4, #12]

    pop {r4, r5, lr}
    bx lr
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Screen 22: the same as screen 21, with the Thumb LDMIA and STMIA.
@ GBATEK: the same rules as ARM. A Thumb LDM does no writeback on ARMv4 and on ARMv5.
test_ldm_base_thumb:
    push {r4, r5, lr}
    mov r4, r0
    ldr r5, =WRAM_CPU_DATA
    ldr r2, =0x11111111
    ldr r3, =0x22222222
    stmia r5, {r2, r3}
    ldr r0, =ldm_base_thumb
    mov lr, pc
    bx r0
    pop {r4, r5, lr}
    bx lr
    .ltorg

    .thumb
    .thumb_func
ldm_base_thumb:                 @ r2 = 11111111, r3 = 22222222, r4 = results, r5 = data
    adds r0, r5, #0
    .short 0xC803               @ ldmia r0!, {r0, r1}
    str r0, [r4, #0]
    adds r1, r5, #0
    .short 0xC903               @ ldmia r1!, {r0, r1}
    str r1, [r4, #4]

    adds r0, r5, #0
    adds r1, r3, #0
    .short 0xC003               @ stmia r0!, {r0, r1}
    ldr r1, [r5, #0]
    subs r1, r1, r5
    str r1, [r4, #8]
    adds r0, r2, #0
    adds r1, r5, #0
    .short 0xC103               @ stmia r1!, {r0, r1}
    ldr r1, [r5, #4]
    subs r1, r1, r5
    str r1, [r4, #12]
    bx lr
    .align 2
    .arm

@ ---------------------------------------------------------------------------------------------
@ Screen 23: a Thumb PUSH with a misaligned SP.
@ GBATEK: PUSH writes to the aligned address. The test sets SP to data + 6, and it pushes 11223344.
@ Thus the write address is data + 2. The data is 0 before the test.
@ Row 1: the aligned word at data + 0.
@ Row 2: the aligned word at data + 4.
@ Row 3: SP after the PUSH, minus data.
@ Row 4: the value that a POP then reads, from the same SP.
test_push_misaligned:
    push {r4, r5, lr}
    mov r4, r0
    ldr r5, =WRAM_CPU_DATA
    mov r1, #0
    str r1, [r5]
    str r1, [r5, #4]
    str r1, [r5, #8]
    ldr r1, =0x11223344
    mov r0, r5
    ldr r3, =push_misaligned_thumb
    mov lr, pc
    bx r3
    ldr r1, [r5]
    str r1, [r4]
    ldr r1, [r5, #4]
    str r1, [r4, #4]
    str r0, [r4, #8]
    str r2, [r4, #12]
    pop {r4, r5, lr}
    bx lr
    .ltorg

    .thumb
    .thumb_func
push_misaligned_thumb:          @ r0 = data, r1 = value -> r0 = SP after the PUSH minus data, r2 = POP value
    mov r12, sp
    adds r3, r0, #6
    mov sp, r3
    push {r1}
    mov r3, sp
    pop {r2}
    mov sp, r12
    subs r0, r3, r0
    bx lr
    .align 2
    .arm

@ ---------------------------------------------------------------------------------------------
@ Screen 24: the cost of a Thumb MUL.
@ GBATEK: the cost depends on the high bytes of the incoming Rd, because Thumb MUL Rd,Rs is ARM
@ MULS Rd,Rs,Rd. This emulator uses Rs. Each row is the Timer0 ticks of LOOP_N loops.
@ Row 1: Rd = 5, Rs = 12345678.
@ Row 2: Rd = 12345678, Rs = 5.
@ Row 3: Rd = 5, Rs = 5. This is the m = 1 reference.
@ Row 4: Rd = 12345678, Rs = 12345678. This is the m = 4 reference.
test_mul_thumb:
    push {r4, r5, r6, lr}
    mov r6, r0
    mov r5, #5
    ldr r2, =0x12345678
    bl time_mul_thumb
    str r0, [r6]
    ldr r5, =0x12345678
    mov r2, #5
    bl time_mul_thumb
    str r0, [r6, #4]
    mov r5, #5
    mov r2, #5
    bl time_mul_thumb
    str r0, [r6, #8]
    ldr r5, =0x12345678
    ldr r2, =0x12345678
    bl time_mul_thumb
    str r0, [r6, #12]
    pop {r4, r5, r6, lr}
    bx lr
    .ltorg

time_mul_thumb:                 @ r5 = Rd, r2 = Rs -> r0 = Timer0 ticks
    push {r4, r7, lr}
    ldr r3, =LOOP_N
    ldr r4, =TIMER0_COUNT
    ldr r0, =mul_loop_thumb
    ldr r7, [r4]
    mov lr, pc
    bx r0
    ldr r0, [r4]
    sub r0, r7, r0
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, r7, lr}
    bx lr
    .ltorg

    .thumb
    .thumb_func
mul_loop_thumb:                 @ r2 = Rs, r3 = count, r5 = Rd
1:  adds r1, r5, #0
    muls r1, r2, r1             @ MUL Rd=r1, Rs=r2
    subs r3, r3, #1
    bne 1b
    bx lr
    .align 2
    .arm

@ ---------------------------------------------------------------------------------------------
@ Screen 25: the cost of UMULL and SMULL.
@ GBATEK: an unsigned multiply stops early only for high bytes of Rs that are all zero. A signed
@ multiply also stops early for high bytes that are all one. This emulator uses the signed rule
@ for both. Each row is the Timer0 ticks of LOOP_N loops.
@ Row 1: UMULL, Rs = 000000FF. This is the m = 1 reference.
@ Row 2: UMULL, Rs = FFFFFFFF.
@ Row 3: SMULL, Rs = FFFFFFFF. m = 1 for both rules.
@ Row 4: UMULL, Rs = 12345678. This is the m = 4 reference.
test_mul_long:
    push {r4, r5, r6, lr}
    mov r5, r0
    mov r6, #0xFF
    bl time_umull
    str r0, [r5]
    mvn r6, #0
    bl time_umull
    str r0, [r5, #4]
    mvn r6, #0
    bl time_smull
    str r0, [r5, #8]
    ldr r6, =0x12345678
    bl time_umull
    str r0, [r5, #12]
    pop {r4, r5, r6, lr}
    bx lr
    .ltorg

    .macro TIME_LONG_MUL name, insn
\name:                          @ r6 = Rs -> r0 = Timer0 ticks
    push {r4, r7, lr}
    ldr r3, =LOOP_N
    ldr r4, =TIMER0_COUNT
    mov r0, #0x55               @ Rm
    ldr r7, [r4]
1:  \insn r1, r2, r0, r6
    subs r3, r3, #1
    bne 1b
    ldr r0, [r4]
    sub r0, r7, r0
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, r7, lr}
    bx lr
    .ltorg
    .endm

    TIME_LONG_MUL time_umull, umull
    TIME_LONG_MUL time_smull, smull

@ ---------------------------------------------------------------------------------------------
@ Screen 26: LDM and STM with an empty register list.
@ GBATEK (ARMv4): the instruction transfers R15, and the base moves by 0x40. The base is the
@ middle of a buffer of 0x80 bytes. Thus each address 0x40 below or above the base is in the
@ buffer.
@ In each row, the high half is the base after the instruction, minus the base before.
@ Row 1: ARM STMIA r0!,{}. The low half is the word at the base minus the address of the STM.
@        A low half of 0000 means that no store occurred at the base.
@ Row 2: ARM LDMIA r0!,{}. The low half is 1 if the instruction loaded the PC, and 0 if not.
@ Row 3: Thumb STMIA r0!,{}, the same as row 1.
@ Row 4: Thumb LDMIA r0!,{}, the same as row 2.
@ For an LDM, each word of the buffer holds the address of the target. Thus a load of the PC from
@ any word of the buffer goes to the target.
test_empty_list:
    push {r4, r5, r6, r7, lr}
    mov r4, r0
    ldr r5, =WRAM_CPU_BUF_MID

    mov r1, #0
    bl fill_cpu_buf
    mov r0, r5
    adr r6, 1f
1:  .word 0xE8A00000            @ stmia r0!, {}
    bl empty_row_store
    str r0, [r4]

    adr r1, el_arm_target
    bl fill_cpu_buf
    mov r7, #0
    mov r0, r5
    .word 0xE8B00000            @ ldmia r0!, {}
    b 2f
el_arm_target:
    mov r7, #1
2:  sub r0, r0, r5
    orr r0, r7, r0, lsl #16
    str r0, [r4, #4]

    mov r1, #0
    bl fill_cpu_buf
    mov r0, r5
    ldr r3, =empty_stm_thumb
    mov lr, pc
    bx r3
    ldr r6, =empty_stm_thumb_insn
    bic r6, r6, #1
    bl empty_row_store
    str r0, [r4, #8]

    ldr r1, =el_thumb_target
    bl fill_cpu_buf
    mov r0, r5
    ldr r3, =empty_ldm_thumb
    mov lr, pc
    bx r3
    sub r0, r0, r5
    orr r0, r7, r0, lsl #16
    str r0, [r4, #12]

    pop {r4, r5, r6, r7, lr}
    bx lr
    .ltorg

@ r1 = value. Writes r1 to each word of WRAM_CPU_BUF. Uses r2 and r3.
fill_cpu_buf:
    ldr r2, =WRAM_CPU_BUF
    mov r3, #32
1:  str r1, [r2], #4
    subs r3, r3, #1
    bne 1b
    bx lr
    .ltorg

@ r0 = base after the STM, r5 = base before, r6 = address of the STM -> r0 = row. Uses r1 and r2.
empty_row_store:
    sub r2, r0, r5
    ldr r1, [r5]
    cmp r1, #0
    subne r1, r1, r6
    mov r1, r1, lsl #16
    mov r1, r1, lsr #16
    orr r0, r1, r2, lsl #16
    bx lr

    .thumb
    .thumb_func
empty_stm_thumb:                @ r0 = base -> r0 = base after
empty_stm_thumb_insn:
    .short 0xC000               @ stmia r0!, {}
    bx lr

    .thumb_func
empty_ldm_thumb:                @ r0 = base -> r0 = base after, r7 = 1 if the PC was loaded
    movs r7, #0
    .short 0xC800               @ ldmia r0!, {}
    b 1f
    .thumb_func
el_thumb_target:
    movs r7, #1
1:  bx lr
    .align 2
    .arm

@ ---------------------------------------------------------------------------------------------
@ Screen 27: a write of a misaligned address to R15, in the ARM state.
@ GBATEK: R15 is always force aligned. Each test writes the address mpc_pad + 2 to R15. Each test
@ runs with the traps of screen 29 (see trap_run), thus no result stops the device.
@ Row 1: MOV PC,r2. Row 2: LDR PC,[r5]. Row 3: LDMIA r5,{PC}. Row 4: BX r2, with bit 0 clear.
@ In each row, bits 24 to 31 are the result of trap_run (01 = the test returned, 02 = undefined
@ instruction, and the other values of screen 29). Bits 0 to 23 are row 2 of that result: R15 minus
@ mpc_pad for a return, or LR minus mpc_pad for a trap.
@ The words at mpc_pad give a different row for each fetch rule:
@   - R15 force aligned: MOV r1,PC reads mpc_pad + 8, and BX r3 returns. 01000008.
@   - Bit 1 kept, and the aligned word: MOV r1,PC reads mpc_pad + A, and BX r3 returns. 0100000A.
@   - Bit 1 kept, and the halfword in both halves (FLASH1 on real hardware): E1A0E1A0, then
@     E12FE12F, then E7F0E7F0, which is undefined. A trap with LR = mpc_pad + 0xE. 0200000E.
test_misaligned_pc:
    push {r4, r5, r6, lr}
    mov r6, r0
    ldr r0, =mpc_mov
    bl trap_run
    bl mpc_row
    str r0, [r6]
    ldr r0, =mpc_ldr
    bl trap_run
    bl mpc_row
    str r0, [r6, #4]
    ldr r0, =mpc_ldm
    bl trap_run
    bl mpc_row
    str r0, [r6, #8]
    ldr r0, =mpc_bx
    bl trap_run
    bl mpc_row
    str r0, [r6, #12]
    @ trap_run wrote the rows of screen 29. Show "not run" on that screen again.
    bl probe_clear_rows
    pop {r4, r5, r6, lr}
    bx lr
    .ltorg

@ -> r0 = the row of screen 27: the result in bits 24 to 31, and row 2 of trap_run in bits 0 to 23.
mpc_row:
    ldr r1, =WRAM_PROBE_ROWS
    ldr r0, [r1]
    mov r0, r0, lsr #16
    and r0, r0, #0xFF
    ldr r2, [r1, #4]
    bic r2, r2, #0xFF000000
    orr r0, r2, r0, lsl #24
    bx lr
    .ltorg

mpc_mov:
    ldr r4, =mpc_pad
    add r2, r4, #2
    b probe_pc_mov
mpc_ldr:
    ldr r4, =mpc_pad
    add r2, r4, #2
    b probe_pc_ldr
mpc_ldm:
    ldr r4, =mpc_pad
    add r2, r4, #2
    b probe_pc_ldm
mpc_bx:
    ldr r4, =mpc_pad
    add r2, r4, #2
    b probe_pc_bx
    .ltorg

@ The target of screen 27. See test_misaligned_pc for the result of each fetch rule.
    .align 2
mpc_pad:
    .word 0xE1A0100F            @ mov r1, pc
    .word 0xE12FFF13            @ bx r3
    .word 0xE7F0E7F0, 0xE7F0E7F0, 0xE7F0E7F0, 0xE7F0E7F0

@ ---------------------------------------------------------------------------------------------
@ Screen 28: an undefined instruction.
@ GBATEK: the CPU enters the undefined-instruction exception, in Undefined mode, at the vector
@ 0x04. This test puts the address of und_handler in the kernel slot that the vector reads. It
@ restores the slot after the test. If the slot does not keep the written value, the test does
@ not run, and each row is EEEEEEEE.
@ Row 1: ARM 0xE7F000F0. LR_und minus the address of the instruction. 0 if the handler did not run.
@ Row 2: ARM 0xE7F000F0. Bits 8 to 15 are the low byte of CPSR in the handler. Bits 0 to 7 are
@        the low byte of SPSR_und.
@ Row 3: Thumb 0xDE00, the same as row 1.
@ Row 4: Thumb 0xDE00, the same as row 2.
test_undefined:
    push {r4, r5, r6, r7, r8, lr}
    mov r4, r0
    ldr r3, =KERNEL_UND_SLOT
    ldr r8, [r3]
    ldr r0, =und_handler
    str r0, [r3]
    ldr r1, [r3]
    cmp r1, r0
    bne und_no_slot

    @ A CPU that does not decode 0xE7F000F0 as undefined decodes it as LDRB r0,[r0,r0,ROR r0]!.
    @ r0 = 0 keeps that access in RAM.
    mov r5, #0
    mov r6, #0
    mov r7, #0
    mov r0, #0
    adr r2, 1f
1:  .word 0xE7F000F0            @ undefined
    bl und_rows
    str r0, [r4]
    str r1, [r4, #4]

    mov r5, #0
    mov r6, #0
    mov r7, #0
    ldr r0, =und_thumb
    mov lr, pc
    bx r0
    ldr r2, =und_thumb_insn
    bic r2, r2, #1
    bl und_rows
    str r0, [r4, #8]
    str r1, [r4, #12]
    b und_restore

und_no_slot:
    ldr r0, =0xEEEEEEEE
    str r0, [r4]
    str r0, [r4, #4]
    str r0, [r4, #8]
    str r0, [r4, #12]
und_restore:
    ldr r3, =KERNEL_UND_SLOT
    str r8, [r3]
    pop {r4, r5, r6, r7, r8, lr}
    bx lr
    .ltorg

@ r2 = address of the instruction, r5 = CPSR in the handler, r6 = SPSR_und, r7 = LR_und.
@ -> r0 = the LR_und row, r1 = the CPSR and SPSR row.
und_rows:
    cmp r7, #0
    subne r7, r7, r2
    and r1, r6, #0xFF
    and r5, r5, #0xFF
    orr r1, r1, r5, lsl #8
    mov r0, r7
    bx lr

@ The undefined-instruction handler. It runs in Undefined mode. It records its state in r5 to r7,
@ which Undefined mode shares with User mode. It returns to the next instruction.
und_handler:
    mrs r5, cpsr
    mrs r6, spsr
    mov r7, lr
    movs pc, lr

    .thumb
    .thumb_func
und_thumb:
und_thumb_insn:
    .short 0xDE00               @ undefined
    mov r8, r8                  @ A CPU that decodes 0xDE00 as a branch to +4 does not execute this.
    bx lr
    .align 2
    .arm

@ =============================================================================================
@ Screen 29: the probe of a misaligned write to R15.
@
@ The kernel sends the undefined-instruction exception, the prefetch abort, and the data abort to
@ 0x040001C8, which is a loop with no exit. Thus each one of these exceptions stops the device.
@
@ This screen runs one probe at a time. Up selects the next probe, and Down runs it. During a probe,
@ the UND, SWI, PABT, DABT, and IRQ slots of the kernel hold the trap handlers below, and Timer1
@ gives an IRQ after approximately 8ms as a watchdog. A trap records the exception, and it returns
@ to the app. After each probe, the app writes the old slots and the old Timer1 back.
@
@ Row 1: bits 24 to 31 are the probe number. Bits 16 to 23 are the result:
@   00  not run                   01  the probe returned        02  undefined instruction
@   03  SWI                       04  prefetch abort            05  data abort
@   06  the watchdog IRQ          EE  a slot did not keep the written value, and the probe did not run
@   FF  the probe is running. If the device stops, the LCD keeps this value.
@ Rows 2 to 4 after a trap: row 2 is the LR of the exception minus the target. Row 3 is the SPSR of
@ the exception, which is the CPSR at the exception. Row 4 is r1 at the exception minus the target,
@ or 0 if r1 is 0.
@
@ The probes:
@   0  control: MOV PC to an aligned target in FLASH1. Row 2 is 8.
@   1  control: the undefined instruction 0xE7F000F0. A trap, with row 2 = 4.
@   2  control: a loop with no exit. The watchdog trap, with row 2 = 4.
@   3  LDR from FLASH1 at an aligned word + 2. Row 2: that LDR. Rows 3 and 4: the aligned words at
@      +0 and +4. The data is 11 22 33 84 55 66 77 88.
@   4  the same, from BIOS ROM at 0x04000210.
@   5  the same, from WRAM, with the same data as probe 3.
@   6  MOV PC to a FLASH1 target + 2.        A  MOV PC to a WRAM target + 2.
@   7  LDR PC, the same.                     B  LDR PC, the same.
@   8  LDMIA {PC}, the same.                 C  LDMIA {PC}, the same.
@   9  BX with bit 0 clear, the same.        D  BX with bit 0 clear, the same.
@   E  the fetch rule: MOV PC to a FLASH1 target + 2, with probe_fetch_pad at the target.
@   F  the same, with the target in WRAM.
@  10  MOV PC to 0x02004000, with R15 aligned. That is block3_target, at the start of the third
@      block.
@  11  LDR from 0x02004000 + 2, + 0, and + 4, the same as probe 3.
@  12  MOV PC to APP_END, with R15 aligned. That is after the app in each build.
@  13  LDR from APP_END, the same as probe 11.
@  14  the decode of three words in the encoding space of MSR CPSR,Rm, with bits 12 to 15 not all
@      1. Each row is the CPSR after one word, from MRS. See probe_msr_space.
@  15  MSR CPSR,Rm with an ASR, a ROR, and an RRX shift. See probe_msr_shifts.
@  16  the reserved bits 24 to 27 of the CPSR, and MSR CPSR,#imm with bits 12 to 15 clear. See
@      probe_msr_other.
@  17 to 1A  a word in the encoding space of BX, in WRAM, with r0 = bxs_land. Row 2: 1 if the word
@      branched to r0, and 0 if not. Row 3: LR minus the word, or EEEEEEEE if LR did not change.
@      Row 4: the CPSR after the word. See probe_bx_space.
@        17  E12FF150      18  E12FFF30      19  E12F0010      1A  E12FFF70
@  1B  in Supervisor mode: CPSR bits 8 to 23, the bits that the SPSR keeps, and the SPSR form of
@      E12FE120. See probe_priv_1b.
@  1C  in Supervisor mode: three more words of the SPSR form of MSR. See probe_priv_1c.
@  1D  E120FF10, and 1E  E12AFF10: the same as probes 17 to 1A, with bits 16 to 19 not all 1.
@  1F  E12F0010 and two words like it, with bit 4 set and bits 12 to 15 not all 1. Each row is the
@      CPSR after one word. See probe_msr_bit4.
@  20  in Supervisor mode: the mode bits that the SPSR keeps. See probe_priv_20.
@  21  in Supervisor mode: a write of the 26-bit mode 03 to the CPSR. See probe_priv_21.
@  22  writes to the COUNT register of Timer2. See probe_count_write.
@  23  the flash control registers, with no write: +0, +4, and F_BANK_FLG. See probe_flash_regs_a.
@  24  F_WAIT1, F_WAIT2, and F_BANK_VAL entries 0 to 7, one hex digit each, from the left. See
@      probe_flash_regs_b.
@  25  the timing baseline: rows 2 to 4 are the Timer0 ticks at /2 of WAIT_READS reads of WRAM,
@      of WAIT_FETCHES loops of four MOVs in FLASH1, and of WAIT_READS reads of F_BANK_VAL.
@  26  the same, with F_WAIT2 = 0x20.         27  the same, with F_WAIT2 = 0x01.
@  28  the WRAM loop with F_WAIT2 = 0x02, 0x04, and 0x08, one row each.
@  29  the WRAM loop with F_WAIT2 = 0x10, 0x40, and 0x80, one row each.
@  2A  the same as 25, with F_WAIT1 = 0x10.   2B  the same as 25, with F_WAIT1 = 7.
@      Each probe from 26 to 2B writes 0 to the register after its loops. The kernel gives 0 to
@      both registers before it starts the app.
@  2C  STMIB, STMDA, and STMDB with an empty list. Each row is the address of the stored word minus
@      the base (bits 16 to 31, EEEE if no word changed), and the base after minus the base (bits 0
@      to 15). See probe_empty_stm.
@  2D  LDMIB, LDMDA, and LDMDB with an empty list. Each row is the address of the loaded word minus
@      the base (bits 16 to 31, FFFF if R15 did not change), and the base after minus the base (bits
@      0 to 15). See probe_empty_ldm.
@  2E  LDR from FLASH1 at a word + 1, + 3, and + 2, with the data of probe 3.
@  2F  the same, from BIOS ROM at 0x04000210.
@  30  LDR from FLASH2 at a word + 1, + 2, and + 3, with the data of probe 3. See probe_flash2_data.
@  31  MOV PC to 0x040038BA, a BIOS address with bit 1 set. See probe_fetch_bios.
@  32  the fetch rule of probe E in FLASH2, at the physical address of probe_fetch_pad.
@  33  STR to APP_END, after the app.
@  34  LDMIA r5!,{r6-r10} from APP_END - 0x10, where the fifth word is after the app. Row 2: r5
@      after minus APP_END - 0x10. Row 3: r6. Row 4: r10. See probe_ldm_abort.
@  35  a Thumb LDR from APP_END. A trap gives row 2 = LR minus the address of the LDR.
@  36  Thumb code that runs into APP_END. A trap gives row 2 = LR minus APP_END.
@  37  a Thumb BX to the target of probe A + 2: an ARM address with bit 1 set. Row 2 is r1 minus the
@      target, the same as probe A.
@  38 to 3D  the same as 25, with one bit of F_WAIT2 each: 0x02, 0x04, 0x08, 0x10, 0x40, and 0x80.
@      If the device stops, row 1 gives the probe, and thus the bit. See probe_wait2_one.
@  3E  WAIT_READS writes to WRAM, with F_WAIT2 = 0 (row 2) and 0x20 (row 3). See
@      probe_wait2_write.
@  3F  WAIT_FETCHES loops of four MOVs in WRAM, with F_WAIT2 = 0 (row 2) and 0x20 (row 3). See
@      probe_wait2_wram_fetch.
@  40  with F_WAIT2 = 0x10: WAIT_SHORT reads of WRAM from FLASH1 code, WAIT_SHORT loops of four
@      MOVs in FLASH1, and WAIT_SHORT loops of four MOVs in WRAM. 41  the same, with F_WAIT2 = 0.
@      See probe_wait2_short.
@  42  WAIT_SHORT reads of FLASH1 from WRAM code, with F_WAIT2 = 0 (row 2) and 0x10 (row 3), and
@      WAIT_SHORT reads of WRAM from WRAM code, with 0x10 (row 4). See probe_wait2_flash_data.
@  43 to 45  WAIT_SHORT loops of four MOVs in WRAM code that writes F_WAIT2 = 0x02, 0x08, or 0x40
@      (row 2), and 0 (row 3). See probe_wram_wait2.
@  46 to 48  one read of FLASH1 from WRAM code that writes F_WAIT2 = 0x02, 0x08, or 0x40 (row 2),
@      and 0 (row 3). See probe_wram_read.
@  49 to 52  three reads of flash from WRAM code, with one bit of F_WAIT2 set. Rows 2 to 4 are the
@      three words. See probe_wram_read3:
@        49  bit 1, flash_patterns + 0     4A  bit 1, flash_patterns + 12
@        4B  bit 3, flash_patterns + 0     4C  bit 3, flash_patterns + 12
@        4D  bit 6, flash_patterns + 0     4E  bit 6, flash_patterns + 12
@        4F  bit 6, FLASH1 + 0             50  bit 3, FLASH1 + 0
@        51  bit 6, FLASH2 + 0             52  bit 3, FLASH2 + 0
@  53, 54  a scan of block 0 (53) or block 1 (54) of the app with bit 6 of F_WAIT2 set. The scan
@      keeps each halfword that is not FFFF. See probe_scan.
@  55, 56  a scan of block 0 (55) or block 1 (56) of the app with bit 3 set. The scan keeps each
@      offset where bits 7 and 5 of the low byte change. See probe_scan.
@  57  shows the results of the last scan, three for each press of DOWN. See probe_scan_show.
@  58 to 5A  the reads of probe 50, then a wait in WRAM of 0 (58), 0x400 (59), or 0x40000 (5A)
@      loops before the return to flash. See probe_read3_wait.
@  5B, 5C  at CLK_MODE 8 with F_WAIT1 = 0x10, and F_WAIT2 = 0x10 (5B) or 0 (5C): a loop in FLASH1 and
@      a loop in WRAM. See probe_fast_clock.
@  5D  a Thumb loop in FLASH1 with F_WAIT2 = 0 and 0x10, and in WRAM with 0x20. See probe_thumb_wait.
@  5E  the Thumb loop in WRAM with 0, and reads of FLASH2 with 0 and 0x10. See probe_flash2_wait.
@  5F  reads of BIOS ROM with 0 and 0x10. See probe_bios_wait.
@  60, 61  the cost of MOV, SWI, an undefined instruction, a data abort, and an LDR, from WRAM code.
@      See probe_exc_cost_a and probe_exc_cost_b.
@  62  the reads of probe 50 with the watchdog stopped. See probe_read3_nowd.
@  63 to 66  aborts: LDM with the base in the list, LDR with writeback, Thumb LDMIA, and Thumb POP.
@      See probe_ldm_base_abort, probe_ldr_wb_abort, probe_thumb_ldm_abort, and
@      probe_thumb_pop_abort.
@ In probes 0 and 6 to D, the word at the target is MOV r1,PC, and each other word of probe_pad is
@ BX r3. r3 holds the address of probe_pc_back. If the probe returns, row 2 is r1 minus the aligned
@ target: 8 if R15 was aligned, A if not, and 0 if MOV r1,PC did not execute.

@ r0 = WRAM_CPU_RESULTS. Copies the state of the probe to the rows. This function runs no probe.
probe_view:
    push {r4, lr}
    ldr r1, =WRAM_PROBE_SEL
    ldr r2, [r1]
    cmp r2, #PROBE_COUNT
    movhs r2, #0
    strhs r2, [r1]
    ldr r3, =WRAM_PROBE_ROWS
    ldr r4, [r3]
    cmp r2, r4, lsr #24
    beq 1f
    @ The rows hold no result of this probe. Show only its number.
    mov r4, r2, lsl #24
    str r4, [r3]
    mov r4, #0
    str r4, [r3, #4]
    str r4, [r3, #8]
    str r4, [r3, #12]
1:  ldr r4, [r3]
    str r4, [r0]
    ldr r4, [r3, #4]
    str r4, [r0, #4]
    ldr r4, [r3, #8]
    str r4, [r0, #8]
    ldr r4, [r3, #12]
    str r4, [r0, #12]
    pop {r4, lr}
    bx lr
    .ltorg

@ Sets the rows of screen 29 to "not run" for the selected probe.
probe_clear_rows:
    ldr r1, =WRAM_PROBE_SEL
    ldr r2, [r1]
    cmp r2, #PROBE_COUNT
    movhs r2, #0
    strhs r2, [r1]
    ldr r3, =WRAM_PROBE_ROWS
    mov r2, r2, lsl #24
    str r2, [r3]
    mov r2, #0
    str r2, [r3, #4]
    str r2, [r3, #8]
    str r2, [r3, #12]
    bx lr
    .ltorg

@ poll_buttons calls this function on screen 29. r5 = the button bits, r0 = the button bits of the
@ last poll. -> r1 = 1 if this function used a press, and 0 if not. Keeps r0 and r4 to r11.
    .global probe_buttons
probe_buttons:
    push {r0, r4, r5, r6, r7, r8, r9, r10, r11, lr}
    tst r5, #0x10               @ Up: the next probe
    beq pbn_down
    tst r0, #0x10
    bne pbn_down
    ldr r1, =WRAM_PROBE_SEL
    ldr r2, [r1]
    add r2, r2, #1
    cmp r2, #PROBE_COUNT
    movhs r2, #0
    str r2, [r1]
    mov r1, #1
    b pbn_done
pbn_down:
    tst r5, #8                  @ Down: run the selected probe
    beq pbn_none
    tst r0, #8
    bne pbn_none
    ldr r1, =WRAM_PROBE_SEL
    ldr r2, [r1]
    cmp r2, #PROBE_COUNT
    movhs r2, #0
    strhs r2, [r1]
    @ Show the result FF before the probe. If the device stops, the LCD keeps this screen.
    ldr r3, =WRAM_PROBE_ROWS
    mov r1, r2, lsl #24
    orr r1, r1, #0x00FF0000
    str r1, [r3]
    mov r1, #0
    str r1, [r3, #4]
    str r1, [r3, #8]
    str r1, [r3, #12]
    bl redraw_screen
    bl probe_run
    mov r1, #1
    b pbn_done
pbn_none:
    mov r1, #0
pbn_done:
    pop {r0, r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ Runs the probe WRAM_PROBE_SEL with the traps, and writes the rows. Keeps r4 to r11.
probe_run:
    ldr r0, =WRAM_PROBE_SEL
    ldr r0, [r0]
    ldr r1, =probe_table
    ldr r0, [r1, r0, lsl #2]

@ r0 = a routine. Runs it with the traps, and writes WRAM_PROBE_ROWS. The routine ends with a branch
@ to probe_finish (r0 = the result, r1 to r3 = rows 2 to 4), or a trap ends it. Keeps r4 to r11.
trap_run:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    mov r7, r0
    ldr r0, =WRAM_PROBE_SP
    str sp, [r0]

    @ The WRAM copy of the target, and the WRAM data of probe 5.
    ldr r0, =WRAM_PROBE_PAD
    ldr r1, =probe_pad
    mov r2, #8
    bl memcpy_words
    ldr r0, =WRAM_CPU_DATA
    bl put_load_data

    @ Keep the old Timer1.
    ldr r4, =TIMER1_BASE
    ldr r5, =WRAM_PROBE_T1
    ldr r0, [r4]
    str r0, [r5]
    ldr r0, [r4, #4]
    str r0, [r5, #4]
    ldr r0, [r4, #8]
    str r0, [r5, #8]

    @ Keep the old slots, and write the trap handlers. r6 is not 0 if a slot did not keep its value.
    ldr r5, =WRAM_PROBE_SLOTS
    mov r6, #0
    mov r0, #KERNEL_UND_SLOT
    ldr r1, =trap_und
    bl probe_set_slot
    mov r0, #KERNEL_SWI_SLOT
    ldr r1, =trap_swi
    bl probe_set_slot
    mov r0, #KERNEL_PABT_SLOT
    ldr r1, =trap_pabt
    bl probe_set_slot
    mov r0, #KERNEL_DABT_SLOT
    ldr r1, =trap_dabt
    bl probe_set_slot
    mov r0, #KERNEL_IRQ_SLOT
    ldr r1, =trap_irq
    bl probe_set_slot
    cmp r6, #0
    beq 1f
    mov r0, #0xEE
    mov r1, #0
    mov r2, #0
    mov r3, #0
    b probe_finish

    @ The watchdog. Mask and acknowledge each source, then unmask only Timer1.
1:  ldr r0, =INTC_MASK
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]
    mov r1, #0
    str r1, [r4, #8]
    ldr r1, =PROBE_WATCHDOG_PERIOD
    str r1, [r4]
    str r1, [r4, #4]
    mov r1, #PROBE_WATCHDOG_CTRL
    str r1, [r4, #8]
    ldr r0, =INTC_ENABLE
    mov r1, #INT_TIMER1_BIT
    str r1, [r0]

    bx r7
    .ltorg

@ r0 = slot, r1 = handler, r5 = the save address -> r5 + 4. Sets r6 to 1 if the slot did not keep
@ r1. Uses r2.
probe_set_slot:
    ldr r2, [r0]
    str r2, [r5], #4
    str r1, [r0]
    ldr r2, [r0]
    cmp r2, r1
    movne r6, #1
    bx lr

probe_aligned:
    ldr r4, =probe_pad + 4
    mov r2, r4
    b probe_pc_mov
probe_mov_flash:
    ldr r4, =probe_pad + 4
    add r2, r4, #2
    b probe_pc_mov
probe_ldr_flash:
    ldr r4, =probe_pad + 4
    add r2, r4, #2
    b probe_pc_ldr
probe_ldm_flash:
    ldr r4, =probe_pad + 4
    add r2, r4, #2
    b probe_pc_ldm
probe_bx_flash:
    ldr r4, =probe_pad + 4
    add r2, r4, #2
    b probe_pc_bx
probe_mov_wram:
    ldr r4, =WRAM_PROBE_PAD + 4
    add r2, r4, #2
    b probe_pc_mov
probe_ldr_wram:
    ldr r4, =WRAM_PROBE_PAD + 4
    add r2, r4, #2
    b probe_pc_ldr
probe_ldm_wram:
    ldr r4, =WRAM_PROBE_PAD + 4
    add r2, r4, #2
    b probe_pc_ldm
probe_bx_wram:
    ldr r4, =WRAM_PROBE_PAD + 4
    add r2, r4, #2
    b probe_pc_bx

@ r4 = the aligned target, r2 = the value for R15. Each write to R15 below is the last instruction
@ before the target. Thus no PC-relative load comes after a misaligned R15.
probe_pc_mov:
    bl probe_pc_setup
    mov pc, r2
probe_pc_ldr:
    bl probe_pc_setup
    ldr r5, =WRAM_CPU_DATA
    str r2, [r5]
    ldr pc, [r5]
probe_pc_ldm:
    bl probe_pc_setup
    ldr r5, =WRAM_CPU_DATA
    str r2, [r5]
    .word 0xE8958000            @ ldmia r5, {pc}
probe_pc_bx:
    bl probe_pc_setup
    bx r2

@ r4 = the aligned target -> r1 = 0, r3 = probe_pc_back.
probe_pc_setup:
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    mov r1, #0
    ldr r3, =probe_pc_back
    bx lr
    .ltorg

@ The target returns here with BX r3. r1 = the value of MOV r1,PC, or 0.
probe_pc_back:
    ldr r2, =WRAM_PROBE_TARGET
    ldr r2, [r2]
    cmp r1, #0
    subne r1, r1, r2
    mov r2, #0
    mov r3, #0
    mov r0, #1
    b probe_finish

probe_undefined:
    adr r4, 1f
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    mov r0, #0                  @ for a CPU that decodes the word as LDRB r0,[r0,r0,ROR r0]!
    mov r1, #0
1:  .word 0xE7F000F0            @ undefined
    mov r1, #0
    mov r2, #0
    mov r3, #0
    mov r0, #1
    b probe_finish

@ Probes E and F: a misaligned R15 at a target that probe_fetch_pad holds. Each fetch rule executes
@ a different instruction, and then an undefined instruction or an SWI stops the probe with a trap.
@ See probe_fetch_pad below for the instruction of each rule. Before the jump, Z = 0 and C = 1,
@ r0 = WRAM_CPU_DATA, and r5 = r7 = 0. This emulator decodes E7F0E7F0 as LDRB lr,[r0,r0,ROR r7]!,
@ thus r7 = 0 keeps that access predictable.
probe_fetch_flash:
    ldr r4, =probe_fetch_pad
    b probe_fetch
probe_fetch_wram:
    ldr r0, =WRAM_PROBE_PAD
    ldr r1, =probe_fetch_pad
    mov r2, #4
    bl memcpy_words
    ldr r4, =WRAM_PROBE_PAD
probe_fetch:                    @ r4 = the aligned target
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    add r2, r4, #2
    mov r5, #0
    mov r7, #0
    mov r1, #0
    ldr r0, =WRAM_CPU_DATA
    cmp r0, #0                  @ Z = 0 and C = 1
    mov pc, r2

@ Probe 10: an aligned fetch at 0x02004000. block3_target is at that address, and the probe returns
@ with row 2 = 8.
probe_after_app:
    ldr r4, =0x02004000
    mov r2, r4
    b probe_pc_mov

@ Probe 11: data reads at 0x02004000.
probe_data_after_app:
    ldr r4, =0x02004000
    b probe_data

@ Probe 12: an aligned fetch at APP_END, after the app in each build.
probe_after_block3:
    ldr r4, =APP_END
    mov r2, r4
    b probe_pc_mov

@ Probe 13: data reads at APP_END.
probe_data_after_block3:
    ldr r4, =APP_END
    b probe_data
    .ltorg

@ Probe 14. Each word is in the encoding space of MSR CPSR_fsxc,Rm (cond 00010 0 10 1111), but bits
@ 12 to 15 are not all 1. This emulator decodes each one as TEQ with no flag write. An MSR in User
@ mode writes only the flags. Thus the flags after each word show the decode:
@   Row 2: E12FE12F, Rm = R15, with NZCV = 1111 before it. An MSR gives the high bits of R15.
@   Row 3: E12FE120, Rm = r0 = A0000000, with NZCV = 0000 before it. An MSR gives NZCV = 1010.
@   Row 4: E12F0000, Rm = r0 = 50000000, with NZCV = 0000 before it. An MSR gives NZCV = 0101.
@ Probes 6 to 9 execute E12FE12F as the halfword E12F in both halves.
probe_msr_space:
    adr r4, 1f
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    msr cpsr_f, #0xF0000000
1:  .word 0xE12FE12F
    mrs r1, cpsr
    ldr r0, =0xA0000000
    msr cpsr_f, #0
    .word 0xE12FE120
    mrs r2, cpsr
    ldr r0, =0x50000000
    msr cpsr_f, #0
    .word 0xE12F0000
    mrs r3, cpsr
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 15. Each word is a correct MSR CPSR_fsxc,Rm (bits 12 to 15 all 1), with a shift in bits 4
@ to 11. Probe 14 shows an LSR shift there. In User mode, an MSR writes only the flags:
@   Row 2: E12FF0C0, Rm ASR #1, Rm = r0 = 80000000, NZCV = 0000 before it. The shift gives
@          C0000000, and no shift gives 80000000.
@   Row 3: E12FF260, Rm ROR #4, Rm = r0 = 00000005, NZCV = 0000 before it. The shift gives
@          50000000, and no shift gives 00000005.
@   Row 4: E12FF060, Rm RRX, Rm = r0 = 20000000, NZCV = 0010 before it. The shift gives 90000000,
@          and no shift gives 20000000.
probe_msr_shifts:
    adr r4, 1f
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    mov r0, #0x80000000
    msr cpsr_f, #0
1:  .word 0xE12FF0C0
    mrs r1, cpsr
    mov r0, #5
    msr cpsr_f, #0
    .word 0xE12FF260
    mrs r2, cpsr
    mov r0, #0x20000000
    msr cpsr_f, #0x20000000
    .word 0xE12FF060
    mrs r3, cpsr
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 16:
@   Row 2: E128F000, a correct MSR CPSR_f,r0, with r0 = 5F000000. Bits 24 to 27 show if the CPSR
@          keeps the reserved bits.
@   Row 3: E3280450, MSR CPSR_f,#50000000, with bits 12 to 15 clear, and NZCV = 0000 before it.
@   Row 4: not used.
probe_msr_other:
    adr r4, 1f
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    ldr r0, =0x5F000000
    msr cpsr_f, #0
1:  .word 0xE128F000
    mrs r1, cpsr
    msr cpsr_f, #0
    .word 0xE3280450
    mrs r2, cpsr
    mov r3, #0
    mov r0, #1
    b probe_finish
    .ltorg

@ Probes 17 to 1A. Each copies one word to WRAM_PROBE_PAD, then MOV r1,#0, then BX r3, and it
@ jumps to the word with r0 = bxs_land, LR = EEEEEEEE, and NZCV = 0000. A branch to r0 goes to
@ bxs_land, with r1 = 1. Else the word falls through to BX r3, with r1 = 0.
@   Row 2: r1, which is 1 if the word branched to r0.
@   Row 3: LR minus the word, or EEEEEEEE if LR did not change. A BLX gives 4.
@   Row 4: the CPSR after the word.
probe_bx_f150:
    ldr r8, =0xE12FF150
    b probe_bx_space
probe_bx_ff30:
    ldr r8, =0xE12FFF30
    b probe_bx_space
probe_bx_0010:
    ldr r8, =0xE12F0010
    b probe_bx_space
probe_bx_0f10:
    ldr r8, =0xE120FF10
    b probe_bx_space
probe_bx_af10:
    ldr r8, =0xE12AFF10
    b probe_bx_space
probe_bx_ff70:
    ldr r8, =0xE12FFF70
probe_bx_space:                 @ r8 = the word
    ldr r4, =WRAM_PROBE_PAD
    str r8, [r4]
    ldr r1, =0xE3A01000         @ mov r1, #0
    str r1, [r4, #4]
    ldr r1, =0xE12FFF13         @ bx r3
    str r1, [r4, #8]
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    adr r0, bxs_land
    adr r3, bxs_back
    ldr lr, =0xEEEEEEEE
    msr cpsr_f, #0
    bx r4
bxs_land:
    mov r1, #1
bxs_back:
    mrs r3, cpsr
    ldr r2, =0xEEEEEEEE
    cmp lr, r2
    ldrne r2, =WRAM_PROBE_PAD
    subne r2, lr, r2
    mov r0, #1
    b probe_finish
    .ltorg

@ Probes 1B and 1C run their words in Supervisor mode, where an SPSR is present. trap_run already
@ keeps the old SWI slot. The probe writes its own handler to that slot, and it executes SWI. The
@ handler keeps SPSR_svc in r12, executes the words, writes SPSR_svc back, and returns with MOVS.
@ Probe 1B:
@   Row 2: the CPSR AND 00FFFF00, after a correct MSR CPSR_sx,r0 with r0 = 00FFFF00. It shows if the
@          CPSR keeps bits 8 to 23.
@   Row 3: the SPSR after a correct MSR SPSR_fsxc,r0 with r0 = FFFFFFFF. It shows the bits that the
@          SPSR keeps.
@   Row 4: the SPSR after E16FE120, which is E12FE120 for the SPSR, with r0 = A0000000 and
@          SPSR = 00000010 before it. MSR SPSR_fsxc,r0,LSR #2 gives 28000000 or 20000000.
probe_priv_1b:
    ldr r4, =priv_1b
    b probe_priv
@ Probe 1C. The SPSR is 00000010 before each word:
@   Row 2: the SPSR after E3680450, MSR SPSR_f,#50000000 with bits 12 to 15 clear.
@   Row 3: the SPSR after E16F0000, MSR SPSR_fsxc,r0 with bits 12 to 15 clear, r0 = 50000000.
@   Row 4: the SPSR after E16FF0C0, MSR SPSR_fsxc,r0,ASR #1, r0 = 80000000.
@ Probe 20. Each word is a correct MSR SPSR_fsxc,r0 or MSR SPSR_c,r0, with no shift:
@   Row 2: the SPSR after MSR SPSR_fsxc,r0 with r0 = 00000005. Mode bit 4 forced to 1 gives 15.
@   Row 3: the SPSR after MSR SPSR_fsxc,r0 with r0 = 00000000.
@   Row 4: the SPSR after MSR SPSR_c,r0 with r0 = 000000C3, from SPSR = 00000010.
probe_priv_20:
    ldr r4, =priv_20
    b probe_priv
@ Probe 21. The handler writes mode 03 to the CPSR, which is the 26-bit Supervisor mode. If the CPU
@ forces mode bit 4 to 1, the mode stays 13, and nothing changes. If not, the CPU reads the CPSR, and
@ the next instruction writes the old control byte back. Those two instructions use only r0 and r2,
@ which no mode banks. The handler also keeps LR in r11, for the return.
@   Row 2: the CPSR before the write.
@   Row 3: the CPSR immediately after the write of mode 03. 13 in the low 5 bits shows the forced bit.
@   Row 4: the CPSR after the old control byte is back.
probe_priv_21:
    ldr r4, =priv_21
    b probe_priv
probe_priv_1c:
    ldr r4, =priv_1c
probe_priv:                     @ r4 = the handler
    adr r1, 1f
    ldr r0, =WRAM_PROBE_TARGET
    str r1, [r0]
    mov r0, #KERNEL_SWI_SLOT
    str r4, [r0]
1:  swi 0
    mov r0, #1
    b probe_finish
    .ltorg

priv_1b:
    mrs r12, spsr
    ldr r0, =0x00FFFF00
    .word 0xE126F000            @ msr cpsr_sx, r0
    mrs r1, cpsr
    and r1, r1, r0
    mvn r0, #0
    msr spsr_fsxc, r0
    mrs r2, spsr
    mov r0, #0x10
    msr spsr_fsxc, r0
    mov r0, #0xA0000000
    .word 0xE16FE120
    mrs r3, spsr
    msr spsr_fsxc, r12
    movs pc, lr
    .ltorg

priv_21:
    mov r11, lr
    mrs r0, cpsr
    mov r1, r0
    bic r3, r0, #0x1F
    orr r3, r3, #0x03
    msr cpsr_c, r3
    mrs r2, cpsr
    msr cpsr_c, r0
    mrs r3, cpsr
    mov lr, r11
    movs pc, lr
    .ltorg

priv_20:
    mrs r12, spsr
    mov r0, #0x05
    msr spsr_fsxc, r0
    mrs r1, spsr
    mov r0, #0
    msr spsr_fsxc, r0
    mrs r2, spsr
    mov r0, #0x10
    msr spsr_fsxc, r0
    mov r0, #0xC3
    msr spsr_c, r0
    mrs r3, spsr
    msr spsr_fsxc, r12
    movs pc, lr
    .ltorg

priv_1c:
    mrs r12, spsr
    mov r0, #0x10
    msr spsr_fsxc, r0
    .word 0xE3680450
    mrs r1, spsr
    mov r0, #0x10
    msr spsr_fsxc, r0
    mov r0, #0x50000000
    .word 0xE16F0000
    mrs r2, spsr
    mov r0, #0x10
    msr spsr_fsxc, r0
    mov r0, #0x80000000
    .word 0xE16FF0C0
    mrs r3, spsr
    msr spsr_fsxc, r12
    movs pc, lr
    .ltorg

@ Probe 1F. NZCV = 0000 before each word. A branch to r0 causes a prefetch abort, which the trap
@ records.
@   Row 2: E12F0010 (Rs = r0, LSL), r0 = 50000000. r0 AND FF = 0, thus an MSR gives 50000000.
@   Row 3: E12F1010 (Rs = r1, LSL), r0 = 05000000, r1 = 4. An MSR with the register shift gives
@          50000000. An MSR with no shift gives 05000000, which writes no flag.
@   Row 4: E12FE110, the same as row 3, with bits 12 to 15 = E.
probe_msr_bit4:
    adr r4, 1f
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    mov r0, #0x50000000
    msr cpsr_f, #0
1:  .word 0xE12F0010
    mrs r12, cpsr
    mov r0, #0x05000000
    mov r1, #4
    msr cpsr_f, #0
    .word 0xE12F1010
    mrs r2, cpsr
    mov r0, #0x05000000
    mov r1, #4
    msr cpsr_f, #0
    .word 0xE12FE110
    mrs r3, cpsr
    mov r1, r12
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 22. Writes to COUNT (+4) of Timer2. trap_run masks the interrupt of Timer2, and Timer1 is the
@ watchdog. The probe keeps PERIOD and CONTROL of Timer2, and it writes them back.
@   Row 2: Timer2 stopped, with COUNT = 0555 from the enable edge. COUNT after a write of 0ABC.
@   Row 3: Timer2 running at /512, with COUNT = 7FFF from the enable edge. COUNT immediately after
@          a write of 0ABC.
@   Row 4: PERIOD after the write of row 3. PERIOD is 7FFF before it.
probe_count_write:
    adr r1, 1f
    ldr r0, =WRAM_PROBE_TARGET
    str r1, [r0]
    ldr r4, =TIMER2_BASE
    ldr r5, [r4]
    ldr r6, [r4, #8]
    mov r0, #0
    str r0, [r4, #8]
    ldr r0, =0x0555
    str r0, [r4]
    mov r0, #6                  @ /512, enable: COUNT = PERIOD
    str r0, [r4, #8]
    mov r0, #0
    str r0, [r4, #8]
    ldr r0, =0x0ABC
1:  str r0, [r4, #4]
    ldr r1, [r4, #4]
    ldr r0, =0x7FFF
    str r0, [r4]
    mov r0, #6
    str r0, [r4, #8]
    ldr r0, =0x0ABC
    str r0, [r4, #4]
    ldr r2, [r4, #4]
    ldr r3, [r4]
    mov r0, #0
    str r0, [r4, #8]
    str r5, [r4]
    str r6, [r4, #8]
    mov r0, #1
    b probe_finish
    .ltorg

@ The IRQ return address is the address of the interrupted instruction + 4.
probe_watchdog:
    adr r4, 1f
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    mov r1, #0
1:  b 1b

probe_data_flash:
    ldr r4, =probe_flash_data
    b probe_data
probe_data_bios:
    ldr r4, =0x04000210
    b probe_data
probe_data_wram:
    ldr r4, =WRAM_CPU_DATA
@ r4 = an aligned address -> row 2 = LDR at +2, rows 3 and 4 = the words at +0 and +4.
probe_data:
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    ldr r1, [r4, #2]
    ldr r2, [r4]
    ldr r3, [r4, #4]
    mov r0, #1
    b probe_finish
    .ltorg

@ The trap handlers. Each one runs in the mode of its exception, with no stack.
trap_und:
    mov r0, #2
    b trap_common
trap_swi:
    mov r0, #3
    b trap_common
trap_pabt:
    mov r0, #4
    b trap_common
trap_dabt:
    mov r0, #5
    b trap_common
trap_irq:
    mov r0, #6
trap_common:                    @ r0 = the result
    ldr r12, =WRAM_PROBE_TARGET
    ldr r12, [r12]
    cmp r1, #0
    subne r1, r1, r12           @ row 4
    sub r2, lr, r12             @ row 2
    mrs r3, spsr                @ row 3
    @ Stop the watchdog, and mask and acknowledge each source. If not, the IRQ line stays asserted
    @ after the return.
    ldr r12, =TIMER1_BASE
    mov r11, #0
    str r11, [r12, #8]
    ldr r12, =INTC_MASK
    mvn r11, #0
    str r11, [r12]
    ldr r12, =INTC_BASE
    str r11, [r12, #0x10]
    @ Return to probe_trapped in User mode and in the ARM state, whatever the state at the exception.
    mrs r12, spsr
    bic r12, r12, #0xFF
    orr r12, r12, #0x10
    msr spsr_fsxc, r12
    ldr lr, =probe_trapped
    movs pc, lr
    .ltorg

@ User mode. r0 = the result, r1 = row 4, r2 = row 2, r3 = row 3.
probe_trapped:
    mov r12, r1
    mov r1, r2
    mov r2, r3
    mov r3, r12

@ User mode. r0 = the result, r1 to r3 = rows 2 to 4. Loads the SP of the caller again, writes the
@ rows, writes the old slots and the old Timer1 back, and returns from probe_run.
probe_finish:
    ldr r12, =WRAM_PROBE_SP
    ldr sp, [r12]
    ldr r12, =WRAM_PROBE_ROWS
    str r1, [r12, #4]
    str r2, [r12, #8]
    str r3, [r12, #12]
    ldr r1, =WRAM_PROBE_SEL
    ldr r1, [r1]
    mov r1, r1, lsl #24
    orr r1, r1, r0, lsl #16
    str r1, [r12]

    ldr r4, =TIMER1_BASE
    mov r0, #0
    str r0, [r4, #8]
    ldr r0, =INTC_MASK
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]

    ldr r5, =WRAM_PROBE_SLOTS
    ldr r0, [r5]
    mov r1, #KERNEL_UND_SLOT
    str r0, [r1]
    ldr r0, [r5, #4]
    mov r1, #KERNEL_SWI_SLOT
    str r0, [r1]
    ldr r0, [r5, #8]
    mov r1, #KERNEL_PABT_SLOT
    str r0, [r1]
    ldr r0, [r5, #12]
    mov r1, #KERNEL_DABT_SLOT
    str r0, [r1]
    ldr r0, [r5, #16]
    mov r1, #KERNEL_IRQ_SLOT
    str r0, [r1]

    ldr r5, =WRAM_PROBE_T1
    ldr r0, [r5]
    str r0, [r4]
    ldr r0, [r5, #4]
    str r0, [r4, #4]
    ldr r0, [r5, #8]
    str r0, [r4, #8]

    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ The target of probes 0 and 6 to D. The target is probe_pad + 4. probe_run copies these words to
@ WRAM_PROBE_PAD for probes A to D.
    .align 2
probe_pad:
    .word 0xE12FFF13            @ bx r3
    .word 0xE1A0100F            @ mov r1, pc
    .word 0xE12FFF13, 0xE12FFF13, 0xE12FFF13, 0xE12FFF13, 0xE12FFF13, 0xE12FFF13

@ The target of probes E and F. The rules, for a fetch at the target + 2:
@   - The halfword at that address, in both halves: 13A513A5, MOVNE r1,#0x94000002. Then E7F0E7F0,
@     which is undefined. A trap 02, with row 2 = A, and r1 = 0x94000002.
@   - The aligned word, with bit 1 of R15 kept: 13A52F01, MOVNE r2,#4. Then E7F0E7F0. A trap 02,
@     with row 2 = A, and r1 = 0.
@   - The aligned word, with R15 force aligned: the same, but row 2 = 8.
@   - The bytes at the target + 2 to + 5: E7F013A5, LDRB r1,[r0,r5,ASR #7]!, a read of one byte of
@     WRAM_CPU_DATA. Then E7F0E7F0. A trap 02, with row 2 = A, and r1 = 0x11.
@   - The aligned word, rotated by 16: 2F0113A5, SWICS. A trap 03, with row 2 = 6.
    .align 2
probe_fetch_pad:
    .word 0x13A52F01
    .word 0xE7F0E7F0, 0xE7F0E7F0, 0xE7F0E7F0

@ The FLASH1 data of probe 3: the bytes 11 22 33 84 55 66 77 88.
probe_flash_data:
    .word 0x84332211, 0x88776655


@ =============================================================================================
@ Screen 13: does bit 0 of CLK control (0x0B000004) stop the CPU and the timers?
@
@ This is the test of run_stop_test in experiments.s, with a separate count for each phase. Timer1
@ runs at /512 with period STOP_TIMER_PERIOD, thus it expires approximately each 128ms. A store of 1
@ to CLK control stops the CPU, and a button press wakes it. A unit that ran Timer1 for a short time
@ near the stop counted 1 or 2 interrupts there. These rows show when those interrupts occur:
@   Row 1: the seconds of RTC time across the store.
@   Row 2: bits 16 to 31: the Timer1 interrupts before the store. Bits 0 to 15: the Timer1 interrupts
@          after the store. The CPU handles each of those after the wake.
@   Row 3: RTC seconds (BCD), one byte each: before the store, at the first and at the second Timer1
@          interrupt after the store, and after the wake. FF = no such interrupt.
@   Row 4: Timer1 COUNT just before the store (bits 16 to 31), and just after the wake (bits 0 to 15).
@          If Timer1 stops with the CPU, the two values are almost the same.

@ redraw_screen calls this function on screen 13. Draws the four rows at rows 7, 13, 19, and 25, of
@ the mode that ran last.
    .global draw_stop_rows
draw_stop_rows:
    push {r4, r5, r6, lr}
    ldr r4, =WRAM_STOP_MODE
    ldr r6, [r4]
    cmp r6, #STOP_MODE_COUNT
    movhs r6, #0
    mov r0, r6                  @ the mode number, next to the D
    cmp r6, #16                 @ two digits from mode 0x10
    movhs r0, r6, lsr #4
    mov r1, #0
    mov r2, #4
    bl draw_glyph
    cmp r6, #16
    blo 4f
    and r0, r6, #0xF
    mov r1, #0
    mov r2, #8
    bl draw_glyph
4:  cmp r6, #0
    beq 1f
    ldr r4, =stop_rows
    sub r6, r6, #1
    ldr r4, [r4, r6, lsl #2]
    mov r5, #7
2:  ldr r0, [r4], #4
    mov r1, r5
    mov r2, #0
    bl draw_hex_u32
    add r5, r5, #6
    cmp r5, #31
    blo 2b
    pop {r4, r5, r6, lr}
    bx lr
1:  ldr r4, =WRAM_STOP_SECONDS
    ldr r0, [r4]
    mov r1, #7
    mov r2, #0
    bl draw_hex_u32
    ldr r4, =WRAM_STOP_BEFORE
    ldr r0, [r4]
    ldr r4, =WRAM_STOP_AFTER
    ldr r1, [r4]
    mov r1, r1, lsl #16
    orr r0, r0, r1
    mov r0, r0, ror #16
    mov r1, #13
    mov r2, #0
    bl draw_hex_u32
    ldr r4, =WRAM_STOP_RTC
    ldr r0, [r4]
    mov r1, #19
    mov r2, #0
    bl draw_hex_u32
    ldr r4, =WRAM_STOP_T1
    ldr r0, [r4]
    mov r1, #25
    mov r2, #0
    bl draw_hex_u32
    pop {r4, r5, r6, lr}
    bx lr
    .ltorg

@ poll_buttons calls this function on screen 13. r5 = the button bits, r0 = the button bits of the
@ last poll. Up selects the next mode, and Down runs the selected mode:
@   0  stop_test_phased     the stop test, with a count for each phase
@   1  stop_test_masked     Timer1 masked, with a sample of the Timer1 request and count
@   2  stop_test_instr      the Timer1 count in the first three instructions after the store
@   3  stop_test_capture    Timer1 and ACTION unmasked, with a record of each interrupt
@   4  stop_test_capture    Timer1 and each button unmasked, with a record of each interrupt
@   5  stop_test_held       the hold bit of a held button, with each source masked
@   6  stop_test_instr      the same as mode 2, with a MOV of 1 cycle after the store
@   7  stop_test_instr      the same as mode 2, with 16 MOVs after the store
@   8  stop_test_unmask     the hold bit of a held button after a mask with no acknowledge
@   9  stop_test_release    the hold bit of a button after a release with no acknowledge
@  10  stop_test_window     four stops, with 1, 2, 3, and 4 MOVs before one read of Timer1
@  11  stop_test_wram       four stops: three from WRAM, and one with a MOV of 3 cycles
@  12  stop_test_rtc        the RTC request at each edge of the RTC line, with each source masked
@  13  stop_test_rtc_wake   a stop with the RTC and ACTION unmasked: does the RTC wake the CPU?
@  14  stop_test_rearm      the cost of a Timer2 rearm with a disable and an enable, over FIQ
@  15  stop_test_rtc_wake_hold  the stop of mode 13, with a read of the INTC after the wake, and no mask
@  16  stop_test_rtc_latch  a stop with only ACTION unmasked: does an RTC edge set the request?
@  17  stop_test_fiq_direct the rearm of mode 14, with a handler in the FIQ slot of the vector table
@  18  stop_test_fiq_branch the handler of mode 17 in WRAM, with a B at the FIQ vector and with its LDR PC
@  19  stop_test_irq_direct the same as mode 17, with Timer1 and a handler in the IRQ slot
@  20  stop_test_ir_start_00 the IR line at the start of receive mode, IRDA_MODE = 0x00
@  21  stop_test_ir_start_0c the same, IRDA_MODE = 0x0C
@  22  stop_test_irq_count  the instructions that the interrupted code executes after a request
@ -> r1 = 1 if this function used a press, and 0 if not. Keeps r0 and r4 to r11.
    .global stop_buttons
stop_buttons:
    push {r0, r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r4, =WRAM_STOP_MODE
    ldr r6, [r4]
    cmp r6, #STOP_MODE_COUNT
    movhs r6, #0
    tst r5, #0x10               @ Up: the next mode
    beq 1f
    tst r0, #0x10
    bne 1f
    add r6, r6, #1
    cmp r6, #STOP_MODE_COUNT
    movhs r6, #0
    str r6, [r4]
    mov r1, #1
    b 3f
1:  tst r5, #8                  @ Down: run the selected mode
    beq 2f
    tst r0, #8
    bne 2f
    str r6, [r4]
    ldr r1, =stop_modes
    ldr r1, [r1, r6, lsl #2]
    mov r0, r6
    mov lr, pc
    bx r1
    mov r1, #1
    b 3f
2:  mov r1, #0
3:  pop {r0, r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ The modes of screen 13. Each one gets r0 = the mode.
stop_modes:
    .word stop_test_phased      @ 0
    .word stop_test_masked      @ 1
    .word stop_test_instr       @ 2
    .word stop_test_capture     @ 3
    .word stop_test_capture     @ 4
    .word stop_test_held        @ 5
    .word stop_test_instr       @ 6
    .word stop_test_instr       @ 7
    .word stop_test_unmask      @ 8
    .word stop_test_release     @ 9
    .word stop_test_window      @ 10
    .word stop_test_wram        @ 11
    .word stop_test_rtc         @ 12
    .word stop_test_rtc_wake    @ 13
    .word stop_test_rearm       @ 14
    .word stop_test_rtc_wake_hold @ 15
    .word stop_test_rtc_latch   @ 16
    .word stop_test_fiq_direct  @ 17
    .word stop_test_fiq_branch  @ 18
    .word stop_test_irq_direct  @ 19
    .word stop_test_ir_start_00 @ 20
    .word stop_test_ir_start_0c @ 21
    .word stop_test_irq_count   @ 22

@ The masked mode of screen 13. It is the same as stop_test_phased, but Timer1 stays masked. Only
@ ACTION is unmasked, for the wake, and its handler acknowledges only the buttons. Thus each Timer1
@ request stays in the hold register of the INTC, and a read shows it. Each row is one sample:
@ bits 28 to 31 are the Timer1 control (6 = /512 and enabled), bits 24 to 27 are the Timer1 bit of
@ the hold register (1 = a request), and bits 0 to 15 are the Timer1 count.
@   Row 1: before this test changes Timer1. That is the state that earlier screens left.
@   Row 2: immediately after Timer1 is armed, and after an acknowledge of Timer1.
@   Row 3: immediately before the store to CLK control.
@   Row 4: immediately after the wake.
@ r4 = TIMER1_BASE. Arms Timer1 at STOP_TIMER_PERIOD with STOP_TIMER_CTRL, approximately 8Hz, then
@ acknowledges the buttons and Timer1. A Timer1 request that an earlier expiry latched would cause
@ an interrupt at the unmask, and that interrupt is not part of a test.
@ -> r0 = INTC_BASE, r1 = INT_BUTTON_BITS | INT_TIMER1_BIT.
stop_arm_timer1:
    mov r0, #0
    str r0, [r4, #8]
    ldr r0, =STOP_TIMER_PERIOD
    str r0, [r4]
    mov r0, #STOP_TIMER_CTRL
    str r0, [r4, #8]
    ldr r0, =INTC_BASE
    ldr r1, =(INT_BUTTON_BITS | INT_TIMER1_BIT)
    str r1, [r0, #0x10]
    bx lr

@ A bar across the middle of the screen, at rows 14 to 16. It stays on the LCD while the CPU is
@ stopped. Uses r0 to r3.
stop_bar:
    push {lr}
    mov r0, #14
    mov r1, #0
    mov r2, #31
    bl draw_hline
    mov r0, #15
    mov r1, #0
    mov r2, #31
    bl draw_hline
    mov r0, #16
    mov r1, #0
    mov r2, #31
    bl draw_hline
    pop {pc}
    .ltorg

@ The rows of modes 1 to 11.
stop_rows:
    .word WRAM_STOP_MASKED
    .word WRAM_STOP_M2
    .word WRAM_STOP_M3
    .word WRAM_STOP_M4
    .word WRAM_STOP_M5
    .word WRAM_STOP_M6
    .word WRAM_STOP_M7
    .word WRAM_STOP_M8
    .word WRAM_STOP_M9
    .word WRAM_STOP_M10
    .word WRAM_STOP_M11
    .word WRAM_STOP_M12
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13
    .word WRAM_STOP_M13

    .global stop_test_masked
stop_test_masked:
    push {r4, r5, r6, r7, r8, lr}
    ldr r4, =TIMER1_BASE
    ldr r8, =WRAM_STOP_MASKED
    bl stop_sample
    str r0, [r8]

    ldr r5, [r4]                        @ keep Timer1
    ldr r6, [r4, #4]
    ldr r7, [r4, #8]

    ldr r0, =stop_masked_handler        @ install the handler before the unmask
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  bl stop_arm_timer1
    bl stop_sample
    str r0, [r8, #4]

    ldr r0, =INTC_ENABLE                @ unmask only ACTION
    mov r1, #1                          @ ACTION is bit 0
    str r1, [r0]

    bl stop_bar

    bl stop_sample
    str r0, [r8, #8]
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    str r1, [r0]                        @ the store under test

    bl stop_sample                      @ the CPU runs again here
    str r0, [r8, #12]

    ldr r0, =INTC_MASK                  @ mask and acknowledge each source
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]

    mov r0, #0                          @ remove the handler
    adr lr, 2f
    ldr r1, =register_irq_handler
    bx r1
2:  mov r0, #0                          @ restore Timer1
    str r0, [r4, #8]
    str r5, [r4]
    str r6, [r4, #4]
    str r7, [r4, #8]
    pop {r4, r5, r6, r7, r8, lr}
    bx lr
    .ltorg

@ r4 = TIMER1_BASE -> r0 = one sample of the masked mode. Uses r1 and r2.
stop_sample:
    ldr r0, [r4, #4]                    @ Timer1 count
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    ldr r1, [r4, #8]                    @ Timer1 control
    and r1, r1, #0xF
    orr r0, r0, r1, lsl #28
    ldr r1, =INTC_BASE                  @ the Timer1 bit of the hold register
    ldr r1, [r1]
    tst r1, #INT_TIMER1_BIT
    orrne r0, r0, #0x01000000
    bx lr
    .ltorg

@ The IRQ callback of the masked mode. It acknowledges only the buttons, thus a Timer1 request stays
@ in the hold register.
stop_masked_handler:
    push {r0, r1, lr}
    ldr r0, =INTC_BASE
    mov r1, #INT_BUTTON_BITS
    str r1, [r0, #0x10]
    pop {r0, r1, pc}
    .ltorg

@ Modes 2, 6, and 7. r0 = the mode. Timer1 is masked, and only ACTION is unmasked, the same as the
@ masked mode. Mode 2: the rows are the Timer1 count in the instruction before the store, and in
@ each of the first three instructions after the store. Mode 6: the same, but a MOV of 1 cycle is
@ the first instruction after the store, and the three reads follow it. Mode 7: the same, but with
@ 16 MOVs before the three reads. While ACTION stays down
@ after the wake, the CPU executes only the interrupt handler, and Timer1 counts. Thus each read
@ after the stop gives a different count from a read before the stop, and the first such row gives
@ the number of instructions that the CPU executes after the store before it stops.
stop_test_instr:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    mov r9, r0
    ldr r4, =TIMER1_BASE
    ldr r10, [r4]                       @ keep Timer1
    ldr r11, [r4, #8]

    ldr r0, =stop_masked_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  bl stop_arm_timer1
    ldr r0, =INTC_ENABLE                @ unmask only ACTION
    mov r1, #1                          @ ACTION is bit 0
    str r1, [r0]

    bl stop_bar

    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    cmp r9, #6
    beq 3f
    cmp r9, #7
    beq 5f
    ldr r5, [r4, #4]                    @ the count before the store
    str r1, [r0]                        @ the store under test
    ldr r6, [r4, #4]                    @ the first instruction after the store
    ldr r7, [r4, #4]                    @ the second
    ldr r8, [r4, #4]                    @ the third
    b 4f
3:  ldr r5, [r4, #4]                    @ mode 6: the count before the store
    str r1, [r0]                        @ the store under test
    mov r0, r0                          @ the first instruction after the store: 1 cycle
    ldr r6, [r4, #4]                    @ the second
    ldr r7, [r4, #4]                    @ the third
    ldr r8, [r4, #4]                    @ the fourth
    b 4f
5:  ldr r5, [r4, #4]                    @ mode 7: the count before the store
    str r1, [r0]                        @ the store under test
    .rept 16
    mov r0, r0                          @ instructions 1 to 16 after the store
    .endr
    ldr r6, [r4, #4]                    @ the 17th
    ldr r7, [r4, #4]                    @ the 18th
    ldr r8, [r4, #4]                    @ the 19th

4:  cmp r9, #6
    ldreq r9, =WRAM_STOP_M6
    beq 6f
    cmp r9, #7
    ldreq r9, =WRAM_STOP_M7
    ldrne r9, =WRAM_STOP_M2
6:
    mov r0, #0xFF00
    orr r0, r0, #0xFF                   @ r0 = FFFF
    and r5, r5, r0
    and r6, r6, r0
    and r7, r7, r0
    and r8, r8, r0
    str r5, [r9]
    str r6, [r9, #4]
    str r7, [r9, #8]
    str r8, [r9, #12]

    ldr r0, =INTC_MASK                  @ mask and acknowledge each source
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]
    mov r0, #0                          @ remove the handler
    adr lr, 2f
    ldr r1, =register_irq_handler
    bx r1
2:  mov r0, #0                          @ restore Timer1
    str r0, [r4, #8]
    str r10, [r4]
    str r11, [r4, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ Modes 3 and 4. r0 = the mode. Timer1 is unmasked, the same as the stop test of mode 0. Mode 3
@ unmasks only ACTION of the buttons, and mode 4 unmasks each button, the same as mode 0. The handler
@ counts the Timer1 interrupts in each phase, and it records the first two interrupts of each source:
@   Row 1: the Timer1 interrupts before the store (bits 16 to 31) and after it (bits 0 to 15).
@   Row 2: the hold register at the first interrupt (bits 16 to 31) and at the second (bits 0 to 15).
@   Row 3: the Timer1 count at the first interrupt and at the second, the same way.
@   Row 4: the phase of the first interrupt and of the second, the same way. 0 = before the store.
@ FFFF is a value that no interrupt recorded.
stop_test_capture:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    mov r9, r0
    ldr r4, =TIMER1_BASE
    ldr r10, [r4]                       @ keep Timer1
    ldr r11, [r4, #8]

    mov r0, #0                          @ clear the record
    ldr r1, =WRAM_CAP_PHASE
    str r0, [r1]
    ldr r1, =WRAM_CAP_BEFORE
    str r0, [r1]
    ldr r1, =WRAM_CAP_AFTER
    str r0, [r1]
    ldr r1, =WRAM_CAP_N
    str r0, [r1]
    mvn r0, #0
    ldr r1, =WRAM_CAP_HOLD
    str r0, [r1]
    str r0, [r1, #4]
    ldr r1, =WRAM_CAP_COUNT
    str r0, [r1]
    str r0, [r1, #4]
    ldr r1, =WRAM_CAP_PH
    str r0, [r1]
    str r0, [r1, #4]

    ldr r0, =stop_capture_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  bl stop_arm_timer1
    cmp r9, #3                          @ mode 3: only ACTION of the buttons
    ldreq r1, =(1 | INT_TIMER1_BIT)
    ldr r0, =INTC_ENABLE
    str r1, [r0]

    bl stop_bar

    ldr r2, =WRAM_CAP_PHASE
    mov r3, #1
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    str r3, [r2]                        @ phase 1
    str r1, [r0]                        @ the store under test

    ldr r0, =INTC_MASK                  @ the CPU runs again here. Mask each source.
    mvn r1, #0
    str r1, [r0]

    cmp r9, #3
    ldreq r8, =WRAM_STOP_M3
    ldrne r8, =WRAM_STOP_M4
    ldr r0, =WRAM_CAP_BEFORE
    ldr r0, [r0]
    ldr r1, =WRAM_CAP_AFTER
    ldr r1, [r1]
    bl stop_pack
    str r0, [r8]
    ldr r2, =WRAM_CAP_HOLD
    ldr r0, [r2]
    ldr r1, [r2, #4]
    bl stop_pack
    str r0, [r8, #4]
    ldr r2, =WRAM_CAP_COUNT
    ldr r0, [r2]
    ldr r1, [r2, #4]
    bl stop_pack
    str r0, [r8, #8]
    ldr r2, =WRAM_CAP_PH
    ldr r0, [r2]
    ldr r1, [r2, #4]
    bl stop_pack
    str r0, [r8, #12]

    ldr r0, =INTC_BASE                  @ acknowledge each source
    mvn r1, #0
    str r1, [r0, #0x10]
    mov r0, #0                          @ remove the handler
    adr lr, 2f
    ldr r1, =register_irq_handler
    bx r1
2:  mov r0, #0                          @ restore Timer1
    str r0, [r4, #8]
    str r10, [r4]
    str r11, [r4, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ Mode 5. It does not stop the CPU. The press of DOWN that starts it is still down at the start.
@ Each row is the hold register (bits 16 to 31) and the status register (bits 0 to 15). DOWN is
@ bit 3 (8) of each register.
@   Row 1: at the start, before this test changes the interrupt controller.
@   Row 2: immediately after the mask of each source and an acknowledge of DOWN.
@   Row 3: approximately 10 ms after row 2, with each source still masked.
@   Row 4: after one more acknowledge of DOWN, then the release of DOWN, then approximately 10 ms.
@ Each source stays masked at the end, the same as after the other modes.
stop_test_held:
    push {r4, r5, r6, lr}
    ldr r4, =INTC_BASE
    ldr r5, =WRAM_STOP_M5
    bl held_sample
    str r0, [r5]

    mvn r1, #0                          @ mask each source
    str r1, [r4, #0xC]
    mov r1, #8                          @ acknowledge DOWN
    str r1, [r4, #0x10]
    bl held_sample
    str r0, [r5, #4]

    bl held_delay
    bl held_sample
    str r0, [r5, #8]

    mov r1, #8                          @ acknowledge DOWN
    str r1, [r4, #0x10]
1:  ldr r0, [r4, #4]                    @ wait for the release of DOWN
    tst r0, #8
    bne 1b
    bl held_delay
    bl held_sample
    str r0, [r5, #12]
    pop {r4, r5, r6, lr}
    bx lr

@ Mode 8. It does not stop the CPU. The press of DOWN that starts it is still down at the start.
@ Each row is the hold register (bits 16 to 31) and the status register (bits 0 to 15), except
@ row 2. DOWN is bit 3 (8) of each register.
@   Row 1: after the mask of each source and an acknowledge of the buttons.
@   Row 2: in the IRQ callback, after the unmask of DOWN only: the hold register at the entry
@          (bits 16 to 31), and the hold register after the mask of DOWN with no acknowledge
@          (bits 0 to 15). FFFFFFFF if no interrupt occurs in approximately 10 ms.
@   Row 3: approximately 10 ms after the callback, with no acknowledge.
@   Row 4: after the release of DOWN, then approximately 10 ms, with no acknowledge.
@ If the hold bit of a held button is its live level AND its enable bit, the mask clears it, and
@ row 2 (bits 0 to 15) and row 3 do not show 0008 in the hold half. If it is a latch, they do.
@ Each source stays masked at the end, the same as after the other modes.
stop_test_unmask:
    push {r4, r5, r6, lr}
    ldr r4, =INTC_BASE
    ldr r5, =WRAM_STOP_M8
    mvn r0, #0
    str r0, [r5, #4]                    @ row 2: no interrupt yet

    ldr r0, =stop_unmask_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  mvn r1, #0                          @ mask each source
    str r1, [r4, #0xC]
    mov r1, #INT_BUTTON_BITS            @ acknowledge the buttons
    str r1, [r4, #0x10]
    bl held_sample
    str r0, [r5]

    mov r1, #8                          @ unmask DOWN only
    str r1, [r4, #8]
    ldr r6, =10000                      @ wait for the callback, approximately 10 ms at most
2:  ldr r0, [r5, #4]
    cmn r0, #1
    bne 3f
    subs r6, r6, #1
    bne 2b
3:  mov r1, #8                          @ mask DOWN, also if no interrupt occurred
    str r1, [r4, #0xC]

    bl held_delay
    bl held_sample
    str r0, [r5, #8]

4:  ldr r0, [r4, #4]                    @ wait for the release of DOWN
    tst r0, #8
    bne 4b
    bl held_delay
    bl held_sample
    str r0, [r5, #12]

    mvn r1, #0                          @ acknowledge each source
    str r1, [r4, #0x10]
    mov r0, #0                          @ remove the handler
    adr lr, 5f
    ldr r1, =register_irq_handler
    bx r1
5:  pop {r4, r5, r6, lr}
    bx lr
    .ltorg

@ The IRQ callback of mode 8. It masks DOWN, and it does not acknowledge it.
stop_unmask_handler:
    push {r0, r1, r2, lr}
    ldr r0, =INTC_BASE
    ldr r1, [r0]                        @ the hold register at the entry
    mov r2, #8
    str r2, [r0, #0xC]                  @ mask DOWN
    ldr r2, [r0]                        @ the hold register after the mask
    mov r1, r1, lsl #16
    mov r2, r2, lsl #16
    orr r1, r1, r2, lsr #16
    ldr r0, =WRAM_STOP_M8
    str r1, [r0, #4]
    pop {r0, r1, r2, pc}
    .ltorg

@ Mode 9. It does not stop the CPU. The press of DOWN that starts it is still down at the start.
@ The mode unmasks only DOWN, and its IRQ callback never acknowledges DOWN.
@   Row 1: the hold register and the status register, after the mask of each source and an
@          acknowledge of the buttons.
@   Row 2: the number of times that the callback ran.
@   Row 3: the hold register and the status register, in the first callback that occurs after the
@          release of DOWN. That callback masks DOWN. FFFFFFFF if no callback occurs after the
@          release.
@   Row 4: the hold register and the status register, approximately 10 ms after the release.
@ If the hold bit of a button is its level AND its enable bit, the interrupts stop at the release,
@ and row 3 is FFFFFFFF or shows no 0008 in the hold half. If it is a latch, row 3 shows 0008 in
@ the hold half. Each source stays masked at the end, the same as after the other modes.
stop_test_release:
    push {r4, r5, r6, lr}
    ldr r4, =INTC_BASE
    ldr r5, =WRAM_STOP_M9
    mov r0, #0
    str r0, [r5, #4]                    @ row 2: no callback yet
    mvn r0, #0
    str r0, [r5, #8]                    @ row 3: no callback after the release yet

    ldr r0, =stop_release_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  mvn r1, #0                          @ mask each source
    str r1, [r4, #0xC]
    mov r1, #INT_BUTTON_BITS            @ acknowledge the buttons
    str r1, [r4, #0x10]
    bl held_sample
    str r0, [r5]

    mov r1, #8                          @ unmask DOWN only
    str r1, [r4, #8]
2:  ldr r0, [r4, #4]                    @ wait for the release of DOWN
    tst r0, #8
    bne 2b
    bl held_delay
    bl held_sample
    str r0, [r5, #12]

    mvn r1, #0                          @ mask and acknowledge each source
    str r1, [r4, #0xC]
    str r1, [r4, #0x10]
    mov r0, #0                          @ remove the handler
    adr lr, 3f
    ldr r1, =register_irq_handler
    bx r1
3:  pop {r4, r5, r6, lr}
    bx lr
    .ltorg

@ The IRQ callback of mode 9. It counts each call, and it never acknowledges DOWN. In the first
@ call after the release of DOWN, it records the hold register and the status register in row 3.
@ In each call after the release, it masks DOWN.
stop_release_handler:
    push {r0, r1, r2, r3, lr}
    ldr r2, =WRAM_STOP_M9
    ldr r1, [r2, #4]                    @ row 2: one more call
    add r1, r1, #1
    str r1, [r2, #4]
    ldr r0, =INTC_BASE
    ldr r1, [r0, #4]
    tst r1, #8
    bne 9f                              @ DOWN is still down
    ldr r1, [r2, #8]
    cmn r1, #1
    bne 8f                              @ row 3 has a value already
    ldr r1, [r0]                        @ the hold register
    ldr r3, [r0, #4]                    @ the status register
    mov r1, r1, lsl #16
    mov r3, r3, lsl #16
    orr r1, r1, r3, lsr #16
    str r1, [r2, #8]
8:  mov r1, #8                          @ mask DOWN
    str r1, [r0, #0xC]
9:  pop {r0, r1, r2, r3, pc}
    .ltorg

@ One stop of mode 10, with k MOVs between the store and the read of Timer1. r4 = TIMER1_BASE,
@ r9 = the rows. The row at offset off is the count before the store (bits 16 to 31) and the count
@ of the read (bits 0 to 15). The digits at the top of the LCD show each stop that started.
    .macro WINDOW_STOP k, off
    mov r0, #\k
    mov r1, #0
    mov r2, #(4 + 4 * \k)               @ columns 8, 12, 16, and 20
    bl draw_glyph
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    ldr r5, [r4, #4]                    @ the count before the store
    str r1, [r0]                        @ the store under test
    .rept \k
    mov r0, r0
    .endr
    ldr r6, [r4, #4]                    @ the read after the MOVs
    mov r5, r5, lsl #16
    mov r6, r6, lsl #16
    orr r5, r5, r6, lsr #16
    str r5, [r9, #\off]
    .endm

@ Mode 10. Timer1 is masked, and only ACTION is unmasked, the same as mode 2. The mode makes four
@ stops, and ACTION wakes each one. Rows 1 to 4 are the stops with 1, 2, 3, and 4 MOVs between the
@ store and one read of Timer1. If the two halves of a row are equal, or 1 apart, the read
@ occurred before the stop. If they are different by more, the read occurred after the wake.
stop_test_window:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r4, =TIMER1_BASE
    ldr r10, [r4]                       @ keep Timer1
    ldr r11, [r4, #8]
    ldr r9, =WRAM_STOP_M10

    ldr r0, =stop_masked_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  bl stop_arm_timer1
    ldr r0, =INTC_ENABLE                @ unmask only ACTION
    mov r1, #1
    str r1, [r0]

    bl stop_bar

    WINDOW_STOP 1, 0
    WINDOW_STOP 2, 4
    WINDOW_STOP 3, 8
    WINDOW_STOP 4, 12

    ldr r0, =INTC_MASK                  @ mask and acknowledge each source
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]
    mov r0, #0                          @ remove the handler
    adr lr, 2f
    ldr r1, =register_irq_handler
    bx r1
2:  mov r0, #0                          @ restore Timer1
    str r0, [r4, #8]
    str r10, [r4]
    str r11, [r4, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ The code of one stop of mode 11 that executes from WRAM: the store, k MOVs, the read of Timer1,
@ and the return. Each MOV costs 1 cycle in WRAM. r0 = CLK_CONTROL_ADDR, r1 = 1, r4 = TIMER1_BASE.
@ -> r6 = the count of the read. copy_to_pad copies it to WRAM_PROBE_PAD (8 words).
    .macro WRAM_TEMPLATE k
wram_tpl_\k:
    str r1, [r0]                        @ the store under test
    .rept \k
    mov r0, r0
    .endr
    ldr r6, [r4, #4]                    @ the read after the MOVs
    bx lr
wram_end_\k:
    .endm
    WRAM_TEMPLATE 2
    WRAM_TEMPLATE 3
    WRAM_TEMPLATE 4

@ r0 = the first word, r1 = the end. Copies the words to WRAM_PROBE_PAD. Uses r0, r2, and r3.
copy_to_pad:
    ldr r2, =WRAM_PROBE_PAD
1:  ldr r3, [r0], #4
    str r3, [r2], #4
    cmp r0, r1
    blo 1b
    bx lr
    .ltorg

@ One stop of mode 11 that executes from WRAM, with k MOVs. d = the digit at the top of the LCD.
@ The row at offset off is the count before the store (bits 16 to 31) and the count of the read
@ (bits 0 to 15).
    .macro WRAM_STOP k, d, off
    mov r0, #\d
    mov r1, #0
    mov r2, #(4 + 4 * \d)              @ columns 8, 12, and 16
    bl draw_glyph
    ldr r0, =wram_tpl_\k
    ldr r1, =wram_end_\k
    bl copy_to_pad
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    ldr r2, =WRAM_PROBE_PAD
    ldr r5, [r4, #4]                    @ the count before the store
    mov lr, pc
    bx r2                               @ the store, the MOVs, and the read, in WRAM
    mov r5, r5, lsl #16
    mov r6, r6, lsl #16
    orr r5, r5, r6, lsr #16
    str r5, [r9, #\off]
    .endm

@ Mode 11. The same as mode 10, but the first three stops execute from WRAM, where a MOV costs 1
@ cycle, with 2, 3, and 4 MOVs between the store and one read of Timer1. The fourth stop executes
@ from FLASH, with one MOV with a register-specified shift (3 cycles) before the read. Each row is
@ the count before the store (bits 16 to 31) and the count of the read (bits 0 to 15). If the two
@ halves are equal, or 1 apart, the read occurred before the stop.
stop_test_wram:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r4, =TIMER1_BASE
    ldr r10, [r4]                       @ keep Timer1
    ldr r11, [r4, #8]
    ldr r9, =WRAM_STOP_M11

    ldr r0, =stop_masked_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  bl stop_arm_timer1
    ldr r0, =INTC_ENABLE                @ unmask only ACTION
    mov r1, #1
    str r1, [r0]

    bl stop_bar

    WRAM_STOP 2, 1, 0
    WRAM_STOP 3, 2, 4
    WRAM_STOP 4, 3, 8

    mov r0, #4                          @ the fourth stop, from FLASH
    mov r1, #0
    mov r2, #20
    bl draw_glyph
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    ldr r5, [r4, #4]                    @ the count before the store
    str r1, [r0]                        @ the store under test
    mov r7, r7, lsl r1                  @ a register-specified shift: 3 cycles
    ldr r6, [r4, #4]                    @ the read after it
    mov r5, r5, lsl #16
    mov r6, r6, lsl #16
    orr r5, r5, r6, lsr #16
    str r5, [r9, #12]

    ldr r0, =INTC_MASK                  @ mask and acknowledge each source
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]
    mov r0, #0                          @ remove the handler
    adr lr, 2f
    ldr r1, =register_irq_handler
    bx r1
2:  mov r0, #0                          @ restore Timer1
    str r0, [r4, #8]
    str r10, [r4]
    str r11, [r4, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ r4 = INTC_BASE -> r0 = the hold register (bits 16 to 31) and the status register (bits 0 to 15).
@ Uses r1.
held_sample:
    ldr r0, [r4]
    ldr r1, [r4, #4]
    mov r0, r0, lsl #16
    mov r1, r1, lsl #16
    orr r0, r0, r1, lsr #16
    bx lr

@ Approximately 10 ms at CLK_MODE 7. Uses r0.
held_delay:
    ldr r0, =10000
1:  subs r0, r0, #1
    bne 1b
    bx lr
    .ltorg

@ r0 = the high value, r1 = the low value -> r0 = (r0 AND FFFF) << 16 OR (r1 AND FFFF). Uses r1.
stop_pack:
    mov r0, r0, lsl #16
    mov r1, r1, lsl #16
    orr r0, r0, r1, lsr #16
    bx lr

@ The IRQ callback of modes 3 and 4. It counts the Timer1 interrupts of each phase. For the first two
@ interrupts of each source, it records the hold register, the Timer1 count, and the phase.
stop_capture_handler:
    push {r0, r1, r2, r3, r12, lr}
    ldr r0, =INTC_BASE
    ldr r1, [r0]                        @ r1 = the hold register
    str r1, [r0, #0x10]                 @ acknowledge each pending source
    ldr r2, =WRAM_CAP_PHASE
    ldr r2, [r2]                        @ r2 = the phase
    tst r1, #INT_TIMER1_BIT
    beq 1f
    cmp r2, #0
    ldreq r3, =WRAM_CAP_BEFORE
    ldrne r3, =WRAM_CAP_AFTER
    ldr r0, [r3]
    add r0, r0, #1
    str r0, [r3]
1:  ldr r3, =WRAM_CAP_N
    ldr r0, [r3]
    cmp r0, #2
    bhs 9f
    add r12, r0, #1
    str r12, [r3]
    mov r0, r0, lsl #2
    ldr r3, =WRAM_CAP_HOLD
    str r1, [r3, r0]
    ldr r3, =WRAM_CAP_PH
    str r2, [r3, r0]
    ldr r1, =TIMER1_BASE
    ldr r1, [r1, #4]
    ldr r3, =WRAM_CAP_COUNT
    str r1, [r3, r0]
9:  pop {r0, r1, r2, r3, r12, pc}
    .ltorg

@ Mode 0. poll_buttons calls stop_buttons at a press of Down on screen 13. This function does not
@ return until ACTION wakes the CPU. Keeps r4 to r8.
    .global stop_test_phased
stop_test_phased:
    push {r4, r5, r6, r7, r8, lr}
    mov r0, #0
    ldr r1, =WRAM_STOP_PHASE
    str r0, [r1]
    ldr r1, =WRAM_STOP_BEFORE
    str r0, [r1]
    ldr r1, =WRAM_STOP_AFTER
    str r0, [r1]
    ldr r1, =WRAM_STOP_T1
    str r0, [r1]
    mvn r0, #0
    ldr r1, =WRAM_STOP_RTC
    str r0, [r1]

    ldr r4, =TIMER1_BASE                @ keep Timer1
    ldr r5, [r4]
    ldr r6, [r4, #4]
    ldr r7, [r4, #8]

    ldr r0, =stop_irq_handler           @ install the handler before the unmask
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  bl stop_arm_timer1

    ldr r0, =INTC_ENABLE                @ unmask the buttons and Timer1
    str r1, [r0]

    bl stop_bar

    ldr r0, =RTC_TIME_ADDR              @ the seconds before the store
    ldr r0, [r0]
    and r0, r0, #0xFF
    ldr r1, =WRAM_STOP_SECONDS
    str r0, [r1]
    ldr r1, =WRAM_STOP_RTC
    strb r0, [r1, #3]

    ldr r0, [r4, #4]                    @ Timer1 COUNT before the store
    mov r0, r0, lsl #16
    ldr r1, =WRAM_STOP_T1
    str r0, [r1]

    ldr r2, =WRAM_STOP_PHASE
    mov r3, #1
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    str r3, [r2]                        @ phase 1
    str r1, [r0]                        @ the store under test

    @ The CPU runs again here. Keep the values first.
    ldr r0, [r4, #4]                    @ Timer1 COUNT after the wake
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    ldr r1, =WRAM_STOP_T1
    ldr r2, [r1]
    orr r2, r2, r0
    str r2, [r1]

    ldr r0, =RTC_TIME_ADDR              @ the seconds after the wake
    ldr r0, [r0]
    and r8, r0, #0xFF
    ldr r1, =WRAM_STOP_RTC
    strb r8, [r1]

    ldr r0, =CLK_CONTROL_ADDR
    ldr r2, [r0]
    ldr r0, =WRAM_STOP_READBACK
    str r2, [r0]

    ldr r0, =INTC_MASK                  @ mask each source
    mvn r2, #0
    str r2, [r0]

    ldr r0, =WRAM_STOP_BEFORE           @ the total, for WRAM_STOP_IRQCOUNT
    ldr r0, [r0]
    ldr r1, =WRAM_STOP_AFTER
    ldr r1, [r1]
    add r0, r0, r1
    ldr r1, =WRAM_STOP_IRQCOUNT
    str r0, [r1]

    mov r0, r8                          @ seconds: (after - before) mod 60
    bl bcd8_to_bin
    mov r8, r0
    ldr r0, =WRAM_STOP_SECONDS
    ldr r0, [r0]
    bl bcd8_to_bin
    subs r0, r8, r0
    addmi r0, r0, #60
    ldr r1, =WRAM_STOP_SECONDS
    str r0, [r1]

    mov r0, #0                          @ remove the handler
    adr lr, 2f
    ldr r1, =register_irq_handler
    bx r1
2:  mov r0, #0                          @ restore Timer1
    str r0, [r4, #8]
    str r5, [r4]
    str r6, [r4, #4]
    str r7, [r4, #8]
    pop {r4, r5, r6, r7, r8, lr}
    bx lr
    .ltorg

@ The IRQ callback of screen 13. It counts only Timer1, in the count of the phase. A button press also
@ causes an interrupt, which wakes the CPU. For the first two Timer1 interrupts after the store, it
@ keeps the RTC seconds.
stop_irq_handler:
    push {r0, r1, r2, r3, lr}
    ldr r0, =INTC_BASE
    ldr r1, [r0]
    str r1, [r0, #0x10]                 @ acknowledge each pending source
    tst r1, #INT_TIMER1_BIT
    beq 9f
    ldr r0, =WRAM_STOP_PHASE
    ldr r0, [r0]
    cmp r0, #0
    ldreq r2, =WRAM_STOP_BEFORE
    ldrne r2, =WRAM_STOP_AFTER
    ldr r3, [r2]
    add r3, r3, #1
    str r3, [r2]
    cmp r0, #0
    beq 9f
    cmp r3, #2
    bhi 9f
    ldr r0, =RTC_TIME_ADDR
    ldr r0, [r0]
    ldr r1, =WRAM_STOP_RTC
    rsb r3, r3, #3                      @ the first goes to byte 2, the second to byte 1
    strb r0, [r1, r3]
9:  pop {r0, r1, r2, r3, pc}
    .ltorg

@ Mode 12. It does not stop the CPU. It is in the first block, because the second block is full.
@ Each source is masked, and the mode reads the RTC request (bit 9 of the hold register) at each
@ edge of the RTC line (bit 9 of the status register). Each row is the hold register (bits 16 to
@ 31) and the status register (bits 0 to 15), approximately 10 ms after its step:
@   Row 1: the line is low, after an acknowledge of the RTC.
@   Row 2: after the next rising edge of the line.
@   Row 3: the line is still high, after an acknowledge of the RTC.
@   Row 4: after the next falling edge of the line.
@ FFFFFFFF is a row that the mode did not get to, because the line did not change in approximately
@ 4 seconds. Each source stays masked at the end, the same as after the other modes.
    .section .block1_tail, "ax"
    .global stop_test_rtc
stop_test_rtc:
    push {r4, r5, r6, lr}
    ldr r4, =INTC_BASE
    ldr r5, =WRAM_STOP_M12
    mvn r0, #0
    str r0, [r5]                        @ each row: not done yet
    str r0, [r5, #4]
    str r0, [r5, #8]
    str r0, [r5, #12]
    str r0, [r4, #0xC]                  @ mask each source

    mov r0, #0                          @ row 1: the line low, then an acknowledge
    bl rtc_wait_level
    beq 9f
    mov r1, #INT_RTC_BIT
    str r1, [r4, #0x10]
    bl held_delay
    bl held_sample
    str r0, [r5]

    mov r0, #INT_RTC_BIT                @ row 2: the rising edge
    bl rtc_wait_level
    beq 9f
    bl held_delay
    bl held_sample
    str r0, [r5, #4]

    mov r1, #INT_RTC_BIT                @ row 3: an acknowledge with the line high
    str r1, [r4, #0x10]
    bl held_delay
    bl held_sample
    str r0, [r5, #8]

    mov r0, #0                          @ row 4: the falling edge
    bl rtc_wait_level
    beq 9f
    bl held_delay
    bl held_sample
    str r0, [r5, #12]
9:  pop {r4, r5, r6, lr}
    bx lr

@ r0 = the RTC bit of the status register to wait for (0 or INT_RTC_BIT), r4 = INTC_BASE.
@ -> Z clear when the bit has that value, Z set after approximately 4 seconds with no change.
@ Uses r1 and r2.
rtc_wait_level:
    ldr r2, =0x00100000
1:  ldr r1, [r4, #4]
    and r1, r1, #INT_RTC_BIT
    cmp r1, r0
    beq 2f
    subs r2, r2, #1
    bne 1b
    bx lr                               @ Z is set: no change
2:  movs r1, #1                         @ Z is clear
    bx lr
    .ltorg

@ The third block. It starts with the target of probe 10, at 0x02004000. The target is the same as at
@ probe_pad + 4: MOV r1,PC, and then BX r3. The code that the first two blocks have no space for
@ follows it, and it continues into the fourth block.
    .section .block3, "ax"
    .arm
block3_target:
    .word 0xE1A0100F            @ mov r1, pc
    .word 0xE12FFF13            @ bx r3

@ The routine of each probe of screen 29. probe_run reads it.
    .align 2
probe_table:
    .word probe_aligned         @ 0
    .word probe_undefined       @ 1
    .word probe_watchdog        @ 2
    .word probe_data_flash      @ 3
    .word probe_data_bios       @ 4
    .word probe_data_wram       @ 5
    .word probe_mov_flash       @ 6
    .word probe_ldr_flash       @ 7
    .word probe_ldm_flash       @ 8
    .word probe_bx_flash        @ 9
    .word probe_mov_wram        @ A
    .word probe_ldr_wram        @ B
    .word probe_ldm_wram        @ C
    .word probe_bx_wram         @ D
    .word probe_fetch_flash     @ E
    .word probe_fetch_wram      @ F
    .word probe_after_app       @ 10
    .word probe_data_after_app  @ 11
    .word probe_after_block3    @ 12
    .word probe_data_after_block3 @ 13
    .word probe_msr_space       @ 14
    .word probe_msr_shifts      @ 15
    .word probe_msr_other       @ 16
    .word probe_bx_f150         @ 17
    .word probe_bx_ff30         @ 18
    .word probe_bx_0010         @ 19
    .word probe_bx_ff70         @ 1A
    .word probe_priv_1b         @ 1B
    .word probe_priv_1c         @ 1C
    .word probe_bx_0f10         @ 1D
    .word probe_bx_af10         @ 1E
    .word probe_msr_bit4        @ 1F
    .word probe_priv_20         @ 20
    .word probe_priv_21         @ 21
    .word probe_count_write     @ 22
    .word probe_flash_regs_a    @ 23
    .word probe_flash_regs_b    @ 24
    .word probe_wait_base       @ 25
    .word probe_wait2_20        @ 26
    .word probe_wait2_01        @ 27
    .word probe_wait2_low       @ 28
    .word probe_wait2_high      @ 29
    .word probe_wait1_10        @ 2A
    .word probe_wait1_07        @ 2B
    .word probe_empty_stm       @ 2C
    .word probe_empty_ldm       @ 2D
    .word probe_mis_flash1      @ 2E
    .word probe_mis_bios        @ 2F
    .word probe_flash2_data     @ 30
    .word probe_fetch_bios      @ 31
    .word probe_fetch_flash2    @ 32
    .word probe_store_after_app @ 33
    .word probe_ldm_abort       @ 34
    .word probe_thumb_dabt      @ 35
    .word probe_thumb_pabt      @ 36
    .word probe_thumb_bx        @ 37
    .word probe_wait2_02        @ 38
    .word probe_wait2_04        @ 39
    .word probe_wait2_08        @ 3A
    .word probe_wait2_10        @ 3B
    .word probe_wait2_40        @ 3C
    .word probe_wait2_80        @ 3D
    .word probe_wait2_write     @ 3E
    .word probe_wait2_wram_fetch @ 3F
    .word probe_wait2_10_short  @ 40
    .word probe_wait2_00_short  @ 41
    .word probe_wait2_flash_data @ 42
    .word probe_wram_wait2_02   @ 43
    .word probe_wram_wait2_08   @ 44
    .word probe_wram_wait2_40   @ 45
    .word probe_wram_read_02    @ 46
    .word probe_wram_read_08    @ 47
    .word probe_wram_read_40    @ 48
    .word probe_read3_49        @ 49
    .word probe_read3_4a        @ 4A
    .word probe_read3_4b        @ 4B
    .word probe_read3_4c        @ 4C
    .word probe_read3_4d        @ 4D
    .word probe_read3_4e        @ 4E
    .word probe_read3_4f        @ 4F
    .word probe_read3_50        @ 50
    .word probe_read3_51        @ 51
    .word probe_read3_52        @ 52
    .word probe_scan_53         @ 53
    .word probe_scan_54         @ 54
    .word probe_scan_55         @ 55
    .word probe_scan_56         @ 56
    .word probe_scan_show       @ 57
    .word probe_read3_wait_58   @ 58
    .word probe_read3_wait_59   @ 59
    .word probe_read3_wait_5a   @ 5A
    .word probe_fast_10         @ 5B
    .word probe_fast_00         @ 5C
    .word probe_thumb_wait      @ 5D
    .word probe_flash2_wait     @ 5E
    .word probe_bios_wait       @ 5F
    .word probe_exc_cost_a      @ 60
    .word probe_exc_cost_b      @ 61
    .word probe_read3_nowd      @ 62
    .word probe_ldm_base_abort  @ 63
    .word probe_ldr_wb_abort    @ 64
    .word probe_thumb_ldm_abort @ 65
    .word probe_thumb_pop_abort @ 66

@ Probe 23. Reads the flash control registers, and writes nothing.
probe_flash_regs_a:
    ldr r4, =FLASH_CTRL_BASE
    ldr r1, [r4]
    ldr r2, [r4, #4]
    ldr r3, [r4, #8]
    mov r0, #1
    b probe_finish

@ Probe 24. Row 4 holds bits 0 to 3 of F_BANK_VAL entries 0 to 7, entry 0 in bits 28 to 31.
probe_flash_regs_b:
    ldr r4, =FLASH_CTRL_BASE
    ldr r1, [r4, #0xC]
    ldr r2, [r4, #0x10]
    add r5, r4, #0x100
    mov r3, #0
    mov r6, #8
1:  ldr r0, [r5], #4
    and r0, r0, #0xF
    orr r3, r0, r3, lsl #4
    subs r6, r6, #1
    bne 1b
    mov r0, #1
    b probe_finish
    .ltorg

@ Keeps the period and the control of Timer0 in r10 and r11, then runs Timer0 at /2 from 0xFFFF.
@ Uses r0 and r1.
wait_timer_start:
    ldr r0, =TIMER0_BASE
    ldr r10, [r0]
    ldr r11, [r0, #8]
    mov r1, #0
    str r1, [r0, #8]
    ldr r1, =0xFFFF
    str r1, [r0]
    mov r1, #TIMER0_CTRL_DIV2
    str r1, [r0, #8]
    bx lr

@ Writes back the Timer0 that wait_timer_start kept. Uses r0 and r12.
wait_timer_stop:
    ldr r12, =TIMER0_BASE
    mov r0, #0
    str r0, [r12, #8]
    str r10, [r12]
    str r11, [r12, #8]
    bx lr

@ r0 = an address -> r0 = the Timer0 ticks of WAIT_READS reads of that address. Uses r1 to r3 and
@ r12. Each iteration is an LDR, a SUBS, and a BNE, in FLASH1.
wait_read_loop:
    push {r4, lr}
    ldr r12, =TIMER0_BASE
    ldr r2, =WAIT_READS
    ldr r4, [r12, #4]
1:  ldr r3, [r0]
    subs r2, r2, #1
    bne 1b
    ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, pc}

@ -> r0 = the Timer0 ticks of WAIT_FETCHES loops of four MOVs, a SUBS, and a BNE, in FLASH1. Uses r1
@ to r3 and r12.
wait_fetch_loop:
    push {r4, lr}
    ldr r12, =TIMER0_BASE
    ldr r2, =WAIT_FETCHES
    ldr r4, [r12, #4]
1:  mov r3, r3
    mov r3, r3
    mov r3, r3
    mov r3, r3
    subs r2, r2, #1
    bne 1b
    ldr r1, [r12, #4]
    sub r0, r4, r1
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, pc}
    .ltorg

@ -> r1 = the WRAM loop, r2 = the FLASH1 loop, r3 = the F_BANK_VAL loop.
wait_three_loops:
    push {r4, r5, lr}
    ldr r0, =WRAM_CPU_DATA
    bl wait_read_loop
    mov r4, r0
    bl wait_fetch_loop
    mov r5, r0
    ldr r0, =FLASH_CTRL_BASE + 0x100
    bl wait_read_loop
    mov r3, r0
    mov r1, r4
    mov r2, r5
    pop {r4, r5, pc}
    .ltorg

@ Probe 25. The three loops with the registers as the kernel left them.
probe_wait_base:
    bl wait_timer_start
    bl wait_three_loops
    bl wait_timer_stop
    mov r0, #1
    b probe_finish

@ r4 = the address of the register, r5 = the value. The three loops with that value, then 0 in the
@ register.
probe_wait_three:
    bl wait_timer_start
    str r5, [r4]
    bl wait_three_loops
    mov r0, #0
    str r0, [r4]
    bl wait_timer_stop
    mov r0, #1
    b probe_finish

@ Probes 26, 27, 2A, and 2B.
probe_wait2_20:
    ldr r4, =FLASH_CTRL_BASE + 0x10
    mov r5, #0x20
    b probe_wait_three
probe_wait2_01:
    ldr r4, =FLASH_CTRL_BASE + 0x10
    mov r5, #0x01
    b probe_wait_three
probe_wait1_10:
    ldr r4, =FLASH_CTRL_BASE + 0xC
    mov r5, #0x10
    b probe_wait_three
probe_wait1_07:
    ldr r4, =FLASH_CTRL_BASE + 0xC
    mov r5, #7
    b probe_wait_three

@ r5 = three values of F_WAIT2, in bits 0 to 7, 8 to 15, and 16 to 23. Rows 2 to 4 are the WRAM
@ loop with each value. Then F_WAIT2 is 0.
probe_wait2_bits:
    ldr r4, =FLASH_CTRL_BASE + 0x10
    bl wait_timer_start
    and r6, r5, #0xFF
    str r6, [r4]
    ldr r0, =WRAM_CPU_DATA
    bl wait_read_loop
    mov r7, r0
    mov r6, r5, lsr #8
    and r6, r6, #0xFF
    str r6, [r4]
    ldr r0, =WRAM_CPU_DATA
    bl wait_read_loop
    mov r8, r0
    mov r6, r5, lsr #16
    and r6, r6, #0xFF
    str r6, [r4]
    ldr r0, =WRAM_CPU_DATA
    bl wait_read_loop
    mov r9, r0
    mov r0, #0
    str r0, [r4]
    bl wait_timer_stop
    mov r1, r7
    mov r2, r8
    mov r3, r9
    mov r0, #1
    b probe_finish

@ Probes 28 and 29.
probe_wait2_low:
    ldr r5, =0x00080402
    b probe_wait2_bits
probe_wait2_high:
    ldr r5, =0x00804010
    b probe_wait2_bits
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Probes 2C and 2D: an empty register list with IB, DA, and DB. The base is WRAM_CPU_BUF_MID - 4 for
@ IB and WRAM_CPU_BUF_MID for DA and DB. Thus each address from the base - 0x40 to the base + 0x40
@ is in WRAM_CPU_BUF.

@ r9 = the base. -> r11 = the address of the first word of WRAM_CPU_BUF that is not 0, minus the
@ base, or 0xEEEE if each word is 0. Uses r2, r3, and r12.
empty_find:
    ldr r2, =WRAM_CPU_BUF
    mov r3, #32
1:  ldr r12, [r2]
    cmp r12, #0
    subne r11, r2, r9
    bxne lr
    add r2, r2, #4
    subs r3, r3, #1
    bne 1b
    ldr r11, =0xEEEE
    bx lr

@ r11 = the high value, r0 = the base after, r9 = the base -> r11 = the row. Uses r12.
empty_pack:
    sub r12, r0, r9
    mov r12, r12, lsl #16
    mov r11, r11, lsl #16
    orr r11, r11, r12, lsr #16
    bx lr

    .macro EMPTY_STM word, base, out
    mov r1, #0
    bl fill_cpu_buf
    ldr r9, =\base
    mov r0, r9
    .word \word
    bl empty_find
    bl empty_pack
    mov \out, r11
    .endm

probe_empty_stm:
    EMPTY_STM 0xE9A00000, WRAM_CPU_BUF_MID - 4, r4      @ stmib r0!, {}
    EMPTY_STM 0xE8200000, WRAM_CPU_BUF_MID, r5          @ stmda r0!, {}
    EMPTY_STM 0xE9200000, WRAM_CPU_BUF_MID, r6          @ stmdb r0!, {}
    mov r1, r4
    mov r2, r5
    mov r3, r6
    mov r0, #1
    b probe_finish
    .ltorg

@ Writes the address of word i of ldm_sled to word i of WRAM_CPU_BUF. Uses r2, r3, and r12.
fill_sled_buf:
    ldr r2, =WRAM_CPU_BUF
    ldr r3, =ldm_sled
    add r12, r2, #0x80
1:  str r3, [r2], #4
    add r3, r3, #4
    cmp r2, r12
    blo 1b
    bx lr
    .ltorg

@ An LDM that loads R15 from word i of WRAM_CPU_BUF lands at word i of this sled. Each word after it
@ adds 1 to r2, thus r2 = 32 - i at the end. The sled returns to r11.
ldm_sled:
    .rept 32
    add r2, r2, #1
    .endr
    bx r11

    .macro EMPTY_LDM word, base, out
    bl fill_sled_buf
    ldr r9, =\base
    mov r0, r9
    mov r2, #0
    adr r11, 1f
    .word \word
    ldr r2, =0x100                      @ R15 did not change
1:  bl ldm_row
    mov \out, r11
    .endm

@ r2 = the count of the sled, r0 = the base after, r9 = the base -> r11 = the row. Uses r12.
ldm_row:
    cmp r2, #0x100
    ldreq r11, =0xFFFF
    beq empty_pack
    rsb r12, r2, #32                    @ i
    ldr r11, =WRAM_CPU_BUF
    add r11, r11, r12, lsl #2
    sub r11, r11, r9
    b empty_pack

probe_empty_ldm:
    EMPTY_LDM 0xE9B00000, WRAM_CPU_BUF_MID - 4, r4      @ ldmib r0!, {}
    EMPTY_LDM 0xE8300000, WRAM_CPU_BUF_MID, r5          @ ldmda r0!, {}
    EMPTY_LDM 0xE9300000, WRAM_CPU_BUF_MID, r6          @ ldmdb r0!, {}
    mov r1, r4
    mov r2, r5
    mov r3, r6
    mov r0, #1
    b probe_finish
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Probes 2E and 2F. r4 = an aligned address -> rows 2 to 4: LDR at + 1, + 3, and + 2.
probe_mis_flash1:
    ldr r4, =probe_flash_data
    b probe_mis_data
probe_mis_bios:
    ldr r4, =0x04000210
probe_mis_data:
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    ldr r1, [r4, #1]
    ldr r2, [r4, #3]
    ldr r3, [r4, #2]
    mov r0, #1
    b probe_finish
    .ltorg

@ r0 = an address in FLASH1 -> r0 = the same byte in FLASH2, or 0 if no enabled physical block has
@ the slot of that address in F_BANK_VAL. Uses r1 to r3 and r12.
flash1_to_flash2:
    sub r1, r0, #0x02000000
    mov r2, r1, lsr #13                 @ the slot
    ldr r3, =FLASH_CTRL_BASE
    ldr r12, [r3, #8]                   @ F_BANK_FLG
    add r3, r3, #0x100
    mov r1, #0                          @ the physical block
1:  tst r12, #1
    beq 2f
    push {r0}
    ldr r0, [r3, r1, lsl #2]
    and r0, r0, #0xF
    cmp r0, r2
    pop {r0}
    beq 3f
2:  mov r12, r12, lsr #1
    add r1, r1, #1
    cmp r1, #16
    blo 1b
    mov r0, #0
    bx lr
3:  ldr r2, =0x1FFF
    and r0, r0, r2
    add r0, r0, r1, lsl #13
    add r0, r0, #FLASH2_BASE
    bx lr
    .ltorg

@ Probe 30. Rows 2 to 4: LDR from FLASH2 at + 1, + 2, and + 3 of the data of probe 3. A result of EE
@ if no physical block holds that data.
probe_flash2_data:
    ldr r0, =probe_flash_data
    bl flash1_to_flash2
    movs r4, r0
    moveq r0, #0xEE
    beq probe_finish
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    ldr r1, [r4, #1]
    ldr r2, [r4, #2]
    ldr r3, [r4, #3]
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 31. A fetch at 0x040038BA, with N = 1, Z = 0, and V = 0. At 0x040038B8 to 0x040038C3, J110
@ holds the words 4770DF05, 4770DF06, and DF082200. Each fetch rule gives a trap, and no store:
@   - The halfword in both halves: 47704770, undefined with MI. A trap 02, with row 2 = 6.
@   - The aligned word: two LDRBMI of a byte of WRAM_CPU_DATA to SP, then DF082200, SWILE. A trap 03,
@     with row 2 = E if bit 1 of R15 stays, and C if R15 is force aligned.
@   - The bytes at + 2 to + 5: DF064770, SWILE. A trap 03, with row 2 = 6.
@ probe_finish loads SP again after the trap.
probe_fetch_bios:
    ldr r4, =0x040038B8
    ldr r1, =WRAM_PROBE_TARGET
    str r4, [r1]
    add r2, r4, #2
    ldr r0, =WRAM_CPU_DATA
    mov r5, #0
    mov r6, #0
    mov r1, #0
    msr cpsr_f, #0x80000000             @ N = 1, Z = 0, C = 0, V = 0
    mov pc, r2

@ Probe 32. The fetch rule of probe E, in FLASH2.
probe_fetch_flash2:
    ldr r0, =probe_fetch_pad
    bl flash1_to_flash2
    movs r4, r0
    moveq r0, #0xEE
    beq probe_finish
    b probe_fetch
    .ltorg

@ Probe 33. A store after the app. A data abort gives a trap 05, with row 2 = 8.
probe_store_after_app:
    adr r1, 1f
    ldr r0, =WRAM_PROBE_TARGET
    str r1, [r0]
    ldr r4, =APP_END
    mov r1, #0
1:  str r1, [r4]
    mov r2, #0
    mov r3, #0
    mov r0, #1
    b probe_finish
    .ltorg

@ The tail of the trap handlers (see trap_common), for a handler of a probe. r0 = the result, r2 =
@ row 2, r3 = row 3, r1 = row 4. Runs in the mode of the exception.
probe_trap_tail:
    ldr r12, =TIMER1_BASE
    mov r11, #0
    str r11, [r12, #8]
    ldr r12, =INTC_MASK
    mvn r11, #0
    str r11, [r12]
    ldr r12, =INTC_BASE
    str r11, [r12, #0x10]
    mrs r12, spsr
    bic r12, r12, #0xFF
    orr r12, r12, #0x10
    msr spsr_fsxc, r12
    ldr lr, =probe_trapped
    movs pc, lr
    .ltorg

@ Probe 34. The data abort slot holds ldm_abort_handler for this probe. probe_finish writes the old
@ slot back.
probe_ldm_abort:
    ldr r0, =KERNEL_DABT_SLOT
    ldr r1, =ldm_abort_handler
    str r1, [r0]
    ldr r5, =block3_end
    ldr r6, =0xEEEEEEEE
    mov r7, r6
    mov r8, r6
    mov r9, r6
    mov r10, r6
    ldmia r5!, {r6, r7, r8, r9, r10}
    mov r2, #0                          @ no abort
    mov r3, r6
    mov r1, r10
    mov r0, #1
    b probe_finish
ldm_abort_handler:
    ldr r12, =block3_end
    sub r2, r5, r12                     @ row 2: the base after minus the base
    mov r3, r6                          @ row 3
    mov r1, r10                         @ row 4
    mov r0, #5
    b probe_trap_tail
    .ltorg

@ Probe 35. A Thumb LDR after the app.
probe_thumb_dabt:
    ldr r0, =thumb_dabt_ldr
    ldr r1, =WRAM_PROBE_TARGET
    str r0, [r1]
    add r0, r0, #1
    ldr r4, =APP_END
    mov r1, #0
    bx r0
    .ltorg
thumb_dabt_back:
    mov r2, #0
    mov r3, #0
    mov r0, #1
    b probe_finish

@ Probe 36. Thumb code at the end of the app.
probe_thumb_pabt:
    ldr r0, =APP_END
    ldr r1, =WRAM_PROBE_TARGET
    str r0, [r1]
    ldr r0, =block3_end_thumb + 1
    mov r1, #0
    bx r0
    .ltorg

@ Probe 37. A Thumb BX to an ARM address with bit 1 set.
probe_thumb_bx:
    ldr r4, =WRAM_PROBE_PAD + 4
    bl probe_pc_setup
    add r2, r4, #2
    ldr r0, =thumb_bx_word + 1
    bx r0
    .ltorg

    .thumb
    .align 2
thumb_dabt_ldr:
    ldr r1, [r4]
    ldr r2, =thumb_dabt_back
    bx r2
    .align 2
thumb_bx_word:
    bx r2
    .align 2
    .ltorg
    .arm

@ ---------------------------------------------------------------------------------------------
@ Mode 13 of screen 13 (D). The RTC and ACTION are unmasked, and each other source is masked. The
@ mode waits for a rising edge of the RTC line, acknowledges the RTC, and writes 1 to CLK control.
@ Thus the next rising edge of the RTC line comes approximately 1 second after the store. If the
@ RTC wakes the CPU, the device wakes by itself after approximately 1 second. If not, ACTION wakes
@ it. The IRQ callback records the first interrupt after the store:
@   Row 1: the RTC seconds (BCD) before the store (bits 8 to 15) and after the wake (bits 0 to 7).
@   Row 2: the hold register (bits 16 to 31) and the status register (bits 0 to 15) at the first
@          interrupt after the store. 0200 in the hold half is the RTC, and 0001 is ACTION.
@          FFFFFFFF if no interrupt occurred.
@   Row 3: the RTC time register at the first interrupt after the store.
@   Row 4: the number of interrupts after the store.
stop_test_rtc_wake:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r9, =WRAM_STOP_M13
    mov r0, #0
    str r0, [r9]
    str r0, [r9, #12]
    mvn r0, #0
    str r0, [r9, #4]
    str r0, [r9, #8]
    ldr r0, =WRAM_STOP_M13_PHASE
    mov r1, #0
    str r1, [r0]

    ldr r0, =rtc_wake_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  ldr r4, =INTC_BASE
    mvn r0, #0
    str r0, [r4, #0xC]                  @ mask each source
    str r0, [r4, #0x10]                 @ and acknowledge it
    ldr r0, =(INT_RTC_BIT | 1)          @ unmask the RTC and ACTION
    str r0, [r4, #8]
    bl stop_bar

    mov r0, #0                          @ wait for a rising edge of the RTC line
    bl rtc_wait_level
    mov r0, #INT_RTC_BIT
    bl rtc_wait_level
    mov r0, #INT_RTC_BIT                @ acknowledge the request of that edge
    str r0, [r4, #0x10]
    ldr r0, =RTC_TIME_ADDR
    ldr r5, [r0]
    and r5, r5, #0xFF                   @ the seconds before the store
    ldr r2, =WRAM_STOP_M13_PHASE
    mov r3, #1
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    str r3, [r2]                        @ phase 1
    str r1, [r0]                        @ the store under test

    ldr r0, =RTC_TIME_ADDR              @ the CPU runs again here
    ldr r6, [r0]
    and r6, r6, #0xFF
    mvn r0, #0
    str r0, [r4, #0xC]                  @ mask and acknowledge each source
    str r0, [r4, #0x10]
    orr r5, r6, r5, lsl #8
    str r5, [r9]                        @ row 1
    mov r0, #0                          @ remove the handler
    adr lr, 2f
    ldr r1, =register_irq_handler
    bx r1
2:  pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ The IRQ callback of mode 13. It acknowledges each pending source. After the store, it counts each
@ call, and it records the first one.
rtc_wake_handler:
    push {r0, r1, r2, r3, lr}
    ldr r0, =INTC_BASE
    ldr r1, [r0]                        @ the hold register
    ldr r2, [r0, #4]                    @ the status register
    str r1, [r0, #0x10]
    ldr r0, =WRAM_STOP_M13_PHASE
    ldr r0, [r0]
    cmp r0, #0
    beq 9f
    ldr r0, =WRAM_STOP_M13
    ldr r3, [r0, #12]
    add r3, r3, #1
    str r3, [r0, #12]                   @ row 4
    cmp r3, #1
    bne 9f
    mov r1, r1, lsl #16
    mov r2, r2, lsl #16
    orr r1, r1, r2, lsr #16
    str r1, [r0, #4]                    @ row 2
    ldr r1, =RTC_TIME_ADDR
    ldr r1, [r1]
    str r1, [r0, #8]                    @ row 3
9:  pop {r0, r1, r2, r3, pc}
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Mode 14 of screen 13 (E). The rearm method of the serial-carrying app: its FIQ handler disables
@ Timer2, writes the period, and enables Timer2 again. The enable loads the count from the period,
@ thus the time from the expiry to the enable adds to each period. The mode measures 64 periods
@ of 1016 at /2, the same as screen 10, with Timer0 at /32:
@   Row 1: the handler of screen 10, which writes the period and does not disable Timer2.
@   Row 2: a handler that disables Timer2, writes the period, and enables Timer2.
@ (row 2 - row 1) / 4 is the added Timer2 ticks for each period. Rows 3 and 4 are 0. This mode does
@ not stop the CPU.
stop_test_rearm:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r9, =WRAM_STOP_M13
    mov r0, #0
    str r0, [r9, #8]
    str r0, [r9, #12]
    ldr r0, =TIMER0_BASE                @ keep Timer0, then run it at /32
    ldr r10, [r0]
    ldr r11, [r0, #8]
    mov r1, #0
    str r1, [r0, #8]
    ldr r1, =0xFFFF
    str r1, [r0]
    mov r1, #TIMER0_CTRL_DIV32
    str r1, [r0, #8]

    ldr r0, =irq_rearm_handler_t2
    bl rearm_measure
    str r0, [r9]
    ldr r0, =rearm_disable_handler
    bl rearm_measure
    str r0, [r9, #4]
    ldr r0, =rearm_count_handler        @ rows 3 and 4
    bl rearm_measure

    ldr r0, =TIMER0_BASE                @ write Timer0 back
    mov r1, #0
    str r1, [r0, #8]
    str r10, [r0]
    str r11, [r0, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ r0 = an FIQ callback that counts each call in WRAM_REARM2_COUNTER -> r0 = the Timer0 ticks of
@ EXP8_INTERRUPTS periods of Timer2. The same method as run_experiment_10_fiq_rearm_latency in
@ experiments.s. Keeps r9 to r11.
rearm_measure:
    push {r4, r5, r6, r7, r8, lr}
    mov r8, r0
    ldr r0, =WRAM_REARM2_COUNTER
    mov r1, #0
    str r1, [r0]
    ldr r4, =TIMER2_BASE                @ keep Timer2
    ldr r5, [r4]
    ldr r7, [r4, #8]

    mov r0, r8
    adr lr, 1f
    ldr r1, =register_fiq_handler
    bx r1
1:  mov r0, #0                          @ arm Timer2
    str r0, [r4, #8]
    ldr r0, =EXP8_TIMER_PERIOD
    str r0, [r4]
    mov r0, #EXP8_TIMER_CTRL
    str r0, [r4, #8]
    ldr r0, =INTC_ENABLE                @ unmask only Timer2
    ldr r1, =INT_TIMER2_BIT
    str r1, [r0]

    ldr r8, =WRAM_REARM2_COUNTER
2:  ldr r0, [r8]                        @ start at an interrupt
    cmp r0, #0
    beq 2b
    mov r0, #0
    str r0, [r8]
    ldr r2, =TIMER0_COUNT
    ldr r3, [r2]
3:  ldr r0, [r8]
    cmp r0, #EXP8_INTERRUPTS
    blo 3b
    ldr r0, [r2]
    sub r6, r3, r0                      @ Timer0 counts down
    mov r6, r6, lsl #16
    mov r6, r6, lsr #16

    ldr r0, =INTC_MASK                  @ mask and acknowledge each source
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]
    mov r0, #0                          @ remove the handler
    adr lr, 4f
    ldr r1, =register_fiq_handler
    bx r1
4:  mov r0, #0                          @ write Timer2 back
    str r0, [r4, #8]
    str r5, [r4]
    str r7, [r4, #8]
    mov r0, r6
    pop {r4, r5, r6, r7, r8, lr}
    bx lr
    .ltorg

@ The FIQ callback of row 2 of mode 14: the rearm of the serial-carrying app.
rearm_disable_handler:
    push {r0, r1, lr}
    ldr r0, =INTC_BASE
    ldr r1, [r0]
    str r1, [r0, #0x10]                 @ acknowledge each pending source
    ldr r0, =TIMER2_BASE
    mov r1, #0
    str r1, [r0, #8]                    @ disable
    ldr r1, =EXP8_TIMER_PERIOD
    str r1, [r0]                        @ the period
    mov r1, #EXP8_TIMER_CTRL
    str r1, [r0, #8]                    @ enable: the count is the period again
    ldr r0, =WRAM_REARM2_COUNTER
    ldr r1, [r0]
    add r1, r1, #1
    str r1, [r0]
    pop {r0, r1, pc}
    .ltorg

@ The FIQ callback of rows 3 and 4 of mode 14. The same as rearm_disable_handler, with a read of the
@ Timer2 count at the entry (row 3) and immediately before the disable (row 4). Timer2 counts down
@ from the period after the expiry, thus the period minus each count is the Timer2 ticks from the
@ expiry to that read. The last period gives the rows.
rearm_count_handler:
    push {r0, r1, r2, lr}
    ldr r0, =TIMER2_BASE
    ldr r1, [r0, #4]
    ldr r2, =WRAM_STOP_M13
    str r1, [r2, #8]                    @ row 3: the count at the entry
    ldr r0, =INTC_BASE
    ldr r1, [r0]
    str r1, [r0, #0x10]                 @ acknowledge each pending source
    ldr r0, =TIMER2_BASE
    ldr r1, [r0, #4]
    str r1, [r2, #12]                   @ row 4: the count before the disable
    mov r1, #0
    str r1, [r0, #8]                    @ disable
    ldr r1, =EXP8_TIMER_PERIOD
    str r1, [r0]                        @ the period
    mov r1, #EXP8_TIMER_CTRL
    str r1, [r0, #8]                    @ enable
    ldr r0, =WRAM_REARM2_COUNTER
    ldr r1, [r0]
    add r1, r1, #1
    str r1, [r0]
    pop {r0, r1, r2, pc}
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Mode 15 of screen 13 (F). The same stop as mode 13, but the mode reads the INTC immediately after
@ the wake, and it masks no source until approximately 8 ms after the wake. Two MOVs follow the
@ store. The CPU executes both before the stop (see "CLK control" in docs/hardware-notes.md), thus
@ the two LDRs after them are the first reads after the wake. The IRQ callback counts each call
@ after the store:
@   Row 1: the RTC seconds (BCD) before the store (bits 8 to 15) and after the wake (bits 0 to 7).
@   Row 2: the hold register (bits 16 to 31) and the status register (bits 0 to 15), in the first
@          reads after the wake. 0200 in the hold half is the RTC, and 0001 is ACTION.
@   Row 3: the hold register and the status register at the first call after the store. FFFFFFFF
@          if no call occurred.
@   Row 4: the RTC line before the store (bits 24 to 31, 1 = high), bits 0 to 7 of the CPSR after
@          the wake (bits 16 to 23), and the number of calls after the store (bits 0 to 15).
stop_test_rtc_wake_hold:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r9, =WRAM_STOP_M13
    mov r0, #0
    str r0, [r9]
    str r0, [r9, #4]
    str r0, [r9, #12]
    mvn r0, #0
    str r0, [r9, #8]
    ldr r0, =WRAM_STOP_M13_PHASE
    mov r1, #0
    str r1, [r0]

    ldr r0, =rtc_wake_hold_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  ldr r4, =INTC_BASE
    mvn r0, #0
    str r0, [r4, #0xC]                  @ mask each source
    str r0, [r4, #0x10]                 @ and acknowledge it
    ldr r0, =(INT_RTC_BIT | 1)          @ unmask the RTC and ACTION
    str r0, [r4, #8]
    bl stop_bar

    mov r0, #0                          @ wait for a rising edge of the RTC line
    bl rtc_wait_level
    mov r0, #INT_RTC_BIT
    bl rtc_wait_level
    mov r0, #INT_RTC_BIT                @ acknowledge the request of that edge
    str r0, [r4, #0x10]
    ldr r0, =RTC_TIME_ADDR
    ldr r5, [r0]
    and r5, r5, #0xFF                   @ the seconds before the store
    ldr r11, [r4, #4]                   @ the status register before the store
    mov r11, r11, lsr #9
    and r11, r11, #1                    @ the RTC line
    ldr r2, =WRAM_STOP_M13_PHASE
    mov r3, #1
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    str r3, [r2]                        @ phase 1
    str r1, [r0]                        @ the store under test
    mov r0, r0                          @ the stop occurs after these two MOVs
    mov r0, r0
    ldr r7, [r4]                        @ the hold register, after the wake
    ldr r8, [r4, #4]                    @ the status register
    mrs r10, cpsr
    ldr r0, =RTC_TIME_ADDR
    ldr r6, [r0]
    and r6, r6, #0xFF                   @ the seconds after the wake
    ldr r0, =RTC_WAKE_WAIT              @ the wait, with the RTC and ACTION unmasked
2:  subs r0, r0, #1
    bne 2b
    mvn r0, #0
    str r0, [r4, #0xC]                  @ mask and acknowledge each source
    str r0, [r4, #0x10]
    orr r5, r6, r5, lsl #8
    str r5, [r9]                        @ row 1
    mov r7, r7, lsl #16
    mov r8, r8, lsl #16
    orr r7, r7, r8, lsr #16
    str r7, [r9, #4]                    @ row 2
    and r10, r10, #0xFF
    ldr r0, [r9, #12]
    orr r0, r0, r10, lsl #16
    orr r0, r0, r11, lsl #24            @ the RTC line before the store
    str r0, [r9, #12]                   @ row 4
    mov r0, #0                          @ remove the handler
    adr lr, 3f
    ldr r1, =register_irq_handler
    bx r1
3:  pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ The IRQ callback of mode 15. It acknowledges each pending source. After the store, it counts each
@ call, and it records the hold register and the status register at the first call (row 3).
rtc_wake_hold_handler:
    push {r0, r1, r2, r3, lr}
    ldr r0, =INTC_BASE
    ldr r1, [r0]                        @ the hold register
    ldr r2, [r0, #4]                    @ the status register
    str r1, [r0, #0x10]
    ldr r0, =WRAM_STOP_M13_PHASE
    ldr r0, [r0]
    cmp r0, #0
    beq 9f
    ldr r0, =WRAM_STOP_M13
    ldr r3, [r0, #12]
    add r3, r3, #1
    str r3, [r0, #12]                   @ row 4
    cmp r3, #1
    bne 9f
    mov r1, r1, lsl #16
    mov r2, r2, lsl #16
    orr r1, r1, r2, lsr #16
    str r1, [r0, #8]                    @ row 3
9:  pop {r0, r1, r2, r3, pc}
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Probes 38 to 3D: the three loops of probe 25, with one bit of F_WAIT2 for each probe, then 0 in
@ the register. Each probe writes only one bit, thus if the device stops, row 1 gives the bit.
probe_wait2_02:
    mov r5, #0x02
    b probe_wait2_one
probe_wait2_04:
    mov r5, #0x04
    b probe_wait2_one
probe_wait2_08:
    mov r5, #0x08
    b probe_wait2_one
probe_wait2_10:
    mov r5, #0x10
    b probe_wait2_one
probe_wait2_40:
    mov r5, #0x40
    b probe_wait2_one
probe_wait2_80:
    mov r5, #0x80
probe_wait2_one:
    ldr r4, =FLASH_CTRL_BASE + 0x10
    b probe_wait_three

@ r0 = an address -> r0 = the Timer0 ticks of WAIT_READS writes to that address. Uses r1 to r3 and
@ r12. Each iteration is an STR, a SUBS, and a BNE, in FLASH1.
wait_write_loop:
    push {r4, lr}
    ldr r12, =TIMER0_BASE
    ldr r2, =WAIT_READS
    ldr r4, [r12, #4]
1:  str r3, [r0]
    subs r2, r2, #1
    bne 1b
    ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, pc}

@ Probe 3E. The write loop to WRAM, with F_WAIT2 = 0 (row 2) and 0x20 (row 3). Then F_WAIT2 is 0.
probe_wait2_write:
    ldr r4, =FLASH_CTRL_BASE + 0x10
    bl wait_timer_start
    ldr r0, =WRAM_CPU_DATA
    bl wait_write_loop
    mov r7, r0
    mov r0, #0x20
    str r0, [r4]
    ldr r0, =WRAM_CPU_DATA
    bl wait_write_loop
    mov r8, r0
    mov r0, #0
    str r0, [r4]
    bl wait_timer_stop
    mov r1, r7
    mov r2, r8
    mov r3, #0
    mov r0, #1
    b probe_finish
    .ltorg

@ The loop of wait_fetch_loop, for a copy in WRAM_PROBE_PAD. r2 = the iterations.
wram_fetch_code:
1:  mov r3, r3
    mov r3, r3
    mov r3, r3
    mov r3, r3
    subs r2, r2, #1
    bne 1b
    bx lr
wram_fetch_code_end:

@ -> r0 = the Timer0 ticks of WAIT_FETCHES loops of the copy of wram_fetch_code in WRAM_PROBE_PAD.
@ Uses r1 to r3 and r12.
wait_wram_fetch_loop:
    push {r4, lr}
    ldr r12, =TIMER0_BASE
    ldr r2, =WAIT_FETCHES
    ldr r1, =WRAM_PROBE_PAD
    ldr r4, [r12, #4]
    adr lr, 1f
    bx r1
1:  ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, pc}

@ Probe 3F. The fetch loop in WRAM, with F_WAIT2 = 0 (row 2) and 0x20 (row 3). Then F_WAIT2 is 0.
@ The copy replaces the WRAM target of probes A to D, which probe_run writes again for each probe.
probe_wait2_wram_fetch:
    ldr r0, =WRAM_PROBE_PAD
    ldr r1, =wram_fetch_code
    mov r2, #(wram_fetch_code_end - wram_fetch_code) / 4
    bl memcpy_words
    ldr r4, =FLASH_CTRL_BASE + 0x10
    bl wait_timer_start
    bl wait_wram_fetch_loop
    mov r7, r0
    mov r0, #0x20
    str r0, [r4]
    bl wait_wram_fetch_loop
    mov r8, r0
    mov r0, #0
    str r0, [r4]
    bl wait_timer_stop
    mov r1, r7
    mov r2, r8
    mov r3, #0
    mov r0, #1
    b probe_finish
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Probes 40 to 48: the effect of bits 1, 3, 4, and 6 of F_WAIT2, with code in WRAM. Each probe
@ copies a routine to WRAM_CPU_BUF with wram_copy, and it calls the copy. The copy keeps its code
@ and its loops out of flash.

@ r1 = the start of a routine, r2 = its end. Copies the routine to WRAM_CPU_BUF. Uses r0 to r3.
wram_copy:
    ldr r0, =WRAM_CPU_BUF
    sub r2, r2, r1
    mov r2, r2, lsr #2
    b memcpy_words

@ Calls the copy in WRAM_CPU_BUF with r12 = TIMER0_BASE. The copy returns the Timer0 ticks in r0
@ -> r0 = the low 16 bits of those ticks. Keeps r4 to r11.
wram_call_timed:
    push {r4, lr}
    ldr r12, =TIMER0_BASE
    ldr r3, =WRAM_CPU_BUF
    adr lr, 1f
    bx r3
1:  mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, pc}

@ Calls the copy in WRAM_CPU_BUF, and returns its r0. Keeps r4 to r11.
wram_call:
    push {r4, lr}
    ldr r3, =WRAM_CPU_BUF
    adr lr, 1f
    bx r3
1:  pop {r4, pc}

@ For a copy in WRAM. r0 = an address, r2 = the iterations, r12 = TIMER0_BASE -> r0 = the Timer0
@ ticks of r2 reads of that address. Uses r1 to r4.
wram_read_code:
    ldr r4, [r12, #4]
1:  ldr r3, [r0]
    subs r2, r2, #1
    bne 1b
    ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    bx lr
wram_read_code_end:

@ For a copy in WRAM. r0 = the address of F_WAIT2, r1 = a value, r2 = the iterations, r12 =
@ TIMER0_BASE. Writes the value, runs r2 loops of four MOVs, and writes 0 -> r0 = the Timer0 ticks
@ from before the write of the value to after the write of 0. Uses r1 to r4.
wram_wait2_code:
    ldr r4, [r12, #4]
    str r1, [r0]
1:  mov r3, r3
    mov r3, r3
    mov r3, r3
    mov r3, r3
    subs r2, r2, #1
    bne 1b
    mov r3, #0
    str r3, [r0]
    ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    bx lr
wram_wait2_code_end:

@ For a copy in WRAM. r0 = the address of F_WAIT2, r1 = a value, r6 = an address. Writes the value,
@ waits 16 loops, reads the address, and writes 0 -> r0 = the word that it read. Uses r1 and r3.
wram_wait2_read_code:
    str r1, [r0]
    mov r3, #16
1:  subs r3, r3, #1
    bne 1b
    ldr r1, [r6]
    mov r3, #0
    str r3, [r0]
    mov r0, r1
    bx lr
wram_wait2_read_code_end:

@ r2 = the iterations -> r0 = the Timer0 ticks of r2 reads of WRAM_CPU_DATA, from code in FLASH1.
@ Uses r1 to r3 and r12.
wait_read_n:
    push {r4, lr}
    ldr r0, =WRAM_CPU_DATA
    ldr r12, =TIMER0_BASE
    ldr r4, [r12, #4]
1:  ldr r3, [r0]
    subs r2, r2, #1
    bne 1b
    ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, pc}

@ r2 = the iterations -> r0 = the Timer0 ticks of r2 loops of four MOVs in FLASH1. Uses r1 to r3
@ and r12.
wait_fetch_n:
    push {r4, lr}
    ldr r12, =TIMER0_BASE
    ldr r4, [r12, #4]
1:  mov r3, r3
    mov r3, r3
    mov r3, r3
    mov r3, r3
    subs r2, r2, #1
    bne 1b
    ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, pc}
    .ltorg

@ Probes 40 and 41. With r5 in F_WAIT2: the WRAM read loop from FLASH1 code (row 2), the fetch loop
@ in FLASH1 (row 3), and the fetch loop in WRAM (row 4), with WAIT_SHORT iterations each. Then
@ F_WAIT2 is 0. The loops are short, thus the watchdog does not end them with bit 4.
probe_wait2_10_short:
    mov r5, #0x10
    b probe_wait2_short
probe_wait2_00_short:
    mov r5, #0
probe_wait2_short:
    ldr r1, =wram_fetch_code
    ldr r2, =wram_fetch_code_end
    bl wram_copy
    ldr r4, =FLASH_CTRL_BASE + 0x10
    bl wait_timer_start
    str r5, [r4]
    ldr r2, =WAIT_SHORT
    bl wait_read_n
    mov r7, r0
    ldr r2, =WAIT_SHORT
    bl wait_fetch_n
    mov r8, r0
    ldr r12, =TIMER0_BASE               @ the loop of wram_fetch_code, in WRAM
    ldr r2, =WAIT_SHORT
    ldr r3, =WRAM_CPU_BUF
    ldr r9, [r12, #4]
    adr lr, 1f
    bx r3
1:  ldr r1, [r12, #4]
    sub r9, r9, r1                      @ Timer0 counts down
    mov r9, r9, lsl #16
    mov r9, r9, lsr #16
    mov r0, #0
    str r0, [r4]
    bl wait_timer_stop
    mov r1, r7
    mov r2, r8
    mov r3, r9
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 42. Reads of FLASH1 from WRAM code, with F_WAIT2 = 0 (row 2) and 0x10 (row 3), and reads
@ of WRAM from WRAM code, with 0x10 (row 4). Then F_WAIT2 is 0.
probe_wait2_flash_data:
    ldr r1, =wram_read_code
    ldr r2, =wram_read_code_end
    bl wram_copy
    ldr r4, =FLASH_CTRL_BASE + 0x10
    bl wait_timer_start
    ldr r0, =probe_flash_data
    ldr r2, =WAIT_SHORT
    bl wram_call_timed
    mov r7, r0
    mov r0, #0x10
    str r0, [r4]
    ldr r0, =probe_flash_data
    ldr r2, =WAIT_SHORT
    bl wram_call_timed
    mov r8, r0
    ldr r0, =WRAM_CPU_DATA
    ldr r2, =WAIT_SHORT
    bl wram_call_timed
    mov r9, r0
    mov r0, #0
    str r0, [r4]
    bl wait_timer_stop
    mov r1, r7
    mov r2, r8
    mov r3, r9
    mov r0, #1
    b probe_finish
    .ltorg

@ Probes 43 to 45. WRAM code writes r5 to F_WAIT2, runs WAIT_SHORT loops, and writes 0 (row 2: the
@ ticks). The same with 0 (row 3). If the device stops, the bit stops the CPU, also with no code
@ in flash.
probe_wram_wait2_02:
    mov r5, #0x02
    b probe_wram_wait2
probe_wram_wait2_08:
    mov r5, #0x08
    b probe_wram_wait2
probe_wram_wait2_40:
    mov r5, #0x40
probe_wram_wait2:
    ldr r1, =wram_wait2_code
    ldr r2, =wram_wait2_code_end
    bl wram_copy
    bl wait_timer_start
    ldr r0, =FLASH_CTRL_BASE + 0x10
    mov r1, r5
    ldr r2, =WAIT_SHORT
    bl wram_call_timed
    mov r7, r0
    ldr r0, =FLASH_CTRL_BASE + 0x10
    mov r1, #0
    ldr r2, =WAIT_SHORT
    bl wram_call_timed
    mov r8, r0
    bl wait_timer_stop
    mov r1, r7
    mov r2, r8
    mov r3, #0
    mov r0, #1
    b probe_finish
    .ltorg

@ Probes 46 to 48. WRAM code writes r5 to F_WAIT2, reads the first word of probe_flash_data in
@ FLASH1, and writes 0 (row 2: the word). The same with 0 (row 3). If the device stops, a read of
@ flash with the bit stops it.
probe_wram_read_02:
    mov r5, #0x02
    b probe_wram_read
probe_wram_read_08:
    mov r5, #0x08
    b probe_wram_read
probe_wram_read_40:
    mov r5, #0x40
probe_wram_read:
    ldr r1, =wram_wait2_read_code
    ldr r2, =wram_wait2_read_code_end
    bl wram_copy
    ldr r0, =FLASH_CTRL_BASE + 0x10
    mov r1, r5
    ldr r6, =probe_flash_data
    bl wram_call
    mov r7, r0
    ldr r0, =FLASH_CTRL_BASE + 0x10
    mov r1, #0
    ldr r6, =probe_flash_data
    bl wram_call
    mov r8, r0
    mov r1, r7
    mov r2, r8
    mov r3, #0
    mov r0, #1
    b probe_finish
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Probes 49 to 52: three reads of flash with one bit of F_WAIT2 set, from WRAM code.

@ Six words with known bits, in FLASH1. Probes 49 to 4E read them.
    .align 2
flash_patterns:
    .word 0x00000000, 0xFFFFFFFF, 0x55AA55AA
    .word 0xAA55AA55, 0x01234567, 0x89ABCDEF

@ For a copy in WRAM. r0 = the address of F_WAIT2, r1 = a value, r6 = an address. Writes the value,
@ waits 16 loops, reads the three words at r6, and writes 0 -> r1 to r3 = the three words. Uses r4.
wram_wait2_read3_code:
    str r1, [r0]
    mov r3, #16
1:  subs r3, r3, #1
    bne 1b
    ldr r1, [r6]
    ldr r2, [r6, #4]
    ldr r3, [r6, #8]
    mov r4, #0
    str r4, [r0]
    bx lr
wram_wait2_read3_code_end:

probe_read3_49:
    mov r5, #0x02
    ldr r6, =flash_patterns
    b probe_wram_read3
probe_read3_4a:
    mov r5, #0x02
    ldr r6, =flash_patterns + 12
    b probe_wram_read3
probe_read3_4b:
    mov r5, #0x08
    ldr r6, =flash_patterns
    b probe_wram_read3
probe_read3_4c:
    mov r5, #0x08
    ldr r6, =flash_patterns + 12
    b probe_wram_read3
probe_read3_4d:
    mov r5, #0x40
    ldr r6, =flash_patterns
    b probe_wram_read3
probe_read3_4e:
    mov r5, #0x40
    ldr r6, =flash_patterns + 12
    b probe_wram_read3
probe_read3_4f:
    mov r5, #0x40
    ldr r6, =FLASH1_BASE
    b probe_wram_read3
probe_read3_50:
    mov r5, #0x08
    ldr r6, =FLASH1_BASE
    b probe_wram_read3
probe_read3_51:
    mov r5, #0x40
    ldr r6, =FLASH2_BASE
    b probe_wram_read3
probe_read3_52:
    mov r5, #0x08
    ldr r6, =FLASH2_BASE
@ r5 = the value of F_WAIT2, r6 = the address of the three words.
probe_wram_read3:
    ldr r1, =wram_wait2_read3_code
    ldr r2, =wram_wait2_read3_code_end
    bl wram_copy
    ldr r0, =FLASH_CTRL_BASE + 0x10
    mov r1, r5
    bl wram_call_read3
    mov r0, #1
    b probe_finish

@ Calls the copy in WRAM_CPU_BUF, and returns its r1 to r3. Keeps r4 to r11.
wram_call_read3:
    push {r4, lr}
    ldr r12, =WRAM_CPU_BUF
    adr lr, 1f
    bx r12
1:  pop {r4, pc}
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Mode 16 of screen 13 (10). A stop with only ACTION unmasked. The RTC stays masked, thus it cannot
@ wake the CPU, but its rising edges occur during the stop. A press of ACTION ends the stop. The
@ IRQ callback acknowledges only the buttons, thus an RTC request stays in the hold register:
@   Row 1: the RTC seconds (BCD) before the store (bits 8 to 15) and after the wake (bits 0 to 7).
@   Row 2: the hold register (bits 16 to 31) and the status register (bits 0 to 15), in the first
@          reads by the mode after the wake. The CPU executes only the callback while ACTION stays
@          down, thus these reads occur after the release.
@   Row 3: the hold register and the status register at the first call after the store, which
@          occurs at the wake. FFFFFFFF if no call occurred.
@   Row 4: bits 0 to 7 of the CPSR after the wake (bits 16 to 23), and the number of calls after
@          the store (bits 0 to 15).
@ 0200 in the hold half of row 3 shows that an RTC edge during the stop set the request.
stop_test_rtc_latch:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r9, =WRAM_STOP_M13
    mov r0, #0
    str r0, [r9]
    str r0, [r9, #4]
    str r0, [r9, #12]
    mvn r0, #0
    str r0, [r9, #8]
    ldr r0, =WRAM_STOP_M13_PHASE
    mov r1, #0
    str r1, [r0]

    ldr r0, =rtc_latch_handler
    adr lr, 1f
    ldr r1, =register_irq_handler
    bx r1
1:  ldr r4, =INTC_BASE
    mvn r0, #0
    str r0, [r4, #0xC]                  @ mask each source
    str r0, [r4, #0x10]                 @ and acknowledge it
    mov r0, #1                          @ unmask only ACTION
    str r0, [r4, #8]
    bl stop_bar

    mov r0, #0                          @ wait for a rising edge of the RTC line
    bl rtc_wait_level
    mov r0, #INT_RTC_BIT
    bl rtc_wait_level
    mov r0, #INT_RTC_BIT                @ acknowledge the request of that edge
    str r0, [r4, #0x10]
    ldr r0, =RTC_TIME_ADDR
    ldr r5, [r0]
    and r5, r5, #0xFF                   @ the seconds before the store
    ldr r2, =WRAM_STOP_M13_PHASE
    mov r3, #1
    ldr r0, =CLK_CONTROL_ADDR
    mov r1, #1
    str r3, [r2]                        @ phase 1
    str r1, [r0]                        @ the store under test
    mov r0, r0                          @ the stop occurs after these two MOVs
    mov r0, r0
    ldr r7, [r4]                        @ the hold register
    ldr r8, [r4, #4]                    @ the status register
    mrs r10, cpsr
    ldr r0, =RTC_TIME_ADDR
    ldr r6, [r0]
    and r6, r6, #0xFF                   @ the seconds after the wake
    mvn r0, #0
    str r0, [r4, #0xC]                  @ mask and acknowledge each source
    str r0, [r4, #0x10]
    orr r5, r6, r5, lsl #8
    str r5, [r9]                        @ row 1
    mov r7, r7, lsl #16
    mov r8, r8, lsl #16
    orr r7, r7, r8, lsr #16
    str r7, [r9, #4]                    @ row 2
    and r10, r10, #0xFF
    ldr r0, [r9, #12]
    orr r0, r0, r10, lsl #16
    str r0, [r9, #12]                   @ row 4
    mov r0, #0                          @ remove the handler
    adr lr, 2f
    ldr r1, =register_irq_handler
    bx r1
2:  pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ The IRQ callback of mode 16. It acknowledges only the buttons. After the store, it counts each
@ call, and it records the hold register and the status register at the first call (row 3).
rtc_latch_handler:
    push {r0, r1, r2, r3, lr}
    ldr r0, =INTC_BASE
    ldr r1, [r0]                        @ the hold register
    ldr r2, [r0, #4]                    @ the status register
    and r3, r1, #0x1F
    str r3, [r0, #0x10]                 @ acknowledge only the buttons
    ldr r0, =WRAM_STOP_M13_PHASE
    ldr r0, [r0]
    cmp r0, #0
    beq 9f
    ldr r0, =WRAM_STOP_M13
    ldr r3, [r0, #12]
    add r3, r3, #1
    str r3, [r0, #12]                   @ row 4
    cmp r3, #1
    bne 9f
    mov r1, r1, lsl #16
    mov r2, r2, lsl #16
    orr r1, r1, r2, lsr #16
    str r1, [r0, #8]                    @ row 3
9:  pop {r0, r1, r2, r3, pc}
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Mode 17 of screen 13 (11). The rearm of mode 14, but the handler goes in the FIQ slot of the
@ vector table (KERNEL_FIQ_SLOT), in place of the FIQ vector handler of the kernel. Thus the CPU
@ goes from the FIQ vector directly to the handler. The handler reads the Timer2 count at its
@ entry and before the disable, the same as rearm_count_handler:
@   Row 1: the count at the entry, with the handler in FLASH1.
@   Row 2: the count before the disable, with the handler in FLASH1.
@   Row 3: the count at the entry, with a copy of the handler in WRAM.
@   Row 4: the count before the disable, with the copy in WRAM.
@ The period minus each count is the Timer2 ticks from the expiry to that read.
stop_test_fiq_direct:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r9, =WRAM_STOP_M13
    mov r0, #0
    str r0, [r9]
    str r0, [r9, #4]
    str r0, [r9, #8]
    str r0, [r9, #12]
    ldr r0, =TIMER0_BASE                @ keep Timer0, then run it at /32
    ldr r10, [r0]
    ldr r11, [r0, #8]
    mov r1, #0
    str r1, [r0, #8]
    ldr r1, =0xFFFF
    str r1, [r0]
    mov r1, #TIMER0_CTRL_DIV32
    str r1, [r0, #8]

    ldr r0, =fiq_direct_code            @ the handler in FLASH1
    bl rearm_measure_direct
    ldr r0, =WRAM_FIQ_COUNTS
    ldr r1, [r0]
    str r1, [r9]                        @ row 1
    ldr r1, [r0, #4]
    str r1, [r9, #4]                    @ row 2
    ldr r1, =fiq_direct_code            @ the copy in WRAM
    ldr r2, =fiq_direct_code_end
    bl wram_copy
    ldr r0, =WRAM_CPU_BUF
    bl rearm_measure_direct
    ldr r0, =WRAM_FIQ_COUNTS
    ldr r1, [r0]
    str r1, [r9, #8]                    @ row 3
    ldr r1, [r0, #4]
    str r1, [r9, #12]                   @ row 4

    ldr r0, =TIMER0_BASE                @ write Timer0 back
    mov r1, #0
    str r1, [r0, #8]
    str r10, [r0]
    str r11, [r0, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ r0 = an FIQ handler -> r0 = the Timer0 ticks of EXP8_INTERRUPTS periods of Timer2. The same method
@ as rearm_measure, but the handler goes in KERNEL_FIQ_SLOT, and the kernel FIQ handler goes back
@ in the slot after the measurement. Keeps r9 to r11.
rearm_measure_direct:
    push {r4, r5, r6, r7, r8, r9, lr}
    mov r8, r0
    ldr r0, =WRAM_REARM2_COUNTER
    mov r1, #0
    str r1, [r0]
    ldr r4, =TIMER2_BASE                @ keep Timer2
    ldr r5, [r4]
    ldr r7, [r4, #8]
    mov r0, #KERNEL_FIQ_SLOT
    ldr r9, [r0]                        @ keep the FIQ handler of the kernel
    str r8, [r0]

    mov r0, #0                          @ arm Timer2
    str r0, [r4, #8]
    ldr r0, =EXP8_TIMER_PERIOD
    str r0, [r4]
    mov r0, #EXP8_TIMER_CTRL
    str r0, [r4, #8]
    ldr r0, =INTC_ENABLE                @ unmask only Timer2
    ldr r1, =INT_TIMER2_BIT
    str r1, [r0]

    ldr r8, =WRAM_REARM2_COUNTER
2:  ldr r0, [r8]                        @ start at an interrupt
    cmp r0, #0
    beq 2b
    mov r0, #0
    str r0, [r8]
    ldr r2, =TIMER0_COUNT
    ldr r3, [r2]
3:  ldr r0, [r8]
    cmp r0, #EXP8_INTERRUPTS
    blo 3b
    ldr r0, [r2]
    sub r6, r3, r0                      @ Timer0 counts down
    mov r6, r6, lsl #16
    mov r6, r6, lsr #16

    ldr r0, =INTC_MASK                  @ mask and acknowledge each source
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]
    mov r0, #KERNEL_FIQ_SLOT            @ the FIQ handler of the kernel again
    str r9, [r0]
    mov r0, #0                          @ write Timer2 back
    str r0, [r4, #8]
    str r5, [r4]
    str r7, [r4, #8]
    mov r0, r6
    pop {r4, r5, r6, r7, r8, r9, lr}
    bx lr
    .ltorg

@ The FIQ handler of mode 17, for the vector slot. The CPU is in FIQ mode, thus the handler uses
@ only the banked r8 to r12, and it returns with SUBS PC,LR,#4. It reads the Timer2 count at the
@ entry and before the disable, acknowledges each source, rearms Timer2 with a disable and an
@ enable, and counts the call. Its literals follow it, thus a copy in WRAM operates the same.
fiq_direct_code:
    ldr r8, 1f
    ldr r9, [r8, #4]                    @ the count at the entry
    ldr r10, 2f
    ldr r11, [r10]
    str r11, [r10, #0x10]               @ acknowledge each pending source
    ldr r11, [r8, #4]                   @ the count before the disable
    mov r12, #0
    str r12, [r8, #8]                   @ disable
    ldr r12, 3f
    str r12, [r8]                       @ the period
    mov r12, #EXP8_TIMER_CTRL
    str r12, [r8, #8]                   @ enable
    ldr r12, 4f
    str r9, [r12]
    str r11, [r12, #4]
    ldr r12, 5f
    ldr r8, [r12]
    add r8, r8, #1
    str r8, [r12]
    subs pc, lr, #4
1:  .word TIMER2_BASE
2:  .word INTC_BASE
3:  .word EXP8_TIMER_PERIOD
4:  .word WRAM_FIQ_COUNTS
5:  .word WRAM_REARM2_COUNTER
fiq_direct_code_end:

@ ---------------------------------------------------------------------------------------------
@ Probes 53 to 57: a scan of one block of the app with bit 6 or bit 3 of F_WAIT2 set. The scan code
@ runs from WRAM_SCAN_CODE, and it writes its results to WRAM_SCAN: the number of results, then
@ the first SCAN_ENTRIES results. Each result is the offset in the block (bits 16 to 31) and a
@ halfword (bits 0 to 15). The probe masks each interrupt source during the scan, thus the watchdog
@ does not end it. Probe 57 shows the results.

@ For a copy in WRAM. r0 = the address of F_WAIT2, r1 = a value, r5 = WRAM_SCAN, r6 = the start,
@ r7 = the number of words. Keeps each halfword that is not FFFF. Uses r2 to r4 and r8 to r11.
wram_scan6_code:
    str r1, [r0]
    mov r8, #0                          @ the number of results
    mov r9, #0                          @ the offset
    add r11, r5, #4
    ldr r10, 9f
1:  ldr r2, [r6, r9]
    mov r3, r2, lsl #16
    mov r3, r3, lsr #16                 @ the halfword at the offset
    cmp r3, r10
    beq 2f
    orr r4, r3, r9, lsl #16
    cmp r8, #SCAN_ENTRIES
    strlo r4, [r11, r8, lsl #2]
    add r8, r8, #1
2:  mov r3, r2, lsr #16                 @ the halfword at the offset + 2
    cmp r3, r10
    beq 3f
    add r4, r9, #2
    orr r4, r3, r4, lsl #16
    cmp r8, #SCAN_ENTRIES
    strlo r4, [r11, r8, lsl #2]
    add r8, r8, #1
3:  add r9, r9, #4
    subs r7, r7, #1
    bne 1b
    mov r3, #0
    str r3, [r0]
    str r8, [r5]
    bx lr
9:  .word 0xFFFF
wram_scan6_code_end:

@ For a copy in WRAM. The same inputs as wram_scan6_code. Keeps the halfword AND 0x00A0 (bits 7 and
@ 5 of the low byte) at each offset where it is different from the halfword before.
wram_scan3_code:
    str r1, [r0]
    mov r8, #0
    mov r9, #0
    add r11, r5, #4
    mvn r10, #0                         @ the value before: none
1:  ldr r2, [r6, r9]
    and r3, r2, #0xA0                   @ the halfword at the offset
    cmp r3, r10
    beq 2f
    mov r10, r3
    orr r4, r3, r9, lsl #16
    cmp r8, #SCAN_ENTRIES
    strlo r4, [r11, r8, lsl #2]
    add r8, r8, #1
2:  mov r3, r2, lsr #16                 @ the halfword at the offset + 2
    and r3, r3, #0xA0
    cmp r3, r10
    beq 3f
    mov r10, r3
    add r4, r9, #2
    orr r4, r3, r4, lsl #16
    cmp r8, #SCAN_ENTRIES
    strlo r4, [r11, r8, lsl #2]
    add r8, r8, #1
3:  add r9, r9, #4
    subs r7, r7, #1
    bne 1b
    mov r3, #0
    str r3, [r0]
    str r8, [r5]
    bx lr
wram_scan3_code_end:

probe_scan_53:
    mov r1, #0x40
    ldr r6, =FLASH1_BASE
    ldr r2, =wram_scan6_code
    ldr r3, =wram_scan6_code_end
    b probe_scan
probe_scan_54:
    mov r1, #0x40
    ldr r6, =FLASH1_BASE + 0x2000
    ldr r2, =wram_scan6_code
    ldr r3, =wram_scan6_code_end
    b probe_scan
probe_scan_55:
    mov r1, #0x08
    ldr r6, =FLASH1_BASE
    ldr r2, =wram_scan3_code
    ldr r3, =wram_scan3_code_end
    b probe_scan
probe_scan_56:
    mov r1, #0x08
    ldr r6, =FLASH1_BASE + 0x2000
    ldr r2, =wram_scan3_code
    ldr r3, =wram_scan3_code_end
@ r1 = the value of F_WAIT2, r6 = the start of the block, r2 and r3 = the start and the end of the
@ scan code. Rows 2 to 4: the number of results, and the first two results.
probe_scan:
    mov r12, r1
    mov r4, r6
    ldr r0, =WRAM_SCAN_CODE
    mov r1, r2
    sub r2, r3, r2
    mov r2, r2, lsr #2
    bl memcpy_words
    ldr r0, =WRAM_SCAN_PAGE             @ probe 57 starts at the first page
    mov r1, #0
    str r1, [r0]
    ldr r0, =INTC_MASK                  @ no interrupt during the scan
    mvn r1, #0
    str r1, [r0]
    ldr r0, =FLASH_CTRL_BASE + 0x10
    mov r1, r12
    ldr r5, =WRAM_SCAN
    mov r6, r4
    ldr r7, =FLASH_BLOCK_WORDS
    ldr r3, =WRAM_SCAN_CODE
    adr lr, 1f
    bx r3
1:  ldr r5, =WRAM_SCAN
    ldr r1, [r5]
    ldr r2, [r5, #4]
    ldr r3, [r5, #8]
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 57. Each press of DOWN shows the next page of the results of the last scan. Page 0: the
@ number of results, and results 0 and 1. Page n: results 3n - 1 to 3n + 1. EEEEEEEE after the last
@ result.
probe_scan_show:
    ldr r4, =WRAM_SCAN_PAGE
    ldr r5, [r4]
    add r0, r5, #1
    str r0, [r4]
    ldr r6, =WRAM_SCAN
    ldr r7, [r6]                        @ the number of results
    cmp r7, #SCAN_ENTRIES
    movhi r7, #SCAN_ENTRIES             @ the number that WRAM_SCAN holds
    add r8, r5, r5, lsl #1
    sub r8, r8, #1                      @ the index of row 2
    bl scan_entry
    mov r9, r0
    cmp r5, #0
    ldreq r9, [r6]                      @ page 0: the number of results
    add r8, r8, #1
    bl scan_entry
    mov r10, r0
    add r8, r8, #1
    bl scan_entry
    mov r3, r0
    mov r1, r9
    mov r2, r10
    mov r0, #1
    b probe_finish

@ r6 = WRAM_SCAN, r7 = the number of results that it holds, r8 = an index -> r0 = that result, or
@ EEEEEEEE.
scan_entry:
    cmp r8, r7                          @ an index of -1 is also out of range
    addlo r0, r6, #4
    ldrlo r0, [r0, r8, lsl #2]
    ldrhs r0, =0xEEEEEEEE
    bx lr
    .ltorg

@ Probes 58 to 5A. The reads of probe 50 from WRAM code, then a write of 0 to F_WAIT2, then a wait of
@ r7 loops in WRAM before the return to flash. Each interrupt source is masked.
wram_read3_wait_code:
    str r1, [r0]
    mov r3, #16
1:  subs r3, r3, #1
    bne 1b
    ldr r1, [r6]
    ldr r2, [r6, #4]
    ldr r3, [r6, #8]
    mov r4, #0
    str r4, [r0]
    cmp r7, #0
    beq 3f
2:  subs r7, r7, #1
    bne 2b
3:  bx lr
wram_read3_wait_code_end:

probe_read3_wait_58:
    mov r7, #0
    b probe_read3_wait
probe_read3_wait_59:
    mov r7, #0x400
    b probe_read3_wait
probe_read3_wait_5a:
    mov r7, #0x40000
probe_read3_wait:
    ldr r1, =wram_read3_wait_code
    ldr r2, =wram_read3_wait_code_end
    bl wram_copy
    ldr r0, =INTC_MASK
    mvn r1, #0
    str r1, [r0]
    ldr r0, =FLASH_CTRL_BASE + 0x10
    mov r1, #0x08
    ldr r6, =FLASH1_BASE
    bl wram_call_read3
    mov r0, #1
    b probe_finish
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Mode 18 of screen 13 (12). The measurement of mode 17, with the copy of the handler in WRAM. A B at
@ 0x1C reaches only 32MB, thus it cannot reach FLASH1, and both measurements use the copy:
@   Rows 1 and 2: the FIQ vector at 0x1C is a B to the handler, in place of its LDR PC from
@          KERNEL_FIQ_SLOT. Thus the CPU goes from the FIQ entry to the handler with no load. The mode
@          writes the old word back after the measurement.
@   Rows 3 and 4: the handler in KERNEL_FIQ_SLOT, the same as rows 3 and 4 of mode 17.
stop_test_fiq_branch:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r9, =WRAM_STOP_M13
    mov r0, #0
    str r0, [r9]
    str r0, [r9, #4]
    str r0, [r9, #8]
    str r0, [r9, #12]
    ldr r0, =TIMER0_BASE                @ keep Timer0, then run it at /32
    ldr r10, [r0]
    ldr r11, [r0, #8]
    mov r1, #0
    str r1, [r0, #8]
    ldr r1, =0xFFFF
    str r1, [r0]
    mov r1, #TIMER0_CTRL_DIV32
    str r1, [r0, #8]
    ldr r1, =fiq_direct_code
    ldr r2, =fiq_direct_code_end
    bl wram_copy

    ldr r0, =WRAM_CPU_BUF               @ a B at the vector
    bl rearm_measure_branch
    ldr r0, =WRAM_FIQ_COUNTS
    ldr r1, [r0]
    str r1, [r9]                        @ row 1
    ldr r1, [r0, #4]
    str r1, [r9, #4]                    @ row 2
    ldr r0, =WRAM_CPU_BUF               @ the LDR PC of the vector
    bl rearm_measure_direct
    ldr r0, =WRAM_FIQ_COUNTS
    ldr r1, [r0]
    str r1, [r9, #8]                    @ row 3
    ldr r1, [r0, #4]
    str r1, [r9, #12]                   @ row 4

    ldr r0, =TIMER0_BASE                @ write Timer0 back
    mov r1, #0
    str r1, [r0, #8]
    str r10, [r0]
    str r11, [r0, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ Mode 19 of screen 13 (13). The same as mode 17, with Timer1 and its IRQ in place of Timer2 and its
@ FIQ, and a handler in KERNEL_IRQ_SLOT. The handler saves r8 to r12 on the IRQ stack before it reads
@ the count. Rows 1 to 4 have the form of mode 17, with the count of Timer1.
stop_test_irq_direct:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r4, =rearm_measure_irq

@ r4 = the measurement routine: r0 = a handler -> WRAM_FIQ_COUNTS. Gives rows 1 to 4 for the handler
@ in FLASH1 and for its copy in WRAM.
stop_test_vector:
    ldr r9, =WRAM_STOP_M13
    mov r0, #0
    str r0, [r9]
    str r0, [r9, #4]
    str r0, [r9, #8]
    str r0, [r9, #12]
    ldr r0, =TIMER0_BASE                @ keep Timer0, then run it at /32
    ldr r10, [r0]
    ldr r11, [r0, #8]
    mov r1, #0
    str r1, [r0, #8]
    ldr r1, =0xFFFF
    str r1, [r0]
    mov r1, #TIMER0_CTRL_DIV32
    str r1, [r0, #8]

    ldr r5, =rearm_measure_irq
    cmp r4, r5
    ldreq r6, =irq_direct_code
    ldreq r7, =irq_direct_code_end
    ldrne r6, =fiq_direct_code
    ldrne r7, =fiq_direct_code_end
    mov r0, r6                          @ the handler in FLASH1
    adr lr, 1f
    bx r4
1:  ldr r0, =WRAM_FIQ_COUNTS
    ldr r1, [r0]
    str r1, [r9]                        @ row 1
    ldr r1, [r0, #4]
    str r1, [r9, #4]                    @ row 2
    mov r1, r6                          @ the copy in WRAM
    mov r2, r7
    bl wram_copy
    ldr r0, =WRAM_CPU_BUF
    adr lr, 2f
    bx r4
2:  ldr r0, =WRAM_FIQ_COUNTS
    ldr r1, [r0]
    str r1, [r9, #8]                    @ row 3
    ldr r1, [r0, #4]
    str r1, [r9, #12]                   @ row 4

    ldr r0, =TIMER0_BASE                @ write Timer0 back
    mov r1, #0
    str r1, [r0, #8]
    str r10, [r0]
    str r11, [r0, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ r0 = an FIQ handler -> r0 = the Timer0 ticks of EXP8_INTERRUPTS periods of Timer2. The same as
@ rearm_measure_direct, but the word at the FIQ vector (0x1C) is a B to the handler during the
@ measurement. Keeps r9 to r11.
rearm_measure_branch:
    push {r4, r5, r6, r7, r8, r9, r10, lr}
    sub r1, r0, #0x1C + 8               @ the B at 0x1C
    mov r1, r1, lsr #2
    bic r1, r1, #0xFF000000
    orr r1, r1, #0xEA000000
    mov r2, #0x1C
    ldr r10, [r2]                       @ keep the LDR PC of the vector
    str r1, [r2]
    mov r6, #0x1C
    mov r8, #0                          @ a timer of Timer2
    b rearm_measure_common

@ r0 = an IRQ handler -> r0 = the Timer0 ticks of EXP8_INTERRUPTS periods of Timer1, with the
@ handler in KERNEL_IRQ_SLOT. Keeps r9 to r11.
rearm_measure_irq:
    push {r4, r5, r6, r7, r8, r9, r10, lr}
    mov r6, #KERNEL_IRQ_SLOT
    ldr r10, [r6]                       @ keep the IRQ handler of the kernel
    str r0, [r6]
    mov r8, #1                          @ a timer of Timer1

@ r6 = the address of the word to write back, r10 = its old value, r8 = 0 for Timer2 and FIQ, 1 for
@ Timer1 and IRQ. Arms the timer, measures, and writes the word back.
rearm_measure_common:
    ldr r0, =WRAM_REARM2_COUNTER
    mov r1, #0
    str r1, [r0]
    cmp r8, #0
    ldreq r4, =TIMER2_BASE
    ldrne r4, =TIMER1_BASE
    ldr r5, [r4]                        @ keep the timer
    ldr r7, [r4, #8]
    mov r0, #0                          @ arm the timer
    str r0, [r4, #8]
    ldr r0, =EXP8_TIMER_PERIOD
    str r0, [r4]
    mov r0, #EXP8_TIMER_CTRL
    str r0, [r4, #8]
    ldr r0, =INTC_ENABLE                @ unmask only that timer
    cmp r8, #0
    ldreq r1, =INT_TIMER2_BIT
    ldrne r1, =INT_TIMER1_BIT
    str r1, [r0]

    ldr r8, =WRAM_REARM2_COUNTER
2:  ldr r0, [r8]                        @ start at an interrupt
    cmp r0, #0
    beq 2b
    mov r0, #0
    str r0, [r8]
    ldr r2, =TIMER0_COUNT
    ldr r3, [r2]
3:  ldr r0, [r8]
    cmp r0, #EXP8_INTERRUPTS
    blo 3b
    ldr r0, [r2]
    sub r9, r3, r0                      @ Timer0 counts down
    mov r9, r9, lsl #16
    mov r9, r9, lsr #16

    ldr r0, =INTC_MASK                  @ mask and acknowledge each source
    mvn r1, #0
    str r1, [r0]
    ldr r0, =INTC_BASE
    str r1, [r0, #0x10]
    str r10, [r6]                       @ the old word again
    mov r0, #0                          @ write the timer back
    str r0, [r4, #8]
    str r5, [r4]
    str r7, [r4, #8]
    mov r0, r9
    pop {r4, r5, r6, r7, r8, r9, r10, lr}
    bx lr
    .ltorg

@ The IRQ handler of mode 19, for KERNEL_IRQ_SLOT. The CPU is in IRQ mode. The handler saves r8 to
@ r12 on the IRQ stack, then does the steps of fiq_direct_code with Timer1, and returns with SUBS
@ PC,LR,#4. Its literals follow it, thus a copy in WRAM operates the same.
irq_direct_code:
    push {r8, r9, r10, r11, r12}
    ldr r8, 1f
    ldr r9, [r8, #4]                    @ the count at the entry
    ldr r10, 2f
    ldr r11, [r10]
    str r11, [r10, #0x10]               @ acknowledge each pending source
    ldr r11, [r8, #4]                   @ the count before the disable
    mov r12, #0
    str r12, [r8, #8]                   @ disable
    ldr r12, 3f
    str r12, [r8]                       @ the period
    mov r12, #EXP8_TIMER_CTRL
    str r12, [r8, #8]                   @ enable
    ldr r12, 4f
    str r9, [r12]
    str r11, [r12, #4]
    ldr r12, 5f
    ldr r8, [r12]
    add r8, r8, #1
    str r8, [r12]
    pop {r8, r9, r10, r11, r12}
    subs pc, lr, #4
1:  .word TIMER1_BASE
2:  .word INTC_BASE
3:  .word EXP8_TIMER_PERIOD
4:  .word WRAM_FIQ_COUNTS
5:  .word WRAM_REARM2_COUNTER
irq_direct_code_end:

@ ---------------------------------------------------------------------------------------------
@ Modes 20 and 21 of screen 13 (14 and 15). The IR line at the start of receive mode. The mode masks
@ each interrupt source, reads the line, writes IRDA_MODE = 0x00 (mode 20, receive with the filter,
@ the same as the scan of the trading-card app) or 0x0C (mode 21, receive with no filter and no
@ carrier, the same as its trade), and then samples the line for IR_START_WINDOW Timer0 ticks at /32
@ (200 ms). Each sample holds STATUS bit 12 in bit 16, and IRDA_DATA bit 0 in bit 0. 1 is idle:
@   Row 1: the sample in the old mode, before the write.
@   Row 2: the first sample after the write.
@   Row 3: the ticks to the first idle IRDA_DATA (bits 16 to 31) and to the first idle STATUS bit
@          (bits 0 to 15), FFFF if none in the window.
@   Row 4: the number of changes of IRDA_DATA (bits 16 to 31) and of the STATUS bit (bits 0 to 15).
@ The mode then writes the old IRDA_MODE back.
stop_test_ir_start_00:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    mov r8, #0x00
    b stop_test_ir_start
stop_test_ir_start_0c:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    mov r8, #0x0C
stop_test_ir_start:
    ldr r9, =WRAM_STOP_M13
    ldr r0, =INTC_MASK                  @ no interrupt during the measurement
    mvn r1, #0
    str r1, [r0]
    ldr r4, =INTC_BASE
    ldr r5, =IRDA_BASE
    ldr r0, =TIMER0_BASE                @ keep Timer0, then run it at /32
    ldr r10, [r0]
    ldr r11, [r0, #8]
    mov r1, #0
    str r1, [r0, #8]
    ldr r1, =0xFFFF
    str r1, [r0]
    mov r1, #TIMER0_CTRL_DIV32
    str r1, [r0, #8]
    ldr r6, [r5]                        @ the old IRDA_MODE
    bl ir_line_sample
    str r0, [r9]                        @ row 1
    ldr r12, =TIMER0_BASE
    ldr r7, [r12, #4]                   @ the count at the write
    str r8, [r5]                        @ receive mode
    bl ir_line_sample
    str r0, [r9, #4]                    @ row 2
    mov r1, r0                          @ the sample before
    mvn r8, #0                          @ no idle sample yet
    mov r3, #0                          @ no change yet
1:  bl ir_line_sample
    ldr r2, [r12, #4]
    sub r2, r7, r2                      @ Timer0 counts down
    mov r2, r2, lsl #16
    mov r2, r2, lsr #16                 @ the ticks since the write
    eor lr, r0, r1                      @ the bits that changed
    tst lr, #0x10000
    addne r3, r3, #1                    @ a change of the STATUS bit
    tst lr, #1
    addne r3, r3, #0x10000              @ a change of IRDA_DATA
    tst r0, #0x10000
    beq 2f
    mov lr, r8, lsl #16
    mov lr, lr, lsr #16
    add lr, lr, #1
    cmp lr, #0x10000                    @ no idle STATUS bit before this sample
    moveq r8, r8, lsr #16
    moveq r8, r8, lsl #16
    orreq r8, r8, r2
2:  tst r0, #1
    beq 3f
    mov lr, r8, lsr #16
    add lr, lr, #1
    cmp lr, #0x10000                    @ no idle IRDA_DATA before this sample
    moveq r8, r8, lsl #16
    moveq r8, r8, lsr #16
    orreq r8, r8, r2, lsl #16
3:  mov r1, r0
    ldr lr, =IR_START_WINDOW
    cmp r2, lr
    blo 1b
    str r8, [r9, #8]                    @ row 3
    str r3, [r9, #12]                   @ row 4
    str r6, [r5]                        @ the old IRDA_MODE
    ldr r0, =TIMER0_BASE                @ write Timer0 back
    mov r1, #0
    str r1, [r0, #8]
    str r10, [r0]
    str r11, [r0, #8]
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr

@ r4 = INTC_BASE, r5 = IRDA_BASE -> r0 = STATUS bit 12 in bit 16, and IRDA_DATA bit 0 in bit 0. Uses
@ r2.
ir_line_sample:
    ldr r0, [r4, #4]
    and r0, r0, #0x1000
    mov r0, r0, lsl #4
    ldr r2, [r5, #4]
    and r2, r2, #1
    orr r0, r0, r2
    bx lr
    .ltorg

@ ---------------------------------------------------------------------------------------------
@ Probes 5B to 66, and mode 22 of screen 13: the timing rules and the abort rules that no earlier
@ probe confirmed.

@ r3 = the address of a loop that takes r2 iterations and returns with BX LR, + 1 for Thumb code ->
@ r0 = the Timer0 ticks of WAIT_SHORT iterations. Uses r1 to r3 and r12. Keeps r4.
loop_timed:
    push {r4, lr}
    ldr r12, =TIMER0_BASE
    ldr r2, =WAIT_SHORT
    ldr r4, [r12, #4]
    adr lr, 1f
    bx r3
1:  ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    mov r0, r0, lsl #16
    mov r0, r0, lsr #16
    pop {r4, pc}

@ r0 = a CLK_MODE, r6 = CLK_MODE_ADDR. Writes the mode, and waits for the steady bit. Uses r1.
clk_set:
    str r0, [r6]
1:  ldr r1, [r6]
    tst r1, #0x10
    beq 1b
    bx lr
    .ltorg

@ Probes 5B and 5C. At CLK_MODE 8, with F_WAIT1 = 0x10 (the value of the kernel for modes 8 to 15)
@ and F_WAIT2 = r5: WAIT_SHORT loops of four MOVs in FLASH1 (row 2) and in WRAM (row 3). Row 4 is the
@ CLK_MODE before the probe. Then the probe writes that mode and 0 to F_WAIT1 and F_WAIT2.
probe_fast_10:
    mov r5, #0x10
    b probe_fast_clock
probe_fast_00:
    mov r5, #0
probe_fast_clock:
    ldr r1, =wram_fetch_code
    ldr r2, =wram_fetch_code_end
    bl wram_copy
    ldr r4, =FLASH_CTRL_BASE
    ldr r6, =CLK_MODE_ADDR
    ldr r7, [r6]
    and r7, r7, #0xF                    @ the old CLK_MODE
    bl wait_timer_start
    mov r0, #0x10
    str r0, [r4, #0xC]                  @ F_WAIT1
    str r5, [r4, #0x10]                 @ F_WAIT2
    mov r0, #8
    bl clk_set
    ldr r2, =WAIT_SHORT
    bl wait_fetch_n
    mov r9, r0
    ldr r3, =WRAM_CPU_BUF
    bl loop_timed
    mov r5, r0
    mov r0, r7
    bl clk_set
    mov r0, #0
    str r0, [r4, #0xC]
    str r0, [r4, #0x10]
    bl wait_timer_stop
    mov r1, r9
    mov r2, r5
    mov r3, r7
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 5D. A Thumb loop in FLASH1 with F_WAIT2 = 0 (row 2) and 0x10 (row 3), and the same loop in
@ WRAM with 0x20 (row 4). Then F_WAIT2 is 0.
probe_thumb_wait:
    ldr r1, =thumb_fetch_loop
    ldr r2, =thumb_fetch_loop_end
    bl wram_copy
    ldr r5, =FLASH_CTRL_BASE + 0x10
    bl wait_timer_start
    ldr r3, =thumb_fetch_loop + 1
    bl loop_timed
    mov r6, r0
    mov r0, #0x10
    str r0, [r5]
    ldr r3, =thumb_fetch_loop + 1
    bl loop_timed
    mov r7, r0
    mov r0, #0x20
    str r0, [r5]
    ldr r3, =WRAM_CPU_BUF + 1
    bl loop_timed
    mov r9, r0
    mov r0, #0
    str r0, [r5]
    bl wait_timer_stop
    mov r1, r6
    mov r2, r7
    mov r3, r9
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 5E. The Thumb loop in WRAM with F_WAIT2 = 0 (row 2), and WAIT_SHORT reads of FLASH2 from WRAM
@ code with 0 (row 3) and 0x10 (row 4). Then F_WAIT2 is 0.
probe_flash2_wait:
    ldr r1, =thumb_fetch_loop
    ldr r2, =thumb_fetch_loop_end
    bl wram_copy
    ldr r5, =FLASH_CTRL_BASE + 0x10
    bl wait_timer_start
    ldr r3, =WRAM_CPU_BUF + 1
    bl loop_timed
    mov r6, r0
    ldr r4, =FLASH2_BASE
    b read_wait_pair

@ Probe 5F. WAIT_SHORT reads of BIOS ROM from WRAM code with F_WAIT2 = 0 (row 3) and 0x10 (row 4).
@ Row 2 is 0. Then F_WAIT2 is 0.
probe_bios_wait:
    ldr r5, =FLASH_CTRL_BASE + 0x10
    bl wait_timer_start
    mov r6, #0
    ldr r4, =BIOS_BASE
@ r4 = an address, r5 = the address of F_WAIT2, r6 = row 2, Timer0 started.
read_wait_pair:
    ldr r1, =wram_read_code
    ldr r2, =wram_read_code_end
    bl wram_copy
    mov r0, r4
    ldr r2, =WAIT_SHORT
    bl wram_call_timed
    mov r7, r0
    mov r0, #0x10
    str r0, [r5]
    mov r0, r4
    ldr r2, =WAIT_SHORT
    bl wram_call_timed
    mov r9, r0
    mov r0, #0
    str r0, [r5]
    bl wait_timer_stop
    mov r1, r6
    mov r2, r7
    mov r3, r9
    mov r0, #1
    b probe_finish
    .ltorg

@ For a copy in WRAM. r2 = the iterations, r12 = TIMER0_BASE -> r0 = the Timer0 ticks. The word at
@ + 4 is the instruction under test: the probe writes it in the copy. Uses r1, r3, and r4.
wram_x_code:
    ldr r4, [r12, #4]
1:  mov r0, r0
    subs r2, r2, #1
    bne 1b
    ldr r1, [r12, #4]
    sub r0, r4, r1                      @ Timer0 counts down
    bx lr
wram_x_code_end:

@ The handlers of probes 60 and 61. Each one returns to the instruction after the instruction that
@ caused the exception.
exc_return_movs:
    movs pc, lr                         @ SWI and undefined instruction: LR = the address + 4
exc_return_abt:
    subs pc, lr, #4                     @ data abort: LR = the address + 8

@ r0 = the instruction under test -> r0 = the ticks of WAIT_SHORT iterations of wram_x_code with it.
exc_loop:
    push {lr}
    ldr r1, =WRAM_CPU_BUF
    str r0, [r1, #4]
    ldr r2, =WAIT_SHORT
    bl wram_call_timed
    pop {pc}

@ Probe 60. WAIT_SHORT iterations from WRAM code of MOV r0,r0 (row 2), SWI (row 3), and an undefined
@ instruction (row 4). Each handler returns immediately.
probe_exc_cost_a:
    ldr r1, =wram_x_code
    ldr r2, =wram_x_code_end
    bl wram_copy
    ldr r1, =exc_return_movs
    mov r0, #KERNEL_SWI_SLOT
    str r1, [r0]
    mov r0, #KERNEL_UND_SLOT
    str r1, [r0]
    bl wait_timer_start
    ldr r0, =0xE1A00000                 @ MOV r0, r0
    bl exc_loop
    mov r6, r0
    ldr r0, =0xEF000000                 @ SWI 0
    bl exc_loop
    mov r7, r0
    ldr r0, =0xE7F000F0                 @ undefined
    bl exc_loop
    mov r9, r0
    bl wait_timer_stop
    mov r1, r6
    mov r2, r7
    mov r3, r9
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 61. WAIT_SHORT iterations from WRAM code of an LDR of APP_END, which causes a data abort
@ (row 2), and of an LDR of WRAM (row 3). Row 4 is 0. The handler returns immediately.
probe_exc_cost_b:
    ldr r1, =wram_x_code
    ldr r2, =wram_x_code_end
    bl wram_copy
    ldr r1, =exc_return_abt
    mov r0, #KERNEL_DABT_SLOT
    str r1, [r0]
    ldr r6, =APP_END
    ldr r5, =WRAM_CPU_DATA
    bl wait_timer_start
    ldr r0, =0xE5963000                 @ LDR r3, [r6]
    bl exc_loop
    mov r7, r0
    ldr r0, =0xE5953000                 @ LDR r3, [r5]
    bl exc_loop
    mov r9, r0
    bl wait_timer_stop
    mov r1, r7
    mov r2, r9
    mov r3, #0
    mov r0, #1
    b probe_finish
    .ltorg

@ Probe 62. The reads of probe 50 (bit 3 of F_WAIT2, FLASH1 + 0 to + 8), with the watchdog Timer1
@ stopped. Timer1 stays unmasked, thus no source can give an IRQ.
probe_read3_nowd:
    ldr r0, =TIMER1_BASE
    mov r1, #0
    str r1, [r0, #8]
    mov r5, #0x08
    ldr r6, =FLASH1_BASE
    b probe_wram_read3

@ Probe 63. LDMIA r5!,{r5-r9} from block3_end, where the fifth word is after the app. The base is the
@ first register of the list. Row 2: r5 at the abort. Row 3: r6. Row 4: r9 (EEEEEEEE if the aborted
@ load does not write it).
probe_ldm_base_abort:
    ldr r0, =KERNEL_DABT_SLOT
    ldr r1, =ldm_base_abort_handler
    str r1, [r0]
    ldr r5, =block3_end
    ldr r6, =0xEEEEEEEE
    mov r7, r6
    mov r8, r6
    mov r9, r6
    ldmia r5!, {r5, r6, r7, r8, r9}
    mov r0, #1                          @ no abort
    mov r1, r5
    mov r2, r6
    mov r3, r9
    b probe_finish
ldm_base_abort_handler:
    mov r2, r5                          @ row 2
    mov r3, r6                          @ row 3
    mov r1, r9                          @ row 4
    mov r0, #5
    b probe_trap_tail
    .ltorg

@ Probe 64. LDR r6,[r5],#4 with r5 = APP_END: a post-indexed load with writeback that causes a data
@ abort. Row 2: r5 at the abort minus APP_END (0: no writeback). Row 3: r6 (EEEEEEEE if the load does
@ not write it). Row 4 is 0.
probe_ldr_wb_abort:
    ldr r0, =KERNEL_DABT_SLOT
    ldr r1, =ldr_wb_abort_handler
    str r1, [r0]
    ldr r5, =APP_END
    ldr r6, =0xEEEEEEEE
    ldr r6, [r5], #4
    mov r0, #1                          @ no abort
    mov r1, r5
    mov r2, r6
    mov r3, #0
    b probe_finish
ldr_wb_abort_handler:
    ldr r12, =APP_END
    sub r2, r5, r12                     @ row 2
    mov r3, r6                          @ row 3
    mov r1, #0                          @ row 4
    mov r0, #5
    b probe_trap_tail
    .ltorg

@ Probe 65. A Thumb LDMIA r4!,{r0-r2} from APP_END - 8, where the third word is after the app. Row
@ 2: r4 at the abort minus the base. Row 3: r1. Row 4: r2 (EEEEEEEE if the aborted load does not
@ write it).
probe_thumb_ldm_abort:
    ldr r0, =KERNEL_DABT_SLOT
    ldr r1, =thumb_ldm_abort_handler
    str r1, [r0]
    ldr r4, =APP_END - 8
    ldr r2, =0xEEEEEEEE
    ldr r3, =thumb_ldmia_abort + 1
    adr lr, 1f
    bx r3
1:  mov r0, #1                          @ no abort
    mov r1, r4
    mov r3, r2
    mov r2, r1
    b probe_finish
thumb_ldm_abort_handler:
    mov r3, r1                          @ row 3
    mov r1, r2                          @ row 4
    ldr r12, =APP_END - 8
    sub r2, r4, r12                     @ row 2
    mov r0, #5
    b probe_trap_tail
    .ltorg

@ Probe 66. A Thumb POP {r0-r2} with SP = APP_END - 8, where the third word is after the app. Row 2:
@ the SP of User mode at the abort minus APP_END - 8. Row 3: r1. Row 4: r2 (EEEEEEEE if the aborted
@ load does not write it). probe_finish loads the SP of the probe again.
probe_thumb_pop_abort:
    ldr r0, =KERNEL_DABT_SLOT
    ldr r1, =thumb_pop_abort_handler
    str r1, [r0]
    ldr r2, =0xEEEEEEEE
    ldr sp, =APP_END - 8
    ldr r3, =thumb_pop_abort + 1
    adr lr, 1f
    bx r3
1:  mov r0, #1                          @ no abort
    mov r1, #0
    mov r3, r2
    mov r2, #0
    b probe_finish
thumb_pop_abort_handler:
    ldr r12, =WRAM_CPU_DATA + 8
    stmia r12, {sp}^                    @ the SP of User mode
    nop
    ldr r12, [r12]
    mov r3, r1                          @ row 3
    mov r1, r2                          @ row 4
    ldr r2, =APP_END - 8
    sub r2, r12, r2                     @ row 2
    mov r0, #5
    b probe_trap_tail
    .ltorg

@ The Thumb code of probes 5D, 5E, 65, and 66.
    .thumb
    .align 2
thumb_fetch_loop:                       @ r2 = the iterations. MOV r8,r8 changes no register.
1:  mov r8, r8
    mov r8, r8
    mov r8, r8
    mov r8, r8
    subs r2, #1
    bne 1b
    bx lr
    .align 2
thumb_fetch_loop_end:
thumb_ldmia_abort:
    ldmia r4!, {r0, r1, r2}
    bx lr
thumb_pop_abort:
    pop {r0, r1, r2}
    bx lr
    .align 2
    .arm

@ ---------------------------------------------------------------------------------------------
@ Mode 22 of screen 13 (16). The number of instructions that the interrupted code executes after a
@ request. The mode writes a sequence to WRAM_SCAN_CODE: an LDR of the Timer1 count to r9, then
@ IRQ_COUNT_ADDS ADDs of 1 to r8, then a wait for r7. Timer1 at /2 with IRQ_COUNT_PERIOD expires in
@ the ADDs, and its IRQ goes to irq_seq_handler, in KERNEL_IRQ_SLOT. The handler records r8 and the
@ count, and it stops Timer1:
@   Row 1: the Timer1 count at the first instruction of the sequence.
@   Row 2: the number of ADDs before the entry of the handler.
@   Row 3: the Timer1 count at the entry of the handler.
@   Row 4: IRQ_COUNT_PERIOD.
@ Each ADD takes 1 cycle in WRAM, and each Timer1 tick is 2 cycles.
stop_test_irq_count:
    push {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    ldr r0, =WRAM_SCAN_CODE
    ldr r1, =0xE59C9004                 @ LDR r9, [r12, #4]
    str r1, [r0], #4
    ldr r1, =0xE2888001                 @ ADD r8, r8, #1
    mov r2, #IRQ_COUNT_ADDS
1:  str r1, [r0], #4
    subs r2, r2, #1
    bne 1b
    ldr r1, =0xE3570000                 @ CMP r7, #0
    str r1, [r0], #4
    ldr r1, =0x0AFFFFFD                 @ BEQ to the CMP
    str r1, [r0], #4
    ldr r1, =0xE12FFF1E                 @ BX LR
    str r1, [r0]

    ldr r4, =INTC_BASE
    mvn r0, #0
    str r0, [r4, #0xC]                  @ mask each source
    str r0, [r4, #0x10]                 @ and acknowledge it
    mov r5, #KERNEL_IRQ_SLOT
    ldr r6, [r5]                        @ keep the IRQ handler of the kernel
    ldr r0, =irq_seq_handler
    str r0, [r5]
    ldr r12, =TIMER1_BASE
    ldr r0, [r12]                       @ keep Timer1
    ldr r1, [r12, #8]
    push {r0, r1}
    mov r0, #0
    str r0, [r12, #8]
    mov r0, #IRQ_COUNT_PERIOD
    str r0, [r12]
    mov r7, #0
    mov r8, #0
    mvn r9, #0
    mvn r10, #0
    mvn r11, #0
    ldr r0, =INT_TIMER1_BIT             @ unmask only Timer1
    str r0, [r4, #8]
    mov r0, #EXP8_TIMER_CTRL            @ /2, enable: the count is the period
    str r0, [r12, #8]
    ldr r3, =WRAM_SCAN_CODE
    adr lr, 2f
    bx r3
2:  mvn r0, #0
    str r0, [r4, #0xC]                  @ mask and acknowledge each source
    str r0, [r4, #0x10]
    str r6, [r5]                        @ the IRQ handler of the kernel again
    pop {r0, r1}
    mov r2, #0
    str r2, [r12, #8]
    str r0, [r12]
    str r1, [r12, #8]
    ldr r0, =WRAM_STOP_M13
    str r9, [r0]                        @ row 1
    str r11, [r0, #4]                   @ row 2
    str r10, [r0, #8]                   @ row 3
    mov r1, #IRQ_COUNT_PERIOD
    str r1, [r0, #12]                   @ row 4
    pop {r4, r5, r6, r7, r8, r9, r10, r11, lr}
    bx lr
    .ltorg

@ The IRQ handler of mode 22, for KERNEL_IRQ_SLOT. In IRQ mode, r0 to r12 are the registers of the
@ interrupted code: r4 = INTC_BASE, r8 = the ADDs, and r12 = TIMER1_BASE.
irq_seq_handler:
    ldr r10, [r12, #4]                  @ the count at the entry
    mov r11, r8                         @ the ADDs before the entry
    mov r7, #0
    str r7, [r12, #8]                   @ stop Timer1: no second request
    mvn r7, #0
    str r7, [r4, #0x10]                 @ acknowledge each pending source
    mov r7, #1                          @ the sequence can end
    subs pc, lr, #4

@ The last 16 bytes of the app (see link.ld): the data of probe 34, and the Thumb code of probe 36,
@ which runs into APP_END.
    .section .block3_end, "ax"
block3_end:
    .word 0x11111111, 0x22222222
    .thumb
block3_end_thumb:
    mov r8, r8
    mov r8, r8
    mov r8, r8
    mov r8, r8
    .arm

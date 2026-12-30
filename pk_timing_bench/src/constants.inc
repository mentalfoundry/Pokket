@ Shared hardware/WRAM-layout constants for pk_timing_bench.
@ See ../../docs/hardware-notes.md for the MMIO register map, and
@ ../README.md for the WRAM scratch layout these addresses live in.

.equ WRAM_RESULTS_BASE,       0x200   @ 8 words: [testA,ctrlA, testB,ctrlB, testC,ctrlC, testD,ctrlD]
.equ WRAM_DATA_SCRATCH,       0x220
.equ WRAM_ARM_MIRROR,         0x224   @ 28 bytes (7 ARM instructions)
.equ WRAM_THUMB_MIRROR,       0x240   @ 28 bytes (12 thumb instrs + 4-byte literal)
.equ WRAM_SCREEN_INDEX,       0x25C
.equ WRAM_BUTTON_DEBOUNCE,    0x260
@ Counts consecutive poll_buttons calls with Action (Fire) held - see
@ ui.s's poll_buttons and ../README.md's "Return to system" section. Not
@ real-time-calibrated (main_loop has no fixed frame rate) - tuned
@ empirically against the emulator instead.
.equ WRAM_FIRE_HOLD_COUNTER,  0x264
@ Roughly a few seconds of continuous holding (empirically calibrated
@ against the emulator, since main_loop has no fixed frame rate) - matches
@ a real reference app's own real-hardware feel closely enough.
@ Not exact - adjust if it feels too short/long in real interactive use.
.equ FIRE_HOLD_THRESHOLD,     75000
@ Upper bound on the wait for Action to be released before this app departs
@ back to the system (see ui.s's pb_prompt_confirm_exit). A real release ends
@ that wait long before this, so this only exists so a stuck contact cannot
@ spin forever - recovering from that would need the physical reset button.
.equ EXIT_RELEASE_TIMEOUT,    2000000
@ Screen index used for the continue/exit prompt (see ui.s's poll_buttons
@ and redraw_screen) - distinct from the normal result screens and the
@ screen 5 diagnostic screen. Reaching FIRE_HOLD_THRESHOLD switches to
@ this screen instead of exiting immediately, so the user can choose
@ CONTINUE or EXIT - enabling usrs to quit gracefully (it shows
@ its own bespoke continue/exit choice before actually departing,
@ rather than exiting unconditionally on a hold).
.equ SCREEN_EXIT_PROMPT,        12
@ 0 = CONTINUE selected, 1 = EXIT selected. Defaults to CONTINUE when the
@ prompt first appears, matching the real reference app.
.equ WRAM_EXIT_PROMPT_SELECTION, 0x268
@ The screen to restore if CONTINUE is chosen.
.equ WRAM_SAVED_SCREEN_INDEX,    0x26C
@ 4 words: the four rows of mode 6 of screen 13. See stop_test_instr in cpu.s.
.equ WRAM_STOP_M6,           0x270

@ Diagnostic screen 5 (see ../README.md's "Timer0 wraps at 0x10000" finding) -
@ raw Timer0 snapshots, not deltas, around a single isolated real BIOS call
@ and around the full 30000-iteration measurement experiment 3 also does.
.equ WRAM_DIAG_SINGLE_BEFORE, 0x280
.equ WRAM_DIAG_SINGLE_AFTER,  0x284
.equ WRAM_DIAG_BEFORE,        0x288
.equ WRAM_DIAG_AFTER,         0x28C

@ Screen 6 (experiment 6) results: Timer0 stopwatch ticks elapsed across a
@ fixed number of Timer2 reloads, at two different Timer2 periods.
.equ WRAM_TIMER_RESULT_A,     0x290
.equ WRAM_TIMER_RESULT_B,     0x294

@ Screen 7 (experiment 7) results: the same measurement loop timed twice, once
@ with all interrupts masked and once with a single timer interrupt live.
.equ WRAM_IRQ_BASELINE,       0x298
.equ WRAM_IRQ_WITH_IRQ,       0x29C

@ Screen 8 (experiment 8) results, and the counter its handler increments.
.equ WRAM_REARM_DELTA,        0x2A0
.equ WRAM_REARM_COUNTER,      0x2A4

@ Screen 9 (experiment 9) results: IRDA_DATA write cost (test) vs WRAM write
@ cost (control), same loop-of-30000-stores method as screen 2 uses for
@ FLASH_CTRL vs WRAM reads.
.equ WRAM_IRDA_TEST_RESULT,   0x2A8
.equ WRAM_IRDA_CTRL_RESULT,   0x2AC

@ Screen 10 (experiment 10) results, and the counter its handler increments.
@ Same shape as screen 8's WRAM_REARM_DELTA/WRAM_REARM_COUNTER, but for the
@ FIQ-routed Timer2 re-arm instead of the IRQ-routed Timer1 one.
.equ WRAM_REARM2_DELTA,       0x2B0
.equ WRAM_REARM2_COUNTER,     0x2B4

.equ TIMER0_BASE,   0x0A800000
.equ TIMER0_PERIOD, TIMER0_BASE + 0x0
.equ TIMER0_COUNT,  TIMER0_BASE + 0x4
.equ TIMER0_CTRL,   TIMER0_BASE + 0x8

@ Timer2 - the device under test for experiment 6 (see experiments.s). Timer
@ channels are 0x10 bytes apart.
.equ TIMER2_BASE,   TIMER0_BASE + 0x20
.equ TIMER2_PERIOD, TIMER2_BASE + 0x0
.equ TIMER2_COUNT,  TIMER2_BASE + 0x4
.equ TIMER2_CTRL,   TIMER2_BASE + 0x8
@ control value used by experiment 6: divisor bits 0 (= /2) | enable (bit 2).
@ Deliberately the exact control value a real IR-using app programs Timer2
@ with, so the measurement matches real usage rather than a synthetic case.
.equ TIMER2_CTRL_DIV2_ENABLE, 0x4

@ Experiment 6 periods. 1016 is not arbitrary: it is the exact period a real
@ IR-using app arms Timer2 with while transmitting (its nominal pulse unit of
@ 1200, minus a hardcoded 184-tick compensation it applies before arming).
@ 2032 is that doubled, so the two results together separate an ADDITIVE
@ per-period error (a fixed cost, e.g. latency) from a PROPORTIONAL one (a
@ rate/divisor error): an additive error shows the same absolute excess at
@ both periods, a proportional one shows double the excess at 2032.
@ Reload counts are chosen so both runs span a similar total, and so the
@ Timer0 stopwatch delta stays below its real 16-bit wrap (see README.md's
@ "Timer0 wraps at 0x10000" finding).
.equ EXP6_PERIOD_A,  1016
.equ EXP6_RELOADS_A, 256
.equ EXP6_PERIOD_B,  2032
.equ EXP6_RELOADS_B, 128

.equ INTC_BASE,   0x0A000000
.equ INTC_STATUS, INTC_BASE + 0x4
.equ INTC_ENABLE, INTC_BASE + 0x8
.equ INTC_MASK,   INTC_BASE + 0xC

@ Timer1 - the interrupt source experiment 7 briefly enables. Timer0 is the
@ stopwatch and Timer2 belongs to experiment 6, so Timer1 is the only free one.
.equ TIMER1_BASE,   TIMER0_BASE + 0x10
.equ INT_TIMER1_BIT, 0x100

@ Experiment 7 (see start.s). Timer1 at /32 with period 99 fires every
@ (99+1)*32 = 3200 raw cycles, so a LOOP_N-iteration run (~360000 raw cycles)
@ takes roughly 112 interrupts. A per-interrupt cost of a few hundred cycles
@ then changes the loop's duration by more than 10%, instead of disappearing
@ into measurement noise.
.equ EXP7_TIMER_PERIOD, 99
.equ EXP7_TIMER_CTRL,   0x5      @ divisor bits 1 (= /32) | enable
@ Raw cycles between Timer1 interrupts, for the screen 7 arithmetic in README.md.
.equ EXP7_IRQ_RAW_CYCLES, 3200

@ Experiment 8: how long from a timer expiring to its handler re-arming it.
@ 1016 and the /2 divisor are not arbitrary. They are exactly what a real
@ IR-using app arms Timer2 with while transmitting, and that app re-arms the
@ timer inside the handler on every interrupt rather than letting it free-run.
@ A re-armed timer does NOT hide interrupt latency the way a free-running one
@ does: with a free-running timer the latency is the same on every period and
@ cancels out, but re-arming adds it to every period. The app's own nominal
@ unit is 1200 ticks and it arms 1016, so it expects 184 ticks of latency.
@ 64 interrupts keeps the Timer0 stopwatch delta below its 16-bit wrap.
.equ EXP8_TIMER_PERIOD, 1016
.equ EXP8_TIMER_CTRL,   0x4      @ divisor bits 0 (= /2) | enable
.equ EXP8_INTERRUPTS,   64

.equ CLK_MODE_ADDR, 0x0B000000
.equ LCD_MODE_ADDR, 0x0D000000
.equ LCD_VRAM_ADDR, 0x0D000100

.equ FLASH_CTRL_TEST_ADDR, 0x06000100

@ Experiment 9: does IRDA_DATA's own MMIO bus access cost more than a plain
@ WRAM store? Screens 6-8 ruled out every generic interrupt/timer-path cost
@ for the ~184-tick IR pulse-width shortfall (see docs/hardware-notes.md's
@ "Unresolved" bullet). What is left is specific to the real transmit
@ handler's own work, and the one MMIO write on its hot path is IRDA_DATA
@ (the LED bit, toggled on every pulse edge). This measures that write's
@ cost directly, the same read-loop method screen 2 already used for
@ FLASH_CTRL vs WRAM.
.equ IRDA_BASE,      0x0C800000
.equ IRDA_DATA_ADDR, IRDA_BASE + 0x4

@ Experiment 10: does expiry-to-re-arm latency come out differently over FIQ
@ than it did over IRQ (screen 8)? A real disassembled trace of the actual IR
@ transmit handler (not a synthetic one) shows it runs on FIQ, not IRQ:
@ Timer2 is hardwired to FIQ (INT_FIQ_MASK, core/src/intc.h), and the real
@ app's handler is reached through the FIQ vector (0x1C), confirmed by CPSR
@ mode 0x11 at the point of its IRDA_DATA write. Screens 7 and 8 only ever
@ measured IRQ (Timer1). This reuses screen 8's exact method - same period,
@ same divisor, same reload count, same re-arm-in-handler shape - on the one
@ timer that is actually FIQ-routed, so it is directly comparable to screen 8
@ with only the exception type changed.
@ INT_TIMER2_BIT (0x2000, bit 13) is the FIQ-side enable bit, not
@ INT_TIMER1_BIT's IRQ-side one - see INT_FIQ_MASK in core/src/intc.h.
.equ INT_TIMER2_BIT, 0x2000

@ Experiment 11: what does the real transmit handler's FULL dispatch chain
@ cost, not just a bare re-arm? A disassembled trace of the real handler
@ (see screen 10's comment) shows it is not a bare re-arm: it acknowledges
@ its own interrupt sources first, calls through a jump table indexed by
@ INTC bit, calls a nested subroutine that reads a flag byte, then calls a
@ second subroutine that crosses from ARM to Thumb through an interworking
@ BX before it re-arms Timer2. Emulator-side measurement (not on real
@ hardware, see docs/hardware-notes.md's "Unresolved" bullet) put that full
@ chain's cost at 128-160 Timer2 ticks, most of the app's 184-tick budget -
@ far more than screen 10's bare re-arm (0 ticks on real hardware). This
@ reproduces that same shape, screen 8/10's exact method, so the results
@ are directly comparable across all three: screen 8 (bare, IRQ), screen 10
@ (bare, FIQ), screen 11 (full realistic dispatch, FIQ).
@ WRAM_EXP11_FLAG is a dummy state byte the flag-check subroutine reads,
@ standing in for the real handler's own state-struct field read.
.equ WRAM_REARM3_DELTA,      0x2B8
.equ WRAM_REARM3_COUNTER,    0x2BC
.equ WRAM_EXP11_FLAG,        0x2C0

@ Screen 13 (the CLK stop/standby test - see experiments.s's run_stop_test and
@ ../README.md). Unlike every other screen here this one is INTERACTIVE: it
@ runs on a Down press rather than at startup, because the measurement is "how
@ long was the CPU stopped", and only a human pressing a button ends that.
.equ SCREEN_STOP_TEST,       13
@ Whole seconds of RTC time that passed across the single store under test.
.equ WRAM_STOP_SECONDS,      0x2C4
@ Timer1 interrupts counted across that same store.
.equ WRAM_STOP_IRQCOUNT,     0x2C8
@ CLK control read back afterwards, to see whether the bit self-clears.
.equ WRAM_STOP_READBACK,     0x2CC

@ Screen 14 (experiment 12): the RTC's two interrupt-line rates, timed against
@ Timer0. Documentation says approximately 1Hz while running and approximately
@ 4096Hz while paused (mode bit0, PRGSEL). "Approximately" is doing real work
@ in that sentence, and neither number has ever been measured on hardware.
@ See run_experiment_12_rtc_rates in experiments.s and ../README.md.
.equ SCREEN_RTC_RATES,       14
.equ WRAM_RTC_PAUSED_TICKS,  0x2D0
.equ WRAM_RTC_RUN_TICKS,     0x2D4
.equ RTC_MODE_ADDR,          0x0B800000
.equ INT_RTC_BIT,            0x200
@ 256 toggles at the documented ~4096Hz is ~62ms, which is ~7808 Timer0 ticks
@ at the /32 divisor start.s leaves it on. That is comfortably inside Timer0's
@ real 16-bit wrap (see ../README.md), and stays inside it even if the true
@ rate turns out to be 8x slower than documented.
.equ RTC_TOGGLES_PAUSED,     256
@ Running, a full pulse is a whole second, which overflows Timer0's 16 bits at
@ the /32 divisor. The run-mode half therefore slows Timer0 to /512 first,
@ where a second is ~7808 ticks.
@
@ 4 transitions is two full pulses, and one pulse is discarded before these are
@ counted. The first version measured a single pulse with nothing discarded and
@ came back about 11% off a 1Hz waveform on real hardware - a suspicious result
@ from a one-pulse sample taken immediately after leaving program mode, where
@ the RTC's own divider may still be resynchronising. Discarding one pulse and
@ averaging two costs about two extra seconds of startup and makes the number
@ trustworthy either way: if 11% survives this, it is real.
.equ RTC_TOGGLES_RUN,        4
.equ RTC_TOGGLES_RUN_SETTLE, 2
.equ TIMER0_CTRL_DIV512,     0x6      @ divisor bits 2 (= /512) | enable

@ The register under test. Bit 0 is believed to be a stop/standby request:
@ it halts the CPU until something external wakes it. A real commercial app
@ writes 1 here as the last step of its power-down sequence, and a real unit
@ demonstrably does sleep at that point - but that this register is what does
@ it has never been measured directly. That is what screen 13 is for.
@ See docs/hardware-notes.md, "CLK control (0x0B000004): stop/standby".
.equ CLK_CONTROL_ADDR,       CLK_MODE_ADDR + 0x4
@ RTC time register: BCD seconds in the low byte. Read directly rather than
@ through GetBcdTime (SWI 0Eh), so the measurement spans one store and two
@ loads with no kernel call in between to blur it.
.equ RTC_TIME_ADDR,          0x0B800008
@ INTC bits 0-4, the five buttons (see poll_buttons in ui.s).
.equ INT_BUTTON_BITS,        0x1F
@ Timer1 for screen 13, deliberately slow: /512 with period 999 fires roughly
@ 8 times a second at CLK_MODE 7. Fast enough that a few seconds of stopped
@ time is unmistakable against zero, slow enough not to flood the handler.
.equ STOP_TIMER_PERIOD,      999
.equ STOP_TIMER_CTRL,        0x6      @ divisor bits 2 (= /512) | enable

@ Real BIOS ROM addresses (external to this app's own linked image - these
@ are fixed, hardcoded, NOT link-time symbols) - see docs/app-notes.md.
.equ BIOS_ARM_HELPER,        0x04001BC8
.equ BIOS_THUMB_HELPER_BIT1, 0x04001321   @ bit0 set = thumb call target

.equ LOOP_N, 30000

.equ FLASH1_BASE, 0x02000000
@ The first address after the blocks of the app. An access there causes an abort (probes 12, 13,
@ and 33 to 36 of screen 29).
.equ APP_END, FLASH1_BASE + BLOCKS * 0x2000

@ Screen 15 (experiment 13): when does the COM block raise its interrupt,
@ relative to the byte? See run_com_capture and com_auto_run in experiments.s,
@ and ../README.md. The memory card slot covers the buttons, thus DOWN arms an
@ unattended run before the device goes into the slot. UP shows the next of
@ the stored captures after the device comes out.
.equ SCREEN_COM_TIMING,      15
.equ COM_BASE,               0x0C000000
.equ INT_COM_BIT,            0x40
@ INTC STATUS bit 11: the docking level (1 = in the slot of a PS1).
.equ INT_IOP_BIT,            0x800
.equ TIMER0_CTRL_DIV2,       0x4      @ divisor bits 0 (= /2) | enable
.equ TIMER0_CTRL_DIV32,      0x5      @ divisor bits 1 (= /32) | enable
@ One capture: 8 words (six bit times, the change count and the last sample,
@ and the time of the last change; see run_com_capture), and then the info
@ word. The two are adjacent, and an entry of
@ WRAM_COM_TABLE copies both as COM_ENTRY_WORDS words.
.equ WRAM_COM_TIMES,         0x2E0
@ The capture number << 24 | bits before the change << 16 | window in ticks.
@ CTRL1 is 3 for captures 0 to 5, 1 for capture 6, and 2 for capture 7.
.equ WRAM_COM_INFO,          0x300
@ The capture number that run_com_capture makes now (0-7).
.equ WRAM_COM_CTRL1_SEL,     0x304
@ In samples of the poll loop (several us each; the window value of screen 15
@ gives the real time). Quiet: no change for ~1ms before the capture arms, so
@ it starts between accesses and not inside one; give up after
@ COM_QUIET_TRIES. Window: longer than one whole access, and short enough to
@ stay under Timer0's 16-bit wrap (~32ms at /2) even at 16us per sample. Arm:
@ approximately 3 seconds of waiting for the PS1, before com_auto_run checks
@ that the device is still in the slot and tries again.
.equ COM_QUIET_ITERS,        256
.equ COM_QUIET_TRIES,        64
.equ COM_WINDOW_ITERS,       1536
.equ COM_ARM_ITERS,          0x80000
@ The log of changes in one window: two words each (the sample, then the
@ Timer0 count), 32 changes.
.equ WRAM_COM_LOG,           0x308
.equ COM_LOG_EVENTS,         32
@ The stored captures of one unattended run: COM_CAPTURES entries of
@ COM_ENTRY_WORDS words, 0x408 to 0x527. The kernel's interrupt stacks are at
@ 0x180 and 0x200, and the app's stack starts at 0x800 and stays far above.
.equ WRAM_COM_TABLE,         0x408
.equ COM_ENTRY_WORDS,        9
.equ COM_CAPTURES,           8
@ The capture that screen 15 shows (0-7).
.equ WRAM_COM_PAGE,          0x52C
@ Iterations of a 2-instruction loop: approximately half a second at CLK_MODE
@ 7, for the connector to settle after the docking level appears.
.equ COM_DOCK_SETTLE,        0x60000

@ Screens 16 to 18: the result of a misaligned LDR, LDRH, and LDRSH, in the ARM state and in the
@ Thumb state. See draw_load_screen in loads.s, and ../README.md.
.equ SCREEN_LOAD_LDR,        16
.equ SCREEN_LOAD_LDRH,       17
.equ SCREEN_LOAD_LDRSH,      18
@ 8 bytes of test data, after the COM captures (which end at WRAM_COM_PAGE).
.equ WRAM_LOAD_DATA,         0x530
@ 12 words: 4 for each instruction, in screen order. In each group: ARM +1, ARM +3, Thumb +1,
@ Thumb +3.
.equ WRAM_LOAD_RESULTS,      0x540

@ Screens 19 to 28: the CPU rules of GBATEK, on real hardware. See
@ draw_cpu_screen in cpu.s, and ../README.md, "Screens 19 to 28". The code of these screens is in
@ the second 8KB block of the app.
.equ SCREEN_CPU_FIRST,       19
.equ SCREEN_PC_PROBE,        29
.equ SCREEN_LAST,            29
@ 4 words: the four rows of the CPU screen that is on the LCD.
.equ WRAM_CPU_RESULTS,       0x570
@ 16 bytes of test data for SWP, LDM, STM, and PUSH.
.equ WRAM_CPU_DATA,          0x580
@ 0x80 bytes for the empty register list. The base register points to the middle, thus an
@ address 0x40 below or above the base is also in the buffer. The buffer ends at 0x610. The app
@ stack starts at 0x800, and it grows down.
.equ WRAM_CPU_BUF,           0x590
.equ WRAM_CPU_BUF_MID,       0x5D0
@ The pointer to the undefined-instruction handler, in the kernel vector table. The vector at
@ 0x04 is LDR PC,[PC,#0x18]. See "SWI (syscall) mechanism" in ../../docs/hardware-notes.md.
.equ KERNEL_UND_SLOT,        0x24

@ Screen 29: the probe of a misaligned write to R15. See probe_run in cpu.s.
@ The kernel vector table at 0x00 reads each handler address from the slot at the vector + 0x20.
@ The probe writes its own handlers to these slots during one probe.
.equ KERNEL_SWI_SLOT,        0x28
.equ KERNEL_PABT_SLOT,       0x2C
.equ KERNEL_DABT_SLOT,       0x30
.equ KERNEL_IRQ_SLOT,        0x38
@ The FIQ slot. Mode 17 of screen 13 writes its own handler to it. The kernel FIQ handler is
@ 0x040014D4 (J110).
.equ KERNEL_FIQ_SLOT,        0x3C
@ The selected probe (0 to PROBE_COUNT - 1).
.equ WRAM_PROBE_SEL,         0x610
@ 4 words: the four rows of screen 29.
.equ WRAM_PROBE_ROWS,        0x614
@ The SP of the caller of probe_run. Recovery from a trap loads it again.
.equ WRAM_PROBE_SP,          0x624
@ The aligned target address of the probe. The rows give addresses relative to it.
.equ WRAM_PROBE_TARGET,      0x628
@ 5 words: the old values of the UND, SWI, PABT, DABT, and IRQ slots.
.equ WRAM_PROBE_SLOTS,       0x62C
@ 3 words: the old Timer1 period, count, and control.
.equ WRAM_PROBE_T1,          0x640
@ 8 words: the WRAM copy of the probe target. See probe_pad in cpu.s.
.equ WRAM_PROBE_PAD,         0x650
.equ PROBE_COUNT,            103
@ The flash control registers: +0 (the command and status), +4, +8 (F_BANK_FLG), +0xC (F_WAIT1),
@ +0x10 (F_WAIT2), and +0x100 (F_BANK_VAL, 16 words). See probes 23 to 2B in cpu.s.
.equ FLASH_CTRL_BASE,        0x06000000
@ The physical flash window. Block p of the card is at FLASH2_BASE + p * 0x2000.
.equ FLASH2_BASE,            0x08000000
@ The iterations of each timed loop of probes 25 to 2B.
.equ WAIT_READS,             500
.equ WAIT_FETCHES,           400
@ The iterations of each timed loop of probes 40 to 45. With bit 4 of F_WAIT2, the loops of
@ probes 25 to 2B take more than the watchdog, and these loops do not.
.equ WAIT_SHORT,             100
@ 4 words: the four rows of mode 5 of screen 13. See stop_test_held in cpu.s.
.equ WRAM_STOP_M5,           0x670
@ The watchdog: Timer1 at /32 with this period expires after (period + 1) * 32 cycles, which is
@ approximately 8ms at CLK_MODE 7.
.equ PROBE_WATCHDOG_PERIOD,  999
.equ PROBE_WATCHDOG_CTRL,    0x5

@ Screen 13: the CLK stop test with a separate count for each phase. See stop_test_phased in cpu.s.
@ 0 before the store to CLK control, and 1 after it.
.equ WRAM_STOP_PHASE,        0x680
@ The Timer1 interrupts before the store, and after the store.
.equ WRAM_STOP_BEFORE,       0x684
.equ WRAM_STOP_AFTER,        0x688
@ 4 bytes of RTC seconds (BCD). Byte 3: before the store. Byte 2: at the first interrupt after the
@ store. Byte 1: at the second interrupt after the store. Byte 0: after the wake. FF = no value.
.equ WRAM_STOP_RTC,          0x68C
@ Timer1 COUNT just before the store (bits 16 to 31), and just after the wake (bits 0 to 15).
.equ WRAM_STOP_T1,           0x690
@ The selected mode of screen 13 (0 to STOP_MODE_COUNT - 1). Up selects the next mode, and Down
@ runs it. See stop_buttons in cpu.s.
.equ WRAM_STOP_MODE,         0x694
.equ STOP_MODE_COUNT,        23
@ 4 words: the four rows of mode 1, the masked mode. See stop_test_masked in cpu.s.
.equ WRAM_STOP_MASKED,       0x698
@ 4 words each: the four rows of modes 2, 3, and 4. See stop_test_instr and stop_test_capture.
@ The rows of modes 5 and 6 are in two free areas: WRAM_STOP_M5 and WRAM_STOP_M6.
.equ WRAM_STOP_M2,           0x6A8
.equ WRAM_STOP_M3,           0x6B8
.equ WRAM_STOP_M4,           0x6C8
@ The values that the handler of modes 3 and 4 records. The phase (0 before the store, 1 after
@ it), the Timer1 interrupts in each phase, the number of interrupts that it recorded (0 to 2), and
@ for the first two interrupts of each source: the hold register, the Timer1 count, and the phase.
@ These words are only necessary during a run of mode 3 or 4. Thus they use the buffer of the CPU
@ screens, which a CPU screen fills again each time that it runs.
.equ WRAM_CAP_PHASE,         WRAM_CPU_BUF + 0x00
.equ WRAM_CAP_BEFORE,        WRAM_CPU_BUF + 0x04
.equ WRAM_CAP_AFTER,         WRAM_CPU_BUF + 0x08
.equ WRAM_CAP_N,             WRAM_CPU_BUF + 0x0C
.equ WRAM_CAP_HOLD,          WRAM_CPU_BUF + 0x10
.equ WRAM_CAP_COUNT,         WRAM_CPU_BUF + 0x18
.equ WRAM_CAP_PH,            WRAM_CPU_BUF + 0x20
@ 4 words: the four rows of mode 11 of screen 13. See stop_test_wram in cpu.s.
.equ WRAM_STOP_M11,          0x6D8
@ 4 words: the four rows of modes 13, 14, and 15 of screen 13. The three modes use the same rows,
@ thus the rows show the mode that ran last. See stop_test_rtc_wake, stop_test_rearm, and
@ stop_test_rtc_wake_hold in cpu.s.
.equ WRAM_STOP_M13,          0x6E8
@ The phase of modes 13 and 15: 0 before the store, 1 after it. See rtc_wake_handler and
@ rtc_wake_hold_handler in cpu.s.
.equ WRAM_STOP_M13_PHASE,    0x6F8
@ The iterations of the wait of mode 15 after the wake. Each iteration is a SUBS and a BNE in
@ FLASH, 8 cycles in this emulator, thus the wait is approximately 8 ms at CLK_MODE 7.
.equ RTC_WAKE_WAIT,          0x1000
@ 2 words: the Timer2 count at the entry of the FIQ handler of mode 17, and before its disable.
@ The stack does not go below 0x764 (see WRAM_STOP_M7).
.equ WRAM_FIQ_COUNTS,        0x750
@ The window of modes 20 and 21 of screen 13: 25000 Timer0 ticks at /32, which is 200 ms at
@ CLK_MODE 7. See stop_test_ir_start in cpu.s.
.equ IR_START_WINDOW,        25000
@ Mode 22 of screen 13: the ADDs of the WRAM sequence, and the Timer1 period at /2. The period puts
@ the expiry in the ADDs. See stop_test_irq_count in cpu.s.
.equ IRQ_COUNT_ADDS,         60
.equ IRQ_COUNT_PERIOD,       16
@ The BIOS ROM. Probe 5F reads it.
.equ BIOS_BASE,              0x04000000
@ The page that probe 57 shows next. See probe_scan_show in cpu.s.
.equ WRAM_SCAN_PAGE,         0x758
@ Probes 53 to 56: the scan code runs from the COM capture table, and the results go to the
@ buffer of the CPU screens: the number of results, then SCAN_ENTRIES results. A scan writes
@ over the captures of screen 15. See probe_scan in cpu.s.
.equ WRAM_SCAN_CODE,         WRAM_COM_TABLE
.equ WRAM_SCAN,              WRAM_CPU_BUF
.equ SCAN_ENTRIES,           31
@ The words of one 8KB block.
.equ FLASH_BLOCK_WORDS,      2048
@ 4 words each: the four rows of modes 7 to 10 and 12 of screen 13. See stop_test_instr,
@ stop_test_unmask, stop_test_release, stop_test_window, and stop_test_rtc in cpu.s. These words
@ are below the app stack, which starts at 0x800 and grows down. In tools/bench_probe.c runs of
@ each screen, each mode of screen 13, and each probe of screen 29, the stack does not go below
@ 0x764.
.equ WRAM_STOP_M7,           0x700
.equ WRAM_STOP_M8,           0x710
.equ WRAM_STOP_M9,           0x720
.equ WRAM_STOP_M10,          0x730
.equ WRAM_STOP_M12,          0x740

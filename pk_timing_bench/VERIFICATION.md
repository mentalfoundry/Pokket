# Real-hardware verification

This file gives the confirmed real-hardware value of each `pk_timing_bench` screen, and the value that this emulator gives for the same screen. Use it to compare a different unit, or the output of a different emulator, against a known-good result.

This file is a reference of current values. It is not a run log. When a new run supersedes a value here, replace the value. The git history of this file holds each superseded per-run entry.

See [README.md](README.md) for the meaning of each screen, for the build method, and for the reason that each experiment exists.

## Where these values come from

**Real hardware:** a retail PocketStation unit, with the values read directly off the 32 by 32 LCD. The date column in each table gives the run that supplied the value.

**This emulator:** one run of `tools/bench_probe.c` on 2026-08-06, against the committed `pk_timing_bench.mcs` and a real J-110 BIOS dump. That tool reads the raw results out of the WRAM result block. Thus it needs no person to read hex digits off the screen. Screens 8 to 11 come from a run on 2026-10-16, after the correction that `count` ignores writes. Screens 13 and 14 are the exception. See their sections below.

**Run-to-run jitter** on the same unit is ±1 in the last hex digit. Treat a difference of 1 as agreement. Treat a larger difference as a real difference.

Probes 28, 29, 38, 3A, and 3C of screen 29 stop the device on real hardware, because the bit that each one writes changes a read of flash (see "Screen 29"). No other run recorded here had a crash, a stop, or any other anomaly.

## Screens 1 to 4: memory-access cost

Each value is the number of Timer0 ticks across 30000 iterations of a tight loop.

| Screen | What it compares | Hardware test | Hardware control | Emulator test | Emulator control | Hardware date |
|---|---|---|---|---|---|---|
| 1 | an ARM loop against a Thumb loop | `0x00002BF2` | `0x000019A3` | `0x00002BF2` | `0x000019A3` | 2026-07-31 |
| 2 | `FLASH_CTRL` against WRAM | `0x00002BF2` | `0x00002BF2` | `0x00002BF2` | `0x00002BF2` | 2026-07-31 |
| 3 | a real BIOS ARM helper against a WRAM copy | `0x0000802D` | `0x00006A33` | `0x0000802D` | `0x00006A33` | 2026-07-31 |
| 4 | a real BIOS Thumb helper against a WRAM copy | `0x0000B71B` | `0x0000B371` | `0x0000B71B` | `0x0000B371` | 2026-07-31 |

Each screen agrees exactly. The emulator column of screen 1 is from a run on 2026-12-30.

## Screen 5: the raw Timer0 diagnostic

These are raw counter snapshots, and not deltas.

| Source | single_before | single_after | full_before | full_after | Date |
|---|---|---|---|---|---|
| Real hardware | `0x0000FFEF` | `0x0000FFEE` | `0x00006269` | `0x0000E23C` | 2026-07-31 |
| This emulator | `0x0000FFF0` | `0x0000FFEF` | `0x0000626A` | `0x0000E23D` | 2026-08-06 |

The sanity check for this screen is `(full_before − full_after) mod 65536`. Both sources give `0x802D`, which agrees with the test value of screen 3 exactly. Thus the raw counter data is internally consistent on both sides.

## Screens 6 to 11: timer and interrupt cost

| Screen | What it measures | Hardware test | Hardware control | Emulator test | Emulator control | Hardware date |
|---|---|---|---|---|---|---|
| 6 | the Timer2 period behavior | `0x00003F90` | `0x00003F87` | `0x00003F91` | `0x00003F88` | 2026-07-31 |
| 7 | the cost of one interrupt | `0x00002BF2` | `0x00002D56` | `0x00002BF2` | `0x00002D56` | 2026-07-31 |
| 8 | the expiry-to-arm latency over IRQ | `0x00000FE4` | `0x000003F8` | `0x00000FE4` | `0x000003F8` | 2026-07-31 |
| 9 | the write cost of `IRDA_DATA` against WRAM | `0x00002BF2` | `0x00002849` | `0x00002BF2` | `0x00002849` | 2026-07-31 |
| 10 | the expiry-to-arm latency over FIQ | `0x00000FE4` | `0x000003F8` | `0x00000FE3` | `0x000003F8` | 2026-07-31 |
| 11 | the same latency, with the full dispatch chain | `0x00000FE4` | `0x000003F8` | `0x00000FE4` | `0x000003F8` | 2026-07-31 |

The control row of screens 8, 10, and 11 is the armed period, which is a constant that the app writes. That value is `0x3F8`, which is 1016. It is identical on both sides by construction.

**The derived values of screen 7**, through `3200 * (1 - test/control)`: real hardware gives approximately 98 raw cycles for one interrupt. This emulator gives approximately 98 raw cycles. The emulator columns of screens 7 to 11 are from a run on 2026-12-30, with the response of the CPU to an interrupt (`INT_RESPONSE_DELAY_CYCLES` and `INT_ENTRY_EXTRA_CYCLES` in `core/src/cpu.h`).

**The derived values of screens 8, 10, and 11**, through `top * 32 / 64 / 2` against an armed period of 1017 ticks:

| Screen | Hardware effective period | Hardware latency | Emulator effective period | Emulator latency |
|---|---|---|---|---|
| 8 | 1017 | **0 ticks** | 1017 | 0 ticks |
| 10 | 1017 | **0 ticks** | 1016.75 | 0 ticks, within the jitter |
| 11 | 1017 | **0 ticks** | 1017 | 0 ticks |

The period is 1017, and not 1016, because a timer that is armed with P runs P+1 ticks. See screen 6.

## Screen 13: does bit 0 of CLK control stop the CPU?

This screen is interactive. A person selects a mode with UP, presses DOWN to run it, and then waits before a press of ACTION wakes the device. Only ACTION wakes it. The emulator row below comes from an interactive control run.

| Source | Seconds stopped | Timer1 IRQs | `CLK control` readback | Date |
|---|---|---|---|---|
| Real hardware, with a wait of approximately 10 seconds | `0x0000000A` | `0x00000000` | `0x00000017` | 2026-08-03 |
| This emulator, with a stop of five seconds | `0x00000005` | `0x00000000` | see below | 2026-08-03 |

The seconds row compares directly, because the emulated RTC keeps true 1Hz time. Thus that row must agree with the wall-clock time of the wait, on either side.

**The readback row of the emulator needs a new run.** The recorded run gave `0x00000000`, and that value came from the model that returned the stored control word. `clk_read8` in `core/src/clk.c` now models the measured hardware behavior: both words read back as `CLK_MODE` with the steady bit (`0x10`) ORed in. This app sets `CLK_MODE 7`, thus the modeled readback is now `0x17`. No interactive run has confirmed that value since the correction.

**Mode 0, the stop test with a count for each phase.** This version shows four rows (see "Screen 13" in [README.md](README.md)). `tools/bench_probe.c` runs it in this emulator, with a press of ACTION.

| Source | Row 1 (seconds) | Row 2 (IRQs before / after) | Row 3 (RTC seconds) | Row 4 (Timer1 before / after) | Date |
|---|---|---|---|---|---|
| Real hardware, a stop of 12 seconds | `0x0000000C` | `0x00010001` | `0x2335FF35` | `0x037A037A` | 2026-10-16 |
| Real hardware, a second run, after the screen acknowledges Timer1 before the unmask | `0x0000000C` | `0x00010001` | `0x3143FF43` | `0x03850385` | 2026-10-16 |
| This emulator, a stop of 13 seconds, DOWN and ACTION down for approximately 0.3 seconds each | `0x0000000D` | `0x00020002` | `0x19323232` | `0x02230223` | 2026-10-17 |


**Mode 1, the masked mode.** The hardware runs below used the build in which UP started this mode. The code of the mode is the same. Each row is `CH00NNNN`: the Timer1 control, the Timer1 bit of the hold register, and the Timer1 count.

| Source | Row 1 (before the test) | Row 2 (after the arm) | Row 3 (before the store) | Row 4 (after the wake) | Date |
|---|---|---|---|---|---|
| Real hardware, after a launch | `0x0000034F` | `0x600003E7` | `0x600003DA` | `0x6100021A` | 2026-10-16 |
| Real hardware, after a launch | `0x0000034F` | `0x600003E7` | `0x600003DA` | `0x6100022F` | 2026-10-16 |
| Real hardware, after a probe of screen 29 | `0x000001DB` | `0x600003E7` | `0x600003DB` | `0x61000279` | 2026-10-16 |
| This emulator, ACTION down for approximately 0.3 seconds | `0x00000356` | `0x600003E7` | `0x600003DB` | `0x61000222` | 2026-10-17 |

Between row 3 and row 4, Timer1 counts 1448, 1427, and 1354 ticks at /512, which is 173 to 185 ms. The count passes zero one time, thus a request is in the hold register at row 4. That time is the time that ACTION stayed down after the wake (see modes 3 and 0 below). This emulator gives the same result.

The build of 2026-08-03 (`a1ec1f9`), on the same unit, on 2026-10-16: `0x0000000B`, `0x00000001`, `0x00000017`. The code of screen 13 in that build is the same as in the build that the second unit used. Thus the build does not cause the result of `0x00000000` on 2026-08-03.

In the stop test, row 4 gives the same count before and after the stop, because that read is in the first instruction after the store, and the CPU executes that instruction before it stops (mode 2 below). The interrupt before the store comes from the press of DOWN that starts the mode, and the interrupt after the store comes from the press of ACTION that wakes it (modes 3, 4, and 0 below). A second unit counted 1 or 2 interrupts in total, on each of five runs of the earlier version, which showed only the total.

**Mode 2, the instruction count.** Rows 1 to 4 are the Timer1 count in the instruction before the store, and in the first, second, and third instructions after it. The first row that gives a different count is the first read after the stop.

| Source | Row 1 (before) | Row 2 (1st after) | Row 3 (2nd after) | Row 4 (3rd after) | Date |
|---|---|---|---|---|---|
| Real hardware | `0x000003DB` | `0x000003DB` | `0x000002FE` | `0x000002FE` | 2026-10-16 |
| This emulator | `0x000003DB` | `0x000003DB` | `0x00000223` | `0x00000223` | 2026-10-17 |

On real hardware, the CPU executes the first instruction after the store before it stops. This emulator gives the same result.

**Mode 6, a `MOV` of 1 cycle after the store.** The same rows as mode 2, but the reads are in the second, third, and fourth instructions after the store.

| Source | Row 1 (before) | Row 2 (2nd after) | Row 3 (3rd after) | Row 4 (4th after) | Date |
|---|---|---|---|---|---|
| Real hardware | `0x000003DB` | `0x000003DB` | `0x0000024F` | `0x0000024F` | 2026-10-17 |
| This emulator | `0x000003DB` | `0x000003DB` | `0x00000223` | `0x00000223` | 2026-10-17 |

With the `MOV`, the CPU executes two instructions after the store before it stops: the `MOV` and the first `LDR`. In mode 2, it executes one. Thus the stop does not occur after a fixed number of instructions. Two rules agree with both modes: a fixed number of cycles after the store, or the stop after the first data read after the store.

**Mode 7, 16 `MOV`s after the store.** The same rows as mode 2, but the reads are in the 17th, 18th, and 19th instructions after the store.

| Source | Row 1 (before) | Row 2 (17th after) | Row 3 (18th after) | Row 4 (19th after) | Date |
|---|---|---|---|---|---|
| Real hardware | `0x000003DA` | `0x00000323` | `0x00000323` | `0x00000323` | 2026-10-17 |
| This emulator | `0x000003DB` | `0x00000223` | `0x00000223` | `0x00000223` | 2026-12-24 |

The CPU stops before the first data read after the store. Thus the stop does not wait for a data read. Modes 2, 6, and 7 agree with a stop at a fixed time after the store. Mode 11 below gives that time.

**Mode 8, a mask with no acknowledge.** Row 1 is after the mask of each source and an acknowledge of the buttons, with DOWN down. Row 2 is the hold register in the callback, at the entry (high) and after the mask of DOWN (low). Row 3 is approximately 10 ms later. Row 4 is after the release of DOWN.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware | `0x02800008` | `0x02880280` | `0x02800008` | `0x02800200` | 2026-10-17 |
| This emulator | `0x02800008` | `0x02880280` | `0x02800008` | `0x02800200` | 2026-10-17 |

On real hardware, the unmask of the held DOWN gives an interrupt, and the hold register has DOWN at the entry of the callback. The mask of DOWN removes DOWN from the hold register immediately, with no acknowledge, and DOWN stays absent while it stays down. The requests of Timer0 and the RTC (`0280`) stay in the hold register while they are masked. This emulator gives the same result.

**Mode 9, a release with no acknowledge.** Row 1 is after the mask of each source and an acknowledge of the buttons, with DOWN down. Row 2 is the number of calls of the callback. Row 3 is the first call after the release of DOWN (`FFFFFFFF`: none). Row 4 is approximately 10 ms after the release.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, DOWN down for approximately 2 seconds | `0x02800008` | `0x000142F0` | `0x02800000` | `0x02800000` | 2026-10-17 |
| This emulator, DOWN down for approximately 0.3 seconds | `0x02800008` | `0x00002A6C` | `0xFFFFFFFF` | `0x02800200` | 2026-10-17 |

On real hardware, the callback runs 82672 times while DOWN stays down, with no acknowledge. In the call after the release, DOWN is absent from the hold register, and DOWN is still unmasked. Thus the release removes the request with no acknowledge. This emulator gives the same result, except for the number of calls, which follows the time that DOWN stays down. More runs on the same unit on 2026-10-17 gave row 3 as `FFFFFFFF` in some runs. The count of each result was not recorded. This emulator also gives both results: `FFFFFFFF` in the run above, and a call after the release in an earlier run with a different kernel timing. Both results are consistent with a dependence on the time of the release: a release before the callback reads the status register gives a call after the release, and a release after that read gives no call. No measurement on real hardware isolates that time. Each result shows that the request goes at the release.

**Mode 10, four stops with 1 to 4 `MOV`s before one read.** Each row is the count before the store (high) and the count of the read (low). Equal halves, or halves 1 apart, show a read before the stop.

| Source | Row 1 (1 `MOV`) | Row 2 (2) | Row 3 (3) | Row 4 (4) | Date |
|---|---|---|---|---|---|
| Real hardware, ACTION down for approximately half a second at each wake | `0x03D903D9` | `0x02F2008A` | `0x008801C0` | `0x01BE018A` | 2026-10-17 |
| This emulator, ACTION down for approximately 0.3 seconds at each wake | `0x03D903D9` | `0x021F0067` | `0x00650295` | `0x029400DC` | 2026-10-17 |

On real hardware, the read after 1 `MOV` occurs before the stop, and the reads after 2, 3, and 4 `MOV`s occur after the wake. The count before each store continues from the read of the stop before it. Mode 11 below gives the rule. This emulator gives the same result.

**Mode 11, four stops: from WRAM with 2, 3, and 4 `MOV`s, and from FLASH with one `MOV` of 3 cycles.** Each row is the count before the store (high) and the count of the read (low).

| Source | Row 1 (WRAM, 2) | Row 2 (WRAM, 3) | Row 3 (WRAM, 4) | Row 4 (FLASH, shift) | Date |
|---|---|---|---|---|---|
| Real hardware | `0x03D903D9` | `0x019B02EB` | `0x02E90287` | `0x0286026A` | 2026-10-17 |
| This emulator, ACTION down for approximately 0.3 seconds at each wake | `0x03D903D9` | `0x021F0067` | `0x00650295` | `0x029300DB` | 2026-10-17 |

On real hardware, only the read after 2 `MOV`s in WRAM occurs before the stop. Of the three rules in [README.md](README.md), only the rule with 3 cycles gives that result. With the cycle costs of this emulator, that rule also gives each result of modes 0, 1, 2, 6, 7, and 10: after the store, the CPU starts the next instruction only while fewer than 3 cycles have passed since the store. This emulator uses that rule (`CLK_STOP_DELAY_CYCLES` in `core/src/clk.h`), and it gives the same result.

**Mode 12, the RTC request.** Each row is the hold register (high) and the status register (low). Row 1 is after an acknowledge of the RTC with the line low, row 2 is after the next rising edge, row 3 is after an acknowledge with the line high, and row 4 is after the next falling edge.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware | `0x00800008` | `0x02800200` | `0x00800200` | `0x00800000` | 2026-10-17 |
| This emulator | `0x00800008` | `0x02800200` | `0x00800200` | `0x00800000` | 2026-10-17 |

On real hardware, an acknowledge clears the RTC request, the rising edge of the line sets it, and the falling edge does not set it. An acknowledge with the line high clears the request, and the request does not come back while the line stays high. That acknowledge does not clear the line bit of the status register. In modes 8 and 9, the RTC request stays in the hold register while the line is low, with no acknowledge. Thus the request is a latch that the rising edge sets and that only an acknowledge clears. This emulator gives the same result (`INT_LATCH_MASK` and `INT_LEVEL_MASK` in `core/src/intc.h`).

**Mode 13, the RTC wake.** Row 1 is the RTC seconds before the store and after the wake. Row 2 is the hold register (high) and the status register (low) at the first interrupt after the store. Row 3 is the RTC time at that interrupt. Row 4 is the number of interrupts after the store.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware | `0x00004950` | `0xFFFFFFFF` | `0xFFFFFFFF` | `0x00000000` | 2026-12-16 |
| This emulator | `0x00002930` | `0xFFFFFFFF` | `0xFFFFFFFF` | `0x00000000` | 2026-12-23 |

On real hardware, the bar goes away by itself approximately 1 second after the store, and the RTC seconds increase by 1. Thus the next rising edge of the RTC line wakes the CPU. On real hardware, the IRQ callback does not run after the store: the edge that ends the stop sets no RTC request (see mode 16). This emulator gives the same result. The difference in row 1 is only the RTC time at the start of each run.

**Mode 14, the rearm of the serial-carrying app.** Row 1 is 64 periods with the handler of screen 10. Row 2 is 64 periods with a handler that disables Timer2, writes the period, and enables Timer2. Both are Timer0 ticks at /32. Rows 3 and 4 are the Timer2 count at the entry of that handler and immediately before the disable, in a third measurement. The build of the first real-hardware run has no rows 3 and 4.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, six runs | `0x00000FE3` to `0x00000FE4` | `0x000010A7` to `0x000010AC` | none | none | 2026-12-16 |
| Real hardware, four runs | `0x00000FE4` | `0x000010A8` or `0x000010AC` | `0x000003D6` or `0x000003D4` | `0x000003C7` or `0x000003C6` | 2026-12-17 |
| This emulator | `0x00000FE4` | `0x000010A8` | `0x000003D4` | `0x000003C5` | 2026-12-30 |

On real hardware, the rearm method adds 49 to 50 Timer2 ticks to each period, (row 2 - row 1) / 4. It does not add the `184` of the serial-carrying app. Row 1 agrees with this emulator, and row 2 changes from run to run in a range of 6 Timer0 ticks. This emulator adds 49 ticks to each period. At /2, each Timer2 tick is 2 CPU cycles. Modes 17 to 19 and 22 give the time of an interrupt entry (see below), and this emulator models that time with a fit to those modes and to this mode. Rows 3 and 4 divide that time. Each run on real hardware gives one of two sets of rows, 2 ticks apart, and the two sets alternate:

| | Real hardware | This emulator |
|---|---|---|
| From the expiry to the entry of the handler, 1016 - row 3 | 34 or 36 ticks | 36 ticks |
| From the entry to the disable, row 3 - row 4 | 15 or 14 ticks | 15 ticks |

Thus the handler takes the same time on real hardware and in this emulator. Real hardware takes 3 to 5 more Timer2 ticks before the entry of the handler, in the FIQ entry or in the FIQ vector handler of the kernel. This mode does not divide those two parts. The remaining 1 to 3 ticks of the difference are in the disable and the enable, or in the jitter.

**Mode 15, the INTC after an RTC wake.** Row 1 is the RTC seconds before the store and after the wake. Row 2 is the hold register (high) and the status register (low) in the first reads after the wake. Row 3 is the same two registers at the first call of the IRQ callback after the store. Row 4 is bits 0 to 7 of the CPSR after the wake (bits 16 to 23), and the number of calls after the store (bits 0 to 15).

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, run 1 | `0x00001818` | `0x00000200` | `0xFFFFFFFF` | `0x00100000` | 2026-12-17 |
| Real hardware, runs 2 to 4 | `0x00000001`, `0x00002324`, `0x00004243` | `0x00000200` | `0xFFFFFFFF` | `0x00100000` | 2026-12-17 |
| Real hardware, runs 5 to 7, the build of modes 16 and 17 | `0x00002425`, `0x00001011`, `0x00000203` | `0x00000200` | `0xFFFFFFFF` | `0x01100000` | 2026-12-23 |
| This emulator | `0x00002930` | `0x00000200` | `0xFFFFFFFF` | `0x01100000` | 2026-12-23 |

On real hardware, in runs 2 to 4, the bar stays for approximately 1 second, and the RTC seconds increase by 1. Thus the next rising edge of the RTC line ends the stop, the same as mode 13. At the wake, the hold register has no RTC request, and the status register shows the line high. The CPSR is User mode with IRQ and FIQ enabled, and no IRQ occurs in the approximately 8 ms with the RTC unmasked. Thus the rising edge that ends the stop does not set the RTC request. A rising edge while the CPU runs sets it (mode 12). Mode 16 gives the cause: the request does not see an edge during a stop. In run 1, the bar goes away almost immediately, and the RTC seconds do not change. The other rows are the same as in runs 2 to 7. Runs 5 to 7 give the RTC line high before the store, and each one wakes after approximately 1 second. Thus run 1 is 1 run of 7, and these results do not give its cause.

This emulator gives the same rows as real hardware, apart from the RTC time in row 1.

From the build of modes 16 and 17, bits 24 to 31 of row 4 are the RTC line before the store (1 = high). Runs 1 to 4 above are from an earlier build, and they have 0 in those bits.

**Mode 16, the RTC request during a stop.** The rows have the form of mode 15, without the RTC line in row 4. Row 3 is the hold register at the first IRQ, at the ACTION wake.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, ACTION after approximately 4 seconds | `0x00001721` | `0x00800200` | `0x00810201` | `0x00100DC1` | 2026-12-23 |
| This emulator, ACTION after approximately 12 seconds | `0x00002942` | `0x00800000` | `0x00810201` | `0x0010225E` | 2026-12-23 |

On real hardware, the stop lasts 4 seconds of RTC time, thus at least three rising edges of the RTC line occur during it. At the first IRQ after the wake, the hold register has ACTION (`0001`) and bit 7 (`0080`, which each mode gives), and no RTC request. The callback acknowledges only the buttons, and the RTC is masked, thus no operation clears the request. Thus a rising edge during a stop does not set the RTC request. With modes 13 and 15: during a stop, a rising edge with the RTC unmasked ends the stop, and it does not set the request. This emulator gives the same row 3. Row 2 and row 4 change with the time that ACTION stays down.

**Modes 20 and 21, the IR line at the start of receive mode.** Each sample holds the `STATUS` bit 12 (high half) and `IRDA_DATA` bit 0 (low half). Row 1 is in the old mode, row 2 is the first sample after the write of `IRDA_MODE`, row 3 is the ticks at /32 to the first idle `IRDA_DATA` (high) and `STATUS` bit (low), and row 4 is the number of changes of each in 200 ms.

| Source | Mode | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|---|
| Real hardware, the first run after a start of the app, two starts | 20 (`0x00`) | `0x00000000` | `0x00000000` | `0xFFFF0012` | `0x00000001` | 2026-12-30 |
| Real hardware, each later run | 20 (`0x00`) | `0x00000000` | `0x00010000` | `0xFFFF0002` or `0xFFFF0003` | `0x00000000` | 2026-12-30 |
| Real hardware, most runs | 21 (`0x0C`) | `0x00000000` | `0x00010000` | `0xFFFF0005` | `0x00000002` | 2026-12-30 |
| Real hardware, a run immediately after a run | 21 (`0x0C`) | `0x00000000` | `0x00010000` | `0xFFFF0002` or `0xFFFF0003` | `0x00000000` | 2026-12-30 |
| This emulator | 20 (`0x00`) | `0x00000001` | `0x00010001` | `0x00020002` | `0x00000000` | 2026-12-30 |
| This emulator | 21 (`0x0C`) | `0x00000001` | `0x00010001` | `0x00020002` | `0x00000000` | 2026-12-30 |

On real hardware, with no IR source near the unit:

- **The `STATUS` bit is idle at the first sample in most runs.** In mode 20, each run after the first run after a start of the app gives row 2 = `0x00010000` and no change. Row 3 is then the time of the first sample of the loop, 2 or 3 ticks.
- **The first run after a start of the app gives a settle of approximately 144 us.** In mode 20, the bit is 0 at the first sample, and it goes to idle after 18 ticks at /32, with one change. Two starts of the app give the same result.
- **With no filter, the bit gives a short transient in most runs.** In mode 21, the bit is idle at the first sample, then 0 for a short time, and then idle again before 5 ticks (approximately 40 us), with two changes. A run immediately after a run gives no transient.
- **`IRDA_DATA` bit 0 is 0 in each run**, in standby and in receive mode, with no carrier. Thus with no carrier it does not give the idle level 1. These runs do not show its value with a carrier.

This emulator gives the idle `STATUS` bit at the first sample in each run, which agrees with the most usual result of mode 20. It does not model the settle of the first run, the transient of mode 21, or `IRDA_DATA` = 0 in standby and receive mode.

**Mode 22, the instructions after an interrupt request.** Row 1 is the Timer1 count at the start of the sequence, row 2 is the number of `ADD`s before the entry of the handler, row 3 is the Timer1 count at the entry, and row 4 is the period.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, approximately half of the runs | `0x0000000B` | `0x00000017` | `0x00000009` | `0x00000010` | 2026-12-30 |
| Real hardware, the other runs | `0x0000000A` | `0x00000016` | `0x00000009` | `0x00000010` | 2026-12-30 |
| This emulator | `0x0000000A` | `0x00000017` | `0x00000008` | `0x00000010` | 2026-12-30 |

- **The phase of the /2 prescaler against the code changes from one run to the next.** Row 1 is 10 or 11 on real hardware, with approximately the same number of runs for each value.
- **The number of `ADD`s follows row 1 one for one.** Row 2 minus row 1 is 12 in each result, on real hardware and in this emulator. The two results agree with one fixed response delay and a phase of the prescaler that is 1 cycle different between them.
- **The response of the CPU to an interrupt.** Each `ADD` takes 1 cycle, thus row 2 gives the time from the expiry to the entry to 1 cycle. This mode needs a model with the cycle of each timer access inside an instruction. A model that advances each timer only after each full instruction counts all the cycles of the enable instruction after the enable, and an `LDR` of the count then gives the value before its fetch. Each of these offsets is 1 to 4 cycles, the same size as the differences of rows 1 to 3. This emulator advances the timers to the cycle of each access (`bus_sync_timers` in `core/src/memory.c`), and the response delay starts at the cycle of the expiry. With that model, row 1 needs a start of Timer1 2 cycles after the enable (`TIMER_START_DELAY_CYCLES` in `core/src/timer.h`). A fit of `INT_RESPONSE_DELAY_CYCLES` and `INT_ENTRY_EXTRA_CYCLES` to this mode, to modes 14 and 17 to 19, and to screen 7 gives 4 and 2. With those values, this emulator gives rows 1 and 2 of this mode in the range of real hardware, and row 3 1 tick under it.

**Mode 17, the FIQ without the kernel.** Rows 1 and 2 are the Timer2 count at the entry of the handler and before the disable, with the handler in the FIQ slot and in FLASH1. Rows 3 and 4 are the same, with the handler in WRAM.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, three runs | `0x000003EB` | `0x000003E1` or `0x000003E2` | `0x000003ED` or `0x000003EF` | `0x000003E6` or `0x000003E8` | 2026-12-23 |
| This emulator | `0x000003EB` | `0x000003E1` | `0x000003EE` | `0x000003E7` | 2026-12-30 |

The Timer2 ticks from the expiry, 1016 - each row:

| | Real hardware | This emulator |
|---|---|---|
| To the entry, handler in FLASH1 | 13 | 13 |
| To the disable, handler in FLASH1 | 22 or 23 | 23 |
| To the entry, handler in WRAM | 9 or 11 | 10 |
| To the disable, handler in WRAM | 16 or 18 | 17 |

With no kernel code, real hardware gets to the entry of the handler 4 to 6 Timer2 ticks after the model of this emulator with no response delay, approximately 8 to 12 CPU cycles. The values above are with the response delay of `core/src/cpu.h`. Through the kernel (mode 14), the difference is 3 to 5 ticks. The time from the entry to the disable is the same on real hardware and in this emulator. Thus the FIQ vector handler of the kernel does not give the difference. It is in the time from the expiry of Timer2 to the first instruction of the handler: the time for the CPU to see the FIQ, the FIQ entry, and the `LDR PC` of the vector at `0x1C`. This mode does not divide those parts.

**Mode 18, the FIQ vector with no load.** The handler is the copy in WRAM. Rows 1 and 2 are with a `B` at the FIQ vector, and rows 3 and 4 with its usual `LDR PC`.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, three runs | `0x000003F1` or `0x000003EE` | `0x000003EA` or `0x000003E7` | `0x000003ED` or `0x000003EF` | `0x000003E6` or `0x000003E8` | 2026-12-24 |
| This emulator | `0x000003EE` | `0x000003E7` | `0x000003EE` | `0x000003E7` | 2026-12-30 |

Each run on real hardware gives one of the two sets of rows. In Timer2 ticks from the expiry, the `B` gives 7 or 10 to the entry, and the `LDR PC` gives 11 or 9. With no response delay, an emulator with the entry at the next instruction gives 4 and 5. With the response of `core/src/cpu.h`, this emulator gives 10 and 10. Thus real hardware is 3 to 6 ticks later than an entry at the next instruction also with no load at the vector, and the load of the vector does not give the difference of mode 17. The time from the entry to the disable is 7 ticks on real hardware and in this emulator.

**Mode 19, the same with an IRQ.** Timer1, its IRQ, and a handler in the IRQ slot. Rows 1 and 2 are the handler in FLASH1, and rows 3 and 4 the copy in WRAM.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, three runs | `0x000003E7` or `0x000003E8` | `0x000003DE` | `0x000003ED` or `0x000003EA` | `0x000003E6` or `0x000003E3` | 2026-12-24 |
| This emulator | `0x000003E7` | `0x000003DE` | `0x000003ED` | `0x000003E6` | 2026-12-30 |

In Timer1 ticks from the expiry, real hardware gets to the entry after 16 or 17 ticks with the handler in FLASH1, and after 11 or 14 in WRAM. With no response delay, an emulator with the entry at the next instruction gives 11 and 8. With the response of `core/src/cpu.h`, this emulator gives 17 and 11. That is 3 to 6 ticks later, the same difference as the FIQ of modes 17 and 18. The time from the entry to the disable is the same on real hardware and in this emulator. With modes 17 and 18: the difference is in each interrupt entry, IRQ and FIQ, before the first instruction of the vector.

**Mode 5, the hold bit of a held button.** Each row is the hold register (high) and the status register (low). Row 1 is at the start, with DOWN down. Row 2 is after the mask of each source and an acknowledge of DOWN. Row 3 is approximately 10 ms later. Row 4 is after the release of DOWN.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, immediately after mode 6 | `0x02800208` | `0x02800208` | `0x02800208` | `0x02800200` | 2026-10-17 |
| Real hardware, after a new start of the app | `0x02800208` | `0x02800208` | `0x02800208` | `0x02800200` | 2026-10-17 |
| This emulator | `0x02800008` | `0x02800008` | `0x02800008` | `0x02800200` | 2026-10-17 |

Each source is masked at the start of both real runs. Mode 6 masks and acknowledges each source at its end, and the startup measurements mask each source. `tools/bench_probe.c` shows an enable register of `0x00000000` at the start of mode 5 in both conditions. On real hardware, DOWN stays down in rows 1 to 3, and its request does not occur, at the press or after an acknowledge. The requests of Timer0 and the RTC (`0280`) occur after the acknowledge at the end of mode 6, with each source masked. Thus a masked Timer0 and a masked RTC record a request, and a masked button that stays down does not. This emulator gives the same result for DOWN.

**Modes 3 and 4, the record of each interrupt.** Mode 3 unmasks ACTION and Timer1, and mode 4 unmasks each button and Timer1. Each row holds the first interrupt (high) and the second interrupt (low): row 1 the Timer1 interrupts before and after the store, row 2 the hold register, row 3 the Timer1 count, and row 4 the phase.

| Source | Row 1 | Row 2 | Row 3 | Row 4 | Date |
|---|---|---|---|---|---|
| Real hardware, mode 3, a short press of ACTION | `0x00000000` | `0x02810001` | `0x03DA03DA` | `0x00010001` | 2026-10-16 |
| Real hardware, mode 4, a short press of ACTION | `0x00010001` | `0x02880008` | `0x03E703E7` | `0x00000000` | 2026-10-16 |
| Real hardware, mode 3, ACTION down for approximately 3 seconds | `0x0000001D` | `0x02810001` | `0x03DA03D9` | `0x00010001` | 2026-10-16 |
| This emulator, mode 3, ACTION down for approximately 0.3 seconds | `0x00000002` | `0x02810001` | `0x03DB03DA` | `0x00010001` | 2026-10-17 |
| This emulator, mode 4, DOWN and ACTION down for approximately 0.3 seconds each | `0x00020002` | `0x02880008` | `0x03E703E7` | `0x00000000` | 2026-10-17 |

In mode 3, the first two interrupts are ACTION, and Timer1 has the count of the store at both. With ACTION down for approximately 3 seconds, the handler counts 29 Timer1 interrupts after the store. Mode 3 masks each source within three instructions after the code of the mode runs again. Thus the code of the mode does not run while ACTION stays down, and the CPU executes only the interrupt handler. In mode 4, the first two interrupts are DOWN, before the store, at the start count of Timer1. That is the press of DOWN that starts the mode. The mode acknowledges DOWN before the unmask, and the request comes back while DOWN stays down.

**Mode 0 with ACTION down for approximately 6 seconds** (real hardware, 2026-10-16): row 1 `0x00000011`, row 2 `0x0001002B`, row 3 `0x38494955`, row 4 `0x02E902E9`. The RTC gives the store at second 38, the first Timer1 interrupt after the store at second 49, and the code of the mode again at second 55. The 43 Timer1 interrupts after the store are approximately 5.5 seconds. Thus the code of the mode runs again only at the release of ACTION. The interrupt before the store in mode 0 is the same effect with DOWN: the mode unmasks DOWN while the press that starts it is still down, and Timer1 expires one time before the code reaches the store.

## Screen 14: the two interrupt-line rates of the RTC

This screen runs at startup, but `bench_probe` does not read its two WRAM slots. The emulator row below comes from a recorded control run.

| Source | Paused (top) | Running (bottom) | Date |
|---|---|---|---|
| Real hardware | `0x00000F3F` | `0x00003D00` | 2026-08-03 |
| This emulator | `0x00000F44` | `0x00003D00` | 2026-08-03 |

Real hardware gave the paused value twice, as `0x0F40` and then `0x0F3F`. Those two values are one tick apart, which is the resolution of this measurement, at 0.026%.

## Screen 15: when does the COM block raise its interrupt?

This screen runs by itself while the device is in the slot, and `bench_probe` does not run it.

### A run with no clear of `COM_STAT2` (real hardware, 2026-10-08)

This run used a form of the screen that does not write `COM_CTRL2` before a capture, with `COM_CTRL1` = 0, 1, 2, 3, 0, 1, 2, 3 for captures 0 to 7. Its rows were: top as now; row 2 Ready and HOLD bit 6; row 3 `COM_STAT2` bits 1 and 2; row 4 `COM_STAT1` bits 0 and 1; row 5 `COM_STAT1` bit 2, the number of changes, and the last sample. Its bit order for "bits before" was `COM_STAT1` bits 0 to 2, `COM_STAT2` bits 0 to 2, and HOLD bit 6. A PS1 memory card screen accessed the slot.

| Capture | `COM_CTRL1` | Top row | Row 4 | Row 5 |
|---|---|---|---|---|
| 0 | 0 | `F0024B0B` | `FFFF0000` | `FFFF0202` |
| 1 | 1 | `F10A4B69` | `007A0000` | `FFFF0D0A` |
| 2 | 2 | `F2124B69` | `00860000` | `FFFF0D12` |
| 3 | 3 | `F31A4B69` | `00870000` | `FFFF0D1A` |
| 4 | 0 | `F4024B69` | `00870000` | `FFFF0D02` |
| 5 | 1 | `F50A4B69` | `00860000` | `FFFF0D0A` |
| 6 | 2 | `F6124B69` | `00860000` | `FFFF0D12` |
| 7 | 3 | `F71A4B69` | `007A0000` | `FFFF0D1A` |

Rows 2 and 3 were `FFFFFFFF` in each capture. A repeated run gave capture 2 again, digit for digit.

What these values give:

- **"Bits before" is `02`, `0A`, `12`, `1A` for `COM_CTRL1` = 0, 1, 2, 3.** `0x08` is `COM_STAT2` bit 0 and `0x10` is `COM_STAT2` bit 1. Thus a read of `COM_STAT2` shows only the bits that `COM_CTRL1` selects, and the bits stay set between accesses. The app read `COM_DATA` before it took the "bits before" sample, thus that read does not clear Ready.
- **`COM_STAT1` bit 0 sets at 122 to 135 ticks (61 to 67us)** after the selection, with each value of `COM_CTRL1`. Capture 0 is the exception: 2 changes only, with no byte. It is probably a different kind of access.
- **HOLD bit 6 never set.** The window was `4B0B` or `4B69`, which is the same sample time as this emulator.

See "What real hardware shows in `COM_STAT2`" in [docs/hardware-notes.md](../docs/hardware-notes.md).

### The screen as it is

The emulator rows below come from a recorded control run, with the model of `COM_STAT2` that the real-hardware run below gives. In that run the PS1 accesses the slot every 20ms: it selects the device, the byte is complete 62us later, it gives no acknowledge, and it releases /SEL 60us after the byte. The first change of a capture is the selection, or the sample after it.

| Source | Captures | Ready | HOLD bit 6 | `COM_STAT2` bit 1 | `INT_INPUT` bit 6 | `COM_STAT1` bit 0 | Release of /SEL | Window | Date |
|---|---|---|---|---|---|---|---|---|---|
| This emulator | 2, 4, 5 | `007D` | `0000` | `0000` | `0000` | `007D` | `00F9` (last change) | `6310` | 2026-10-08 |
| This emulator | 1, 3 | `0085` | `0000` or `001A` | `0000` or `001A` | `0000` | `0085` | `0101` (last change) | `6318` | 2026-10-08 |
| This emulator | 6 (`COM_CTRL1 = 1`) | `006C` | `006C` | `FFFF` | `006C` | `0085` | `00F1` (last change) | `6318` | 2026-10-08 |
| This emulator | 7 (`COM_CTRL1 = 2`) | `FFFF` | `0000` | `0000` | `0000` | `0085` | `0101` (last change) | `6318` | 2026-10-08 |
| Real hardware | 0 | `FFFF` | `0000` | `0000` | `0000` | `FFFF` | `001A` (last change) | `6308` | 2026-10-08 |
| Real hardware | 1 | `0096` | `0000` | `001A` | `0000` | `0096` | `03CA` (last change) | `636E` | 2026-10-08 |
| Real hardware | 2 | `0085` | `0000` | `001A` | `0000` | `009E` | `03D2` (last change) | `6376` | 2026-10-08 |
| Real hardware | 3 | `007D` | `0000` | `0000` | `0000` | `007D` | `03C1` (last change) | `6365` | 2026-10-08 |
| Real hardware | 4 | `0096` | `001A` | `001A` | `0000` | `0096` | `03C9` (last change) | `636D` | 2026-10-08 |
| Real hardware | 5 | `008D` | `0000` | `0000` | `0000` | `008D` | `03C1` (last change) | `6365` | 2026-10-08 |
| Real hardware | 6 (`COM_CTRL1 = 1`) | `007D` | `007D` | `FFFF` | `007D` | `007D` | `03C1` (last change) | `6365` | 2026-10-08 |
| Real hardware | 7 (`COM_CTRL1 = 2`) | `FFFF` | `0000` | `0000` | `0000` | `008E` | `03D2` (last change) | `6365` | 2026-10-08 |

The raw rows of the real-hardware run:

| Capture | Top | Row 2 | Row 3 | Row 4 | Row 5 |
|---|---|---|---|---|---|
| 0 | `F0026308` | `FFFF0000` | `00000000` | `FFFF0000` | `023A001A` |
| 1 | `F102636E` | `00960000` | `001A0000` | `0096001A` | `0E3E03CA` |
| 2 | `F2026376` | `00850000` | `001A0000` | `009E001A` | `0F3E03D2` |
| 3 | `F3026365` | `007D0000` | `00000000` | `007D0000` | `0D3E03C1` |
| 4 | `F402636D` | `0096001A` | `001A0000` | `0096001A` | `0E3E03C9` |
| 5 | `F5026365` | `008D0000` | `00000000` | `008D0000` | `0D3E03C1` |
| 6 | `F6026365` | `007D007D` | `FFFF007D` | `007D0000` | `0D3603C1` |
| 7 | `F7026365` | `FFFF0000` | `00000000` | `008E0000` | `0D3A03D2` |

What these values give:

- **"Bits before" is `02` in each capture.** Thus `COM_CTRL2 = 3` clears both bits of `COM_STAT2`.
- **`INT_COM` sets at the selection** with `COM_CTRL1` = 3 and 2, in the same sample as `COM_STAT2` bit 1, or with a split across two samples (`001A` against `0000`). The first change of an access is the selection: `COM_STAT1` bit 1 clears.
- **With `COM_CTRL1 = 1`, `INT_COM` sets at Ready** (`007D`), and `COM_STAT2` bit 1 never shows.
- **With `COM_CTRL1 = 2`, Ready never shows,** and the byte still sets `COM_STAT1` bit 0 (`008E`).
- **Ready sets 107 to 124 ticks after the selection** (53 to 62us), within one sample of `COM_STAT1` bit 0.
- **The access ends at 961 to 978 ticks** (approximately 485us). The last sample has `COM_STAT1` bit 1 set again (the release) and `COM_STAT1` bit 0 clear.
- **Capture 0 has no byte,** like capture 0 of the run with no clear: the selection and a release 13us later.
- **The window is `6308` to `6376`,** against `6307` in this emulator.

See "What real hardware shows in `COM_STAT2`" in [docs/hardware-notes.md](../docs/hardware-notes.md).

This emulator gives the same pattern as real hardware: `INT_COM` at the selection with `COM_CTRL1` = 3 and 2, `INT_COM` at Ready with `COM_CTRL1 = 1`, and each masked bit never. Times of `001A` against `0000` are one event split across two samples, as on real hardware. See "The resolution" in [README.md](README.md). The release comes sooner here than on real hardware, because the PS1 of the control run releases /SEL 60us after the byte.

## Screens 16 to 18: what does a misaligned load give?

These values are exact. They have no jitter. See "Screens 16 to 18" in [README.md](README.md) for the meaning of each candidate value.

**Real hardware:** 2026-10-13. **This emulator:** a run on 2026-10-13 that read the WRAM result block at `0x540`.

| screen | row | real hardware | this emulator |
|---|---|---|---|
| 16 (`LDR`) | ARM +1 | `11843322` | `11843322` |
| | ARM +3 | `33221184` | `33221184` |
| | Thumb +1 | `11843322` | `11843322` |
| | Thumb +3 | `33221184` | `33221184` |
| 17 (`LDRH`) | ARM +1 | `11000022` | `11000022` |
| | ARM +3 | `33000084` | `33000084` |
| | Thumb +1 | `11000022` | `11000022` |
| | Thumb +3 | `33000084` | `33000084` |
| 18 (`LDRSH`) | ARM +1 | `00000022` | `00000022` |
| | ARM +3 | `FFFFFF84` | `FFFFFF84` |
| | Thumb +1 | `00000022` | `00000022` |
| | Thumb +3 | `FFFFFF84` | `FFFFFF84` |

## Screens 19 to 28: the CPU rules of GBATEK, on real hardware

See "Screens 19 to 28" in [README.md](README.md) for the test of each row, and for the value that GBATEK gives. Screens 24 and 25 are Timer0 ticks. Each other screen gives exact values.

**Real hardware:** 2026-10-16. **This emulator:** a run of `tools/bench_probe.c` on 2026-10-16, after the corrections of the CPU core that these screens confirm. That tool read the WRAM result block at `0x570`.

| screen | row 1 | row 2 | row 3 | row 4 | source |
|---|---|---|---|---|---|
| 19 (`SWP`) | `11843322` | `A1B2C3D4` | `88776655` | `33221184` | Real hardware |
| | `11843322` | `A1B2C3D4` | `88776655` | `33221184` | This emulator |
| 20 (R15 read) | `0C0C0808` | `0C0C0C00` | `00000000` | `00000000` | Real hardware |
| | `0C0C0808` | `0C0C0C00` | `00000000` | `00000000` | This emulator |
| 21 (ARM base in list) | `11111111` | `22222222` | `00000000` | `00000008` | Real hardware |
| | `11111111` | `22222222` | `00000000` | `00000008` | This emulator |
| 22 (Thumb base in list) | `11111111` | `22222222` | `00000000` | `00000008` | Real hardware |
| | `11111111` | `22222222` | `00000000` | `00000008` | This emulator |
| 23 (`PUSH`, misaligned SP) | `11223344` | `00000000` | `00000002` | `11223344` | Real hardware |
| | `11223344` | `00000000` | `00000002` | `11223344` | This emulator |
| 24 (Thumb `MUL` cost) | `000019A3` | `000024A0` | `000019A3` | `000024A0` | Real hardware |
| | `000019A3` | `0000249F` | `000019A3` | `0000249F` | This emulator |
| 25 (`UMULL` cost) | `00002BF2` | `000036EE` | `00002BF2` | `000036EE` | Real hardware |
| | `00002BF2` | `000036EF` | `00002BF2` | `000036EE` | This emulator |
| 26 (empty list) | `0040000C` | `00400001` | `00400006` | `00400001` | Real hardware |
| | `0040000C` | `00400001` | `00400006` | `00400001` | This emulator |
| 27 (misaligned R15) | `0200000E` | `0200000E` | `0200000E` | `0200000E` | Real hardware |
| | `0200000E` | `0200000E` | `0200000E` | `0200000E` | This emulator |
| 28 (undefined instruction) | `00000004` | `00009B10` | `00000002` | `00009B30` | Real hardware |
| | `00000004` | `00009B10` | `00000002` | `00009B30` | This emulator |

Each real-hardware value of screens 19 to 26 and 28 agrees with the value that GBATEK gives. Screen 26 also gives the stored value of R15, which GBATEK does not give: PC+12 for ARM, and PC+6 for Thumb. The timing rows of screens 24 and 25 agree with this emulator to the tick, except for the row that tests the rule.

Screen 27 runs its tests with the traps of screen 29, and its target ends each fetch rule in a known way. Real hardware gives `0200000E` in each row: R15 keeps bit 1, the fetch in FLASH1 gives the halfword in both halves, and the trap catches the undefined word at the target + `0xE`. GBATEK gives `01000008`. A version of screen 27 with no traps and a different target stopped a real unit, with a blank LCD.

This emulator agrees with each real-hardware value of screens 19 to 28. The timing rows of screens 24 and 25 agree within the jitter of 1 tick.

## Screen 29: the probe of a misaligned write to R15

See "Screen 29" in [README.md](README.md) for the meaning of each probe and each row. **Real hardware:** 2026-10-16, a J-110 BIOS. Each probe ran one time. The first table uses the build of two blocks, which was the default build before 2026-10-18. In that build, probes 10 and 11 access the first address after the app. The second table gives probes 10 to 13 in the build of three blocks. The committed build has four blocks (see "Probes 5B to 66").

Probes 6 to 9, E, and 11 give values that depend on the addresses of the code in the build. Real hardware ran those probes on two earlier builds: probes 0 to D on the build before probes E to 11, and probes E to 11 on the build before probes 12 and 13. **This emulator** gives the values below for those same builds, after the corrections of the CPU core. The committed build gives different values for these probes, on real hardware and in this emulator. For example, in the committed build, probes 6 to 9 stop at the undefined target of probe E, which comes after their target.

| probe | real hardware | this emulator |
|---|---|---|
| 0 (control: aligned `MOV PC`) | `00010000 00000008 00000000 00000000` | the same |
| 1 (control: undefined instruction) | `01020000 00000004 60000010 00000000` | the same |
| 2 (control: watchdog) | `02060000 00000004 60000010 00000000` | the same |
| 3 (`LDR` from FLASH1 at +2) | `03010000 84338433 84332211 88776655` | the same |
| 4 (`LDR` from BIOS ROM at +2) | `04010000 04000400 04000004 040001D0` | the same |
| 5 (`LDR` from WRAM at +2) | `05010000 22118433 84332211 88776655` | the same |
| 6 (`MOV PC`, FLASH1 target + 2) | `06040000 000013C2 00000010 00000000` | the same |
| 7 (`LDR PC`, FLASH1) | `07040000 000013C2 00000010 00000000` | the same |
| 8 (`LDMIA {PC}`, FLASH1) | `08040000 000013C2 00000010 00000000` | the same |
| 9 (`BX`, FLASH1) | `09040000 000013C2 00000010 00000000` | the same |
| A (`MOV PC`, WRAM target + 2) | `0A010000 0000000A 00000000 00000000` | the same |
| B (`LDR PC`, WRAM) | `0B010000 0000000A 00000000 00000000` | the same |
| C (`LDMIA {PC}`, WRAM) | `0C010000 0000000A 00000000 00000000` | the same |
| D (`BX`, WRAM) | `0D010000 0000000A 00000000 00000000` | the same |
| E (the fetch rule, FLASH1) | `0E020000 0000000A 20000010 91FFD332` | the same |
| F (the fetch rule, WRAM) | `0F020000 0000000A 20000010 00000000` | the same |
| 10 (aligned `MOV PC` to `0x02004000`) | `10040000 00000004 60000010 00000000` | the same |
| 11 (`LDR` at `0x02004000`) | `11050000 FFFFEB40 60000010 FDFFC628` | the same |
| 14 (the decode of the `MSR` space) | `14010000 00000010 20000010 50000010` | the same |
| 15 (`MSR` with `ASR`, `ROR`, and `RRX`) | `15010000 C0000010 50000010 90000010` | the same |
| 16 (reserved bits, and `MSR #imm` with bits 12 to 15 clear) | `16010000 50000010 50000010 00000000` | the same |
| 17 (`E12FF150`) | `17010000 00000001 EEEEEEEE 00000010` | the same |
| 18 (`E12FFF30`) | `18010000 00000001 EEEEEEEE 00000010` | the same |
| 19 (`E12F0010`) | `19010000 00000000 EEEEEEEE 00000010` | the same |
| 1A (`E12FFF70`) | `1A010000 00000001 EEEEEEEE 00000010` | the same |
| 1B (Supervisor mode: CPSR bits 8 to 23, the bits of the SPSR, and `E16FE120`) | `1B010000 00000000 F00000FF 20000010` | the same |
| 1C (Supervisor mode: three words of `MSR SPSR`) | `1C010000 50000010 50000010 C0000010` | the same |
| 1D (`E120FF10`) | `1D010000 00000001 EEEEEEEE 00000010` | the same |
| 1E (`E12AFF10`) | `1E010000 00000001 EEEEEEEE 00000010` | the same |
| 1F (bit 4 set, bits 12 to 15 not all 1) | `1F010000 00000010 00000010 00000010` | the same |
| 20 (Supervisor mode: mode bit 4 of the SPSR) | `20010000 00000015 00000010 000000D3` | the same |
| 21 (Supervisor mode: mode 03 written to the CPSR) | `21010000 60000093 60000093 60000093` | the same |
| 22 (writes to COUNT of Timer2) | `22010000 00000555 00007FFF 00007FFF` | the same |

Probes 23 to 37, on the same unit, with the committed build, on 2026-12-16. The emulator column is a run of `tools/bench_probe.c` on the same date. This emulator does not model the stop of probes 28 and 29.

| probe | real hardware | this emulator |
|---|---|---|
| 23 (flash control registers) | `23010000 00000003 00000000 0000000E` | the same |
| 24 (`F_WAIT1`, `F_WAIT2`, `F_BANK_VAL`) | `24010000 00000004 00000004 F012FFFF` | the same |
| 25 (timing baseline) | `25010000 00000BB8 00000C81 00000BB9` | `25010000 00000BB9 00000C80 00000BB8` |
| 26 (`F_WAIT2 = 0x20`) | `26010000 00000CB3 00000C80 00000CB2` | the same |
| 27 (`F_WAIT2 = 0x01`) | `27010000 00000BB8 00000C81 00000BB9` | the same |
| 28 (`F_WAIT2` = `02`, `04`, `08`) | `28FF0000 00000000 00000000 00000000`: the device stops | the same |
| 29 (`F_WAIT2` = `10`, `40`, `80`) | `29FF0000 00000000 00000000 00000000`: the device stops | `29010000 0000157C 00000BB9 00000BB9` |
| 2A (`F_WAIT1 = 0x10`) | `2A010000 00000BB8 00000C81 00000BB9` | the same |
| 2B (`F_WAIT1 = 7`) | `2B010000 00000BB9 00000C80 00000BB8` | `2B010000 00000BB8 00000C81 00000BB9` |
| 2C (`STMIB`, `STMDA`, `STMDB`, empty list) | `2C010000 00040040 FFC4FFC0 FFC0FFC0` | the same |
| 2D (`LDMIB`, `LDMDA`, `LDMDB`, empty list) | `2D010000 00040040 FFC4FFC0 FFC0FFC0` | the same |
| 2E (FLASH1 at + 1, + 3, + 2) | `2E010000 11843322 33843384 84338433` | the same |
| 2F (BIOS at + 1, + 3, + 2) | `2F010000 04040000 00040004 04000400` | the same |
| 30 (FLASH2 at + 1, + 2, + 3) | `30010000 11843322 84338433 33843384` | the same |
| 31 (a fetch at `0x040038BA`) | `31020000 00000006 80000010 00000000` | the same |
| 32 (the fetch rule in FLASH2) | `32020000 0000000A 20000010 8BFFAF72` | the same |
| 33 (`STR` after the app) | `33010000 00000000 00000000 00000000` | the same |
| 34 (`LDM` with an abort) | `34050000 00000014 11111111 EEEEEEEE` | the same |
| 35 (Thumb data abort) | `35050000 00000008 60000030 00000000` | the same |
| 36 (Thumb prefetch abort) | `36040000 00000004 60000030 00000000` | the same |
| 37 (Thumb `BX` with bit 1 set) | `37010000 0000000A 00000000 00000000` | the same |

What probes 23 to 37 show:

- **A read of `FLASH_CTRL+4` gives 0, and a read of `F_WAIT1` gives 4.** Neither register gives the last value that software wrote to `FLASH_CTRL+0`, which is 2. A read of `F_WAIT2` also gives 4. The last write of the kernel to `F_WAIT1` and to `F_WAIT2` is 0. Thus a read of these two registers does not give the last value that software wrote to them. These results do not show what the value 4 is.
- **Bit 5 of `F_WAIT2` adds 1 cycle to each read of WRAM and of `F_BANK_VAL`.** Probe 26 gives `0xFA` more ticks for 500 reads: 500 cycles at /2. A FLASH1 fetch does not change. Bit 0 (probe 27), and `F_WAIT1` = `0x10` or `7` (probes 2A and 2B), do not change the timing at `CLK_MODE 7`.
- **A write of some bits of `F_WAIT2` stops the device.** Probe 28 writes `02`, `04`, and `08`, and probe 29 writes `10`, `40`, and `80`. Each probe stops with its result `FF`, and the watchdog does not end it. Thus the CPU does not execute the trap handler either. Each probe writes the rows only at its end, thus these results do not show which bit stops the device.
- **An empty register list transfers R15 and moves the base by `0x40`.** For `STM` and `LDM`, with IB, DA, and DB, the word is at the address of the 16th register of a full list.
- **FLASH2 follows the rule of FLASH1 and BIOS ROM, for a data read and for a fetch.** A read at + 1 gives the aligned word, rotated. A read at + 2 or + 3 gives the halfword at + 2 in both halves, rotated. Probe 32 executes `MOVNE r1,#0x94000002`, which only the halfword in both halves gives: `probe_fetch_pad` is at `0x02003090`, `F_BANK_VAL` puts block 1 of the app in physical block 2, and `0x94000002 - 0x08005090 = 0x8BFFAF72`. A fetch from BIOS ROM with bit 1 set also gives the halfword in both halves (probe 31). Only WRAM gives the aligned word.
- **A store after the end of the app does not cause an abort.** Only a read and a fetch there cause an abort.
- **An `LDM` with writeback that aborts writes the base.** Probe 34 gives r5 = the base + `0x14`, the full length of the list. The load before the abort writes r6, and the aborted load does not write r10. This probe does not have the base in the list.
- **A Thumb abort gives the same LR offsets as the ARM state.** A data abort gives the address of the instruction + 8, and a prefetch abort gives the address + 4. The SPSR holds the T bit.
- **A Thumb `BX` to the ARM state keeps bit 1 of the address**, the same as the ARM `BX` of probe D.

Probes 38 to 3F, on the same unit, on 2026-12-17. Probes 38 to 3D write one bit of `F_WAIT2` each. Probes 3E and 3F time a write to WRAM and a fetch from WRAM, with bit 5 clear and set. This emulator does not model the read values of flash with bits 1, 3, and 6. In the build of probes 53 to 5A, `wait_read_loop` is 0x70 bytes higher than in the build of the run, thus row 2 of probe 3B is 0x70 higher.

| probe | real hardware | this emulator |
|---|---|---|
| 38 (`F_WAIT2 = 0x02`) | `38FF0000 00000000 00000000 00000000`: the device stops | the same |
| 39 (`F_WAIT2 = 0x04`) | `39010000 00000BB8 00000C81 00000BB9` | the same |
| 3A (`F_WAIT2 = 0x08`) | `3AFF0000 00000000 00000000 00000000`: the device stops | the same |
| 3B (`F_WAIT2 = 0x10`) | `3B060000 020041A8 20000010 0000D145`: the watchdog | `3B060000 02004218 20000010 0000D145`, with the build of probes 53 to 5A |
| 3C (`F_WAIT2 = 0x40`) | `3CFF0000 00000000 00000000 00000000`: the device stops | `3C010000 00000BB8 00000C81 00000BB9` |
| 3D (`F_WAIT2 = 0x80`) | `3D010000 00000BB9 00000C80 00000BB8` | `3D010000 00000BB8 00000C81 00000BB9` |
| 3E (WRAM writes, `F_WAIT2` = 0 and `0x20`) | `3E010000 00000ABE 00000BB8 00000000` | the same |
| 3F (WRAM fetches, `F_WAIT2` = 0 and `0x20`) | `3F010000 00000647 00000C87 00000000` | `3F010000 00000647 00000C88 00000000` |

What probes 38 to 3F show:

- **Bits 1, 3, and 6 of `F_WAIT2` each stop the device.** Bits 0, 2, and 7 have no effect on the three loops. The code of each probe and of the trap handler is in FLASH1. Probes 43 to 48 show that the CPU does not stop, and that the read of flash changes.
- **Bit 4 makes the three loops longer than the watchdog.** In probe 3B, the IRQ return address `0x020041A8` is the `LDR` of `wait_read_loop`, and r1 holds the Timer0 count after the FLASH1 loop. Thus the watchdog occurs in the `F_BANK_VAL` loop, after `0xFFFF - 0xD145` = 11962 ticks for the first two loops, against approximately 6200 ticks with no bit. Those rows are relative to a probe target of 0. Probes 40 to 42 measure the rule: 2 more cycles for each ARM fetch from FLASH1 and for each data read of FLASH1.
- **Bit 5 adds 1 cycle to each write to WRAM and to each fetch from WRAM.** Probe 3E gives `0xFA` more ticks for 500 writes, and probe 3F gives the double of the ticks for 400 loops of 8 fetches. With probe 26, bit 5 adds 1 cycle to each access to WRAM, and to each read of `F_BANK_VAL`.

Probes 40 to 48, on the same unit, on 2026-12-17. Probes 40 to 42 measure bit 4 with short loops, and they separate a fetch from FLASH1, a data read of FLASH1, and an access to WRAM. Probes 43 to 48 write bits 1, 3, and 6 from code in WRAM. This emulator models the cost of bits 1, 4, and 6, and not the read values of flash with bits 1, 3, and 6.

| probe | real hardware | this emulator |
|---|---|---|
| 40 (`F_WAIT2 = 0x10`: WRAM reads from FLASH1 code, FLASH1 fetches, WRAM fetches) | `40010000 0000044C 0000063F 0000019C` | the same |
| 41 (the same, `F_WAIT2 = 0`) | `41010000 00000259 00000320 00000197` | the same |
| 42 (FLASH1 reads from WRAM code, `F_WAIT2` = 0 and `0x10`, and WRAM reads with `0x10`) | `42010000 00000191 000001F5 0000015F` | the same |
| 43 (WRAM code, `F_WAIT2 = 0x02`, then 0) | `43010000 00000324 00000193 00000000` | `43010000 00000323 00000194 00000000` |
| 44 (WRAM code, `F_WAIT2 = 0x08`, then 0) | `44010000 00000194 00000193 00000000` | `44010000 00000193 00000194 00000000` |
| 45 (WRAM code, `F_WAIT2 = 0x40`, then 0) | `45010000 00000324 00000194 00000000` | `45010000 00000323 00000194 00000000` |
| 46 (a read of FLASH1 from WRAM code, `F_WAIT2 = 0x02`, then 0) | `46010000 FFFFFFFF 84332211 00000000` | the same |
| 47 (the same, `F_WAIT2 = 0x08`), three runs | `47010000 84932291 84332211 00000000` | `47010000 84932291 84332211 00000000` |
| 48 (the same, `F_WAIT2 = 0x40`) | `48010000 0000FFFF 84332211 00000000` | `48010000 84332211 84332211 00000000` |

Probes 49 to 52, on the same unit, on 2026-12-23. This emulator does not model the read values of flash with bits 3 and 6, thus it gives the data.

| probe | real hardware | this emulator |
|---|---|---|
| 49 (bit 1: `00000000`, `FFFFFFFF`, `55AA55AA`) | `49010000 FFFFFFFF FFFFFFFF FFFFFFFF` | the same |
| 4A (bit 1: `AA55AA55`, `01234567`, `89ABCDEF`) | `4A010000 FFFFFFFF FFFFFFFF FFFFFFFF` | the same |
| 4B (bit 3, the words of 49) | `4B010000 00800080 FFDFFFDF 558A558A` | the same |
| 4C (bit 3, the words of 4A) | `4C010000 AAD5AAD5 018345C7 898BCDCF`, or a trap `02` in approximately half of the runs | `4C010000 AAD5AAD5 018345C7 898BCDCF` |
| 4D (bit 6, the words of 49) | `4D010000 FFFFFFFF FFFFFFFF FFFFFFFF` | `4D010000 00000000 FFFFFFFF 55AA55AA` |
| 4E (bit 6, the words of 4A) | `4E010000 FFFFFFFF FFFFFFFF FFFFFFFF` | `4E010000 AA55AA55 01234567 89ABCDEF` |
| 4F (bit 6, FLASH1 + 0 to + 8) | `4F010000 EEE43A21 FFFFFFFF FFFF0013` | `4F010000 03114353 6A826F82 73824081` |
| 50 (bit 3, FLASH1 + 0 to + 8) | `50010000 03114353 6A026F02 73024001`, or a trap `02` | `50010000 039143D3 6A826F82 73824081`, the rule of probe 58 |
| 51 (bit 6, FLASH2 + 0 to + 8) | `51010000 EEE43A21 FFFFFFFF FFFF0013` | `51010000 0000434D 00000000 00000000` |
| 52 (bit 3, FLASH2 + 0 to + 8) | `52010000 0000434D 00000000 00000000` | the same |

What probes 49 to 52 show:

- **With bit 1, each read of FLASH1 gives `FFFFFFFF`.** Probes 46, 49, and 4A give it for seven words of different data at three addresses.
- **With bit 6, a read of flash gives the ID and calibration area, at the offset in the block.** At + 0 of the app in FLASH1 and of the card in FLASH2, the read gives `EEE43A21`, which is the hardware ID of this unit (`F_SN_HI` at + 2, `F_SN_LO` at + 0). The ID editor gives the same value. At + 8, the read gives `0013` in the low half, at the position of `F_CAL`. At + 4 and at the six pattern words, the read gives `FFFFFFFF`, and probe 48 gives `0000FFFF`. The data does not change any of these values.
- **With bit 3, a read of flash changes only bits 7 and 5 of the low byte of each halfword, and the values depend on the address.** At the pattern words and at the data of probe 3, bit 7 is 1 and bit 5 is 0. At + 0 to + 8 of FLASH1, bit 7 is 0. The data of + 0 to + 8 of FLASH1 and FLASH2 has bit 5 clear in each low byte, thus these probes do not show bit 5 there. These results do not give a rule for each address.
- **A probe with bit 3 sometimes stops with an undefined instruction.** Probes 4C and 50 give the trap `02` in approximately half of the runs, with the same rows `05FFDA40` (or `D5FFDA40`), `60000010`, and `FDFFDC20`, and probe 4B gave no trap. The trap does not depend on the address that the probe reads. Rows 2 and 4 are relative to a probe target that no probe of this run wrote, thus they do not give the address of the trap.

Probes 53 to 5A, and probe 44 again, on the same unit, on 2026-12-24. This emulator does not model the read values of flash with bit 6, thus its scans 53 and 54 see the data of the app, and the numbers of results are large. It gives the rule of bit 3 for FLASH1 (`FLASH_WAIT2_FLASH1_FORCES_BITS` in `core/src/flash.h`). Row 4 of probes 55 and 56 on real hardware is a result of the scan before it, because each of those scans gives only one result.

| probe | real hardware | this emulator |
|---|---|---|
| 53 (a scan of block 0 with bit 6) | `53010000 00000460 00003A21 0002EEE4` | `53010000 00000FFF 00004353 00020311` |
| 54 (a scan of block 1 with bit 6) | `54010000 00000460 00003A21 0002EEE4` | `54010000 00001000 00004070 0002E92D` |
| 55 (a scan of block 0 with bit 3) | `55010000 00000001 00000080 0002EEE4` | `55010000 00000001 00000080 00000000` |
| 56 (a scan of block 1 with bit 3) | `56010000 00000001 00000080 0002EEE4` | `56010000 00000001 00000080 00000000` |
| 58 (the reads of probe 50, no wait), six runs | `58010000 039143D3 6A826F82 73824081`, no trap | `58010000 039143D3 6A826F82 73824081` |
| 59 (the same, a wait of `0x400` loops) | `59010000 039143D3 6A826F82 73824081`, no trap | `59010000 039143D3 6A826F82 73824081` |
| 5A (the same, a wait of `0x40000` loops) | `5A010000 039143D3 6A826F82 73824081`, no trap | `5A010000 039143D3 6A826F82 73824081` |
| 44 again, five runs | `44010000 00000194 00000193 00000000`, no trap | the same |

What probes 53 to 5A show:

- **With bit 6, each block reads the same 8KB region, at the offset in the block.** Scans 53 and 54 give the same number of halfwords that are not `FFFF` (`0x460`, 1120 of 4096), and the same first results: the ID at + 0 and + 2. The data of the block does not change the result. Thus the ID and the calibration are the first words of a separate area of the flash, and that area holds more data. These probes keep only the first 31 results, thus they do not map the area.
- **With bit 3 and each interrupt source masked, a read of flash gives bit 7 = 1 and bit 5 = 0 in the low byte of each halfword, at each offset.** Scans 55 and 56 give one result each: the value `0x0080` from offset 0 to the end of the block. Probe 58 gives the same rule at + 0 to + 8 of the app (`11` to `91`, `53` to `D3`), where probe 50, with the watchdog of Timer1 unmasked, gave bit 7 = 0.
- **With each interrupt source masked, a read with bit 3 gives no trap.** Probes 58 to 5A give no trap in six runs each, with a wait of 0, `0x400`, or `0x40000` loops in WRAM after the read. Probe 44, which sets bit 3 and reads no flash, gives no trap in five runs. Probes 4C and 50 read flash with bit 3 and the watchdog unmasked, and they give the trap in approximately half of the runs. These results do not give the mechanism of the trap, or of the different value of probe 50.

What probes 40 to 48 show:

- **Bit 4 adds 2 cycles to each ARM fetch from FLASH1 and to each data read of FLASH1.** Probe 41 agrees with this emulator, thus it is the baseline. In probe 40, the WRAM read loop, with 5 fetches from FLASH1 in each iteration, takes 22 cycles in place of 12 (`0x44C` ticks for 100 iterations), and the loop of four `MOV`s, with 8 fetches, takes 32 cycles in place of 16 (`0x63F`). The loop in WRAM does not change, apart from the FLASH1 code of the call in the timed part. In probe 42, 100 data reads of FLASH1 from WRAM code take 100 ticks more, 2 cycles for each read. A read of WRAM does not change.
- **Bits 1, 3, and 6 do not stop the CPU.** Each of probes 43 to 45 returns. Thus the stop of probes 38, 3A, and 3C comes from the code in flash.
- **Bits 1 and 6 add 1 cycle to each ARM fetch from WRAM.** Probes 43 and 45 give `0x324` ticks in place of `0x193` for 100 loops of 8 fetches. Bit 3 does not change the time (probe 44). These probes do not access WRAM data.
- **With bit 1, 3, or 6 set, a read of flash does not give the data.** Bit 1 gives `FFFFFFFF`, bit 3 gives `84932291` in each of three runs, and bit 6 gives `0000FFFF`, in place of `84332211`. The read after the write of 0 gives the data. Each probe reads one word, thus these results do not give a rule for each address. `FFFFFFFF` is an ARM instruction with the condition NV, which the CPU does not execute. Thus with bit 1, code in flash, and the trap handler in flash, do not continue.

Probes 5B to 66, in the build of four blocks, on the same unit, on 2026-12-30. The emulator column is a run of `tools/bench_probe.c` on the same date, before the corrections below: the rules of bits 4 and 5, the cost of a data abort, and the writeback of an aborted load. With that correction, this emulator gives `5D010000 00000197 0000032D 00000197` and `5E010000 00000197 00000191 000001F5`, the values of real hardware to 1 tick, and `61010000 0000044D 0000015F 00000000`. It gives the real-hardware values of probes 63 to 66. An empty cell is a probe with no real-hardware run yet.

| probe | real hardware | this emulator |
|---|---|---|
| 5B (`CLK_MODE` 8, `F_WAIT2 = 0x10`: FLASH1 loop, WRAM loop, old mode) | `5B010000 0000063F 0000019C 00000007` | `5B010000 00000640 0000019C 00000007` |
| 5C (the same, `F_WAIT2 = 0`), most runs | `5C010000 00000320` or `00000321`, `00000197 00000007` | `5C010000 00000321 00000197 00000007` |
| 5D (Thumb: FLASH1 with 0 and `0x10`, WRAM with `0x20`) | `5D010000 00000197 0000032C 00000197` | `5D010000 00000197 0000019C 00000328` |
| 5E (Thumb WRAM with 0, FLASH2 reads with 0 and `0x10`) | `5E010000 00000197 00000191 000001F5` | `5E010000 00000197 00000191 00000191` |
| 5F (BIOS ROM reads with 0 and `0x10`) | `5F010000 00000000 00000191 00000191` | `5F010000 00000000 00000191 00000191` |
| 60 (`MOV`, `SWI`, undefined instruction) | `60010000 000000FB 00000385 000003B7` | `60010000 000000FB 00000385 000003B7` |
| 61 (data abort, `LDR` of WRAM) | `61010000 0000044D 0000015F 00000000` | `61010000 000003E9 0000015F 00000000` |
| 62 (the reads of probe 50, the watchdog stopped), in sequence | first `62010000 049143D3 6A826F82 73824081` for a few runs, then one trap `62020000 08000080 60000010 00000260`, then `62010000 04114353 6A026F02 73024001` in each later run | `62010000 049143D3 6A826F82 73824081` |
| 63 (`LDM` with the base in the list, with an abort) | `63050000 02008004 22222222 EEEEEEEE` | `63050000 11111111 22222222 EEEEEEEE` |
| 64 (`LDR` with writeback, with an abort) | `64050000 00000004 EEEEEEEE 00000000` | `64050000 00000000 EEEEEEEE 00000000` |
| 65 (Thumb `LDMIA` with an abort) | `65050000 0000000C 46C046C0 EEEEEEEE` | `65050000 00000000 46C046C0 EEEEEEEE` |
| 66 (Thumb `POP` with an abort) | `66050000 0000000C 46C046C0 EEEEEEEE` | `66050000 00000000 46C046C0 EEEEEEEE` |

What probes 5B to 5F show:

- **At `CLK_MODE 8` with `F_WAIT1 = 0x10`, each loop takes the same Timer0 ticks as at `CLK_MODE 7`.** The loop of four `MOV`s in FLASH1 gives `0x63F` with bit 4 and `0x320` or `0x321` without it, the same as probe 40, and the loop in WRAM gives `0x197` to `0x19C`. Flash gives the data with `F_WAIT2 = 0` at that clock. These probes do not show if Timer0 counts at the clock of the CPU.
- **Bit 4 adds 1 cycle to each halfword of an access to the flash.** A Thumb fetch from FLASH1 takes 2 cycles in place of 1 (probe 5D), and 100 word reads of FLASH2 take 100 ticks more, 2 cycles for each read, the same as FLASH1 in probe 42 (probe 5E). A read of BIOS ROM does not change (probe 5F).
- **Bit 5 does not change a Thumb fetch from WRAM.** Probe 5D gives `0x197` with bit 5, the same as with 0 in probe 5E. Bit 5 adds 1 cycle to an ARM fetch from WRAM (probe 3F).
- **Probe 5C gave three other results, which do not repeat in normal runs.** One run gave `0x13AE` for the loop in WRAM, approximately 4630 ticks more. Runs after rapid presses of DOWN gave row 4 = `00000008`, one trap `05` (`5C050000 00FFFF8C 60000010 00000000`), and one stop of the device. A trap ends the probe before it writes the old `CLK_MODE` and `F_WAIT1` back, thus the next run starts at `CLK_MODE 8`. These results do not give the mechanism of the data abort or of the long loop.

What probe 62 shows:

- **The value of bit 7 with bit 3 is a state that stays from one run to the next.** The first runs give bit 7 = 1 and bit 5 = 0 in the low byte of each halfword, the rule of probe 58. After one trap `02`, each run gives bit 7 = 0 and bit 5 = 0, the value of probe 50 (with the block count `04` of this build). The word at + 0 is then the data of the app.
- **The watchdog interrupt is not necessary for the trap or for bit 7 = 0.** Timer1 is stopped in this probe, and its source stays unmasked. Probes 58 to 5A, with each source masked, gave neither result in 18 runs. These results do not show if the unmasked source is necessary, or which event changes the state.

What probes 63 to 66 show:

- **Each load with writeback that aborts writes the base for the full transfer.** Probe 63 gives r5 = `0x02008004`, the base `0x02007FF0` + `0x14`, also with r5 first in the list. Thus the writeback replaces the word that the `LDM` loaded to the base. Probe 64 gives the base + 4 for a post-indexed `LDR`. Probes 65 and 66 give + `0xC` for a Thumb `LDMIA` and a Thumb `POP` of three registers.
- **The aborted load does not write its register, and each load before it does.** Each probe keeps `EEEEEEEE` in the aborted register, and r6 (probe 63) and r1 (probes 65 and 66) hold the word before the end of the app.

What probes 60 and 61 show:

- **An `SWI` and an undefined instruction take the cycles of this emulator.** Probe 60 gives the same three values on real hardware and in this emulator.
- **A data abort takes 2 cycles more than this emulator gave.** Probe 61 gives `0x44D` in place of `0x3E9` for 100 aborted `LDR`s: 100 ticks at /2, thus 2 cycles for each abort. The `LDR` of WRAM gives the same value. The probe does not divide the 2 cycles between the internal cycle of the `LDR` and the entry. See `DABT_ENTRY_EXTRA_CYCLES` in `core/src/cpu.h`.

The build of four blocks changes some values of the earlier probes in this emulator. Rows 2 and 4 of probe 13 are `0x2000` lower. `F_BANK_FLG` in probe 23 is `0x1E`, and `F_BANK_VAL` in probe 24 is `F0123FFF`. The first word of the app, in probes 4F, 50, 53, and 58 to 5A, has the block count `04` in place of `03`. Each other probe and each mode of screen 13 gives the same values as the build of three blocks, except mode 9, which gives either result of the time of the release.

The same unit, with a build of three blocks, on 2026-10-16. In that build, `0x02004000` is a target in the third block: `MOV r1,PC`, and then `BX r3`.

| probe | real hardware, three blocks | this emulator, three blocks |
|---|---|---|
| 10 (aligned `MOV PC` to `0x02004000`) | `10010000 00000008 00000000 00000000` | the same |
| 11 (`LDR` at `0x02004000`) | `11010000 E1A0E1A0 E1A0100F E12FFF13` | the same |
| 12 (aligned `MOV PC` to `0x02006000`) | `12040000 00000004 60000010 00000000` | the same |
| 13 (`LDR` at `0x02006000`) | `13050000 FFFFCB60 60000010 FDFFA628` | the same |

What these values show:

- **A write of a misaligned address to R15 keeps bit 1, in the ARM state.** `MOV PC`, `LDR PC`, `LDMIA {PC}`, and `BX` all give the same result. In WRAM, the instruction at the target reads R15 as the target + `0xA`. GBATEK says that R15 is always force aligned. Real hardware does not do that.
- **A word read at an address 2 above a word boundary depends on the region.** WRAM gives the aligned word, and the CPU then rotates it, the same as screen 16. FLASH1 and BIOS ROM give the halfword at that address in both halves. The rotation of the CPU does not change that value.
- **An instruction fetch follows the same rule as a data read.** Probe E puts `13A52F01` at the target in FLASH1. Only the halfword `13A5` in both halves gives `MOVNE r1,#0x94000002`, and row 4 is that value minus the target (`0x02002CD0`). Probe F, with the same target in WRAM, executes the aligned word, and r1 stays 0. Thus in FLASH1, a misaligned R15 does not execute the instruction at the aligned target.
- **A fetch or a data read in FLASH1 after the end of the app causes an abort.** Probe 10 makes an aligned jump to `0x02004000`, the first address after the 16KB app. The first fetch causes a prefetch abort, with LR = the target + 4. Probe 11 reads `0x02004000` + 2. The first `LDR` (`0x02002B38`) causes a data abort, and it does not write its destination register: r1 keeps `0x628`, its value before the `LDR`.
- **Probes 6 to 9 are a result of the two rules above.** The CPU executed each duplicated halfword to the end of the app, with bit 1 of R15 set, and it did not branch. The first fetch after the end of the app, at `0x02004002`, caused the prefetch abort.
- **The kernel sends the prefetch abort to its loop with no exit at `0x040001C8`.** Thus a misaligned R15 in FLASH1 stops the device if no handler of the app catches the abort.
- **The abort boundary is the end of the blocks of the app, and not a fixed address.** In the build of two blocks, an access at `0x02004000` causes an abort. In the build of three blocks, the same access executes the target, and the abort moves to `0x02006000`. Probe 11 of the build of three blocks also shows the duplicated halfword (`E1A0E1A0`) in the third block.
- **The decode of `MSR` and `BX` ignores bits that GBATEK gives as fixed.** Probes 14 to 16 show that `MSR` ignores bits 12 to 15, that bits 4 to 11 of the register form are a shift of Rm, and that the CPSR does not keep bits 24 to 27. Probes 17 to 1E show that `cond 0001 0010 xxxx 1111 xxxx 0xx1 Rm` is `BX`, with no link. Probes 1B, 1C, and 20 show the same `MSR` rules for the SPSR, that the CPSR and the SPSR keep only NZCV and the control byte, and that mode bit 4 of the SPSR always reads as 1. Probe 21 shows the same bit of the CPSR: a write of mode 03 in Supervisor mode keeps mode 13. Probes 6 to 9 execute `E12FE12F`, which is `MSR CPSR_fsxc,PC,LSR #2`. That word clears the flags before the abort. See "The decode of MSR and BX" in `docs/hardware-notes.md`.
- **This emulator agrees with each value.** It executes the same words to the same abort address in probes 6 to 9.

## What these values settle

- **`FLASH_CTRL` gets the fast 1-cycle data-access rate of WRAM.** Screen 2 gives a test value that is exactly equal to its control value. It does not get the slow 2-cycle rate.
- **A BIOS opcode fetch follows the ARM and Thumb division of FLASH.** Screen 3 gives a real BIOS ARM helper that is clearly slower than its WRAM copy. Screen 4 gives a real BIOS Thumb helper that is almost equal to its WRAM copy.
- **The measurement method is sound.** Screen 1 gives a ratio of approximately 1.7:1 between ARM and Thumb. The loop overhead and the call overhead dilute the ratio from a pure 2:1 opcode-fetch signal.
- **The 16-bit Timer0 mask correction holds on real hardware.** Screens 3 and 4 give clean, small values. Neither one shows the `0xFFFFxxxx` wraparound artifact.
- **A timer that is armed with period P expires each P+1 ticks.** Screen 6 measures exactly 1 extra tick for each reload, at two different periods, and the extra time is the same absolute value at both. Thus a rate error and a divisor error are not the cause. `core/src/timer.c` has this correction, and three timer values in `tests/cpu_test.c` were corrected with it.
- **The interrupt entry and dispatch cost of this emulator is correct.** Screen 7 gives approximately 98 raw cycles on hardware and here.
- **A write of `period` and `count` to a running timer does not start the period again.** Screens 8, 10, and 11 give 0 added ticks, over IRQ, over FIQ, and with the full dispatch chain of the real transmit handler. Probe 22 of screen 29 gives the reason: `count` ignores writes. Thus the timer continues from its reload at the expiry. These screens do not measure the dispatch cost.
- **The write cost of `IRDA_DATA` is not special.** Screen 9 agrees with this emulator bit for bit. The general 2-cycle "I/O" cost that this emulator gives that register is already correct.
- **Bit 0 of `CLK control` (`0x0B000004`) stops the CPU, and the timers stop with it.** Screen 13 makes that store alone, with no other part of the power-down sequence of the real app. Ten seconds of RTC time passed, and there were zero Timer1 interrupts across those seconds, with Timer1 armed and unmasked for the full time. No quantity of tracing of the real app can give that separation.
- **`CLK control` does not read back the value that software wrote to it.** Screen 13 returns `0x17`, which is the `CLK_MODE` value of the app with the steady bit ORed in. One consequence: this screen cannot answer whether the stop bit clears itself, because there is no readable stop status. The run does show that the CPU started again and continued. Thus the stop does not persist across a wake.
- **Both documented RTC rates are waveform rates, at 1Hz and 4096Hz, with two transitions for each pulse.** Screen 14 gives 256 transitions in 0.031250 seconds while the RTC is paused, and four transitions in exactly 2.000 seconds while it runs.
- **`CLK_MODE 7` really is 3,997,696Hz.** That figure had only ever come from documentation. A screen 14 result of exactly 0.031250 seconds is not possible if the real CPU rate is meaningfully different.
- **A misaligned load gives one rule for each instruction, and the ARM state and the Thumb state agree.** `LDR` rotates the aligned word right by 8 bits for each byte of misalignment. `LDRH` rotates the aligned halfword right by 8 bits in 32 bits, thus the byte below the address goes to bits 24 to 31. `LDRSH` is a sign-extended byte load from the odd address. Screens 16 to 18 give these values.

## Known differences between this emulator and real hardware

- **The paused RTC rate of this emulator is 0.1% under hardware.** Screen 14 gives `0x0F44` here, against `0x0F3F` on hardware. Integer rounding in `RTC_TICK_CYCLES_PAUSED` causes that difference.
- **Bit 6 of `F_WAIT2` changes a read of flash on real hardware, and it has no effect on a read here** (probes 48, 4D to 4F, 51, 53, and 54).
- **With bit 3, this emulator always gives the rule of probe 58.** On real hardware, with the watchdog of the probes unmasked, a read with bit 3 gave a different value at the start of the app, and approximately half of those runs stop with an undefined instruction (probes 4C and 50). No result gives that mechanism, thus this emulator does not model it.
- **The response of the CPU to an interrupt is a fit, and two rows are 1 tick outside the range of real hardware.** Row 4 of mode 14 and row 3 of mode 22 of screen 13 are 1 tick under it. The other 18 rows of modes 14, 17 to 19, and 22 are inside it.
- **Rows 2 and 3 of probes 43 to 45 of screen 29 are 1 tick apart from real hardware.** Each one is a Timer0 count at /2. Probes 43 and 45 give row 3 as `0x193` and `0x194` on real hardware with the same loop, thus 1 tick is inside the jitter of the hardware.
- The remaining differences are 1 tick or less, which is inside the run-to-run jitter of the hardware itself.

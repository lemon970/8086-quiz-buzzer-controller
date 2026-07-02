# 8086 Quiz Buzzer Controller

Seven-player quiz buzzer controller written in 8086 assembly for an 8255/8254 based teaching experiment board.

The program scans player switches, debounces input, locks the first valid answer, detects early violations, drives LEDs and a seven-segment display, and generates buzzer sounds through an 8254 timer output.

## Features

- 7 player inputs: `K0` to `K6`
- Host start switch: `K7`
- Early-answer violation detection before host start
- Stable switch sampling with software debounce
- Deterministic simultaneous-trigger rule: lower-numbered player wins
- LED latch for the selected player
- Seven-segment display for player number
- 8254-generated square wave for success and violation beeps
- Modular source files plus a single-file version for assemblers without reliable `INCLUDE` support

## Hardware Mapping

| Device | Connection |
|---|---|
| 8254 CS | I/O decoder `Y0`, ports `280H-287H` |
| 8254 CLK0 | 1 MHz clock |
| 8254 GATE0 | `+5V` |
| 8254 OUT0 | AND gate input A |
| 8255 CS | I/O decoder `Y1`, ports `288H-28FH` |
| 8255 PA0-PA7 | Switches `K0-K7` |
| 8255 PB0-PB7 | LEDs `L0-L7` |
| 8255 PC0-PC6 | Seven-segment `A-G` |
| 8255 PC7 | AND gate input B, speaker enable |
| AND gate output | Speaker |
| Seven-segment S0 | GND |
| Seven-segment DP | Not connected |

Do not connect `PC7` to the seven-segment decimal point. This project uses `PC7` as the speaker gate.

## Source Layout

```text
src/
  common.inc                 Port addresses and shared constants
  input.inc                  Switch scan, debounce, first-player selection
  output.inc                 8255 init, LED/display output, 8254 beep control
  main.asm                   Modular main program
  quiz_buzzer_singlefile.asm Single-file build for restricted assemblers

tests/
  test_input.asm             Standalone input/priority test
  test_output.asm            Standalone LED/display/speaker test

docs/
  state-machine.md           Runtime state flow
```

## Build Notes

Use `src/main.asm` when the assembler supports `INCLUDE` and all `.inc` files are in the same directory.

Use `src/quiz_buzzer_singlefile.asm` when the experiment environment only accepts one assembly file.

Suggested hardware bring-up order:

1. Assemble and run `tests/test_input.asm` to verify switch scanning and priority.
2. Assemble and run `tests/test_output.asm` to verify LEDs, seven-segment output, and beeps.
3. Assemble and run `src/main.asm` or `src/quiz_buzzer_singlefile.asm`.

## Runtime Behavior

1. Wait until all switches return to inactive state.
2. Wait for host start on `K7`.
3. If any `K0-K6` player switch is active before `K7`, latch violation.
4. After `K7`, scan `K0-K6` until the first stable player input.
5. If multiple player bits are active in the same stable scan, choose the lowest-numbered player.
6. Show the player number, light the corresponding LED, beep, and ignore later input until all switches reset.

## Timing Tuning

The software delays depend on the teaching board and emulator speed. Tune these constants or loop counts if needed:

- `DELAY_DEBOUNCE` in `src/input.inc`
- `DELAY_BEEP_SHORT`, `DELAY_BEEP_LONG`, `DELAY_BEEP_GAP` in `src/output.inc`

Skipped: countdown/interrupt extension. Add it only after the base buzzer flow is demonstrated on the board.

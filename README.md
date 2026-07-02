# 8086 Quiz Buzzer Controller

Seven-player quiz buzzer controller written in 8086 assembly for an 8255/8254/8259 based teaching experiment board.

The final version is a single-file assembly program. It scans player switches, debounces input, locks the first valid answer, detects early violations, runs an IRQ3-driven countdown through the 8259 interrupt controller, drives LEDs and a seven-segment display, and generates buzzer sounds through 8254 timer output.

## Final Source

```text
src/quiz_buzzer_irq3.asm
```

This is the version intended for presentation and GitHub. Earlier split-module versions are not included here because they do not contain the final 8259 countdown implementation.

## Features

- 7 player inputs: `K0` to `K6`
- Host start switch: `K7`
- Early-answer violation detection before host start
- Stable switch sampling with software debounce
- Deterministic simultaneous-trigger rule: lower-numbered player wins
- 8259 `IRQ3` interrupt hook for 1-second countdown
- 8254 counter 0 / counter 2 timing path for countdown ticks
- 8254 counter 1 square wave for speaker tones
- Timeout handling: display `F`, light all LEDs, play timeout alarm
- ESC exit path that restores the original interrupt vector and 8259 mask

## Hardware Mapping

| Device | Connection |
|---|---|
| 8254 CS | I/O decoder `Y0`, ports `280H-287H` |
| 8254 TMR0 | 1 MHz to 1 kHz timing |
| 8254 TMR1 | Speaker tone square wave |
| 8254 TMR2 | 1 kHz to 1 Hz countdown tick, connected to 8259 |
| 8255 CS | I/O decoder `Y1`, ports `288H-28FH` |
| 8255 PA0-PA7 | Switches `K0-K7` |
| 8255 PB0-PB7 | LEDs `L0-L7` |
| 8255 PC0-PC6 | Seven-segment `A-G` |
| 8255 PC7 | Speaker enable gate |
| Main 8259 IRQ3 | 1-second countdown interrupt |

`PC7` is reserved for speaker gating, so it should not be connected to the seven-segment decimal point.

## Runtime Behavior

1. Wait until all switches return to inactive state.
2. Wait for host start on `K7`.
3. If any `K0-K6` player switch is active before `K7`, latch violation.
4. After `K7`, start the IRQ3 countdown and show remaining time.
5. During countdown, scan `K0-K6` until a stable player input appears.
6. If a player answers before timeout, stop countdown, latch the lowest-numbered active player, show the player number and play success tone.
7. If countdown reaches zero first, show `F`, light all LEDs and play timeout tone.
8. Ignore later input until all switches reset.
9. On ESC, stop output and restore the original IRQ3 vector and 8259 interrupt mask.

## Build Notes

Assemble and run:

```text
src/quiz_buzzer_irq3.asm
```

The code assumes a DOS-style 8086 assembly environment with access to `INT 21H` services for interrupt-vector installation and keyboard polling.

## Timing Tuning

The delay loops and timer divisors depend on the board clock and emulator behavior. The main tuning points are:

- `COUNTDOWN_INIT`
- `TMR0_MODE3`, `TMR1_MODE3`, `TMR2_MODE3`
- `DELAY_DEBOUNCE`
- `DELAY_BEEP_SHORT`, `DELAY_BEEP_LONG`, `DELAY_BEEP_GAP`

Skipped: old split-module presentation. Add it back only as an appendix if you need to show development history.

# Resume Positioning

## Project Name

8086 Quiz Buzzer Controller

## One-line Description

An 8086 assembly based seven-player quiz buzzer controller using 8255 parallel I/O, 8254 timer channels and 8259 IRQ3 interrupts for switch scanning, countdown timing, result latching and audio/visual feedback.

## Resume Bullets

- Built a seven-player quiz buzzer state machine in 8086 assembly, covering host-start gating, early-answer violation detection, successful-answer locking, timeout handling and reset flow.
- Programmed 8255 ports for switch input, LED output and seven-segment display, with software debounce and deterministic simultaneous-trigger priority.
- Used 8254 timer channels for both speaker tone generation and countdown timing, separating success, violation and timeout alarm patterns.
- Installed and restored an 8259 `IRQ3` interrupt handler through DOS interrupt-vector services, using the ISR to update countdown state and send EOI while keeping display/audio work in the main loop.

## Interview Talking Points

- Why the final version is a single-file assembly program instead of split modules.
- How `IRQ3` countdown state is shared between the ISR and main loop.
- Why the ISR only updates flags and avoids doing display/audio work directly.
- How `PC7` is reserved as the speaker gate while `PC0-PC6` drive the seven-segment display.
- How early violations, normal answers and timeout results are represented by `RESULT_KIND`.

# Resume Positioning

## Project Name

8086 Quiz Buzzer Controller

## One-line Description

An 8086 assembly based seven-player quiz buzzer controller using 8255 parallel I/O and 8254 timer output for switch scanning, priority locking, LED/display output and buzzer alerts.

## Resume Bullets

- Designed a seven-player quiz buzzer state machine in 8086 assembly, covering host-start gating, early-answer violation detection, result latching and reset flow.
- Implemented 8255 port control for switch input, LED output and seven-segment display, with software debounce and deterministic simultaneous-trigger priority.
- Used 8254 timer mode 3 to generate speaker square waves, separating success and violation alarm patterns through reusable output routines.
- Split the program into input, output and main-control modules, while also providing a single-file assembly build for restricted teaching-board toolchains.

## Interview Talking Points

- Why `PC7` is reserved as the speaker gate instead of the decimal point output.
- Why player switches are checked before the host-start bit in `WAIT_START`.
- How debounce avoids unstable switch reads without adding extra hardware.
- How the project handles simultaneous input deterministically.
- What would change if countdown timeout or interrupt-driven timing were added.

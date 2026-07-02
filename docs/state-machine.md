# State Machine

```text
START
  initialize 8255 and 8254
  install IRQ3 handler through INT 21H
      |
      v
NEW_ROUND
  wait until K0-K7 are all inactive
  clear LEDs, display and speaker gate
  stop countdown
      |
      v
WAIT_START
  scan PA
  if K0-K6 active before K7 -> VIOLATION_DETECTED
  if K7 inactive -> stay here
      |
      v
START_COUNTDOWN
  set TIME_LEFT = COUNTDOWN_INIT
  clear timeout flag
  enable TIMER_ACTIVE
      |
      v
SCAN_PLAYERS
  refresh display if IRQ3 changed TIME_LEFT
  if TIMEOUT_FLAG = 1 -> TIMEOUT_DETECTED
  scan K0-K6
  if no player active -> stay here
      |
      v
SUCCESS_DETECTED
  stop countdown
  choose lowest-numbered active player
  latch result
  light selected LED and host-start LED
  show player number
  success beep
      |
      v
LOCK_RESULT
  ignore later input until all switches reset
  return to NEW_ROUND
```

## Early Violation

```text
WAIT_START
  K0-K6 active before K7
      |
      v
VIOLATION_DETECTED
  stop countdown
  choose lowest-numbered violating player
  latch result
  light only violating player LED
  show player number
  three alarm beeps
      |
      v
LOCK_RESULT
```

## Timeout

```text
IRQ3 TIMER_ISR
  if TIMER_ACTIVE = 1:
    TIME_LEFT--
    TIME_CHANGED = 1
    if TIME_LEFT = 0:
      TIMEOUT_FLAG = 1
      TIMER_ACTIVE = 0
  send EOI to 8259
      |
      v
SCAN_PLAYERS
  detects TIMEOUT_FLAG
      |
      v
TIMEOUT_DETECTED
  stop countdown
  display F
  light all LEDs
  play timeout tone
      |
      v
LOCK_RESULT
```

The interrupt service routine only mutates state and sends EOI. Display refresh and audio feedback stay in the main loop to keep ISR work short.

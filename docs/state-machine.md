# State Machine

```text
NEW_ROUND
  wait until K0-K7 are all inactive
  clear LEDs, display and speaker gate
      |
      v
WAIT_START
  scan PA
  if K0-K6 active -> VIOLATION_DETECTED
  if K7 inactive  -> stay here
      |
      v
SCAN_PLAYERS
  scan K0-K6
  if no player active -> stay here
      |
      v
SUCCESS_DETECTED
  choose lowest-numbered active player
  latch result
  light player LED and host-start LED
  show player number
  success beep
      |
      v
LOCK_RESULT
  ignore later input until all switches reset
  return to NEW_ROUND
```

Early-answer flow:

```text
WAIT_START
  K0-K6 active before K7
      |
      v
VIOLATION_DETECTED
  choose lowest-numbered violating player
  latch result
  light only violating player LED
  show player number
  three alarm beeps
      |
      v
LOCK_RESULT
```

The simultaneous-trigger rule is deterministic: when several player bits are high in one stable scan, `K0` has priority over `K1`, and so on through `K6`.

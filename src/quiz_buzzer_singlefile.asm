;============================================================
; main.asm
; Main state machine and integration for the 7-player quiz buzzer.
;
; Build in the same folder as:
;   common.inc
;   input.inc
;   output.inc
;============================================================

;============================================================
; common.inc
; Shared definitions for the 7-player quiz buzzer experiment.
;
; Hardware mapping:
;   8254 CS -> Y0 (280H-287H)
;   8255 CS -> Y1 (288H-28FH)
;   PA0-PA7 -> K0-K7
;   PB0-PB7 -> L0-L7
;   PC0-PC6 -> seven-segment A-G
;   PC7     -> AND gate input B (speaker enable)
;   8254 CLK0 -> 1MHz, GATE0 -> +5V, OUT0 -> AND gate input A
;   AND gate Y -> speaker
;============================================================

; 8254 ports: CS -> Y0
TMR0        EQU 280H
TMR1        EQU 281H
TMR2        EQU 282H
TMR_CTRL    EQU 283H

; 8255 ports: CS -> Y1
PORTA       EQU 288H
PORTB       EQU 289H
PORTC       EQU 28AH
PPI_CTRL    EQU 28BH

; 8255 mode word: mode 0, PA input, PB output, PC output
PPI_MODE    EQU 90H

PLAYER_MASK EQU 7FH       ; K0-K6
START_MASK  EQU 80H       ; K7 / L7 / PC7 bit value

BLANK_CODE  EQU 0FFH      ; Used by SHOW_DIGIT to blank display


DSEG SEGMENT
    PC_SHADOW   DB 00H
    LED_SHADOW  DB 00H
    RESULT_NUM  DB 00H
    RESULT_MASK DB 00H
    RESULT_KIND DB 00H      ; 0 none, 1 success, 2 violation

    ; Common-cathode seven-segment codes for digits 0..7.
    SEG_TABLE   DB 3FH,06H,5BH,4FH,66H,6DH,7DH,07H
DSEG ENDS

SSEG SEGMENT STACK
    DB 256 DUP(0)
SSEG ENDS

CSEG SEGMENT
    ASSUME CS:CSEG, DS:DSEG, SS:SSEG

START:
    MOV AX, DSEG
    MOV DS, AX

    CALL INIT_HARDWARE

;------------------------------------------------------------
; State 0: a new round is permitted only after all K0-K7
; switches return to the lower inactive position (PA = 00H).
;------------------------------------------------------------
NEW_ROUND:
    CALL WAIT_ALL_ZERO
    CALL CLEAR_OUTPUTS

;------------------------------------------------------------
; State 1: wait for the host to raise K7.
; A player input before K7 is treated as a violation.
; Player bits are checked before K7; if they appear in the same
; stable scan, the deterministic result is violation.
;------------------------------------------------------------
WAIT_START:
    CALL READ_STABLE_PA
    MOV  AH, AL
    AND  AL, PLAYER_MASK
    JNZ  VIOLATION_DETECTED

    TEST AH, START_MASK
    JZ   WAIT_START

    MOV  AL, START_MASK      ; L7: host has started the round
    CALL SET_LED

;------------------------------------------------------------
; State 2: scan K0-K6 until the first stable player input.
;------------------------------------------------------------
SCAN_PLAYERS:
    CALL READ_STABLE_PA
    AND  AL, PLAYER_MASK
    JZ   SCAN_PLAYERS

;------------------------------------------------------------
; State 3A: successful answer. Lock the lowest numbered active
; player if multiple bits are detected in the same scan.
;------------------------------------------------------------
SUCCESS_DETECTED:
    CALL SELECT_FIRST_PLAYER ; BL = number 1..7, BH = LED mask

    MOV RESULT_NUM, BL
    MOV RESULT_MASK, BH
    MOV RESULT_KIND, 01H

    MOV AL, BH
    OR  AL, START_MASK       ; keep L7 on for successful round
    CALL SET_LED

    MOV AL, BL
    CALL SHOW_DIGIT
    CALL BEEP_SUCCESS
    JMP LOCK_RESULT

;------------------------------------------------------------
; State 3B: violation before the host raises K7.
;------------------------------------------------------------
VIOLATION_DETECTED:
    CALL SELECT_FIRST_PLAYER ; AL still contains player bits

    MOV RESULT_NUM, BL
    MOV RESULT_MASK, BH
    MOV RESULT_KIND, 02H

    MOV AL, BH               ; only violating player's LED
    CALL SET_LED

    MOV AL, BL
    CALL SHOW_DIGIT
    CALL BEEP_VIOLATION

;------------------------------------------------------------
; State 4: result is latched. Ignore all new inputs until every
; switch returns to the lower position.
;------------------------------------------------------------
LOCK_RESULT:
    CALL WAIT_ALL_ZERO
    JMP  NEW_ROUND

;------------------------------------------------------------
; Wait until K0-K7 are all inactive.
;------------------------------------------------------------
WAIT_ALL_ZERO PROC NEAR
WAIT_ZERO_LOOP:
    CALL READ_STABLE_PA
    CMP  AL, 00H
    JNE  WAIT_ZERO_LOOP
    RET
WAIT_ALL_ZERO ENDP

; Functional modules are included after the main state machine.
;============================================================
; input.inc
; Input scanning, debounce and first-trigger priority selection.
;
; Public procedures:
;   READ_STABLE_PA       -> AL = stable K0-K7 value
;   SELECT_FIRST_PLAYER  -> input AL bit0-bit6, output BL=1..7,
;                           BH=corresponding LED bit mask
;============================================================

READ_STABLE_PA PROC NEAR
READ_STABLE_AGAIN:
    MOV DX, PORTA
    IN  AL, DX
    MOV AH, AL

    CALL DELAY_DEBOUNCE

    MOV DX, PORTA
    IN  AL, DX
    CMP AL, AH
    JNE READ_STABLE_AGAIN
    RET
READ_STABLE_PA ENDP

; AL must contain at least one active player bit in bit0-bit6.
; If multiple switches become active within one scan period,
; the lower numbered player is selected deterministically:
; K0 > K1 > ... > K6.
SELECT_FIRST_PLAYER PROC NEAR
    MOV BL, 01H           ; player number: 1..7
    MOV BH, 01H           ; LED mask: 01H,02H,...,40H

SELECT_PLAYER_LOOP:
    TEST AL, BH
    JNZ  SELECT_PLAYER_DONE
    INC  BL
    SHL  BH, 1
    CMP  BL, 07H
    JBE  SELECT_PLAYER_LOOP

SELECT_PLAYER_DONE:
    RET
SELECT_FIRST_PLAYER ENDP

; Approximate software delay for switch debounce.
; The actual duration depends on the experiment environment.
; Increase or decrease DEBOUNCE_COUNT after observing the board.
DELAY_DEBOUNCE PROC NEAR
    PUSH CX
    MOV  CX, 3000
DEBOUNCE_LOOP:
    LOOP DEBOUNCE_LOOP
    POP  CX
    RET
DELAY_DEBOUNCE ENDP

;============================================================
; output.inc
; LED display, seven-segment display and 8254 speaker control.
;
; Public procedures:
;   INIT_HARDWARE
;   CLEAR_OUTPUTS
;   SET_LED            input AL = LED mask
;   SHOW_DIGIT         input AL = 0..7, or FFH for blank
;   SPEAKER_ON / SPEAKER_OFF
;   BEEP_SUCCESS       one short beep
;   BEEP_VIOLATION     three alarm beeps
;   DELAY_VISIBLE      visible LED/display test delay
;============================================================

INIT_HARDWARE PROC NEAR
    ; Configure 8255 mode 0: PA input, PB output, PC output.
    MOV DX, PPI_CTRL
    MOV AL, PPI_MODE
    OUT DX, AL

    ; Configure 8254 counter 0, mode 3, binary, LSB then MSB.
    ; CLK0 = 1MHz, N = 1000 => approximately 1kHz square wave.
    MOV DX, TMR_CTRL
    MOV AL, 36H
    OUT DX, AL

    MOV DX, TMR0
    MOV AX, 1000
    OUT DX, AL            ; E8H
    MOV AL, AH
    OUT DX, AL            ; 03H

    CALL CLEAR_OUTPUTS
    RET
INIT_HARDWARE ENDP

CLEAR_OUTPUTS PROC NEAR
    PUSH AX
    PUSH DX

    MOV LED_SHADOW, 00H
    MOV DX, PORTB
    MOV AL, LED_SHADOW
    OUT DX, AL

    MOV PC_SHADOW, 00H
    MOV DX, PORTC
    MOV AL, PC_SHADOW
    OUT DX, AL

    POP DX
    POP AX
    RET
CLEAR_OUTPUTS ENDP

SET_LED PROC NEAR
    PUSH DX
    MOV LED_SHADOW, AL
    MOV DX, PORTB
    OUT DX, AL
    POP DX
    RET
SET_LED ENDP

; AL = 0..7 displays a digit. AL = FFH blanks the display.
; PC7 is preserved because it is used as the speaker enable bit.
SHOW_DIGIT PROC NEAR
    PUSH BX
    PUSH SI
    PUSH DX

    CMP AL, BLANK_CODE
    JE  SHOW_DIGIT_BLANK
    CMP AL, 07H
    JA  SHOW_DIGIT_BLANK

    XOR BH, BH
    MOV BL, AL
    MOV SI, OFFSET SEG_TABLE
    MOV AL, [BX+SI]
    JMP SHORT SHOW_DIGIT_MERGE

SHOW_DIGIT_BLANK:
    MOV AL, 00H

SHOW_DIGIT_MERGE:
    MOV BL, PC_SHADOW
    AND BL, START_MASK     ; preserve PC7 speaker gate
    OR  AL, BL
    MOV PC_SHADOW, AL

    MOV DX, PORTC
    OUT DX, AL

    POP DX
    POP SI
    POP BX
    RET
SHOW_DIGIT ENDP

SPEAKER_ON PROC NEAR
    PUSH AX
    PUSH DX
    OR  PC_SHADOW, START_MASK
    MOV AL, PC_SHADOW
    MOV DX, PORTC
    OUT DX, AL
    POP DX
    POP AX
    RET
SPEAKER_ON ENDP

SPEAKER_OFF PROC NEAR
    PUSH AX
    PUSH DX
    AND PC_SHADOW, PLAYER_MASK
    MOV AL, PC_SHADOW
    MOV DX, PORTC
    OUT DX, AL
    POP DX
    POP AX
    RET
SPEAKER_OFF ENDP

BEEP_SUCCESS PROC NEAR
    CALL SPEAKER_ON
    CALL DELAY_BEEP_LONG
    CALL SPEAKER_OFF
    RET
BEEP_SUCCESS ENDP

BEEP_VIOLATION PROC NEAR
    PUSH CX
    MOV  CX, 3
VIOLATION_BEEP_LOOP:
    CALL SPEAKER_ON
    CALL DELAY_BEEP_SHORT
    CALL SPEAKER_OFF
    CALL DELAY_BEEP_GAP
    LOOP VIOLATION_BEEP_LOOP
    POP  CX
    RET
BEEP_VIOLATION ENDP

; Software delays below control audible duration only.
; Tune the outer counts after testing on the real board.
DELAY_BEEP_SHORT PROC NEAR
    PUSH CX
    PUSH DX
    MOV  DX, 40
DBS_OUTER:
    MOV  CX, 0FFFFH
DBS_INNER:
    LOOP DBS_INNER
    DEC  DX
    JNZ  DBS_OUTER
    POP  DX
    POP  CX
    RET
DELAY_BEEP_SHORT ENDP

DELAY_BEEP_LONG PROC NEAR
    PUSH CX
    PUSH DX
    MOV  DX, 100
DBL_OUTER:
    MOV  CX, 0FFFFH
DBL_INNER:
    LOOP DBL_INNER
    DEC  DX
    JNZ  DBL_OUTER
    POP  DX
    POP  CX
    RET
DELAY_BEEP_LONG ENDP

DELAY_BEEP_GAP PROC NEAR
    PUSH CX
    PUSH DX
    MOV  DX, 40
DBG_OUTER:
    MOV  CX, 0FFFFH
DBG_INNER:
    LOOP DBG_INNER
    DEC  DX
    JNZ  DBG_OUTER
    POP  DX
    POP  CX
    RET
DELAY_BEEP_GAP ENDP

DELAY_VISIBLE PROC NEAR
    PUSH CX
    PUSH DX
    MOV  DX, 80
DV_OUTER:
    MOV  CX, 0FFFFH
DV_INNER:
    LOOP DV_INNER
    DEC  DX
    JNZ  DV_OUTER
    POP  DX
    POP  CX
    RET
DELAY_VISIBLE ENDP


CSEG ENDS
    END START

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
    MOV  DX, 40       ; tuned for a clearly audible beep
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
    MOV  DX, 100      ; tuned for a clearly audible beep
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
    MOV  DX, 40       ; tuned for a clearly audible beep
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
    MOV  DX, 4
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

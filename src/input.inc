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

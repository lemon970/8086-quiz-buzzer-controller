;============================================================
; main.asm
; Main state machine and integration for the 7-player quiz buzzer.
;
; Build in the same folder as:
;   common.inc
;   input.inc
;   output.inc
;============================================================

INCLUDE common.inc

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
INCLUDE input.inc
INCLUDE output.inc

CSEG ENDS
    END START

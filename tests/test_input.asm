;============================================================
; test_input.asm
; Standalone test for input module.
;
; Expected behavior:
; - If K0-K6 are all low, PB mirrors only K7 on L7.
; - If one or more K0-K6 switches are high, PB lights only the
;   lowest-numbered active player LED. This verifies priority.
;============================================================

INCLUDE ..\src\common.inc

DSEG SEGMENT
DSEG ENDS

SSEG SEGMENT STACK
    DB 128 DUP(0)
SSEG ENDS

CSEG SEGMENT
    ASSUME CS:CSEG, DS:DSEG, SS:SSEG

START:
    MOV AX, DSEG
    MOV DS, AX

    MOV DX, PPI_CTRL
    MOV AL, PPI_MODE
    OUT DX, AL

TEST_LOOP:
    CALL READ_STABLE_PA
    MOV  AH, AL
    AND  AL, PLAYER_MASK
    JZ   NO_PLAYER

    CALL SELECT_FIRST_PLAYER
    MOV  AL, BH
    JMP  SHORT WRITE_LED

NO_PLAYER:
    MOV AL, AH
    AND AL, START_MASK

WRITE_LED:
    MOV DX, PORTB
    OUT DX, AL
    JMP TEST_LOOP

INCLUDE ..\src\input.inc

CSEG ENDS
    END START

;============================================================
; test_output.asm
; Standalone test for output module.
;
; Expected behavior in a repeating loop:
; 1. LEDs L0-L7 light one by one.
; 2. Seven-segment display shows 0..7.
; 3. Speaker gives one success beep.
; 4. Speaker gives three violation alarm beeps.
;============================================================

INCLUDE ..\src\common.inc

DSEG SEGMENT
    PC_SHADOW  DB 00H
    LED_SHADOW DB 00H
    SEG_TABLE  DB 3FH,06H,5BH,4FH,66H,6DH,7DH,07H
DSEG ENDS

SSEG SEGMENT STACK
    DB 128 DUP(0)
SSEG ENDS

CSEG SEGMENT
    ASSUME CS:CSEG, DS:DSEG, SS:SSEG

START:
    MOV AX, DSEG
    MOV DS, AX
    CALL INIT_HARDWARE

REPEAT_TEST:
    MOV AL, 01H
LED_TEST_LOOP:
    CALL SET_LED
    CALL DELAY_VISIBLE
    SHL  AL, 1
    JNZ  LED_TEST_LOOP

    MOV AL, 00H
    CALL SET_LED

    MOV BL, 00H
DIGIT_TEST_LOOP:
    MOV AL, BL
    CALL SHOW_DIGIT
    CALL DELAY_VISIBLE
    INC BL
    CMP BL, 08H
    JB  DIGIT_TEST_LOOP

    MOV AL, BLANK_CODE
    CALL SHOW_DIGIT

    CALL BEEP_SUCCESS
    CALL DELAY_VISIBLE
    CALL BEEP_VIOLATION
    CALL DELAY_VISIBLE
    JMP REPEAT_TEST

INCLUDE ..\src\output.inc

CSEG ENDS
    END START

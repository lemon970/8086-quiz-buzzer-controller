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

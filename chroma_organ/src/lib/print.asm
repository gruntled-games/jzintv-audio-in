;; ======================================================================== ;;
;;  print.asm -- text and numbers on BACKTAB, using the GROM's characters.  ;;
;;    PRINTS    R4 = 0-ended string (STRING "TEXT", 0), R3 = BACKTAB address ;;
;;              (BACKTAB + row*20 + col), R2 = format: colour 0-7 (OR       ;;
;;              COLHI for 8-15) plus, in foreground/background mode, a BG_ ;;
;;              colour. Returns R3 after the last character.                ;;
;;    PRNUM     R0 = number 0-65535, R1 = width 1-5 (leading zeros become   ;;
;;              spaces), R3 / R2 as PRINTS. Returns R3 after the number.    ;;
;;  A screen position is BACKTAB + row*20 + col (rows 0-11, columns 0-19).   ;;
;;  In foreground/background mode only GROM cards 0-63 can be shown: ASCII  ;;
;;  32-95 (space, digits, A-Z, punctuation). Lower case needs colour stack  ;;
;;  mode, which also limits GROM cards to foreground colours 0-7.           ;;
;; ======================================================================== ;;
PRINTS      PROC
@@l:    MVI@    R4,     R0
        TSTR    R0
        BEQ     @@done
        SUBI    #32,    R0              ; GROM card = ASCII - 32
        SLL     R0,     2
        SLL     R0,     1
        ADDR    R2,     R0
        MVO@    R0,     R3
        INCR    R3
        B       @@l
@@done: JR      R5
        ENDP

PRNUM       PROC
        PSHR    R5
        MVII    #POW10 + 5, R4          ; R4 = the first power of ten to print
        SUBR    R1,     R4
@@d:    MVI@    R4,     R1              ; R1 = this power
        CLRR    R5                      ; R5 = this digit
@@s:    CMPR    R1,     R0
        BNC     @@pr                    ; R0 < R1 (unsigned)
        SUBR    R1,     R0
        INCR    R5
        B       @@s
@@pr:   TSTR    R5
        BNEQ    @@dig
        CMPI    #1,     R1              ; the last digit is always shown
        BEQ     @@dig
        TSTR    R2                      ; bit 15 of R2 = a digit has been shown
        BMI     @@dig
        MOVR    R2,     R1              ; a leading zero: blank (card 0)
        MVO@    R1,     R3
        INCR    R3
        B       @@nx
@@dig:  TSTR    R2
        BMI     @@f
        ADDI    #$8000, R2
@@f:    MOVR    R5,     R1              ; digit card = 16 + digit
        ADDI    #16,    R1
        SLL     R1,     2
        SLL     R1,     1
        ADDR    R2,     R1
        ANDI    #$7FFF, R1
        MVO@    R1,     R3
        INCR    R3
@@nx:   CMPI    #POW10 + 5, R4
        BLT     @@d
        ANDI    #$7FFF, R2
        PULR    R7
        ENDP
POW10:      DECLE   10000, 1000, 100, 10, 1

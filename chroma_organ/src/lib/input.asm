;; ======================================================================== ;;
;;  input.asm -- hand controllers. Needs hw.asm and core_nc.asm (its RAM).     ;;
;;    READIN    call once a frame. Reads both controllers together and sets ;;
;;              IN_RAW, IN_DISC (0-15, 0 = up, clockwise; $FF = none),      ;;
;;              IN_BTN (bit 0 top, 1 lower left, 2 lower right),            ;;
;;              IN_BTNNEW (buttons pressed since the last call),            ;;
;;              IN_KEY (0-9, 10 CLEAR, 11 ENTER, $FF none) and IN_KEYNEW    ;;
;;              (the key, only on the frame it went down; else $FF).        ;;
;;    READIN1   the same for one controller: R0 = CTL_LEFT or CTL_RIGHT.    ;;
;;    DIRDX / DIRDY: 16-entry tables, step for each disc direction (-4..4). ;;
;;  How the controller works: each reads as one active-low byte. A keypad   ;;
;;  key gives one of 12 exact codes; side buttons set bits 5-7 ($A0, $60,   ;;
;;  $C0); the disc sets bits 0-4 (16 codes). The disc and a button can be   ;;
;;  held together; a key and anything else cannot be told apart reliably.   ;;
;; ======================================================================== ;;

READIN      PROC
        MVI     CTL_LEFT, R0            ; both controllers: active low, so AND = either
        MVI     CTL_RIGHT, R1
        ANDR    R1,     R0
        B       RDECODE
        ENDP

READIN1     PROC
        MOVR    R0,     R1              ; R0 = controller address
        MVI@    R1,     R0
RDECODE:
        COMR    R0
        ANDI    #$FF,   R0
        MVO     R0,     IN_RAW
        MVII    #KEYCODES, R4           ; a keypad key? (12 exact codes)
        CLRR    R1
@@k:    CMP@    R4,     R0
        BEQ     @@key
        INCR    R1
        CMPI    #12,    R1
        BLT     @@k
        MVII    #$FF,   R1
        MVO     R1,     IN_KEY
        MOVR    R0,     R2              ; side buttons
        ANDI    #BTN_MASK, R2
        CLRR    R3
        CMPI    #BTN_TOP, R2
        BNEQ    @@b2
        MVII    #1,     R3
@@b2:   CMPI    #BTN_LLEFT, R2
        BNEQ    @@b3
        MVII    #2,     R3
@@b3:   CMPI    #BTN_LRIGHT, R2
        BNEQ    @@b4
        MVII    #4,     R3
@@b4:   CMPI    #BTN_MASK, R2           ; two buttons at once read as $E0
        BNEQ    @@b5
        MVII    #7,     R3
@@b5:   ANDI    #$1F,   R0              ; the disc
        ADDI    #DISCDIR, R0
        MOVR    R0,     R4
        MVI@    R4,     R0
        MVO     R0,     IN_DISC
        B       @@edge
@@key:  MVO     R1,     IN_KEY
        MVII    #$FF,   R0
        MVO     R0,     IN_DISC
        CLRR    R3
@@edge: MVO     R3,     IN_BTN
        MVI     IN_PREVB, R2            ; buttons newly pressed
        MVO     R3,     IN_PREVB
        COMR    R2
        ANDR    R2,     R3
        MVO     R3,     IN_BTNNEW
        MVI     IN_KEY, R1              ; key newly pressed
        MVI     IN_PREVK, R2
        MVO     R1,     IN_PREVK
        CMPR    R2,     R1
        BEQ     @@same
        MVO     R1,     IN_KEYNEW
        JR      R5
@@same: MVII    #$FF,   R1
        MVO     R1,     IN_KEYNEW
        JR      R5
        ENDP

;; keypad codes in key order 0-9, CLEAR, ENTER
KEYCODES:   DECLE   KP_0, KP_1, KP_2, KP_3, KP_4, KP_5, KP_6, KP_7, KP_8, KP_9, KP_CLEAR, KP_ENTER
;; disc code (low 5 bits) -> direction 0-15 (0 = N, 4 = E, 8 = S, 12 = W), $FF = none
DISCDIR:    DECLE   $FF,   8,   4,   7,   0, $FF,   3, $FF     ; $00-$07
            DECLE    12,  11, $FF, $FF,  15, $FF, $FF, $FF     ; $08-$0F
            DECLE   $FF,   9,   5,   6,   1, $FF,   2, $FF     ; $10-$17
            DECLE    13,  10, $FF, $FF,  14, $FF, $FF, $FF     ; $18-$1F
;; a step for each direction: x right, y down (round(4 sin), -round(4 cos))
DIRDX:      DECLE    0,  2,  3,  4,  4,  4,  3,  2,  0, -2, -3, -4, -4, -4, -3, -2
DIRDY:      DECLE   -4, -4, -3, -2,  0,  2,  3,  4,  4,  4,  3,  2,  0, -2, -3, -4

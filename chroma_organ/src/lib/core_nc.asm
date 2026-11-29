;; ======================================================================== ;;
;;  core_nc.asm -- frame loop, display and graphics for a program that      ;;
;;  takes over from the EXEC.                                               ;;
;;  Needs hw.asm. INCLUDE it after your own code.                           ;;
;;                                                                          ;;
;;  RAM it uses (the rest is the program's):                                ;;
;;    8-bit  $0102-$0115   16-bit $02F0-$0313                               ;;
;;  Routines (all return with JR R5 / PULR R7; flags are not results):      ;;
;;    CORE_INIT     clear RAM, silence, hook the ISR, display off; call it  ;;
;;                  first with R6 already set. Leaves interrupts on.        ;;
;;    WAITFR        wait for the next frame (never returns early)           ;;
;;    WAITN         wait R0 frames                                          ;;
;;    DISPLAYOFF    picture off from the next frame (needed for LOADGRAM)   ;;
;;    DISPLAYON     picture on                                              ;;
;;    LOADGRAM      R4 = source (8 words per card), R0 = first card 0-63,   ;;
;;                  R1 = number of cards. Display must be off.              ;;
;;    QUEUEGRAM     same arguments, but copied by the ISR at the next       ;;
;;                  vblank, display on (at most 4 cards; R0 = 0 if refused) ;;
;;    CLS           BACKTAB = R0 everywhere (0 = blank in either mode)      ;;
;;    HIDEMOBS      all 8 MOBs off (in the shadow)                          ;;
;;  The ISR copies MOBSH (X[8], Y[8], A[8]) to the STIC every frame, saves  ;;
;;  the collision registers in COLSH (then clears them), sets the mode      ;;
;;  (SCRMODE 0 = foreground/background, 1 = colour stack with CSTK0-3),     ;;
;;  the border (BORDER) and counts FRAMES.                                  ;;
;; ======================================================================== ;;

;; ---- RAM (8-bit) ----
TICK        EQU     $0102           ; frames since the main loop last waited
DISPOFF     EQU     $0103           ; non-zero = keep the display off
SCRMODE     EQU     $0104           ; 0 foreground/background, 1 colour stack
BORDER      EQU     $0105           ; border colour 0-15
GQ_N        EQU     $0106           ; GRAM queue: cards still to copy (0 = none)
GQ_CARD     EQU     $0107           ; GRAM queue: first card
IN_RAW      EQU     $0108           ; (input.asm) both controllers ORed, complemented
IN_DISC     EQU     $0109           ; (input.asm) disc direction 0-15 (0 = N, clockwise), $FF none
IN_BTN      EQU     $010A           ; (input.asm) bit 0 top, 1 lower left, 2 lower right
IN_KEY      EQU     $010B           ; (input.asm) keypad 0-9, 10 CLEAR, 11 ENTER, $FF none
IN_KEYNEW   EQU     $010C           ; (input.asm) as IN_KEY, only on the frame it was pressed
IN_BTNNEW   EQU     $010D           ; (input.asm) buttons pressed this frame
IN_PREVK    EQU     $010E
IN_PREVB    EQU     $010F
CSTK0       EQU     $0110           ; colour stack entries 0-3 (colour stack mode)
CSTK1       EQU     $0111
CSTK2       EQU     $0112
CSTK3       EQU     $0113
SFX_T       EQU     $0114           ; (sfx.asm) frames left in this step
SFX_PRI     EQU     $0115           ; (sfx.asm) priority of the playing effect
;; ---- RAM (16-bit) ----
FRAMES      EQU     $02F0           ; counts every frame (wraps at 65536)
GQ_SRC      EQU     $02F1           ; GRAM queue source
MOBSH       EQU     $02F2           ; 24 words: X[0-7], Y[0-7], A[0-7]
MOBSH_X     EQU     MOBSH
MOBSH_Y     EQU     MOBSH + 8
MOBSH_A     EQU     MOBSH + 16
COLSH       EQU     $030A           ; 8 words: last frame's collision bits per MOB
RNDSEED     EQU     $0312           ; (rand.asm)
SFX_PTR     EQU     $0313           ; (sfx.asm)

CORE_INIT   PROC
        DIS                             ; (clear first: the stack is cleared too)
        CLRR    R0
        MVII    #$0102, R4              ; 8-bit RAM
        MVII    #$01F0 - $0102, R1
@@c8:   MVO@    R0,     R4
        DECR    R1
        BNEQ    @@c8
        MVII    #BACKTAB, R4            ; BACKTAB and 16-bit RAM up to the stack
        MOVR    R6,     R1
        SUBI    #BACKTAB, R1
@@c16:  MVO@    R0,     R4
        DECR    R1
        BNEQ    @@c16
        PSHR    R5
        MVII    #PSG_ALO, R4            ; silence: all registers 0, then mixer = all off
        MVII    #14,    R1
@@cp:   MVO@    R0,     R4
        DECR    R1
        BNEQ    @@cp
        MVII    #$3F,   R0
        MVO     R0,     PSG_MIX
        MVII    #1,     R0
        MVO     R0,     DISPOFF
        MVII    #$ACE1, R0
        MVO     R0,     RNDSEED
        MVII    #CORE_ISR, R0
        MVO     R0,     ISRVEC
        SWAP    R0
        NOP                             ; (an interruptible gap for the STIC)
        MVO     R0,     ISRVEC + 1
        EIS
        CALL    WAITFR
        CALL    WAITFR
        PULR    R7
        ENDP

;; The ISR. The EXEC's interrupt entry has saved R0-R5; B EXEC_ISRRET restores
;; them. Everything here runs in the vblank window, so keep it short.
CORE_ISR    PROC
        MVI     DISPOFF, R0
        TSTR    R0
        BNEQ    @@off
        MVO     R0,     STIC_DE         ; display on for this frame
        MVI     SCRMODE, R0
        TSTR    R0
        BNEQ    @@cs
        MVO     R0,     STIC_MODE       ; write: foreground/background mode
        B       @@md
@@cs:   MVI     STIC_MODE, R0           ; read: colour stack mode
        MVII    #CSTK0, R4
        MVII    #STIC_CS0, R5
        MVI@    R4,     R0
        MVO@    R0,     R5
        MVI@    R4,     R0
        MVO@    R0,     R5
        MVI@    R4,     R0
        MVO@    R0,     R5
        MVI@    R4,     R0
        MVO@    R0,     R5
@@md:   MVI     BORDER, R0
        MVO     R0,     STIC_BORD
        MVII    #MOBSH, R4              ; MOB registers from the shadow
        CLRR    R5
        REPEAT  24
        MVI@    R4,     R0
        MVO@    R0,     R5
        ENDR
        MVI     GQ_N,   R1              ; queued GRAM cards
        TSTR    R1
        BEQ     @@off
        MVI     GQ_SRC, R4
        MVI     GQ_CARD, R2             ; (shifts work on R0-R3 only)
        SLL     R2,     2
        SLL     R2,     1
        ADDI    #GRAM,  R2
        MOVR    R2,     R5
@@gq:
        REPEAT  8
        MVI@    R4,     R0
        MVO@    R0,     R5
        ENDR
        DECR    R1
        BNEQ    @@gq
        MVO     R1,     GQ_N
@@off:  MVI     TICK,   R0
        INCR    R0
        MVO     R0,     TICK
        MVI     FRAMES, R0
        INCR    R0
        MVO     R0,     FRAMES
        B       EXEC_ISRRET
        ENDP

;; WAITFR: returns after the next ISR. (A wait which counts owed frames can
;; return at once after a slow step; this one cannot.)
WAITFR      PROC
        MVI     FRAMES, R0
@@w:    CMP     FRAMES, R0
        BEQ     @@w
        CLRR    R0
        MVO     R0,     TICK
        JR      R5
        ENDP

WAITN       PROC                        ; R0 = frames (1-255)
        PSHR    R5
@@l:    PSHR    R0
        CALL    WAITFR
        PULR    R0
        DECR    R0
        BNEQ    @@l
        PULR    R7
        ENDP

DISPLAYOFF  PROC
        PSHR    R5
        MVII    #1,     R0
        MVO     R0,     DISPOFF
        CALL    WAITFR                  ; two real frames: GRAM writes before a real
        CALL    WAITFR                  ; display-off frame are dropped
        PULR    R7
        ENDP

DISPLAYON   PROC
        PSHR    R5
        CLRR    R0
        MVO     R0,     DISPOFF
        CALL    WAITFR
        PULR    R7
        ENDP

;; LOADGRAM: R4 = source, R0 = first card, R1 = cards. Display off.
LOADGRAM    PROC
        PSHR    R5                      ; (R5 becomes the destination pointer)
        SLL     R0,     2               ; R5 = GRAM + card * 8
        SLL     R0,     1
        ADDI    #GRAM,  R0
        MOVR    R0,     R5
@@l:
        REPEAT  8
        MVI@    R4,     R0
        MVO@    R0,     R5
        ENDR
        DECR    R1
        BNEQ    @@l
        PULR    R7
        ENDP

;; QUEUEGRAM: R4 = source, R0 = first card, R1 = cards (1-4). Copied at the
;; next vblank with the display on. Returns R0 = 0 if a copy is still pending.
QUEUEGRAM   PROC
        MVI     GQ_N,   R2
        TSTR    R2
        BEQ     @@ok
        CLRR    R0
        JR      R5
@@ok:   DIS
        MVO     R4,     GQ_SRC
        MVO     R0,     GQ_CARD
        MVO     R1,     GQ_N
        EIS
        MVII    #1,     R0
        JR      R5
        ENDP

CLS         PROC                        ; R0 = the word for every card
        MVII    #BACKTAB, R4
        MVII    #240,   R1
@@l:    MVO@    R0,     R4
        NOP                             ; (long MVO@ runs starve the STIC)
        DECR    R1
        BNEQ    @@l
        JR      R5
        ENDP

HIDEMOBS    PROC
        CLRR    R0
        MVII    #MOBSH, R4
        MVII    #24,    R1
@@l:    MVO@    R0,     R4
        DECR    R1
        BNEQ    @@l
        JR      R5
        ENDP

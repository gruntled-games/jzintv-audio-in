;; ======================================================================== ;;
;;  gg_intro.asm -- the Gruntled Games intro (kit v2), for any game built  ;;
;;  on the toolkit's lib (hw.asm, core.asm, input.asm, rand.asm).          ;;
;;                                                                          ;;
;;  A black screen (GGK_DELAY), the Gruntled Games logo with a brass        ;;
;;  "ta-daa!", the game's main character walking in from the right to the   ;;
;;  star, the star twinkling to a soft music-box chime with "PRESENTS" on   ;;
;;  the last line, then it returns.                                         ;;
;;  Any side button or key skips it at once.                                ;;
;;                                                                          ;;
;;  Call:   CALL GGK_SHOW      once, at power-on, before your title.        ;;
;;  Needs, defined before this file:                                        ;;
;;    GGK_RAM   14 words of 16-bit RAM it may use while it runs (any game   ;;
;;              RAM you set up afterwards will do).                         ;;
;;    GGK_CHAR  the character: 32 words, two walking pictures of 16 rows,   ;;
;;              one byte a word (LOADGRAM's format), facing RIGHT and       ;;
;;              standing on the bottom row. tools/make_character.py writes  ;;
;;              them, with GGK_CHARCOL, from a PNG.                         ;;
;;  Leaves: the display off, all MOBs hidden, the PSG silent, foreground/   ;;
;;    background mode, border black. GRAM cards 0-61 and BACKTAB hold the   ;;
;;    intro: load your own graphics and clear the screen after it.          ;;
;;  Registers: all changed.                                                 ;;
;;  Size: 460 words here, 644 in gg_intro_data.asm, 32 for the character; ;;
;;    each can go in any ROM segment, together or apart.                    ;;
;; ======================================================================== ;;

;; ---- settings: define any of these before this file to change them ----
        IF DEFINED GGK_DELAY = 0
GGK_DELAY   EQU     180             ; frames of black first (1-255; 0 = none): TVs and
        ENDI                        ;  flash carts can take a moment to show a picture
        IF DEFINED GGK_HOLD = 0
GGK_HOLD    EQU     180             ; frames of the logo alone (3 s)
        ENDI
        IF DEFINED GGK_TWINK = 0
GGK_TWINK   EQU     360             ; frames of twinkling (6 s: the chime is written for 360)
        ENDI
        IF DEFINED GGK_SOUND = 0
GGK_SOUND   EQU     1               ; 0 = a silent intro
        ENDI
        IF DEFINED GGK_PRESENTS = 0
GGK_PRESENTS EQU    1               ; 1 = "PRESENTS" on the last line once the star twinkles (v2)
        ENDI
        IF DEFINED GGK_CHARCOL = 0
GGK_CHARCOL EQU     C_WHITE         ; the character's colour (0-15)
        ENDI
        IF DEFINED GGK_CHARSTOP = 0
GGK_CHARSTOP EQU    108             ; where it stops: its left edge, in screen pixels (0-159)
        ENDI
        IF DEFINED GGK_STEP = 0
GGK_STEP    EQU     2               ; frames per pixel of walking (1, 2, 4, 8 ...)
        ENDI
        IF DEFINED GGK_ANIM = 0
GGK_ANIM    EQU     16              ; frames per walking picture (a power of 2)
        ENDI
        IF DEFINED GGK_RAM = 0
        ERR     "gg_intro.asm: define GGK_RAM (14 words of 16-bit RAM) first"
        ENDI

;; ---- fixed layout: GRAM 0-55 the logo, 56-57 the star, 58-61 the character ----
GGK_STARX   EQU     84 + 8          ; the star's MOB position (MOB 0; outline MOBs 1-4)
GGK_STARY   EQU     4 + 8
GGK_CHARY   EQU     24 + 8          ; the character (MOB 5): 16 pixels tall (double-height rows),
                                    ;  its bottom row on screen row 39, just above "Gruntled"
;; RAM
GGK_T1      EQU     GGK_RAM         ; counter
GGK_X       EQU     GGK_RAM + 1     ; the character's X (MOB units)
GGK_CH      EQU     GGK_RAM + 2     ; 3 sound channels x 4: PTR, LEFT, POS, CURVE

;; ======================================================================== ;;
GGK_SHOW PROC
        PSHR    R5
        CALL    HIDEMOBS
        CLRR    R0
        MVO     R0,     SCRMODE
        MVO     R0,     BORDER
        MVO     R0,     GGK_CH          ; (sound: all channels free)
        MVO     R0,     GGK_CH + 4
        MVO     R0,     GGK_CH + 8
        IF GGK_DELAY
        CALL    CLS                     ; black: the display on over an empty screen
        CALL    DISPLAYON               ;  (off, the console shows a plain colour)
        MVII    #GGK_DELAY, R0
        CALL    WAITN
        ENDI
        CALL    GGK_LOAD
        IF GGK_SOUND
        MVII    #$38,   R0              ; tones on, noise off
        MVO     R0,     PSG_MIX
        MVII    #GGK_TA_A, R0           ; "ta-daa!"
        MVII    #GGK_CH, R3
        CALL    GGK_VSET
        MVII    #GGK_TA_B, R0
        MVII    #GGK_CH + 4, R3
        CALL    GGK_VSET
        MVII    #GGK_TA_C, R0
        MVII    #GGK_CH + 8, R3
        CALL    GGK_VSET
        ENDI
        MVII    #GGK_HOLD, R0           ; the logo alone
        MVO     R0,     GGK_T1
@@h:    CALL    GGK_FRAME
        BNEQ    @@x
        MVI     GGK_T1, R0
        DECR    R0
        MVO     R0,     GGK_T1
        BNEQ    @@h
        MVII    #160 + 8, R0            ; the character walks in from the right
        MVO     R0,     GGK_X
        CLRR    R0
        MVO     R0,     GGK_T1
@@w:    CALL    GGK_FRAME
        BNEQ    @@x
        MVI     GGK_T1, R0
        INCR    R0
        MVO     R0,     GGK_T1
        ANDI    #GGK_STEP - 1, R0
        BNEQ    @@s
        MVI     GGK_X,  R0
        DECR    R0
        MVO     R0,     GGK_X
@@s:    CALL    GGK_CHR
        MVI     GGK_X,  R0
        CMPI    #GGK_CHARSTOP + 8, R0
        BGT     @@w
        CLRR    R0                      ; standing
        MVO     R0,     GGK_T1
        CALL    GGK_CHR
        IF GGK_SOUND
        MVII    #GGK_SP_A, R0           ; the chime and its echo
        MVII    #GGK_CH, R3
        CALL    GGK_VSET
        MVII    #GGK_SP_B, R0
        MVII    #GGK_CH + 4, R3
        CALL    GGK_VSET
        ENDI
        IF GGK_PRESENTS
        MVII    #GGK_PRES, R4           ; "PRESENTS", set into the frame's bottom edge
        MVII    #BACKTAB + 11*20 + 5, R5
        MVII    #10,    R1
@@p:    MVI@    R4,     R0
        MVO@    R0,     R5
        DECR    R1
        BNEQ    @@p
        ENDI
        MVII    #GGK_TWINK, R0          ; the star twinkles
        MVO     R0,     GGK_T1
@@t:    CALL    GGK_FRAME
        BNEQ    @@x
        CALL    GGK_TW
        MVI     GGK_T1, R0
        DECR    R0
        MVO     R0,     GGK_T1
        BNEQ    @@t
@@x:    CLRR    R0                      ; silence
        MVO     R0,     PSG_AVOL
        MVO     R0,     PSG_BVOL
        MVO     R0,     PSG_CVOL
        CALL    HIDEMOBS
        CALL    DISPLAYOFF
        PULR    R7
        ENDP

;; GGK_LOAD: the pictures into GRAM, the screen, the MOBs' first state; display on
GGK_LOAD PROC
        PSHR    R5
        CALL    DISPLAYOFF
        CLRR    R0
        CALL    CLS
        MVII    #GGK_LOGO, R4           ; the logo and the star: two rows a word
        MVII    #GRAM,  R5
        MVII    #58*4,  R1
@@g:    MVI@    R4,     R0
        MOVR    R0,     R2
        SWAP    R2
        MVO@    R2,     R5
        MVO@    R0,     R5
        DECR    R1
        BNEQ    @@g
        MVII    #GGK_CHAR, R4           ; the character's two pictures
        MVII    #58,    R0
        MVII    #4,     R1
        CALL    LOADGRAM
        MVII    #GGK_BT, R4             ; the screen: 0 ends; $8000+n skips n cards;
        MVII    #BACKTAB, R5            ;  $4000+n repeats the next word n times; else a card
@@n:    MVI@    R4,     R0
        TSTR    R0
        BEQ     @@m
        BMI     @@sk
        MOVR    R0,     R1
        ANDI    #$4000, R1
        BNEQ    @@rp
        MVO@    R0,     R5
        B       @@n
@@sk:   ANDI    #$FF,   R0
        ADDR    R0,     R5
        B       @@n
@@rp:   ANDI    #$FF,   R0
        MVI@    R4,     R1
@@r:    MVO@    R1,     R5
        DECR    R0
        BNEQ    @@r
        B       @@n
@@m:    MVII    #GGK_MOBT, R4           ; the MOBs (the character hidden till it walks)
        MVII    #MOBSH, R5
        MVII    #24,    R1
@@c:    MVI@    R4,     R0
        MVO@    R0,     R5
        DECR    R1
        BNEQ    @@c
        CALL    DISPLAYON
        PULR    R7
        ENDP

;; GGK_FRAME: the sound, a frame, the controllers. R0 (and Z) non-zero = skip.
GGK_FRAME PROC
        PSHR    R5
        IF GGK_SOUND
        CALL    GGK_SND
        ENDI
        CALL    WAITFR
        CALL    READIN
        MVI     IN_BTNNEW, R0
        TSTR    R0
        BNEQ    @@x
        MVI     IN_KEYNEW, R0
        XORI    #$FF,   R0
@@x:    PULR    R7
        ENDP

;; GGK_CHR: the character's MOB at GGK_X; its picture from GGK_T1 (walking)
GGK_CHR PROC
        MVI     GGK_X,  R0
        ADDI    #MOBX_VIS + MOBX_WIDE, R0
        MVO     R0,     MOBSH_X + 5
        MVI     GGK_T1, R0
        ANDI    #GGK_ANIM, R0           ; picture 58 or 60
        BEQ     @@p
        MVII    #16,    R0
@@p:    ADDI    #58*8 + MOBA_GRAM + (GGK_CHARCOL AND 7) + (GGK_CHARCOL AND 8) * $200, R0
        MVO     R0,     MOBSH_A + 5
        JR      R5
        ENDP

;; GGK_TW: a frame of the twinkle: the star yellow for 8 frames in 32; every 4 frames
;; the two sparkles (MOBs 6-7, GROM '+') jump somewhere around it, or hide
GGK_TW  PROC
        PSHR    R5
        MVI     FRAMES, R0
        ANDI    #$18,   R0
        MVII    #56*8 + MOBA_GRAM + C_WHITE, R1
        CMPI    #8,     R0
        BNEQ    @@c
        DECR    R1                      ; (white - 1 = yellow)
@@c:    MVO     R1,     MOBSH_A
        MVI     FRAMES, R0
        ANDI    #3,     R0
        BNEQ    @@x
        MVII    #6,     R3
@@s:    CALL    RAND                    ; (R0, R1)
        MOVR    R0,     R1
        ANDI    #31,    R1
        ADDI    #GGK_STARX - 10 + MOBX_VIS, R1
        MOVR    R0,     R2
        ANDI    #$0800, R2
        BEQ     @@v
        CLRR    R1                      ; (hidden half the time)
@@v:    MOVR    R3,     R4
        ADDI    #MOBSH_X, R4
        MVO@    R1,     R4
        MOVR    R0,     R1
        SLR     R1,     2
        SLR     R1,     2
        SLR     R1,     1
        ANDI    #31,    R1
        ADDI    #GGK_STARY - 2 + MOBY_Y2, R1
        ADDI    #7,     R4
        MVO@    R1,     R4
        MOVR    R0,     R1
        MVII    #11*8 + C_WHITE, R2     ; GROM '+', white or yellow
        ANDI    #$0400, R1
        BEQ     @@w
        DECR    R2
@@w:    ADDI    #7,     R4
        MVO@    R2,     R4
        INCR    R3
        CMPI    #8,     R3
        BLT     @@s
@@x:    PULR    R7
        ENDP

        IF GGK_SOUND
;; ---- the sound: three channels, each a voice: its volume curve, then notes (period,
;; frames; period 0 = a rest), then $FFFF and where to go on (0 = the end). Period =
;; 111,861 / Hz. The curve: 33 words, the volume (<< 12) for each frame of a note.
;; GGK_VSET: R0 = voice, R3 = channel block: start it (on the next GGK_SND)
GGK_VSET PROC
        PSHR    R5
        MOVR    R0,     R4
        MVI@    R4,     R1              ; the curve
        MVO@    R4,     R3              ; PTR = the first note
        MOVR    R3,     R5
        INCR    R5
        CLRR    R0
        MVO@    R0,     R5              ; LEFT 0: the first note at once
        MVII    #$8000, R0
        MVO@    R0,     R5              ; POS: silent till then
        MVO@    R1,     R5              ; CURVE
        PULR    R7
        ENDP

;; GGK_SND: a frame of the three channels, straight to the PSG
GGK_SND PROC
        PSHR    R5
        MVII    #GGK_CH, R3
        CLRR    R2                      ; channel 0-2
@@c:    MOVR    R3,     R4
        MVI@    R4,     R0              ; PTR (0 = free)
        TSTR    R0
        BEQ     @@sil
        MVI@    R4,     R1              ; LEFT
        DECR    R1
        BPL     @@cont
        MOVR    R0,     R4              ; the next note
@@nx:   MVI@    R4,     R0
        CMPI    #$FFFF, R0
        BNEQ    @@note
        MVI@    R4,     R4              ; the end: go on, or stop
        TSTR    R4
        BNEQ    @@nx
        MVO@    R4,     R3              ; PTR = 0
        B       @@sil
@@note: MVI@    R4,     R1              ; its length
        MVO@    R4,     R3              ; PTR = the note after
        DECR    R1
        MOVR    R3,     R4
        INCR    R4
        MVO@    R1,     R4              ; LEFT
        TSTR    R0
        BEQ     @@rest
        CLRR    R1
        MVO@    R1,     R4              ; POS 0
        MVII    #PSG_ALO, R5            ; the period
        ADDR    R2,     R5
        MVO@    R0,     R5
        SWAP    R0
        ADDI    #3,     R5              ; (PSG_AHI = PSG_ALO + 4)
        MVO@    R0,     R5
        B       @@vol
@@rest: MVII    #$8000, R1
        MVO@    R1,     R4              ; POS: silent
        B       @@vol
@@cont: MOVR    R3,     R5
        INCR    R5
        MVO@    R1,     R5              ; LEFT
@@vol:  MOVR    R3,     R4
        ADDI    #2,     R4
        MVI@    R4,     R1              ; POS
        TSTR    R1
        BMI     @@sil
        CMPI    #32,    R1
        BGE     @@hd
        INCR    R1
        MOVR    R3,     R5
        ADDI    #2,     R5
        MVO@    R1,     R5
@@hd:   MVI@    R4,     R0              ; CURVE
        ADDR    R1,     R0
        MOVR    R0,     R4
        MVI@    R4,     R0
        SWAP    R0
        SLR     R0,     2
        SLR     R0,     2
        B       @@w
@@sil:  CLRR    R0
@@w:    MVII    #PSG_AVOL, R5
        ADDR    R2,     R5
        MVO@    R0,     R5
        ADDI    #4,     R3
        INCR    R2
        CMPI    #3,     R2
        BLT     @@c
        PULR    R7
        ENDP
        ENDI

;; ======================================================================== ;;
;;  CHROMA ORGAN -- a music light show for the Intellivision.               ;;
;;  The cartridge plays its own music (lead on PSG A, bass on PSG B, drums  ;;
;;  on C) and draws pulsing diamonds from it: the lead is the outer shape,  ;;
;;  the bass the inner one, pitch picks the colour. The disc plays notes,   ;;
;;  the side buttons play drums, the keypad changes the show.               ;;
;;                                                                          ;;
;;  How the picture works: foreground/background mode, 20x12 cards. Each    ;;
;;  diamond is split into rings one card wide; a ring boundary runs         ;;
;;  diagonally through its cards, so each card shows two rings, one on each ;;
;;  side of a triangle (GRAM cards 1-8). Every second frame the ring        ;;
;;  colours (RC) become 60 card words (W, one set per quadrant); on the     ;;
;;  other frame FILL copies them to BACKTAB through the layout's table.     ;;
;;  With the patched jzintv's Audio In analyser ($00C0), key 0 also offers  ;;
;;  LINE IN: the left channel drives the outer shape, the right the inner.  ;;
;;  Build: ./build.sh <name>                                                ;;
;; ======================================================================== ;;
        ROMW    16
        CFGVAR  "name" = "Chroma Organ"
        CFGVAR  "short_name" = "Chroma Organ"
        CFGVAR  "year" = 2026

        INCLUDE "hw.asm"

;; ---- RAM, 8-bit (the library owns $0102-$0115) ----
SHAPE   EQU     $0116           ; 0 solid, 1 hole, 2 ring
LAYH    EQU     $0117           ; 0-3: 1, 2, 5, 10 across
LAYV    EQU     $0118           ; 0-3: 1, 2, 3, 6 down
AUTO    EQU     $0119           ; 1 = change shape and layout every two bars
COLMODE EQU     $011A           ; 0 mono, 1 pitch, 2 ripple, 3 rainbow
CONTOUR EQU     $011B           ; 0 diamond, 1 square
STYLE   EQU     $011C           ; tune 0..NSTYLES-1
GAIN    EQU     $011D           ; 1-6
MUSIC   EQU     $011E           ; 1 = the cartridge plays; 0 = jam only; 2 = line in
LBLT    EQU     $011F           ; frames left to show the label
NR      EQU     $0120           ; rings that fill the layout
LAYIDX  EQU     $0121           ; CONTOUR*16 + LAYV*4 + LAYH
A_NOTE  EQU     $0122           ; lead note (MIDI), volume x16
A_VOL   EQU     $0123
B_NOTE  EQU     $0124           ; bass
B_VOL   EQU     $0125
STEPT   EQU     $0126           ; frames to the next 16th-note step
STEP    EQU     $0127           ; 0-15
BAR     EQU     $0128
LDEG    EQU     $0129           ; lead's scale degree 0-13
JAM     EQU     $012A           ; disc direction + 1 being played, 0 none
DLA     EQU     $012B           ; displayed levels x16 (peak with slow fall)
DLB     EQU     $012C
RL      EQU     $012D           ; radii in rings
RR      EQU     $012E
PCA     EQU     $012F           ; pitch class 0-11 of each voice
PCB     EQU     $0130
BFL     EQU     $0131           ; border flash frames
AUTOT   EQU     $0132
HSH     EQU     $0133           ; frames to the next ripple step
MASKA   EQU     $0134           ; colour source index mask ($FF per ring, 0 constant)
MASKB   EQU     $0135
MONA    EQU     $0136           ; mono colours of this tune
MONB    EQU     $0137
TEMPO   EQU     $0138
LDEC    EQU     $0139
BDEC    EQU     $013A
THICK   EQU     $013B           ; ring line thickness
BGCOL   EQU     $013C
TTMR    EQU     $013D
CHORD   EQU     $013E
RBC     EQU     $013F           ; rainbow rotation 0-11
RC      EQU     $0140           ; 16: colour of each ring
HISTA   EQU     $0150           ; 16: ripple history, lead (a ring buffer) ...
HEADA   EQU     $0160           ; ... and the newest entry's index
HISTB   EQU     $0161           ; the same for the bass
HEADB   EQU     $0171
ADDMV   EQU     $0172           ; 15: 0 flat card, 8 triangle (gen.py's ADDM)
TPH     EQU     $0181           ; (TIMING builds) which kind of frame this was
OFFA    EQU     $0182           ; colour source index offset (ripple: HEAD)
OFFB    EQU     $0183
HASAI   EQU     $0184           ; 1 = the Audio In analyser is there (patched jzintv)
LASTBEAT EQU    $0185           ; its beat counter, last seen
;; ---- the Audio In analyser (patched jzintv only; see README) ----
AI_ID   EQU     $00C0           ; $A0D1, then $5F2E
AI_LVLL EQU     $00C4           ; loudness 0-255, left / right
AI_LVLR EQU     $00C5
AI_NOTL EQU     $00C6           ; MIDI note from the zero crossings (0 = none)
AI_NOTR EQU     $00C7
AI_BEAT EQU     $00CC           ; counts beats
;; ---- RAM, 16-bit ($030A-$0311 is free: core_nc.asm keeps no collisions) ----
PA      EQU     $030A           ; colour source address, lead
PB      EQU     $030B           ; and bass
STYP    EQU     $030C           ; this tune's record
FA      EQU     $030D           ; radius factors: NR * GAIN * 8 (lead), * 5 (bass)
FB      EQU     $030E
TMIN    EQU     $030F           ; (TIMING builds) fewest spare 25-cycle loops in a frame
W       EQU     $0314           ; 60 words: W[q*15 + m] (gen.py)
STACK   EQU     $0350           ; 16 words up to $035F

NSTYLES EQU     4

        IF DEFINED TIMING = 0
TIMING  EQU     0               ; 1: measure spare time each frame (TMIN), stack sentinel
        ENDI

;; ---- cartridge header ----
        ORG     $5000
ROMHDR: BIDECLE ZERO
        BIDECLE ZERO
        BIDECLE MAIN
        BIDECLE ZERO
        BIDECLE ONES
        BIDECLE TITLE
        DECLE   $03C0
ZERO:   DECLE   $0000
        DECLE   $0000
ONES:   DECLE   1, 1, 1, 1, 1
TITLE:  BYTE    126, "Chroma Organ", 0

;; ======================================================================== ;;
MAIN    PROC
        MVII    #STACK, R6
        CALL    CORE_INIT
        CALL    GGK_SHOW                ; the Gruntled Games intro (intro/)
        MVII    #TRICARDS, R4
        CLRR    R0
        MVII    #NCARDS, R1
        CALL    LOADGRAM
        CLRR    R0
        MVO     R0,     BORDER
        MVII    #$3C,   R0              ; tones A and B on; C and noise off
        MVO     R0,     PSG_MIX
        MVII    #4,     R0
        MVO     R0,     GAIN
        MVII    #1,     R0
        MVO     R0,     MUSIC
        MVO     R0,     HSH
        MVO     R0,     AUTOT
        MVII    #2,     R0
        MVO     R0,     COLMODE
        MVII    #7,     R0
        MVO     R0,     LDEG
        MVI     AI_ID,  R0              ; the Audio In analyser? (both ID words)
        CMPI    #$A0D1, R0
        BNEQ    @@noai
        MVI     AI_ID + 1, R0
        CMPI    #$5F2E, R0
        BNEQ    @@noai
        MVII    #1,     R0
        MVO     R0,     HASAI
        MVII    #2,     R0              ; start in LINE IN
        MVO     R0,     MUSIC
@@noai: CALL    TITLESCR
        CALL    LOADSTYLE
        CALL    SETLAYOUT
        CLRR    R0
        CALL    CLS
        CALL    STYLELBL
        MVI     HASAI,  R0
        TSTR    R0
        BEQ     @@lbl0
        MVII    #S_LINEIN, R4
        CALL    LABEL
@@lbl0:
    IF TIMING
        MVII    #$FFFF, R0
        MVO     R0,     TMIN
        MVO     R0,     TMIN + 1
        MVII    #$0352, R4              ; stack sentinel above the resting stack
        MVII    #$DEAD, R0
        MVII    #14,    R1
@@sd:   MVO@    R0,     R4
        DECR    R1
        BNEQ    @@sd
    ENDI
@@loop:
    IF TIMING
        CLRR    R1                      ; count 25-cycle loops until the frame ends
        MVI     FRAMES, R0
@@sp:   INCR    R1
        CMP     FRAMES, R0
        BEQ     @@sp
        MVII    #TMIN,  R2              ; TMIN after a FILL frame, TMIN+1 after RINGS/BUILDW
        MVI     TPH,    R0
        ADDR    R0,     R2
        CMP@    R2,     R1
        BC      @@tm
        MVO@    R1,     R2
@@tm:   CLRR    R0
        MVO     R0,     TICK
    ELSE
        CALL    WAITFR
    ENDI
        MVI     FRAMES, R0
        SARC    R0,     1
        BC      @@odd
        CALL    FILL                    ; even frames: picture (starts ahead of the beam)
    IF TIMING
        CLRR    R0
        MVO     R0,     TPH
    ENDI
        B       @@com
@@odd:  CALL    RINGS                   ; odd frames: next picture's card words
        CALL    BUILDW
    IF TIMING
        MVII    #1,     R0
        MVO     R0,     TPH
    ENDI
@@com:  CALL    INPUT
        CALL    KEYS
        CALL    MUSIC_F
        CALL    SFX_STEP
        CALL    LBLTICK
        B       @@loop
        ENDP

;; ---- title and key guide; any key, the disc or a button (or 8 s) starts ----
TITLESCR PROC
        PSHR    R5
        CLRR    R0
        CALL    CLS
        MVII    #TXT,   R1
@@t:    MVI@    R1,     R3              ; table: position, colour, string
        TSTR    R3
        BEQ     @@bar
        INCR    R1
        MVI@    R1,     R2
        INCR    R1
        MVI@    R1,     R4
        INCR    R1
        PSHR    R1
        CALL    PRINTS
        PULR    R1
        B       @@t
@@bar:  MVII    #BACKTAB + 1*20 + 4, R4 ; two rainbow bars
        MVII    #BACKTAB + 10*20 + 4, R5
        MVII    #HUE,   R2
        MVII    #12,    R1
@@b:    MVI@    R2,     R0
        INCR    R2
        ADDI    #BGW0,  R0
        MOVR    R0,     R3
        MVI@    R3,     R0
        MVO@    R0,     R4
        MVO@    R0,     R5
        DECR    R1
        BNEQ    @@b
        CALL    DISPLAYON
        MVII    #240,   R0
        MVO     R0,     TTMR
@@w:    CALL    WAITFR
        CALL    READIN
        MVI     IN_KEYNEW, R0
        CMPI    #$FF,   R0
        BNEQ    @@go
        MVI     IN_BTNNEW, R0
        TSTR    R0
        BNEQ    @@go
        MVI     IN_DISC, R0
        CMPI    #$FF,   R0
        BNEQ    @@go
        MVI     FRAMES, R0
        ANDI    #1,     R0
        BNEQ    @@w
        MVI     TTMR,   R0
        DECR    R0
        MVO     R0,     TTMR
        BNEQ    @@w
@@go:   MVI     FRAMES, R0
        XOR     RNDSEED, R0
        BNEQ    @@s
        INCR    R0
@@s:    MVO     R0,     RNDSEED
        PULR    R7
        ENDP

;; ---- INPUT: READIN, but skipped while nothing is (or was) pressed ----
INPUT   PROC
        MVI     CTL_LEFT, R0
        AND     CTL_RIGHT, R0
        COMR    R0
        ANDI    #$FF,   R0
        BNEQ    @@rd
        CMP     IN_RAW, R0              ; still nothing
        BNEQ    @@rd
        MVII    #$FF,   R0
        MVO     R0,     IN_KEYNEW
        CLRR    R0
        MVO     R0,     IN_BTNNEW
        JR      R5
@@rd:   B       READIN
        ENDP

;; ---- the tune's record: STYP and the fields kept in RAM ----
LOADSTYLE PROC
        MVI     STYLE,  R1
        ADDI    #STYTAB, R1
        MVI@    R1,     R4
        MVO     R4,     STYP
        MVI@    R4,     R0              ; 0 tempo
        MVO     R0,     TEMPO
        MVI     STYP,   R4
        ADDI    #9,     R4
        MVI@    R4,     R0              ; 9 lead decay
        MVO     R0,     LDEC
        MVI@    R4,     R0              ; 10 bass decay
        MVO     R0,     BDEC
        MVI@    R4,     R0              ; 11, 12 mono colours
        MVO     R0,     MONA
        MVI@    R4,     R0
        MVO     R0,     MONB
        CLRR    R0
        MVO     R0,     BAR
        MVO     R0,     STEP
        MVII    #1,     R0
        MVO     R0,     STEPT
        JR      R5
        ENDP

;; STYF: R0 = field number -> R0 = this tune's field (R4 changed)
STYF    PROC
        MVI     STYP,   R4
        ADDR    R0,     R4
        MVI@    R4,     R0
        JR      R5
        ENDP

SETLAYOUT PROC
        MVI     CONTOUR, R0
        SLL     R0,     2
        ADD     LAYV,   R0
        SLL     R0,     2
        ADD     LAYH,   R0
        MVO     R0,     LAYIDX
        ADDI    #NRTAB, R0
        MOVR    R0,     R1
        MVI@    R1,     R0
        MVO     R0,     NR
        MVII    #1,     R1
        CMPI    #8,     R0
        BLE     @@t
        INCR    R1
@@t:    MVO     R1,     THICK
        MOVR    R0,     R1              ; FA = NR * GAIN * 8, FB = NR * GAIN * 5
        CLRR    R0
        MVI     GAIN,   R2
@@g:    ADDR    R1,     R0
        DECR    R2
        BNEQ    @@g
        MOVR    R0,     R1
        SLL     R0,     2
        ADDR    R1,     R0
        MVO     R0,     FB
        ADDR    R1,     R0
        ADDR    R1,     R0
        ADDR    R1,     R0
        MVO     R0,     FA
        JR      R5
        ENDP

;; ======================================================================== ;;
;;  RINGS: radii from the levels, then RC[0..15], the colour of each ring.  ;;
;; ======================================================================== ;;
RINGS   PROC
        PSHR    R5
        MVI     DLA,    R0
        MVI     FA,     R1
        CALL    RADIUS
        MVO     R0,     RL
        MVI     DLB,    R0
        MVI     FB,     R1
        CALL    RADIUS
        MVO     R0,     RR
        MVI     COLMODE, R1
        MVI     PCA,    R2
        MVII    #MONA,  R3
        MVII    #HISTA, R4
        CALL    CSRC1
        MVO     R0,     PA
        MVO     R1,     OFFA
        MVO     R2,     MASKA
        MVI     COLMODE, R1
        MVI     PCB,    R2
        MVII    #MONB,  R3
        MVII    #HISTB, R4
        CALL    CSRC1
        MVO     R0,     PB
        MVO     R1,     OFFB
        MVO     R2,     MASKB
        MVII    #RC,    R4
        CLRR    R1                      ; R1 = ring m
        MVI     SHAPE,  R0
        CMPI    #1,     R0
        BEQ     @@hole
        CMPI    #2,     R0
        BEQ     @@ring
;; solid: inside the bass radius = bass, then lead, then background
@@sl:   MVI     RR,     R2
        CMPR    R2,     R1
        BLT     @@sb
        MVI     RL,     R2
        CMPR    R2,     R1
        BLT     @@sa
        MVI     BGCOL,  R0
        B       @@ss
@@sb:   MOVR    R1,     R3
        AND     MASKB,  R3
        ADD     PB,     R3
        MVI@    R3,     R0
        B       @@ss
@@sa:   MOVR    R1,     R3
        AND     MASKA,  R3
        ADD     PA,     R3
        MVI@    R3,     R0
@@ss:   MVO@    R0,     R4
        INCR    R1
        CMPI    #16,    R1
        BLT     @@sl
        PULR    R7
;; hole: the bass cuts a hole in the lead's shape
@@hole: MVI     RR,     R2
        CMPR    R2,     R1
        BLT     @@hbg
        MVI     RL,     R2
        CMPR    R2,     R1
        BLT     @@ha
@@hbg:  MVI     BGCOL,  R0
        B       @@hs
@@ha:   MOVR    R1,     R3
        AND     MASKA,  R3
        ADD     PA,     R3
        MVI@    R3,     R0
@@hs:   MVO@    R0,     R4
        INCR    R1
        CMPI    #16,    R1
        BLT     @@hole
        PULR    R7
;; ring: an outline THICK rings wide at each radius
@@ring: MVI     RL,     R2
        CMPR    R2,     R1
        BGE     @@rb
        MOVR    R1,     R0
        ADD     THICK,  R0
        CMPR    R2,     R0
        BLT     @@rb
        MOVR    R1,     R3
        ADD     OFFA,   R3
        AND     MASKA,  R3
        ADD     PA,     R3
        MVI@    R3,     R0
        B       @@rs
@@rb:   MVI     RR,     R2
        CMPR    R2,     R1
        BGE     @@rbg
        MOVR    R1,     R0
        ADD     THICK,  R0
        CMPR    R2,     R0
        BLT     @@rbg
        MOVR    R1,     R3
        ADD     OFFB,   R3
        AND     MASKB,  R3
        ADD     PB,     R3
        MVI@    R3,     R0
        B       @@rs
@@rbg:  MVI     BGCOL,  R0
@@rs:   MVO@    R0,     R4
        INCR    R1
        CMPI    #16,    R1
        BLT     @@ring
        PULR    R7
        ENDP

;; RADIUS: R0 = level x16, R1 = this voice's factor (FA or FB) -> R0 = rings:
;; (level^2 / 16) * factor / 512, at least 1 when audible, at most NR
RADIUS  PROC
        SLR     R0,     2
        SLR     R0,     2
        TSTR    R0
        BEQ     @@z
        ADDI    #SQ16,  R0
        MOVR    R0,     R2
        MVI@    R2,     R2              ; R2 = level^2 / 16
        CLRR    R0
        TSTR    R2
        BEQ     @@m
@@a:    ADDR    R1,     R0
        DECR    R2
        BNEQ    @@a
@@m:    SWAP    R0                      ; / 512
        ANDI    #$FF,   R0
        SLR     R0,     1
        TSTR    R0
        BNEQ    @@nz
        INCR    R0
@@nz:   MVI     NR,     R2
        CMPR    R2,     R0
        BLE     @@z
        MOVR    R2,     R0
@@z:    JR      R5
        ENDP
SQ16:   DECLE   0, 0, 0, 0, 1, 1, 2, 3, 4, 5, 6, 7, 9, 10, 12, 14

;; CSRC1: R1 = colour mode, R2 = pitch class, R3 = mono colour's address,
;; R4 = ripple history -> R0 = colour source address, R1 = offset, R2 = mask:
;; ring m's colour is at R0 + ((m + R1) AND R2)
CSRC1   PROC
        TSTR    R1
        BNEQ    @@1
        MOVR    R3,     R0              ; mono
        CLRR    R2
        JR      R5
@@1:    CMPI    #1,     R1
        BNEQ    @@2
        MOVR    R2,     R0              ; pitch
        ADDI    #HUE,   R0
        CLRR    R1
        CLRR    R2
        JR      R5
@@2:    CMPI    #2,     R1
        BNEQ    @@3
        MOVR    R4,     R0              ; ripple: newest in the middle
        ADDI    #16,    R4
        MVI@    R4,     R1              ; the head index
        MVII    #15,    R2
        JR      R5
@@3:    MVI     RBC,    R0              ; rainbow: hue steps outward and turns
        ADDR    R2,     R0
        ADDI    #HUE2,  R0
        CLRR    R1
        MVII    #$FF,   R2
        JR      R5
        ENDP

;; ======================================================================== ;;
;;  BUILDW: ring colours -> card words W (one set per quadrant)             ;;
;; ======================================================================== ;;
BUILDW  PROC
        PSHR    R5
        MVI     CONTOUR, R0
        TSTR    R0
        BNEQ    @@sq
        MVII    #RC,    R4
        MVII    #W,     R5
        MVII    #ADDMV, R1
        MVI@    R4,     R2              ; R2 = inner ring's colour, R3 = outer's
@@lp:   MVI@    R4,     R3
        CMPR    R2,     R3
        BNEQ    @@df
        MOVR    R2,     R0              ; one colour: a flat card
        ADDI    #BGW0,  R0
        MOVR    R0,     R2
        MVI@    R2,     R0
        MVO@    R0,     R5
        CLRR    R0
        MVO@    R0,     R1
        B       @@nx
@@df:   CMPI    #8,     R2
        BLT     @@n
        CMPI    #8,     R3
        BGE     @@both
        MOVR    R2,     R0              ; inner 8-15, outer 0-7: inverse card
        ADDI    #BGW5,  R0
        MOVR    R0,     R2
        MVI@    R2,     R0
        ADDR    R3,     R0
        B       @@st
@@both: ADDI    #NEAR8, R2              ; both 8-15: nearest 0-7 inside
        MVI@    R2,     R2
@@n:    MOVR    R3,     R0              ; inner 0-7: normal card
        ADDI    #BGW1,  R0
        MOVR    R0,     R3
        MVI@    R3,     R0
        ADDR    R2,     R0
        SUBI    #BGW1,  R3              ; (R3 back to the outer colour)
@@st:   MVO@    R0,     R5
        MVII    #8,     R0
        MVO@    R0,     R1
@@nx:   INCR    R1
        MOVR    R3,     R2
        CMPI    #ADDMV + 15, R1
        BNEQ    @@lp
        B       BUILDQ                  ; the other three quadrants (gen_data.asm)
@@sq:   MVII    #RC,    R4              ; square rings: flat cards, one set
        MVII    #W,     R5
        MVII    #15,    R1
@@sl:   MVI@    R4,     R0
        ADDI    #BGW0,  R0
        MOVR    R0,     R3
        MVI@    R3,     R0
        MVO@    R0,     R5
        DECR    R1
        BNEQ    @@sl
        PULR    R7
        ENDP

;; ======================================================================== ;;
;;  KEYS: the keypad changes the show                                       ;;
;; ======================================================================== ;;
KEYS    PROC
        PSHR    R5
        MVI     IN_KEYNEW, R0
        CMPI    #$FF,   R0
        BEQ     @@ret
        ADDI    #@@jt,  R0
        MOVR    R0,     R1
        MVI@    R1,     R7
@@jt:   DECLE   @@k0, @@k1, @@k2, @@k3, @@k4, @@k5, @@k6, @@k7, @@k8, @@k9, @@kc, @@ke
@@k1:   CLRR    R0
        B       @@shp
@@k2:   MVII    #1,     R0
        B       @@shp
@@k3:   MVII    #2,     R0
@@shp:  MVO     R0,     SHAPE
        ADDI    #NM_SHAPE, R0
        B       @@lbl
@@k4:   MVI     LAYH,   R0
        INCR    R0
        ANDI    #3,     R0
        MVO     R0,     LAYH
        CALL    SETLAYOUT
        MVI     LAYH,   R0
        ADDI    #NM_H,  R0
        B       @@lbl
@@k5:   MVI     LAYV,   R0
        INCR    R0
        ANDI    #3,     R0
        MVO     R0,     LAYV
        CALL    SETLAYOUT
        MVI     LAYV,   R0
        ADDI    #NM_V,  R0
        B       @@lbl
@@k6:   MVI     AUTO,   R0
        XORI    #1,     R0
        MVO     R0,     AUTO
        MVII    #1,     R1
        MVO     R1,     AUTOT
        ADDI    #NM_AUTO, R0
        B       @@lbl
@@k7:   MVI     COLMODE, R0
        INCR    R0
        ANDI    #3,     R0
        MVO     R0,     COLMODE
        ADDI    #NM_COL, R0
        B       @@lbl
@@k8:   MVI     CONTOUR, R0
        XORI    #1,     R0
        MVO     R0,     CONTOUR
        CALL    SETLAYOUT
        MVI     CONTOUR, R0
        ADDI    #NM_CON, R0
        B       @@lbl
@@k9:   MVI     STYLE,  R0
        INCR    R0
        CMPI    #NSTYLES, R0
        BLT     @@s9
        CLRR    R0
@@s9:   MVO     R0,     STYLE
        CALL    LOADSTYLE
        CALL    STYLELBL
        B       @@ret
@@k0:   MVI     MUSIC,  R0              ; MUSIC -> JAM ONLY -> (LINE IN) -> MUSIC
        TSTR    R0
        BEQ     @@m0
        CMPI    #1,     R0
        BEQ     @@m1
        MVII    #1,     R0
        B       @@ms
@@m1:   CLRR    R0
        B       @@ms
@@m0:   MVI     HASAI,  R0
        TSTR    R0
        BEQ     @@mon
        MVII    #2,     R0
        B       @@ms
@@mon:  MVII    #1,     R0
@@ms:   MVO     R0,     MUSIC
        ADDI    #NM_MUS, R0
        B       @@lbl
@@kc:   MVI     GAIN,   R0
        DECR    R0
        BNEQ    @@g
        INCR    R0
        B       @@g
@@ke:   MVI     GAIN,   R0
        INCR    R0
        CMPI    #7,     R0
        BLT     @@g
        DECR    R0
@@g:    MVO     R0,     GAIN
        CALL    SETLAYOUT
        MVI     GAIN,   R0
        ADDI    #NM_GAIN - 1, R0
@@lbl:  MOVR    R0,     R1              ; R0 = address of the name's pointer
        MVI@    R1,     R4
        CALL    LABEL
@@ret:  PULR    R7
        ENDP

STYLELBL PROC
        PSHR    R5
        MVII    #13,    R0
        CALL    STYF
        MOVR    R0,     R4
        CALL    LABEL
        PULR    R7
        ENDP

;; LABEL: R4 = 0-ended string (up to 8 characters), shown in MOBs at the
;; bottom for 2.5 seconds
LABEL   PROC
        PSHR    R5
        MOVR    R4,     R1              ; length
        CLRR    R2
@@n:    MVI@    R1,     R0
        TSTR    R0
        BEQ     @@x
        INCR    R1
        INCR    R2
        B       @@n
@@x:    MOVR    R2,     R0              ; first X = 88 - 4 * length (centred)
        SLL     R0,     2
        MVII    #88,    R1
        SUBR    R0,     R1
        CLRR    R3
@@c:    MVI@    R4,     R0
        TSTR    R0
        BEQ     @@hide
        SUBI    #32,    R0
        SLL     R0,     2
        SLL     R0,     1
        ADDI    #C_WHITE, R0
        MOVR    R3,     R5
        ADDI    #MOBSH_A, R5
        MVO@    R0,     R5
        MOVR    R1,     R0
        ADDI    #MOBX_VIS, R0
        MOVR    R3,     R5
        ADDI    #MOBSH_X, R5
        MVO@    R0,     R5
        MVII    #96 + MOBY_Y2, R0
        MOVR    R3,     R5
        ADDI    #MOBSH_Y, R5
        MVO@    R0,     R5
        ADDI    #8,     R1
        INCR    R3
        CMPI    #8,     R3
        BLT     @@c
        B       @@t
@@hide: CLRR    R0
        MOVR    R3,     R5
        ADDI    #MOBSH_X, R5
        MVO@    R0,     R5
        INCR    R3
        CMPI    #8,     R3
        BLT     @@hide
@@t:    MVII    #150,   R0
        MVO     R0,     LBLT
        PULR    R7
        ENDP

LBLTICK PROC
        MVI     LBLT,   R0
        TSTR    R0
        BEQ     @@r
        DECR    R0
        MVO     R0,     LBLT
        BNEQ    @@r
        MVII    #MOBSH_X, R4
        MVII    #8,     R1
@@h:    MVO@    R0,     R4
        DECR    R1
        BNEQ    @@h
@@r:    JR      R5
        ENDP

;; ======================================================================== ;;
;;  MUSIC_F: once a frame -- envelopes, the sequencer, the disc and         ;;
;;  buttons, the PSG, and the levels and colours the picture uses.          ;;
;; ======================================================================== ;;
MUSIC_F PROC
        PSHR    R5
        MVI     A_VOL,  R0              ; envelopes
        SUB     LDEC,   R0
        BPL     @@a
        CLRR    R0
@@a:    MVO     R0,     A_VOL
        MVI     B_VOL,  R0
        SUB     BDEC,   R0
        BPL     @@b
        CLRR    R0
@@b:    MVO     R0,     B_VOL
        MVI     STEPT,  R0              ; the sequencer
        DECR    R0
        MVO     R0,     STEPT
        BNEQ    @@nost
        MVI     TEMPO,  R0
        MVO     R0,     STEPT
        CALL    DOSTEP
        MVI     STEP,   R0
        INCR    R0
        ANDI    #15,    R0
        MVO     R0,     STEP
        BNEQ    @@nost
        MVII    #5,     R0              ; a new bar
        CALL    STYF
        MVI     BAR,    R1
        INCR    R1
        CMPR    R0,     R1
        BLT     @@br
        CLRR    R1
@@br:   MVO     R1,     BAR
        MVI     AUTO,   R0
        TSTR    R0
        BEQ     @@nost
        MVI     AUTOT,  R0
        DECR    R0
        MVO     R0,     AUTOT
        BNEQ    @@nost
        MVII    #2,     R0
        MVO     R0,     AUTOT
        CALL    AUTOPICK
@@nost:
        MVI     IN_DISC, R0             ; the disc plays the lead
        CMPI    #$FF,   R0
        BEQ     @@nj
        INCR    R0
        CMP     JAM,    R0
        BEQ     @@held
        MVO     R0,     JAM             ; a new note
        DECR    R0
        CALL    LEADNOTE
        MVO     R0,     A_NOTE
        MVII    #224,   R0
        MVO     R0,     A_VOL
        B       @@jd
@@held: MVI     A_VOL,  R0              ; held: sustain
        CMPI    #176,   R0
        BGE     @@jd
        MVII    #176,   R0
        MVO     R0,     A_VOL
        B       @@jd
@@nj:   CLRR    R0
        MVO     R0,     JAM
@@jd:   MVI     IN_BTNNEW, R0           ; buttons play drums
        SARC    R0,     1
        BNC     @@b1
        PSHR    R0
        CALL    SNARE
        PULR    R0
@@b1:   SARC    R0,     1
        BNC     @@b2
        PSHR    R0
        CALL    KICK
        PULR    R0
@@b2:   SARC    R0,     1
        BNC     @@b3
        CALL    HAT
@@b3:   MVI     A_NOTE, R1              ; the PSG
        ADDI    #PERIOD, R1
        MVI@    R1,     R0
        MVO     R0,     PSG_ALO
        SWAP    R0
        MVO     R0,     PSG_AHI
        MVI     B_NOTE, R1
        ADDI    #PERIOD, R1
        MVI@    R1,     R0
        MVO     R0,     PSG_BLO
        SWAP    R0
        MVO     R0,     PSG_BHI
        MVI     A_VOL,  R0
        SLR     R0,     2
        SLR     R0,     2
        MVO     R0,     PSG_AVOL
        MVI     B_VOL,  R0
        SLR     R0,     2
        SLR     R0,     2
        MVO     R0,     PSG_BVOL
        MVI     A_NOTE, R1              ; pitch classes
        ADDI    #PCTAB, R1
        MVI@    R1,     R0
        MVO     R0,     PCA
        MVI     B_NOTE, R1
        ADDI    #PCTAB, R1
        MVI@    R1,     R0
        MVO     R0,     PCB
        MVI     DLA,    R0              ; displayed levels: peak, then a slow fall
        SUBI    #5,     R0
        BPL     @@la
        CLRR    R0
@@la:   MVI     A_VOL,  R1
        CMPR    R1,     R0
        BGE     @@lb
        MOVR    R1,     R0
@@lb:   MVO     R0,     DLA
        MVI     DLB,    R0
        SUBI    #5,     R0
        BPL     @@lc
        CLRR    R0
@@lc:   MVI     B_VOL,  R1
        CMPR    R1,     R0
        BGE     @@ld
        MOVR    R1,     R0
@@ld:   MVO     R0,     DLB
        MVI     MUSIC,  R0              ; LINE IN: the analyser drives the shapes
        CMPI    #2,     R0
        BNEQ    @@noext
        CALL    EXTIN
@@noext:
        MVI     FRAMES, R0              ; rainbow turns every 8 frames
        ANDI    #7,     R0
        BNEQ    @@nr
        MVI     RBC,    R0
        INCR    R0
        CMPI    #12,    R0
        BLT     @@rb
        CLRR    R0
@@rb:   MVO     R0,     RBC
@@nr:   MVI     HSH,    R0              ; ripple: history moves out a ring
        DECR    R0
        MVO     R0,     HSH
        BNEQ    @@nh
        MVII    #3,     R0
        MVO     R0,     HSH
        MVII    #HISTA, R3
        MVI     A_VOL,  R0
        MVI     MUSIC,  R1              ; (LINE IN: by the displayed level)
        CMPI    #2,     R1
        BNEQ    @@h1
        MVI     DLA,    R0
@@h1:   MVI     PCA,    R1
        CALL    PUSHH
        MVII    #HISTB, R3
        MVI     B_VOL,  R0
        MVI     MUSIC,  R1
        CMPI    #2,     R1
        BNEQ    @@h2
        MVI     DLB,    R0
@@h2:   MVI     PCB,    R1
        CALL    PUSHH
@@nh:   CLRR    R0                      ; the border stays black (v0.3: no flash)
        MVO     R0,     BORDER
        PULR    R7
        ENDP

;; EXTIN: LINE IN. Loudness (0-255, as 0-240) raises the displayed levels,
;; the analyser's notes set the colours (unless the disc is playing the lead),
;; and the beat counter is tracked (the border no longer flashes).
EXTIN   PROC
        MVI     AI_LVLL, R0             ; left: the outer shape
        ANDI    #$FF,   R0
        MOVR    R0,     R1
        SLR     R1,     2
        SLR     R1,     2
        SUBR    R1,     R0
        CMP     DLA,    R0
        BLE     @@a1
        MVO     R0,     DLA
@@a1:   MVI     JAM,    R1
        TSTR    R1
        BNEQ    @@a2
        MVI     AI_NOTL, R1
        ANDI    #$7F,   R1
        BEQ     @@a2
        ADDI    #PCTAB, R1
        MVI@    R1,     R1
        MVO     R1,     PCA
@@a2:   MVI     AI_LVLR, R0             ; right: the inner shape
        ANDI    #$FF,   R0
        MOVR    R0,     R1
        SLR     R1,     2
        SLR     R1,     2
        SUBR    R1,     R0
        CMP     DLB,    R0
        BLE     @@b1
        MVO     R0,     DLB
@@b1:   MVI     AI_NOTR, R1
        ANDI    #$7F,   R1
        BEQ     @@b2
        ADDI    #PCTAB, R1
        MVI@    R1,     R1
        MVO     R1,     PCB
@@b2:   MVI     AI_BEAT, R0             ; the beat counter (no border flash since v0.3)
        ANDI    #$FF,   R0
        CMP     LASTBEAT, R0
        BEQ     @@r
        MVO     R0,     LASTBEAT
        MVII    #5,     R0
        MVO     R0,     BFL
@@r:    JR      R5
        ENDP

;; PUSHH: R3 = history, R0 = volume x16, R1 = pitch class. The history is a
;; ring buffer: step the head back and write the voice's colour (black when
;; quiet) there; ring m shows entry (head + m) AND 15.
PUSHH   PROC
        MOVR    R3,     R2
        ADDI    #16,    R2
        MVI@    R2,     R4
        DECR    R4
        ANDI    #15,    R4
        MVO@    R4,     R2
        ADDR    R4,     R3
        CMPI    #48,    R0
        BLT     @@q
        ADDI    #HUE,   R1
        MVI@    R1,     R0
        MVO@    R0,     R3
        JR      R5
@@q:    MVI     BGCOL,  R0
        MVO@    R0,     R3
        JR      R5
        ENDP

;; LEADNOTE: R0 = scale degree (0-20) -> R0 = lead MIDI note
LEADNOTE PROC
        PSHR    R5
        PSHR    R0
        MVII    #3,     R0
        CALL    STYF
        PULR    R1
        ADDR    R0,     R1              ; scale table + degree
        MVI@    R1,     R1
        MVII    #2,     R0
        CALL    STYF
        ADDR    R1,     R0
        PULR    R7
        ENDP

;; DOSTEP: one 16th-note step of the tune (STEP in BAR)
DOSTEP  PROC
        PSHR    R5
        MVII    #4,     R0              ; the bar's chord
        CALL    STYF
        ADD     BAR,    R0
        MOVR    R0,     R1
        MVI@    R1,     R0
        MVO     R0,     CHORD
        MVI     MUSIC,  R0              ; only MUSIC (1) plays the tune
        CMPI    #1,     R0
        BNEQ    @@ret
        MVII    #8,     R0              ; drums
        CALL    STYF
        ADD     STEP,   R0
        MOVR    R0,     R1
        MVI@    R1,     R0
        SARC    R0,     1
        BNC     @@d2
        CALL    KICK
        B       @@bass
@@d2:   SARC    R0,     1
        BNC     @@d3
        CALL    SNARE
        B       @@bass
@@d3:   SARC    R0,     1
        BNC     @@bass
        CALL    HAT
@@bass: MVII    #6,     R0              ; bass
        CALL    STYF
        ADD     STEP,   R0
        MOVR    R0,     R1
        MVI@    R1,     R1
        TSTR    R1
        BEQ     @@lead
        ADDI    #BOFF,  R1              ; root, fifth, octave or third of the chord
        MVI@    R1,     R1
        ADD     CHORD,  R1
        MVII    #3,     R0
        CALL    STYF
        ADDR    R0,     R1
        MVI@    R1,     R1
        MVII    #1,     R0
        CALL    STYF
        ADDR    R1,     R0
        MVO     R0,     B_NOTE
        MVII    #240,   R0
        MVO     R0,     B_VOL
@@lead: MVI     JAM,    R0              ; (the player has the lead)
        TSTR    R0
        BNEQ    @@ret
        MVII    #7,     R0
        CALL    STYF
        ADD     STEP,   R0
        MOVR    R0,     R1
        MVI@    R1,     R0
        TSTR    R0
        BEQ     @@ret
        CMPI    #2,     R0
        BNEQ    @@play
        CALL    RAND                    ; 2 = a note half the time
        ANDI    #1,     R0
        BEQ     @@ret
        MVII    #2,     R0
@@play: PSHR    R0
        CALL    RAND                    ; a step up or down the scale
        ANDI    #7,     R0
        ADDI    #WALK,  R0
        MOVR    R0,     R1
        MVI@    R1,     R1
        MVI     LDEG,   R0              ; keep the tune near the middle
        CMPI    #5,     R0
        BGE     @@pu
        TSTR    R1
        BPL     @@pd
        NEGR    R1
        B       @@pd
@@pu:   CMPI    #10,    R0
        BLT     @@pd
        TSTR    R1
        BMI     @@pd
        NEGR    R1
@@pd:   ADD     LDEG,   R1
        BPL     @@p1
        CLRR    R1
@@p1:   CMPI    #13,    R1
        BLE     @@p2
        MVII    #13,    R1
@@p2:   PULR    R0
        CMPI    #3,     R0              ; 3 = land on a chord note
        BNEQ    @@p4
        MOVR    R1,     R0              ; k = (degree - chord) mod 7
        SUB     CHORD,  R0
        ADDI    #14,    R0
@@m7:   CMPI    #7,     R0
        BLT     @@m
        SUBI    #7,     R0
        B       @@m7
@@m:    CMPI    #6,     R0
        BNEQ    @@m1
        INCR    R1
        B       @@p4
@@m1:   SARC    R0,     1
        BNC     @@p4
        DECR    R1
        BPL     @@p4
        MVII    #1,     R1
@@p4:   MVO     R1,     LDEG
        MOVR    R1,     R0
        CALL    LEADNOTE
        MVO     R0,     A_NOTE
        CALL    RAND
        ANDI    #31,    R0
        ADDI    #200,   R0
        MVO     R0,     A_VOL
@@ret:  PULR    R7
        ENDP

KICK    PROC
        PSHR    R5
        MVII    #FX_KICK, R0
        MVII    #1,     R1
        CALL    SFX_PLAY
        MVI     DLB,    R0              ; the kick pumps the inner shape
        ADDI    #64,    R0
        CMPI    #240,   R0
        BLE     @@k
        MVII    #240,   R0
@@k:    MVO     R0,     DLB
        PULR    R7
        ENDP

SNARE   PROC
        MVII    #5,     R0
        MVO     R0,     BFL
        MVII    #FX_SNARE, R0
        MVII    #1,     R1
        B       SFX_PLAY
        ENDP

HAT     PROC
        MVII    #FX_HAT, R0
        MVII    #1,     R1
        B       SFX_PLAY
        ENDP

;; AUTOPICK: a new shape and layout (every two bars in auto)
AUTOPICK PROC
        PSHR    R5
        MVII    #3,     R1
        CALL    RANDN
        MVO     R0,     SHAPE
        MVII    #4,     R1
        CALL    RANDN
        MVO     R0,     LAYH
        MVII    #4,     R1
        CALL    RANDN
        MVO     R0,     LAYV
        CALL    SETLAYOUT
        PULR    R7
        ENDP

;; ======================================================================== ;;
;;  Data                                                                    ;;
;; ======================================================================== ;;
TXT:    DECLE   BACKTAB + 0*20 + 4, C_YELLOW, T0
        DECLE   BACKTAB + 2*20 + 0, C_WHITE, T1
        DECLE   BACKTAB + 3*20 + 0, C_WHITE, T2
        DECLE   BACKTAB + 4*20 + 0, C_WHITE, T3
        DECLE   BACKTAB + 5*20 + 0, C_WHITE, T4
        DECLE   BACKTAB + 6*20 + 0, C_WHITE, T5
        DECLE   BACKTAB + 7*20 + 0, C_WHITE, T6
        DECLE   BACKTAB + 8*20 + 0, C_GREEN, T7
        DECLE   BACKTAB + 9*20 + 0, C_GREEN, T8
        DECLE   BACKTAB + 11*20 + 3, C_TAN, T9
        DECLE   0
T0:     STRING  "CHROMA ORGAN", 0
T1:     STRING  "1 SOLID    2 HOLE", 0
T2:     STRING  "3 RING     4 WIDE", 0
T3:     STRING  "5 HIGH     6 AUTO", 0
T4:     STRING  "7 COLOR    8 CONTOUR", 0
T5:     STRING  "9 TUNE     0 MUSIC", 0
T6:     STRING  "CLR GAIN-  ENT GAIN+", 0
T7:     STRING  " DISC: PLAY NOTES", 0
T8:     STRING  " BUTTONS: DRUMS", 0
T9:     STRING  "GRUNTLED GAMES", 0

NM_SHAPE: DECLE S_SOLID, S_HOLE, S_RING
NM_H:   DECLE   S_H1, S_H2, S_H5, S_H10
NM_V:   DECLE   S_V1, S_V2, S_V3, S_V6
NM_AUTO: DECLE  S_AOFF, S_AON
NM_COL: DECLE   S_MONO, S_PITCH, S_RIPPLE, S_RAINB
NM_CON: DECLE   S_DIAM, S_SQUARE
NM_MUS: DECLE   S_JAMONLY, S_MUSIC, S_LINEIN
NM_GAIN: DECLE  S_G1, S_G2, S_G3, S_G4, S_G5, S_G6
S_SOLID: STRING "SOLID", 0
S_HOLE: STRING  "HOLE", 0
S_RING: STRING  "RING", 0
S_H1:   STRING  "1 WIDE", 0
S_H2:   STRING  "2 WIDE", 0
S_H5:   STRING  "5 WIDE", 0
S_H10:  STRING  "10 WIDE", 0
S_V1:   STRING  "1 HIGH", 0
S_V2:   STRING  "2 HIGH", 0
S_V3:   STRING  "3 HIGH", 0
S_V6:   STRING  "6 HIGH", 0
S_AON:  STRING  "AUTO ON", 0
S_AOFF: STRING  "AUTO OFF", 0
S_MONO: STRING  "MONO", 0
S_PITCH: STRING "PITCH", 0
S_RIPPLE: STRING "RIPPLE", 0
S_RAINB: STRING "RAINBOW", 0
S_DIAM: STRING  "DIAMOND", 0
S_SQUARE: STRING "SQUARE", 0
S_MUSIC: STRING "MUSIC", 0
S_JAMONLY: STRING "JAM ONLY", 0
S_LINEIN: STRING "LINE IN", 0
S_G1:   STRING  "GAIN 1", 0
S_G2:   STRING  "GAIN 2", 0
S_G3:   STRING  "GAIN 3", 0
S_G4:   STRING  "GAIN 4", 0
S_G5:   STRING  "GAIN 5", 0
S_G6:   STRING  "GAIN 6", 0

;; bass pattern codes: 1 root, 2 fifth, 3 octave, 4 third (scale steps above the chord)
BOFF:   DECLE   0, 0, 4, 7, 2
WALK:   DECLE   -2, -1, -1, 0, 0, 1, 1, 2

;; scales: semitones for degrees 0-20 (three octaves)
SC_MAJ: DECLE   0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23, 24, 26, 28, 29, 31, 33, 35
SC_MIN: DECLE   0, 2, 3, 5, 7, 8, 10, 12, 14, 15, 17, 19, 20, 22, 24, 26, 27, 29, 31, 32, 34
SC_MIX: DECLE   0, 2, 4, 5, 7, 9, 10, 12, 14, 16, 17, 19, 21, 22, 24, 26, 28, 29, 31, 33, 34

;; a tune: 0 tempo (frames per step), 1 bass root, 2 lead root (MIDI), 3 scale,
;; 4 chords (scale degrees, one per bar), 5 bars, 6 bass, 7 lead rhythm
;; (1 note, 2 maybe, 3 chord note), 8 drums (1 kick, 2 snare, 4 hat),
;; 9 lead decay, 10 bass decay, 11-12 mono colours, 13 name
STYTAB: DECLE   ST_GROOVE, ST_DREAMY, ST_DRIVE, ST_SWAY
ST_GROOVE:
        DECLE   7, 36, 60, SC_MAJ, PR_GROOVE, 4, BA_GROOVE, LE_GROOVE, DR_GROOVE, 6, 8, C_RED, C_BLUE, N_GROOVE
ST_DREAMY:
        DECLE   11, 33, 69, SC_MIN, PR_DREAMY, 4, BA_DREAMY, LE_DREAMY, DR_DREAMY, 2, 2, C_PURPLE, C_BLUE, N_DREAMY
ST_DRIVE:
        DECLE   6, 40, 64, SC_MIN, PR_DRIVE, 4, BA_DRIVE, LE_DRIVE, DR_DRIVE, 7, 10, C_YELLOW, C_RED, N_DRIVE
ST_SWAY:
        DECLE   8, 43, 67, SC_MIX, PR_SWAY, 8, BA_SWAY, LE_SWAY, DR_SWAY, 5, 6, C_GREEN, C_ORANGE, N_SWAY
PR_GROOVE: DECLE 0, 4, 5, 3
BA_GROOVE: DECLE 1, 0, 0, 1,  0, 0, 3, 0,  1, 0, 0, 2,  0, 0, 3, 0
LE_GROOVE: DECLE 3, 0, 2, 0,  1, 0, 2, 1,  0, 2, 1, 0,  2, 0, 1, 0
DR_GROOVE: DECLE 5, 0, 4, 0,  2, 0, 4, 0,  5, 0, 4, 1,  2, 0, 4, 4
PR_DREAMY: DECLE 0, 6, 5, 6
BA_DREAMY: DECLE 1, 0, 0, 0,  0, 0, 0, 0,  2, 0, 0, 0,  0, 0, 0, 0
LE_DREAMY: DECLE 3, 0, 0, 0,  2, 0, 0, 0,  1, 0, 0, 0,  0, 0, 2, 0
DR_DREAMY: DECLE 0, 0, 0, 0,  4, 0, 0, 0,  0, 0, 0, 0,  4, 0, 0, 0
PR_DRIVE:  DECLE 0, 5, 2, 6
BA_DRIVE:  DECLE 1, 0, 1, 0,  3, 0, 1, 0,  1, 0, 1, 0,  3, 0, 2, 0
LE_DRIVE:  DECLE 3, 1, 0, 1,  2, 0, 1, 0,  3, 1, 0, 1,  2, 1, 2, 0
DR_DRIVE:  DECLE 1, 0, 4, 0,  2, 0, 4, 0,  1, 0, 4, 1,  2, 0, 4, 4
PR_SWAY:   DECLE 0, 0, 3, 0,  4, 3, 0, 4
BA_SWAY:   DECLE 1, 0, 0, 4,  2, 0, 0, 4,  1, 0, 0, 4,  2, 0, 3, 0
LE_SWAY:   DECLE 3, 0, 0, 2,  1, 0, 0, 2,  0, 0, 1, 0,  2, 0, 0, 0
DR_SWAY:   DECLE 1, 0, 0, 4,  2, 0, 0, 4,  1, 0, 1, 4,  2, 0, 0, 4
N_GROOVE: STRING "GROOVE", 0
N_DREAMY: STRING "DREAMY", 0
N_DRIVE:  STRING "DRIVE", 0
N_SWAY:   STRING "SWAY", 0

;; drums for lib/sfx.asm: frames, period (or $8000 + noise period), volume
FX_KICK:  DECLE 1, 900, 15,  1, 1300, 14,  1, 1800, 12,  1, 2400, 9,  2, 3000, 6,  2, 3600, 3,  0
FX_SNARE: DECLE 1, $8000 + 6, 14,  2, $8000 + 8, 11,  2, $8000 + 10, 7,  2, $8000 + 12, 4,  0
FX_HAT:   DECLE 1, $8000 + 1, 9,  1, $8000 + 1, 5,  1, $8000 + 1, 2,  0

;; ---- the Gruntled Games intro (intro kit v2) ----
GGK_RAM     EQU     $0314               ; 14 words: Chroma Organ's W area, set up after the intro
GGK_DELAY   EQU     120                 ; 2 s of black before the logo (the kit's default is 3)
        INCLUDE "intro/chroma_note.asm"  ; the character: a yellow eighth note
        INCLUDE "intro/gg_intro.asm"
        INCLUDE "intro/gg_intro_data.asm"

        INCLUDE "gen_data.asm"

;; ---- the library ----
        INCLUDE "core_nc.asm"
        INCLUDE "input.asm"
        INCLUDE "print.asm"
        INCLUDE "rand.asm"
        INCLUDE "sfx.asm"

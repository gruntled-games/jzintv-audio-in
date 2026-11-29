;; ======================================================================== ;;
;;  hw.asm -- Intellivision hardware names. Equates only: no code, no RAM.  ;;
;; ======================================================================== ;;

;; ---- STIC (display chip) registers. Writable only in the vblank window, ;;
;;      i.e. from the ISR (or anywhere while the display is off).          ;;
STIC_MOBX   EQU     $0000           ; 8 words: MOB 0-7 X register
STIC_MOBY   EQU     $0008           ; 8 words: MOB 0-7 Y register
STIC_MOBA   EQU     $0010           ; 8 words: MOB 0-7 attribute register
STIC_COL    EQU     $0018           ; 8 words: MOB 0-7 collision bits (sticky: write 0 to clear)
STIC_DE     EQU     $0020           ; write anything each vblank = display on this frame
STIC_MODE   EQU     $0021           ; READ = colour stack mode, WRITE = foreground/background mode
STIC_CS0    EQU     $0028           ; colour stack entries 0-3 ($0028-$002B)
STIC_CS1    EQU     $0029
STIC_CS2    EQU     $002A
STIC_CS3    EQU     $002B
STIC_BORD   EQU     $002C           ; border colour (0-15)
STIC_HDLY   EQU     $0030           ; horizontal delay 0-7: shifts picture right (fine scroll)
STIC_VDLY   EQU     $0031           ; vertical delay 0-7: shifts picture down
STIC_EDGE   EQU     $0032           ; bit 0 = hide left column, bit 1 = hide top row (border colour)

;; MOB X register bits
MOBX_HIT    EQU     $0100           ; take part in collision detection
MOBX_VIS    EQU     $0200           ; visible
MOBX_WIDE   EQU     $0400           ; double width (16 pixels)
;; MOB Y register bits
MOBY_TALL   EQU     $0080           ; 16 lines: two consecutive cards (card number must be even)
MOBY_Y2     EQU     $0100           ; line height x2
MOBY_Y4     EQU     $0200           ; x4
MOBY_Y8     EQU     $0300           ; x8
MOBY_FLIPX  EQU     $0400           ; mirror left-right
MOBY_FLIPY  EQU     $0800           ; mirror top-bottom
;; MOB attribute bits: colour bits 0-2 + bit 12, card number << 3 (bits 3-10)
MOBA_GRAM   EQU     $0800           ; card from GRAM (0-63) instead of GROM (0-255)
MOBA_BEHIND EQU     $2000           ; behind background pixels
;; collision register bits (STIC_COL + n): bit m = touched MOB m
COL_BG      EQU     $0100           ; touched a background (foreground-colour) pixel
COL_BORDER  EQU     $0200           ; touched the border

;; ---- BACKTAB: 20 x 12 cards, one word each ----
BACKTAB     EQU     $0200           ; $0200-$02EF, row-major: BACKTAB + row*20 + col
;; foreground/background mode card word: fg colour bits 0-2, card bits 3-8 (0-63),
;; bit 11 GRAM, background colour in bits 9,10,13,12 (see BG_ below)
CARD_GRAM   EQU     $0800
;; colour stack mode card word: fg bits 0-2 + bit 12 (GRAM cards only: GROM cards use bits 3-10 for
;; 256 cards and so only fg colours 0-7), bit 11 GRAM, bit 13 = advance the colour stack here
CS_ADVANCE  EQU     $2000

;; ---- colours (0-15) ----
C_BLACK     EQU     0
C_BLUE      EQU     1
C_RED       EQU     2
C_TAN       EQU     3
C_DKGREEN   EQU     4
C_GREEN     EQU     5
C_YELLOW    EQU     6
C_WHITE     EQU     7
C_GREY      EQU     8
C_CYAN      EQU     9
C_ORANGE    EQU     10
C_BROWN     EQU     11
C_PINK      EQU     12
C_LTBLUE    EQU     13
C_YELGREEN  EQU     14
C_PURPLE    EQU     15
;; a colour 8-15 as a MOB or card foreground: (n AND 7) OR $1000
COLHI       EQU     $1000
;; foreground/background mode background colours, ready to OR into a card word
BG_BLACK    EQU     $0000
BG_BLUE     EQU     $0200
BG_RED      EQU     $0400
BG_TAN      EQU     $0600
BG_DKGREEN  EQU     $2000
BG_GREEN    EQU     $2200
BG_YELLOW   EQU     $2400
BG_WHITE    EQU     $2600
BG_GREY     EQU     $1000
BG_CYAN     EQU     $1200
BG_ORANGE   EQU     $1400
BG_BROWN    EQU     $1600
BG_PINK     EQU     $3000
BG_LTBLUE   EQU     $3200
BG_YELGREEN EQU     $3400
BG_PURPLE   EQU     $3600

;; ---- graphics memory ----
GROM        EQU     $3000           ; 256 built-in cards (GROM card 0-95 = ASCII 32-127)
GRAM        EQU     $3800           ; 64 cards x 8 words ($3800-$39FF); low 8 bits used

;; ---- RAM ----
RAM8        EQU     $0100           ; 8-bit RAM $0100-$01EF. $0100/$0101 = ISR vector.
RAM16       EQU     $02F0           ; 16-bit RAM after BACKTAB: $02F0-$035F (112 words)
ISRVEC      EQU     $0100           ; ISR address: low byte at $0100, high byte at $0101
EXEC_ISRRET EQU     $1014           ; end an ISR with B EXEC_ISRRET (restores R0-R5)

;; ---- PSG (AY-3-8914) at $01F0-$01FF; clock 3.579545 MHz / 2 (NTSC) ----
;; tone Hz = 111861 / period ; noise period 1-31 ; volumes 0-15, or $30 = follow envelope
PSG_ALO     EQU     $01F0           ; channel A period, low 8 bits
PSG_BLO     EQU     $01F1
PSG_CLO     EQU     $01F2
PSG_ENVLO   EQU     $01F3           ; envelope period, low 8 bits
PSG_AHI     EQU     $01F4           ; channel A period, high 4 bits
PSG_BHI     EQU     $01F5
PSG_CHI     EQU     $01F6
PSG_ENVHI   EQU     $01F7           ; envelope period, high 8 bits
PSG_MIX     EQU     $01F8           ; bits 0-2: tone A-C OFF, bits 3-5: noise A-C OFF.
                                    ; bits 6-7 MUST stay 0 (controller port direction)
PSG_NOISE   EQU     $01F9           ; noise period (5 bits)
PSG_ENV     EQU     $01FA           ; envelope shape (writing restarts it)
PSG_AVOL    EQU     $01FB
PSG_BVOL    EQU     $01FC
PSG_CVOL    EQU     $01FD
PSG_ENVVOL  EQU     $0030           ; volume value meaning "follow the envelope"

;; ---- hand controllers: read, complement (COMR), keep the low 8 bits ----
CTL_RIGHT   EQU     $01FE           ; right controller (player 2)
CTL_LEFT    EQU     $01FF           ; left controller (player 1)
;; keypad codes (after complementing)
KP_1        EQU     $81
KP_2        EQU     $41
KP_3        EQU     $21
KP_4        EQU     $82
KP_5        EQU     $42
KP_6        EQU     $22
KP_7        EQU     $84
KP_8        EQU     $44
KP_9        EQU     $24
KP_CLEAR    EQU     $88
KP_0        EQU     $48
KP_ENTER    EQU     $28
;; side buttons (bits 5-7 after complementing)
BTN_TOP     EQU     $A0             ; either top button (they are one switch)
BTN_LLEFT   EQU     $60             ; lower left
BTN_LRIGHT  EQU     $C0             ; lower right
BTN_MASK    EQU     $E0
;; disc: low 5 bits after complementing, 16 directions (see input.asm)
DISC_N      EQU     $04
DISC_E      EQU     $02
DISC_S      EQU     $01
DISC_W      EQU     $08

;; ---- add-ons ----
IV_ALD      EQU     $0080           ; Intellivoice address load (bit 15 read = LRQ)
IV_FIFO     EQU     $0081           ; Intellivoice FIFO (bit 15 read = full)
ECS_PSG     EQU     $00F0           ; ECS: second PSG at $00F0-$00FF, same layout as $01F0

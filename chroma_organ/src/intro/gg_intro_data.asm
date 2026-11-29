;; ======================================================================== ;;
;;  gg_intro_data.asm -- the Gruntled Games intro's pictures and sounds    ;;
;;  (kit v2). The same for every game: only the character changes, and    ;;
;;  that is in its own file. Generated from Dirt Dasher v79's intro.       ;;
;; ======================================================================== ;;

;; GRAM cards 0-55 (the logo) and 56-57 (the star: a tall MOB), two rows a word
GGK_LOGO:
        DECLE   $FFFC, $FBF7, $F7F7, $F7F7, $FF00, $FFFF, $FFFF, $FFFF
        DECLE   $FF3F, $DFEF, $EFEF, $EFEF, $F7F7, $F7F7, $F7F7, $F7F7
        DECLE   $FFFF, $FFFC, $F0E0, $C0FF, $FFE0, $0000, $0000, $00FF
        DECLE   $FF07, $0000, $0000, $00FF, $FFFF, $FF3F, $0F07, $03FF
        DECLE   $EFEF, $EFEF, $EFEF, $EFEF, $FFFE, $FCFC, $F8F8, $F0FF
        DECLE   $0000, $0000, $0000, $00FF, $FF7F, $3F3F, $1F1F, $0FFF
        DECLE   $F0E0, $E0E0, $E0E0, $E0FF, $0F07, $0707, $0707, $07FF
        DECLE   $E0E0, $E0F0, $F0F0, $F8FF, $0707, $070F, $0F0F, $1FFF
        DECLE   $FCF8, $E081, $8103, $0707, $0000, $00FF, $FFFF, $8080
        DECLE   $3F3F, $3FFF, $F1F0, $7060, $FFFF, $FFFF, $8E06, $1C18
        DECLE   $FFFF, $FFFF, $3C3C, $7C78, $FFFF, $FFFF, $3130, $7043
        DECLE   $FFFF, $FFFF, $0E06, $03C3, $FFFF, $C387, $0101, $0F1F
        DECLE   $C3C3, $C3C3, $878F, $8F8E, $FFFF, $FFFF, $8080, $003C
        DECLE   $FFFF, $FFFF, $FCF8, $7061, $FCFC, $F0F0, $0000, $01E1
        DECLE   $3F3F, $7F7F, $FFFF, $FFFF, $FEFC, $FCFC, $FCFC, $FFFF
        DECLE   $0F0F, $0F0F, $0F00, $0000, $00F0, $F0C0, $C103, $0707
        DECLE   $61E1, $C387, $8787, $0FEF, $F8F8, $F1F1, $E0E0, $F8FF
        DECLE   $7870, $E0E0, $0103, $07FF, $C3C3, $C387, $878F, $0EFF
        DECLE   $C3C6, $8E8E, $8C1C, $1EFF, $1F1E, $3E3E, $0604, $0CFF
        DECLE   $0C1C, $1C18, $1838, $7CFF, $1800, $007F, $0101, $03FF
        DECLE   $61E3, $C7C7, $C080, $E0FF, $E3C3, $C383, $030F, $0FFF
        DECLE   $FFC0, $8080, $80C0, $FFFF, $FF00, $0000, $0000, $FFFF
        DECLE   $FF03, $0101, $0103, $FFFF, $FEF8, $F0E1, $C3C3, $C0F0
        DECLE   $0001, $FF81, $83E2, $020F, $FFC0, $FCA0, $0018, $0081
        DECLE   $FF70, $3023, $67C6, $CC8C, $FF21, $0038, $3831, $7171
        DECLE   $FFE0, $C682, $800F, $0080, $FF38, $3130, $78FF, $40C0
        DECLE   $FC0E, $FEBF, $0F0F, $1F7F, $57C7, $D7FF, $FFFF, $FFFF
        DECLE   $FBFC, $FFFF, $FFFF, $FFFF, $DF3F, $FFFF, $FFFF, $FFFF
        DECLE   $1010, $1010, $1010, $38FE, $3810, $1010, $1010, $0000

;; the screen (20 x 12, foreground/background mode): 0 ends; $8000+n skips n cards;
;; $4000+n repeats the next word n times; anything else is one card
GGK_BT:
        DECLE   $8002, $2E00, $400E, $2E08, $2E10, $8004, $2E18, $8005
        DECLE   $2C20, $2C28, $2C30, $2C38, $8005, $2E40, $8004, $2E18
        DECLE   $8004, $1C48, $4004, $1C50, $1C58, $8004, $2E40, $8004
        DECLE   $2E18, $8004, $3860, $4004, $3850, $3868, $8004, $2E40
        DECLE   $8004, $2E18, $8004, $3E70, $4004, $3E50, $3E78, $8004
        DECLE   $2E40, $8004, $2E18, $8001, $2E80, $2E88, $2E90, $2E98
        DECLE   $2EA0, $2EA8, $2EB0, $2EB8, $2EC0, $2EC8, $2ED0, $2ED8
        DECLE   $2EE0, $2E40, $8004, $2E18, $2EE8, $2EF0, $2EF8, $2F00
        DECLE   $2F08, $2F10, $2F18, $2F20, $2F28, $2F30, $2F38, $2F40
        DECLE   $2F48, $8001, $2E40, $8004, $2E18, $8001, $2D50, $2D58
        DECLE   $2D60, $2F68, $2F70, $2F78, $2F80, $2F88, $2F90, $2F98
        DECLE   $2FA0, $2FA8, $8001, $2E40, $8004, $2E18, $8002, $1D50
        DECLE   $400A, $1D58, $1D60, $2E40, $8004, $2E18, $8003, $3F50
        DECLE   $4008, $3F58, $3F60, $8001, $2E40, $8004, $2E18, $8004
        DECLE   $3B50, $4006, $3B58, $3B60, $8002, $2E40, $8004, $2FB0
        DECLE   $400E, $2E08, $2FB8, $0000

;; the MOBs' first state (X[8], Y[8], A[8]): 0 the star (wide, x4 rows), 1-4 its black
;; outline (the star again, one pixel left, right, up, down), 5 the character (hidden till
;; it walks: tall, x2 rows, mirrored), 6-7 the sparkles (GROM '+', placed as it twinkles)
GGK_MOBT:
        DECLE   $065C, $065B, $065D, $065C, $065C, $0000, $0000, $0000
        DECLE   $028C, $028C, $028C, $028B, $028D, $05A0, $0100, $0100
        DECLE   $09C7, $09C0, $09C0, $09C0, $09C0, $0000, $005F, $005F

;; "PRESENTS" (v2): row 11, columns 5-14: a blank card, the word in white GROM letters, a
;; blank card. The 10 cards replace the frame's bottom edge there.
        IF GGK_PRESENTS
GGK_PRES:
        DECLE   $0000, $0187, $0197, $012F, $019F, $012F, $0177, $01A7, $019F, $0000
        ENDI

        IF GGK_SOUND
;; ---- the sound (see GGK_SND): "ta-daa!", G major (G4 D4 G2) for 8 frames, a 3-frame
;; gap, C major (C5 E4 C3) for 56 frames
GGK_TA_A:  DECLE   GGK_E_BRASS
GGK_TA_A_N:
        DECLE   285, 8, 0, 3, 214, 56
        DECLE   $FFFF, 0
GGK_TA_B:  DECLE   GGK_E_BRASS
GGK_TA_B_N:
        DECLE   381, 8, 0, 3, 339, 56
        DECLE   $FFFF, 0
GGK_TA_C:  DECLE   GGK_E_BRASS
GGK_TA_C_N:
        DECLE   1141, 8, 0, 3, 855, 56
        DECLE   $FFFF, 0
;; the twinkle's chime: one 360-frame line (the twinkle's length) of G6 71, A6 64, C7 53,
;; D7 48, E7 42 with G7 36, A7 32, C8 27 now and then; B echoes A 7 frames later, quieter
GGK_SP_A:  DECLE   GGK_E_PING
GGK_SP_A_N:
        DECLE   42, 14, 53, 12, 36, 10, 48, 16, 64, 14, 27, 8, 42, 12, 0, 10
        DECLE   71, 18, 53, 12, 32, 10, 48, 14, 42, 12, 0, 8, 64, 16, 36, 10
        DECLE   53, 14, 0, 10, 48, 12, 71, 16, 42, 12, 27, 8, 32, 10, 0, 12
        DECLE   53, 14, 64, 16, 42, 10, 36, 12, 48, 14, 0, 4
        DECLE   $FFFF, GGK_SP_A_N
GGK_SP_B:  DECLE   GGK_E_ECHO
GGK_SP_B_N:
        DECLE   0, 7, 42, 14, 53, 12, 36, 10, 48, 16, 64, 14, 27, 8, 42, 12
        DECLE   0, 10, 71, 18, 53, 12, 32, 10, 48, 14, 42, 12, 0, 8, 64, 16
        DECLE   36, 10, 53, 14, 0, 10, 48, 12, 71, 16, 42, 12, 27, 8, 32, 10
        DECLE   0, 12, 53, 14, 64, 16, 42, 10, 36, 12, 48, 14, 0, -3
        DECLE   $FFFF, GGK_SP_B_N
;; volume curves: frames 0-32 of a note (volume << 12; the last holds)
GGK_E_BRASS: DECLE $0000, $A000, $D000, $F000, $E000, $E000, $D000, $D000, $D000, $D000, $D000, $D000, $D000, $D000, $D000, $D000, $D000, $C000, $C000, $B000, $B000, $A000, $A000, $9000, $9000, $8000, $7000, $6000, $6000, $5000, $4000, $4000, $3000
GGK_E_PING: DECLE $0000, $8000, $7000, $6000, $6000, $5000, $5000, $4000, $4000, $3000, $3000, $3000, $2000, $2000, $1000, $1000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000
GGK_E_ECHO: DECLE $0000, $5000, $4000, $4000, $3000, $3000, $2000, $2000, $1000, $1000, $1000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000, $0000
        ENDI

;; ======================================================================== ;;
;;  sfx.asm -- sound effects on PSG channel C. Needs hw.asm and core_nc.asm.;;
;;    SFX_PLAY  R0 = effect, R1 = priority (0-255). Starts it unless an     ;;
;;              effect of higher priority is still playing.                 ;;
;;    SFX_STEP  call once a frame.                                          ;;
;;    SFX_STOP  silence channel C now.                                      ;;
;;  An effect is a list of steps, ended by 0:                               ;;
;;      DECLE frames, period, volume                                        ;;
;;  frames 1-255; period = tone period 1-4095 (Hz = 111861 / period), or    ;;
;;  $8000 + 1-31 for noise; volume 0-15. Channels A and B (and their mixer  ;;
;;  bits) are left alone for music.                                        ;;
;; ======================================================================== ;;
SFX_PLAY    PROC
        MVI     SFX_PTR, R2
        TSTR    R2
        BEQ     @@go
        CMP     SFX_PRI, R1             ; playing: only a priority >= it cuts in
        BLT     @@no
@@go:   MVO     R0,     SFX_PTR
        MVO     R1,     SFX_PRI
        MVII    #1,     R0
        MVO     R0,     SFX_T
@@no:   JR      R5
        ENDP

SFX_STEP    PROC
        MVI     SFX_PTR, R4
        TSTR    R4
        BEQ     @@ret
        MVI     SFX_T,  R0
        DECR    R0
        MVO     R0,     SFX_T
        BNEQ    @@ret
        MVI@    R4,     R0              ; next step
        TSTR    R0
        BEQ     SFX_STOP
        MVO     R0,     SFX_T
        MVI@    R4,     R1              ; period (or noise)
        MVI@    R4,     R2              ; volume
        MVO     R4,     SFX_PTR
        MVI     PSG_MIX, R3
        ANDI    #$1B,   R3              ; keep A and B; C tone and noise on; bits 6-7 = 0
        TSTR    R1
        BMI     @@noise
        MVO     R1,     PSG_CLO
        SWAP    R1
        MVO     R1,     PSG_CHI
        ADDI    #$20,   R3              ; C: tone on, noise off
        B       @@mix
@@noise:
        MVO     R1,     PSG_NOISE
        ADDI    #$04,   R3              ; C: noise on, tone off
@@mix:  MVO     R3,     PSG_MIX
        MVO     R2,     PSG_CVOL
@@ret:  JR      R5
        ENDP

SFX_STOP    PROC
        CLRR    R0
        MVO     R0,     SFX_PTR
        MVO     R0,     SFX_PRI
        MVO     R0,     PSG_CVOL
        MVI     PSG_MIX, R0
        ANDI    #$1B,   R0
        ADDI    #$24,   R0              ; C: tone and noise off
        MVO     R0,     PSG_MIX
        JR      R5
        ENDP

;; ======================================================================== ;;
;;  rand.asm -- random numbers (xorshift, 16 bits, period 65535).           ;;
;;    RAND      R0 = a random 16-bit number (R1 changed)                    ;;
;;    RANDN     R1 = n (1-256) -> R0 = 0 .. n-1 (R1, R2 changed)            ;;
;;  Seed: RNDSEED (core_nc.asm sets it to $ACE1; never 0). For variety between ;;
;;  games, add FRAMES to it when the player presses start.                  ;;
;;  With JLP, reading $9FFE gives a new random word every read instead.     ;;
;; ======================================================================== ;;
RAND        PROC
        MVI     RNDSEED, R0
        MOVR    R0,     R1              ; x ^= x << 7
        SLL     R1,     2
        SLL     R1,     2
        NOP                             ; (shifts are not interruptible: give the STIC a gap)
        SLL     R1,     2
        SLL     R1,     1
        XORR    R1,     R0
        MOVR    R0,     R1              ; x ^= x >> 9
        SWAP    R1
        ANDI    #$FF,   R1
        SLR     R1,     1
        XORR    R1,     R0
        MOVR    R0,     R1              ; x ^= x << 8
        SWAP    R1
        ANDI    #$FF00, R1
        XORR    R1,     R0
        MVO     R0,     RNDSEED
        JR      R5
        ENDP

RANDN       PROC                        ; (R0 AND $FF) * n / 256
        PSHR    R5
        PSHR    R1
        CALL    RAND
        PULR    R1
        ANDI    #$FF,   R0
        CLRR    R2                      ; R2 = product, 8 shift-add steps
        MVII    #8,     R5
@@l:    SARC    R0,     1               ; (SLR does not set the carry; SARC does)
        BNC     @@n
        ADDR    R1,     R2
@@n:    SLR     R2,     1
        DECR    R5
        BNEQ    @@l
        MOVR    R2,     R0
        PULR    R7
        ENDP

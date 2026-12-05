; =====================================================================
;  sound: engine roar on the noise channel, tree beeps on pulse 1
; =====================================================================

apu_init:
    lda #$0F
    sta $4015
    lda #$30
    sta $4000
    sta $4004
    sta $400C
    lda #$80
    sta $4008
    lda #$40
    sta $4017
    lda #$08
    sta $400F
    rts

sound_off:
    lda #$30
    sta $400C
    sta $4000
    lda #0
    sta snd_timer
    rts

beep_amber:
    lda #$FD
    ldy #$00
    jmp beep
beep_green:
    lda #$7E
    ldy #$00
    jmp beep
beep_red:
    lda #$F8
    ldy #$03
beep:
    pha
    lda #$BF                   ; 50% duty, constant volume 15
    sta $4000
    lda #$08
    sta $4001
    pla
    sta $4002
    tya
    ora #$08
    sta $4003
    lda #12
    sta snd_timer
    rts

sound_race:
    lda snd_timer
    beq @eng
    dec snd_timer
    bne @eng
    lda #$30
    sta $4000
@eng:
    ; engine: loudest of both cars
    lda #3
    sta t2                     ; volume
    lda #13
    sta t3                     ; noise period
    ldx #1
@c: lda car_flags,x
    and #F_CRASH
    beq @nc
    lda #12
    sta t2
    lda #15
    sta t3
    bne @nx
@nc:
    lda car_flags,x
    and #F_BURN
    beq @nb
    lda #12
    sta t2
    lda #5
    sta t3
    bne @nx
@nb:
    lda car_flags,x
    and #F_THROTTLE
    beq @nx
    lda #12
    sta t2
    lda car_sh,x
    lsr a
    lsr a
    sta t4
    lda #11
    sec
    sbc t4
    bcc @lo
    cmp #2
    bcs @set
@lo:
    lda #2
@set:
    cmp t3
    bcs @nx
    sta t3
@nx:
    dex
    bpl @c
    lda t2
    ora #$30
    sta $400C
    lda t3
    sta $400E
    rts

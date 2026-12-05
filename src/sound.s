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

; =====================================================================
;  music: two pulse channels + triangle, event lists of (note, frames)
;  note 0 = rest, $FF = end of the list (loops if the song loops)
; =====================================================================

; A = song number
music_play:
    asl a
    tay
    lda song_tab,y
    sta ptr2
    lda song_tab+1,y
    sta ptr2+1
    ldy #0
    ldx #0
@p: lda (ptr2),y
    sta mus_lo,x
    sta mus_slo,x
    iny
    lda (ptr2),y
    sta mus_hi,x
    sta mus_shi,x
    iny
    lda #1
    sta mus_tm,x
    lda #0
    sta mus_note,x
    inx
    cpx #3
    bne @p
    ldx #0
@t: lda (ptr2),y               ; transpose
    sta mus_tr,x
    iny
    inx
    cpx #3
    bne @t
    lda (ptr2),y               ; pulse duty|volume
    sta mus_dv
    iny
    lda (ptr2),y
    sta mus_dv+1
    iny
    lda (ptr2),y
    sta mus_loop
    lda #$08                   ; no sweep
    sta $4001
    sta $4005
    lda #1
    sta mus_on
    rts

music_stop:
    lda #0
    sta mus_on
    lda #$30
    sta $4000
    sta $4004
    lda #$80
    sta $4008
    rts

; silence channel X
mus_silence:
    cpx #2
    bne @p
    lda #$80
    sta $4008
    rts
@p: txa
    asl a
    asl a
    tay
    lda #$30
    sta $4000,y
    rts

music_update:
    lda mus_on
    bne @go
    rts
@go:
    ldx #2
@ch:
    lda mus_hi,x
    bne @act
    jmp @next
@act:
    dec mus_tm,x
    beq @read
    jmp @env
@read:
    lda mus_lo,x
    sta ptr2
    lda mus_hi,x
    sta ptr2+1
    ldy #0
    lda (ptr2),y
    cmp #$FF
    bne @ev
    lda mus_loop
    beq @end
    lda mus_slo,x
    sta mus_lo,x
    lda mus_shi,x
    sta mus_hi,x
    jmp @read
@end:
    lda #0
    sta mus_hi,x
    jsr mus_silence
    jmp @next
@ev:
    sta mus_note,x
    iny
    lda (ptr2),y
    sta mus_tm,x
    lda mus_lo,x
    clc
    adc #2
    sta mus_lo,x
    lda mus_hi,x
    adc #0
    sta mus_hi,x
    lda mus_note,x
    bne @on
    jsr mus_silence
    jmp @next
@on:
    clc
    adc mus_tr,x
    tay
    cpx #2
    bne @pul
    ; triangle sounds an octave below a pulse with the same period
    tya
    clc
    adc #12
    tay
    lda #$FF
    sta $4008
    lda note_lo,y
    sta $400A
    lda note_hi,y
    ora #$08
    sta $400B
    jmp @next
@pul:
    lda note_lo,y
    sta t6
    lda note_hi,y
    ora #$08
    sta t7
    lda mus_dv,x
    sta mus_vol,x
    txa
    asl a
    asl a
    tay
    lda mus_vol,x
    ora #$30
    sta $4000,y
    lda t6
    sta $4002,y
    lda t7
    sta $4003,y
    jmp @next
@env:
    cpx #2
    bne @penv
    lda mus_tm,x               ; triangle: short gap before the next note
    cmp #1
    bne @next
    lda #$80
    sta $4008
    jmp @next
@penv:
    lda mus_note,x             ; pulse: gentle decay down to volume 4
    beq @next
    lda frame_cnt
    and #3
    bne @next
    lda mus_vol,x
    and #$0F
    cmp #5
    bcc @next
    dec mus_vol,x
    txa
    asl a
    asl a
    tay
    lda mus_vol,x
    ora #$30
    sta $4000,y
@next:
    dex
    bmi @done
    jmp @ch
@done:
    lda mus_hi
    ora mus_hi+1
    ora mus_hi+2
    bne @r
    sta mus_on
@r: rts

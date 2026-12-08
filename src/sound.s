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
    sta $4004
    lda #$80                   ; triangle off
    sta $4008
    sta $400B
    lda #0
    sta snd_timer
    lda #$FF
    sta eng_hi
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
    ; ---- nitro engine: each car's rpm chases a target; the sound follows
    ; the busiest car. Layers: noise = crackle and misfire bangs, pulse 2 =
    ; low buzzy exhaust note, triangle = sub-bass rumble an octave down.
    ldx #1
@c: lda #50                    ; idle
    sta t0
    lda car_phase,x
    cmp #2
    bcc @live
    lda #0                     ; past the finish: engine shut off
    sta t0
    beq @tg
@live:
    lda car_flags,x
    and #(F_SPIN|F_CRASH)
    bne @full
    lda car_flags,x
    and #F_BURN
    beq @nb
    lda #190                   ; burnout: light throttle, tires spinning
    bne @rt
@nb:
    lda car_flags,x
    and #F_THROTTLE
    beq @tg
    lda car_phase,x
    beq @full                  ; blipping the throttle before the run
    lda car_sh,x               ; on the run: 225 rising to full with speed
    clc
    adc #225
    bcc @rt
@full:
    lda #255
@rt:
    sta t0
@tg:
    lda eng_rpm,x              ; revs up fast, drops slower
    cmp t0
    beq @nx
    bcs @dn
    adc #14
    bcs @top
    cmp t0
    bcc @st
@top:
    lda t0
    bcs @st
@dn:
    sbc #7
    bcc @low
    cmp t0
    bcs @st
@low:
    lda t0
@st:
    sta eng_rpm,x
@nx:
    dex
    bpl @c

    lda eng_rpm                ; t1 = rpm of the louder car
    cmp eng_rpm+1
    bcs @m
    lda eng_rpm+1
@m: sta t1
    ldx #0                     ; crashed: one big roar on the noise channel
    lda car_flags
    ora car_flags+1
    and #F_CRASH
    beq @nocr
    lda #$3F
    sta $400C
    lda #15
    sta $400E
    bne @pul
@nocr:
    lda t1
    cmp #8
    bcs @run
    jmp @silent
@run:
    ; misfire bangs: the countdown runs faster with rpm; at idle that is the
    ; lumpy "brap-brap", near full revs it blurs into a continuous crackle
    lda t1
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc #1
    sta t2
    lda eng_lope
    sec
    sbc t2
    sta eng_lope
    bcs @nobang
    jsr rand
    and #7
    adc #10
    sta eng_lope
    ldx #1                     ; X = 1: bang this frame
@nobang:
    ; noise: period 13 (deep) at idle down to 6 at full revs
    lda t1
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a                      ; 0..7
    sta t2
    lda #13
    sec
    sbc t2
    cpx #1
    bne @np2
    sbc #3                     ; a bang is sharper
@np2:
    sta $400E
    ; noise volume: loud with rpm, random jitter = crackle
    lda t1
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a                      ; 0..7
    clc
    adc #6                     ; 6..13
    sta t2
    jsr rand
    and #3
    sta t3
    lda t2
    sec
    sbc t3
    cpx #1
    bne @nv
    lda #15
@nv:
    ora #$30
    sta $400C
@pul:
    ; pulse 2: 12.5% duty buzz, ~55 Hz idle up to ~220 Hz, with jitter
    lda t1                     ; period = 2040 - rpm*6
    sta t2
    lda #0
    sta t3
    asl t2
    rol t3                     ; rpm*2
    lda t2
    clc
    adc t1
    sta t2
    lda t3
    adc #0
    sta t3                     ; rpm*3
    asl t2
    rol t3                     ; rpm*6
    lda #<2040
    sec
    sbc t2
    sta t2
    lda #>2040
    sbc t3
    sta t3
    jsr rand
    and #15
    clc
    adc t2
    sta t2
    bcc @pj
    inc t3
@pj:
    lda #$38                   ; duty 12.5%, constant volume 8
    cpx #1
    bne @pv
    lda #$3C                   ; volume 12 on a bang
@pv:
    sta $4004
    lda #$08
    sta $4005
    lda t2
    sta $4006
    lda t3
    cmp eng_hi                 ; rewriting the high byte restarts the
    beq @tri                   ; wave (a click), so only on a change
    sta eng_hi
    ora #$08
    sta $4007
@tri:
    ; triangle: same period register value = an octave below the pulse
    lda #$FF
    sta $4008
    lda t2
    sta $400A
    lda t3
    ora #$08
    sta $400B
    rts
@silent:
    lda #$30
    sta $400C
    sta $4004
    lda #$80
    sta $4008
    lda #$FF
    sta eng_hi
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

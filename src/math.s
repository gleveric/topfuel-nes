; =====================================================================
;  math helpers
; =====================================================================

; m_res = m_a * m_b  (m_a destroyed; X,Y preserved)
mul8:
    lda #8
    sta m_cnt
    lda #0
    lsr m_a
@l: bcc @s
    clc
    adc m_b
@s: ror a
    ror m_a
    dec m_cnt
    bne @l
    sta m_res+1
    lda m_a
    sta m_res
    rts

; mr (24) = mw (16) * m_b (8)
mul16x8:
    lda mw
    sta m_a
    jsr mul8
    lda m_res
    sta mr
    lda m_res+1
    sta mr+1
    lda mw+1
    sta m_a
    jsr mul8
    lda m_res
    clc
    adc mr+1
    sta mr+1
    lda m_res+1
    adc #0
    sta mr+2
    rts

; d_num (24) = d_num / d_den (16), remainder d_rem
div24_16:
    lda #0
    sta d_rem
    sta d_rem+1
    lda #24
    sta m_cnt
@l: asl d_num
    rol d_num+1
    rol d_num+2
    rol d_rem
    rol d_rem+1
    lda d_rem
    sec
    sbc d_den
    sta d_tmp
    lda d_rem+1
    sbc d_den+1
    bcc @s
    sta d_rem+1
    lda d_tmp
    sta d_rem
    inc d_num
@s: dec m_cnt
    bne @l
    rts

; dw (16) -> dec_buf[0..4] (ten-thousands .. ones)
bin16_dec:
    ldx #0
@d: ldy #0
@s: lda dw
    sec
    sbc pow10_lo,x
    sta t7
    lda dw+1
    sbc pow10_hi,x
    bcc @done
    sta dw+1
    lda t7
    sta dw
    iny
    bne @s
@done:
    tya
    sta dec_buf,x
    inx
    cpx #4
    bne @d
    lda dw
    sta dec_buf+4
    rts
pow10_lo: .byte <10000, <1000, <100, <10
pow10_hi: .byte >10000, >1000, >100, >10

; ticks (d_num, 24 bit, 10us) -> dw = milliseconds
ticks_to_ms:
    lda #100
    sta d_den
    lda #0
    sta d_den+1
    jsr div24_16
    lda d_num
    sta dw
    lda d_num+1
    sta dw+1
    lda d_num+2                ; clamp to 65535
    beq @ok
    lda #$FF
    sta dw
    sta dw+1
@ok:
    rts

; format dw (ms) as "D.DDD" into txt[0..4]; values >= 10000 show 9.999
fmt_time:
    lda dw+1
    cmp #>10000
    bcc @ok
    bne @clamp
    lda dw
    cmp #<10000
    bcc @ok
@clamp:
    lda #<9999
    sta dw
    lda #>9999
    sta dw+1
@ok:
    jsr bin16_dec
    lda dec_buf+1
    ora #T_DIGIT
    sta txt
    lda #T_DOT
    sta txt+1
    lda dec_buf+2
    ora #T_DIGIT
    sta txt+2
    lda dec_buf+3
    ora #T_DIGIT
    sta txt+3
    lda dec_buf+4
    ora #T_DIGIT
    sta txt+4
    rts

; format dw (hundredths of mph) as "DDD.DD" into txt[0..5]
fmt_mph:
    jsr bin16_dec
    lda dec_buf
    beq @b
    ora #T_DIGIT
@b: sta txt
    lda dec_buf+1
    ora #T_DIGIT
    sta txt+1
    lda dec_buf+2
    ora #T_DIGIT
    sta txt+2
    lda #T_DOT
    sta txt+3
    lda dec_buf+3
    ora #T_DIGIT
    sta txt+4
    lda dec_buf+4
    ora #T_DIGIT
    sta txt+5
    rts

; fill txt[0..A-1] with dashes, putting a dot at position X ($FF = none)
fmt_dashes:
    stx t7
    tay
    dey
@l: lda #T_DASH
    cpy t7
    bne @s
    lda #T_DOT
@s: sta txt,y
    dey
    bpl @l
    rts

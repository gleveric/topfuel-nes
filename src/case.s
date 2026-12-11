; =====================================================================
;  Trophy case and career stats of Driver 1 (the left lane / P1 car),
;  kept in battery RAM. Page 0: trophies won at each season event, at a
;  National Event, and Season Championships. Page 1: career stats.
;  Lives in the fixed bank, which has the room.
; =====================================================================
.segment "FIXED"

; offsets of the stats from st_runs (st_runs,x addressing)
ST_RUNS    = st_runs - st_runs
ST_WINS    = st_wins - st_runs
ST_LOSS    = st_loss - st_runs
ST_FIN     = st_fin - st_runs
ST_ETSUM   = st_etsum - st_runs
ST_MPHSUM  = st_mphsum - st_runs
ST_RTN     = st_rtn - st_runs
ST_RTSUM   = st_rtsum - st_runs
ST_PERF    = st_perf - st_runs
ST_RED     = st_red - st_runs
ST_CROSS   = st_cross - st_runs
ST_CRASH   = st_crash - st_runs
ST_HOLE    = st_hole - st_runs
ST_STREAK  = st_streak - st_runs
ST_BSTREAK = st_bstreak - st_runs
ST_BET     = st_bet - st_runs
ST_TMPH    = st_tmph - st_runs
ST_BRT     = st_brt - st_runs
ST_EVW     = st_evw - st_runs
ST_NEW     = st_new - st_runs
ST_CHAMP   = st_champ - st_runs
ST_SIZE    = st_sum - st_runs

; ---------------------------------------------------------------------
;  battery RAM block
; ---------------------------------------------------------------------
; at power on: keep a valid block, otherwise start a fresh career
st_check:
    ldx #3
@m: lda st_magic,x
    cmp st_magic_str,x
    bne st_reset
    dex
    bpl @m
    jsr st_calc
    cmp st_sum
    bne st_reset
    rts

st_reset:
    lda #0
    ldx #ST_SIZE-1
@z: sta st_runs,x
    dex
    bpl @z
    lda #$FF                   ; no best ET / reaction time yet
    sta st_bet
    sta st_bet+1
    sta st_brt
    sta st_brt+1
    ldx #3
@w: lda st_magic_str,x
    sta st_magic,x
    dex
    bpl @w
    ; fall through
st_seal:
    jsr st_calc
    sta st_sum
    rts

st_calc:
    lda #$6B
    ldx #0
@l: clc
    adc st_runs,x
    eor #$A5
    inx
    cpx #ST_SIZE
    bne @l
    rts

st_magic_str: .byte "STAT"

; 16-bit counter at offset X + 1 (stays at 65535)
st_inc:
    inc st_runs,x
    bne @r
    inc st_runs+1,x
    bne @r
    lda #$FF
    sta st_runs,x
    sta st_runs+1,x
@r: rts

; 32-bit sum at offset X += dw
st_add:
    clc
    lda st_runs,x
    adc dw
    sta st_runs,x
    lda st_runs+1,x
    adc dw+1
    sta st_runs+1,x
    bcc @r
    inc st_runs+2,x
    bne @r
    inc st_runs+3,x
@r: rts

; 16-bit value at offset X = dw if dw is smaller (st_min) / larger (st_max)
st_min:
    lda dw
    cmp st_runs,x
    lda dw+1
    sbc st_runs+1,x
    bcc st_put
    rts
st_max:
    lda st_runs,x
    cmp dw
    lda st_runs+1,x
    sbc dw+1
    bcc st_put
    rts
st_put:
    lda dw
    sta st_runs,x
    lda dw+1
    sta st_runs+1,x
    rts

; 8-bit trophy count at offset X + 1 (at most 99), then save
st_bump:
    lda st_runs,x
    cmp #99
    bcs @r
    inc st_runs,x
@r: jmp st_seal

; ---------------------------------------------------------------------
;  recording (called once per run from slip_init, after compute_results)
; ---------------------------------------------------------------------
stats_record:
    ldx #ST_RUNS
    jsr st_inc
    ; fouls
    lda car_dq
    cmp #1
    bne @nred
    ldx #ST_RED
    jsr st_inc
@nred:
    lda car_dq
    cmp #2
    beq @cl
    lda car_xfoul              ; centerline after a red light
    cmp #2
    bne @ncl
@cl:
    ldx #ST_CROSS
    jsr st_inc
@ncl:
    lda car_flags
    and #F_CRASH
    beq @ncr
    ldx #ST_CRASH
    jsr st_inc
@ncr:
    ; reaction time (a red light has none)
    lda car_flags
    and #F_BEAMOUT
    beq @nrt
    lda car_rth
    bmi @nrt
    sta d_num+2
    lda car_rtm
    sta d_num+1
    lda car_rtl
    sta d_num
    jsr ticks_to_ms
    ldx #ST_RTN
    jsr st_inc
    ldx #ST_RTSUM
    jsr st_add
    ldx #ST_BRT
    jsr st_min
    lda dw+1
    bne @nrt
    lda dw
    cmp #10
    bcs @nrt
    ldx #ST_PERF
    jsr st_inc
@nrt:
    ; ET and MPH of a run with a 1000 ft time
    ldx #0
    jsr car_et_ms
    bcs @net
    ldx #ST_FIN
    jsr st_inc
    ldx #ST_ETSUM
    jsr st_add
    ldx #ST_BET
    jsr st_min
    lda car_mphl+1             ; car 0, 1000 ft
    sta dw
    lda car_mphh+1
    sta dw+1
    ldx #ST_MPHSUM
    jsr st_add
    ldx #ST_TMPH
    jsr st_max
@net:
    ; win / loss (qualifying runs have no opponent result)
    lda game_mode
    beq @dec
    lda ne_stage
    beq @done
@dec:
    lda winner
    beq @won
    cmp #1
    bne @done                  ; no winner
    ldx #ST_LOSS
    jsr st_inc
    lda #0
    sta st_streak
    sta st_streak+1
    beq @done
@won:
    ldx #ST_WINS
    jsr st_inc
    ldx #ST_STREAK
    jsr st_inc
    lda st_streak
    sta dw
    lda st_streak+1
    sta dw+1
    ldx #ST_BSTREAK
    jsr st_max
    ; holeshot: both clean, and the win came with the slower ET
    lda car_dq
    ora car_dq+1
    bne @done
    ldx #1
    jsr car_et_ms
    bcs @done
    lda dw
    sta mw
    lda dw+1
    sta mw+1
    ldx #0
    jsr car_et_ms
    bcs @done
    lda mw                     ; opponent's ET < ours?
    cmp dw
    lda mw+1
    sbc dw+1
    bcs @done
    ldx #ST_HOLE
    jsr st_inc
@done:
    jmp st_seal

; a National Event was won: a Season event's trophy, or a National Event trophy
st_event_won:
    ldx #ST_NEW
    lda game_mode
    cmp #2
    bne @b
    lda sea_ev
    clc
    adc #ST_EVW
    tax
@b: jmp st_bump

st_title_won:
    ldx #ST_CHAMP
    jmp st_bump

; ---------------------------------------------------------------------
;  the screen
; ---------------------------------------------------------------------
case_init:
    jsr sea_screen             ; PPU off, cleared
    lda case_page
    bne @stats
    jsr case_trophies
    jmp @show
@stats:
    jsr case_stats
@show:
    PRINT 2, 27, str_case_h
    lda #<case_pal
    sta ptr
    lda #>case_pal
    sta ptr+1
    jsr load_palette
    lda #ST_CASE
    sta game_state
    jmp ppu_on

case_frame:
    lda pad_new
    ora pad_new+1
    sta t0
    and #(BTN_B|BTN_SEL|BTN_START)
    beq @np
    jmp title_init
@np:
    lda t0
    and #(BTN_LEFT|BTN_RIGHT|BTN_A)
    beq @out
    lda case_page
    eor #1
    sta case_page
    jmp case_init
@out:
    lda #1
    sta upd_ready
    rts

; ---- page 0: trophies
case_trophies:
    PCTR 2, str_case
    lda #0
    sta oam_idx
    sta case_i
@slot:
    ldx case_i                 ; two name lines and "WON nn" right of the trophy
    lda tc_l1_lo,x
    sta ptr
    lda tc_l1_hi,x
    sta ptr+1
    lda tc_row,x
    jsr tc_text
    ldx case_i
    lda tc_l2_lo,x
    sta ptr
    lda tc_l2_hi,x
    sta ptr+1
    lda tc_row,x
    clc
    adc #1
    jsr tc_text
    lda #<str_won
    sta ptr
    lda #>str_won
    sta ptr+1
    ldx case_i
    lda tc_row,x
    clc
    adc #2
    jsr tc_text
    ldx case_i
    ldy tc_cnt,x
    lda st_runs,y
    jsr print_num2
    ; the trophy: gold when won, grey when not yet
    ldx case_i
    ldy tc_cnt,x
    jsr tc_pal
    lda tc_col,x
    asl a
    asl a
    asl a
    sta t0
    lda tc_row,x
    asl a
    asl a
    asl a
    sta t1
    jsr spr_trophy
    inc case_i
    lda case_i
    cmp #6
    bne @slot
    ; Season Championships: the big trophy
    PRINT 8, 20, str_schamp2
    PRINT 8, 22, str_titles
    lda st_champ
    jsr print_num2
    ldy #ST_CHAMP
    jsr tc_pal
    lda #16
    sta t0
    lda #152
    sta t1
    jsr spr_bigtrophy
    ; total
    PRINT 8, 25, str_total
    lda #0
    sta dw
    sta dw+1
    ldx #ST_EVW
@sum:
    lda st_runs,x
    clc
    adc dw
    sta dw
    bcc @nc
    inc dw+1
@nc:
    inx
    cpx #ST_CHAMP+1
    bne @sum
    lda #25
    jmp print_num5_at

; string at ptr on row A, 4 columns right of slot case_i's trophy
tc_text:
    pha
    ldx case_i
    lda tc_col,x
    clc
    adc #4
    tay
    pla
    jsr rc_addr
    jmp print_at

; t2 = sprite palette for the trophy count at offset Y (gold 2, grey 1)
tc_pal:
    lda #1
    sta t2
    lda st_runs,y
    beq @r
    inc t2
@r: rts

; small trophy (24x32, 6 sprites) at x = t0, y = t1, palette t2, from OAM byte oam_idx
spr_trophy:
    ldx oam_idx
    ldy #0
@l: lda t1
    clc
    adc tro_dy,y
    sec
    sbc #1
    sta OAM,x
    lda tro_tile,y
    sta OAM+1,x
    lda t2
    sta OAM+2,x
    lda t0
    clc
    adc tro_dx,y
    sta OAM+3,x
    inx
    inx
    inx
    inx
    iny
    cpy #6
    bne @l
    stx oam_idx
    ldx case_i
    rts

; season trophy (32x48, 12 sprites), same arguments
spr_bigtrophy:
    ldx oam_idx
    ldy #0
@l: tya
    and #$FC                   ; row * 4
    asl a
    asl a                      ; row * 16
    clc
    adc t1
    sec
    sbc #1
    sta OAM,x
    tya
    clc
    adc #64                    ; pairs 64..75
    asl a
    ora #1
    sta OAM+1,x
    lda t2
    sta OAM+2,x
    tya
    and #3
    asl a
    asl a
    asl a                      ; col * 8
    clc
    adc t0
    sta OAM+3,x
    inx
    inx
    inx
    inx
    iny
    cpy #12
    bne @l
    stx oam_idx
    rts

; ---- page 1: career stats
case_stats:
    PCTR 2, str_career
    NTADDR 11, 3
    jsr set_addr
    ldx #0
@nm:
    lda name1,x
    sta PPUDATA
    inx
    cpx #NAME_LEN
    bne @nm
    PRINT 2, 5, str_c_runs
    PRINT 2, 6, str_c_wins
    PRINT 2, 7, str_c_loss
    PRINT 2, 8, str_c_pct
    PRINT 2, 9, str_c_streak
    PRINT 2, 10, str_c_bstreak
    PRINT 2, 12, str_c_aet
    PRINT 2, 13, str_c_amph
    PRINT 2, 14, str_c_art
    PRINT 2, 16, str_c_bet
    PRINT 2, 17, str_c_tmph
    PRINT 2, 18, str_c_brt
    PRINT 2, 20, str_c_hole
    PRINT 2, 21, str_c_perf
    PRINT 2, 22, str_c_red
    PRINT 2, 23, str_c_cross
    PRINT 2, 24, str_c_crash
    ; counts
    ldx #ST_RUNS
    lda #5
    jsr val_cnt
    ldx #ST_WINS
    lda #6
    jsr val_cnt
    ldx #ST_LOSS
    lda #7
    jsr val_cnt
    ldx #ST_STREAK
    lda #9
    jsr val_cnt
    ldx #ST_BSTREAK
    lda #10
    jsr val_cnt
    ldx #ST_HOLE
    lda #20
    jsr val_cnt
    ldx #ST_PERF
    lda #21
    jsr val_cnt
    ldx #ST_RED
    lda #22
    jsr val_cnt
    ldx #ST_CROSS
    lda #23
    jsr val_cnt
    ldx #ST_CRASH
    lda #24
    jsr val_cnt
    ; win percentage
    lda st_wins
    clc
    adc st_loss
    sta d_den
    lda st_wins+1
    adc st_loss+1
    sta d_den+1
    ora d_den
    bne @pc
    lda #3
    ldx #$FF
    jsr fmt_dashes
    lda #8
    ldy #27
    jsr rc_addr
    lda #3
    jsr print_txt
    jmp @avg
@pc:
    lda st_wins
    sta mw
    lda st_wins+1
    sta mw+1
    lda #100
    sta m_b
    jsr mul16x8
    lda mr
    sta d_num
    lda mr+1
    sta d_num+1
    lda mr+2
    sta d_num+2
    jsr div24_16
    lda d_num
    sta dw
    lda d_num+1
    sta dw+1
    lda #8
    jsr print_num5_at
@avg:
    ; averages
    ldx #ST_ETSUM
    ldy #ST_FIN
    jsr st_avg
    lda #12
    jsr val_time
    ldx #ST_MPHSUM
    ldy #ST_FIN
    jsr st_avg
    lda #13
    jsr val_mph
    ldx #ST_RTSUM
    ldy #ST_RTN
    jsr st_avg
    lda #14
    jsr val_time
    ; bests
    lda st_bet
    sta dw
    lda st_bet+1
    sta dw+1
    and dw
    cmp #$FF                   ; carry set = none
    lda #16
    jsr val_time
    lda st_tmph
    sta dw
    lda st_tmph+1
    sta dw+1
    ora dw
    clc
    bne @hv
    sec
@hv:
    lda #17
    jsr val_mph
    lda st_brt
    sta dw
    lda st_brt+1
    sta dw+1
    and dw
    cmp #$FF
    lda #18
    jmp val_time

; 16-bit stat at offset X, right aligned in columns 25-29 of row A
val_cnt:
    pha
    lda st_runs,x
    sta dw
    lda st_runs+1,x
    sta dw+1
    pla
; dw as 5 characters right aligned in columns 25-29 of row A
print_num5_at:
    ldy #25
    jsr rc_addr
    jsr set_addr
    jsr bin16_dec
    ldx #0
    ldy #0
@l: lda dec_buf,x
    bne @dig
    cpy #0
    bne @dig
    cpx #4
    beq @dig
    lda #T_SPACE
    sta PPUDATA
    jmp @n
@dig:
    ldy #1
    ora #T_DIGIT
    sta PPUDATA
@n: inx
    cpx #5
    bne @l
    rts

; dw (ms) as D.DDD in columns 25-29 of row A; carry set prints -.---
val_time:
    sta case_row
    bcc @t
    lda #5
    ldx #1
    jsr fmt_dashes
    jmp @p
@t: jsr fmt_time
@p: lda case_row
    ldy #25
    jsr rc_addr
    lda #5
    jmp print_txt

; dw (hundredths) as DDD.DD in columns 24-29 of row A; carry set prints ---.--
val_mph:
    sta case_row
    bcc @t
    lda #6
    ldx #3
    jsr fmt_dashes
    jmp @p
@t: jsr fmt_mph
@p: lda case_row
    ldy #24
    jsr rc_addr
    lda #6
    jmp print_txt

; dw = 32-bit sum at offset X / 16-bit count at offset Y; carry set if the count is 0
st_avg:
    lda st_runs,y
    sta d_den
    lda st_runs+1,y
    sta d_den+1
    ora d_den
    bne @go
    sec
    rts
@go:
    ldy #0
@c: lda st_runs,x
    sta case_n,y
    inx
    iny
    cpy #4
    bne @c
    lda #0
    sta d_rem
    sta d_rem+1
    ldx #32
@l: asl case_n
    rol case_n+1
    rol case_n+2
    rol case_n+3
    rol d_rem
    rol d_rem+1
    bcs @sub                   ; past 16 bits: surely >= the divisor
    lda d_rem
    cmp d_den
    lda d_rem+1
    sbc d_den+1
    bcc @s
@sub:
    lda d_rem
    sec
    sbc d_den
    sta d_rem
    lda d_rem+1
    sbc d_den+1
    sta d_rem+1
    inc case_n
@s: dex
    bne @l
    lda case_n
    sta dw
    lda case_n+1
    sta dw+1
    clc
    rts

; ---- data
; trophy slots: 3 rows of 2 (column, row of the trophy's top-left tile)
tc_col:   .byte 1, 18, 1, 18, 1, 18
tc_row:   .byte 4, 4, 9, 9, 14, 14
tc_cnt:   .byte ST_EVW, ST_EVW+1, ST_EVW+2, ST_EVW+3, ST_EVW+4, ST_NEW
tc_l1_lo: .byte <str_t0a, <str_t1a, <str_t2a, <str_t3a, <str_t4a, <str_t5a
tc_l1_hi: .byte >str_t0a, >str_t1a, >str_t2a, >str_t3a, >str_t4a, >str_t5a
tc_l2_lo: .byte <str_t0b, <str_t1b, <str_t2b, <str_t3b, <str_t4b, <str_t5b
tc_l2_hi: .byte >str_t0b, >str_t1b, >str_t2b, >str_t3b, >str_t4b, >str_t5b
str_t0a:  .byte "GATOR-",TXT_END
str_t0b:  .byte "NATIONALS",TXT_END
str_t1a:  .byte "N. ENGLAND",TXT_END
str_t1b:  .byte "NATIONALS",TXT_END
str_t2a:  .byte "BRAINERD",TXT_END
str_t2b:  .byte "NATIONALS",TXT_END
str_t3a:  .byte "U.S.",TXT_END
str_t3b:  .byte "NATIONALS",TXT_END
str_t4a:  .byte "NHRA",TXT_END
str_t4b:  .byte "FINALS",TXT_END
str_t5a:  .byte "NATIONAL",TXT_END
str_t5b:  .byte "EVENT",TXT_END
str_won:  .byte "WON ",TXT_END
str_titles: .byte "TITLES ",TXT_END
str_total:  .byte "TOTAL TROPHIES",TXT_END

str_m_case:   .byte "TROPHY CASE",TXT_END
str_case:     .byte "TROPHY CASE",TXT_END
str_career:   .byte "CAREER STATS",TXT_END
str_case_h:   .byte "LEFT/RIGHT = PAGE   B = BACK",TXT_END
str_c_runs:   .byte "RUNS",TXT_END
str_c_wins:   .byte "WINS",TXT_END
str_c_loss:   .byte "LOSSES",TXT_END
str_c_pct:    .byte "WIN PERCENTAGE",TXT_END
str_c_streak: .byte "WIN STREAK",TXT_END
str_c_bstreak:.byte "BEST WIN STREAK",TXT_END
str_c_aet:    .byte "AVERAGE ET",TXT_END
str_c_amph:   .byte "AVERAGE MPH",TXT_END
str_c_art:    .byte "AVERAGE R/T",TXT_END
str_c_bet:    .byte "BEST ET",TXT_END
str_c_tmph:   .byte "TOP SPEED",TXT_END
str_c_brt:    .byte "BEST R/T",TXT_END
str_c_hole:   .byte "HOLESHOT WINS",TXT_END
str_c_perf:   .byte "LIGHTS UNDER .010",TXT_END
str_c_red:    .byte "RED LIGHTS",TXT_END
str_c_cross:  .byte "CENTERLINE FOULS",TXT_END
str_c_crash:  .byte "CRASHES",TXT_END

; menu palette with sprite palette 1 in greys (trophies not won yet)
case_pal:
    .byte $0F,$30,$16,$28, $0F,$10,$28,$30, $0F,$2A,$28,$30, $0F,$00,$10,$30
    .byte $0F,$0F,$16,$30, $0F,$2D,$00,$10, $0F,$07,$28,$38, $0F,$30,$27,$16

.segment "CODE"

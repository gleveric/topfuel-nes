; =====================================================================
;  Season: 5 national events, NHRA points, sponsor upgrades for the car
;  (tires, engine, chassis, 3 levels each), points standings after every
;  event, Season Champion at the end. Progress is saved to battery RAM
;  after every event and every upgrade.
; =====================================================================

SEA_EVENTS = 5

.macro PCTR row, str
    lda #<str
    sta ptr
    lda #>str
    sta ptr+1
    lda #row
    jsr print_ctr
.endmacro

; ---- jump table for the season screens and the trophy case (main loop: states 7..12)
sea_dispatch:
    sec
    sbc #ST_SHOP
    asl a
    tax
    lda sea_frames+1,x
    pha
    lda sea_frames,x
    pha
    rts
sea_frames:
    .word shop_frame-1, event_frame-1, sea_stand_frame-1, sfinal_frame-1, scont_frame-1, case_frame-1

; ---------------------------------------------------------------------
;  battery save of sea_ev .. ne_pick
; ---------------------------------------------------------------------
sea_calc_sum:
    lda #$3C
    ldx #0
@l: clc
    adc sv_sea,x
    eor #$5A
    inx
    cpx #SEA_BYTES
    bne @l
    rts

sea_save:
    ldx #SEA_BYTES-1
@c: lda sea_ev,x
    sta sv_sea,x
    dex
    bpl @c
    ldx #3
@m: lda sea_magic_str,x
    sta sv_sea_magic,x
    dex
    bpl @m
    jsr sea_calc_sum
    sta sv_sea_sum
    rts

; carry set if a season in progress is saved
sea_valid:
    ldx #3
@m: lda sv_sea_magic,x
    cmp sea_magic_str,x
    bne @no
    dex
    bpl @m
    jsr sea_calc_sum
    cmp sv_sea_sum
    bne @no
    lda sv_sea                 ; event 0..4 still to run
    cmp #SEA_EVENTS
    bcs @no
    sec
    rts
@no:
    clc
    rts

sea_load:
    ldx #SEA_BYTES-1
@c: lda sv_sea,x
    sta sea_ev,x
    dex
    bpl @c
    rts

sea_clear:
    lda #0
    sta sv_sea_magic
    rts

sea_magic_str: .byte "SEA2"
sea_old_str:   .byte "SEAS"

; power on: the driver picked last time, and a season saved by a version with 20
; drivers (0-18, the player 19) carries on with the new one at 0 points
OLD_FIELD = 20
OLD_BYTES = 1 + 2*OLD_FIELD + 4
sea_boot:
    ldx #3
@m: lda sv_old_magic,x
    cmp sea_old_str,x
    bne @pick
    dex
    bpl @m
    lda #$3C
    ldx #0
@s: clc
    adc sv_old,x
    eor #$5A
    inx
    cpx #OLD_BYTES
    bne @s
    cmp sv_old_sum
    bne @pick
    ldx #OLD_FIELD-2
@p: lda sv_old+1,x
    sta pts_lo,x
    lda sv_old+1+OLD_FIELD,x
    sta pts_hi,x
    dex
    bpl @p
    lda sv_old+OLD_FIELD
    sta pts_lo+NE_ME
    lda sv_old+2*OLD_FIELD
    sta pts_hi+NE_ME
    lda #0
    sta pts_lo+NE_RIVAL
    sta pts_hi+NE_RIVAL
    sta ne_pick
    sta sv_old_magic
    ldx #3                     ; up_lvl, up_avail
@u: lda sv_old+1+2*OLD_FIELD,x
    sta up_lvl,x
    dex
    bpl @u
    lda sv_old
    sta sea_ev
    jsr sea_save
@pick:
    lda sv_pick
    cmp #1
    beq @one
    lda #0
@one:
    sta ne_pick
    rts

; ---------------------------------------------------------------------
;  start from the title menu
; ---------------------------------------------------------------------
season_start:
    lda #1
    sta num_players
    jsr sea_valid
    bcc season_new
    jmp scont_init

season_new:
    lda #0
    sta sea_ev
    sta up_lvl
    sta up_lvl+1
    sta up_lvl+2
    ldx #NE_FIELD-1
@z: sta pts_lo,x
    sta pts_hi,x
    dex
    bpl @z
    lda #3                     ; three upgrades to fit before the first race
    sta up_avail
    lda #0
    sta sea_sel
    jsr sea_save
    jmp shop_init

; carry set if there is an upgrade to fit and room for it
shop_needed:
    lda up_avail
    beq @no
    lda up_lvl
    and up_lvl+1
    and up_lvl+2
    cmp #3
    beq @no
    sec
    rts
@no:
    clc
    rts

; ---------------------------------------------------------------------
;  per-event hooks (called from the national event code)
; ---------------------------------------------------------------------
sea_event_begin:
    ldx #NE_FIELD-1
    lda #0
@l: sta rw,x
    dex
    bpl @l
    lda pts_lo+NE_ME
    sta sea_pts0
    lda pts_hi+NE_ME
    sta sea_pts0+1
    rts

; a qualifying session starts: nobody has a time in it yet
ses_begin:
    ldx #NE_FIELD-1
    lda #$FF
@l: sta ss_lo,x
    sta ss_hi,x
    dex
    bpl @l
    rts

; a session ended: bonus points for the quickest three (four at the big two)
ses_bonus:
    lda game_mode
    cmp #2
    bne @r
    jsr sea_big
    asl a
    asl a
    sta t6                     ; index into ses_pts
    lda #4
    sta t5
@k: lda #$FF
    sta t4
    sta mw
    sta mw+1
    ldy #0
@f: lda ss_lo,y
    cmp mw
    lda ss_hi,y
    sbc mw+1
    bcs @nf                    ; not quicker (no time = $FFFF never is)
    lda ss_lo,y
    sta mw
    lda ss_hi,y
    sta mw+1
    sty t4
@nf:
    iny
    cpy #NE_FIELD
    bne @f
    ldx t4
    cpx #$FF
    beq @r
    ldy t6
    lda ses_pts,y
    jsr add_pts
    lda #$FF
    sta ss_lo,x
    sta ss_hi,x
    inc t6
    dec t5
    bne @k
@r: rts

; A = 1 at the U.S. Nationals and the Finals (bigger points), else 0
sea_big:
    lda sea_ev
    cmp #3
    lda #0
    rol a
    rts

; X = driver, A = points to add (X, Y kept)
add_pts:
    clc
    adc pts_lo,x
    sta pts_lo,x
    bcc @r
    inc pts_hi,x
@r: rts

; ---- car performance for this race (race_init)
set_perf:
    lda #0
    sta car_pen_lo
    sta car_pen_lo+1
    sta car_pen_hi
    sta car_pen_hi+1
    lda game_mode
    cmp #2
    bne @r
    lda #3                     ; chassis: 4 per missing level, everywhere
    sec
    sbc up_lvl+2
    asl a
    asl a
    sta t0
    lda #3                     ; tires: 6 per missing level, below ~200 mph
    sec
    sbc up_lvl
    jsr @x6
    sta car_pen_lo
    lda #3                     ; engine: 6 per missing level, above it
    sec
    sbc up_lvl+1
    jsr @x6
    sta car_pen_hi
    lda ne_opp                 ; computer: lower-ranked drivers are slower
    cmp #NE_RIVAL
    bne @rk
    lda #10                    ; NE_RIVAL: mid-field, as in drv_skill
@rk:
    sta t0
    lsr a
    clc
    adc t0
    sta car_pen_lo+1
    sta car_pen_hi+1
@r: rts
@x6:
    sta t1
    asl a
    adc t1
    asl a
    clc
    adc t0
    rts

; ---------------------------------------------------------------------
;  event over (won, lost, or did not qualify): finish the ladder,
;  hand out the points, sponsor bonus, standings
; ---------------------------------------------------------------------
sea_lost:
    ldx #0                     ; the player's opponent takes the player's slot
@l: lda ne_ladder,x
    cmp #NE_ME
    bne @n
    lda ne_opp
    sta ne_ladder,x
@n: inx
    cpx #16
    bne @l
    ; fall through
sea_event_done:
@lp:
    lda ne_cnt
    cmp #2
    bcc @done
    jsr ne_advance
    jmp @lp
@done:
    jsr sea_award
    lda pts_lo+NE_ME           ; points earned at this event
    sec
    sbc sea_pts0
    sta sea_pts0
    lda pts_hi+NE_ME
    sbc sea_pts0+1
    sta sea_pts0+1
    lda #0
    sta sea_bonus
    lda sea_ev
    cmp #SEA_EVENTS-1
    bcs @nob                   ; no parts after the last event
    lda rw+NE_ME               ; sponsor: one part plus one per round win
    clc
    adc #1
    sta t0
    lda up_lvl                 ; ... but never more than the car can take
    clc
    adc up_lvl+1
    adc up_lvl+2
    adc up_avail
    sta t1
    lda #9
    sec
    sbc t1
    cmp t0
    bcs @ok
    sta t0
@ok:
    lda t0
    sta sea_bonus
    clc
    adc up_avail
    sta up_avail
@nob:
    inc sea_ev
    jsr sea_save
    jmp sea_stand_init

sea_award:
    jsr sea_big
    sta t6
    ldx #NE_FIELD-1            ; one valid qualifying attempt: 10 (15)
@a: lda ne_best_lo,x
    and ne_best_hi,x
    cmp #$FF
    beq @na
    ldy t6
    lda att_pts,y
    jsr add_pts
@na:
    dex
    bpl @a
    ldy #0                     ; the 16 qualifiers
@q: sty t5
    ldx ne_order,y
    lda ne_best_lo,x
    and ne_best_hi,x
    cmp #$FF
    beq @nq
    lda t6                     ; qualifying position points
    asl a
    asl a
    asl a
    asl a
    clc
    adc t5
    tay
    lda qpos_pts,y
    jsr add_pts
    lda rw,x                   ; eliminations: 20 (30) per round reached
    sta t4
    inc t4
@r: ldy t6
    lda rnd_pts,y
    jsr add_pts
    dec t4
    bne @r
@nq:
    ldy t5
    iny
    cpy #16
    bne @q
    rts

; sea_order = drivers by points, most first (ties keep the field order)
sea_sort:
    ldx #NE_FIELD-1
@i: txa
    sta sea_order,x
    dex
    bpl @i
    lda #1
    sta t1
@o: ldx t1
    lda sea_order,x
    sta t0                     ; key
@w: dex
    bmi @put
    ldy sea_order,x
    sty t2
    lda pts_lo,y               ; move on while pts[order[j]] < pts[key]
    ldy t0
    cmp pts_lo,y
    ldy t2
    lda pts_hi,y
    ldy t0
    sbc pts_hi,y
    bcs @put
    lda t2
    sta sea_order+1,x
    jmp @w
@put:
    inx                        ; (X = $FF when the key goes first)
    lda t0
    sta sea_order,x
    inc t1
    lda t1
    cmp #NE_FIELD
    bne @o
    rts

; A = player's place in the points (1..21)
sea_mypos:
    jsr sea_sort
    ldx #0
@l: lda sea_order,x
    cmp #NE_ME
    beq @f
    inx
    bne @l
@f: inx
    txa
    rts

; ---------------------------------------------------------------------
;  print helpers (PPU off)
; ---------------------------------------------------------------------
; string at ptr, centred on row A
print_ctr:
    sta t5
    ldy #0
@c: lda (ptr),y
    cmp #TXT_END
    beq @g
    iny
    bne @c
@g: tya
    eor #$FF
    sec
    adc #32
    lsr a
    tay
    lda t5
    jsr rc_addr
    jmp print_at

; dw as 4 characters, right aligned, at row A, column Y
print_num4_at:
    jsr rc_addr
    jsr set_addr
print_num4:
    jsr bin16_dec
    ldx #1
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

; driver X's points into dw
pts_dw:
    lda pts_lo,x
    sta dw
    lda pts_hi,x
    sta dw+1
    rts

; common screen setup / finish
sea_screen:
    jsr ppu_off
    jsr set_banks_static
    jsr clear_oam
    jsr sound_off
    jmp clear_nt

sea_show:
    sta game_state
    lda #<menu_pal
    sta ptr
    lda #>menu_pal
    sta ptr+1
    jsr load_palette
    jmp ppu_on

; event Y's name / city into ptr
ev_name_ptr:
    lda ev_name_lo,y
    sta ptr
    lda ev_name_hi,y
    sta ptr+1
    rts
ev_city_ptr:
    lda ev_city_lo,y
    sta ptr
    lda ev_city_hi,y
    sta ptr+1
    rts

; ---------------------------------------------------------------------
;  continue a saved season?
; ---------------------------------------------------------------------
scont_init:
    jsr music_stop
    jsr sea_screen
    PCTR 8, str_s_prog
    PRINT 8, 11, str_s_next
    lda sv_sea
    clc
    adc #1
    tax
    lda #11
    ldy #19
    jsr print_num_at
    ldy sv_sea
    jsr ev_name_ptr
    lda #13
    jsr print_ctr
    lda #15                    ; the season's driver
    sta t2
    lda #10
    sta t3
    lda sv_sea+SEA_BYTES-1
    clc
    adc #ROW_SAT
    tax
    jsr print_row
    PCTR 18, str_s_cont
    PCTR 20, str_s_new
    lda #ST_SCONT
    jmp sea_show

scont_frame:
    lda pad_new
    and #BTN_A
    beq @nb
    jsr sea_load
    lda #0
    sta sea_sel
    jsr shop_needed
    bcc @ev
    jmp shop_init
@ev:
    jmp event_init
@nb:
    lda pad_new
    and #BTN_B
    beq @out
    jmp season_new
@out:
    lda #1
    sta upd_ready
    rts

; ---------------------------------------------------------------------
;  sponsor upgrades
; ---------------------------------------------------------------------
shop_init:
    jsr music_stop
    jsr sea_screen
    PCTR 2, str_shop
    PRINT 6, 4, str_shop_n
    PRINT 5, 8, str_up_t
    PRINT 5, 9, str_up_t2
    PRINT 5, 12, str_up_e
    PRINT 5, 13, str_up_e2
    PRINT 5, 16, str_up_c
    PRINT 5, 17, str_up_c2
    PCTR 21, str_shop_h0
    PCTR 23, str_shop_h1
    PCTR 25, str_shop_h2
    lda #1
    sta sea_direct
    jsr shop_draw_all
    lda #0
    sta sea_direct
    lda #ST_SHOP
    jmp sea_show

shop_draw_all:
    ldx #0
@l: stx t3
    jsr shop_draw_row
    ldx t3
    jsr shop_draw_cursor
    ldx t3
    inx
    cpx #3
    bne @l
    jmp shop_draw_avail

; txt[0..A-1] to t1:t0: straight to the PPU (screen off) or via the queue
out_txt:
    ldy sea_direct
    beq @q
    jmp print_txt
@q: jmp vq_txt

; levels of part X: a gold block per level owned
shop_draw_row:
    lda up_lvl,x
    sta t5
    ldy #0
@l: lda #$0D                   ; '-'
    sty t4
    cpy t5
    bcs @e
    lda #66
@e: sta t2
    tya
    asl a
    tay
    lda t2
    sta txt,y
    lda #T_SPACE
    sta txt+1,y
    ldy t4
    iny
    cpy #3
    bne @l
    lda shop_row,x
    ldy #20
    jsr rc_addr
    lda #5
    jmp out_txt

shop_draw_cursor:
    lda #T_SPACE
    cpx sea_sel
    bne @s
    lda #75
@s: sta txt
    lda shop_row,x
    ldy #3
    jsr rc_addr
    lda #1
    jmp out_txt

shop_draw_avail:
    lda up_avail
    sta dw
    lda #0
    sta dw+1
    jsr bin16_dec
    lda dec_buf+3
    beq @sp
    ora #T_DIGIT
@sp:
    sta txt
    lda dec_buf+4
    ora #T_DIGIT
    sta txt+1
    lda #4
    ldy #23
    jsr rc_addr
    lda #2
    jmp out_txt

shop_row: .byte 8, 12, 16

shop_frame:
    lda pad_new
    and #BTN_UP
    beq @nu
    dec sea_sel
    bpl @cur
    lda #2
    sta sea_sel
    jmp @cur
@nu:
    lda pad_new
    and #BTN_DOWN
    beq @nd
    inc sea_sel
    lda sea_sel
    cmp #3
    bcc @cur
    lda #0
    sta sea_sel
@cur:
    ldx #0
    jsr shop_draw_cursor
    ldx #1
    jsr shop_draw_cursor
    ldx #2
    jsr shop_draw_cursor
    jmp @out
@nd:
    lda pad_new
    and #BTN_A
    beq @na
    lda up_avail
    beq @out
    ldx sea_sel
    lda up_lvl,x
    cmp #3
    bcs @out
    inc up_lvl,x
    dec up_avail
    jsr shop_draw_row
    jsr shop_draw_avail
    jsr sea_save
    jmp @out
@na:
    lda pad_new
    and #BTN_START
    beq @out
    jsr sea_save
    jmp event_init
@out:
    lda #1
    sta upd_ready
    rts

; ---------------------------------------------------------------------
;  event intro
; ---------------------------------------------------------------------
event_init:
    jsr music_stop
    jsr sea_screen
    PRINT 10, 4, str_ev_n
    lda sea_ev
    clc
    adc #1
    tax
    lda #4
    ldy #15
    jsr print_num_at
    ldy sea_ev
    jsr ev_name_ptr
    lda #7
    jsr print_ctr
    ldy sea_ev
    jsr ev_city_ptr
    lda #9
    jsr print_ctr
    lda sea_ev
    bne @std
    PCTR 13, str_opener
    jmp @big
@std:
    jsr sea_sort
    PCTR 12, str_leader
    lda #13
    sta t2
    lda #5
    sta t3
    lda sea_order
    pha
    jsr print_full
    pla
    tax
    jsr pts_dw
    lda #13
    ldy #21
    jsr print_num4_at
    PRINT 5, 16, str_yourpos
    jsr sea_mypos
    tax
    lda #16
    ldy #23
    jsr print_num_at
    PRINT 5, 17, str_yourpts
    ldx #NE_ME
    jsr pts_dw
    lda #17
    ldy #21
    jsr print_num4_at
@big:
    jsr sea_big
    beq @nb
    PCTR 20, str_bigpts
@nb:
    PCTR 24, str_pstart
    lda #ST_EVENT
    jmp sea_show

event_frame:
    lda pad_new
    and #BTN_START
    beq @out
    jmp ne_start
@out:
    lda #1
    sta upd_ready
    rts

; ---------------------------------------------------------------------
;  points standings after an event
; ---------------------------------------------------------------------
sea_stand_init:
    jsr music_stop
    jsr sea_screen
    jsr sea_sort
    PCTR 1, str_spts
    PRINT 7, 2, str_after_ev
    ldx sea_ev
    lda #2
    ldy #19
    jsr print_num_at
    ldx #0
@row:
    stx cur
    txa
    clc
    adc #3
    sta t2
    inx
    ldy #1
    lda t2
    jsr print_num_at
    ldx cur
    lda #4
    sta t3
    lda sea_order,x
    pha
    jsr print_full
    pla
    pha
    cmp #NE_ME
    bne @pt
    lda t2
    ldy #0
    jsr rc_addr
    jsr set_addr
    lda #75
    sta PPUDATA
@pt:
    pla
    tax
    jsr pts_dw
    lda t2
    ldy #20
    jsr print_num4_at
    ldx cur
    inx
    cpx #NE_FIELD
    bne @row
    ; event winner, the player's points, sponsor parts
    PRINT 1, 25, str_winner
    lda #25
    sta t2
    lda #9
    sta t3
    lda ne_ladder
    jsr print_full
    PRINT 1, 26, str_earned
    lda sea_pts0
    sta dw
    lda sea_pts0+1
    sta dw+1
    lda #26
    ldy #12
    jsr print_num4_at
    PRINT 17, 26, str_ptsw
    lda sea_bonus
    beq @nob
    PRINT 22, 26, str_plus
    ldx sea_bonus
    lda #26
    ldy #22
    jsr print_num_at
    lda #26                    ; (print_num_at wrote " n": put the + back)
    ldy #22
    jsr rc_addr
    jsr set_addr
    lda #$0B                   ; '+'
    sta PPUDATA
@nob:
    PCTR 27, str_pstart
    lda #ST_SEASON
    jmp sea_show

sea_stand_frame:
    lda pad_new
    and #BTN_START
    beq @out
    lda sea_ev
    cmp #SEA_EVENTS
    bcc @next
    jmp sfinal_init
@next:
    lda #0
    sta sea_sel
    jsr shop_needed
    bcc @ev
    jmp shop_init
@ev:
    jmp event_init
@out:
    lda #1
    sta upd_ready
    rts

; ---------------------------------------------------------------------
;  end of the season
; ---------------------------------------------------------------------
sfinal_init:
    jsr music_stop
    jsr sea_clear
    jsr sea_screen
    jsr sea_mypos
    sta t7
    cmp #1
    bne @lost
    jsr st_title_won           ; trophy case
    ; season champion: the big trophy and the champion's theme
    PCTR 3, str_schamp
    lda #6
    sta t2
    lda #9
    sta t3
    lda #NE_ME
    jsr print_full
    ldx #NE_ME
    jsr pts_dw
    lda #8
    ldy #11
    jsr print_num4_at
    PRINT 16, 8, str_ptsw
    lda #112
    ldy #110
    jsr draw_bigtrophy
    PCTR 26, str_gover2
    lda #SONG_CHAMP
    jsr music_play
    jmp @show
@lost:
    PCTR 6, str_sover
    PCTR 9, str_schamp2
    lda #11
    sta t2
    lda #9
    sta t3
    lda sea_order
    pha
    jsr print_full
    pla
    tax
    jsr pts_dw
    lda #13
    ldy #11
    jsr print_num4_at
    PRINT 16, 13, str_ptsw
    PRINT 7, 17, str_finished
    jsr sea_mypos
    tax
    lda #17
    ldy #23
    jsr print_num_at
    PCTR 24, str_gover2
@show:
    lda #ST_SFINAL
    jmp sea_show

sfinal_frame:
    lda pad_new
    and #BTN_START
    beq @out
    lda #0
    sta game_mode
    jmp title_init
@out:
    lda #1
    sta upd_ready
    rts

; season trophy, 32x48, at x = A, y = Y (OAM slots 0..11, gold palette)
draw_bigtrophy:
    sta t0
    sty t1
    ldx #0
    ldy #0
@l: tya
    lsr a
    lsr a
    asl a
    asl a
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
    lda #2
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
    rts

; season: a crash costs one fitted part, picked at random (called by slip_init).
; crash_part = 0 tires, 1 engine, 2 chassis, $FF = nothing lost
sea_crash:
    lda #$FF
    sta crash_part
    lda game_mode
    cmp #2
    bne @r
    lda car_flags
    and #F_CRASH
    beq @r
    jsr rand
@m3:
    cmp #3
    bcc @ok
    sbc #3
    bcs @m3
@ok:
    tax
    ldy #3                     ; try each kind once, starting at the random one
@l: lda up_lvl,x
    bne @take
    inx
    cpx #3
    bne @n
    ldx #0
@n: dey
    bne @l
@r: rts
@take:
    dec up_lvl,x
    stx crash_part
    jmp sea_save               ; resetting the console does not undo the damage

; "CRASH DAMAGE -1 <PART>" on the time slip
sea_crash_msg:
    lda crash_part
    bmi @r
    PRINT 4, 18, str_dmg
    ldx crash_part
    lda part_names_lo,x
    sta ptr
    lda part_names_hi,x
    sta ptr+1
    NTADDR 20, 18
    jmp print_at
@r: rts
part_names_lo: .byte <str_up_t, <str_up_e, <str_up_c
part_names_hi: .byte >str_up_t, >str_up_e, >str_up_c

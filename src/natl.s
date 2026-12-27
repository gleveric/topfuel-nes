; =====================================================================
;  National Event: 4 qualifying sessions for a 21-car field, the quickest
;  16 race a 4-round elimination ladder (1 vs 16, 2 vs 15 ...).
;  The player drives car NE_ME: K. SATENSTEIN or S. SMITH (ne_pick). The other
;  one is car NE_RIVAL, driven by the computer like the rest of the field.
; =====================================================================

; ---- names on the race HUD / time slip for this race
setup_names:
    lda game_mode
    beq @single
    lda #NE_ME
    ldy #0
    jsr copy_short
    lda ne_opp
    ldy #NAME_LEN
    jmp copy_short
@single:
    ldx #NAME_LEN-1
@a: lda name1,x
    sta drv_name1,x
    lda name2,x
    ldy num_players
    cpy #2
    beq @b
    lda str_computer,x
@b: sta drv_name2,x
    dex
    bpl @a
    rts

; copy short name of driver A into drv_name1+Y (Y = 0 or NAME_LEN)
copy_short:
    tax
    jsr name_row
    lda drv_short_lo,x
    sta ptr
    lda drv_short_hi,x
    sta ptr+1
    sty t0
    ldy #0
@l: lda (ptr),y
    sty t1
    ldy t0
    sta drv_name1,y
    inc t0
    ldy t1
    iny
    cpy #NAME_LEN
    bne @l
    rts

; X = driver number -> X = row in the name tables (Y kept)
name_row:
    cpx #NE_RIVAL
    bcc @r
    lda ne_pick                ; S. SMITH picked: the rows are in this order
    bne @r
    txa
    eor #ROW_SAT ^ ROW_SMITH   ; else the two change places
    tax
@r: rts

; ---- car colours: a driver called SATENSTEIN or S. SMITH brings their own car,
; anybody else gets the red (left lane) or blue (right lane) one
car_colors:
    lda #1
    sta t1                     ; car
@car:
    lda #1
    sta t2                     ; 0 K. SATENSTEIN, 1 S. SMITH
@who:
    ldx t2
    lda drv_short_lo+ROW_SAT,x
    sta ptr
    lda drv_short_hi+ROW_SAT,x
    sta ptr+1
    ldx #NAME_LEN-1
    lda t1
    beq @p1
    ldx #2*NAME_LEN-1
@p1:
    ldy #NAME_LEN-1
@c: lda (ptr),y
    cmp drv_name1,x
    bne @no
    dex
    dey
    bpl @c
    lda t1
    asl a
    asl a
    tay
    ldx t2
    lda liv_body,x
    sta pal_buf+18,y
    lda liv_trim,x
    sta pal_buf+19,y
    jmp @nx
@no:
    dec t2
    bpl @who
@nx:
    dec t1
    bpl @car
    rts

; ---- title screen: the DRIVER 1 / DRIVER 2 rows pick a driver. Carry set if done.
; national event, season: any of LEFT, RIGHT, A on DRIVER 1 swaps the two drivers.
; single race: LEFT / RIGHT on either (A enters any name)
title_pick:
    lda menu_sel
    cmp #4
    beq @a
    cmp #5
    bne @no
    lda game_mode
    bne @no
@a: lda game_mode
    beq @single
    lda ne_pick
    eor #1
    sta ne_pick
    sta sv_pick
    sec
    rts
@single:
    lda t0
    and #(BTN_LEFT|BTN_RIGHT)
    beq @no
    ldy #NAME_LEN-1
    lda menu_sel
    cmp #4
    beq @n1
    ldy #2*NAME_LEN-1
@n1:
    sty t1
    ldx #NAME_LEN-1            ; SATENSTEIN there now: S. SMITH, else SATENSTEIN
@c: lda drv_short+ROW_SAT*NAME_LEN,x
    cmp name1,y
    bne @sat
    dey
    dex
    bpl @c
    ldx #2*NAME_LEN-1          ; (S. SMITH is the next row)
    bne @put
@sat:
    ldx #NAME_LEN-1
@put:
    ldy t1
    lda #NAME_LEN
    sta t2
@l: lda drv_short+ROW_SAT*NAME_LEN,x
    sta name1,y
    dey
    dex
    dec t2
    bne @l
    jsr write_save
    sec
    rts
@no:
    clc
    rts

; ---- start a national event
ne_start:
    lda #1
    sta num_players
    ldx #NE_FIELD-1
    lda #$FF
@b: sta ne_best_lo,x
    sta ne_best_hi,x
    dex
    bpl @b
    lda #0
    sta ne_sess
    sta ne_stage
    sta ne_over
    sta ne_round
    jsr sea_event_begin
    jsr ne_sort
    jmp stand_init             ; order screen first: START races, SELECT skips

; random opponent 0..19
ne_pick_opp:
    jsr rand
    and #31
    cmp #NE_FIELD-1
    bcs ne_pick_opp
    sta ne_opp
    rts

; ---- the time slip was dismissed
ne_after_race:
    lda ne_stage
    bne @elim
    jsr ses_begin
    jsr ne_record_qual
    jsr ses_bonus
    inc ne_sess
    jsr ne_sort
    jmp stand_init
@elim:
    lda winner
    beq @won
    lda #1
    sta ne_over
    jmp ladder_init
@won:
    jsr ne_advance
    lda ne_cnt
    cmp #1
    bne @go
    lda #2
    sta ne_over
    jsr st_event_won           ; trophy case
@go:
    jmp ladder_init

; dw = car X's 1000 ft ET in ms; carry set if it has no time
; a red light still counts (qualifying, records) when the run was otherwise clean
car_et_ms:
    lda car_dq,x
    beq @ok
    cmp #1
    bne @none
    lda car_xfoul,x
    bne @none
@ok:
    lda car_marki,x
    cmp #4
    bne @none
    txa
    asl a
    asl a
    tay
    lda car_tl+3,y
    sta d_num
    lda car_tm+3,y
    sta d_num+1
    lda car_th+3,y
    sta d_num+2
    jsr ticks_to_ms
    clc
    rts
@none:
    sec
    rts

; keep dw as driver X's best qualifying time if it is quicker
ne_keep:
    lda dw                     ; this session's time (season session bonus)
    sta ss_lo,x
    lda dw+1
    sta ss_hi,x
    lda dw
    cmp ne_best_lo,x
    lda dw+1
    sbc ne_best_hi,x
    bcs @r
    lda dw
    sta ne_best_lo,x
    lda dw+1
    sta ne_best_hi,x
@r: rts

; qualifying session results: both real runs + the rest of the field
ne_record_qual:
    ldx #0
    jsr car_et_ms
    bcs @c1
    ldx #NE_ME
    jsr ne_keep
@c1:
    ldx #1
    jsr car_et_ms
    bcs ne_sim_field
    ldx ne_opp
    jsr ne_keep
; simulated runs for the CPU drivers except ne_opp ($FF = all of them)
ne_sim_field:
    ldx #0
@l: cpx ne_opp
    beq @n
    stx cur
    txa
    tay
    jsr ne_sim
    ldx cur
    jsr ne_keep
@n: inx
    cpx #NE_FIELD-1
    bne @l
    rts

; simulated run for driver Y: dw = ET in ms, $FFFF = no time
ne_sim:
    sty t5
    jsr rand
    cmp #20                    ; about 1 run in 13 goes wrong
    bcs @good
    jsr rand
    bmi @none
    sta dw                     ; tire shake: 4.0 .. 6.0 s
    lda #0
    asl dw
    rol a
    asl dw
    rol a
    asl dw
    rol a
    sta dw+1
    lda dw
    clc
    adc #<4000
    sta dw
    lda dw+1
    adc #>4000
    sta dw+1
    rts
@none:
    lda #$FF
    sta dw
    sta dw+1
    rts
@good:
    ldx difficulty
    ldy t5
    lda sim_base_lo,x
    clc
    adc drv_skill,y
    sta dw
    lda sim_base_hi,x
    adc #0
    sta dw+1
    jsr rand
    and #31
    jsr @add
    jsr rand
    and #15
@add:
    clc
    adc dw
    sta dw
    lda dw+1
    adc #0
    sta dw+1
    rts

; ne_order = drivers sorted by best ET (insertion sort, ties keep order)
ne_sort:
    ldx #NE_FIELD-1
@i: txa
    sta ne_order,x
    dex
    bpl @i
    ldx #1
@o: lda ne_order,x
    sta t4                     ; key driver
    stx t5
@in:
    ldy t5
    beq @put
    lda ne_order-1,y
    tay
    sty t6                     ; driver before
    ldy t4
    lda ne_best_lo,y
    ldy t6
    cmp ne_best_lo,y
    ldy t4
    lda ne_best_hi,y
    ldy t6
    sbc ne_best_hi,y
    bcs @put                   ; key >= previous: stays
    ldy t5
    lda ne_order-1,y
    sta ne_order,y
    dec t5
    jmp @in
@put:
    ldy t5
    lda t4
    sta ne_order,y
    inx
    cpx #NE_FIELD
    bne @o
    rts

; A = player's qualifying position (0-based)
ne_mypos:
    ldx #0
@l: lda ne_order,x
    cmp #NE_ME
    beq @f
    inx
    cpx #NE_FIELD
    bne @l
@f: txa
    rts

; ---- elimination ladder from the qualifying order
ladder_build:
    lda #1
    sta ne_stage
    lda #16
    sta ne_cnt
    lda #0
    sta ne_round
    ldx #15
@l: ldy ladder_seed,x
    lda ne_order,y
    sta ne_ladder,x
    dex
    bpl @l
    rts

; partner of the player in the current round -> ne_opp
ne_partner:
    ldx #0
@l: lda ne_ladder,x
    cmp #NE_ME
    beq @f
    inx
    cpx ne_cnt
    bne @l
@f: txa
    eor #1
    tax
    lda ne_ladder,x
    sta ne_opp
    rts

; play the round: the player won their race, the other pairs are simulated
ne_advance:
    ldx #0
@p: stx t3
    txa
    asl a
    tay
    lda ne_ladder,y
    sta t1
    lda ne_ladder+1,y
    sta t2
    lda t1
    cmp #NE_ME
    beq @wa
    lda t2
    cmp #NE_ME
    beq @wb
    ldy t1
    jsr ne_sim
    lda dw
    sta mw
    lda dw+1
    sta mw+1
    ldy t2
    jsr ne_sim
    lda dw                     ; b wins only if strictly quicker
    cmp mw
    lda dw+1
    sbc mw+1
    bcc @wb
@wa:
    lda t1
    jmp @set
@wb:
    lda t2
@set:
    ldx t3
    sta ne_ladder,x
    inx
    txa
    asl a
    cmp ne_cnt
    bne @p
    lsr ne_cnt
    ldx ne_cnt                 ; a round win for each driver who went through
@w: ldy ne_ladder-1,x
    lda rw,y
    clc
    adc #1
    sta rw,y
    dex
    bne @w
    inc ne_round
    rts

; national event: new records are signed with the driver's name
ne_autosign:
    lda rec_et_car
    and rec_mph_car
    cmp #$FF
    beq @r
    ldx #NAME_LEN-1
@c: lda drv_name1,x
    sta edit_name,x
    dex
    bpl @c
    lda rec_et_car
    cmp #$FF
    beq @m
    lda new_et
    sta rec_et
    lda new_et+1
    sta rec_et+1
    ldx #NAME_LEN-1
@e: lda edit_name,x
    sta rec_et_name,x
    dex
    bpl @e
@m: lda rec_mph_car
    cmp #$FF
    beq @w
    jsr set_mph_record
@w: lda #$FF
    sta rec_et_car
    sta rec_mph_car
    jsr write_save
@r: rts

; ---- winner's trophy beside the time slip (sprites)
slip_trophy:
    lda #0
    sta trophy_x
    lda winner
    cmp num_players
    bcs @r                     ; no winner or the CPU won
    lda game_mode
    beq @show
    lda ne_stage
    beq @r                     ; qualifying runs have no winner
@show:
    lda #SONG_WIN              ; victory fanfare
    jsr music_play
    ldx winner
    lda slip_col,x
    asl a
    asl a
    asl a
    clc
    adc #32
    ldy #120
    jmp draw_trophy
@r: rts

; trophy sprites at x = A, y = Y (OAM slots 0..5)
draw_trophy:
    sta t0
    sty t1
    ldx #0
    ldy #0
@l: lda t1
    clc
    adc tro_dy,y
    sec
    sbc #1
    sta OAM,x
    lda tro_tile,y
    sta OAM+1,x
    lda #2
    sta OAM+2,x
    lda t0
    clc
    adc tro_dx,y
    sta OAM+3,x
    txa
    clc
    adc #4
    tax
    iny
    cpy #6
    bne @l
@r: rts
tro_dx:   .byte 0, 8, 16, 0, 8, 16
tro_dy:   .byte 0, 0, 0, 16, 16, 16
tro_tile: .byte 81, 83, 85, 87, 89, 91

; ---------------------------------------------------------------------
;  print helpers (PPU off)
; ---------------------------------------------------------------------
; driver A's full name (13 chars) at row t2, column t3
print_full:
    tax
    jsr name_row
print_row:                     ; X = row in the name table
    lda drv_full_lo,x
    sta ptr2
    lda drv_full_hi,x
    sta ptr2+1
    lda t2
    ldy t3
    jsr rc_addr
    jsr set_addr
    ldy #0
@l: lda (ptr2),y
    sta PPUDATA
    iny
    cpy #13
    bne @l
    rts

; A = number 1..99 -> two characters at the current PPU address
print_num2:
    sta dw
    lda #0
    sta dw+1
    jsr bin16_dec
    lda dec_buf+3
    bne @t
    lda #T_SPACE               ; (= 0, so no bne here)
    jmp @s
@t: ora #T_DIGIT
@s: sta PPUDATA
    lda dec_buf+4
    ora #T_DIGIT
    sta PPUDATA
    rts

; print_num2 at row A, column Y with value X
print_num_at:
    stx t4
    jsr rc_addr
    jsr set_addr
    lda t4
    jmp print_num2

; ---------------------------------------------------------------------
;  qualifying order screen
; ---------------------------------------------------------------------
stand_init:
    jsr ppu_off
    jsr set_banks_static
    jsr clear_oam
    jsr music_stop
    jsr sound_off
    jsr clear_nt
    PRINT 8, 1, str_qorder
    lda ne_sess
    cmp #4
    bcs @fin
    cmp #0
    bne @aft
    PRINT 6, 2, str_before
    jmp @list
@aft:
    PRINT 6, 2, str_after
    ldx ne_sess
    lda #2
    ldy #20
    jsr print_num_at
    jmp @list
@fin:
    PRINT 9, 2, str_final
@list:
    ldx #0
@row:
    stx cur
    lda stand_row,x
    sta t2
    ; position
    inx
    ldy #1
    lda t2
    jsr print_num_at
    ; name
    ldx cur
    lda #4
    sta t3
    lda ne_order,x
    pha
    jsr print_full
    ; marker for the player
    pla
    cmp #NE_ME
    bne @time
    lda t2
    ldy #0
    jsr rc_addr
    jsr set_addr
    lda #75
    sta PPUDATA
@time:
    ldx cur
    ldy ne_order,x
    lda ne_best_lo,y
    sta dw
    lda ne_best_hi,y
    sta dw+1
    and dw
    cmp #$FF
    beq @nt
    jsr fmt_time
    lda t2
    ldy #20
    jsr rc_addr
    lda #5
    jsr print_txt
    jmp @nx
@nt:
    lda t2
    ldy #18
    jsr rc_addr
    lda #<str_notime
    sta ptr
    lda #>str_notime
    sta ptr+1
    jsr print_at
@nx:
    ldx cur
    inx
    cpx #NE_FIELD
    bne @row
    PRINT 2, 19, str_bump
    ; message
    lda ne_sess
    cmp #4
    bcs @end
    PRINT 3, 26, str_next
    PRINT 4, 27, str_skip
    ldx ne_sess
    inx
    lda #26
    ldy #26
    jsr print_num_at
    jmp @pal
@end:
    jsr ne_mypos
    cmp #16
    bcs @dnq
    tax
    inx
    stx t5
    PRINT 7, 26, str_qualno
    ldx t5
    lda #26
    ldy #20
    jsr print_num_at
    PRINT 10, 27, str_pstart
    jmp @pal
@dnq:
    PRINT 8, 26, str_dnq
    lda game_mode
    cmp #2
    beq @sdnq
    PRINT 7, 27, str_gover
    jmp @pal
@sdnq:
    PRINT 4, 27, str_res
@pal:
    lda #<menu_pal
    sta ptr
    lda #>menu_pal
    sta ptr+1
    jsr load_palette
    lda #ST_STAND
    sta game_state
    jmp ppu_on

stand_row:
    .byte 3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18, 20,21,22,23,24

stand_frame:
    lda pad_new
    and #BTN_SEL
    beq @nosk
    lda ne_sess
    cmp #4
    bcs @nosk
    lda #$FF                   ; skip this session: no run for the player,
    sta ne_opp                 ; the other 20 drivers make theirs
    jsr ses_begin
    jsr ne_sim_field
    jsr ses_bonus
    inc ne_sess
    jsr ne_sort
    jmp stand_init
@nosk:
    lda pad_new
    and #BTN_START
    beq @out
    lda ne_sess
    cmp #4
    bcs @fin
    jsr ne_pick_opp
    jmp race_init
@fin:
    jsr ne_mypos
    cmp #16
    bcs @over
    jsr ladder_build
    jmp flag_init
@over:
    lda game_mode
    cmp #2
    bne @go                    ; season: no game over, the event goes on
    lda #3
    sta ne_over
    jsr ladder_build
    jmp sea_event_done
@go:
    lda #0
    sta game_mode
    jmp title_init
@out:
    lda #1
    sta upd_ready
    rts

; ---------------------------------------------------------------------
;  qualified: waving flag + national anthem
; ---------------------------------------------------------------------
FLAG_COL = 8
FLAG_ROW = 6

flag_init:
    jsr ppu_off
    jsr clear_oam
    jsr sound_off
    jsr clear_nt
    lda #BK_FLAG
    sta plain_r0
    lda #BK_FLAG+2
    sta plain_r1
    ; flag tiles 64.. in a 16 x 10 block
    lda #64
    sta t5
    lda #FLAG_ROW
    sta t6
@r: lda t6
    ldy #FLAG_COL
    jsr rc_addr
    jsr set_addr
    ldx #16
@c: lda t5
    sta PPUDATA
    inc t5
    dex
    bne @c
    inc t6
    lda t6
    cmp #FLAG_ROW+10
    bne @r
    ; pole with a gold ball
    lda #FLAG_ROW-1
    ldy #FLAG_COL-1
    jsr rc_addr
    jsr set_addr
    lda #((CTRL_BASE & $7F) | $04)   ; VRAM +32: draw downwards
    sta PPUCTRL
    lda #224
    sta PPUDATA
    ldx #19
    lda #225
@p: sta PPUDATA
    dex
    bne @p
    lda #(CTRL_BASE & $7F)
    sta PPUCTRL
    ; attributes: flag = palette 0, pole = 2, text = 1
    bit PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    ldx #0
@at:
    stx t4
    txa
    and #7
    asl a
    sta t0                     ; quadrant x
    txa
    lsr a
    lsr a
    and #$FE
    sta t1                     ; quadrant y
    lda #0
    sta t2
    ldy #3
@q: ; quadrants in bit order: (0,0) (1,0) (0,1) (1,1) -> build from the top bits down
    tya
    and #1
    clc
    adc t0
    sta t3
    tya
    lsr a
    clc
    adc t1
    jsr flag_qpal
    asl t2
    asl t2
    ora t2
    sta t2
    dey
    bpl @q
    lda t2
    sta PPUDATA
    ldx t4
    inx
    cpx #64
    bne @at
    ; text
    PRINT 8, 2, str_congrats
    lda #18
    sta t2
    lda #9
    sta t3
    lda #NE_ME
    jsr print_full
    PRINT 8, 20, str_qualno
    jsr ne_mypos
    tax
    inx
    lda #20
    ldy #21
    jsr print_num_at
    PRINT 9, 23, str_anthem
    lda #<flag_pal
    sta ptr
    lda #>flag_pal
    sta ptr+1
    jsr load_palette
    lda #0
    sta flag_k
    sta flag_t
    sta st_timer
    sta trophy_x
    lda #ST_FLAG
    sta game_state
    jsr ppu_on
    lda #SONG_ANTHEM
    jmp music_play

; palette of the 16x16 area at quadrant x = t3, y = A
flag_qpal:
    sta t7
    lda t3
    cmp #3
    bne @f
    lda t7                     ; pole column (tile cols 6,7), rows 4..25
    cmp #2
    bcc @t
    cmp #13
    bcs @t
    lda #2
    rts
@f: cmp #4
    bcc @t
    cmp #12
    bcs @t
    lda t7
    cmp #3
    bcc @t
    cmp #8
    bcs @t
    lda #0
    rts
@t: lda #1
    rts

flag_frame:
    inc flag_t
    lda flag_t
    cmp #5
    bcc @n
    lda #0
    sta flag_t
    lda flag_k
    clc
    adc #1
    and #7
    sta flag_k
    asl a
    asl a
    clc
    adc #BK_FLAG
    sta plain_r0
    adc #2
    sta plain_r1
@n: lda st_timer
    cmp #255
    beq @t
    inc st_timer
@t: lda mus_on
    bne @play
    lda trophy_x               ; anthem over: show the prompt once
    bne @k
    inc trophy_x
    NTADDR 10, 26
    lda #<str_pstart
    sta ptr
    lda #>str_pstart
    sta ptr+1
    jsr vq_str
    jmp @k
@play:
    lda st_timer
    cmp #120                   ; START skips after 2 seconds
    bcc @out
@k: lda pad_new
    and #BTN_START
    beq @out
    jsr music_stop
    jmp ladder_init
@out:
    lda #1
    sta upd_ready
    rts

; ---------------------------------------------------------------------
;  elimination ladder screen
; ---------------------------------------------------------------------
ladder_init:
    jsr ppu_off
    jsr set_banks_static
    jsr clear_oam
    jsr music_stop
    jsr sound_off
    jsr clear_nt
    lda ne_over
    cmp #2
    bne @rounds
    ; champion
    PRINT 8, 4, str_champ
    lda #12
    sta t2
    lda #9
    sta t3
    lda #NE_ME
    jsr print_full
    lda game_mode
    cmp #2
    beq @spt
    PRINT 7, 22, str_gover2
    jmp @tro
@spt:
    PRINT 5, 22, str_topts
@tro:
    lda #116
    ldy #136
    jsr draw_trophy
    lda #SONG_WIN
    jsr music_play
    jmp @pal
@rounds:
    PRINT 10, 1, str_elims
    ldx ne_cnt
    lda #<str_r1
    ldy #>str_r1
    cpx #16
    beq @rt
    lda #<str_r2
    ldy #>str_r2
    cpx #8
    beq @rt
    lda #<str_r3
    ldy #>str_r3
    cpx #4
    beq @rt
    lda #<str_r4
    ldy #>str_r4
@rt:
    sta ptr
    sty ptr+1
    lda #2
    ldy #9
    jsr rc_addr
    jsr print_at
    ; pairs
    ldx #0
@pr:
    stx cur
    txa
    clc
    adc #2
    asl a
    sta t2                     ; row 4, 6, 8 ...
    lda #1
    sta t3
    txa
    asl a
    tax
    lda ne_ladder,x
    pha
    jsr print_full
    pla
    ldy #0
    jsr ladder_mark
    lda t2
    ldy #15
    jsr rc_addr
    lda #<str_vs
    sta ptr
    lda #>str_vs
    sta ptr+1
    jsr print_at
    lda #18
    sta t3
    lda cur
    asl a
    tax
    lda ne_ladder+1,x
    pha
    jsr print_full
    pla
    ldy #17
    jsr ladder_mark
    ldx cur
    inx
    txa
    asl a
    cmp ne_cnt
    bne @pr
    lda ne_over
    beq @go
    lda game_mode
    cmp #2
    beq @sel
    PRINT 4, 23, str_elim
    PRINT 7, 25, str_gover2
    jmp @pal
@sel:
    PRINT 11, 23, str_elim2
    PRINT 4, 25, str_res
    jmp @pal
@go:
    PRINT 6, 23, str_torace
@pal:
    lda #<menu_pal
    sta ptr
    lda #>menu_pal
    sta ptr+1
    jsr load_palette
    lda #ST_LADDER
    sta game_state
    jmp ppu_on

; arrow at row t2, column Y if driver A is the player
ladder_mark:
    cmp #NE_ME
    bne @r
    lda t2
    jsr rc_addr
    jsr set_addr
    lda #75
    sta PPUDATA
@r: rts

ladder_frame:
    lda pad_new
    and #BTN_START
    beq @out
    lda ne_over
    bne @end
    jsr ne_partner
    jmp race_init
@end:
    lda game_mode
    cmp #2
    bne @menu
    lda ne_over                ; season: finish the event, then the points
    cmp #2
    beq @won
    jmp sea_lost
@won:
    jmp sea_event_done
@menu:
    lda #0
    sta game_mode
    jmp title_init
@out:
    lda #1
    sta upd_ready
    rts

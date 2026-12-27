; =====================================================================
;  title menu, name entry, time slip, save file
; =====================================================================

SAVE_BYTES = 2 + NAME_LEN + 2 + NAME_LEN + NAME_LEN + NAME_LEN

; ---------------------------------------------------------------------
;  save file (battery RAM at $6000)
; ---------------------------------------------------------------------
calc_sum:
    lda #$5A
    ldx #0
@l: clc
    adc sv_et,x
    eor #$A5
    inx
    cpx #SAVE_BYTES
    bne @l
    rts

load_save:
    ldx #3
@m: lda sv_magic,x
    cmp sv_magic_str,x
    bne @bad
    dex
    bpl @m
    jsr calc_sum
    cmp sv_sum
    bne @bad
    ldx #0
@c: lda sv_et,x
    sta rec_et,x
    inx
    cpx #SAVE_BYTES
    bne @c
    rts
@bad:
    jsr default_records
    jsr default_names
    jmp write_save

write_save:
    ldx #0
@c: lda rec_et,x
    sta sv_et,x
    inx
    cpx #SAVE_BYTES
    bne @c
    ldx #3
@m: lda sv_magic_str,x
    sta sv_magic,x
    dex
    bpl @m
    jsr calc_sum
    sta sv_sum
    rts

default_records:
    lda #<DEF_ET
    sta rec_et
    lda #>DEF_ET
    sta rec_et+1
    lda #<DEF_MPH
    sta rec_mph
    lda #>DEF_MPH
    sta rec_mph+1
    ldx #NAME_LEN-1
@l: lda def_et_name,x
    sta rec_et_name,x
    lda def_mph_name,x
    sta rec_mph_name,x
    dex
    bpl @l
    rts

default_names:
    ldx #NAME_LEN-1
@l: lda def_name1,x
    sta name1,x
    lda def_name2,x
    sta name2,x
    dex
    bpl @l
    rts

; ---------------------------------------------------------------------
; t1:t0 = nametable address of row A, column Y
rc_addr:
    sta t0
    lda #0
    sta t1
    asl t0
    rol t1
    asl t0
    rol t1
    asl t0
    rol t1
    asl t0
    rol t1
    asl t0
    rol t1
    tya
    clc
    adc t0
    sta t0
    lda t1
    adc #$20
    sta t1
    rts

; print the world records (PPU off): heading on row 24, lines on rows 26/27
print_records:
    PRINT 7, 24, str_world
    lda #26
; the two record lines only, ET on row A and MPH below (title screen: rows 27/28)
print_rec_rows:
    sta rec_row
    lda #<str_rec_et
    sta ptr
    lda #>str_rec_et
    sta ptr+1
    lda rec_row
    ldy #1
    jsr rc_addr
    jsr print_at
    lda #<str_rec_mph
    sta ptr
    lda #>str_rec_mph
    sta ptr+1
    ldx rec_row
    inx
    txa
    ldy #1
    jsr rc_addr
    jsr print_at
    lda rec_et
    sta dw
    lda rec_et+1
    sta dw+1
    jsr fmt_time
    lda rec_row
    ldy #13
    jsr rc_addr
    lda #5
    jsr print_txt
    lda rec_mph
    sta dw
    lda rec_mph+1
    sta dw+1
    jsr fmt_mph
    ldx rec_row
    inx
    txa
    ldy #12
    jsr rc_addr
    lda #6
    jsr print_txt
    lda rec_row
    ldy #20
    jsr rc_addr
    jsr set_addr
    ldx #0
@a: lda rec_et_name,x
    sta PPUDATA
    inx
    cpx #NAME_LEN
    bne @a
    ldx rec_row
    inx
    txa
    ldy #20
    jsr rc_addr
    jsr set_addr
    ldx #0
@b: lda rec_mph_name,x
    sta PPUDATA
    inx
    cpx #NAME_LEN
    bne @b
    rts

; ---------------------------------------------------------------------
;  title
; ---------------------------------------------------------------------
title_init:
    jsr ppu_off
    jsr set_banks_static
    jsr clear_oam
    jsr sound_off
    jsr music_stop
    jsr clear_nt
    ; big logo "TOP FUEL" (row 3) and "1000" (row 6)
    ldx #0
@lg:
    lda logo_row1,x
    sta t3
    txa
    asl a
    clc
    adc #8
    tay
    lda #3
    jsr big_letter
    inx
    cpx #8
    bne @lg
    ldx #0
@lg2:
    lda logo_row2,x
    sta t3
    txa
    asl a
    clc
    adc #12
    tay
    lda #6
    jsr big_letter
    inx
    cpx #4
    bne @lg2
    PRINT 2, 9, str_title2
    PRINT 8, 11, str_m_start
    PRINT 8, 13, str_m_mode
    PRINT 8, 15, str_m_play
    PRINT 8, 17, str_m_diff
    PRINT 8, 19, str_m_drv1
    PRINT 8, 21, str_m_drv2
    PRINT 8, 23, str_m_case
    PRINT 8, 25, str_m_clear
    lda #27                    ; records below the menu, no heading
    jsr print_rec_rows
    lda #<menu_pal
    sta ptr
    lda #>menu_pal
    sta ptr+1
    jsr load_palette
    lda #ST_TITLE
    sta game_state
    lda #1
    sta title_dirty
    jsr ppu_on
    lda #SONG_TITLE
    jmp music_play

start_game:
    lda game_mode
    beq @single
    cmp #2
    bne @ne
    jmp season_start
@ne:
    jmp ne_start
@single:
    jmp race_init

; draw 2x2 logo letter index t3 ($FF = blank) at row A, column Y (PPU off)
big_letter:
    stx t4
    sta t5
    sty t6
    lda t3
    cmp #$FF
    beq @r
    asl a
    asl a
    clc
    adc #80
    sta t3
    lda t5
    jsr rc_addr
    jsr set_addr
    lda t3
    sta PPUDATA
    clc
    adc #1
    sta PPUDATA
    lda t5
    clc
    adc #1
    ldy t6
    jsr rc_addr
    jsr set_addr
    lda t3
    clc
    adc #2
    sta PPUDATA
    adc #1
    sta PPUDATA
@r: ldx t4
    rts
logo_row1: .byte 0,1,2,$FF,3,4,5,6     ; T O P _ F U E L
logo_row2: .byte 7,8,8,8               ; 1 0 0 0

title_frame:
    lda pad_new
    ora pad_new+1
    sta t0
    and #BTN_START
    beq @ns
    jmp start_game
@ns:
    lda t0
    and #BTN_UP
    beq @nu
    dec menu_sel
    bpl @d
    lda #7
    sta menu_sel
    bne @d
@nu:
    lda t0
    and #BTN_DOWN
    beq @nd
    inc menu_sel
    lda menu_sel
    cmp #8
    bcc @d
    lda #0
    sta menu_sel
@d: lda #1
    sta title_dirty
    lda #0
    sta clear_arm
@nd:
    lda t0
    and #(BTN_A|BTN_LEFT|BTN_RIGHT)
    bne @act
    jmp @draw
@act:
    lda menu_sel
    bne @i1
    lda t0
    and #BTN_A
    jeq @draw
    jmp start_game
@i1:
    cmp #1
    bne @i1b
    ldx game_mode              ; single race -> national event -> season
    inx
    cpx #3
    bcc @md
    ldx #0
@md:
    stx game_mode
    jmp @dirty
@i1b:
    cmp #2
    bne @i2
    lda game_mode              ; national event: always 1 player
    bne @draw
    lda num_players
    eor #3                     ; 1 <-> 2
    sta num_players
    jmp @dirty
@i2:
    cmp #3
    bne @i3
    lda t0
    and #BTN_LEFT
    beq @inc
    dec difficulty
    bpl @dirty
    lda #2
    sta difficulty
    bne @dirty
@inc:
    inc difficulty
    lda difficulty
    cmp #3
    bcc @dirty
    lda #0
    sta difficulty
    beq @dirty
@i3:
    jsr title_pick
    bcs @dirty
    lda menu_sel
    ldx t0
    cpx #BTN_A
    bne @draw
    cmp #4
    bne @i4
    lda #0
    jmp name_init
@i4:
    cmp #5
    bne @i5
    lda #1
    jmp name_init
@i5:
    cmp #6
    bne @i6
    lda #0
    sta case_page
    jmp case_init
@i6:
    lda clear_arm
    bne @doclear
    lda #1
    sta clear_arm
    bne @dirty
@doclear:
    jsr default_records
    jsr write_save
    jmp title_init
@dirty:
    lda #1
    sta title_dirty
@draw:
    lda title_dirty
    jeq @out
    cmp #2                     ; the update takes two frames (one is too much
    beq @values               ; for vertical blank): the cursor, then the values
    lda #2
    sta title_dirty
    ; cursor
    ldx #0
@cur:
    stx t4
    txa
    asl a
    clc
    adc #11
    ldy #6
    jsr rc_addr
    lda #1
    jsr vq_start
    lda #T_SPACE
    ldy t4
    cpy menu_sel
    bne @sp
    lda #75                    ; arrow tile
@sp:
    sta vram_buf,x
    inx
    jsr vq_end
    ldx t4
    inx
    cpx #8
    bne @cur
    jmp @out
@values:
    lda #0
    sta title_dirty
    ; mode
    NTADDR 14, 13
    lda #<str_single
    sta ptr
    lda #>str_single
    sta ptr+1
    lda game_mode
    beq @sm
    lda #<str_natl
    sta ptr
    lda #>str_natl
    sta ptr+1
    lda game_mode
    cmp #2
    bne @sm
    lda #<str_season
    sta ptr
    lda #>str_season
    sta ptr+1
@sm:
    jsr vq_str
    ; players
    NTADDR 20, 15
    lda #<str_one
    sta ptr
    lda #>str_one
    sta ptr+1
    lda game_mode
    bne @p1
    lda num_players
    cmp #2
    bne @p1
    lda #<str_two
    sta ptr
    lda #>str_two
    sta ptr+1
@p1:
    jsr vq_str
    ; difficulty
    NTADDR 20, 17
    lda difficulty
    asl a
    tay
    lda diff_strs,y
    sta ptr
    lda diff_strs+1,y
    sta ptr+1
    jsr vq_str
    ; names (national event, season: the driver picked)
    lda #<name1
    sta ptr
    lda #>name1
    sta ptr+1
    lda game_mode
    beq @nm
    ldx #NE_ME
    jsr name_row
    lda drv_short_lo,x
    sta ptr
    lda drv_short_hi,x
    sta ptr+1
@nm:
    ldy #NAME_LEN-1
@n1:
    lda (ptr),y
    sta txt,y
    dey
    bpl @n1
    NTADDR 20, 19
    lda #NAME_LEN
    jsr vq_txt
    ldx #NAME_LEN-1
@n2:
    lda name2,x
    sta txt,x
    dex
    bpl @n2
    NTADDR 20, 21
    lda #NAME_LEN
    jsr vq_txt
    ; clear-records prompt
    NTADDR 22, 25
    lda #<str_blank8
    sta ptr
    lda #>str_blank8
    sta ptr+1
    lda clear_arm
    beq @cb
    lda #<str_sure2
    sta ptr
    lda #>str_sure2
    sta ptr+1
@cb:
    jsr vq_str
@out:
    lda #1
    sta upd_ready
    rts

; ---------------------------------------------------------------------
;  name entry (A = target: 0 driver 1, 1 driver 2, 2 ET record, 3 MPH record)
; ---------------------------------------------------------------------
name_init:
    sta edit_target
    jsr name_source            ; ptr -> name to edit
    ldy #NAME_LEN-1
@c: lda (ptr),y
    sta edit_name,y
    dey
    bpl @c
    lda #0
    sta edit_pos
    jsr ppu_off
    jsr set_banks_static
    jsr clear_oam
    jsr clear_nt
    lda edit_target
    cmp #2
    bcs @rec
    PRINT 7, 8, str_ne_drv
    jmp @help
@rec:
    bne @mph
    PRINT 9, 7, str_ne_et
    lda new_et
    sta dw
    lda new_et+1
    sta dw+1
    jsr fmt_time
    lda #9
    ldy #13
    jsr rc_addr
    lda #5
    jsr print_txt
    jmp @help
@mph:
    PRINT 8, 7, str_ne_mph
    lda new_mph
    sta dw
    lda new_mph+1
    sta dw+1
    jsr fmt_mph
    lda #9
    ldy #13
    jsr rc_addr
    lda #6
    jsr print_txt
@help:
    PRINT 5, 20, str_ne_h1
    PRINT 5, 22, str_ne_h2
    PRINT 5, 24, str_ne_h3
    lda #<menu_pal
    sta ptr
    lda #>menu_pal
    sta ptr+1
    jsr load_palette
    lda #ST_NAME
    sta game_state
    jsr ppu_on
    rts

; ptr -> source name for edit_target
name_source:
    lda edit_target
    cmp #2
    bcc @drv
    bne @m
    lda rec_et_car
    jmp @drv
@m: lda rec_mph_car
@drv:
    cmp #1
    beq @two
    lda #<name1
    sta ptr
    lda #>name1
    sta ptr+1
    rts
@two:
    lda #<name2
    sta ptr
    lda #>name2
    sta ptr+1
    rts

name_frame:
    lda pad_new
    ora pad_new+1
    sta t0
    ; find current character in the set
    ldy edit_pos
    lda edit_name,y
    ldx #0
@f: cmp name_chars,x
    beq @found
    inx
    cpx #NAME_NCHARS
    bne @f
    ldx #0
@found:
    lda t0
    and #BTN_UP
    beq @nu
    inx
    cpx #NAME_NCHARS
    bcc @set
    ldx #0
    beq @set
@nu:
    lda t0
    and #BTN_DOWN
    beq @nd
    dex
    bpl @set
    ldx #NAME_NCHARS-1
@set:
    lda name_chars,x
    ldy edit_pos
    sta edit_name,y
@nd:
    lda t0
    and #(BTN_RIGHT|BTN_A)
    beq @nr
    lda edit_pos
    cmp #NAME_LEN-1
    bcs @nr
    inc edit_pos
@nr:
    lda t0
    and #(BTN_LEFT|BTN_B)
    beq @nl
    lda edit_pos
    beq @nl
    dec edit_pos
@nl:
    lda t0
    and #BTN_START
    beq @draw
    jmp name_done
@draw:
    ldx #NAME_LEN-1
@cp:
    lda edit_name,x
    sta txt,x
    dex
    bpl @cp
    NTADDR 11, 14
    lda #NAME_LEN
    jsr vq_txt
    ldx #NAME_LEN-1
@cu:
    lda #T_SPACE
    cpx edit_pos
    bne @s
    lda #$3E                   ; '^'
@s: sta txt,x
    dex
    bpl @cu
    NTADDR 11, 15
    lda #NAME_LEN
    jsr vq_txt
    lda #1
    sta upd_ready
    rts

name_done:
    jsr name_source            ; the driver's own name takes the edit too
    ldy #NAME_LEN-1
@c: lda edit_name,y
    sta (ptr),y
    dey
    bpl @c
    lda edit_target
    cmp #2
    bcc @save
    bne @mph
    ; ET record
    lda new_et
    sta rec_et
    lda new_et+1
    sta rec_et+1
    ldy #NAME_LEN-1
@e: lda edit_name,y
    sta rec_et_name,y
    dey
    bpl @e
    lda rec_mph_car
    cmp rec_et_car
    bne @other
    jsr set_mph_record         ; same driver also holds the new MPH record
    lda #$FF
    sta rec_mph_car
@other:
    lda #$FF
    sta rec_et_car
    lda rec_mph_car
    cmp #$FF
    beq @save
    jsr write_save
    lda #3
    jmp name_init
@mph:
    jsr set_mph_record
    lda #$FF
    sta rec_mph_car
@save:
    jsr write_save
    jmp title_init

set_mph_record:
    lda new_mph
    sta rec_mph
    lda new_mph+1
    sta rec_mph+1
    ldy #NAME_LEN-1
@m: lda edit_name,y
    sta rec_mph_name,y
    dey
    bpl @m
    rts

; ---------------------------------------------------------------------
;  time slip
; ---------------------------------------------------------------------
compute_results:
    lda #$FF
    sta winner
    sta rec_et_car
    sta rec_mph_car
    lda car_dq
    ora car_dq+1
    bne @dq
    lda car_marki
    cmp #4
    bne @f0no
    lda car_marki+1
    cmp #4
    bne @w0
    ; both finished: earlier finish line crossing wins
    lda car_fh
    cmp car_fh+1
    bne @cmp
    lda car_fm
    cmp car_fm+1
    bne @cmp
    lda car_fl
    cmp car_fl+1
@cmp:
    bcc @w0
    beq @w0
    bcs @w1
@f0no:
    lda car_marki+1
    cmp #4
    beq @w1
    jmp @recs
@dq:
    lda car_dq
    bne @d0
    beq @w0
@d0:
    lda car_dq+1
    beq @w1
    ; both disqualified: a staging time-out came before any other foul
    lda car_dq
    cmp #4
    beq @w1
    lda car_dq+1
    cmp #4
    beq @w0
    ; both disqualified: a red light is the first foul and loses;
    ; two red lights -> the worst (earliest) loses
    lda car_dq
    cmp #1
    beq @l_red
    lda car_dq+1
    cmp #1
    bne @recs
    jmp @w0
@l_red:
    lda car_dq+1
    cmp #1
    beq @both_red
    jmp @w1
@both_red:
    lda car_rtl
    cmp car_rtl+1
    lda car_rtm
    sbc car_rtm+1
    lda car_rth
    sbc car_rth+1
    bvc @nv
    eor #$80
@nv:
    bmi @w1                    ; left RT smaller -> left loses
    jmp @w0
@w0:
    lda #0
    sta winner
    jmp @recs
@w1:
    lda #1
    sta winner
@recs:
    ; record checks for human drivers
    lda rec_et
    sta new_et
    lda rec_et+1
    sta new_et+1
    lda rec_mph
    sta new_mph
    lda rec_mph+1
    sta new_mph+1
    ldx #0
@rl:
    stx cur
    jsr car_et_ms              ; clean runs, red lights included
    bcs @next
    ldx cur
    lda dw
    cmp new_et
    lda dw+1
    sbc new_et+1
    bcs @noet
    lda dw
    sta new_et
    lda dw+1
    sta new_et+1
    stx rec_et_car
@noet:
    txa
    asl a
    tay
    lda car_mphl+1,y
    sta t0
    lda car_mphh+1,y
    sta t1
    lda new_mph
    cmp t0
    lda new_mph+1
    sbc t1
    bcs @next
    lda t0
    sta new_mph
    lda t1
    sta new_mph+1
    stx rec_mph_car
@next:
    ldx cur
    inx
    cpx num_players
    bne @rl
    rts

slip_init:
    jsr ppu_off
    jsr set_banks_static
    jsr clear_oam
    jsr clear_nt
    jsr compute_results
    jsr stats_record           ; career stats (case.s)
    jsr sea_crash              ; season: a crash costs a part
    PRINT 5, 2, str_slip
    PRINT 12, 5, str_left
    PRINT 23, 5, str_right
    PRINT 1, 8, str_l_rt
    PRINT 1, 9, str_l_60
    PRINT 1, 10, str_l_330
    PRINT 1, 11, str_l_660
    PRINT 1, 12, str_l_660m
    PRINT 1, 13, str_l_1000
    PRINT 1, 14, str_l_1000m
    ; names
    NTADDR 10, 6
    jsr set_addr
    ldx #0
@n1:
    lda drv_name1,x
    sta PPUDATA
    inx
    cpx #NAME_LEN
    bne @n1
    NTADDR 21, 6
    jsr set_addr
    ldx #0
@n2:
    lda drv_name2,x
    sta PPUDATA
    inx
    cpx #NAME_LEN
    bne @n2
    ldx #0
    jsr slip_column
    ldx #1
    jsr slip_column
    jsr slip_mov
    jsr slip_hole
    jsr sea_crash_msg
    ; new records
    lda rec_et_car
    cmp #$FF
    beq @nr1
    PRINT 6, 19, str_newet
@nr1:
    lda rec_mph_car
    cmp #$FF
    beq @nr2
    PRINT 5, 20, str_newmph
@nr2:
    lda game_mode              ; national event: records are signed automatically
    beq @single
    jsr ne_autosign
    jsr print_records
    PRINT 8, 22, str_slip_ne
    jmp @pal
@single:
    jsr print_records
    lda rec_et_car
    and rec_mph_car
    cmp #$FF
    beq @h
    PRINT 6, 21, str_slip_h3
    PRINT 8, 22, str_slip_h4
    jmp @pal
@h: PRINT 8, 21, str_slip_h1
    PRINT 10, 22, str_slip_h2
@pal:
    jsr slip_trophy
    lda #<menu_pal
    sta ptr
    lda #>menu_pal
    sta ptr+1
    jsr load_palette
    lda #ST_SLIP
    sta game_state
    jsr ppu_on
    rts

; print one car's column of the time slip (X = car)
slip_column:
    stx cur
    lda slip_col,x
    sta t6
    ; reaction time
    lda car_flags,x
    and #F_BEAMOUT
    bne @rt
    lda #5
    ldx #1
    jsr fmt_dashes
    jmp @prt
@rt:
    jsr fmt_rt
@prt:
    lda #8
    jsr slip_print5
    ; mark times 60/330/660 -> rows 9,10,11 ; 1000 -> row 13
    lda #0
    sta t5
@m: ldx cur
    lda t5
    cmp car_marki,x
    bcc @have
    lda #5
    ldx #1
    jsr fmt_dashes
    jmp @pm
@have:
    txa
    asl a
    asl a
    clc
    adc t5
    tay
    lda car_tl,y
    sta d_num
    lda car_tm,y
    sta d_num+1
    lda car_th,y
    sta d_num+2
    jsr ticks_to_ms
    jsr fmt_time
@pm:
    ldy t5
    lda slip_rows,y
    jsr slip_print5
    inc t5
    lda t5
    cmp #4
    bne @m
    ; mph at 660 (row 12) and 1000 (row 14)
    lda #0
    sta t5
@s: ldx cur
    lda t5
    clc
    adc #3                     ; need mark index 2 or 3 passed
    sbc #0
    cmp car_marki,x
    bcc @hv
    lda #6
    ldx #3
    jsr fmt_dashes
    jmp @ps
@hv:
    txa
    asl a
    clc
    adc t5
    tay
    lda car_mphl,y
    sta dw
    lda car_mphh,y
    sta dw+1
    jsr fmt_mph
@ps:
    ldy t5
    lda slip_mrows,y
    ldy t6
    jsr rc_addr
    lda #6
    jsr print_txt
    inc t5
    lda t5
    cmp #2
    bne @s
    ; result
    ldx cur
    lda #<str_lose
    sta ptr
    lda #>str_lose
    sta ptr+1
    cpx winner
    bne @nw
    lda #<str_win
    sta ptr
    lda #>str_win
    sta ptr+1
@nw:
    lda car_dq,x
    beq @res
    asl a
    tay
    lda dq_strs-2,y
    sta ptr
    lda dq_strs-1,y
    sta ptr+1
@res:
    lda #16
    ldy t6
    jsr rc_addr
    jsr print_at
    rts

slip_print5:
    ldy t6
    jsr rc_addr
    lda #5
    jmp print_txt


; "HOLESHOT" beside the winner's trophy (row 17), in races that have a winner
slip_hole:
    lda game_mode
    beq @h
    lda ne_stage
    beq @r                     ; qualifying runs have no winner
@h: jsr holeshot
    bcs @r
    ldx winner
    lda slip_col,x
    sec
    sbc #4
    tay
    lda #17
    jsr rc_addr
    lda #<str_hole
    sta ptr
    lda #>str_hole
    sta ptr+1
    jmp print_at
@r: rts

; C clear when the winner won on a holeshot: both runs clean and the winner's
; ET the slower one, so the better reaction time won the race
holeshot:
    lda car_dq
    ora car_dq+1
    bne @no
    lda winner
    cmp #2
    bcs @no
    eor #1
    tax
    jsr car_et_ms
    bcs @no
    lda dw
    sta mw
    lda dw+1
    sta mw+1
    ldx winner
    jsr car_et_ms
    bcs @no
    lda mw                     ; loser's ET < winner's: C clear
    cmp dw
    lda mw+1
    sbc dw+1
    rts
@no:
    sec
    rts

; margin of victory (both cars reached the finish): "MOV" + D.DDDD on row 15
slip_mov:
    lda car_marki
    cmp #4
    jne @no
    lda car_marki+1
    cmp #4
    jne @no
    sec                        ; d_num = |finish tick 0 - finish tick 1|
    lda car_fl
    sbc car_fl+1
    sta d_num
    lda car_fm
    sbc car_fm+1
    sta d_num+1
    lda car_fh
    sbc car_fh+1
    sta d_num+2
    bcs @pos
    ldx #0
    sec
@neg:
    lda #0
    sbc d_num,x
    sta d_num,x
    inx
    cpx #3
    bne @neg
@pos:
    lda #10                    ; ticks are 10 us: -> 0.1 ms units
    sta d_den
    lda #0
    sta d_den+1
    jsr div24_16
    lda d_num
    sta dw
    lda d_num+1
    sta dw+1
    lda d_num+2
    beq @ok
    lda #$FF
    sta dw
    sta dw+1
@ok:
    jsr bin16_dec
    lda dec_buf
    ora #T_DIGIT
    sta txt
    lda #T_DOT
    sta txt+1
    ldx #1
@d: lda dec_buf,x
    ora #T_DIGIT
    sta txt+1,x
    inx
    cpx #5
    bne @d
    PRINT 1, 15, str_mov
    ldy #9                     ; left of the trophy
    lda #15
    jsr rc_addr
    lda #6
    jmp print_txt
@no:
    rts

slip_col:   .byte 11, 22
slip_rows:  .byte 9, 10, 11, 13
slip_mrows: .byte 12, 14
dq_strs:    .word str_redl, str_cross, str_crash, str_tmout

slip_frame:
    lda pad_new
    ora pad_new+1
    sta t0
    lda rec_et_car
    and rec_mph_car
    cmp #$FF
    beq @nopend
    lda t0
    and #BTN_START
    beq @out
    lda rec_et_car
    cmp #$FF
    beq @m
    lda #2
    jmp name_init
@m: lda #3
    jmp name_init
@nopend:
    lda t0
    and #BTN_START
    beq @ns
    lda game_mode
    beq @again
    jmp ne_after_race
@again:
    jmp race_init
@ns:
    lda t0
    and #BTN_SEL
    beq @out
    jmp title_init
@out:
    lda #1
    sta upd_ready
    rts

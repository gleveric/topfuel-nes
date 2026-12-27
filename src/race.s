; =====================================================================
;  race: setup, physics, staging, christmas tree, AI, HUD, sprites
; =====================================================================

; distance constants (1/1024 ft, biased by +64 ft = $010000)
D_START    = $00D800           ; -10 ft (burnout box)
D_PRESTAGE = $00FD9A           ; -0.6 ft
D_STAGE    = $010000           ;  0 ft
D_BEAM     = $010400           ; +1 ft  (start beam / rollout)
D_DEEP     = D_PRESTAGE + $400 ; the tire clears the pre-stage beam: deep staged
D_TRAP     = $268000
DQ_TIMEOUT = 4
STAGE_LIMIT = 420                ; 7 s to stage once the other car is staged           ; 2400 ft: sand trap / catch net
D_NEAR     = $00F800           ; -2 ft: creep slows down here
BRAKE      = 2900
BURN_ACC   = 6                 ; burnout: speed gain per frame (1/1024 ft/frame)
BURN_MAX   = 480               ; burnout top speed, ~28 ft/s
LAUNCH_DLY = 5                 ; rollout: frames from the throttle to the car moving (~.20 s to the beam)
GREEN_DELAY= 40000             ; .400 s pro tree, in 10 us ticks
TICKS_FRAME= 1664

; carry set if car X distance >= constant k
.macro CMPD k
    lda car_d2,x
    cmp #^(k)
    bne :+
    lda car_d1,x
    cmp #>(k)
    bne :+
    lda car_d0,x
    cmp #<(k)
:
.endmacro

; ---------------------------------------------------------------------
race_init:
    jsr ppu_off
    jsr set_banks_static
    jsr clear_oam
    jsr music_stop
    jsr set_perf
    jsr sound_off
    jsr setup_names
    ; nametables
    bit PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #0
    sta PPUADDR
    lda #<race_nt
    sta ptr
    lda #>race_nt
    sta ptr+1
    ldx #8
    ldy #0
@c: lda (ptr),y
    sta PPUDATA
    iny
    bne @c
    inc ptr+1
    dex
    bne @c
    jsr draw_hud_static
    lda #<race_pal
    sta ptr
    lda #>race_pal
    sta ptr+1
    jsr load_palette
    jsr car_colors
    ldx #1
@car:
    jsr car_reset
    dex
    bpl @car
    lda #0
    sta race_phase
    sta tick
    sta tick+1
    sta tick+2
    sta race_timer
    sta race_timer+1
    sta end_timer
    sta stage_timer
    sta stage_timer+1
    sta hud_skip
    sta paused
    sta snd_timer
    lda #$FF
    sta winner
    sta last_phase
    jsr ai_setup
    jsr build_events
    jsr update_track_banks
    lda #ST_RACE
    sta game_state
    lda #1
    sta screen_mode
    jsr ppu_on
    rts

car_reset:
    lda #<D_START
    sta car_d0,x
    lda #>D_START
    sta car_d1,x
    lda #^D_START
    sta car_d2,x
    lda #0
    sta car_sf,x
    sta car_sl,x
    sta car_sh,x
    sta car_latl,x
    sta car_lath,x
    sta car_vlatl,x
    sta car_vlath,x
    sta car_phase,x
    sta car_dq,x
    sta car_xfoul,x
    sta car_ldly,x
    sta car_deep,x
    sta car_chute,x
    sta car_flags,x
    sta car_in,x
    sta car_rev,x
    sta eng_rpm,x
    sta car_marki,x
    sta car_ltime,x
    sta car_rtl,x
    sta car_rtm,x
    sta car_rth,x
    sta car_spin,x
    sta car_rtshown,x
    sta ai_state,x
    sta ai_count,x
    lda #40
    sta car_temp,x
    lda #255
    sta car_tgrip,x
    sta car_grip,x
    lda #$FF
    sta car_msg,x
    ; clear mark times
    txa
    asl
    asl
    tay
    lda #0
    sta car_tl,y
    sta car_tl+1,y
    sta car_tl+2,y
    sta car_tl+3,y
    sta car_tm,y
    sta car_tm+1,y
    sta car_tm+2,y
    sta car_tm+3,y
    sta car_th,y
    sta car_th+1,y
    sta car_th+2,y
    sta car_th+3,y
    txa
    asl
    tay
    lda #0
    sta car_mphl,y
    sta car_mphl+1,y
    sta car_mphh,y
    sta car_mphh+1,y
    rts

; ---- IRQ event table for the split screen
build_events:
    ldy #0
@p: lda shear_p1,y
    sta ev_scroll+1,y
    lda shear_p2,y
    sta ev_scroll+19,y
    iny
    cpy #16
    bne @p
    lda #128                   ; sky (both halves)
    sta ev_scroll
    sta ev_scroll+18
    lda #0                     ; player 2 HUD
    sta ev_scroll+17
    lda #BK_RFONT
    sta ev_r0
    sta ev_r0+17
    sta ev_r0+18
    lda #BK_ANIM
    sta ev_r1
    sta ev_r1+17
    sta ev_r1+18
    ldx #0
@l: lda ev_lines+1,x
    sec
    sbc ev_lines,x
    sec
    sbc #1
    sta ev_lat,x
    inx
    cpx #NUM_EV-1
    bne @l
    lda #$FF
    sta ev_lat+NUM_EV-1
    ; low byte of the VRAM address for each event: coarse Y low bits + coarse X
    ldx #0
@lo:
    lda ev_srcy,x
    and #$38
    asl a
    asl a
    sta t0
    lda ev_scroll,x
    lsr a
    lsr a
    lsr a
    ora t0
    sta ev_lo,x
    inx
    cpx #NUM_EV
    bne @lo
    jmp update_track_banks

; ---- per-band tile sets: wall phase (one per 4 ft) and track markings
; (starting line, checkered finish line, sand trap) for both views
update_track_banks:
    ldx #0                     ; X = view for the whole routine
@v: lda car_d1,x               ; wall phase (0..7) * 16 + anim base
    and #$70
    clc
    adc #BK_ANIM
    sta t4
    ldy ev_off,x
    lda #BK_TRK                ; default: plain track in every band
    .repeat 16, I
    sta ev_r0+1+I,y
    .endrepeat
    lda t4
    .repeat 16, I
    sta ev_r1+1+I,y
    .endrepeat
    ; past the finish line: no grandstands; past the sand trap: gravel
    ldy #1
    lda #2*TM_EMPTY
    jsr far_bands
    ldy #2
    lda #2*TM_SAND
    jsr far_bands
@lines:
    ldy #0
    jsr mark_r
    ldy #2*TM_START
    jsr set_line
    ldy #1
    jsr mark_r
    ldy #2*TM_FINISH
    jsr set_line
    inx
    cpx #2
    jne @v
    rts

ev_off: .byte 0, 18             ; first track band event of each view, minus 1

; every band further away than mark Y gets tile set A (= 2*mode); X = view
far_bands:
    sta t6
    jsr mark_r
    cmp #$FF
    beq @r
    cmp #$FE
    beq @all
    lsr a
    lsr a
    cmp #16
    bcc @cnt
@all:
    lda #16
@cnt:
    tay
    beq @r
    sty t5
    ldy ev_off,x
@s: lda #BK_TRK
    clc
    adc t6
    sta ev_r0+1,y
    lda t4
    clc
    adc t6
    sta ev_r1+1,y
    iny
    dec t5
    bne @s
@r: rts

; A = screen row (r) of track mark Y for car X's camera
;   $FE = already passed (or right under the camera), $FF = beyond the horizon
mark_r:
    lda mk_lo,y
    clc
    adc #$00                   ; + 25 ft: camera sits at the rear tires
    sta t0
    lda mk_mid,y
    adc #$64
    sta t1
    lda mk_hi,y
    adc #0
    sta t2
    lda t0
    sec
    sbc car_d0,x
    lda t1
    sbc car_d1,x
    sta t1
    lda t2
    sbc car_d2,x
    cmp #$80                   ; feet = >> 10
    ror a
    ror t1
    cmp #$80
    ror a
    ror t1
    sta t2
    tay                        ; (sta sets no flags)
    bmi @behind                ; negative -> could be just behind
    lda t1
    clc
    adc #16
    sta t3
    lda t2
    adc #0
    bne @far
@look:
    ldy t3
    lda opp_depth,y
    cmp #255
    beq @passed
    rts
@behind:
    lda t1
    clc
    adc #16
    sta t3
    lda t2
    adc #0
    beq @look                  ; -16..-1 ft is still in the table
@passed:
    lda #$FE
    rts
@far:
    lda #$FF
    rts

; band of row A (rows 0..63 only) gets mode*2 in Y; X = view
set_line:
    cmp #64
    bcs @r
    lsr a
    lsr a
    clc
    adc ev_off,x
    sty t6
    tay
    lda #BK_TRK
    clc
    adc t6
    sta ev_r0+1,y
    lda t4
    clc
    adc t6
    sta ev_r1+1,y
@r: rts

; marks: 0 start, 1 finish (1000 ft), 2 sand trap, 3..5 the 60 / 330 / 660 ft timers
mk_lo:  .byte <$010000, <$10A400, <D_TRAP, <$01F400, <$062C00, <$0B5400
mk_mid: .byte >$010000, >$10A400, >D_TRAP, >$01F400, >$062C00, >$0B5400
mk_hi:  .byte ^$010000, ^$10A400, ^D_TRAP, ^$01F400, ^$062C00, ^$0B5400
blk_marks: .byte 0, 3, 4, 5, 1
; ---------------------------------------------------------------------
race_frame:
    lda pad_new
    and #BTN_START
    beq @np
    lda paused
    eor #1
    sta paused
    jsr sound_off
@np:
    lda paused
    beq @run
    lda pad_new
    and #BTN_SEL
    beq @pz
    jsr sound_off
    jmp title_init
@pz:
    lda #1
    sta upd_ready
    rts
@run:
    lda pad
    sta car_in
    lda num_players
    cmp #2
    bne @ai
    lda pad+1
    sta car_in+1
    jmp @go
@ai:
    jsr ai_update
@go:
    lda tick
    sta tick_prev
    lda tick+1
    sta tick_prev+1
    lda tick+2
    sta tick_prev+2
    ldx #0
    jsr car_update
    ldx #1
    jsr car_update
    jsr check_collision
    jsr tree_update
    lda game_state
    cmp #ST_RACE
    beq @still
    rts                        ; switched to time slip
@still:
    lda tick
    clc
    adc #<TICKS_FRAME
    sta tick
    lda tick+1
    adc #>TICKS_FRAME
    sta tick+1
    lda tick+2
    adc #0
    sta tick+2
    lda hud_skip
    beq @hud
    lda #0
    sta hud_skip
    beq @nohud
@hud:
    jsr hud_update
@nohud:
    jsr build_oam
    jsr update_track_banks
    jsr sound_race
    lda #1
    sta upd_ready
    rts

; ---------------------------------------------------------------------
tree_update:
    lda race_phase
    bne @p1
    jsr stage_clock
    jsr both_ready
    bne @done
    lda car_phase
    ora car_phase+1
    bne @done
    jsr rand
    and #63
    clc
    adc #40
    sta tree_timer
    lda #1
    sta race_phase
@done:
    rts
@p1:
    cmp #1
    bne @p2
    lda car_phase
    ora car_phase+1
    bne @go1                   ; somebody already left: keep going
    jsr both_ready
    beq @go1
    lda #0                     ; a car un-staged: reset
    sta race_phase
    rts
@go1:
    dec tree_timer
    bne @done
    lda tick
    clc
    adc #<GREEN_DELAY
    sta green_t
    lda tick+1
    adc #>GREEN_DELAY
    sta green_t+1
    lda tick+2
    adc #0
    sta green_t+2
    lda #2
    sta race_phase
    jmp beep_amber
@p2:
    cmp #2
    bne @p3
    lda tick+2
    cmp green_t+2
    bne @c
    lda tick+1
    cmp green_t+1
    bne @c
    lda tick
    cmp green_t
@c: bcc @done
    lda #3
    sta race_phase
    lda #0
    sta race_timer
    sta race_timer+1
    jmp beep_green
@p3:
    cmp #3
    bne @p4
    inc race_timer
    bne @nt
    inc race_timer+1
@nt:
    ldx #1
@e: lda car_phase,x
    cmp #3
    beq @ok
    cmp #0
    bne @wait                  ; still running
    lda car_dq,x               ; timed out at staging
    bne @ok
    lda race_timer+1           ; never launched: give up after 10 s
    cmp #>600
    bcc @wait
    bne @ok
    lda race_timer
    cmp #<600
    bcc @wait
@ok:
    dex
    bpl @e
    lda #4
    sta race_phase
    lda #90
    sta end_timer
@wait:
    rts
@p4:
    dec end_timer
    bne @wait
    jsr sound_off
    jmp slip_init

; Z set when both cars are fully staged and stopped (a car already out, timed
; out or rolled through the beams, counts as ready: the tree starts for the other)
both_ready:
    ldx #1
@l: lda car_dq,x
    bne @ok
    lda car_flags,x
    and #F_STAGE
    beq @no
    lda car_sl,x
    ora car_sh,x
    bne @no
@ok:
    dex
    bpl @l
    lda #0
    rts
@no:
    lda #1
    rts

; NHRA auto-start: once both cars are pre-staged and one is fully staged,
; the other has STAGE_LIMIT frames to stage or it is disqualified
stage_clock:
    lda car_dq
    ora car_dq+1
    bne @reset
    lda car_flags
    and car_flags+1
    and #F_PRESTAGE
    beq @reset
    lda car_flags
    eor car_flags+1
    and #F_STAGE
    beq @reset                 ; neither or both staged
    inc stage_timer
    bne @c
    inc stage_timer+1
@c: lda stage_timer+1
    cmp #>STAGE_LIMIT
    bcc @r
    lda stage_timer
    cmp #<STAGE_LIMIT
    bcc @r
    ldx #0
    lda car_flags
    and #F_STAGE
    beq @dq
    inx
@dq:
    lda #DQ_TIMEOUT
    sta car_dq,x
    jmp beep_red
@reset:
    lda #0
    sta stage_timer
    sta stage_timer+1
@r: rts

; ---------------------------------------------------------------------
car_update:
    stx cur
    lda car_d0,x
    sta pv
    lda car_d1,x
    sta pv+1
    lda car_d2,x
    sta pv+2
    lda car_flags,x
    and #F_CRASH
    beq @nc
    jmp car_crashed
@nc:
    lda car_phase,x
    bne @l
    lda car_dq,x               ; timed out at staging: car is parked
    beq @pre
    lda car_flags,x
    and #<~(F_THROTTLE|F_SPIN|F_BURN)
    sta car_flags,x
    lda #0
    sta car_sl,x
    sta car_sh,x
    rts
@pre:
    jmp car_prerace
@l: cmp #3
    bne @r
    lda car_flags,x
    and #<~(F_THROTTLE|F_SPIN)
    sta car_flags,x
    rts
@r: jmp car_running

; ---- before launch: burnout, creeping into the beams, launch
car_prerace:
    lda car_in,x
    sta t0
    and #(BTN_A|BTN_B)
    cmp #(BTN_A|BTN_B)
    bne @noburn
    lda car_flags,x
    ora #F_BURN                ; a quarter-inch of throttle: smoke, no header flames
    and #<~F_THROTTLE
    sta car_flags,x
    lda car_temp,x
    cmp #255
    beq @hot
    inc car_temp,x
@hot:
    lda car_temp,x
    cmp #90
    bcc @nb
    lda car_flags,x
    ora #F_BURNED
    sta car_flags,x
@nb:
    ; the car pulls forward through the burnout: green tires ~20 ft past the line
    lda car_rev,x
    beq @bf
    lda car_sl,x               ; rolling backwards: stop first
    ora car_sh,x
    beq @bz
    jmp @stop
@bz:
    sta car_rev,x
@bf:
    lda car_sl,x
    clc
    adc #BURN_ACC
    sta car_sl,x
    lda car_sh,x
    adc #0
    sta car_sh,x
    cmp #>BURN_MAX
    bcc @bm
    lda #>BURN_MAX
    sta car_sh,x
    lda car_sl,x
    cmp #<BURN_MAX
    bcc @bm
    lda #<BURN_MAX
    sta car_sl,x
@bm:
    lda #0
    sta car_sf,x
    jmp @move
@noburn:
    lda car_flags,x
    and #<~(F_BURN|F_THROTTLE)
    sta car_flags,x
    and #F_PRESTAGE            ; pre-staged: tire temperature is frozen
    bne @nocool
    lda frame_cnt
    and #31                    ; cools 1 degree every ~.5 s
    bne @nocool
    lda car_temp,x
    cmp #41
    bcc @nocool
    dec car_temp,x
@nocool:
    lda t0
    and #BTN_A
    beq @nolaunch
    lda car_flags,x
    ora #F_THROTTLE
    sta car_flags,x
    lda race_phase
    beq @nolaunch
    lda car_flags,x
    and #F_STAGE
    beq @nolaunch
    jmp car_launch
@nolaunch:
    lda t0
    and #BTN_B
    jne @stop
    lda t0
    and #BTN_UP
    beq @noup
    lda car_rev,x
    beq @fw
    lda car_sl,x               ; still backing up: stop first
    ora car_sh,x
    bne @stop
    sta car_rev,x
@fw:
    lda car_sh,x               ; still rolling from the burnout: slow down first
    bne @stop
    lda car_d2,x
    bne @near
    lda car_d1,x
    cmp #>D_NEAR
    bcs @near
    lda #171                   ; ~10 ft/s
    bne @tgt
@near:
    lda #26                    ; ~1.5 ft/s
@tgt:
    sta t1
    lda car_sl,x
    clc
    adc #6
    cmp t1
    bcc @st
    lda t1
@st:
    sta car_sl,x
    lda #0
    sta car_sh,x
    jmp @move
@noup:
    lda t0
    and #BTN_DOWN
    beq @stop
    lda car_rev,x
    bne @rv
    lda car_sl,x               ; still rolling forward: stop first
    ora car_sh,x
    bne @stop
    lda #1
    sta car_rev,x
@rv:
    lda #26                    ; ~1.5 ft/s through the beams
    sta t1
    CMPD D_BEAM
    bcc @rs
    lda #171                   ; ~10 ft/s back from the burnout
    sta t1
@rs:
    lda car_sl,x
    clc
    adc #6
    cmp t1
    bcc @rt
    lda t1
@rt:
    sta car_sl,x
    lda #0
    sta car_sh,x
    jmp @move
@stop:
    lda #12                    ; coast down (harder from burnout speed)
    ldy car_sh,x
    beq @s1
    lda #24
@s1:
    sta t1
    lda car_sl,x
    sec
    sbc t1
    sta car_sl,x
    lda car_sh,x
    sbc #0
    bcs @s2
    lda #0
    sta car_sl,x
@s2:
    sta car_sh,x
@move:
    lda car_rev,x
    bne @back
    lda car_d0,x
    clc
    adc car_sl,x
    sta car_d0,x
    lda car_d1,x
    adc car_sh,x
    sta car_d1,x
    lda car_d2,x
    adc #0
    sta car_d2,x
    jmp @steer
@back:
    lda car_d0,x
    sec
    sbc car_sl,x
    sta car_d0,x
    lda car_d1,x
    sbc car_sh,x
    sta car_d1,x
    lda car_d2,x
    sbc #0
    sta car_d2,x
    CMPD D_START
    bcs @steer
    lda #<D_START
    sta car_d0,x
    lda #>D_START
    sta car_d1,x
    lda #^D_START
    sta car_d2,x
@steer:
    lda t0
    and #BTN_RIGHT
    beq @nr
    lda car_latl,x
    clc
    adc #$40
    sta car_latl,x
    lda car_lath,x
    adc #0
    sta car_lath,x
@nr:
    lda t0
    and #BTN_LEFT
    beq @nl
    lda car_latl,x
    sec
    sbc #$40
    sta car_latl,x
    lda car_lath,x
    sbc #0
    sta car_lath,x
@nl:
    lda car_lath,x             ; keep within +-16 while staging
    bmi @neg
    cmp #16
    bcc @lok
    lda #15
    sta car_lath,x
    bne @lok
@neg:
    cmp #$F0
    bcs @lok
    lda #$F0
    sta car_lath,x
@lok:
    jsr stage_lights
    lda race_phase
    beq @r
    jmp check_beam_out
@r: rts

; A car only stages creeping forward or stopped in the beams. Rolling through
; them in the burnout or backing up behind the line lights nothing, so the
; other driver (and the staging clock) never takes it for a staged car.
; The beams are 7 in apart and a tire blocks each for 1 ft: creeping on past
; the stage beam turns the pre-stage bulb out (deep staged; the car still counts
; as pre-staged), and creeping past the stage beam too is a red light.
stage_lights:
    lda car_flags,x
    sta t2                     ; last frame's bulbs
    and #<~(F_PRESTAGE|F_STAGE)
    sta car_flags,x
    lda #0
    sta car_deep,x
    lda car_flags,x
    and #(F_BEAMOUT|F_BURN)
    jne @r
    lda car_sh,x               ; faster than a creep: still rolling from the burnout
    jne @r
    lda car_rev,x
    beq @fwd
    lda car_sl,x               ; backing up and still moving
    jne @r
@fwd:
    CMPD D_BEAM
    bcs @thru
    CMPD D_STAGE
    bcc @pre
    lda car_flags,x
    ora #(F_PRESTAGE|F_STAGE)
    sta car_flags,x
    CMPD D_DEEP
    bcc @r
    inc car_deep,x
    rts
@thru:
    ; crept out of the stage beam before the tree came on (from then on
    ; check_beam_out takes it): a red light, and the car is parked
    lda t2
    and #F_STAGE
    beq @r
    lda car_rev,x
    ora race_phase
    ora car_dq,x
    bne @r
    lda #1
    sta car_dq,x
    lda #$80                   ; no reaction time
    sta car_rth,x
    lda #0
    sta car_rtl,x
    sta car_rtm,x
    jmp beep_red
@pre:
    CMPD D_PRESTAGE
    bcc @r
    lda car_flags,x
    ora #F_PRESTAGE
    sta car_flags,x
@r: rts

car_launch:
    lda #LAUNCH_DLY            ; clutch and tires take a moment to get the car rolling
    sta car_ldly,x
    lda #1
    sta car_phase,x
    lda #0
    sta car_ltime,x
    sta car_rev,x
    sta car_sl,x
    sta car_sh,x
    sta car_sf,x
launch_grip:
    lda car_temp,x
    sec
    sbc #150
    bcs @pos
    eor #$FF
    adc #1
@pos:
    cmp #13
    bcs @pen
    lda #255
    bne @set
@pen:
    sec
    sbc #12
    sta t1
    asl a
    bcs @min
    adc t1
    bcs @min
    sta t1
    lda #255
    sec
    sbc t1
    bcc @min
    cmp #120
    bcs @set
@min:
    lda #120
@set:
    sta car_tgrip,x
    rts

; ---- launched: acceleration, chute, brakes, steering, timing
car_running:
    lda car_ltime,x
    cmp #255
    beq @lt
    inc car_ltime,x
@lt:
    lda car_ldly,x             ; rollout delay: throttle open, car not moving yet
    beq @go
    dec car_ldly,x
    lda car_flags,x
    ora #F_THROTTLE
    sta car_flags,x
    rts
@go:
    lda car_in,x
    sta t0
    and #BTN_SEL
    beq @nochute
    lda #1
    sta car_chute,x
@nochute:
    ; grip = temp grip * groove grip
    lda car_lath,x
    bpl @p
    eor #$FF
    clc
    adc #1
@p: cmp #24
    bcc @g1
    lda #24
@g1:
    asl a
    asl a
    sta t1
    lda #255
    sec
    sbc t1
    sta m_b
    lda car_tgrip,x
    sta m_a
    jsr mul8
    lda m_res+1
    sta car_grip,x
    ; wheelspin amount
    lda #0
    sta car_spin,x
    lda car_flags,x
    and #<~F_SPIN
    sta car_flags,x
    lda car_grip,x
    cmp #210
    bcs @nospin
    lda #210
    sec
    sbc car_grip,x
    lsr a
    lsr a
    lsr a
    lsr a
    sta car_spin,x
    lda car_phase,x
    cmp #1
    bne @nospin
    lda t0
    and #BTN_A
    beq @nospin
    lda car_flags,x
    ora #F_SPIN
    sta car_flags,x
@nospin:
    ; speed table index
    lda car_sh,x
    lsr a
    cmp #32
    bcc @si
    lda #31
@si:
    tay
    lda car_phase,x
    cmp #1
    bne @coast
    lda t0
    and #BTN_A
    beq @coast
    lda car_flags,x
    ora #F_THROTTLE
    sta car_flags,x
    lda accel_tab_lo,y
    sta mw
    lda accel_tab_hi,y
    sta mw+1
    ; season: missing upgrades (or a lower-ranked CPU driver) cost acceleration,
    ; tires below ~200 mph, engine above it, chassis everywhere
    cpy #10
    lda car_pen_lo,x
    bcc @pp
    lda car_pen_hi,x
@pp:
    beq @nopen
    eor #$FF                   ; grip * (255 - penalty) / 256
    sta m_a
    lda car_grip,x
    sta m_b
    jsr mul8
    lda m_res+1
    sta m_b
    jmp @acc
@nopen:
    lda car_grip,x
    sta m_b
@acc:
    jsr mul16x8
    lda car_sf,x
    clc
    adc mr+1
    sta car_sf,x
    lda car_sl,x
    adc mr+2
    sta car_sl,x
    lda car_sh,x
    adc #0
    sta car_sh,x
    jmp @extra
@coast:
    lda car_flags,x
    and #<~F_THROTTLE
    sta car_flags,x
    lda drag_tab_lo,y
    sta t2
    lda drag_tab_hi,y
    sta t3
    jsr spd_sub
@extra:
    lda car_chute,x
    beq @nc
    lda chute_tab_lo,y
    sta t2
    lda chute_tab_hi,y
    sta t3
    jsr spd_sub
@nc:
    lda t0
    and #BTN_B
    beq @nb
    lda #<BRAKE
    sta t2
    lda #>BRAKE
    sta t3
    jsr spd_sub
@nb:
    ; move
    lda car_d0,x
    clc
    adc car_sl,x
    sta car_d0,x
    lda car_d1,x
    adc car_sh,x
    sta car_d1,x
    lda car_d2,x
    adc #0
    sta car_d2,x
    jsr steer_car
    jsr check_beam_out
    jsr check_marks
    jsr lane_check
    lda car_flags,x
    and #F_CRASH
    bne @r
    ; sand trap at the end of the shutdown area
    CMPD D_TRAP
    bcc @notrap
    lda car_sh,x
    beq @stopnow
    jmp do_crash
@stopnow:
    lda #0
    sta car_sl,x
    sta car_sf,x
@notrap:
    ; stopped?
    lda car_sl,x
    ora car_sh,x
    bne @r
    lda car_ltime,x
    cmp #30
    bcc @r
    lda #3
    sta car_phase,x
@r: rts

; subtract t3:t2 (1/256 units) from speed of car X, clamp at 0
spd_sub:
    lda car_sf,x
    sec
    sbc t2
    sta car_sf,x
    lda car_sl,x
    sbc t3
    sta car_sl,x
    lda car_sh,x
    sbc #0
    sta car_sh,x
    bcs @ok
    lda #0
    sta car_sf,x
    sta car_sl,x
    sta car_sh,x
@ok:
    rts

steer_car:
    lda car_grip,x
    lsr a
    lsr a
    lsr a
    sta t1
    lda t0
    and #BTN_RIGHT
    beq @nr
    lda car_vlatl,x
    clc
    adc t1
    sta car_vlatl,x
    lda car_vlath,x
    adc #0
    sta car_vlath,x
@nr:
    lda t0
    and #BTN_LEFT
    beq @nl
    lda car_vlatl,x
    sec
    sbc t1
    sta car_vlatl,x
    lda car_vlath,x
    sbc #0
    sta car_vlath,x
@nl:
    ; damping v -= v/8
    lda car_vlatl,x
    sta t2
    lda car_vlath,x
    sta t3
    ldy #3
@sh:
    lda t3
    cmp #$80
    ror t3
    ror t2
    dey
    bne @sh
    lda car_vlatl,x
    sec
    sbc t2
    sta car_vlatl,x
    lda car_vlath,x
    sbc t3
    sta car_vlath,x
    ; random disturbance at speed (track bumps + wheelspin)
    lda car_sh,x
    cmp #8
    bcc @nokick
    ldy difficulty
    lda drift_tab,y
    clc
    adc car_spin,x
    beq @nokick
    sta m_b
    jsr rand
    and #$1F
    sta m_a
    jsr mul8
    jsr rand
    bmi @minus
    lda car_vlatl,x
    clc
    adc m_res
    sta car_vlatl,x
    lda car_vlath,x
    adc m_res+1
    sta car_vlath,x
    jmp @nokick
@minus:
    lda car_vlatl,x
    sec
    sbc m_res
    sta car_vlatl,x
    lda car_vlath,x
    sbc m_res+1
    sta car_vlath,x
@nokick:
    lda car_latl,x
    clc
    adc car_vlatl,x
    sta car_latl,x
    lda car_lath,x
    adc car_vlath,x
    sta car_lath,x
    bmi @neg
    cmp #110
    bcc @ok
    lda #110
    sta car_lath,x
    rts
@neg:
    cmp #$92
    bcs @ok
    lda #$92
    sta car_lath,x
@ok:
    rts

; ---- start beam: reaction time + red light
check_beam_out:
    lda car_flags,x
    and #F_BEAMOUT
    jne @r
    CMPD D_BEAM
    jcc @r
    lda car_flags,x
    ora #F_BEAMOUT
    inc hud_skip               ; reaction-time maths is heavy: HUD waits a frame
    and #<~(F_PRESTAGE|F_STAGE)
    sta car_flags,x
    ldy #0
    jsr calc_cross
    lda ct
    sta car_bl,x
    lda ct+1
    sta car_bm,x
    lda ct+2
    sta car_bh,x
    lda car_phase,x
    bne @l
    lda #1                     ; rolled through the beam: treat as launched
    sta car_phase,x
    lda #0
    sta car_ltime,x
    jsr launch_grip
@l: lda race_phase
    cmp #2
    bcs @calc
    lda #$80                   ; left before the ambers
    sta car_rth,x
    lda #0
    sta car_rtl,x
    sta car_rtm,x
    jmp @red
@calc:
    lda ct
    sec
    sbc green_t
    sta car_rtl,x
    lda ct+1
    sbc green_t+1
    sta car_rtm,x
    lda ct+2
    sbc green_t+2
    sta car_rth,x
    bcs @r
    ; less than .001 early reads .000: a perfect light, not a red one
    cmp #$FF
    bne @red
    lda car_rtm,x
    cmp #$FF
    bne @red
    lda car_rtl,x
    cmp #<-99                  ; in 10 us ticks
    bcc @red
    lda #0
    sta car_rtl,x
    sta car_rtm,x
    sta car_rth,x
    beq @r
@red:
    lda car_dq,x
    bne @r
    lda #1
    sta car_dq,x
    jmp beep_red
@r: rts

; crossing tick of mark Y for car X -> ct (interpolated inside the frame)
calc_cross:
    lda mark_lo,y
    sec
    sbc pv
    sta mw
    lda mark_mid,y
    sbc pv+1
    sta mw+1
    lda car_d0,x
    sec
    sbc pv
    sta d_den
    lda car_d1,x
    sbc pv+1
    sta d_den+1
    ora d_den
    bne @nz
    lda #0
    sta d_num
    sta d_num+1
    beq @add
@nz:
    lda #13
    sta m_b
    jsr mul16x8                ; diff * 13
    lda #0
    sta d_num
    lda mr
    sta d_num+1
    lda mr+1
    sta d_num+2
    lda mr+2
    lsr a                      ; (x << 8) >> 1 = x * 128  => diff * 1664
    ror d_num+2
    ror d_num+1
    ror d_num
    jsr div24_16
@add:
    lda tick_prev
    clc
    adc d_num
    sta ct
    lda tick_prev+1
    adc d_num+1
    sta ct+1
    lda tick_prev+2
    adc #0
    sta ct+2
    rts

check_marks:
@loop:
    lda car_flags,x
    and #F_BEAMOUT
    jeq @r
    ldy car_marki,x
    cpy #4
    jcs @r
    iny
    lda car_d2,x
    cmp mark_hi,y
    bne @c
    lda car_d1,x
    cmp mark_mid,y
    bne @c
    lda car_d0,x
    cmp mark_lo,y
@c: bcc @r
    jsr calc_cross
    txa
    asl a
    asl a
    clc
    adc car_marki,x
    tay
    lda ct
    sec
    sbc car_bl,x
    sta car_tl,y
    lda ct+1
    sbc car_bm,x
    sta car_tm,y
    lda ct+2
    sbc car_bh,x
    sta car_th,y
    lda car_marki,x
    cmp #2
    bcc @nm
    sbc #2
    sta t5
    txa
    asl a
    ora t5
    tay
    lda car_sl,x
    sta t2
    lda car_sh,x
    asl t2
    rol a
    asl t2
    rol a
    sta car_mphh,y
    lda t2
    sta car_mphl,y
@nm:
    inc car_marki,x
    lda car_marki,x
    cmp #4
    jne @loop
    lda #2
    sta car_phase,x
    lda ct
    sta car_fl,x
    lda ct+1
    sta car_fm,x
    lda ct+2
    sta car_fh,x
@r: rts

; ---- lane rules: centerline = DQ, wall = crash
lane_check:
    lda car_flags,x
    and #F_CRASH
    bne @ok
    lda car_lath,x
    cpx #0
    beq @p
    eor #$FF
    clc
    adc #1
@p: sta t1
    ora #0
    bmi @neg
    cmp #25
    bcc @ok
    lda car_phase,x
    cmp #1
    bne @c2                    ; past the finish: no centerline DQ
    lda car_dq,x
    beq @cl
    sta car_xfoul,x            ; already fouled: note it, the first foul stands
    bne @c2
@cl:
    lda #2
    sta car_dq,x
    jsr beep_red
@c2:
    lda t1
    cmp #100
    bcc @ok
    jmp do_crash
@neg:
    cmp #$E8
    bcs @ok
    jmp do_crash
@ok:
    rts

do_crash:
    lda car_flags,x
    ora #F_CRASH
    and #<~F_THROTTLE
    sta car_flags,x
    lda car_phase,x            ; past the finish: the run stands, no DQ
    cmp #2
    bcs @kept
    lda car_dq,x               ; the first foul stands (a red light stays a red light)
    beq @dq3
    sta car_xfoul,x
    bne @kept
@dq3:
    lda #3
    sta car_dq,x
@kept:
    lda #40
    sta snd_timer
    rts

car_crashed:
    lda car_sh,x
    sta t3
    lda car_sl,x
    sta t2
    ldy #4
@s: lsr t3
    ror t2
    dey
    bne @s
    lda t2
    clc
    adc #24
    sta t2
    lda t3
    adc #0
    sta t3
    lda car_sl,x
    sec
    sbc t2
    sta car_sl,x
    lda car_sh,x
    sbc t3
    sta car_sh,x
    bcs @ok
    lda #0
    sta car_sl,x
    sta car_sh,x
@ok:
    lda #0
    sta car_sf,x
    lda car_d0,x
    clc
    adc car_sl,x
    sta car_d0,x
    lda car_d1,x
    adc car_sh,x
    sta car_d1,x
    lda car_d2,x
    adc #0
    sta car_d2,x
    lda car_sl,x
    ora car_sh,x
    bne @r
    lda car_phase,x
    beq @r
    lda #3
    sta car_phase,x
@r: rts

; ---- car to car contact
check_collision:
    lda car_phase
    jeq @no
    lda car_phase+1
    jeq @no
    lda car_lath+1
    sta t0
    ldy #0
    ora #0
    bpl @a
    dey
@a: sty t1
    lda car_lath
    sta t2
    ldy #0
    ora #0
    bpl @b
    dey
@b: sty t3
    lda t0
    sec
    sbc t2
    sta t0
    lda t1
    sbc t3
    sta t1
    lda t0
    clc
    adc #80
    sta t0
    lda t1
    adc #0
    sta t1
    bmi @lat
    bne @no
    lda t0
    cmp #32
    bcs @no
@lat:
    lda car_d0
    sec
    sbc car_d0+1
    sta t0
    lda car_d1
    sbc car_d1+1
    sta t1
    lda car_d2
    sbc car_d2+1
    sta t2
    bpl @pos
    lda #0
    sec
    sbc t0
    sta t0
    lda #0
    sbc t1
    sta t1
    lda #0
    sbc t2
    sta t2
@pos:
    lda t2
    bne @no
    lda t1
    cmp #$64                   ; 25 ft
    bcs @no
    ldx #0
    jsr do_crash
    ldx #1
    jsr do_crash
@no:
    rts

; ---------------------------------------------------------------------
;  computer driver (car 1 in one player mode)
; ---------------------------------------------------------------------
ai_setup:
    ldy difficulty
    jsr rand
    and ai_tmask,y
    clc
    adc #161                   ; cools ~11 deg backing up and staging
    sec
    sbc ai_thalf,y
    sta ai_target+1
    jsr rand
    and ai_rmask,y
    clc
    adc ai_rbase,y
    sta ai_launch+1
    cpy #2
    bne @r
    jsr rand                   ; hard: occasionally jumps the tree
    and #15
    bne @r
    dec ai_launch+1
@r: rts

ai_update:
    ldx #1
    lda #0
    sta t0
    lda car_phase+1
    beq @pre
    jmp @run
@pre:
    lda ai_state+1
    bne @s1
    inc ai_count+1
    lda ai_count+1
    cmp #40
    jcc @out
    lda #1
    sta ai_state+1
    jne @out
@s1:
    cmp #1
    bne @s2
    lda car_temp+1
    cmp ai_target+1
    bcs @burned
    lda #(BTN_A|BTN_B)
    sta t0
    jne @out
@burned:
    lda #2
    sta ai_state+1
    lda #0
    sta ai_count+1
    jeq @out
@s2:
    cmp #2
    bne @s3
    inc ai_count+1
    lda ai_count+1
    cmp #45
    bcc @out
    lda #3
    sta ai_state+1
    lda #0
    sta ai_count+1             ; state 3 uses it as "backed up" flag
    beq @out
@s3:
    cmp #3
    bne @s4
    lda ai_count+1             ; first back up behind the line after the burnout
    bne @fwd
    CMPD D_NEAR
    bcc @behind
    lda #BTN_DOWN
    sta t0
    bne @out
@behind:
    inc ai_count+1
@fwd:
    lda car_flags+1
    and #F_STAGE
    bne @staged
    ; courtesy: no double bulbing. Wait at pre-stage for the other driver
    lda car_flags+1
    and #F_PRESTAGE
    beq @up
    lda car_dq
    bne @up
    lda car_flags
    and #F_PRESTAGE
    beq @out
@up:
    lda #BTN_UP
    sta t0
    bne @out
@staged:
    lda #4
    sta ai_state+1
    lda #0
    sta ai_count+1
    beq @out
@s4:
    lda race_phase
    cmp #2
    bcc @out
    inc ai_count+1
    lda ai_count+1
    cmp ai_launch+1
    bcc @out
    lda #BTN_A
    sta t0
@out:
    lda t0
    sta car_in+1
    rts
@run:
    cmp #1
    bne @fin
    lda #BTN_A
    sta t0
@steer:
    ldy difficulty
    lda car_lath+1
    bmi @neg
    cmp ai_dz,y
    bcc @out
    lda t0
    ora #BTN_LEFT
    sta t0
    bne @out
@neg:
    eor #$FF
    clc
    adc #1
    cmp ai_dz,y
    bcc @out
    lda t0
    ora #BTN_RIGHT
    sta t0
    bne @out
@fin:
    lda #BTN_SEL
    sta t0
    lda car_sh+1
    cmp #20
    bcs @steer
    lda #(BTN_SEL|BTN_B)
    sta t0
    bne @steer

; ---------------------------------------------------------------------
;  HUD
; ---------------------------------------------------------------------
P1_ROW = 48                    ; player 1 HUD: second nametable, rows 16-17
draw_hud_static:
    ; those rows use palette 1 (the sky below them keeps palette 3)
    lda #$27
    sta PPUADDR
    lda #$E0
    sta PPUADDR
    lda #$F5
    ldx #8
@at:
    sta PPUDATA
    dex
    bne @at
    ; player 1
    PRINT 1, P1_ROW, str_p1
    PRINT 19, P1_ROW, str_mph
    PRINT 23, P1_ROW, str_et
    PRINT 1, P1_ROW+1, str_tires
    PRINT 23, P1_ROW+1, str_rt
    PRINT 1, 16, str_p2
    lda num_players
    cmp #2
    beq @two
    PRINT 1, 16, str_cpu
@two:
    PRINT 19, 16, str_mph
    PRINT 23, 16, str_et
    PRINT 1, 17, str_tires
    PRINT 23, 17, str_rt
    ; names
    NTADDR 5, P1_ROW
    jsr set_addr
    ldx #0
@n1:
    lda drv_name1,x
    sta PPUDATA
    inx
    cpx #NAME_LEN
    bne @n1
    NTADDR 5, 16
    jsr set_addr
    ldx #0
@n2:
    lda drv_name2,x
    sta PPUDATA
    inx
    cpx #NAME_LEN
    bne @n2
    NTADDR 7, P1_ROW+1
    jsr set_addr
    lda #T_BLOCK
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    NTADDR 7, 17
    jsr set_addr
    lda #T_BLOCK
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    sta PPUDATA
    rts

; HUD row address for car X: t1:t0 = $2600 or $2200 + A (column/offset)
hud_addr:
    sta t0
    lda #$26
    cpx #0
    beq @a
    lda #$22
@a: sta t1
    rts

hud_update:
    ; tire temperature colours
    ldx #0
    jsr temp_color
    sta pal_buf+6
    ldx #1
    jsr temp_color
    sta pal_buf+10
    ; numbers on even frames only, one car at a time (15 updates/s each)
    lda frame_cnt
    lsr a
    jcs @msgs
    and #1
    tax
    stx cur
    ; mph = speed / 25
    lda car_sl,x
    sta d_num
    lda car_sh,x
    sta d_num+1
    lda #0
    sta d_num+2
    sta d_den+1
    lda #25
    sta d_den
    jsr div24_16
    lda d_num
    sta dw
    lda d_num+1
    sta dw+1
    jsr bin16_dec
    ldx #0
    ldy #2
@m: lda dec_buf,y
    bne @dig
    cpy #4
    beq @dig
    cpx #0
    bne @dig
    lda #T_SPACE
    jmp @put
@dig:
    ldx #1
    ora #T_DIGIT
@put:
    sta txt-2,y
    iny
    cpy #5
    bne @m
    ldx cur
    lda #15
    jsr hud_addr
    lda #3
    jsr vq_txt
    ; reaction time (once; that frame skips the ET update to save time)
    ldx cur
    lda car_rtshown,x
    bne @et
    lda car_flags,x
    and #F_BEAMOUT
    beq @et
    lda #1
    sta car_rtshown,x
    jsr fmt_rt
    ldx cur
    lda #(32+26)
    jsr hud_addr
    lda #5
    jsr vq_txt
    jmp @msgs
@et:
    ; elapsed time
    ldx cur
    lda car_flags,x
    and #F_BEAMOUT
    bne @run
    lda #0
    sta dw
    sta dw+1
    beq @fmt
@run:
    lda car_marki,x
    cmp #4
    bcc @live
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
    jmp @conv
@live:
    lda tick
    sec
    sbc car_bl,x
    sta d_num
    lda tick+1
    sbc car_bm,x
    sta d_num+1
    lda tick+2
    sbc car_bh,x
    sta d_num+2
@conv:
    jsr ticks_to_ms
@fmt:
    jsr fmt_time
    ldx cur
    lda #26
    jsr hud_addr
    lda #5
    jsr vq_txt
@msgs:
    ; status messages (both cars, on change)
    ldx #0
@ml:
    stx cur
    jsr pick_msg
    ldx cur
    cmp car_msg,x
    beq @same
    sta car_msg,x
    asl a
    tay
    lda msg_tab,y
    sta ptr
    lda msg_tab+1,y
    sta ptr+1
    lda #(32+12)
    jsr hud_addr
    jsr vq_str
@same:
    ldx cur
    inx
    cpx #2
    bne @ml
    rts

; A = palette colour for tire temperature of car X
temp_color:
    lda car_temp,x
    cmp #110
    bcc @blue
    cmp #138
    bcc @cyan
    cmp #163
    bcc @green
    cmp #191
    bcc @yellow
    lda #$16
    rts
@blue:
    lda #$12
    rts
@cyan:
    lda #$2C
    rts
@green:
    lda #$2A
    rts
@yellow:
    lda #$28
    rts

; reaction time of car X -> txt (5 chars)
fmt_rt:
    lda car_rth,x
    cmp #$80
    bne @n
    lda #5
    ldx #1
    jsr fmt_dashes
    lda #T_DASH
    sta txt
    rts
@n: lda car_rth,x
    bmi @negative
    sta d_num+2
    lda car_rtm,x
    sta d_num+1
    lda car_rtl,x
    sta d_num
    jsr ticks_to_ms
    jmp fmt_time
@negative:
    lda #0
    sec
    sbc car_rtl,x
    sta d_num
    lda #0
    sbc car_rtm,x
    sta d_num+1
    lda #0
    sbc car_rth,x
    sta d_num+2
    jsr ticks_to_ms
    jsr fmt_time
    lda #T_DASH
    sta txt
    rts

; status message id for car X
pick_msg:
    lda car_dq,x
    beq @nodq
    cmp #DQ_TIMEOUT
    beq @to
    clc
    adc #7
    rts
@to:
    lda #14
    rts
@nodq:
    lda car_phase,x
    beq @pre
    cmp #1
    bne @p2
    lda car_ltime,x
    cmp #60
    bcs @blank
    lda #7
    rts
@blank:
    lda #0
    rts
@p2:
    cmp #2
    bne @p3
    lda car_chute,x
    bne @fin
    lda #11
    rts
@fin:
    lda #12
    rts
@p3:
    lda car_marki,x
    cmp #4
    beq @fin
    lda #0
    rts
@pre:
    lda car_flags,x
    and #F_BURN
    beq @a
    lda #2
    rts
@a: lda car_flags,x
    and #F_STAGE
    beq @b
    lda car_deep,x
    bne @dp
    lda #5
    rts
@dp:
    lda #15
    rts
@b: lda car_flags,x
    and #F_PRESTAGE
    beq @c
    lda stage_timer+1          ; other car staged and the clock is running
    ora stage_timer
    beq @ps
    lda frame_cnt
    and #16
    beq @ps
    lda #13
    rts
@ps:
    lda #4
    rts
@c: CMPD D_BEAM
    bcc @d
    lda #6
    rts
@d: lda car_flags,x
    and #F_BURNED
    beq @e
    lda #3
    rts
@e: lda #1
    rts

; ---------------------------------------------------------------------
;  sprites
; ---------------------------------------------------------------------
build_oam:
    lda #0
    sta oam_idx
    sta view
@v:
    ldx view
    lda view_hz,x
    sta hz
    lda view_ctop,x
    sta clip_top
    lda view_cbot,x
    sta clip_bot
    jsr draw_tree
    ; the NES shows 8 sprites per line: when the cars sit side by side, swap which
    ; one gets priority every frame so both flicker a little instead of losing parts
    lda frame_cnt
    and #1
    beq @mine
    jsr draw_opp
    jsr @own
    jmp @nv
@mine:
    jsr @own
    jsr draw_opp
@nv:
    jsr draw_blocks            ; after the cars: lower sprite priority
    inc view
    lda view
    cmp #2
    bne @v
    ldx oam_idx
    beq @full
    lda #$FF
@h: sta OAM,x
    inx
    inx
    inx
    inx
    bne @h
@full:
    rts
@own:
    ldx view
    jsr calc_my_pos
    ldx view
    lda #0
    jmp draw_car

; orange timing blocks on the center line at the start, 60, 330, 660 and 1000 ft
draw_blocks:
    lda #0
    sta spr_x+1
    sta spr_y+1
    lda #3                     ; sprite palette 7: white / orange / red
    sta spr_attr
    ldy #4
@l: sty t7
    ldx view
    lda blk_marks,y
    tay
    jsr mark_r                 ; A = screen row below the horizon
    cmp #64
    bcs @nx                    ; passed, or beyond the horizon
    cmp #2
    bcc @nx
    sta t4
    ldy #(55*2+1)              ; tile by distance: tiny / small / big
    cmp #16
    bcc @t
    ldy #(56*2+1)
    cmp #40
    bcc @t
    ldy #(57*2+1)
@t: sty spr_tile
    lda t4                     ; center line sits 40 units from the lane
    lsr a                      ; center: x offset = r * 40/64 = r/2 + r/8
    sta t0
    lsr a
    lsr a
    clc
    adc t0
    sta t0
    lda view
    bne @rt
    lda #(128-4)
    clc
    adc t0
    jmp @x
@rt:lda #(128-4)
    sec
    sbc t0
@x: sta spr_x
    lda hz
    clc
    adc t4
    sec
    sbc #15
    sta spr_y
    jsr put_spr
@nx:
    ldy t7
    dey
    bpl @l
    rts

; place one 8x16 sprite (spr_x/spr_y 16 bit, top-left), with clipping
put_spr:
    lda spr_y+1
    bne @skip
    lda spr_y
    cmp clip_top
    bcc @skip
    cmp clip_bot
    beq @ok
    bcs @skip
@ok:
    lda spr_x+1
    bne @skip
    lda oam_idx
    cmp #$FC
    beq @skip                  ; keep the last slot free (marks OAM full)
    tax
    lda spr_y
    sec
    sbc #1
    sta OAM,x
    lda spr_tile
    sta OAM+1,x
    lda spr_attr
    sta OAM+2,x
    lda spr_x
    sta OAM+3,x
    txa
    clc
    adc #4
    sta oam_idx
@skip:
    rts

; draw metasprite at ptr: entries dx,dy,pair,flags ; $80 ends
draw_meta:
    ldy #0
@l: lda (ptr),y
    cmp #$80
    beq @r
    clc
    adc base_x
    sta spr_x
    lda (ptr),y
    bmi @nx
    lda base_x+1
    adc #0
    jmp @sx
@nx:
    lda base_x+1
    adc #$FF
@sx:
    sta spr_x+1
    iny
    lda (ptr),y
    clc
    adc base_y
    sta spr_y
    lda (ptr),y
    bmi @ny
    lda base_y+1
    adc #0
    jmp @sy
@ny:
    lda base_y+1
    adc #$FF
@sy:
    sta spr_y+1
    iny
    lda (ptr),y
    asl a
    ora #1
    sta spr_tile
    iny
    lda (ptr),y
    ora base_attr
    sta spr_attr
    iny
    sty t7
    jsr put_spr
    ldy t7
    jmp @l
@r: rts

; own car position in view X
calc_my_pos:
    lda car_lath,x
    sta t0
    cmp #$80
    ror a
    cmp #$80
    ror a
    cmp #$80
    ror a
    cmp #$80
    ror a
    sta t1
    lda t0
    sec
    sbc t1
    ldy #0
    ora #0
    bpl @p
    dey
@p: sty base_x+1
    clc
    adc #128
    sta base_x
    lda base_x+1
    adc #0
    sta base_x+1
    lda hz
    clc
    adc #60
    sta base_y
    lda #0
    sta base_y+1
    rts

; draw car X at base_x/base_y, size A (0 big .. 3 tiny)
draw_car:
    sta t6
    stx t5
    lda car_flags,x
    and #F_CRASH
    beq @ns
    lda frame_cnt
    and #2
    beq @lft
    lda base_x
    clc
    adc #2
    sta base_x
    lda base_x+1
    adc #0
    sta base_x+1
    jmp @ns
@lft:
    lda base_x
    sec
    sbc #2
    sta base_x
    lda base_x+1
    sbc #0
    sta base_x+1
@ns:
    lda t6
    bne @body
    lda t5                     ; chute / flames / smoke only on the car this view follows
    cmp view                   ; (keeps side-by-side cars under 8 sprites a line)
    bne @body
    ldx t5
    lda car_chute,x
    beq @nochute
    lda #3
    sta base_attr
    lda #<meta_chute
    sta ptr
    lda #>meta_chute
    sta ptr+1
    jsr draw_meta
@nochute:
    ldx t5
    lda car_flags,x
    and #(F_THROTTLE|F_CRASH)
    beq @body
    lda frame_cnt
    lsr a
    clc
    adc t5
    and #3
    tay
    lda flame_seq,y
    asl a
    tay
    lda meta_flames,y
    sta ptr
    lda meta_flames+1,y
    sta ptr+1
    lda #3
    sta base_attr
    jsr draw_meta
@body:
    lda t5
    sta base_attr
    lda t6
    asl a
    tay
    lda meta_cars,y
    sta ptr
    lda meta_cars+1,y
    sta ptr+1
    jsr draw_meta
    lda t6
    bne @r
    lda t5
    cmp view
    bne @r
    ldx t5
    lda car_flags,x
    and #(F_BURN|F_CRASH|F_SPIN)
    beq @r
    lda frame_cnt
    lsr a
    lsr a
    and #3
    tay
    lda smoke_seq,y
    asl a
    tay
    lda meta_smokes,y
    sta ptr
    lda meta_smokes+1,y
    sta ptr+1
    lda #3
    sta base_attr
    jsr draw_meta
@r: rts

; opponent car as seen from the current view
draw_opp:
    lda view
    eor #1
    tax
    stx t5
    ldy view
    lda car_d0,x
    sec
    sbc car_d0,y
    sta t0
    lda car_d1,x
    sbc car_d1,y
    sta t1
    lda car_d2,x
    sbc car_d2,y
    sta t2
    ; feet = diff >> 10
    lda t2
    cmp #$80
    ror a
    ror t1
    cmp #$80
    ror a
    ror t1
    sta t2
    lda t1
    clc
    adc #16
    sta t3
    lda t2
    adc #0
    bne @skip
    ldy t3
    lda opp_depth,y
    cmp #255
    beq @skip
    sta t4
    ldy #0
    cmp #52
    bcs @sz
    iny
    cmp #36
    bcs @sz
    iny
    cmp #20
    bcs @sz
    iny
    cmp #6
    bcs @sz
@skip:
    rts
@sz:
    sty t6
    ; lateral offset relative to this camera
    ldx t5
    lda car_lath,x
    sta t0
    ldy #0
    ora #0
    bpl @e
    dey
@e: sty t1
    cpx #1
    beq @plus
    lda t0
    sec
    sbc #80
    sta t0
    lda t1
    sbc #0
    sta t1
    jmp @abs
@plus:
    lda t0
    clc
    adc #80
    sta t0
    lda t1
    adc #0
    sta t1
@abs:
    lda t1
    sta t3
    bpl @pos
    lda #0
    sec
    sbc t0
    sta t0
@pos:
    lda t0
    sta m_a
    lda t4
    sta m_b
    jsr mul8
    lda m_res+1
    sta t1
    lda #0
    sta t2
    lda m_res
    asl a
    rol t1
    rol t2
    asl a
    rol t1
    rol t2
    lda t3
    bmi @left
    lda #128
    clc
    adc t1
    sta base_x
    lda #0
    adc t2
    sta base_x+1
    jmp @y
@left:
    lda #128
    sec
    sbc t1
    sta base_x
    lda #0
    sbc t2
    sta base_x+1
@y:
    lda hz
    clc
    adc t4
    sta base_y
    lda #0
    adc #0
    sta base_y+1
    ldx t5
    lda t6
    jmp draw_car

; christmas tree (pro tree) between the lanes: left column = left lane, middle =
; housing and pole, right column = right lane (mirrored)
TREE_X = 116
draw_tree:
    lda race_phase
    cmp #3
    bcc @vis
    jne @r
    lda race_timer+1
    jne @r
    lda race_timer
    cmp #150
    jcs @r
@vis:
    ; lit bulb colour: amber, then green once the tree has gone green
    ldy #$28
    lda race_phase
    cmp #3
    bcc @pc
    ldy #$2A
@pc:
    sty pal_buf+26
    lda #0
    sta spr_x+1
    sta spr_y+1
    ; middle column: housing, pole, foot
    lda #TREE_X+8
    sta spr_x
    lda #2
    sta spr_attr
    sta t6
    lda #(28*2+1)
    ldx #(31*2+1)
    ldy #(35*2+1)
    jsr tree_col
    lda #0
    sta t5
@lane:
    ldx t5
    lda #TREE_X
    ldy #2
    cpx #0
    beq @l0
    lda #TREE_X+16
    ldy #($40|2)
@l0:
    sta spr_x
    sty spr_attr
    sty t6
    ; box: pre-stage / stage bulbs (deep staged: the pre-stage bulb is out)
    lda car_flags,x
    and #(F_PRESTAGE|F_STAGE)
    ldy car_deep,x
    beq @nd
    and #F_STAGE
@nd:
    clc
    adc #24
    asl a
    ora #1
    pha
    ; ambers: lit while the tree counts down
    lda #(29*2+1)
    ldy race_phase
    cpy #2
    bne @am
    lda #(30*2+1)
@am:
    pha
    ; bottom: red (foul) or green
    lda car_dq,x
    cmp #1
    beq @red
    cmp #DQ_TIMEOUT
    beq @red
    ldy #(32*2+1)
    lda race_phase
    cmp #3
    bcc @bt
    ldy #(33*2+1)
    bne @bt
@red:
    lda #(34*2+1)              ; red lens in front of the dark bulbs, palette 3
    sta spr_tile               ; (the tree's own palette has no red)
    lda t6
    and #$40
    ora #3
    sta spr_attr
    lda hz
    clc
    adc #2
    sta spr_y
    jsr put_spr
    lda t6
    sta spr_attr
    ldy #(32*2+1)
@bt:
    pla
    tax
    pla
    jsr tree_col
    inc t5
    lda t5
    cmp #2
    jne @lane
@r: rts

; one 8-wide tree column at spr_x: tiles A (box), X (middle), Y (bottom);
; box and middle use spr_attr, the bottom sprite uses attribute t6
tree_col:
    stx t4
    sty t7
    pha
    lda hz
    sec
    sbc #30
    sta spr_y
    pla
    sta spr_tile
    jsr put_spr
    lda spr_y
    clc
    adc #16
    sta spr_y
    lda t4
    sta spr_tile
    jsr put_spr
    lda spr_y
    clc
    adc #16
    sta spr_y
    lda t7
    sta spr_tile
    lda spr_attr
    pha
    lda t6
    sta spr_attr
    jsr put_spr
    pla
    sta spr_attr
    rts

; =====================================================================
;  TOP FUEL 1000 - an original NES drag racing game
;  Mapper: MMC3 (iNES 4), 32 KB PRG, 256 KB CHR, battery-backed PRG RAM
; =====================================================================

; ---- text: strings are stored as tile numbers (ASCII - $20)
.repeat 64, I
    .charmap $20+I, I
.endrep

PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014

BTN_A     = $80
BTN_B     = $40
BTN_SEL   = $20
BTN_START = $10
BTN_UP    = $08
BTN_DOWN  = $04
BTN_LEFT  = $02
BTN_RIGHT = $01

CTRL_BASE = %10100000          ; NMI on, 8x16 sprites, BG at $0000
MASK_ON   = %00011110          ; BG + sprites, left 8 px shown
MASK_CLIP = %00011100          ; same, BG hidden in the left 8 px
IRQ_DELAY = 1

OAM       = $0200

ST_TITLE  = 0
ST_NAME   = 1
ST_RACE   = 2
ST_SLIP   = 3
ST_STAND  = 4                  ; national event: qualifying order
ST_FLAG   = 5                  ; national event: flag + anthem
ST_LADDER = 6                  ; national event: elimination ladder
ST_SHOP   = 7                  ; season: sponsor upgrades
ST_EVENT  = 8                  ; season: event intro
ST_SEASON = 9                  ; season: points standings
ST_SFINAL = 10                 ; season: champion / season over
ST_SCONT  = 11                 ; season: continue or start a new one
ST_CASE   = 12                 ; trophy case and career stats

NE_FIELD  = 21                 ; drivers at a national event
NE_RIVAL  = 19                 ; the one of K. SATENSTEIN and S. SMITH not picked
NE_ME     = 20                 ; the player's driver number
ROW_SAT   = 19                 ; rows of the name tables: K. SATENSTEIN
ROW_SMITH = 20                 ; and S. SMITH
BK_FLAG   = 80                 ; waving flag frames: 80 + 4k (R0), 82 + 4k (R1)

NAME_LEN  = 10
TXT_END   = $FF
T_SPACE   = 0
T_DIGIT   = $10                ; tile of '0'
T_DOT     = $0E
T_DASH    = $0D
T_BLOCK   = 64                 ; tire temperature block (colour 2)

; CHR 1 KB bank numbers
; CHR banks (1 KB numbers). Background uses two 2 KB banks (R0 = tiles 0-127,
; R1 = tiles 128-255), sprites four 1 KB banks (R2-R5).
BK_FONT   = 0                  ; font / menus
BK_RFONT  = 78                 ; race HUD (black background) / daytime sky
BK_TRK    = 2                  ; static track tiles, + 2*mode
BK_ANIM   = 128                ; wall / crowd tiles, + 2*(8*phase + mode)
BK_SPR    = 74
TM_NORMAL = 0                  ; track tile modes
TM_START  = 1                  ; white starting line
TM_FINISH = 2                  ; checkered finish line
TM_SAND   = 3                  ; sand trap gravel
TM_EMPTY  = 4                  ; plain track with no grandstands (past the finish)

; ---------------------------------------------------------------------
.segment "HEADER"
    .byte $4E, $45, $53, $1A        ; "NES" (raw, not charmapped)
    .byte 2                    ; 2 x 16 KB PRG
    .byte 32                   ; 32 x 8 KB CHR (256 KB)
    .byte $43                  ; mapper 4 low nibble, battery, vertical
    .byte $00
    .res 8, 0

; ---------------------------------------------------------------------
.segment "ZEROPAGE"
nmi_flag:   .res 1
upd_ready:  .res 1
screen_mode:.res 1             ; 0 = plain screen, 1 = race (split + IRQs)
mask_val:   .res 1
frame_cnt:  .res 1
pad:        .res 2
pad_old:    .res 2
pad_new:    .res 2
t0:         .res 1
t1:         .res 1
t2:         .res 1
t3:         .res 1
t4:         .res 1
t5:         .res 1
t6:         .res 1
t7:         .res 1
ptr:        .res 2
ptr2:       .res 2
rng:        .res 2
irq_idx:    .res 1
game_state: .res 1
; math
m_a:        .res 1
m_b:        .res 1
m_res:      .res 2
m_cnt:      .res 1
d_tmp:      .res 1
mw:         .res 2
mr:         .res 3
d_num:      .res 3
d_den:      .res 2
d_rem:      .res 2
dw:         .res 2
; sprites
spr_x:      .res 2
spr_y:      .res 2
spr_tile:   .res 1
spr_attr:   .res 1
base_x:     .res 2
base_y:     .res 2
base_attr:  .res 1
oam_idx:    .res 1
clip_top:   .res 1
clip_bot:   .res 1
; race temporaries
cur:        .res 1             ; current car index
pv:         .res 3             ; previous distance
ct:         .res 3             ; crossing tick
view:       .res 1
hz:         .res 1
nmi_on:     .res 1
plain_r0:   .res 1             ; BG banks for plain (non-race) screens
plain_r1:   .res 1

; ---------------------------------------------------------------------
.segment "BSS"
vram_buf:   .res 160
vq_pos:     .res 1
pal_buf:    .res 32
dec_buf:    .res 5
txt:        .res 16
; IRQ event table
NUM_EV = 35
ev_scroll:  .res NUM_EV
ev_r0:      .res NUM_EV        ; CHR bank for tiles 0-127 from this event on
ev_r1:      .res NUM_EV        ; CHR bank for tiles 128-255
ev_lat:     .res NUM_EV
ev_lo:      .res NUM_EV

; game settings
num_players:.res 1
difficulty: .res 1
; (same order as the save file)
rec_et:     .res 2
rec_et_name:.res NAME_LEN
rec_mph:    .res 2
rec_mph_name:.res NAME_LEN
name1:      .res NAME_LEN
name2:      .res NAME_LEN
title_dirty:.res 1
case_page:  .res 1             ; trophy case: 0 trophies, 1 career stats
case_i:     .res 1
case_row:   .res 1
case_n:     .res 4
rec_row:    .res 1             ; row of the ET record line (MPH below)

; title / name entry
menu_sel:   .res 1
clear_arm:  .res 1
edit_name:  .res NAME_LEN
edit_pos:   .res 1
edit_target:.res 1
rec_et_car: .res 1
rec_mph_car:.res 1
new_et:     .res 2
new_mph:    .res 2

; ---- per car state (index 0 = left lane / P1, 1 = right lane / P2-CPU)
car_d0:     .res 2             ; distance, 1/1024 ft, biased +64 ft
car_d1:     .res 2
car_d2:     .res 2
car_sf:     .res 2             ; speed 16.8 (frac)
car_sl:     .res 2
car_sh:     .res 2
car_latl:   .res 2             ; lateral pos 8.8 (units), + = screen right
car_lath:   .res 2
car_vlatl:  .res 2
car_vlath:  .res 2
car_temp:   .res 2
car_tgrip:  .res 2
car_grip:   .res 2
car_phase:  .res 2             ; 0 pre-race, 1 running, 2 past finish, 3 stopped
car_dq:     .res 2             ; 0 ok, 1 red light, 2 centerline, 3 crash
car_xfoul:  .res 2             ; a centerline/crash foul after a red light
car_ldly:   .res 2             ; rollout delay frames left after the launch
car_deep:   .res 2             ; 1 = deep staged (pre-stage bulb out)
crash_part: .res 1             ; season: part lost in this run's crash ($FF none)
car_chute:  .res 2
car_flags:  .res 2
car_in:     .res 2
car_rev:    .res 2
car_marki:  .res 2             ; next timing mark (0 = start beam)
car_ltime:  .res 2             ; frames since launch
car_msg:    .res 2             ; last status message shown
car_rtl:    .res 2             ; reaction time ticks (signed 24)
car_rtm:    .res 2
car_rth:    .res 2
car_bl:     .res 2             ; start-beam tick
car_bm:     .res 2
car_bh:     .res 2
car_tl:     .res 8             ; mark times (car*4 + mark-1), ticks from start
car_tm:     .res 8
car_th:     .res 8
car_mphl:   .res 4             ; car*2 + (0=660, 1=1000), hundredths of mph
car_mphh:   .res 4
car_spin:   .res 2
car_rtshown:.res 2
car_fl:     .res 2             ; finish line crossing tick
car_fm:     .res 2
car_fh:     .res 2
; AI
ai_state:   .res 2
ai_count:   .res 2
ai_target:  .res 2
ai_launch:  .res 2

F_PRESTAGE = $01
F_STAGE    = $02
F_BURN     = $04
F_THROTTLE = $08
F_SPIN     = $10
F_BEAMOUT  = $20
F_CRASH    = $40
F_BURNED   = $80

; race globals
race_phase: .res 1             ; 0 prep,1 countdown,2 ambers,3 green,4 ending
tree_timer: .res 1
tick:       .res 3             ; 10 us ticks
tick_prev:  .res 3
green_t:    .res 3
race_timer: .res 2
end_timer:  .res 1
winner:     .res 1
paused:     .res 1
hud_skip:   .res 1
snd_timer:  .res 1
; ---- season (sea_ev .. ne_pick is saved to battery RAM as one block)
sea_ev:     .res 1             ; next event 0..4 (5 = season over)
pts_lo:     .res NE_FIELD      ; season points per driver
pts_hi:     .res NE_FIELD
up_lvl:     .res 3             ; upgrades owned: tires, engine, chassis (0..3)
up_avail:   .res 1             ; upgrades waiting to be fitted
ne_pick:    .res 1             ; driver picked: 0 K. SATENSTEIN, 1 S. SMITH
SEA_BYTES = ne_pick + 1 - sea_ev
rw:         .res NE_FIELD      ; round wins at this event
ss_lo:      .res NE_FIELD      ; this qualifying session's ET per driver
ss_hi:      .res NE_FIELD
sea_pts0:   .res 2             ; player's points before this event
sea_order:  .res NE_FIELD      ; points standings
sea_sel:    .res 1             ; shop cursor
sea_bonus:  .res 1             ; upgrades the sponsor just gave
sea_direct: .res 1             ; shop drawing: 1 = PPU off, 0 = VRAM queue
car_pen_lo: .res 2             ; acceleration penalty below / above ~200 mph
car_pen_hi: .res 2
eng_rpm:    .res 2             ; engine sound: rpm of each car (0 off .. 255)
eng_lope:   .res 1             ; countdown to the next misfire bang
eng_hi:     .res 1             ; last pulse 2 period high byte written
last_phase: .res 1
stage_timer:.res 2

; names shown on the race HUD and the time slip (NAME_LEN each)
drv_name1:  .res NAME_LEN
drv_name2:  .res NAME_LEN
trophy_x:   .res 1             ; 0 = no trophy on the time slip

; national event
game_mode:  .res 1             ; 0 single race, 1 national event, 2 season
ne_stage:   .res 1             ; 0 qualifying, 1 eliminations
ne_sess:    .res 1             ; qualifying sessions run (0..4)
ne_opp:     .res 1             ; current opponent's driver number
ne_cnt:     .res 1             ; drivers left in the ladder (16, 8, 4, 2, 1)
ne_round:   .res 1
ne_over:    .res 1             ; 0 going, 1 out, 2 champion
ne_best_lo: .res NE_FIELD      ; best qualifying ET in ms ($FFFF = none)
ne_best_hi: .res NE_FIELD
ne_order:   .res NE_FIELD      ; driver numbers sorted by best ET
ne_ladder:  .res 16            ; driver numbers in ladder order
flag_k:     .res 1
flag_t:     .res 1
st_timer:   .res 1

; music
mus_on:     .res 1
mus_loop:   .res 1
mus_lo:     .res 3
mus_hi:     .res 3
mus_slo:    .res 3
mus_shi:    .res 3
mus_tm:     .res 3
mus_note:   .res 3
mus_tr:     .res 3
mus_vol:    .res 3
mus_dv:     .res 2

; ---------------------------------------------------------------------
.segment "SRAM"
sv_magic:   .res 4
sv_et:      .res 2
sv_et_name: .res NAME_LEN
sv_mph:     .res 2
sv_mph_name:.res NAME_LEN
sv_name1:   .res NAME_LEN
sv_name2:   .res NAME_LEN
sv_sum:     .res 1
SV_SIZE = sv_sum - sv_magic
sv_old_magic: .res 4           ; season saved by a version with 20 drivers (sea_boot
sv_old:     .res 45            ; converts it); kept so that the stats stay where they are
sv_old_sum: .res 1
; career stats and trophies of Driver 1 (case.s); st_runs .. st_champ are summed
st_magic:   .res 4
st_runs:    .res 2             ; every run to the time slip
st_wins:    .res 2
st_loss:    .res 2
st_fin:     .res 2             ; runs with a 1000 ft time (ET and MPH averages)
st_etsum:   .res 4             ; ms
st_mphsum:  .res 4             ; hundredths of mph
st_rtn:     .res 2             ; runs with a reaction time (no red light)
st_rtsum:   .res 4             ; ms
st_perf:    .res 2             ; reaction times under .010
st_red:     .res 2
st_cross:   .res 2
st_crash:   .res 2
st_hole:    .res 2             ; holeshot wins: won with the slower ET
st_streak:  .res 2
st_bstreak: .res 2
st_bet:     .res 2             ; best ET, ms ($FFFF none)
st_tmph:    .res 2             ; top speed (0 none)
st_brt:     .res 2             ; best reaction time, ms ($FFFF none)
st_evw:     .res 5             ; season event wins, by event
st_new:     .res 1             ; national event wins (National Event mode)
st_champ:   .res 1             ; season championships
st_sum:     .res 1
sv_sea_magic: .res 4           ; season in progress
sv_sea:     .res SEA_BYTES
sv_sea_sum: .res 1
sv_pick:    .res 1             ; driver picked on the title screen

; ---------------------------------------------------------------------
.segment "CODE"
.macpack longbranch
.include "math.s"
.include "ppu.s"
.include "race.s"
.include "screens.s"
.include "sound.s"
.include "natl.s"
.include "season.s"
.include "case.s"

.segment "RODATA"
.include "data.s"
.include "gen/tables.inc"
.include "music.s"
race_nt: .incbin "src/gen/race_nt.bin"

; ---------------------------------------------------------------------
.segment "FIXED"

reset:
    sei
    cld
    ldx #$40
    stx $4017                  ; no APU frame IRQ
    ldx #$FF
    txs
    inx
    stx PPUCTRL
    stx PPUMASK
    stx $4010
    stx $E000                  ; MMC3 IRQ off
    bit PPUSTATUS
@vb1:
    bit PPUSTATUS
    bpl @vb1
    ; clear RAM
    lda #0
    tax
@clr:
    sta $0000,x
    sta $0100,x
    sta $0300,x
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $0700,x
    inx
    bne @clr
    lda #$FF
@clro:
    sta OAM,x
    inx
    bne @clro
@vb2:
    bit PPUSTATUS
    bpl @vb2

    ; ---- MMC3 setup
    lda #$06                   ; R6 -> $8000
    sta $8000
    lda #0
    sta $8001
    lda #$07                   ; R7 -> $A000
    sta $8000
    lda #1
    sta $8001
    lda #0
    sta $A000                  ; vertical mirroring
    lda #$80
    sta $A001                  ; PRG RAM enable
    jsr set_banks_static

    lda #$A5
    sta rng
    lda #$3C
    sta rng+1

    jsr apu_init
    jsr load_save
    jsr st_check
    jsr sea_boot
    lda #1
    sta num_players
    sta difficulty
    cli
    jsr title_init

main_loop:
    jsr wait_frame
    jsr music_update
    jsr read_pads
    jsr rand                   ; keep the RNG moving
    lda game_state
    cmp #ST_RACE
    bne @n1
    jsr race_frame
    jmp main_loop
@n1:
    cmp #ST_TITLE
    bne @n2
    jsr title_frame
    jmp main_loop
@n2:
    cmp #ST_NAME
    bne @n3
    jsr name_frame
    jmp main_loop
@n3:
    cmp #ST_STAND
    bne @n4
    jsr stand_frame
    jmp main_loop
@n4:
    cmp #ST_FLAG
    bne @n5
    jsr flag_frame
    jmp main_loop
@n5:
    cmp #ST_LADDER
    bne @n7
    jsr ladder_frame
    jmp main_loop
@n7:
    cmp #ST_SHOP
    bcc @n6                    ; ST_SLIP
    jsr sea_dispatch           ; season screens
    jmp main_loop

@n6:
    jsr slip_frame
    jmp main_loop

; ---------------------------------------------------------------------
; set CHR banks for plain screens (font as background, sprites)
set_banks_static:
    lda #BK_FONT
    sta plain_r0
    lda #BK_ANIM
    sta plain_r1
    ldx #0
@l: stx $8000                  ; select R0..R5 (no CHR inversion)
    lda bank_val_tab,x
    sta $8001
    inx
    cpx #6
    bne @l
    rts
bank_val_tab: .byte BK_FONT,BK_ANIM,BK_SPR,BK_SPR+1,BK_SPR+2,BK_SPR+3

; ---------------------------------------------------------------------
nmi:
    pha
    txa
    pha
    tya
    pha
    lda upd_ready
    beq @noupd
    lda #0
    sta OAMADDR
    lda #>OAM
    sta OAMDMA
    bit PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #0
    sta PPUADDR
    ldx #0
@pal:
    lda pal_buf,x
    sta PPUDATA
    inx
    cpx #32
    bne @pal
    ldx #0
@ent:
    lda vram_buf,x
    beq @qend
    sta PPUADDR
    lda vram_buf+1,x
    sta PPUADDR
    ldy vram_buf+2,x
    inx
    inx
    inx
@byt:
    lda vram_buf,x
    sta PPUDATA
    inx
    dey
    bne @byt
    beq @ent
@qend:
    lda #0
    sta vq_pos
    sta vram_buf
    sta upd_ready
@noupd:
    lda mask_val
    sta PPUMASK
    lda #CTRL_BASE
    sta PPUCTRL
    bit PPUSTATUS
    lda #0
    sta PPUSCROLL
    sta PPUSCROLL
    lda screen_mode
    bne @race
    lda #0                     ; plain screen: its two BG banks
    sta $8000
    lda plain_r0
    sta $8001
    lda #1
    sta $8000
    lda plain_r1
    sta $8001
    jmp @noirq
@race:
    ; race: the frame starts 8 lines above player 1's HUD, which is in the
    ; second nametable, rows 16-17 (row 15 is black)
    lda #CTRL_BASE|1
    sta PPUCTRL
    lda #0
    sta PPUSCROLL
    lda #120
    sta PPUSCROLL
    ; race: HUD font bank for the top of the frame
    lda #0
    sta $8000
    lda #BK_RFONT
    sta $8001
    sta $E000
    lda #23                    ; first event at line 24
    sta $C000
    sta $C001
    sta $E001
    lda #0
    sta irq_idx
@noirq:
    inc frame_cnt
    lda #1
    sta nmi_flag
    pla
    tay
    pla
    tax
    pla
    rti

; ---------------------------------------------------------------------
; MMC3 scanline IRQ: walks the event table (CHR banks + scroll per band)
irq:
    pha
    txa
    pha
    tya
    pha
    sta $E000                  ; acknowledge + disable
    ldx irq_idx
    lda ev_lat,x
    cmp #$FF
    beq @last
    sta $C000
    sta $C001
    sta $E001
@last:
    ; this band's tile set first (wall phase + track mode): the screen is in
    ; horizontal blank, so it only affects the next line's tile fetches
    lda #0
    sta $8000
    lda ev_r0,x
    sta $8001
    lda #1
    sta $8000
    lda ev_r1,x
    sta $8001
    ; full scroll reload: the last two writes land in horizontal blank
    bit PPUSTATUS
    lda #0
    sta PPUADDR
    lda ev_srcy,x
    sta PPUSCROLL
    ldy ev_scroll,x
    lda ev_lo,x
    ldx #IRQ_DELAY
@dly:
    dex
    bne @dly
    sty PPUSCROLL
    sta PPUADDR
    ldx irq_idx
    lda ev_mask,x              ; track: hide the left 8 px (first-tile seam)
    sta PPUMASK
    inc irq_idx
    pla
    tay
    pla
    tax
    pla
    rti
; ---------------------------------------------------------------------
wait_frame:
    lda #0
    sta nmi_flag
@w: lda nmi_flag
    beq @w
    rts

read_pads:
    lda pad
    sta pad_old
    lda pad+1
    sta pad_old+1
    lda #1
    sta $4016
    lda #0
    sta $4016
    ldx #8
@l: lda $4016
    and #3
    cmp #1
    rol pad
    lda $4017
    and #3
    cmp #1
    rol pad+1
    dex
    bne @l
    ldx #1
@n: lda pad_old,x
    eor #$FF
    and pad,x
    sta pad_new,x
    dex
    bpl @n
    rts

; 16-bit Galois LFSR, returns random byte in A
rand:
    lda rng+1
    lsr a
    ror rng
    bcc @nx
    eor #$B4
@nx:
    sta rng+1
    eor rng
    rts

.segment "VECTORS"
    .word nmi, reset, irq

.segment "CHARS"
    .incbin "build/chr.bin"

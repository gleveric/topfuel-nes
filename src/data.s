; =====================================================================
;  constant data
; =====================================================================

race_pal:
    ; backdrop = grass; HUD colour 3 = black; sky (and grandstands): navy, white, blue
    .byte $1A,$00,$10,$30, $1A,$30,$2A,$0F, $1A,$30,$2A,$0F, $1A,$01,$30,$21
    .byte $1A,$0F,$16,$30, $0F,$0F,$12,$30, $0F,$0F,$28,$30, $0F,$30,$27,$16
; car colours (black, body, trim) that go with a name: K. SATENSTEIN, S. SMITH
liv_body: .byte $16, $27
liv_trim: .byte $30, $28
menu_pal:
    .byte $0F,$30,$16,$28, $0F,$10,$28,$30, $0F,$2A,$28,$30, $0F,$00,$10,$30
    .byte $0F,$0F,$16,$30, $0F,$0F,$12,$30, $0F,$07,$28,$38, $0F,$30,$27,$16

; flag screen: red/white/blue flag, white text, grey pole with gold ball
flag_pal:
    .byte $21,$16,$30,$02, $21,$30,$28,$0F, $21,$10,$30,$28, $21,$30,$30,$30
    .byte $21,$0F,$16,$30, $21,$0F,$12,$30, $21,$07,$28,$38, $21,$30,$27,$16

; PPUMASK for each IRQ event: track bands hide the left column
ev_mask:
    .byte MASK_ON
    .res 16, MASK_CLIP
    .byte MASK_ON, MASK_ON
    .res 16, MASK_CLIP

; scanlines of the split screen IRQ events. The top 8 lines stay black: TVs and
; emulators with overscan hide them.
ev_lines:
    .byte 24
    .byte 56,60,64,68,72,76,80,84,88,92,96,100,104,108,112,116
    .byte 124
    .byte 144
    .byte 176,180,184,188,192,196,200,204,208,212,216,220,224,228,232,236
; nametable line shown from each event on: player 1's view sits 8 lines lower on
; screen than in the nametable
ev_srcy:
    .byte 16
    .byte 48,52,56,60,64,68,72,76,80,84,88,92,96,100,104,108
    .byte 124
    .byte 144
    .byte 176,180,184,188,192,196,200,204,208,212,216,220,224,228,232,236

; timing marks: start beam, 60', 330', 660', 1000' (each + 1 ft rollout)
mark_lo:  .byte <D_BEAM, <$01F400, <$062C00, <$0B5400, <$10A400
mark_mid: .byte >D_BEAM, >$01F400, >$062C00, >$0B5400, >$10A400
mark_hi:  .byte ^D_BEAM, ^$01F400, ^$062C00, ^$0B5400, ^$10A400

; difficulty tables (easy, medium, hard)
drift_tab: .byte 1, 2, 4       ; random steering disturbance
ai_tmask:  .byte 63, 31, 7     ; burnout temperature error
ai_thalf:  .byte 32, 16, 4
ai_rmask:  .byte 3, 3, 3       ; reaction time spread (frames)
ai_rbase:  .byte 17, 15, 13    ; frames after ambers before hitting the throttle; RT .087-.136, .053-.103, .004-.070
ai_dz:     .byte 9, 5, 2       ; steering dead zone

view_hz:   .byte 56, 176
view_ctop: .byte 24, 144
view_cbot: .byte 104, 224
tree_x:    .byte 116, 132

; HUD strings
str_p1:    .byte "P1",TXT_END
str_p2:    .byte "P2 ",TXT_END
str_cpu:   .byte "CPU",TXT_END
str_mph:   .byte "MPH",TXT_END
str_et:    .byte "ET",TXT_END
str_tires: .byte "TIRES",TXT_END
str_rt:    .byte "RT",TXT_END
str_computer: .byte "COMPUTER  ",TXT_END

msg_tab:
    .word msg0,msg1,msg2,msg3,msg4,msg5,msg6,msg7,msg8,msg9,msg10,msg11,msg12,msg13,msg14,msg15
msg0:  .byte "          ",TXT_END
msg1:  .byte "A+B=BURN  ",TXT_END
msg2:  .byte "BURNOUT!  ",TXT_END
msg3:  .byte "UP=STAGE  ",TXT_END
msg4:  .byte "PRE-STAGED",TXT_END
msg5:  .byte "STAGED    ",TXT_END
msg6:  .byte "DOWN=BACK ",TXT_END
msg7:  .byte "GO! GO!   ",TXT_END
msg8:  .byte "RED LIGHT!",TXT_END
msg9:  .byte "CENTERLINE",TXT_END
msg10: .byte "CRASH!!   ",TXT_END
msg11: .byte "SEL=CHUTE ",TXT_END
msg12: .byte "FINISHED  ",TXT_END
msg13: .byte "STAGE NOW!",TXT_END
msg14: .byte "TIMED OUT ",TXT_END
msg15: .byte "DEEP STAGE",TXT_END

; ---- metasprites: dx, dy, tile pair, flags ($40 = h-flip); $80 ends
meta_car_big:
    .byte <-12,<-40,46,0, <-4,<-40,47,0, 4,<-40,48,0
    .byte <-12,<-24,49,0, <-4,<-24,50,0, 4,<-24,51,0
    .byte <-12,<-8,52,0, <-4,<-8,53,0, 4,<-8,54,0
    .byte $80
meta_car_med:
    .byte <-8,<-32,9,0, 0,<-32,10,0
    .byte <-8,<-16,11,0, 0,<-16,12,0
    .byte $80
meta_car_small:
    .byte <-8,<-16,15,0, 0,<-16,16,0
    .byte $80
meta_car_tiny:
    .byte <-4,<-16,17,0
    .byte $80
meta_cars: .word meta_car_big, meta_car_med, meta_car_small, meta_car_tiny

; header flames: out of both sides of the engine, angled up and out
meta_flame0: .byte <-16,<-37,18,0, 8,<-37,18,$40, $80
meta_flame1: .byte <-17,<-38,19,0, 9,<-38,19,$40, $80
meta_flame2: .byte <-16,<-36,20,0, 8,<-36,20,$40, $80
meta_flames: .word meta_flame0, meta_flame1, meta_flame2
flame_seq:   .byte 0,1,2,1

meta_smoke0: .byte <-20,<-14,21,0, 12,<-14,21,$40, <-16,<-26,22,0, 8,<-26,22,$40, $80
meta_smoke1: .byte <-21,<-16,22,0, 13,<-16,22,$40, <-17,<-29,23,0, 9,<-29,23,$40, $80
meta_smoke2: .byte <-22,<-18,23,0, 14,<-18,23,$40, <-18,<-32,21,0, 10,<-32,21,$40, $80
meta_smokes: .word meta_smoke0, meta_smoke1, meta_smoke2
smoke_seq:   .byte 0,1,2,1

meta_chute:  .byte <-12,<-14,37,0, <-4,<-14,38,0, 4,<-14,39,0, $80   ; trails behind the car

; ---- title / menu text
str_title2:  .byte "1000 FOOT NITRO DRAG RACING",TXT_END
str_m_start: .byte "START RACE",TXT_END
str_m_play:  .byte "PLAYERS",TXT_END
str_m_diff:  .byte "DIFFICULTY",TXT_END
str_m_drv1:  .byte "DRIVER 1",TXT_END
str_m_drv2:  .byte "DRIVER 2",TXT_END
str_m_clear: .byte "CLEAR RECORDS",TXT_END
str_rec_et:  .byte "ET RECORD",TXT_END
str_rec_mph: .byte "MPH RECORD",TXT_END
str_world:   .byte "- WORLD RECORDS -",TXT_END
str_help1:   .byte "UP/DOWN MOVE  A SELECT",TXT_END
str_one:     .byte "1 ",TXT_END
str_two:     .byte "2 ",TXT_END
str_easy:    .byte "EASY  ",TXT_END
str_med:     .byte "MEDIUM",TXT_END
str_hard:    .byte "HARD  ",TXT_END
str_sure:    .byte "PRESS A AGAIN",TXT_END
str_cleared: .byte "RECORDS RESET",TXT_END
str_blank13: .byte "             ",TXT_END
diff_strs:   .word str_easy, str_med, str_hard

; ---- time slip
str_slip:    .byte "* OFFICIAL TIME SLIP *",TXT_END
str_left:    .byte "LEFT",TXT_END
str_right:   .byte "RIGHT",TXT_END
str_l_rt:    .byte "R/T",TXT_END
str_l_60:    .byte "60 FT",TXT_END
str_l_330:   .byte "330 FT",TXT_END
str_l_660:   .byte "1/8 ET",TXT_END
str_l_660m:  .byte "1/8 MPH",TXT_END
str_l_1000:  .byte "1000 ET",TXT_END
str_l_1000m: .byte "1000 MPH",TXT_END
str_mov:     .byte "MOV",TXT_END
str_win:     .byte "WIN",TXT_END
str_hole:    .byte "HOLESHOT",TXT_END
str_lose:    .byte "-",TXT_END
str_redl:    .byte "RED LIGHT",TXT_END
str_cross:   .byte "CROSSED",TXT_END
str_crash:   .byte "CRASHED",TXT_END
str_tmout:   .byte "TIMEOUT",TXT_END
str_newet:   .byte "NEW ET WORLD RECORD!",TXT_END
str_newmph:  .byte "NEW MPH WORLD RECORD!",TXT_END
str_slip_h1: .byte "START=RACE AGAIN",TXT_END
str_slip_h2: .byte "SELECT=MENU",TXT_END
str_slip_h3: .byte "PRESS START TO SIGN",TXT_END
str_slip_h4: .byte "THE RECORD BOOK",TXT_END
str_bothdq:  .byte "NO WINNER",TXT_END

; ---- name entry
str_ne_drv:  .byte "ENTER DRIVER NAME",TXT_END
str_ne_et:   .byte "NEW ET RECORD!",TXT_END
str_ne_mph:  .byte "NEW MPH RECORD!",TXT_END
str_ne_h1:   .byte "UP/DOWN  CHANGE LETTER",TXT_END
str_ne_h2:   .byte "LEFT/RIGHT  MOVE",TXT_END
str_ne_h3:   .byte "START  DONE",TXT_END
name_chars:  .byte " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-"
NAME_NCHARS = * - name_chars

; defaults
def_name1:   .byte "PLAYER 1  "
def_name2:   .byte "PLAYER 2  "
def_et_name: .byte "B. FORCE  "
def_mph_name:.byte "S. LANGDON"
DEF_ET  = 3623                 ; 3.623 s  (NHRA Top Fuel national record)
DEF_MPH = 34696                ; 346.96 mph
sv_magic_str:.byte "TF10"

; ---- national event field: 2026 NHRA Top Fuel points standings 1-19, then the
; two drivers to pick from. The one picked is number NE_ME, the other NE_RIVAL:
; name_row turns a driver number into a row of these tables.
drv_short:
    .byte "LANGDON   ", "KALITTA   ", "PRUETT    ", "BROWN     ", "STEWART   "
    .byte "GORDON    ", "TORRENCE  ", "ASHLEY    ", "SMITH     ", "HART      "
    .byte "MILLICAN  ", "SCHUMACHER", "REED      ", "MASSEY    ", "SALINAS   "
    .byte "FERRE     ", "MERCIER   ", "TATUM     ", "FARLEY    ", "SATENSTEIN"
    .byte "S. SMITH  "
drv_full:
    .byte "S. LANGDON   ", "D. KALITTA   ", "L. PRUETT    ", "A. BROWN     "
    .byte "T. STEWART   ", "M. GORDON    ", "B. TORRENCE  ", "J. ASHLEY    "
    .byte "W. SMITH     ", "J. HART      ", "C. MILLICAN  ", "T. SCHUMACHER"
    .byte "S. REED      ", "S. MASSEY    ", "J. SALINAS   ", "C. FERRE     "
    .byte "D. MERCIER   ", "T. TATUM III ", "S. FARLEY    ", "K. SATENSTEIN"
    .byte "S. SMITH     "
drv_short_lo: .repeat NE_FIELD, I
    .byte <(drv_short + I*10)
    .endrepeat
drv_short_hi: .repeat NE_FIELD, I
    .byte >(drv_short + I*10)
    .endrepeat
drv_full_lo: .repeat NE_FIELD, I
    .byte <(drv_full + I*13)
    .endrepeat
drv_full_hi: .repeat NE_FIELD, I
    .byte >(drv_full + I*13)
    .endrepeat
; simulated runs: ms added to the base ET by points position
; 16th place (the bump spot) lands around 3.80 s; NE_RIVAL runs mid-field
drv_skill:   .byte 0,10,20,30,40,50,60,70,80,90,100,110,120,130,140,150,160,170,180,100,0
sim_base_lo: .byte <3700, <3650, <3610
sim_base_hi: .byte >3700, >3650, >3610
; ladder slots by qualifying position: 1-16, 8-9, 4-13, 5-12, 2-15, 7-10, 3-14, 6-11
ladder_seed: .byte 0,15, 7,8, 3,12, 4,11, 1,14, 6,9, 2,13, 5,10

str_m_mode:  .byte "MODE",TXT_END
str_single:  .byte "SINGLE RACE   ",TXT_END
str_natl:    .byte "NATIONAL EVENT",TXT_END
str_sure2:   .byte "PRESS A!",TXT_END
str_blank8:  .byte "        ",TXT_END
str_slip_ne: .byte "START=CONTINUE",TXT_END
str_qorder:  .byte "QUALIFYING ORDER",TXT_END
str_after:   .byte "AFTER SESSION    OF 4",TXT_END
str_final:   .byte "FINAL ORDER",TXT_END
str_before:  .byte "4 SESSIONS, BEST ET",TXT_END
str_skip:    .byte "SELECT TO SKIP THIS RUN",TXT_END
str_notime:  .byte "NO TIME",TXT_END
str_bump:    .byte "------ TOP 16 QUALIFY ------",TXT_END
str_next:    .byte "PRESS START FOR SESSION",TXT_END
str_qualno:  .byte "QUALIFIED NO.",TXT_END
str_pstart:  .byte "PRESS START",TXT_END
str_dnq:     .byte "DID NOT QUALIFY",TXT_END
str_gover:   .byte "GAME OVER - PRESS START",TXT_END
str_gover2:  .byte "PRESS START FOR MENU",TXT_END
str_congrats:.byte "CONGRATULATIONS!",TXT_END
str_anthem:  .byte "PRE RACE CEREMONY",TXT_END
str_champ:   .byte "EVENT CHAMPION!",TXT_END
str_elims:   .byte "ELIMINATIONS",TXT_END
str_r1:      .byte "FIRST ROUND",TXT_END
str_r2:      .byte "QUARTERFINALS",TXT_END
str_r3:      .byte "SEMIFINALS",TXT_END
str_r4:      .byte "FINAL",TXT_END
str_vs:      .byte "VS",TXT_END
str_elim:    .byte "ELIMINATED - GAME OVER",TXT_END
str_torace:  .byte "PRESS START TO RACE",TXT_END
str_season:  .byte "SEASON        ",TXT_END
str_topts:   .byte "PRESS START FOR POINTS",TXT_END
str_res:     .byte "PRESS START FOR RESULTS",TXT_END
str_elim2:   .byte "ELIMINATED",TXT_END

; ---- season
str_s_prog:  .byte "SEASON IN PROGRESS",TXT_END
str_s_next:  .byte "NEXT: EVENT   OF 5",TXT_END
str_s_cont:  .byte "A = CONTINUE",TXT_END
str_s_new:   .byte "B = NEW SEASON",TXT_END
str_shop:    .byte "SPONSOR UPGRADES",TXT_END
str_shop_n:  .byte "PARTS TO FIT:",TXT_END
str_dmg:     .byte "CRASH DAMAGE -1",TXT_END
str_up_t:    .byte "TIRES",TXT_END
str_up_t2:   .byte "QUICKER LAUNCH, 60 FT",TXT_END
str_up_e:    .byte "ENGINE",TXT_END
str_up_e2:   .byte "MORE MPH ON THE TOP END",TXT_END
str_up_c:    .byte "CHASSIS",TXT_END
str_up_c2:   .byte "QUICKER ALL THE WAY",TXT_END
str_shop_h0: .byte "ALL 9 PARTS = RECORD PACE",TXT_END
str_shop_h1: .byte "UP/DOWN PICK A PART TO FIT",TXT_END
str_shop_h2: .byte "A = FIT   START = GO RACING",TXT_END
str_ev_n:    .byte "EVENT   OF 5",TXT_END
str_opener:  .byte "SEASON OPENER",TXT_END
str_leader:  .byte "POINTS LEADER",TXT_END
str_yourpos: .byte "YOUR POSITION",TXT_END
str_yourpts: .byte "YOUR POINTS",TXT_END
str_bigpts:  .byte "BIG EVENT: 1.5X POINTS",TXT_END
str_spts:    .byte "SEASON POINTS",TXT_END
str_after_ev:.byte "AFTER EVENT    OF 5",TXT_END
str_winner:  .byte "WINNER:",TXT_END
str_earned:  .byte "YOU EARNED",TXT_END
str_ptsw:    .byte "PTS",TXT_END
str_plus:    .byte "+  PARTS",TXT_END
str_schamp:  .byte "SEASON CHAMPION!",TXT_END
str_schamp2: .byte "SEASON CHAMPION",TXT_END
str_sover:   .byte "SEASON OVER",TXT_END
str_finished:.byte "YOU FINISHED NO.",TXT_END

ev_name_lo:  .byte <str_ev0, <str_ev1, <str_ev2, <str_ev3, <str_ev4
ev_name_hi:  .byte >str_ev0, >str_ev1, >str_ev2, >str_ev3, >str_ev4
ev_city_lo:  .byte <str_ec0, <str_ec1, <str_ec2, <str_ec3, <str_ec4
ev_city_hi:  .byte >str_ec0, >str_ec1, >str_ec2, >str_ec3, >str_ec4
str_ev0:     .byte "NHRA GATORNATIONALS",TXT_END
str_ev1:     .byte "NHRA NEW ENGLAND NATIONALS",TXT_END
str_ev2:     .byte "NHRA BRAINERD NATIONALS",TXT_END
str_ev3:     .byte "NHRA U.S. NATIONALS",TXT_END
str_ev4:     .byte "NHRA FINALS",TXT_END
str_ec0:     .byte "GAINESVILLE, FL",TXT_END
str_ec1:     .byte "EPPING, NH",TXT_END
str_ec2:     .byte "BRAINERD, MN",TXT_END
str_ec3:     .byte "INDIANAPOLIS, IN",TXT_END
str_ec4:     .byte "POMONA, CA",TXT_END

; NHRA points: regular events, then the U.S. Nationals and the Finals
att_pts:     .byte 10, 15              ; one valid qualifying attempt
rnd_pts:     .byte 20, 30              ; per elimination round reached (winner = 5 x)
qpos_pts:    .byte 8,7,6,5,4,4,3,3,2,2,2,2,1,1,1,1
             .byte 10,9,8,7,6,6,5,5,4,4,4,4,3,3,3,3
ses_pts:     .byte 3,2,1,0, 4,3,2,1    ; quickest in each qualifying session
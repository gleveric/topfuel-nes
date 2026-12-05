; =====================================================================
;  constant data
; =====================================================================

race_pal:
    .byte $0F,$00,$10,$30, $0F,$30,$2A,$16, $0F,$30,$2A,$12, $0F,$00,$28,$30
    .byte $0F,$0F,$16,$30, $0F,$0F,$12,$30, $0F,$00,$28,$2A, $0F,$30,$27,$16
menu_pal:
    .byte $0F,$30,$16,$28, $0F,$10,$28,$30, $0F,$2A,$28,$30, $0F,$00,$10,$30
    .byte $0F,$0F,$16,$30, $0F,$0F,$12,$30, $0F,$00,$28,$2A, $0F,$30,$27,$16

; scanlines of the split screen IRQ events
ev_lines:
    .byte 16
    .byte 48,52,56,60,64,68,72,76,80,84,88,92,96,100,104,108
    .byte 116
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
ai_rmask:  .byte 15, 7, 3      ; reaction time spread (frames)
ai_rbase:  .byte 26, 20, 18    ; frames after ambers before hitting the throttle
ai_dz:     .byte 9, 5, 2       ; steering dead zone

view_hz:   .byte 48, 176
view_ctop: .byte 16, 144
view_cbot: .byte 96, 224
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
    .word msg0,msg1,msg2,msg3,msg4,msg5,msg6,msg7,msg8,msg9,msg10,msg11,msg12,msg13,msg14
msg0:  .byte "          ",TXT_END
msg1:  .byte "A+B=BURN  ",TXT_END
msg2:  .byte "BURNOUT!  ",TXT_END
msg3:  .byte "UP=STAGE  ",TXT_END
msg4:  .byte "PRE-STAGED",TXT_END
msg5:  .byte "STAGED    ",TXT_END
msg6:  .byte "TOO DEEP  ",TXT_END
msg7:  .byte "GO! GO!   ",TXT_END
msg8:  .byte "RED LIGHT!",TXT_END
msg9:  .byte "CENTERLINE",TXT_END
msg10: .byte "CRASH!!   ",TXT_END
msg11: .byte "SEL=CHUTE ",TXT_END
msg12: .byte "FINISHED  ",TXT_END
msg13: .byte "STAGE NOW!",TXT_END
msg14: .byte "TIMED OUT ",TXT_END

; ---- metasprites: dx, dy, tile pair, flags ($40 = h-flip); $80 ends
meta_car_big:
    .byte <-16,<-32,1,0, <-8,<-32,2,0, 0,<-32,3,0, 8,<-32,4,0
    .byte <-16,<-16,5,0, <-8,<-16,6,0, 0,<-16,7,0, 8,<-16,8,0
    .byte $80
meta_car_med:
    .byte <-12,<-24,9,0, <-4,<-24,10,0, 4,<-24,11,0
    .byte <-12,<-8,12,0, <-4,<-8,13,0, 4,<-8,14,0
    .byte $80
meta_car_small:
    .byte <-8,<-16,15,0, 0,<-16,16,0
    .byte $80
meta_car_tiny:
    .byte <-4,<-16,17,0
    .byte $80
meta_cars: .word meta_car_big, meta_car_med, meta_car_small, meta_car_tiny

meta_flame0: .byte <-11,<-44,18,0, 3,<-44,18,$40, $80
meta_flame1: .byte <-11,<-46,19,0, 3,<-46,19,$40, $80
meta_flame2: .byte <-11,<-42,20,0, 3,<-42,20,$40, $80
meta_flames: .word meta_flame0, meta_flame1, meta_flame2
flame_seq:   .byte 0,1,2,1

meta_smoke0: .byte <-24,<-14,21,0, 16,<-14,21,$40, <-20,<-26,22,0, 12,<-26,22,$40, $80
meta_smoke1: .byte <-25,<-16,22,0, 17,<-16,22,$40, <-21,<-29,23,0, 13,<-29,23,$40, $80
meta_smoke2: .byte <-26,<-18,23,0, 18,<-18,23,$40, <-22,<-32,21,0, 14,<-32,21,$40, $80
meta_smokes: .word meta_smoke0, meta_smoke1, meta_smoke2
smoke_seq:   .byte 0,1,2,1

meta_chute:  .byte <-8,<-52,37,0, 0,<-52,38,0, $80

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
str_win:     .byte "WIN",TXT_END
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

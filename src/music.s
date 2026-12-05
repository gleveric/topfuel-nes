; =====================================================================
;  songs: header = 3 channel pointers, 3 transposes, 2 pulse duty|volume,
;  loop flag.  Events: note (N_xx constants, 0 = rest), length in frames.
; =====================================================================
SONG_TITLE  = 0
SONG_ANTHEM = 1
SONG_WIN    = 2
SONG_CHAMP  = 3

song_tab: .word song_title, song_anthem, song_win, song_champ

; ---- title theme (original), A minor, 180 bpm: eighth = 10 frames
E8 = 10
QN = 20
DQ = 30
HN = 40

.macro BASS r
    .byte r,E8, r+12,E8, r,E8, r+12,E8, r,E8, r+12,E8, r,E8, r+12,E8
.endmacro
.macro BASSH r
    .byte r,E8, r+12,E8, r,E8, r+12,E8
.endmacro
.macro STAB n1, n2
    .byte 0,E8, n1,E8, 0,E8, n2,E8, 0,E8, n1,E8, 0,E8, n2,E8
.endmacro
.macro STABH n1, n2
    .byte 0,E8, n1,E8, 0,E8, n2,E8
.endmacro

song_title:
    .word tt_lead, tt_stab, tt_bass
    .byte 0, 0, 0
    .byte $80|10, $40|5
    .byte 1

tt_lead:
    .byte N_A4,QN, N_E5,E8, N_A5,E8, N_G5,E8, N_E5,E8, N_D5,QN
    .byte N_C5,E8, N_D5,E8, N_E5,QN, N_F5,E8, N_E5,E8, N_D5,E8, N_C5,E8
    .byte N_B4,QN, N_D5,E8, N_G5,E8, N_F5,E8, N_D5,E8, N_B4,E8, N_G4,E8
    .byte N_GS4,DQ, N_B4,E8, N_E5,HN
    .byte N_A4,E8, N_C5,E8, N_E5,E8, N_A5,E8, N_B5,E8, N_A5,E8, N_G5,E8, N_E5,E8
    .byte N_F5,QN, N_A5,E8, N_F5,E8, N_C6,QN, N_A5,QN
    .byte N_B5,E8, N_A5,E8, N_G5,E8, N_F5,E8, N_E5,E8, N_D5,E8, N_B4,QN
    .byte N_E5,QN, N_GS5,QN, N_A5,HN
    .byte N_A5,DQ, N_G5,E8, N_F5,QN, N_E5,QN
    .byte N_D5,DQ, N_E5,E8, N_F5,QN, N_G5,QN
    .byte N_E5,E8, N_G5,E8, N_C6,QN, N_B5,E8, N_C6,E8, N_D6,QN
    .byte N_C6,DQ, N_B5,E8, N_A5,HN
    .byte N_F5,E8, N_A5,E8, N_C6,E8, N_A5,E8, N_F5,E8, N_A5,E8, N_C6,E8, N_A5,E8
    .byte N_G5,E8, N_B5,E8, N_D6,E8, N_B5,E8, N_G5,E8, N_B5,E8, N_D6,E8, N_B5,E8
    .byte N_GS5,QN, N_B5,QN, N_E6,QN, N_D6,QN
    .byte N_B5,QN, N_GS5,QN, N_E5,HN
    .byte $FF

tt_stab:
    STAB N_C5, N_E5
    STAB N_A4, N_C5
    STAB N_B4, N_D5
    STAB N_GS4, N_B4
    STAB N_C5, N_E5
    STAB N_A4, N_C5
    STAB N_B4, N_D5
    STABH N_GS4, N_B4
    STABH N_C5, N_E5
    STAB N_A4, N_C5
    STAB N_B4, N_D5
    STAB N_G4, N_C5
    STAB N_C5, N_E5
    STAB N_A4, N_C5
    STAB N_B4, N_D5
    STAB N_GS4, N_B4
    STAB N_GS4, N_D5
    .byte $FF

tt_bass:
    BASS N_A2
    BASS N_F2
    BASS N_G2
    BASS N_E2
    BASS N_A2
    BASS N_F2
    BASS N_G2
    BASSH N_E2
    BASSH N_A2
    BASS N_F2
    BASS N_G2
    BASS N_C3
    BASS N_A2
    BASS N_F2
    BASS N_G2
    BASS N_E2
    BASS N_E2
    .byte $FF

; ---- The Star-Spangled Banner (public domain), short version, B-flat major
A16 = 9
A8  = 17
AD8 = 25
AQ  = 34
ADQ = 51
AH  = 68
ADH = 102

song_anthem:
    .word an_mel, an_mel, an_bass
    .byte 0, <-12, 0
    .byte $80|11, $40|5
    .byte 0

an_mel:
    .byte N_F4,AD8, N_D4,A16
    .byte N_BB3,AQ, N_D4,AQ, N_F4,AQ
    .byte N_BB4,AH, N_D5,AD8, N_C5,A16
    .byte N_BB4,AQ, N_D4,AQ, N_E4,AQ
    .byte N_F4,AH, N_F4,A8, N_F4,A8
    .byte N_D5,ADQ, N_C5,A8, N_BB4,AQ
    .byte N_A4,AH, N_G4,AD8, N_A4,A16
    .byte N_BB4,AQ, N_BB4,AQ, N_F4,AQ
    .byte N_D4,AQ, N_BB3,AQ, N_F4,A8, N_F4,A8
    .byte N_BB4,ADQ, N_C5,A8, N_D5,A8, N_EB5,A8
    .byte N_F5,AH, N_BB4,A8, N_C5,A8
    .byte N_D5,ADQ, N_EB5,A8, N_C5,AQ
    .byte N_BB4,ADH
    .byte $FF

an_bass:
    .byte 0,AQ
    .byte N_BB2,ADH
    .byte N_BB2,AH, N_F2,AQ
    .byte N_BB2,AQ, N_C3,AH
    .byte N_F2,ADH
    .byte N_BB2,ADH
    .byte N_F2,AH, N_C3,AQ
    .byte N_BB2,AH, N_D3,AQ
    .byte N_BB2,AH, N_F2,AQ
    .byte N_BB2,AQ, N_EB3,AH
    .byte N_BB2,AH, N_D3,AQ
    .byte N_F2,AH, N_F2,AQ
    .byte N_BB2,ADH
    .byte $FF

; ---- victory fanfare (original), C major, quarter = 16 frames, plays once
V8  = 8
VQ  = 16
VDQ = 24
VH  = 32
VW  = 64

song_win:
    .word vw_mel, vw_har, vw_bass
    .byte 0, 0, 0
    .byte $80|12, $40|7
    .byte 0

vw_mel:
    .byte N_G4,V8, N_G4,V8, N_C5,VQ, N_E5,VQ, N_G5,VQ
    .byte N_F5,VDQ, N_E5,V8, N_D5,VQ, N_C5,VQ
    .byte N_A4,V8, N_B4,V8, N_C5,VQ, N_D5,VQ, N_E5,VQ
    .byte N_D5,VH, N_B4,VQ, N_G4,VQ
    .byte N_C5,V8, N_E5,V8, N_G5,VQ, N_C6,VQ, N_B5,VQ
    .byte N_A5,VDQ, N_G5,V8, N_F5,VQ, N_A5,VQ
    .byte N_G5,VQ, N_E5,VQ, N_D5,VQ, N_G5,VQ
    .byte N_C6,VW
    .byte $FF

vw_har:
    .byte N_E4,V8, N_E4,V8, N_G4,VQ, N_C5,VQ, N_E5,VQ
    .byte N_D5,VDQ, N_C5,V8, N_B4,VQ, N_A4,VQ
    .byte N_F4,V8, N_G4,V8, N_A4,VQ, N_B4,VQ, N_C5,VQ
    .byte N_B4,VH, N_G4,VQ, N_D4,VQ
    .byte N_G4,V8, N_C5,V8, N_E5,VQ, N_G5,VQ, N_G5,VQ
    .byte N_F5,VDQ, N_E5,V8, N_D5,VQ, N_F5,VQ
    .byte N_E5,VQ, N_C5,VQ, N_B4,VQ, N_F5,VQ
    .byte N_E5,VW
    .byte $FF

vw_bass:
    .byte N_C3,VQ, N_G2,VQ, N_C3,VQ, N_E3,VQ
    .byte N_F2,VH, N_G2,VQ, N_A2,VQ
    .byte N_F2,VH, N_C3,VH
    .byte N_G2,VH, N_G2,VQ, N_G2,VQ
    .byte N_C3,VH, N_E3,VH
    .byte N_F2,VH, N_D3,VH
    .byte N_G2,VH, N_G2,VH
    .byte N_C3,VW
    .byte $FF
; ---- season champion's theme (original), D major, quarter = 18 frames, loops
C8  = 9
CQ  = 18
CDQ = 27
CH  = 36
CW  = 72

song_champ:
    .word sc_mel, sc_har, sc_bass
    .byte 0, 0, 0
    .byte $80|12, $40|7
    .byte 1

sc_mel:
    .byte N_D5,CQ, N_A4,C8, N_D5,C8, N_FS5,CQ, N_A5,CQ
    .byte N_G5,CDQ, N_FS5,C8, N_E5,CH
    .byte N_E5,CQ, N_B4,C8, N_E5,C8, N_G5,CQ, N_B5,CQ
    .byte N_A5,CH, N_FS5,CQ, N_D5,CQ
    .byte N_B5,CQ, N_A5,C8, N_G5,C8, N_FS5,CQ, N_E5,CQ
    .byte N_D5,CQ, N_E5,C8, N_FS5,C8, N_G5,CH
    .byte N_A5,CQ, N_FS5,CQ, N_D6,CQ, N_CS6,CQ
    .byte N_D6,CW
    .byte N_FS5,C8, N_G5,C8, N_A5,CQ, N_A5,CQ, N_B5,CQ
    .byte N_A5,CDQ, N_G5,C8, N_FS5,CH
    .byte N_G5,C8, N_A5,C8, N_B5,CQ, N_B5,CQ, N_CS6,CQ
    .byte N_D6,CH, N_A5,CH
    .byte N_B5,CQ, N_G5,CQ, N_E5,CQ, N_CS6,CQ
    .byte N_D6,CQ, N_B5,CQ, N_G5,CQ, N_E6,CQ
    .byte N_D6,CQ, N_A5,CQ, N_FS5,CQ, N_E5,CQ
    .byte N_D5,CW
    .byte $FF

sc_har:
    .byte N_FS4,CH, N_A4,CH
    .byte N_B4,CH, N_CS5,CH
    .byte N_G4,CH, N_B4,CH
    .byte N_FS4,CH, N_A4,CH
    .byte N_D5,CH, N_CS5,CH
    .byte N_A4,CH, N_B4,CH
    .byte N_CS5,CH, N_E5,CH
    .byte N_FS5,CW
    .byte N_D5,CH, N_FS5,CH
    .byte N_E5,CH, N_D5,CH
    .byte N_E5,CH, N_G5,CH
    .byte N_FS5,CH, N_FS5,CH
    .byte N_G5,CH, N_E5,CH
    .byte N_G5,CH, N_G5,CH
    .byte N_FS5,CH, N_CS5,CH
    .byte N_A4,CW
    .byte $FF

sc_bass:
    .byte N_D3,CQ, N_A2,CQ, N_D3,CQ, N_A2,CQ
    .byte N_G2,CH, N_A2,CH
    .byte N_E3,CQ, N_B2,CQ, N_E3,CQ, N_B2,CQ
    .byte N_D3,CQ, N_A2,CQ, N_D3,CQ, N_FS2,CQ
    .byte N_G2,CH, N_A2,CH
    .byte N_D3,CH, N_G2,CH
    .byte N_A2,CQ, N_E3,CQ, N_A2,CQ, N_CS3,CQ
    .byte N_D3,CW
    .byte N_D3,CQ, N_A2,CQ, N_D3,CQ, N_A2,CQ
    .byte N_A2,CH, N_D3,CH
    .byte N_E3,CQ, N_B2,CQ, N_G2,CQ, N_A2,CQ
    .byte N_D3,CH, N_D3,CH
    .byte N_G2,CH, N_A2,CH
    .byte N_G2,CH, N_E2,CH
    .byte N_A2,CH, N_A2,CH
    .byte N_D3,CW
    .byte $FF
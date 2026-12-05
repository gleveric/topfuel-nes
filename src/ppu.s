; =====================================================================
;  PPU helpers: screen on/off, direct printing, VRAM update queue
; =====================================================================

; turn rendering + NMI off (safe to write VRAM directly afterwards)
ppu_off:
    lda nmi_on
    beq :+
    jsr wait_frame
:   lda #0
    sta nmi_on
    lda #0
    sta mask_val
    sta PPUMASK
    sta screen_mode
    sta upd_ready
    sta vq_pos
    sta vram_buf
    sta $E000
    lda #(CTRL_BASE & $7F)
    sta PPUCTRL
    rts

; re-enable NMI; rendering starts at the next vblank
ppu_on:
    lda #MASK_ON
    sta mask_val
    lda #1
    sta upd_ready
    bit PPUSTATUS
    lda #CTRL_BASE
    sta PPUCTRL
    lda #1
    sta nmi_on
    jsr wait_frame
    rts

; fill both nametables (incl. attributes) with 0
clear_nt:
    bit PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #0
    sta PPUADDR
    ldy #8
    tax
@l: sta PPUDATA
    inx
    bne @l
    dey
    bne @l
    rts

; hide all sprites in the OAM buffer
clear_oam:
    lda #$FF
    ldx #0
@l: sta OAM,x
    inx
    bne @l
    rts

; set PPU address from t1 (hi) / t0 (lo)
set_addr:
    bit PPUSTATUS
    lda t1
    sta PPUADDR
    lda t0
    sta PPUADDR
    rts

; print string at ptr to VRAM address t1:t0 (PPU must be off)
print_at:
    jsr set_addr
    ldy #0
@l: lda (ptr),y
    cmp #TXT_END
    beq @d
    sta PPUDATA
    iny
    bne @l
@d: rts

; print A bytes of txt to t1:t0 (PPU off)
print_txt:
    sta t2
    jsr set_addr
    ldy #0
@l: lda txt,y
    sta PPUDATA
    iny
    cpy t2
    bne @l
    rts

; macro: compute nametable address of (col,row) into t1:t0
.macro NTADDR col, row
    lda #<($2000 + (row)*32 + (col))
    sta t0
    lda #>($2000 + (row)*32 + (col))
    sta t1
.endmacro

.macro PRINT col, row, str
    NTADDR col, row
    lda #<str
    sta ptr
    lda #>str
    sta ptr+1
    jsr print_at
.endmacro

; ---- VRAM queue (processed in NMI when upd_ready = 1)
; start an entry: t1:t0 = address, A = length. Returns X = data index.
vq_start:
    pha
    ldx vq_pos
    lda t1
    sta vram_buf,x
    lda t0
    sta vram_buf+1,x
    pla
    sta vram_buf+2,x
    inx
    inx
    inx
    rts

; finish entry: X = next free index
vq_end:
    stx vq_pos
    lda #0
    sta vram_buf,x
    rts

; queue A bytes from txt to t1:t0
vq_txt:
    sta t2
    jsr vq_start
    ldy #0
@l: lda txt,y
    sta vram_buf,x
    inx
    iny
    cpy t2
    bne @l
    jmp vq_end

; queue string at ptr ($FF terminated) to t1:t0
vq_str:
    ldy #0
@c: lda (ptr),y
    cmp #TXT_END
    beq @g
    iny
    bne @c
@g: tya
    sta t2
    jsr vq_start
    ldy #0
@l: lda (ptr),y
    sta vram_buf,x
    inx
    iny
    cpy t2
    bne @l
    jmp vq_end

; copy 32 bytes palette from ptr into pal_buf
load_palette:
    ldy #31
@l: lda (ptr),y
    sta pal_buf,y
    dey
    bpl @l
    rts

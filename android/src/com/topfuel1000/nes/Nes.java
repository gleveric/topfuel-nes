package com.topfuel1000.nes;

/**
 * NES (NTSC) core for Top Fuel 1000: 6502, dot-accurate 2C02, APU and the MMC3 mapper.
 *
 * The game changes scroll and CHR banks in horizontal blank from the MMC3 scanline IRQ, so the
 * CPU and PPU are kept in step on every bus cycle and the IRQ counter is clocked by the PPU's
 * real A12 activity.
 *
 * Only what the game uses is here: official opcodes, no DMC sample playback, no APU frame IRQ.
 * There are no Android dependencies, so the same class runs in the desktop tests.
 */
public final class Nes {
    public static final int W = 256, H = 240;
    /** Exact NTSC frame rate with rendering on. */
    public static final double FPS = 60.0988;
    private static final double CPU_HZ = 1789772.727;

    // Controller bits, in the order the pad shifts them out.
    public static final int A = 1, B = 2, SELECT = 4, START = 8, UP = 16, DOWN = 32, LEFT = 64, RIGHT = 128;

    // ---- cartridge
    private final byte[] prg, chr;
    private final boolean chrRam, mmc3;
    private final int[] prgBank = new int[4];   // 8 KB slots, byte offsets
    private final int[] chrBank = new int[8];   // 1 KB slots, byte offsets
    private final int[] bankReg = {0, 2, 4, 5, 6, 7, 0, 1};
    private int bankSel;
    private boolean horizMirror;
    private int irqLatch, irqCounter;
    private boolean irqReload, irqEnabled, irqLine;
    public final byte[] sram = new byte[0x2000];
    /** Set when battery RAM changes; the owner clears it after saving. */
    public boolean sramDirty;

    // ---- CPU
    private final byte[] ram = new byte[0x800];
    private int a, x, y, s, pc;
    private int c, zn;                          // carry (0/1); zn: result with N in bit 7, Z = low byte 0
    private boolean zForce, nForce;             // set only by BIT/PLP/RTI, where N and Z are independent
    private boolean flagI = true, flagD, flagV;
    private boolean nmiLine, prevNmiLine, needNmi, prevNeedNmi, runIrq, prevRunIrq;
    private long cycles;
    /** Count of unsupported opcodes hit; always 0 for this game. */
    public int badOps;

    // ---- PPU
    public final int[] frame = new int[W * H];
    private final byte[] vram = new byte[0x800];
    private final byte[] pal = new byte[32];
    private final int[] palRgb = new int[32];
    private final byte[] oam = new byte[256];
    private int sl = 0, dot = 0;
    private int pend, budget;                   // dots owed to the PPU, and how many may wait
    private boolean odd, frameDone;
    private int ctrl, mask, status, oamAddr, v, t, fineX, readBuf, openBus;
    private boolean w, noVbl, renderOn;
    private int vDelay;
    private long shifter;                       // 16 background pixels, 4 bits each, leftmost on top
    private int ntByte, atBits, bgLo, bgHi;
    private final byte[] sprLine = new byte[256];  // 0 = empty, 1-15 colour, 0x10 behind, 0x20 sprite 0
    private final int[] sprIdx = new int[8];
    private int sprCount;
    private long ppuClock, a12LowSince;
    private boolean a12;

    // ---- pads
    private int pad0, pad1, shift0, shift1;
    private boolean strobe;

    // ---- APU
    private final Apu apu = new Apu();

    private static final int[] EXPAND = new int[256];
    static {
        for (int i = 0; i < 256; i++) {
            int r = 0;
            for (int b = 0; b < 8; b++) r |= ((i >> b) & 1) << (b * 4);
            EXPAND[i] = r;
        }
    }

    public Nes(byte[] rom) {
        if (rom.length < 16 || rom[0] != 'N' || rom[1] != 'E' || rom[2] != 'S') throw new IllegalArgumentException("not an iNES file");
        int mapper = ((rom[6] & 0xF0) >> 4) | (rom[7] & 0xF0);
        if (mapper != 4 && mapper != 0) throw new IllegalArgumentException("unsupported mapper " + mapper);
        mmc3 = mapper == 4;
        int prgLen = (rom[4] & 0xFF) * 0x4000, chrLen = (rom[5] & 0xFF) * 0x2000;
        prg = new byte[prgLen];
        System.arraycopy(rom, 16, prg, 0, prgLen);
        chrRam = chrLen == 0;
        chr = new byte[chrRam ? 0x2000 : chrLen];
        if (!chrRam) System.arraycopy(rom, 16 + prgLen, chr, 0, chrLen);
        horizMirror = (rom[6] & 1) == 0;
        if (!mmc3) { bankReg[6] = 0; bankReg[7] = 1; }
        updateBanks();
        updatePalette();
        reset();
    }

    /** The console's power switch: everything but battery RAM starts over. */
    public void reset() {
        java.util.Arrays.fill(ram, (byte) 0);
        irqEnabled = irqLine = irqReload = false;
        needNmi = prevNeedNmi = runIrq = prevRunIrq = false;
        ctrl = mask = 0;
        renderOn = false;
        w = false;
        updateNmi();
        a = x = y = c = 0;
        setZN(false, false);
        s = 0xFD;
        flagI = true;
        apu.reset();
        for (int i = 0; i < 5; i++) read(0);
        pc = read(0xFFFC) | read(0xFFFD) << 8;
    }

    /** Runs to the start of the next vertical blank; {@link #frame} then holds the picture. */
    public void runFrame(int buttons1, int buttons2) {
        pad0 = buttons1;
        pad1 = buttons2;
        frameDone = false;
        while (!frameDone) step();
        apu.catchUp(cycles);
    }

    /** Output rate; may be varied slightly from frame to frame to track the audio device. */
    public void setSampleRate(double hz) { apu.cyclesPerSample = CPU_HZ / hz; }

    /** Moves the samples produced so far into out and returns how many there were. */
    public int takeSamples(short[] out) {
        int n = Math.min(apu.outLen, out.length);
        System.arraycopy(apu.out, 0, out, 0, n);
        apu.outLen = 0;
        return n;
    }

    // =================================================================== snapshots

    // caches, constants and buffers that a snapshot leaves out
    private static final java.util.List<String> NOT_SAVED = java.util.Arrays.asList("prg", "chr", "chrRam", "mmc3", "frame", "palRgb", "apu", "out", "outLen", "cyclesPerSample");

    /** Fields by name, so the order in the file is fixed. */
    private static java.util.TreeMap<String, java.lang.reflect.Field> savedFields(Class<?> cls) {
        java.util.TreeMap<String, java.lang.reflect.Field> r = new java.util.TreeMap<String, java.lang.reflect.Field>();
        for (java.lang.reflect.Field f : cls.getDeclaredFields()) {
            if (java.lang.reflect.Modifier.isStatic(f.getModifiers()) || f.isSynthetic() || NOT_SAVED.contains(f.getName())) continue;
            f.setAccessible(true);
            r.put(f.getName(), f);
        }
        return r;
    }

    /** The whole console, to carry on later exactly where it stopped. Call between frames. */
    public byte[] saveState() throws java.io.IOException {
        java.io.ByteArrayOutputStream bytes = new java.io.ByteArrayOutputStream();
        java.io.ObjectOutputStream o = new java.io.ObjectOutputStream(bytes);
        try {
            o.writeInt(java.util.Arrays.hashCode(prg));
            for (Object part : new Object[] {this, apu}) {
                java.util.TreeMap<String, Object> m = new java.util.TreeMap<String, Object>();
                for (java.util.Map.Entry<String, java.lang.reflect.Field> e : savedFields(part.getClass()).entrySet()) m.put(e.getKey(), e.getValue().get(part));
                o.writeObject(m);
            }
        } catch (IllegalAccessException e) { throw new java.io.IOException(e); }
        o.close();
        return bytes.toByteArray();
    }

    /** Restores a snapshot; false (and nothing changed) if it is damaged or from another ROM or version. */
    public boolean loadState(byte[] state) {
        try {
            java.io.ObjectInputStream in = new java.io.ObjectInputStream(new java.io.ByteArrayInputStream(state));
            if (in.readInt() != java.util.Arrays.hashCode(prg)) return false;
            Object[] parts = {this, apu};
            java.util.Map<?, ?>[] saved = {(java.util.Map<?, ?>) in.readObject(), (java.util.Map<?, ?>) in.readObject()};
            for (int i = 0; i < 2; i++) if (!savedFields(parts[i].getClass()).keySet().equals(saved[i].keySet())) return false;
            for (int i = 0; i < 2; i++) {
                for (java.util.Map.Entry<String, java.lang.reflect.Field> e : savedFields(parts[i].getClass()).entrySet()) {
                    Object val = saved[i].get(e.getKey());
                    if (e.getValue().getType().isArray()) System.arraycopy(val, 0, e.getValue().get(parts[i]), 0, java.lang.reflect.Array.getLength(val));
                    else e.getValue().set(parts[i], val);
                }
            }
        } catch (Exception e) { return false; }
        updateBanks();
        updatePalette();
        return true;
    }

    /** Reads CPU RAM or battery RAM with no side effects (for tests). */
    public int peek(int addr) { return addr < 0x2000 ? ram[addr & 0x7FF] & 0xFF : addr >= 0x6000 && addr < 0x8000 ? sram[addr & 0x1FFF] & 0xFF : 0; }

    /** CPU state in nestest.log's form (for tests). */
    public String trace() {
        return String.format("%04X A:%02X X:%02X Y:%02X P:%02X SP:%02X CYC:%d", pc, a, x, y, flags() & 0xEF, s, cycles);
    }
    void setPc(int p) { pc = p; }

    // =================================================================== bus

    private int read(int addr) {
        startCycle();
        int r;
        if (addr >= 0x8000) r = prg[prgBank[(addr >> 13) & 3] + (addr & 0x1FFF)] & 0xFF;
        else if (addr < 0x2000) r = ram[addr & 0x7FF] & 0xFF;
        else if (addr < 0x4000) r = ppuRead(addr & 7);
        else if (addr >= 0x6000) r = sram[addr & 0x1FFF] & 0xFF;
        else if (addr == 0x4016) {
            if (strobe) shift0 = pad0;
            r = 0x40 | (shift0 & 1);
            shift0 = shift0 >> 1 | 0x80;
        } else if (addr == 0x4017) {
            if (strobe) shift1 = pad1;
            r = 0x40 | (shift1 & 1);
            shift1 = shift1 >> 1 | 0x80;
        } else if (addr == 0x4015) {
            apu.catchUp(cycles);
            r = apu.status();
        } else r = addr >> 8;
        endCycle();
        return r;
    }

    private void write(int addr, int d) {
        startCycle();
        if (addr < 0x2000) ram[addr & 0x7FF] = (byte) d;
        else if (addr < 0x4000) ppuWrite(addr & 7, d);
        else if (addr >= 0x8000) mapperWrite(addr, d);
        else if (addr >= 0x6000) {
            int i = addr & 0x1FFF;
            if (sram[i] != (byte) d) { sram[i] = (byte) d; sramDirty = true; }
        } else if (addr == 0x4014) {
            endCycle();
            oamDma(d << 8);
            return;
        } else if (addr == 0x4016) {
            strobe = (d & 1) != 0;
            if (strobe) { shift0 = pad0; shift1 = pad1; }
        } else if (addr < 0x4018) {
            apu.catchUp(cycles);
            apu.write(addr & 0x1F, d);
        }
        endCycle();
    }

    private void startCycle() {
        cycles++;
        pend += 2;
        if (pend >= budget) syncPpu();
    }

    private void endCycle() {
        if (++pend >= budget) syncPpu();
        // interrupts are sampled at the end of each cycle and acted on one cycle later
        prevNeedNmi = needNmi;
        if (nmiLine && !prevNmiLine) needNmi = true;
        prevNmiLine = nmiLine;
        prevRunIrq = runIrq;
        runIrq = irqLine && !flagI;
    }

    private void oamDma(int base) {
        read(pc);
        if ((cycles & 1) != 0) read(pc);
        for (int i = 0; i < 256; i++) write(0x2004, read(base + i));
    }

    private void mapperWrite(int addr, int d) {
        if (!mmc3) return;
        syncPpu();
        switch (addr & 0xE001) {
            case 0x8000: bankSel = d; updateBanks(); break;
            case 0x8001: bankReg[bankSel & 7] = d; updateBanks(); break;
            case 0xA000: horizMirror = (d & 1) != 0; break;
            case 0xA001: break;                  // PRG RAM protect: always enabled here
            case 0xC000: irqLatch = d; break;
            case 0xC001: irqCounter = 0; irqReload = true; break;
            case 0xE000: irqEnabled = false; irqLine = false; break;
            default: irqEnabled = true; break;
        }
    }

    private void updateBanks() {
        int last = prg.length / 0x2000;
        int r6 = (bankReg[6] & 0x3F) % last, r7 = (bankReg[7] & 0x3F) % last;
        boolean swap = (bankSel & 0x40) != 0;
        prgBank[0] = (swap ? last - 2 : r6) * 0x2000;
        prgBank[1] = r7 * 0x2000;
        prgBank[2] = (swap ? r6 : last - 2) * 0x2000;
        prgBank[3] = (last - 1) * 0x2000;
        int inv = (bankSel & 0x80) != 0 ? 4 : 0, n = chr.length / 0x400;
        if (!mmc3) { for (int i = 0; i < 8; i++) chrBank[i] = i * 0x400; return; }
        chrBank[inv] = (bankReg[0] & 0xFE) % n * 0x400;
        chrBank[inv + 1] = (bankReg[0] | 1) % n * 0x400;
        chrBank[inv + 2] = (bankReg[1] & 0xFE) % n * 0x400;
        chrBank[inv + 3] = (bankReg[1] | 1) % n * 0x400;
        for (int i = 0; i < 4; i++) chrBank[(4 ^ inv) + i] = bankReg[2 + i] % n * 0x400;
    }

    /** Tracks PPU address line 12; a rise after it has been low a while clocks the MMC3 counter. */
    private void setA12(boolean high) {
        if (high == a12) return;
        a12 = high;
        if (!high) { a12LowSince = ppuClock; return; }
        if (ppuClock - a12LowSince < 10) return;
        if (irqCounter == 0 || irqReload) irqCounter = irqLatch; else irqCounter--;
        irqReload = false;
        if (irqCounter == 0 && irqEnabled) irqLine = true;
    }

    // =================================================================== PPU

    private int chrRead(int addr) { return chr[chrBank[(addr >> 10) & 7] + (addr & 0x3FF)] & 0xFF; }

    private int ntIndex(int addr) { return horizMirror ? (addr & 0x3FF) | (addr >> 1 & 0x400) : addr & 0x7FF; }

    private void updateNmi() { nmiLine = (ctrl & 0x80) != 0 && (status & 0x80) != 0; }

    private int ppuRead(int r) {
        syncPpu();
        switch (r) {
            case 2: {
                int res = (status & 0xE0) | (openBus & 0x1F);
                if (sl == 241 && dot == 0) noVbl = true;   // read just as the flag is being set
                status &= 0x7F;
                w = false;
                updateNmi();
                openBus = res;
                return res;
            }
            case 4: return openBus = oam[oamAddr] & 0xFF;
            case 7: {
                int addr = v & 0x3FFF, res;
                if (addr >= 0x3F00) {
                    res = pal[palIndex(addr)] & 0x3F | openBus & 0xC0;
                    readBuf = vram[ntIndex(addr)] & 0xFF;
                } else {
                    res = readBuf;
                    readBuf = addr < 0x2000 ? chrRead(addr) : vram[ntIndex(addr)] & 0xFF;
                }
                incV();
                openBus = res;
                return res;
            }
            default: return openBus;
        }
    }

    private void ppuWrite(int r, int d) {
        syncPpu();
        budget = 0;                              // work out a new budget after this change
        openBus = d;
        switch (r) {
            case 0:
                ctrl = d;
                t = t & ~0x0C00 | (d & 3) << 10;
                updateNmi();
                break;
            case 1:
                if (((mask ^ d) & 0xE1) != 0) { mask = d; updatePalette(); }
                mask = d;
                renderOn = (d & 0x18) != 0;
                break;
            case 3: oamAddr = d; break;
            case 4: oam[oamAddr] = (byte) ((oamAddr & 3) == 2 ? d & 0xE3 : d); oamAddr = oamAddr + 1 & 0xFF; break;
            case 5:
                if (!w) { fineX = d & 7; t = t & ~0x1F | d >> 3; }
                else t = t & ~0x73E0 | (d & 7) << 12 | (d & 0xF8) << 2;
                w = !w;
                break;
            case 6:
                if (!w) t = t & 0xFF | (d & 0x3F) << 8;
                else { t = t & 0x7F00 | d; vDelay = 3; }   // reaches v about 3 dots later
                w = !w;
                break;
            case 7: {
                int addr = v & 0x3FFF;
                if (addr >= 0x3F00) {
                    pal[palIndex(addr)] = (byte) (d & 0x3F);
                    updatePalette();
                } else if (addr >= 0x2000) vram[ntIndex(addr)] = (byte) d;
                else if (chrRam) chr[chrBank[addr >> 10] + (addr & 0x3FF)] = (byte) d;
                incV();
                break;
            }
            default: break;
        }
    }

    private void incV() {
        v = v + ((ctrl & 4) != 0 ? 32 : 1) & 0x7FFF;
        if (!renderOn || sl >= 240 && sl != 261) setA12((v & 0x1000) != 0);
    }

    private static int palIndex(int addr) {
        int i = addr & 31;
        return (i & 0x13) == 0x10 ? i & 15 : i;
    }

    private void updatePalette() {
        for (int i = 0; i < 32; i++) {
            int col = pal[(i & 3) == 0 ? 0 : i] & 0x3F;
            if ((mask & 1) != 0) col &= 0x30;
            int rgb = RGB[col];
            if ((mask & 0xE0) != 0) {           // colour emphasis darkens the other channels
                int r = rgb >> 16, g = rgb >> 8 & 255, b = rgb & 255;
                if ((mask & 0xC0) != 0) r = r * 209 >> 8;
                if ((mask & 0xA0) != 0) g = g * 209 >> 8;
                if ((mask & 0x60) != 0) b = b * 209 >> 8;
                rgb = r << 16 | g << 8 | b;
            }
            palRgb[i] = 0xFF000000 | rgb;
        }
    }

    /**
     * Brings the PPU up to date. Between events that the CPU could notice, dots are left to pile
     * up (see budget) and are then drawn a tile at a time, which is much faster. Anything that
     * reads or changes PPU or bank state calls this first, so the result is the same.
     */
    private void syncPpu() {
        int n = pend;
        pend = 0;
        while (n > 0) {
            if (n >= 8 && renderOn && sl < 240 && (dot & 7) == 0 && dot <= 248 && vDelay == 0 && (ctrl & 0x10) == 0) {
                renderTile();
                n -= 8;
            } else if (idleLine() && dot < 340) {
                int k = Math.min(n, 340 - dot);
                dot += k;
                ppuClock += k;
                n -= k;
            } else {
                ppuDot();
                n--;
            }
        }
        if (vDelay != 0) budget = 0;
        else if (sl < 240) budget = (ctrl & 0x10) == 0 ? 256 - dot : 0;   // the IRQ clock comes after dot 256
        else budget = idleLine() ? 340 - dot : 0;
    }

    /** Lines 240-260 do nothing, once the vertical blank flag is set at the start of line 241. */
    private boolean idleLine() { return vDelay == 0 && sl >= 240 && sl != 261 && (sl != 241 || dot >= 1); }

    /** Same as eight renderDot() calls, for dots 8n+1 to 8n+8 of a visible line. */
    private void renderTile() {
        int px = dot;
        if (px != 0) shifter = shifter << 4 | (EXPAND[bgLo] | EXPAND[bgHi] << 1 | atBits * 0x44444444) & 0xFFFFFFFFL;
        int bits = (mask & 8) != 0 && (px != 0 || (mask & 2) != 0) ? (int) (shifter << 4 * fineX >>> 32) : 0;
        boolean sprites = (mask & 16) != 0 && (px != 0 || (mask & 4) != 0);
        int at = sl * W + px;
        for (int i = 0; i < 8; i++, bits <<= 4) {
            int bg = bits >>> 28, col = (bg & 3) == 0 ? 0 : bg, sp = sprLine[px + i];
            if (sp != 0 && sprites) {
                if (col != 0 && (sp & 0x20) != 0 && px + i != 255) status |= 0x40;
                if (col == 0 || (sp & 0x10) == 0) col = 16 | sp & 15;
            }
            frame[at + i] = palRgb[col];
        }
        shifter <<= 28;
        if (a12) setA12(false);
        ntByte = vram[ntIndex(v)] & 0xFF;
        atBits = (vram[ntIndex(0x3C0 | v & 0xC00 | v >> 4 & 0x38 | v >> 2 & 7)] & 0xFF) >> (v >> 4 & 4 | v & 2) & 3;
        int addr = ntByte << 4 | v >> 12 & 7, bank = chrBank[addr >> 10] + (addr & 0x3FF);
        bgLo = chr[bank] & 0xFF;
        bgHi = chr[bank | 8] & 0xFF;
        if ((v & 31) == 31) v = v & ~31 ^ 0x400; else v++;
        dot += 8;
        ppuClock += 8;
        if (dot == 256) incY();
    }

    private void ppuDot() {
        ppuClock++;
        if (++dot > 340) {
            dot = 0;
            if (++sl > 261) sl = 0;
        }
        if (sl < 240 || sl == 261) renderDot();
        else if (sl == 241 && dot == 1) {
            if (!noVbl) { status |= 0x80; updateNmi(); }
            noVbl = false;
            frameDone = true;
        }
        if (vDelay != 0 && --vDelay == 0) {
            v = t;
            if (!renderOn || sl >= 240 && sl != 261) setA12((v & 0x1000) != 0);
        }
    }

    private void renderDot() {
        final int d = dot;
        if (sl == 261) {
            if (d == 1) { status &= 0x1F; updateNmi(); }
            else if (d == 339) {
                odd = !odd;
                if (odd && renderOn) dot = 340;  // odd frames are one dot short
            }
        }
        if (!renderOn) {
            if (sl < 240 && d >= 1 && d <= 256)
                frame[sl * W + d - 1] = palRgb[(v & 0x3F00) == 0x3F00 ? palIndex(v) : 0];
            return;
        }
        if (d >= 2 && d <= 257 || d >= 322 && d <= 337) {
            shifter <<= 4;
            if ((d & 7) == 1)
                shifter |= (EXPAND[bgLo] | EXPAND[bgHi] << 1 | atBits * 0x44444444) & 0xFFFFFFFFL;
        }
        if (d >= 1 && d <= 256) {
            if (sl < 240) pixel(d - 1);
            fetchBg(d);
            if (d == 256) incY();
        } else if (d >= 321 && d <= 336) fetchBg(d);
        else if (d >= 257 && d <= 320) {
            if (d == 257) {
                v = v & ~0x041F | t & 0x041F;
                evalSprites();
            }
            oamAddr = 0;
            int k = d - 257 & 7;
            if (k == 0) setA12(false);
            else if (k == 4) fetchSprite(d - 257 >> 3);
            if (sl == 261 && d >= 280 && d <= 304) v = v & ~0x7BE0 | t & 0x7BE0;
        }
    }

    private void pixel(int px) {
        int bg = 0;
        if ((mask & 8) != 0 && (px >= 8 || (mask & 2) != 0)) bg = (int) (shifter >>> 60 - 4 * fineX) & 15;
        int col = (bg & 3) == 0 ? 0 : bg;
        int sp = sprLine[px];
        if (sp != 0 && (mask & 16) != 0 && (px >= 8 || (mask & 4) != 0)) {
            if (col != 0 && (sp & 0x20) != 0 && px != 255) status |= 0x40;
            if (col == 0 || (sp & 0x10) == 0) col = 16 | sp & 15;
        }
        frame[sl * W + px] = palRgb[col];
    }

    private void fetchBg(int d) {
        switch (d & 7) {
            case 1:
                if (a12) setA12(false);
                break;
            case 2: ntByte = vram[ntIndex(v)] & 0xFF; break;
            case 4:
                atBits = (vram[ntIndex(0x3C0 | v & 0xC00 | v >> 4 & 0x38 | v >> 2 & 7)] & 0xFF) >> (v >> 4 & 4 | v & 2) & 3;
                break;
            case 5: setA12((ctrl & 0x10) != 0); break;
            case 6: bgLo = chrRead((ctrl & 0x10) << 8 | ntByte << 4 | v >> 12 & 7); break;
            case 0:
                bgHi = chrRead((ctrl & 0x10) << 8 | ntByte << 4 | 8 | v >> 12 & 7);
                if ((v & 31) == 31) v = v & ~31 ^ 0x400; else v++;
                break;
            default: break;
        }
    }

    private void incY() {
        if ((v & 0x7000) != 0x7000) { v += 0x1000; return; }
        v &= ~0x7000;
        int row = v >> 5 & 31;
        if (row == 29) { row = 0; v ^= 0x800; }
        else row = row + 1 & 31;
        v = v & ~0x3E0 | row << 5;
    }

    /** Picks the (up to 8) sprites for the next line. */
    private void evalSprites() {
        sprCount = 0;
        java.util.Arrays.fill(sprLine, (byte) 0);
        if (sl == 261) return;
        int h = (ctrl & 0x20) != 0 ? 16 : 8;
        for (int i = 0; i < 256; i += 4) {
            int row = sl - (oam[i] & 0xFF);
            if (row < 0 || row >= h) continue;
            if (sprCount == 8) { status |= 0x20; break; }
            sprIdx[sprCount++] = i;
        }
    }

    private void fetchSprite(int slot) {
        boolean tall = (ctrl & 0x20) != 0;
        if (slot >= sprCount) {                  // empty slots fetch tile $FF
            setA12(tall || (ctrl & 8) != 0);
            return;
        }
        int i = sprIdx[slot], row = sl - (oam[i] & 0xFF), tile = oam[i + 1] & 0xFF, at = oam[i + 2], sx = oam[i + 3] & 0xFF;
        if ((at & 0x80) != 0) row = (tall ? 15 : 7) - row;
        int addr = tall ? (tile & 1) << 12 | (tile & 0xFE | row >> 3) << 4 | row & 7
                        : (ctrl & 8) << 9 | tile << 4 | row & 7;
        setA12((addr & 0x1000) != 0);
        int bits = EXPAND[chrRead(addr)] | EXPAND[chrRead(addr | 8)] << 1;
        int tag = (at & 3) << 2 | (at & 0x20) >> 1 | (i == 0 ? 0x20 : 0);
        for (int k = 0; k < 8 && sx + k < 256; k++) {
            int px = bits >>> ((at & 0x40) != 0 ? k * 4 : 28 - k * 4) & 3;
            if (px != 0 && sprLine[sx + k] == 0) sprLine[sx + k] = (byte) (tag | px);
        }
    }

    // =================================================================== CPU

    private int flags() {
        boolean z = zForce || (zn & 0xFF) == 0, n = nForce || (zn & 0x80) != 0;
        return c | (z ? 2 : 0) | (flagI ? 4 : 0) | (flagD ? 8 : 0) | 0x30 | (flagV ? 0x40 : 0) | (n ? 0x80 : 0);
    }

    private void setFlags(int p) {
        c = p & 1;
        flagI = (p & 4) != 0;
        flagD = (p & 8) != 0;
        flagV = (p & 0x40) != 0;
        setZN((p & 2) != 0, (p & 0x80) != 0);
    }

    private void setZN(boolean z, boolean n) {
        zn = 1;                                  // neither, unless forced
        zForce = z;
        nForce = n;
    }

    private void nz(int r) { zn = r; zForce = nForce = false; }

    private void push(int d) { write(0x100 | s, d); s = s - 1 & 0xFF; }
    private int pull() { s = s + 1 & 0xFF; return read(0x100 | s); }
    private int next() { int r = read(pc); pc = pc + 1 & 0xFFFF; return r; }

    private int absolute() { int lo = next(); return next() << 8 | lo; }
    private int zpX(int i) { int z = next(); read(z); return z + i & 0xFF; }

    /** Indexed address: reads take the extra cycle only when crossing a page, writes always do. */
    private int indexed(int base, int i, boolean always) {
        int ad = base + i & 0xFFFF;
        if (always || ((ad ^ base) & 0xFF00) != 0) read(base & 0xFF00 | ad & 0xFF);
        return ad;
    }

    private int indX() { int z = zpX(x); int lo = read(z); return read(z + 1 & 0xFF) << 8 | lo; }
    private int indY(boolean always) { int z = next(); int lo = read(z); return indexed(read(z + 1 & 0xFF) << 8 | lo, y, always); }

    /** Operand address for the regular opcode groups, by addressing mode bits 2-4. */
    private int address(int op, int index, boolean always) {
        switch (op >> 2 & 7) {
            case 0: return indX();
            case 1: return next();
            case 3: return absolute();
            case 4: return indY(always);
            case 5: return zpX(index);
            case 6: return indexed(absolute(), y, always);
            default: return indexed(absolute(), index, always);
        }
    }

    private void adc(int m) {
        int r = a + m + c;
        flagV = (~(a ^ m) & (a ^ r) & 0x80) != 0;
        c = r >> 8;
        nz(a = r & 0xFF);
    }

    private void cmp(int reg, int m) { c = reg >= m ? 1 : 0; nz(reg - m & 0xFF); }

    private void branch(boolean take) {
        int off = (byte) next();
        if (!take) return;
        // a taken branch that stays in its page does not poll interrupts on its extra cycle
        if (runIrq && !prevRunIrq) runIrq = false;
        read(pc);
        int to = pc + off & 0xFFFF;
        if (((to ^ pc) & 0xFF00) != 0) read(pc & 0xFF00 | to & 0xFF);
        pc = to;
    }

    private int rmw(int kind, int m) {
        int r;
        switch (kind) {
            case 0: c = m >> 7; r = m << 1 & 0xFF; break;                          // ASL
            case 1: r = (m << 1 | c) & 0xFF; c = m >> 7; break;                    // ROL
            case 2: c = m & 1; r = m >> 1; break;                                  // LSR
            case 3: r = m >> 1 | c << 7; c = m & 1; break;                         // ROR
            case 6: r = m - 1 & 0xFF; break;                                       // DEC
            default: r = m + 1 & 0xFF; break;                                      // INC
        }
        nz(r);
        return r;
    }

    private void interrupt(boolean brk) {
        push(pc >> 8);
        push(pc & 0xFF);
        int p = flags();
        if (!brk) p &= ~0x10;
        // an NMI that arrives in time takes over the vector
        push(p);
        boolean nmi = needNmi;
        if (nmi) needNmi = false;
        flagI = true;
        int vec = nmi ? 0xFFFA : 0xFFFE;
        int lo = read(vec);
        pc = read(vec + 1) << 8 | lo;
        if (brk) prevNeedNmi = false;
    }

    void step() {
        int op = next();
        switch (op) {
            // ---- flags, transfers, stack
            case 0x18: read(pc); c = 0; break;
            case 0x38: read(pc); c = 1; break;
            case 0x58: read(pc); flagI = false; break;
            case 0x78: read(pc); flagI = true; break;
            case 0xB8: read(pc); flagV = false; break;
            case 0xD8: read(pc); flagD = false; break;
            case 0xF8: read(pc); flagD = true; break;
            case 0xEA: read(pc); break;
            case 0xAA: read(pc); nz(x = a); break;
            case 0x8A: read(pc); nz(a = x); break;
            case 0xA8: read(pc); nz(y = a); break;
            case 0x98: read(pc); nz(a = y); break;
            case 0xBA: read(pc); nz(x = s); break;
            case 0x9A: read(pc); s = x; break;
            case 0xE8: read(pc); nz(x = x + 1 & 0xFF); break;
            case 0xCA: read(pc); nz(x = x - 1 & 0xFF); break;
            case 0xC8: read(pc); nz(y = y + 1 & 0xFF); break;
            case 0x88: read(pc); nz(y = y - 1 & 0xFF); break;
            case 0x48: read(pc); push(a); break;
            case 0x08: read(pc); push(flags()); break;
            case 0x68: read(pc); read(0x100 | s); nz(a = pull()); break;
            case 0x28: read(pc); read(0x100 | s); setFlags(pull()); break;
            // ---- jumps
            case 0x4C: pc = absolute(); break;
            case 0x6C: {
                int p = absolute(), lo = read(p);
                pc = read(p & 0xFF00 | p + 1 & 0xFF) << 8 | lo;
                break;
            }
            case 0x20: {
                int lo = next();
                read(0x100 | s);
                push(pc >> 8);
                push(pc & 0xFF);
                pc = read(pc) << 8 | lo;
                break;
            }
            case 0x60: {
                read(pc);
                read(0x100 | s);
                int lo = pull();
                pc = pull() << 8 | lo;
                next();
                break;
            }
            case 0x40: {
                read(pc);
                read(0x100 | s);
                setFlags(pull());
                int lo = pull();
                pc = pull() << 8 | lo;
                break;
            }
            case 0x00: next(); interrupt(true); break;
            // ---- branches
            case 0x10: branch(!(nForce || (zn & 0x80) != 0)); break;
            case 0x30: branch(nForce || (zn & 0x80) != 0); break;
            case 0x50: branch(!flagV); break;
            case 0x70: branch(flagV); break;
            case 0x90: branch(c == 0); break;
            case 0xB0: branch(c != 0); break;
            case 0xD0: branch(!(zForce || (zn & 0xFF) == 0)); break;
            case 0xF0: branch(zForce || (zn & 0xFF) == 0); break;
            // ---- accumulator
            case 0xA9: nz(a = next()); break;
            case 0xA1: case 0xA5: case 0xAD: case 0xB1: case 0xB5: case 0xB9: case 0xBD:
                nz(a = read(address(op, x, false))); break;
            case 0x81: case 0x85: case 0x8D: case 0x91: case 0x95: case 0x99: case 0x9D:
                write(address(op, x, true), a); break;
            case 0x09: nz(a |= next()); break;
            case 0x01: case 0x05: case 0x0D: case 0x11: case 0x15: case 0x19: case 0x1D:
                nz(a |= read(address(op, x, false))); break;
            case 0x29: nz(a &= next()); break;
            case 0x21: case 0x25: case 0x2D: case 0x31: case 0x35: case 0x39: case 0x3D:
                nz(a &= read(address(op, x, false))); break;
            case 0x49: nz(a ^= next()); break;
            case 0x41: case 0x45: case 0x4D: case 0x51: case 0x55: case 0x59: case 0x5D:
                nz(a ^= read(address(op, x, false))); break;
            case 0x69: adc(next()); break;
            case 0x61: case 0x65: case 0x6D: case 0x71: case 0x75: case 0x79: case 0x7D:
                adc(read(address(op, x, false))); break;
            case 0xE9: adc(next() ^ 0xFF); break;
            case 0xE1: case 0xE5: case 0xED: case 0xF1: case 0xF5: case 0xF9: case 0xFD:
                adc(read(address(op, x, false)) ^ 0xFF); break;
            case 0xC9: cmp(a, next()); break;
            case 0xC1: case 0xC5: case 0xCD: case 0xD1: case 0xD5: case 0xD9: case 0xDD:
                cmp(a, read(address(op, x, false))); break;
            // ---- X, Y
            case 0xA2: nz(x = next()); break;
            case 0xA6: case 0xAE: case 0xB6: case 0xBE: nz(x = read(address(op, y, false))); break;
            case 0x86: case 0x8E: case 0x96: write(address(op, y, true), x); break;
            case 0xA0: nz(y = next()); break;
            case 0xA4: case 0xAC: case 0xB4: case 0xBC: nz(y = read(address(op, x, false))); break;
            case 0x84: case 0x8C: case 0x94: write(address(op, x, true), y); break;
            case 0xE0: cmp(x, next()); break;
            case 0xE4: case 0xEC: cmp(x, read(address(op, x, false))); break;
            case 0xC0: cmp(y, next()); break;
            case 0xC4: case 0xCC: cmp(y, read(address(op, x, false))); break;
            case 0x24: case 0x2C: {
                int m = read(address(op, x, false));
                flagV = (m & 0x40) != 0;
                setZN((a & m) == 0, (m & 0x80) != 0);
                break;
            }
            // ---- shifts, INC, DEC
            case 0x0A: case 0x2A: case 0x4A: case 0x6A: read(pc); a = rmw(op >> 5, a); break;
            case 0x06: case 0x0E: case 0x16: case 0x1E:
            case 0x26: case 0x2E: case 0x36: case 0x3E:
            case 0x46: case 0x4E: case 0x56: case 0x5E:
            case 0x66: case 0x6E: case 0x76: case 0x7E:
            case 0xC6: case 0xCE: case 0xD6: case 0xDE:
            case 0xE6: case 0xEE: case 0xF6: case 0xFE: {
                int ad = address(op, x, true), m = read(ad);
                write(ad, m);
                write(ad, rmw(op >> 5, m));
                break;
            }
            default: badOps++; read(pc); break;
        }
        if (prevNeedNmi || prevRunIrq) {
            read(pc);
            read(pc);
            interrupt(false);
        }
    }

    // =================================================================== APU

    private static final class Apu {
        private static final int[] LEN = {10, 254, 20, 2, 40, 4, 80, 6, 160, 8, 60, 10, 14, 12, 26, 14,
                                          12, 16, 24, 18, 48, 20, 96, 22, 192, 24, 72, 26, 16, 28, 32, 30};
        private static final int[] DUTY = {0x02, 0x06, 0x1E, 0xF9};   // bit n = output at step n
        private static final int[] NOISE = {4, 8, 16, 32, 64, 96, 128, 160, 202, 254, 380, 508, 762, 1016, 2034, 4068};
        private static final float[] PULSE_MIX = new float[31], TND_MIX = new float[16 * 3 + 16 * 2];
        static {
            for (int i = 1; i < PULSE_MIX.length; i++) PULSE_MIX[i] = (float) (95.52 / (8128.0 / i + 100));
            for (int i = 1; i < TND_MIX.length; i++) TND_MIX[i] = (float) (163.67 / (24329.0 / i + 100));
        }

        // channels: 0, 1 pulse; 2 triangle; 3 noise
        final int[] reg = new int[16], timer = new int[4], period = new int[4], len = new int[4], seq = new int[4];
        final int[] envDiv = new int[4], envVol = new int[4], sweepDiv = new int[2];
        final boolean[] envStart = new boolean[4], sweepReload = new boolean[2];
        int enable, linear, lfsr = 1, frameCyc, triOut;
        boolean linearReload, fiveStep;
        long now;
        double cyclesPerSample = CPU_HZ / 48000, nextSample = CPU_HZ / 48000;
        float acc, hpIn, hpOut, lp;
        int accN;
        final short[] out = new short[8192];
        int outLen;

        void reset() {
            java.util.Arrays.fill(reg, 0);
            java.util.Arrays.fill(len, 0);
            enable = 0;
        }

        int status() { return (len[0] > 0 ? 1 : 0) | (len[1] > 0 ? 2 : 0) | (len[2] > 0 ? 4 : 0) | (len[3] > 0 ? 8 : 0); }

        void write(int r, int d) {
            if (r < 16) {
                reg[r] = d;
                int ch = r >> 2;
                switch (r & 3) {
                    case 1: if (ch < 2) sweepReload[ch] = true; break;
                    case 2:
                        if (ch == 3) period[3] = NOISE[d & 15];
                        else period[ch] = period[ch] & 0x700 | d;
                        break;
                    case 3:
                        if (ch != 3) period[ch] = period[ch] & 0xFF | (d & 7) << 8;
                        if ((enable >> ch & 1) != 0) len[ch] = LEN[d >> 3];
                        envStart[ch] = true;
                        if (ch < 2) seq[ch] = 0;
                        if (ch == 2) linearReload = true;
                        break;
                    default: break;
                }
            } else if (r == 0x15) {
                enable = d;
                for (int i = 0; i < 4; i++) if ((d >> i & 1) == 0) len[i] = 0;
            } else if (r == 0x17) {
                fiveStep = (d & 0x80) != 0;
                frameCyc = 0;
                if (fiveStep) { quarter(); half(); }
            }
        }

        private void quarter() {
            for (int i = 0; i < 4; i++) {
                if (i == 2) continue;
                int r = reg[i * 4];
                if (envStart[i]) { envStart[i] = false; envVol[i] = 15; envDiv[i] = r & 15; }
                else if (envDiv[i]-- == 0) {
                    envDiv[i] = r & 15;
                    if (envVol[i] > 0) envVol[i]--; else if ((r & 0x20) != 0) envVol[i] = 15;
                }
            }
            if (linearReload) linear = reg[8] & 0x7F; else if (linear > 0) linear--;
            if ((reg[8] & 0x80) == 0) linearReload = false;
        }

        private int sweepTarget(int i) {
            int ch = period[i] >> (reg[i * 4 + 1] & 7);
            if ((reg[i * 4 + 1] & 8) == 0) return period[i] + ch;
            return Math.max(0, period[i] - ch - (i == 0 ? 1 : 0));
        }

        private void half() {
            for (int i = 0; i < 4; i++) if (len[i] > 0 && (reg[i * 4] & (i == 2 ? 0x80 : 0x20)) == 0) len[i]--;
            for (int i = 0; i < 2; i++) {
                int r = reg[i * 4 + 1], target = sweepTarget(i);
                if (sweepDiv[i] == 0 && (r & 0x80) != 0 && (r & 7) != 0 && period[i] >= 8 && target <= 0x7FF) period[i] = target;
                if (sweepDiv[i] == 0 || sweepReload[i]) { sweepDiv[i] = r >> 4 & 7; sweepReload[i] = false; }
                else sweepDiv[i]--;
            }
        }

        private int volume(int i) {
            if (len[i] == 0) return 0;
            if (i < 2 && (period[i] < 8 || sweepTarget(i) > 0x7FF)) return 0;
            return (reg[i * 4] & 0x10) != 0 ? reg[i * 4] & 15 : envVol[i];
        }

        /** Runs the sound chip up to the given CPU cycle; registers are constant in between. */
        void catchUp(long to) {
            int v0 = volume(0), v1 = volume(1), v3 = volume(3);
            int d0 = DUTY[reg[0] >> 6], d1 = DUTY[reg[4] >> 6];
            while (now < to) {
                now++;
                frameCyc++;
                int f = frameCyc;
                boolean q = f == 7457 || f == 14913 || f == 22371 || f == (fiveStep ? 37281 : 29829);
                if (q) {
                    quarter();
                    if (f != 7457 && f != 22371) half();
                    v0 = volume(0); v1 = volume(1); v3 = volume(3);
                }
                if (f == (fiveStep ? 37282 : 29830)) frameCyc = 0;
                if ((now & 1) == 0) {
                    if (--timer[0] < 0) { timer[0] = period[0]; seq[0] = seq[0] + 1 & 7; }
                    if (--timer[1] < 0) { timer[1] = period[1]; seq[1] = seq[1] + 1 & 7; }
                }
                if (--timer[2] < 0) {
                    timer[2] = period[2];
                    // ultrasonic periods are held still instead of buzzing
                    if (len[2] > 0 && linear > 0 && period[2] >= 2) {
                        seq[2] = seq[2] + 1 & 31;
                        triOut = seq[2] < 16 ? 15 - seq[2] : seq[2] - 16;
                    }
                }
                if (--timer[3] <= 0) {
                    timer[3] = period[3];
                    int fb = (lfsr ^ lfsr >> ((reg[14] & 0x80) != 0 ? 6 : 1)) & 1;
                    lfsr = lfsr >> 1 | fb << 14;
                }
                int p = (d0 >> seq[0] & 1) * v0 + (d1 >> seq[1] & 1) * v1;
                acc += PULSE_MIX[p] + TND_MIX[3 * triOut + ((lfsr & 1) == 0 ? 2 * v3 : 0)];
                accN++;
                if (--nextSample <= 0) {
                    nextSample += cyclesPerSample;
                    float in = acc / accN;
                    acc = 0;
                    accN = 0;
                    hpOut = 0.995f * (hpOut + in - hpIn);   // about 38 Hz: removes DC
                    hpIn = in;
                    lp += 0.8f * (hpOut - lp);
                    int smp = (int) (lp * 40000);
                    if (outLen < out.length) out[outLen++] = (short) Math.max(-32768, Math.min(32767, smp));
                }
            }
        }
    }

    private static final int[] RGB = {
        0x666666, 0x002A88, 0x1412A7, 0x3B00A4, 0x5C007E, 0x6E0040, 0x6C0600, 0x561D00, 0x333500, 0x0B4800, 0x005200, 0x004F08, 0x00404D, 0, 0, 0,
        0xADADAD, 0x155FD9, 0x4240FF, 0x7527FE, 0xA01ACC, 0xB71E7B, 0xB53120, 0x994E00, 0x6B6D00, 0x388700, 0x0C9300, 0x008F32, 0x007C8D, 0, 0, 0,
        0xFFFEFF, 0x64B0FF, 0x9290FF, 0xC676FF, 0xF36AFF, 0xFE6ECC, 0xFE8170, 0xEA9E22, 0xBCBE00, 0x88D800, 0x5CE430, 0x45E082, 0x48CDDE, 0x4F4F4F, 0, 0,
        0xFFFEFF, 0xC0DFFF, 0xD3D2FF, 0xE8C8FF, 0xFBC2FF, 0xFEC4EA, 0xFECCC5, 0xF7D8A5, 0xE4E594, 0xCFEF96, 0xBDF4AB, 0xB3F3CC, 0xB5EBF2, 0xB8B8B8, 0, 0};
}

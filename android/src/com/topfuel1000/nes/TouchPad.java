package com.topfuel1000.nes;

import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.view.MotionEvent;

/** On-screen controls: layout, multi-touch and drawing. */
final class TouchPad {
    private static final int MENU = 1 << 8;
    private static final int DPAD = Nes.UP | Nes.DOWN | Nes.LEFT | Nes.RIGHT;

    private static final class Button {
        final int bits;
        final String label, hint;
        float x, y, r;
        Button(int bits, String label, String hint) { this.bits = bits; this.label = label; this.hint = hint; }
    }

    private final Button btnA = new Button(Nes.A, "A", "GAS");
    private final Button btnB = new Button(Nes.B, "B", "BRAKE");
    private final Button btnAB = new Button(Nes.A | Nes.B, "A+B", "BURNOUT");
    private final Button btnSelect = new Button(Nes.SELECT, "SELECT", "CHUTE");
    private final Button btnStart = new Button(Nes.START, "START", null);
    private final Button btnMenu = new Button(MENU, "MENU", null);
    private final Button[] buttons = {btnA, btnB, btnAB, btnSelect, btnStart, btnMenu};
    private float padX, padY, padR;
    private int dpadPointer = -1;
    private boolean menuDown;
    private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG), line = new Paint(Paint.ANTI_ALIAS_FLAG), text = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path cross = new Path();

    /** Where the picture goes. */
    final RectF screen = new RectF();
    /** NES buttons held on the touch screen. */
    volatile int held;

    TouchPad() {
        line.setStyle(Paint.Style.STROKE);
        text.setTextAlign(Paint.Align.CENTER);
        text.setTypeface(Typeface.DEFAULT_BOLD);
    }

    synchronized void layout(int w, int h, float dp, int size) {
        float aspect = Nes.W * 8f / 7f / Nes.H;  // NES pixels are 8:7
        float k = size == 0 ? 0.82f : size == 1 ? 1f : 1.2f;
        float r = Math.min(36 * dp, Math.min(w, h) * 0.105f) * k;
        float m = 18 * dp;
        line.setStrokeWidth(1.5f * dp);
        padR = r * 2.05f;
        btnA.r = btnB.r = r;
        btnAB.r = r * 0.8f;
        btnSelect.r = btnStart.r = r * 0.72f;
        btnMenu.r = r * 0.55f;
        if (w > h) {
            float sw = Math.min(w, h * aspect), sh = sw / aspect;
            screen.set((w - sw) / 2, (h - sh) / 2, (w + sw) / 2, (h + sh) / 2);
            float side = (w - sw) / 2;
            // centred in the black side bars when they are wide enough
            padX = Math.max(padR + m, side / 2);
            padY = h - padR - m;
            float cx = w - Math.max(2.2f * r + m, side / 2);
            btnB.x = cx - r * 1.12f; btnB.y = h - r * 1.25f - m;
            btnA.x = cx + r * 1.12f; btnA.y = h - r * 1.95f - m;
            btnAB.x = cx - r * 0.95f; btnAB.y = btnB.y - r * 2.15f;
            btnSelect.x = cx; btnSelect.y = m + btnSelect.r;
            btnStart.x = padX; btnStart.y = m + btnStart.r;
            btnMenu.x = m + btnMenu.r; btnMenu.y = m + btnMenu.r;
            // keep MENU and START apart in a narrow bar
            float gap = btnMenu.r + btnStart.r + 6 * dp;
            if (btnStart.x - btnMenu.x < gap) btnStart.x = btnMenu.x + gap;
        } else {
            float sh = Math.min(w / aspect, h * 0.55f), sw = sh * aspect, top = Math.min(h * 0.08f, (h - sh) * 0.2f);
            screen.set((w - sw) / 2, top, (w + sw) / 2, top + sh);
            float mid = Math.max(screen.bottom + padR + 3.4f * btnSelect.r, screen.bottom + (h - screen.bottom) * 0.52f);
            padX = padR + m;
            padY = mid;
            btnA.x = w - r - m; btnA.y = mid - r * 0.4f;
            btnB.x = btnA.x - r * 2.2f; btnB.y = mid + r * 0.6f;
            btnAB.x = btnB.x + r * 0.1f; btnAB.y = btnB.y - r * 2.1f;
            btnSelect.y = btnStart.y = Math.min(h - m - btnSelect.r, mid + padR + btnSelect.r + m);
            btnSelect.x = w / 2f - btnSelect.r * 1.4f;
            btnStart.x = w / 2f + btnSelect.r * 1.4f;
            btnMenu.x = w - m - btnMenu.r;
            btnMenu.y = btnStart.y;
        }
        float t = padR * 0.32f, e = padR;
        cross.reset();
        cross.addRoundRect(new RectF(padX - e, padY - t, padX + e, padY + t), t * 0.4f, t * 0.4f, Path.Direction.CW);
        Path up = new Path();
        up.addRoundRect(new RectF(padX - t, padY - e, padX + t, padY + e), t * 0.4f, t * 0.4f, Path.Direction.CW);
        cross.op(up, Path.Op.UNION);
    }

    /** Tracks a touch; returns true if MENU was tapped. */
    synchronized boolean touch(MotionEvent e) {
        int action = e.getActionMasked(), idx = e.getActionIndex();
        if (action == MotionEvent.ACTION_CANCEL) { release(); return false; }
        if (action == MotionEvent.ACTION_DOWN || action == MotionEvent.ACTION_POINTER_DOWN) {
            float dx = e.getX(idx) - padX, dy = e.getY(idx) - padY;
            if (dpadPointer < 0 && button(e.getX(idx), e.getY(idx)) == null && dx * dx + dy * dy < padR * padR * 1.8f) dpadPointer = e.getPointerId(idx);
        }
        boolean up = action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_POINTER_UP;
        int bits = 0;
        for (int i = 0; i < e.getPointerCount(); i++) {
            if (up && i == idx) continue;
            float px = e.getX(i), py = e.getY(i);
            // a thumb that started on the D-pad keeps steering even if it slides off
            if (e.getPointerId(i) == dpadPointer) { bits |= direction(px - padX, py - padY); continue; }
            Button b = button(px, py);
            if (b != null) bits |= b.bits;
        }
        if (up && e.getPointerId(idx) == dpadPointer) dpadPointer = -1;
        boolean menuNow = (bits & MENU) != 0;
        boolean tapped = up && menuDown && !menuNow && button(e.getX(idx), e.getY(idx)) == btnMenu;
        menuDown = menuNow;
        held = bits & 0xFF;
        return tapped;
    }

    synchronized void release() { held = 0; dpadPointer = -1; menuDown = false; }

    private int direction(float dx, float dy) {
        float ax = Math.abs(dx), ay = Math.abs(dy), dead = padR * 0.18f;
        if (ax < dead && ay < dead) return 0;
        int b = 0;
        if (ax > ay * 0.6f) b |= dx < 0 ? Nes.LEFT : Nes.RIGHT;
        if (ay > ax * 0.6f) b |= dy < 0 ? Nes.UP : Nes.DOWN;
        return b;
    }

    /** The button nearest to a point, if it is close enough to count. */
    private Button button(float px, float py) {
        Button best = null;
        float bestD = 1.35f;
        for (Button b : buttons) {
            float d = (float) Math.hypot(px - b.x, py - b.y) / b.r;
            if (d < bestD) { bestD = d; best = b; }
        }
        return best;
    }

    synchronized void draw(Canvas c) {
        int now = held;
        fill.setColor(0x38FFFFFF);
        line.setColor(0x80FFFFFF);
        c.drawPath(cross, fill);
        c.drawPath(cross, line);
        arrow(c, now, Nes.LEFT, -1, 0);
        arrow(c, now, Nes.RIGHT, 1, 0);
        arrow(c, now, Nes.UP, 0, -1);
        arrow(c, now, Nes.DOWN, 0, 1);
        for (Button b : buttons) {
            boolean on = b == btnMenu ? menuDown : b == btnAB ? (now & b.bits) == b.bits : (now & b.bits) != 0;
            boolean red = (b.bits & (Nes.A | Nes.B)) != 0;
            fill.setColor(red ? (on ? 0xE0E03020 : 0x70C02818) : (on ? 0xB0FFFFFF : 0x38FFFFFF));
            c.drawCircle(b.x, b.y, b.r, fill);
            c.drawCircle(b.x, b.y, b.r, line);
            text.setColor(Color.WHITE);
            text.setTextSize(b.r * (b.label.length() == 1 ? 0.95f : b.label.length() == 3 ? 0.62f : 0.42f));
            float base = b.y + text.getTextSize() * 0.36f - (b.hint != null ? b.r * 0.16f : 0);
            c.drawText(b.label, b.x, base, text);
            if (b.hint != null) {
                text.setColor(0xC0FFFFFF);
                text.setTextSize(b.r * 0.3f);
                c.drawText(b.hint, b.x, b.y + b.r * 0.62f, text);
            }
        }
    }

    private void arrow(Canvas c, int now, int bit, int ux, int uy) {
        fill.setColor((now & bit) != 0 ? 0xFFFFFFFF : 0x70FFFFFF);
        float s = padR * 0.16f, cx = padX + ux * padR * 0.72f, cy = padY + uy * padR * 0.72f;
        Path p = new Path();
        p.moveTo(cx + ux * s, cy + uy * s);
        p.lineTo(cx - ux * s * 0.6f + uy * s, cy - uy * s * 0.6f + ux * s);
        p.lineTo(cx - ux * s * 0.6f - uy * s, cy - uy * s * 0.6f - ux * s);
        p.close();
        c.drawPath(p, fill);
    }
}

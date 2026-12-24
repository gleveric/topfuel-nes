package com.topfuel1000.nes;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.media.AudioManager;
import android.os.Handler;
import android.os.HandlerThread;
import android.util.Log;
import android.view.Choreographer;
import android.view.HapticFeedbackConstants;
import android.view.MotionEvent;
import android.view.Surface;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.WindowManager;

/** The game screen: runs the emulator in step with the display on its own thread, and draws it. */
final class GameView extends SurfaceView implements SurfaceHolder.Callback, Choreographer.FrameCallback {
    interface Listener { void onMenu(); }

    private static final String TAG = "TopFuel";
    private final Nes nes;
    private final Prefs prefs;
    private final Saves saves;
    private final Pads pads;
    private final Listener listener;
    private final TouchPad touch = new TouchPad();
    private final Handler game;
    private final HandlerThread thread;
    private final Object surfaceLock = new Object();
    private boolean surfaceReady;                // guarded by surfaceLock
    private volatile boolean showTouch = true;

    // game thread only
    private boolean running;
    private Choreographer choreographer;
    private Sound sound;
    private final short[] samples = new short[8192];
    private final Bitmap[] bitmaps = new Bitmap[3];
    private int bitmap, dirtyFrames;
    private double nextFrame;
    private final Paint paint = new Paint();

    GameView(Context c, Nes nes, Prefs prefs, Saves saves, Pads pads, Listener listener) {
        super(c);
        this.nes = nes;
        this.prefs = prefs;
        this.saves = saves;
        this.pads = pads;
        this.listener = listener;
        for (int i = 0; i < bitmaps.length; i++) bitmaps[i] = Bitmap.createBitmap(Nes.W, Nes.H, Bitmap.Config.ARGB_8888);
        paint.setFilterBitmap(false);
        setKeepScreenOn(true);
        setFocusable(true);
        // Android 8+ tints the focused view when a controller is used, which would wash out the picture
        try { android.view.View.class.getMethod("setDefaultFocusHighlightEnabled", boolean.class).invoke(this, false); }
        catch (Exception e) { /* older Android: no tint */ }
        getHolder().addCallback(this);
        thread = new HandlerThread("game", android.os.Process.THREAD_PRIORITY_DISPLAY);
        thread.start();
        game = new Handler(thread.getLooper());
    }

    // ---- control (UI thread)

    void resumeGame() {
        touch.release();
        game.post(new Runnable() { @Override public void run() {
            if (running) return;
            running = true;
            nextFrame = 0;
            openSound();
            choreographer = Choreographer.getInstance();
            choreographer.postFrameCallback(GameView.this);
        }});
    }

    /** Stops the game; when this returns, everything worth keeping is on disk. */
    void pauseGame() {
        touch.release();
        pads.release();
        runAndWait(new Runnable() { @Override public void run() {
            if (running) {
                running = false;
                choreographer.removeFrameCallback(GameView.this);
            }
            closeSound();
            saves.writeBattery(nes);
            saves.writeState(nes);
        }});
    }

    void resetConsole() {
        runAndWait(new Runnable() { @Override public void run() { nes.reset(); } });
    }

    void destroy() { thread.quitSafely(); }

    void relayout() {
        if (getWidth() > 0) touch.layout(getWidth(), getHeight(), getResources().getDisplayMetrics().density, prefs.size);
        redraw();
    }

    /** Hides the touch buttons while a controller is in use. Touching the screen brings them back. */
    void showTouch(boolean show) {
        if (showTouch != show) { showTouch = show; redraw(); }
    }

    private void redraw() { game.post(new Runnable() { @Override public void run() { draw(); } }); }

    private void runAndWait(final Runnable r) {
        final java.util.concurrent.CountDownLatch done = new java.util.concurrent.CountDownLatch(1);
        game.post(new Runnable() { @Override public void run() { try { r.run(); } finally { done.countDown(); } } });
        try { done.await(3, java.util.concurrent.TimeUnit.SECONDS); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
    }

    @Override public boolean onTouchEvent(MotionEvent e) {
        if (!showTouch) { showTouch = true; }    // first touch after using a controller brings the buttons back
        int before = touch.held;
        boolean menu = touch.touch(e);
        if (prefs.vibrate && (touch.held & ~before) != 0) performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY);
        if (menu) listener.onMenu();
        return true;
    }

    // ---- surface

    @Override public void surfaceCreated(SurfaceHolder h) { }

    @Override public void surfaceChanged(SurfaceHolder h, int format, int w, int hgt) {
        synchronized (surfaceLock) { surfaceReady = true; }
        relayout();
    }

    @Override public void surfaceDestroyed(SurfaceHolder h) {
        synchronized (surfaceLock) { surfaceReady = false; }   // waits for a draw in progress
    }

    // ---- game thread

    @Override public void doFrame(long now) {
        if (!running) return;
        choreographer.postFrameCallback(this);
        double hz = ((WindowManager) getContext().getSystemService(Context.WINDOW_SERVICE)).getDefaultDisplay().getRefreshRate();
        if (hz < 20) hz = 60;
        // lock to the display when it is a near multiple of the NES rate, for perfectly even motion
        long k = Math.max(1, Math.round(hz / Nes.FPS));
        double fps = Math.abs(hz / k / Nes.FPS - 1) < 0.015 ? hz / k : Nes.FPS;
        double step = 1e9 / fps;
        if (nextFrame == 0 || now - nextFrame > 1e8) nextFrame = now;
        int ran = 0;
        while (ran < 3 && now >= nextFrame - 5e8 / hz) {
            nextFrame += step;
            ran++;
            if (sound != null) nes.setSampleRate(sound.sourceRate(fps));
            nes.runFrame(touch.held | pads.player(0), pads.player(1));
            int n = nes.takeSamples(samples);
            if (sound != null) sound.write(samples, n);
        }
        if (ran == 0) return;
        draw();
        if (prefs.sound != (sound != null)) { if (prefs.sound) openSound(); else closeSound(); }
        // write battery RAM once the game has finished changing it
        if (nes.sramDirty) { nes.sramDirty = false; dirtyFrames = 30; }
        else if (dirtyFrames > 0 && --dirtyFrames == 0) saves.writeBattery(nes);
    }

    private void openSound() {
        if (sound != null || !prefs.sound) return;
        try {
            int rate = 48000;
            String s = ((AudioManager) getContext().getSystemService(Context.AUDIO_SERVICE)).getProperty(AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE);
            if (s != null) rate = Integer.parseInt(s);
            sound = new Sound(rate);
        } catch (RuntimeException e) {
            Log.w(TAG, "playing without sound", e);
            prefs.sound = false;
        }
    }

    private void closeSound() {
        if (sound != null) sound.close();
        sound = null;
    }

    private void draw() {
        synchronized (surfaceLock) {
            if (!surfaceReady) return;
            Surface s = getHolder().getSurface();
            if (!s.isValid()) return;
            Canvas c = null;
            try {
                c = s.lockHardwareCanvas();
                bitmap = (bitmap + 1) % bitmaps.length;
                Bitmap b = bitmaps[bitmap];
                b.setPixels(nes.frame, 0, Nes.W, 0, 0, Nes.W, Nes.H);
                c.drawColor(Color.BLACK);
                c.drawBitmap(b, null, touch.screen, paint);
                if (showTouch) touch.draw(c);
            } catch (RuntimeException e) {
                Log.w(TAG, "frame not drawn", e);
            } finally {
                if (c != null) s.unlockCanvasAndPost(c);
            }
        }
    }
}

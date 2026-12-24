package com.topfuel1000.nes;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Context;
import android.content.DialogInterface;
import android.hardware.input.InputManager;
import android.os.Bundle;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.WindowManager;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;

public final class MainActivity extends Activity implements GameView.Listener, InputManager.InputDeviceListener {
    private Prefs prefs;
    private Pads pads;
    private GameView view;
    private AlertDialog menu;
    private boolean resumed, askToContinue, padConnected;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        prefs = new Prefs(this);
        pads = new Pads(prefs);
        Saves saves = new Saves(getFilesDir());
        Nes nes = new Nes(readRom());
        // carry on from where the app was last left; with no snapshot, start at the title screen
        if (saves.loadState(nes)) {
            askToContinue = true;
            nes.runFrame(0, 0);                  // redraw the picture to show behind the menu
            nes.takeSamples(new short[8192]);
        } else { saves.loadBattery(nes); nes.reset(); }
        view = new GameView(this, nes, prefs, saves, pads, this);
        WindowManager.LayoutParams lp = getWindow().getAttributes();
        lp.preferredRefreshRate = 60;
        getWindow().setAttributes(lp);
        setContentView(view);
        view.requestFocus();
        ((InputManager) getSystemService(Context.INPUT_SERVICE)).registerInputDeviceListener(this, null);
        checkControllers();
    }

    // ---- controllers coming and going

    @Override public void onInputDeviceAdded(int id) { checkControllers(); }
    @Override public void onInputDeviceChanged(int id) { checkControllers(); }
    @Override public void onInputDeviceRemoved(int id) { checkControllers(); }

    private void checkControllers() {
        boolean now = Pads.connected();
        if (now == padConnected) return;
        padConnected = now;
        view.showTouch(!now);
        if (!now) onMenu();                      // lost mid-race (flat battery): pause
    }

    private byte[] readRom() {
        try {
            InputStream in = getAssets().open("topfuel.nes");
            try {
                ByteArrayOutputStream out = new ByteArrayOutputStream();
                byte[] buf = new byte[65536];
                for (int n; (n = in.read(buf)) > 0; ) out.write(buf, 0, n);
                return out.toByteArray();
            } finally { in.close(); }
        } catch (IOException e) { throw new IllegalStateException("the APK has no ROM", e); }
    }

    @Override protected void onResume() {
        super.onResume();
        resumed = true;
        if (askToContinue) showMenu(); else view.resumeGame();
    }

    @Override protected void onPause() {
        resumed = false;
        askToContinue = true;                    // come back to the menu, not into a moving race
        view.pauseGame();
        super.onPause();
    }

    @Override protected void onDestroy() {
        ((InputManager) getSystemService(Context.INPUT_SERVICE)).unregisterInputDeviceListener(this);
        if (menu != null) menu.dismiss();
        view.destroy();
        super.onDestroy();
    }

    @Override public void onWindowFocusChanged(boolean focus) {
        super.onWindowFocusChanged(focus);
        if (focus) hideBars();
    }

    @SuppressWarnings("deprecation")
    private void hideBars() {
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
            | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
    }

    @Override public boolean dispatchKeyEvent(KeyEvent e) {
        if (pads.key(e)) {
            if (Pads.isController(e.getSource())) view.showTouch(false);
            return true;
        }
        return super.dispatchKeyEvent(e);
    }

    @Override public boolean dispatchGenericMotionEvent(MotionEvent e) {
        if (pads.motion(e)) { view.showTouch(false); return true; }
        return super.dispatchGenericMotionEvent(e);
    }

    @Override public void onBackPressed() { onMenu(); }

    // ---- menu

    @Override public void onMenu() {
        if (!resumed) return;
        view.pauseGame();
        showMenu();
    }

    private void showMenu() {
        if (menu != null && menu.isShowing()) return;
        askToContinue = false;
        String[] sizes = {"small", "medium", "large"};
        final String[] items = {
            "Resume",
            "Sound: " + (prefs.sound ? "on" : "off"),
            "Touch button size: " + sizes[prefs.size],
            "Vibration: " + (prefs.vibrate ? "on" : "off"),
            "First controller plays as: player " + (prefs.firstPadIsP2 ? "2" : "1"),
            "Reset to title screen",
            "Quit"};
        final int[] chosen = {0};
        menu = new AlertDialog.Builder(this).setTitle(R.string.app_name)
            .setItems(items, new DialogInterface.OnClickListener() {
                @Override public void onClick(DialogInterface d, int which) { chosen[0] = which; }
            }).create();
        menu.setOnKeyListener(new DialogInterface.OnKeyListener() {
            @Override public boolean onKey(DialogInterface d, int code, KeyEvent e) {
                if (code != KeyEvent.KEYCODE_BUTTON_START) return false;
                if (e.getAction() == KeyEvent.ACTION_UP) d.dismiss();   // Start resumes, as on the console
                return true;
            }
        });
        menu.setOnDismissListener(new DialogInterface.OnDismissListener() {
            @Override public void onDismiss(DialogInterface d) {
                menu = null;
                if (isFinishing() || !resumed) return;
                choose(chosen[0]);
            }
        });
        menu.show();
    }

    private void choose(int item) {
        switch (item) {
            case 1: prefs.sound = !prefs.sound; break;
            case 2: prefs.size = (prefs.size + 1) % 3; view.relayout(); break;
            case 3: prefs.vibrate = !prefs.vibrate; break;
            case 4: prefs.firstPadIsP2 = !prefs.firstPadIsP2; break;
            case 5: view.resetConsole(); view.resumeGame(); return;
            case 6: finish(); return;
            default: view.resumeGame(); return;
        }
        prefs.save();
        showMenu();                              // a setting changed: stay in the menu
    }
}

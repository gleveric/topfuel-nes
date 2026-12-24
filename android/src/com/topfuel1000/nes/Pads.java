package com.topfuel1000.nes;

import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.MotionEvent;
import java.util.ArrayList;
import java.util.List;

/** Bluetooth / USB controllers and keyboards. The first two controllers used are the two players. */
final class Pads {
    private final Prefs prefs;
    private final List<Integer> devices = new ArrayList<Integer>();
    private final int[] keys = new int[2], axes = new int[2];
    private volatile int p1, p2;

    Pads(Prefs prefs) { this.prefs = prefs; }

    int player(int i) { return i == 0 ? p1 : p2; }

    void release() {
        keys[0] = keys[1] = axes[0] = axes[1] = 0;
        p1 = p2 = 0;
    }

    static boolean isController(int source) {
        return (source & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD
            || (source & InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK;
    }

    /** True if a real controller is connected; some phones list sensors as gamepads, with no A button. */
    static boolean connected() {
        for (int id : InputDevice.getDeviceIds()) {
            InputDevice d = InputDevice.getDevice(id);
            if (d != null && !d.isVirtual() && isController(d.getSources()) && d.hasKeys(KeyEvent.KEYCODE_BUTTON_A)[0]) return true;
        }
        return false;
    }

    private int playerOf(int device, boolean controller) {
        if (!controller) return 0;
        // forget controllers that were unplugged, so a reconnected one gets its place back
        for (int i = devices.size() - 1; i >= 0; i--) if (InputDevice.getDevice(devices.get(i)) == null) devices.remove(i);
        int i = devices.indexOf(device);
        if (i < 0) { devices.add(device); i = devices.size() - 1; }
        return (i + (prefs.firstPadIsP2 ? 1 : 0)) & 1;
    }

    boolean key(KeyEvent e) {
        int bits = map(e.getKeyCode());
        if (bits == 0) return false;
        InputDevice d = e.getDevice();
        int p = playerOf(e.getDeviceId(), isController(e.getSource()) || d != null && isController(d.getSources()));
        if (e.getAction() == KeyEvent.ACTION_DOWN) keys[p] |= bits; else if (e.getAction() == KeyEvent.ACTION_UP) keys[p] &= ~bits;
        update();
        return true;
    }

    boolean motion(MotionEvent e) {
        if ((e.getSource() & InputDevice.SOURCE_JOYSTICK) != InputDevice.SOURCE_JOYSTICK || e.getActionMasked() != MotionEvent.ACTION_MOVE) return false;
        int p = playerOf(e.getDeviceId(), true), b = 0;
        float x = e.getAxisValue(MotionEvent.AXIS_HAT_X), y = e.getAxisValue(MotionEvent.AXIS_HAT_Y);
        float sx = e.getAxisValue(MotionEvent.AXIS_X), sy = e.getAxisValue(MotionEvent.AXIS_Y);
        if (x < -0.5f || sx < -0.4f) b |= Nes.LEFT;
        if (x > 0.5f || sx > 0.4f) b |= Nes.RIGHT;
        if (y < -0.5f || sy < -0.6f) b |= Nes.UP;
        if (y > 0.5f || sy > 0.6f) b |= Nes.DOWN;
        if (Math.max(e.getAxisValue(MotionEvent.AXIS_RTRIGGER), e.getAxisValue(MotionEvent.AXIS_GAS)) > 0.4f) b |= Nes.A;
        if (Math.max(e.getAxisValue(MotionEvent.AXIS_LTRIGGER), e.getAxisValue(MotionEvent.AXIS_BRAKE)) > 0.4f) b |= Nes.B;
        axes[p] = b;
        update();
        return true;
    }

    private void update() { p1 = keys[0] | axes[0]; p2 = keys[1] | axes[1]; }

    private static int map(int code) {
        switch (code) {
            case KeyEvent.KEYCODE_BUTTON_A: case KeyEvent.KEYCODE_BUTTON_R1: case KeyEvent.KEYCODE_BUTTON_R2: case KeyEvent.KEYCODE_X: return Nes.A;
            case KeyEvent.KEYCODE_BUTTON_B: case KeyEvent.KEYCODE_BUTTON_X: case KeyEvent.KEYCODE_BUTTON_L1: case KeyEvent.KEYCODE_BUTTON_L2: case KeyEvent.KEYCODE_Z: return Nes.B;
            case KeyEvent.KEYCODE_BUTTON_Y: case KeyEvent.KEYCODE_SPACE: return Nes.A | Nes.B;
            case KeyEvent.KEYCODE_BUTTON_SELECT: case KeyEvent.KEYCODE_SHIFT_RIGHT: case KeyEvent.KEYCODE_SHIFT_LEFT: return Nes.SELECT;
            case KeyEvent.KEYCODE_BUTTON_START: case KeyEvent.KEYCODE_ENTER: return Nes.START;
            case KeyEvent.KEYCODE_DPAD_UP: return Nes.UP;
            case KeyEvent.KEYCODE_DPAD_DOWN: return Nes.DOWN;
            case KeyEvent.KEYCODE_DPAD_LEFT: return Nes.LEFT;
            case KeyEvent.KEYCODE_DPAD_RIGHT: return Nes.RIGHT;
            default: return 0;
        }
    }
}

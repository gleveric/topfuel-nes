package com.topfuel1000.nes;

import android.content.Context;
import android.content.SharedPreferences;

/** Player settings, kept between launches. */
final class Prefs {
    private final SharedPreferences sp;
    volatile boolean sound, vibrate, firstPadIsP2;
    volatile int size;                           // touch buttons: 0 small, 1 medium, 2 large

    Prefs(Context c) {
        sp = c.getSharedPreferences("settings", Context.MODE_PRIVATE);
        sound = sp.getBoolean("sound", true);
        vibrate = sp.getBoolean("vibrate", true);
        firstPadIsP2 = sp.getBoolean("firstPadIsP2", false);
        size = sp.getInt("size", 1);
    }

    void save() {
        sp.edit().putBoolean("sound", sound).putBoolean("vibrate", vibrate)
            .putBoolean("firstPadIsP2", firstPadIsP2).putInt("size", size).apply();
    }
}

package com.topfuel1000.nes;

import android.util.Log;
import java.io.DataInputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;

/** Files: battery RAM (records, season, trophies) and a snapshot of the game in progress. */
final class Saves {
    private final File battery, state;

    Saves(File dir) {
        battery = new File(dir, "topfuel.sav");
        state = new File(dir, "resume.state");
    }

    void loadBattery(Nes nes) {
        byte[] b = read(battery);
        if (b != null && b.length == nes.sram.length) System.arraycopy(b, 0, nes.sram, 0, b.length);
    }

    void writeBattery(Nes nes) { write(battery, nes.sram); }

    void writeState(Nes nes) {
        try { write(state, nes.saveState()); } catch (IOException e) { Log.w("TopFuel", "snapshot", e); }
    }

    /** Uses up the snapshot, so an old one can never roll back newer battery saves. */
    boolean loadState(Nes nes) {
        byte[] b = read(state);
        state.delete();
        return b != null && nes.loadState(b);
    }

    private static byte[] read(File f) {
        if (!f.exists()) return null;
        try {
            DataInputStream in = new DataInputStream(new FileInputStream(f));
            try {
                byte[] b = new byte[(int) f.length()];
                in.readFully(b);
                return b;
            } finally { in.close(); }
        } catch (IOException e) { Log.w("TopFuel", "reading " + f, e); return null; }
    }

    /** Writes a new file and swaps it in, so a crash cannot leave half a save. */
    private static void write(File f, byte[] data) {
        File tmp = new File(f.getPath() + ".tmp");
        try {
            FileOutputStream out = new FileOutputStream(tmp);
            try { out.write(data); out.getFD().sync(); } finally { out.close(); }
            if (!tmp.renameTo(f)) throw new IOException("rename failed");
        } catch (IOException e) { Log.e("TopFuel", "writing " + f, e); }
    }
}

import com.topfuel1000.nes.Nes;
import java.awt.image.BufferedImage;
import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.regex.*;
import javax.imageio.ImageIO;

/**
 * Plays one full single race (the same drive as tools/test/race.lua) on the Android app's
 * emulator core and checks that it is a clean run. Args: ROM, ca65 debug file, output folder.
 */
public class RaceTest {
    static final Map<String, Integer> sym = new HashMap<>();
    static Nes n;
    static File out;
    static int rd(String s, int i) { return n.peek(sym.get(s) + i); }
    static int rd(String s) { return rd(s, 0); }
    static void shot(String name) throws IOException {
        BufferedImage im = new BufferedImage(Nes.W, Nes.H, BufferedImage.TYPE_INT_RGB);
        im.setRGB(0, 0, Nes.W, Nes.H, n.frame, 0, Nes.W);
        ImageIO.write(im, "png", new File(out, name + ".png"));
    }
    public static void main(String[] args) throws Exception {
        byte[] rom = Files.readAllBytes(Paths.get(args[0]));
        Pattern p = Pattern.compile("^sym\\s.*name=\"([^\"]+)\".*val=0x([0-9A-Fa-f]+)");
        for (String l : Files.readAllLines(Paths.get(args[1]))) {
            Matcher m = p.matcher(l);
            if (m.find()) sym.put(m.group(1), Integer.parseInt(m.group(2), 16));
        }
        out = new File(args[2]);
        out.mkdirs();
        n = new Nes(rom);
        n.setSampleRate(48000);
        ByteArrayOutputStream pcm = new ByteArrayOutputStream();
        PrintWriter keys = new PrintWriter(new File(out, "keys.txt"));
        short[] buf = new short[8192];
        int step = 0, t0 = 0, f = 0;
        boolean back = true;
        long start = System.nanoTime();
        for (; f < 6000 && step < 8; ) {
            f++;
            int in = 0, gs = rd("game_state"), t = f - t0;
            int lat = (byte) rd("car_lath");
            int steer = lat > 1 ? Nes.LEFT : lat < -1 ? Nes.RIGHT : 0;
            if (step == 0) {
                if (f == 38) shot("1-title");
                if (f == 40) in = Nes.START;
                if (gs == 2) { step = 1; t0 = f; }
            } else if (step == 1) {
                if (t > 20) in = Nes.A | Nes.B;
                if (t == 80) shot("2-burnout");
                if (rd("car_temp") >= 168) { step = 2; t0 = f; }
            } else if (step == 2) {
                int dist = rd("car_d0") | rd("car_d1") << 8 | rd("car_d2") << 16;
                if (back) { if (dist >= 0x00F800) in = Nes.DOWN; else back = false; }
                else if ((rd("car_flags") & 2) != 0) { step = 3; t0 = f; }
                else in = Nes.UP;
            } else if (step == 3) {
                if (rd("race_phase") >= 2) { step = 4; t0 = f; }
            } else if (step == 4) {
                if (t == 4) shot("3-tree");
                if (t >= 18) in = Nes.A;
                if (rd("car_phase") >= 1) { step = 5; t0 = f; }
            } else if (step == 5) {
                in = Nes.A | steer;
                if (t == 60) {                   // swap in a fresh console restored from a snapshot
                    Nes copy = new Nes(rom);
                    copy.setSampleRate(48000);
                    if (!copy.loadState(n.saveState())) throw new IllegalStateException("snapshot refused");
                    for (int i = 0; i < 30; i++) { copy.runFrame(Nes.A, 0); }
                    Nes again = new Nes(rom);
                    again.loadState(n.saveState());
                    again.setSampleRate(48000);
                    for (int i = 0; i < 30; i++) { again.runFrame(Nes.A, 0); }
                    if (!Arrays.equals(copy.frame, again.frame) || !Arrays.equals(copy.saveState(), again.saveState())) throw new IllegalStateException("snapshots diverge");
                    Nes fresh = new Nes(rom);
                    fresh.setSampleRate(48000);
                    fresh.loadState(n.saveState());
                    n.takeSamples(buf);
                    n = fresh;
                }
                if (t == 40 || t == 41 || t == 120) shot("4-run" + t);
                if (rd("car_phase") >= 2) { step = 6; t0 = f; shot("5-finish"); }
            } else if (step == 6) {
                in = Nes.SELECT | steer | (t > 20 ? Nes.B : 0);
                if (t == 30) shot("6-chute");
                if (gs == 3) { step = 7; t0 = f; }
            } else if (step == 7 && t == 60) { shot("7-timeslip"); step = 8; }
            keys.println(in);
            n.runFrame(in, 0);
            int k = n.takeSamples(buf);
            for (int i = 0; i < k; i++) { pcm.write(buf[i]); pcm.write(buf[i] >> 8); }
        }
        double secs = (System.nanoTime() - start) / 1e9;
        keys.close();
        Files.write(new File(out, "race.pcm").toPath(), pcm.toByteArray());
        int dq = rd("car_dq");
        System.out.printf("frames=%d step=%d dq=%d badOps=%d samples=%d speed=%.1fx realtime%n", f, step, dq, n.badOps, pcm.size() / 2, f / Nes.FPS / secs);
        if (step != 8 || dq != 0 || n.badOps != 0) { System.out.println("FAILED"); System.exit(1); }
        System.out.println("PASSED");
    }
}

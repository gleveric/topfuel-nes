import com.topfuel1000.nes.Nes;
import java.nio.file.*;
import java.util.*;

/** Runs blargg-style test ROMs (result at $6000). Args: ROM files. */
public class CoreTest {
    public static void main(String[] args) throws Exception {
        for (String f : args) {
            Nes n = new Nes(Files.readAllBytes(Paths.get(f)));
            int i = 0;
            boolean begun = false;
            for (; i < 3000; i++) {
                n.runFrame(0, 0);
                int st = n.peek(0x6000);
                if (st == 0x80) begun = true;
                if (begun && st < 0x80) break;
            }
            StringBuilder b = new StringBuilder();
            for (int p = 0x6004; p < 0x7000 && n.peek(p) != 0; p++) b.append((char) n.peek(p));
            System.out.println(Paths.get(f).getFileName() + ": " + (begun ? "result " + n.peek(0x6000) : "no result") + " badOps=" + n.badOps + "  " + b.toString().trim().replace('\n', ' '));
        }
    }
}

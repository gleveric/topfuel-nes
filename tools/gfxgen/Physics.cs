// Physics model shared by the tuner and the table generator.
// Mirrors the 6502 fixed-point math exactly:
//   speed  : 16.8 fixed, integer part in 1/1024 ft per frame
//   dist   : 24-bit, 1/1024 ft
//   accel  : table indexed by (speed >> 9), units of 1/256 speed-units per frame
static class Physics
{
    public const int TicksPerFrame = 1664;     // 10 microsecond ticks per NTSC frame
    public static int A0 = 12300, A1 = 8000;   // accel at 0 and at speed 9000 (tuned)
    public const int DragK = 0;                // folded into accel table

    public static ushort[] AccelTable()
    {
        var t = new ushort[32];
        for (int i = 0; i < 32; i++)
        {
            double s = i * 512 + 256;
            double a = A0 + (A1 - A0) * (s / 9000.0);
            if (a < 600) a = 600;
            t[i] = (ushort)Math.Round(a);
        }
        return t;
    }

    // aero drag when coasting (no throttle), 1/256 units
    public static ushort[] DragTable()
    {
        var t = new ushort[32];
        for (int i = 0; i < 32; i++)
        {
            double s = i * 512 + 256;
            double d = 128 + 6.1e-5 * s * s;
            t[i] = (ushort)Math.Round(d);
        }
        return t;
    }

    public static ushort[] ChuteTable()
    {
        var t = new ushort[32];
        for (int i = 0; i < 32; i++)
        {
            double s = i * 512 + 256;
            double d = 1.6e-4 * s * s;
            t[i] = (ushort)Math.Min(65535, Math.Round(d));
        }
        return t;
    }

    public const int Brake = 2900;

    public record Result(double rt, double t60, double t330, double t660, double mph660, double t1000, double mph1000, double stopFt);

    public static Result Run(int grip, bool chuteAtFinish = true)
    {
        var acc = AccelTable(); var drag = DragTable(); var chute = ChuteTable();
        long spd = 0;               // 16.8
        long dist = 512;            // 0.5 ft staged
        long beam = 1024;
        long[] marks = { 1024 + 60 * 1024, 1024 + 330 * 1024, 1024 + 660 * 1024, 1024 + 1000 * 1024 };
        double[] times = new double[4]; double[] mph = new double[4];
        long tick = 0; long beamTick = -1; int mi = 0;
        bool finished = false; int afterFin = 0; bool chuteOut = false;
        for (int f = 0; f < 5000; f++)
        {
            int si = (int)Math.Min(31, (spd >> 8) >> 9);
            long a;
            if (!finished) a = (acc[si] * grip) >> 8;
            else
            {
                a = -drag[si];
                if (chuteOut) a -= chute[si];
                if (afterFin > 30) a -= Brake;
            }
            spd += a; if (spd < 0) spd = 0;
            long prev = dist; long v = spd >> 8; dist += v;
            if (beamTick < 0 && dist >= beam) beamTick = tick + (beam - prev) * TicksPerFrame / Math.Max(1, v);
            while (mi < 4 && dist >= marks[mi])
            {
                long ct = tick + (marks[mi] - prev) * TicksPerFrame / Math.Max(1, v);
                times[mi] = (ct - beamTick) / 100000.0; mph[mi] = v * 4 / 100.0; mi++;
                if (mi == 4) finished = true;
            }
            if (finished) { afterFin++; if (afterFin == 10 && chuteAtFinish) chuteOut = true; }
            tick += TicksPerFrame;
            if (finished && spd == 0) break;
        }
        return new Result(0, times[0], times[1], times[2], mph[2], times[3], mph[3], (dist - 1024) / 1024.0);
    }

    public static void Tune()
    {
        // search A0/A1 for 3.600 s and 348 mph at full grip
        double best = 1e9; int bA0 = 0, bA1 = 0;
        for (int a0 = 10000; a0 <= 22000; a0 += 100)
            for (int a1 = 1000; a1 <= 12000; a1 += 100)
            {
                A0 = a0; A1 = a1;
                var r = Run(255, false);
                double e = Math.Abs(r.t1000 - 3.600) * 100 + Math.Abs(r.mph1000 - 348.0) * 0.5;
                if (e < best) { best = e; bA0 = a0; bA1 = a1; }
            }
        A0 = bA0; A1 = bA1;
        Console.WriteLine($"A0={A0} A1={A1}");
        foreach (int g in new[] { 255, 240, 220, 200, 180, 160 })
        {
            var r = Run(g);
            Console.WriteLine($"grip {g}: 60'={r.t60:F3} 330'={r.t330:F3} 660'={r.t660:F3}@{r.mph660:F2} 1000'={r.t1000:F3}@{r.mph1000:F2} stop@{r.stopFt:F0}ft");
        }
    }
}

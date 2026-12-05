// Physics model shared by the tuner and the table generator.
// Mirrors the 6502 fixed-point math exactly:
//   speed  : 16.8 fixed, integer part in 1/1024 ft per frame
//   dist   : 24-bit, 1/1024 ft
//   accel  : table indexed by (speed >> 9), units of 1/256 speed-units per frame
static class Physics
{
    public const int TicksPerFrame = 1664;     // 10 microsecond ticks per NTSC frame
    public const int DragK = 0;                // folded into accel table

    // accel curve: piecewise linear through knots at speeds KnotS (speed units:
    // 1/1024 ft per frame, 25 = 1 mph). Tuned with `gfxgen tune` to real Top Fuel
    // splits: 60' .810, 330' 2.08, 660' 2.90 @ 301 mph on a near-perfect run.
    public static readonly int[] KnotS = { 0, 500, 1000, 1500, 2000, 3000, 4000, 5000, 6000, 7500, 9000, 10500 };
    public static int[] Knots = { 11646, 10930, 10204, 9737, 9682, 10744, 11943, 13142, 11506, 8996, 6281, 3566 };

    public static ushort[] AccelTable()
    {
        var t = new ushort[32];
        for (int i = 0; i < 32; i++)
        {
            double s = i * 512 + 256;
            int j = 0;
            while (j < KnotS.Length - 2 && s >= KnotS[j + 1]) j++;
            double a = Knots[j] + (Knots[j + 1] - Knots[j]) * (s - KnotS[j]) / (KnotS[j + 1] - KnotS[j]);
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
        long dist = 16;             // staged just past 0 ft, like the game (1 ft rollout)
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

    const int TuneGrip = 250;   // a good run: near-optimal tires, in the groove

    static double Loss(Result r) =>
        Math.Abs(r.t60 - 0.810) * 400 + Math.Abs(r.t330 - 2.080) * 200 + Math.Abs(r.t660 - 2.900) * 200
        + Math.Abs(r.mph660 - 301.0) * 2 + Math.Abs(r.mph1000 - 352.0) * 1.5 + Math.Abs(r.t1000 - 3.610) * 100
        + Rough();

    // keeps the curve smooth: no sudden surges in acceleration
    static double Rough()
    {
        double r = 0;
        for (int i = 1; i < Knots.Length - 1; i++) r += Math.Abs(Knots[i + 1] - 2 * Knots[i] + Knots[i - 1]);
        return r * 0.0004;
    }

    public static void Tune()
    {
        // random hill climbing (one or two neighbouring knots at a time), the
        // step shrinking as it goes, then a coordinate descent polish
        var rng = new Random(1);
        double best = Loss(Run(TuneGrip, false));
        for (int it = 0; it < 300000; it++)
        {
            int scale = it < 100000 ? 2000 : it < 200000 ? 600 : 150;
            int k = rng.Next(Knots.Length);
            int d1 = rng.Next(-scale, scale + 1), d2 = rng.Next(-scale, scale + 1);
            bool two = k + 1 < Knots.Length && rng.Next(2) == 0;
            Knots[k] += d1; if (two) Knots[k + 1] += d2;
            double l = Knots[k] > 600 && (!two || Knots[k + 1] > 600) ? Loss(Run(TuneGrip, false)) : 1e9;
            if (l < best - 1e-9) best = l;
            else { Knots[k] -= d1; if (two) Knots[k + 1] -= d2; }
        }
        foreach (int step in new[] { 2000, 1000, 500, 200, 100, 50, 20, 10 })
        {
            bool better = true;
            while (better)
            {
                better = false;
                for (int k = 0; k < Knots.Length; k++)
                    foreach (int d in new[] { step, -step })
                    {
                        Knots[k] += d;
                        double l = Knots[k] > 600 ? Loss(Run(TuneGrip, false)) : 1e9;
                        if (l < best - 1e-9) { best = l; better = true; }
                        else Knots[k] -= d;
                    }
            }
        }
        Console.WriteLine("Knots = { " + string.Join(", ", Knots) + " }   loss " + best.ToString("F3"));
        foreach (int g in new[] { 255, 250, 240, 220, 200 })
        {
            var r = Run(g);
            Console.WriteLine($"grip {g}: 60'={r.t60:F3} 330'={r.t330:F3} 660'={r.t660:F3}@{r.mph660:F2} 1000'={r.t1000:F3}@{r.mph1000:F2} stop@{r.stopFt:F0}ft");
        }
    }
}
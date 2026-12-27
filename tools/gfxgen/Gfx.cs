using System.Text;

// Builds all CHR graphics, the race-screen nametables and lookup tables.
static class Gfx
{
    // ---------------------------------------------------------------- tiles
    public class Tile
    {
        public byte[] p = new byte[64]; // color index 0..3 per pixel
        public string Key() => Convert.ToBase64String(p);
        public byte[] Encode()
        {
            var b = new byte[16];
            for (int y = 0; y < 8; y++)
                for (int x = 0; x < 8; x++)
                {
                    int c = p[y * 8 + x];
                    if ((c & 1) != 0) b[y] |= (byte)(0x80 >> x);
                    if ((c & 2) != 0) b[y + 8] |= (byte)(0x80 >> x);
                }
            return b;
        }
    }

    static byte[] chr = new byte[262144];
    static void PutTile(int bank1k, int index, Tile t)
    {
        Array.Copy(t.Encode(), 0, chr, bank1k * 1024 + index * 16, 16);
    }

    // ---------------------------------------------------------------- font
    static int[][] Glyphs()
    {
        string[] g = {
            "00000000000000","04040404040004","0A0A0000000000","0A1F0A0A1F0A00","040F140E051E04","18190204081303","0C121408151209","04040000000000",
            "02040808080402","08040202020408","0004150E150400","0004041F040400","00000000060204","0000001F000000","00000000000606","00010204081000",
            "0E11131519110E","040C040404040E","0E11010204081F","1F02040201110E","02060A121F0202","1F101E0101110E","0608101E11110E","1F010204080808",
            "0E11110E11110E","0E11110F01020C","000C0C000C0C00","000C0C000C0408","02040810080402","00001F001F0000","08040201020408","0E110102040004",
            "0E11010D15150E","0E1111111F1111","1E11111E11111E","0E11101010110E","1C121111111 21C".Replace(" ",""),"1F10101E10101F","1F10101E101010","0E111017111 10F".Replace(" ",""),
            "1111111F111111","0E04040404040E","07020202021 20C".Replace(" ",""),"11121418141211","1010101010101F","111B1515111111","11111915131111","0E11111111110E",
            "1E11111E101010","0E11111115120D","1E11111E141211","0F10100E01011E","1F040404040404","1111111111110E","1111111111 0A04".Replace(" ",""),"11111115151 50A".Replace(" ",""),
            "11110A040A1111","1111110A040404","1F01020408101F","0E08080808080E","00100804020100","0E02020202020E","040A1100000000","0000000000001F"
        };
        var r = new int[64][];
        for (int i = 0; i < 64; i++)
        {
            string s = g[i];
            if (s.Length != 14) throw new Exception($"glyph {i} len {s.Length}: {s}");
            r[i] = new int[7];
            for (int k = 0; k < 7; k++) r[i][k] = Convert.ToInt32(s.Substring(k * 2, 2), 16);
        }
        return r;
    }

    static Tile GlyphTile(int[] rows, int color, bool bold = true)
    {
        var t = new Tile();
        for (int y = 0; y < 7; y++)
            for (int x = 0; x < 5; x++)
                if ((rows[y] & (0x10 >> x)) != 0)
                {
                    t.p[y * 8 + x + 1] = (byte)color;
                    if (bold) t.p[y * 8 + x + 2] = (byte)color;
                }
        return t;
    }

    // ---------------------------------------------------------------- sprites
    // dragster seen from behind, 24x40: tall rear wing on struts with
    // cross-bracing, blown engine with headers, fat rear tires
    // (k = black, c = team colour, w = white)
    const int CarW = 24, CarH = 40;
    static readonly string[] CarArt = BuildCarArt();
    static string[] BuildCarArt()
    {
        var top = new[] {
            "........................",
            ".kkkkkkkkkkkkkkkkkkkkkk.",
            ".kwwwwwwwwwwwwwwwwwwwwk.",
            ".kcccccccccccccccccccck.",
            ".kkkkkkkkkkkkkkkkkkkkkk.",
            ".kk......k....k......kk.",
            "..k......kk..kk......k..",
            ".........k.kk.k.........",
            ".........k.kk.k.........",
            ".........kk..kk.........",
            ".........k.kk.k.........",
            ".........kk..kk.........",
            ".........k.kk.k.........",
            "........kkwwwwkk........",
            ".......kkkkkkkkkk.......",
            "...w...kcckwwkcck...w...",
            "..w.w..kcckwwkcck..w.w..",
            "...wwwwkkkkkkkkkkwwww...",
            ".kkkkk.kcccccccck.kkkkk.",
            "kkkkkkk.kkkkkkkk.kkkkkkk",
        };
        string[] T = { "kcccckk", "kcwcckk", "kccckkk", "kckkkkk", "kkkkkkk", "kwkkkkk", ".kkkkk.", "......." };
        string[] C = { ".kkkkkkkk.", ".kwkkkkwk.", "..kcccck..", "..kkkkkk..", "...k..k...", "...kkkk...", ".........." };
        int[,] rows = { {0,0},{1,1},{1,2},{2,3},{2,4},{3,5},{4,4},{5,5},{4,4},{4,5},{5,4},{4,5},{4,4},{5,5},{4,4},{4,5},{6,4},{7,5},{7,6},{7,6} };
        var art = new List<string>(top);
        for (int i = 0; i < rows.GetLength(0); i++)
        {
            string l = T[rows[i, 0]], c = C[rows[i, 1]];
            art.Add(l + c + new string(l.Reverse().ToArray()));
        }
        foreach (var s in art) if (s.Length != CarW) throw new Exception("car art row " + s);
        if (art.Count != CarH) throw new Exception("car art rows " + art.Count);
        return art.ToArray();
    }

    // header flames shooting up and out to the side (left side; right is mirrored)
    static readonly string[][] FlameArt = {
        new[]{ "r.......","rr......",".rr.....",".ror....","..ror...","..roor..","..rooor.","...royor","...royyo","....ryyo","....rywo",".....oww",".....oww","......ww","......w.","........" },
        new[]{ "........","r.......",".r......",".rr.....",".ror....","..ror...","..roor..","...royo.","...royor","....ryyo","....rywo",".....oww",".....oww","......ww","......w.","........" },
        new[]{ "........","........","........","r.......",".r......",".rr.....","..ror...","..roor..","...royo.","...ryyo.","....rywo",".....oww",".....oww","......ww","......w.","........" },
    };
    static readonly string[][] SmokeArt = {
        new[]{ "........","..ww....",".wwww...",".wwwww..","wwwwwww.","wwwwwwww","wwwwwww.",".wwwwww.","..wwww..","...ww...","......w.",".....www","....wwww","....wwww",".....ww.","........" },
        new[]{ "...ww...","..wwww..",".wwwwww.","wwwwwwww","wwww.www","wwwwwwww",".wwwwww.","..wwww..","........","..www...",".wwwww..","wwwwwww.","wwwwwwww",".wwwwww.","..wwww..","........" },
        new[]{ "........","........",".w...w..","www.www.",".wwwww..","..www...",".wwwww..","wwwwwww.","w.www.w.","..www...",".wwwww..","wwwwwww.",".wwwww..","..w.w...","........","........" },
    };
    // parachute trailing behind the car, 24x16: shroud lines from the car at the top,
    // the canopy full of air below (white/red stripes, w=1, y=2(orange) r=3)
    static readonly string[] ChuteArt = {
        "...........ww...........",
        "..........w..w..........",
        ".........w.ww.w.........",
        "........w..ww..w........",
        ".......w...ww...w.......",
        "......w...w..w...w......",
        ".....w....w..w....w.....",
        "....w....w....w....w....",
        "...w.....w....w.....w...",
        "..wwwwwwwwwwwwwwwwwwww..",
        ".wrrrrwwwwrrrrwwwwrrrrw.",
        "wwrrrrwwwwrrrrwwwwrrrrww",
        "wrrrrrwwwwrrrrwwwwrrrrrw",
        ".wrrrrrwwwwrrrrwwwwrrrw.",
        "..wwwwrrrrrrrrrrrrwwww..",
        "....wwwwwwwwwwwwwwww....",
    };

    static int ArtColor(char ch) => ch switch
    {
        'k' => 1, 'c' => 2, 'w' => 3, '.' => 0, _ => 0
    };
    static int FxColor(char ch) => ch switch
    {
        'w' => 1, 'y' => 1, 'o' => 2, 'r' => 3, _ => 0
    };

    // trophy 24x32
    static readonly string[] TrophyArt = {
        "........................",
        "...ggggggggggggggggg....",
        "..ghhhhhggggggggggggd...",
        "dddghhhggggggggggggdddd.",
        "d..ghhggggggggggggd...d.",
        "d..ghhggggggggggggd...d.",
        "d...ghgggggggggggd....d.",
        "d...ghgggggggggggd....d.",
        ".d..ghgggggggggggd...d..",
        "..d..ghgggggggggd...d...",
        "...dddhgggggggggdddd....",
        "......ghgggggggd........",
        ".......ghgggggd.........",
        "........ghgggd..........",
        ".........gggd...........",
        "..........gd............",
        "..........gd............",
        "..........gd............",
        ".........ghgd...........",
        "........ghgggd..........",
        ".......ghgggggd.........",
        "......dddddddddd........",
        ".....dggggggggggd.......",
        ".....dghhhhhhhhgd.......",
        ".....dgggggggggd........",
        "....dddddddddddddd......",
        "....dggggggggggggd......",
        "....dgg........ggd......",
        "....dgghhhhhhhhggd......",
        "....dggggggggggggd......",
        "....dddddddddddddd......",
        "........................",
    };
    static int TrophyPx(int x, int y)
    {
        char ch = TrophyArt[y][x];
        return ch switch { 'd' => 1, 'g' => 2, 'h' => 3, _ => 0 };
    }

    // season championship trophy, 32x48: star on top, big cup with handles,
    // stem, three-tier base with a name plate. 1 dark, 2 gold, 3 highlight
    static int BigTrophyPx(int x, int y)
    {
        double cx = 15.5, dx = x - cx;
        int Fill(double half, bool plate = false)
        {
            if (Math.Abs(dx) > half) return 0;
            if (Math.Abs(dx) > half - 1) return 1;          // outline
            if (dx < -half + 3) return 3;                    // shine on the left
            return plate ? 3 : 2;
        }
        if (y <= 4)
        {   // star
            double r = Math.Abs(dx) + Math.Abs(y - 2.5) * 0.7;
            if (y == 2 && Math.Abs(dx) <= 3) return Math.Abs(dx) > 2.5 ? 1 : 3;
            return r <= 1.6 ? 3 : r <= 2.3 ? 2 : 0;
        }
        if (y >= 6 && y <= 22)
        {   // cup: wide rim narrowing to the stem, handles on the sides
            double half = 12.5 - (y - 6) * (y - 6) * 0.03 - (y - 6) * 0.22;
            int c = Fill(half);
            if (y == 6 && c != 0) return 1;
            if (c != 0) return c;
            if (y >= 8 && y <= 17)
            {
                double hx = Math.Abs(dx) - half;
                if (hx > 0 && hx <= 3.5 && (y == 8 || y == 17 || hx > 2.5)) return 1;
            }
            return 0;
        }
        if (y >= 23 && y <= 29) return Fill(y == 26 ? 4 : 2.2);   // stem with a knob
        if (y >= 30 && y <= 33) return Fill(7);
        if (y >= 34 && y <= 39) return Fill(10, y == 36 || y == 37);
        if (y >= 40 && y <= 46) return y == 46 ? (Math.Abs(dx) <= 13 ? 1 : 0) : Fill(13);
        return 0;
    }

    // waving US flag inside a 128x80 area (palette: 1 red, 2 white, 3 blue)
    static int FlagPx(int sx, int sy, int k)
    {
        const double W = 120, H = 65, A = 5, L = 70;
        double u = sx + 0.5;
        if (u >= W) return 0;
        double ph = 2 * Math.PI * k / 8;
        double dy = A * (u / W) * Math.Sin(2 * Math.PI * u / L - ph);
        double v = sy + 0.5 - 7 - dy;
        if (v < 0 || v >= H) return 0;
        if (u < 50 && v < 35)
        {
            int col = (int)(u / 8.3), row = (int)(v / 5.8);
            double cx = col * 8.3 + 4.15 + ((row & 1) != 0 ? 4.15 : 0), cy = row * 5.8 + 2.9;
            if ((row & 1) != 0 && col == 5) return 3;
            if (Math.Abs(u - cx) < 1.1 && Math.Abs(v - cy) < 1.1) return 2;
            return 3;
        }
        return ((int)(v / 5)) % 2 == 0 ? 1 : 2;
    }

    // write one 8x16 sprite (pair k) from a pixel getter
    static void PutSprite16(int pair, Func<int, int, int> px)
    {
        var top = new Tile(); var bot = new Tile();
        for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++)
            {
                top.p[y * 8 + x] = (byte)px(x, y);
                bot.p[y * 8 + x] = (byte)px(x, y + 8);
            }
        PutTile(74, pair * 2, top);
        PutTile(74, pair * 2 + 1, bot);
    }

    static int CarPx(int x, int y) => (x < 0 || y < 0 || x >= CarW || y >= CarH) ? 0 : ArtColor(CarArt[y][x]);

    // scaled car: w x h pixels, sample from 32x32
    static int ScaledCar(int x, int y, int w, int h)
    {
        if (x >= w || y >= h || x < 0 || y < 0) return 0;
        // majority-ish sampling: take the center sample of the source box
        int sx = (int)((x + 0.5) * CarW / w), sy = (int)((y + 0.5) * CarH / h);
        return CarPx(sx, sy);
    }

    // bulb drawing for the christmas tree sprites
    static void Bulb(int[,] img, int cx, int cy, int color, int rad = 3)
    {
        for (int y = -rad; y < rad; y++)
            for (int x = -rad; x < rad; x++)
            {
                double dx = x + 0.5, dy = y + 0.5;
                if (dx * dx + dy * dy <= rad * rad)
                {
                    int px = cx + x, py = cy + y;
                    if (px >= 0 && px < 8 && py >= 0 && py < 16) img[px, py] = color;
                }
            }
    }

    // ---------------------------------------------------------------- track
    // scene: track rows r = 0..63 below horizon, picture x 0..511 (VP at 256)
    const double WallX = 80, WallH = 16, CamH = 64;
    const double StripeLen = 107;            // world units per stripe (=16 ft)
    const double PhaseLen = 2 * StripeLen / 8;

    static int TrackPixel(int x, int r, int phase, int mode)
    {
        double rs = r + 0.5;
        double dx = x + 0.5 - 256;
        double Xf = dx * CamH / rs;
        if (Math.Abs(Xf) <= WallX)
        {
            double ax = Math.Abs(Xf);
            if (mode == 1) return 3;                        // white starting line
            if (mode == 2) return (((x >> 2) + (r >> 1)) & 1) == 0 ? 3 : 1;   // checkered finish (white / dark)
            if (mode == 3) { int h = Gravel[(r & 7) * 8 + (x & 7)]; return h; } // sand trap
            if (ax < 3.2) return 3;                         // center line
            double local = Math.Abs(ax - 40);               // from lane center
            if (Math.Abs(local - 12) < 6.0) return 1;       // tire groove
            return 2;                                       // asphalt
        }
        double zw = WallX * 64 / Math.Abs(dx);
        double Y = CamH - rs * WallX / Math.Abs(dx);
        if (Y <= WallH)
        {
            if (Y > WallH - 2.5) return 3;                  // white wall cap
            if (zw > 1600) return 2;                        // far: solid
            double s = (zw + phase * PhaseLen) / StripeLen;
            int st = (int)Math.Floor(s) & 1;
            return st == 0 ? 3 : 1;
        }
        if (mode == 3 || mode == 4) return 0;               // past the finish: no stands
        int sp = StandPixel(Math.Abs(dx), rs, phase);
        if (sp == 0 || SkyBlock[x >> 4, r >> 4]) return sp;  // sky palette: 1 navy, 2 white, 3 light blue
        return sp == 1 ? 1 : sp == 2 ? 3 : 2;               // shares a block with the track: greys
    }

    // 16x16 attribute blocks of the track picture that hold only grandstand and
    // grass: those use the sky palette, so the stands can be navy and blue
    static readonly bool[,] SkyBlock = BuildSkyBlocks();
    static bool[,] BuildSkyBlocks()
    {
        var b = new bool[32, 4];
        for (int bx = 0; bx < 32; bx++)
            for (int by = 0; by < 4; by++)
            {
                bool stand = false, other = false;
                for (int y = by * 16; y < by * 16 + 16; y++)
                    for (int x = bx * 16; x < bx * 16 + 16; x++)
                    {
                        double rs = y + 0.5, dx = x + 0.5 - 256;
                        if (Math.Abs(dx * CamH / rs) <= WallX) { other = true; continue; }
                        if (CamH - rs * WallX / Math.Abs(dx) <= WallH) { other = true; continue; }
                        if (StandPixel(Math.Abs(dx), rs, 0) != 0) stand = true;
                    }
                b[bx, by] = stand && !other;
            }
        return b;
    }

    // grandstands 20 ft back from each wall: a low front wall, then 8 rows of
    // fans rising away from the track (6.7 world units = 1 ft)
    const double StandX = WallX + 134, StandFront = 9, StandDepth = 150, StandTop = 52;
    static int StandPixel(double adx, double rs, int phase)
    {
        if (adx > 128 + rs * 40 / 64 + 8) return 0;        // never on screen: keep tiles simple
        double Ys = CamH - rs * StandX / adx;               // ray height at the front wall
        if (Ys < 0) return 0;                               // hits the grass first
        // colours: 1 navy, 2 white, 3 light blue (sky palette)
        if (Ys <= StandFront) return Ys > StandFront - 1.5 ? 2 : 1;   // navy front wall, white cap
        double k = (StandTop - StandFront) / StandDepth;    // seating slope
        double z = (CamH - StandFront + StandX * k) * 64 / (rs + adx * k);
        double X = adx * z / 64;
        double u = (X - StandX) / StandDepth;
        if (u < 0 || u > 1) return 0;
        double rowf = u * 8;
        int row = (int)rowf;
        if (rowf - row < 0.25) return 3;                    // light blue step between rows
        if (z > 900) return 1;                              // far: dark crowd, row lines only
        // fans every 2 ft along the track (navy seats, white and blue shirts); the
        // pattern repeats every 32 ft so it scrolls with the 8 wall phases
        double ff = (z + phase * PhaseLen) / 13.375;
        int fan = (int)Math.Floor(ff) & 15;
        if (ff - Math.Floor(ff) > 0.6) return 1;            // gap between fans
        int h = (fan * 5 + row * 3) % 7;
        return h < 3 ? 2 : h < 5 ? 3 : 1;
    }

    // speckled gravel pattern for the sand trap (colours 1..3)
    static readonly int[] Gravel = {
        2,1,2,2,3,2,2,1, 2,2,3,2,2,1,2,2, 1,2,2,2,2,2,3,2, 2,3,2,1,2,2,2,2,
        2,2,2,2,1,2,2,3, 3,2,1,2,2,2,2,2, 2,2,2,3,2,2,1,2, 2,1,2,2,2,3,2,2 };

    static Tile TrackTile(int col, int row, int phase, int mode)
    {
        var t = new Tile();
        for (int y = 0; y < 8; y++)
            for (int x = 0; x < 8; x++)
                t.p[y * 8 + x] = (byte)TrackPixel(col * 8 + x, row * 8 + y, phase, mode);
        return t;
    }

    static int Dist(Tile a, Tile b) { int d = 0; for (int i = 0; i < 64; i++) if (a.p[i] != b.p[i]) d++; return d; }

    // reduce a set of tile tuples to at most 'max' by merging nearest neighbours
    static List<Tile[]> Reduce(List<Tile[]> set, int[] map, int max, int keepFirst)
    {
        var alive = Enumerable.Range(0, set.Count).ToList();
        var redirect = Enumerable.Range(0, set.Count).ToArray();
        while (alive.Count > max)
        {
            int bi = -1, bj = -1, bd = int.MaxValue;
            for (int a = 0; a < alive.Count; a++)
                for (int b = a + 1; b < alive.Count; b++)
                {
                    int i = alive[a], j = alive[b];
                    if (j < keepFirst) continue;
                    int d = 0;
                    for (int p = 0; p < set[i].Length; p++) d += Dist(set[i][p], set[j][p]);
                    if (d < bd) { bd = d; bi = i; bj = j; }
                }
            redirect[bj] = bi; alive.Remove(bj);
        }
        int Resolve(int i) { while (redirect[i] != i) i = redirect[i]; return i; }
        var newIndex = new Dictionary<int, int>();
        var result = new List<Tile[]>();
        foreach (var i in alive) { newIndex[i] = result.Count; result.Add(set[i]); }
        for (int k = 0; k < map.Length; k++) map[k] = newIndex[Resolve(map[k])];
        return result;
    }

    // ---------------------------------------------------------------- main
    public static void Build(string root)
    {
        var glyphs = Glyphs();
        // bank 0: font (ASCII $20-$5F -> tiles 0-63), color 1
        for (int i = 0; i < 64; i++) PutTile(0, i, GlyphTile(glyphs[i], 1));

        // bank 1: misc (tile 64+n)
        Tile Solid(int c, bool border)
        {
            var t = new Tile();
            for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++)
                    t.p[y * 8 + x] = (byte)((border && (y == 0 || y == 7 || x == 7)) ? 0 : c);
            return t;
        }
        PutTile(1, 0, Solid(2, true));   // 64: tire temp block (color 2)
        PutTile(1, 1, Solid(1, true));   // 65
        PutTile(1, 2, Solid(3, true));   // 66
        // 67: horizontal rule
        { var t = new Tile(); for (int x = 0; x < 8; x++) { t.p[3 * 8 + x] = 1; t.p[4 * 8 + x] = 1; } PutTile(1, 3, t); }
        // sky tiles 68..: star, light cluster, crowd A/B, stand roof, tower pole
        var rnd = new Random(7);
        { var t = new Tile(); t.p[2 * 8 + 5] = 3; PutTile(1, 4, t); }              // 68 star
        { var t = new Tile(); t.p[6 * 8 + 1] = 3; PutTile(1, 5, t); }              // 69 star2
        { var t = new Tile(); for (int y = 1; y < 4; y++) for (int x = 1; x < 7; x++) t.p[y * 8 + x] = (byte)(((x + y) & 1) == 0 ? 2 : 3); for (int y = 4; y < 8; y++) t.p[y * 8 + 3] = t.p[y * 8 + 4] = 1; PutTile(1, 6, t); } // 70 light tower top
        { var t = new Tile(); for (int y = 0; y < 8; y++) t.p[y * 8 + 3] = t.p[y * 8 + 4] = 1; PutTile(1, 7, t); } // 71 pole
        for (int k = 0; k < 2; k++)
        {   // 72,73 crowd
            var t = new Tile();
            for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++)
                {
                    int v = 1;
                    if (y == 0) v = rnd.Next(3) == 0 ? 1 : 0;
                    else if (rnd.Next(9) == 0) v = 2;
                    else if (rnd.Next(14) == 0) v = 3;
                    t.p[y * 8 + x] = (byte)v;
                }
            PutTile(1, 8 + k, t);
        }
        { var t = new Tile(); for (int y = 4; y < 8; y++) for (int x = 0; x < 8; x++) t.p[y * 8 + x] = 1; for (int x = 0; x < 8; x += 2) t.p[5 * 8 + x] = 2; PutTile(1, 10, t); } // 74 low stand
        // 75: cursor arrow (color 3)
        { var t = new Tile(); int[] w = { 1, 3, 5, 7, 5, 3, 1 }; for (int y = 0; y < 7; y++) for (int x = 0; x < (w[y] + 1) / 2 + 1; x++) t.p[y * 8 + 1 + x] = 3; PutTile(1, 11, t); }
        // ---- race font bank 78/79: the race screen's backdrop is grass green, so the
        // HUD font gets a black background (colour 3) and the sky tiles a blue one
        // (sky palette: 1 grey, 2 white, 3 blue)
        for (int i = 0; i < 64; i++)
        {
            var t = GlyphTile(glyphs[i], 1);
            for (int k = 0; k < 64; k++) if (t.p[k] == 0) t.p[k] = 3;
            PutTile(78, i, t);
        }
        { var t = Solid(2, true); for (int k = 0; k < 64; k++) if (t.p[k] == 0) t.p[k] = 3; PutTile(79, 0, t); } // 64 tire block
        Tile SkyTile(string[] a) { var t = new Tile(); for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++) t.p[y * 8 + x] = (byte)(a[y][x] == 'w' ? 2 : a[y][x] == 'g' ? 1 : 3); return t; }
        PutTile(79, 4, SkyTile(new[] { "........", "..www...", ".wwwww..", "wwwwwwww", ".wwwwww.", "........", "........", "........" })); // 68 cloud
        PutTile(79, 5, SkyTile(new[] { "........", "........", "........", "....ww..", "..wwwww.", ".wwwwwww", "........", "........" })); // 69 small cloud
        PutTile(79, 6, SkyTile(new[] { "........", ".wgwgwg.", ".gwgwgw.", ".wgwgwg.", "...gg...", "...gg...", "...gg...", "...gg..." })); // 70 light tower
        PutTile(79, 7, SkyTile(new[] { "...gg...", "...gg...", "...gg...", "...gg...", "...gg...", "...gg...", "...gg...", "...gg..." })); // 71 pole
        var rnd2 = new Random(7);
        for (int k = 0; k < 2; k++)
        {   // 72,73 crowd: grey stands with white / blue specks
            var t = new Tile();
            for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++)
                {
                    int v = 1;
                    if (y == 0) v = rnd2.Next(3) == 0 ? 1 : 3;
                    else if (rnd2.Next(7) == 0) v = 2;
                    else if (rnd2.Next(9) == 0) v = 3;
                    t.p[y * 8 + x] = (byte)v;
                }
            PutTile(79, 8 + k, t);
        }
        PutTile(79, 10, SkyTile(new[] { "wwwwwwww", "gggggggg", "gggggggg", "ggggggg.", "gggggggg", "gggggggg", "gggggggg", "ggggggg." })); // 74 grandstand wall

        // big logo letters 2x scaled with shadow: "TOPFUEL10"  -> tiles 80 + 4*i
        string logo = "TOPFUEL10";
        for (int i = 0; i < logo.Length; i++)
        {
            var g = glyphs[logo[i] - 0x20];
            int[,] img = new int[16, 16];
            for (int y = 0; y < 7; y++) for (int x = 0; x < 5; x++)
                    if ((g[y] & (0x10 >> x)) != 0)
                        for (int a = 0; a < 2; a++) for (int b = 0; b < 3; b++)
                            {
                                int px = 1 + x * 2 + b, py = 1 + y * 2 + a;
                                if (px < 16 && py < 16) img[px, py] = 3;
                            }
            // shadow
            int[,] sh = (int[,])img.Clone();
            for (int y = 15; y >= 0; y--) for (int x = 15; x >= 0; x--)
                    if (img[x, y] == 0 && x > 0 && y > 0 && img[x - 1, y - 1] == 3) sh[x, y] = 2;
            for (int q = 0; q < 4; q++)
            {
                var t = new Tile();
                int ox = (q & 1) * 8, oy = (q >> 1) * 8;
                for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++) t.p[y * 8 + x] = (byte)sh[ox + x, oy + y];
                PutTile(1, 16 + i * 4 + q, t);
            }
        }

        // ---------------- track: static (banks 2,3) + animated (banks 4..19)
        const int Phases = 8, Modes = 5;
        int cols = 64, rows = 8;
        var tuples = new List<Tile[]>(); var keyIdx = new Dictionary<string, int>();
        var statics = new List<Tile[]>(); var skey = new Dictionary<string, int>();
        var blank = new Tile();
        statics.Add(Enumerable.Repeat(blank, Modes).ToArray()); skey[string.Join("|", Enumerable.Repeat(blank.Key(), Modes))] = 0;
        int[] posKind = new int[cols * rows]; int[] posIdx = new int[cols * rows];
        for (int row = 0; row < rows; row++)
            for (int col = 0; col < cols; col++)
            {
                // ts[p*Modes + m]: every phase x mode variant of this tile
                var ts = new Tile[Phases * Modes];
                for (int p = 0; p < Phases; p++) for (int m = 0; m < Modes; m++) ts[p * Modes + m] = TrackTile(col, row, p, m);
                bool same = true;
                for (int p = 1; p < Phases; p++) for (int m = 0; m < Modes; m++) if (ts[p * Modes + m].Key() != ts[m].Key()) same = false;
                int pos = row * cols + col;
                if (same)
                {
                    var sv = ts.Take(Modes).ToArray();
                    string k = string.Join("|", sv.Select(t => t.Key()));
                    if (!skey.TryGetValue(k, out int id)) { id = statics.Count; statics.Add(sv); skey[k] = id; }
                    posKind[pos] = 0; posIdx[pos] = id;
                }
                else
                {
                    string k = string.Join("|", ts.Select(t => t.Key()));
                    if (!keyIdx.TryGetValue(k, out int id)) { id = tuples.Count; tuples.Add(ts); keyIdx[k] = id; }
                    posKind[pos] = 1; posIdx[pos] = id;
                }
            }
        Console.WriteLine($"track static tiles: {statics.Count}, animated tuples: {tuples.Count}");
        {
            var smap = Enumerable.Range(0, cols * rows).Where(i => posKind[i] == 0).Select(i => posIdx[i]).ToArray();
            var sl = Reduce(statics, smap, 128, 1);
            int q = 0; for (int i = 0; i < cols * rows; i++) if (posKind[i] == 0) posIdx[i] = smap[q++];
            statics = sl;
            var amap = Enumerable.Range(0, cols * rows).Where(i => posKind[i] == 1).Select(i => posIdx[i]).ToArray();
            var al = Reduce(tuples, amap, 128, 0);
            q = 0; for (int i = 0; i < cols * rows; i++) if (posKind[i] == 1) posIdx[i] = amap[q++];
            tuples = al;
        }
        Console.WriteLine($"after reduce: static {statics.Count}, anim {tuples.Count}");
        // CHR layout (1 KB bank numbers): static track mode m -> 2+2m ; anim phase p mode m -> 128+2(8p+m)
        for (int m = 0; m < Modes; m++)
            for (int i = 0; i < statics.Count; i++) PutTile(2 + 2 * m + i / 64, i % 64, statics[i][m]);
        for (int p = 0; p < Phases; p++)
            for (int m = 0; m < Modes; m++)
                for (int i = 0; i < tuples.Count; i++) PutTile(128 + 2 * (p * 8 + m) + i / 64, i % 64, tuples[i][p * Modes + m]);

        // ---------------- race nametables (2 x 1024 bytes: NT0 = picture x 0..255, NT1 = 256..511)
        var nt = new byte[2048];
        void SetNT(int pcol, int row, int tile) { int n = pcol / 32; nt[n * 1024 + row * 32 + (pcol % 32)] = (byte)tile; }
        void SetAttr(int pcol, int row, int pal)
        {
            int n = pcol / 32, c = pcol % 32;
            int a = n * 1024 + 960 + (row / 4) * 8 + c / 4;
            int shift = ((row % 4) / 2) * 4 + ((c % 4) / 2) * 2;
            nt[a] = (byte)((nt[a] & ~(3 << shift)) | (pal << shift));
        }
        for (int half = 0; half < 2; half++)
        {
            int hudRow = half * 16, skyRow = hudRow + 2, trackRow = hudRow + 6;
            // track
            for (int row = 0; row < 8; row++)
                for (int col = 0; col < 64; col++)
                {
                    int pos = row * 64 + col;
                    int tile = posKind[pos] == 0 ? posIdx[pos] : 128 + posIdx[pos];
                    SetNT(col, trackRow + row, tile);
                }
            // sky: rows skyRow..skyRow+2 visible at scroll 128 -> picture cols 16..47 (use all)
            var r2 = new Random(11);
            for (int col = 0; col < 64; col++)
            {
                SetNT(col, skyRow, r2.Next(6) == 0 ? 68 : (r2.Next(7) == 0 ? 69 : 0));
                bool tower = col % 9 == 4;
                SetNT(col, skyRow + 1, tower ? 70 : (r2.Next(10) == 0 ? 69 : 0));
                SetNT(col, skyRow + 2, (col % 9 == 4) ? 71 : (72 + (col & 1)));
                SetNT(col, skyRow + 3, 74);
            }
            // attributes: hud -> pal 1/2, sky -> 3, track -> 0
            for (int col = 0; col < 64; col += 2)
            {
                for (int row = hudRow; row < hudRow + 2; row++) SetAttr(col, row, 1 + half);
                for (int row = skyRow; row < skyRow + 4; row++) SetAttr(col, row, 3);
                for (int row = trackRow; row < trackRow + 8; row++) SetAttr(col, row, SkyBlock[col / 2, (row - trackRow) / 2] ? 3 : 0);
                if (half == 0) for (int row = 14; row < 16; row++) SetAttr(col, row, 1);   // black gap
            }
        }
        // separator rows 14,15 stay tile 0 (blank)
        File.WriteAllBytes(Path.Combine(root, "src/gen/race_nt.bin"), nt);

        // ---------------- sprites (bank 20/21 as one 2 KB bank at $1000)
        // pair 0 blank
        // big 24x40 -> 3 cols x 3 rows, pairs 46..54
        for (int r = 0; r < 3; r++) for (int c = 0; c < 3; c++)
            { int cc = c, rr = r; PutSprite16(46 + r * 3 + c, (x, y) => CarPx(cc * 8 + x, rr * 16 + y)); }
        // medium 16x26 -> 2 cols x 2 rows (bottom aligned), pairs 9..12
        for (int r = 0; r < 2; r++) for (int c = 0; c < 2; c++)
            { int cc = c, rr = r; PutSprite16(9 + r * 2 + c, (x, y) => ScaledCar(cc * 8 + x, rr * 16 + y - 6, 16, 26)); }
        // small 16x16 -> pairs 15,16
        for (int c = 0; c < 2; c++) { int cc = c; PutSprite16(15 + c, (x, y) => ScaledCar(cc * 8 + x, y, 16, 16)); }
        // tiny 8x8 at bottom of 8x16 -> pair 17
        PutSprite16(17, (x, y) => y < 8 ? 0 : ScaledCar(x, y - 8, 8, 8));
        // flames 18..20, smoke 21..23
        for (int f = 0; f < 3; f++) { int ff = f; PutSprite16(18 + f, (x, y) => FxColor(FlameArt[ff][y][x])); }
        for (int f = 0; f < 3; f++) { int ff = f; PutSprite16(21 + f, (x, y) => SmokeArt[ff][y][x] == 'w' ? 1 : 0); }
        // season trophy 32x48 -> 4 cols x 3 rows, pairs 64..75
        for (int r = 0; r < 3; r++) for (int c = 0; c < 4; c++)
            { int cc = c, rr = r; PutSprite16(64 + r * 4 + c, (x, y) => BigTrophyPx(cc * 8 + x, rr * 16 + y)); }
        // orange timing blocks (bottom aligned), 55 tiny / 56 small / 57 big:
        // colours (sprite palette 7) 1 white top, 2 orange, 3 red shade
        int Block(int x, int y, int w, int h)
        {
            int x0 = 4 - w / 2, y0 = 16 - h;
            if (x < x0 || x >= x0 + w || y < y0) return 0;
            if (y == y0 && h > 2) return 1;
            return x == x0 + w - 1 && w > 2 ? 3 : 2;
        }
        PutSprite16(55, (x, y) => Block(x, y, 2, 2));
        PutSprite16(56, (x, y) => Block(x, y, 4, 3));
        PutSprite16(57, (x, y) => Block(x, y, 6, 5));
        // christmas tree, 24x48 in three 8-wide columns: left lane bulbs, pole,
        // right lane (= left mirrored). Colours: 1 black, 2 lit bulb, 3 white outline
        int[,] NewImg() => new int[8, 16];
        void Bulb5(int[,] im, int cx, int cy, bool lit)
        {
            for (int dy = -2; dy <= 2; dy++) for (int dx = -2; dx <= 2; dx++)
                {
                    if (Math.Abs(dx) == 2 && Math.Abs(dy) == 2) continue;
                    int x = cx + dx, y = cy + dy;
                    if (x < 0 || x > 7 || y < 0 || y > 15) continue;
                    im[x, y] = (Math.Abs(dx) == 2 || Math.Abs(dy) == 2) ? 3 : (lit ? 2 : 1);
                }
        }
        void Arm(int[,] im, int y, int x0, int x1)
        { for (int x = x0; x <= x1; x++) { im[x, y - 1] = 3; im[x, y] = 1; im[x, y + 1] = 3; } }
        for (int v = 0; v < 4; v++)
        {   // 24..27: left box with pre-stage / stage bulbs
            var im = NewImg();
            for (int y = 0; y < 16; y++) for (int x = 0; x < 8; x++) im[x, y] = (y == 0 || y == 15 || x == 0) ? 3 : 1;
            Bulb5(im, 4, 4, (v & 1) != 0);
            Bulb5(im, 4, 10, (v & 2) != 0);
            PutSprite16(24 + v, (x, y) => im[x, y]);
        }
        {   // 28: middle of the box ("PRE-STAGE" / "STAGE" lettering suggested by dashes)
            var im = NewImg();
            for (int y = 0; y < 16; y++) for (int x = 0; x < 8; x++) im[x, y] = (y == 0 || y == 15) ? 3 : 1;
            foreach (int x in new[] { 1, 2, 4, 5, 6 }) { im[x, 4] = 3; im[x, 10] = 3; }
            PutSprite16(28, (x, y) => im[x, y]);
        }
        for (int v = 0; v < 2; v++)
        {   // 29/30: three amber bulbs off / on
            var im = NewImg();
            foreach (int cy in new[] { 2, 7, 12 }) { Bulb5(im, 3, cy, v == 1); Arm(im, cy, 6, 7); }
            PutSprite16(29 + v, (x, y) => im[x, y]);
        }
        int[,] Pole(int[] arms, bool foot)
        {
            var im = NewImg();
            for (int y = 0; y < 16; y++) { im[1, y] = 3; im[6, y] = 3; for (int x = 2; x < 6; x++) im[x, y] = 1; }
            foreach (int cy in arms) { Arm(im, cy, 0, 1); Arm(im, cy, 6, 7); for (int x = 2; x < 6; x++) im[x, cy - 1] = im[x, cy + 1] = 1; }
            if (foot) { for (int x = 0; x < 8; x++) { im[x, 13] = x == 0 || x == 7 ? 3 : 1; im[x, 14] = x == 0 || x == 7 ? 3 : 1; im[x, 15] = 3; } }
            return im;
        }
        { var im = Pole(new[] { 2, 7, 12 }, false); PutSprite16(31, (x, y) => im[x, y]); }
        for (int v = 0; v < 2; v++)
        {   // 32 none lit, 33 green (top) lit
            var im = NewImg();
            Bulb5(im, 3, 3, v == 1); Arm(im, 3, 6, 7);
            Bulb5(im, 3, 10, false); Arm(im, 10, 6, 7);
            PutSprite16(32 + v, (x, y) => im[x, y]);
        }
        // 34: only the red (bottom) lens, drawn in front of 32 with sprite palette 7 (3 = red)
        PutSprite16(34, (x, y) => Math.Abs(x - 3) <= 1 && Math.Abs(y - 10) <= 1 ? 3 : 0);
        { var im = Pole(new[] { 3, 10 }, true); PutSprite16(35, (x, y) => im[x, y]); }
        // chute 37,38,39
        for (int c = 0; c < 3; c++) { int cc = c; PutSprite16(37 + c, (x, y) => FxColor(ChuteArt[y][cc * 8 + x])); }


        // trophy 40..45: 24x32 gold cup (1 dark/base, 2 gold, 3 highlight)
        for (int r = 0; r < 2; r++) for (int c = 0; c < 3; c++)
            { int cc = c, rr = r; PutSprite16(40 + r * 3 + c, (x, y) => TrophyPx(cc * 8 + x, rr * 16 + y)); }

        // ---- waving flag: 8 frames, each two 2 KB banks (80 + 4k: font + flag tiles 0..63,
        // 82 + 4k: flag tiles 64..159 + pole tiles 224/225)
        for (int k = 0; k < 8; k++)
        {
            int b0 = 80 + 4 * k, b1 = 82 + 4 * k;
            for (int i = 0; i < 64; i++) PutTile(b0, i, GlyphTile(glyphs[i], 1));
            for (int ti = 0; ti < 160; ti++)
            {
                var t = new Tile();
                int tc = ti % 16, tr = ti / 16;
                for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++)
                        t.p[y * 8 + x] = (byte)FlagPx(tc * 8 + x, tr * 8 + y, k);
                if (ti < 64) PutTile(b0, 64 + ti, t); else PutTile(b1, ti - 64, t);
            }
            // 224 gold ball, 225 pole (palette: 1 grey, 2 white, 3 gold)
            var ball = new Tile();
            for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++)
                { double dx = x - 5.5, dy = y - 4.5; if (dx * dx + dy * dy < 7) ball.p[y * 8 + x] = 3; if (y == 7) ball.p[y * 8 + 5] = ball.p[y * 8 + 6] = 1; }
            PutTile(b1, 96, ball);
            var pole = new Tile();
            for (int y = 0; y < 8; y++) { pole.p[y * 8 + 5] = 2; pole.p[y * 8 + 6] = 1; }
            PutTile(b1, 97, pole);
        }
        File.WriteAllBytes(Path.Combine(root, "build/chr.bin"), chr);

        // ---------------- tables include
        var sb = new StringBuilder();
        sb.AppendLine("; generated by tools/gfxgen - do not edit");
        void Words(string name, ushort[] v)
        {
            sb.AppendLine($"{name}_lo: .byte " + string.Join(",", v.Select(x => (x & 255).ToString())));
            sb.AppendLine($"{name}_hi: .byte " + string.Join(",", v.Select(x => (x >> 8).ToString())));
        }
        Words("accel_tab", Physics.AccelTable());
        Words("drag_tab", Physics.DragTable());
        Words("chute_tab", Physics.ChuteTable());

        // music: pulse period for note n (n = 1 -> C2 ... ); 0 = rest
        var per = new ushort[97];
        for (int n = 1; n < 97; n++)
        {
            double f = 440.0 * Math.Pow(2, (35 + n - 69) / 12.0);
            per[n] = (ushort)Math.Min(2047, Math.Round(1789773.0 / (16 * f) - 1));
        }
        Words("note", per);
        string[] nn = { "C", "CS", "D", "DS", "E", "F", "FS", "G", "GS", "A", "AS", "B" };
        string[] fl = { "", "DB", "", "EB", "", "", "GB", "", "AB", "", "BB", "" };
        for (int n = 1; n < 97; n++)
        {
            int midi = 35 + n, o = midi / 12 - 1, s = midi % 12;
            sb.AppendLine($"N_{nn[s]}{o} = {n}");
            if (fl[s] != "") sb.AppendLine($"N_{fl[s]}{o} = {n}");
        }
        // opponent depth table: index = rel feet + 16 (rel -16..239) -> screen row offset r (0..255; 255 = not visible)
        var dep = new byte[256];
        for (int i = 0; i < 256; i++)
        {
            double d = i - 16;
            double z = 4096.0 / 60 + d * 6.67;
            double r = z > 1 ? 4096.0 / z : 999;
            dep[i] = (byte)(r > 120 ? 255 : Math.Round(r));
        }
        sb.AppendLine("opp_depth: .byte " + string.Join(",", dep));
        // shear scroll for 16 bands (r = 4b+2): camera at -40 (P1) / +40 (P2)
        sb.AppendLine("shear_p1: .byte " + string.Join(",", Enumerable.Range(0, 16).Select(b => (int)Math.Round(128 - 40.0 * (4 * b + 2) / 64))));
        sb.AppendLine("shear_p2: .byte " + string.Join(",", Enumerable.Range(0, 16).Select(b => (int)Math.Round(128 + 40.0 * (4 * b + 2) / 64))));
        File.WriteAllText(Path.Combine(root, "src/gen/tables.inc"), sb.ToString());
        Console.WriteLine("wrote chr.bin, race_nt.bin, tables.inc");
    }
}

static class Preview
{
    static readonly int[] NesRgb = {
        0x545454,0x001E74,0x081090,0x300088,0x440064,0x5C0030,0x540400,0x3C1800,0x202A00,0x083A00,0x004000,0x003C00,0x00323C,0,0,0,
        0x989698,0x084CC4,0x3032EC,0x5C1EE4,0x8814B0,0xA01464,0x982220,0x783C00,0x545A00,0x287200,0x087C00,0x007628,0x006678,0,0,0,
        0xECEEEC,0x4C9AEC,0x787CEC,0xB062EC,0xE454EC,0xEC58B4,0xEC6A64,0xD48820,0xA0AA00,0x74C400,0x4CD020,0x38CC6C,0x38B4CC,0x3C3C3C,0,0,
        0xECEEEC,0xA8CCEC,0xBCBCEC,0xD4B2EC,0xECAEEC,0xECAED4,0xECB4B0,0xE4C490,0xCCD278,0xB4DE78,0xA8E290,0x98E2B4,0xA0D6E4,0xA0A2A0,0,0 };
    public static void Render(string root)
    {
        var chr = File.ReadAllBytes(Path.Combine(root, "build/chr.bin"));
        var nt = File.ReadAllBytes(Path.Combine(root, "src/gen/race_nt.bin"));
        int[] pal = { 0x0F,0x00,0x10,0x30, 0x0F,0x30,0x2A,0x16, 0x0F,0x30,0x2A,0x12, 0x0F,0x00,0x28,0x30 };
        int[] p1 = Enumerable.Range(0, 16).Select(b => (int)Math.Round(128 - 40.0 * (4 * b + 2) / 64)).ToArray();
        int[] p2 = Enumerable.Range(0, 16).Select(b => (int)Math.Round(128 + 40.0 * (4 * b + 2) / 64)).ToArray();
        var img = new int[256 * 240];
        for (int y = 0; y < 240; y++)
        {
            int half = y >= 128 ? 1 : 0, ly = y - half * 128;
            int scroll; bool track = false;
            if (ly < 16) scroll = 0; else if (ly < 48) scroll = 128;
            else if (ly < 112) { track = true; int b = (ly - 48) / 4; scroll = half == 0 ? p1[b] : p2[b]; }
            else scroll = 0;
            for (int x = 0; x < 256; x++)
            {
                int px = (x + scroll) & 511; int n = px / 256; int col = (px % 256) / 8; int row = y / 8;
                int tile = nt[n * 1024 + row * 32 + col];
                int bank = tile < 128 ? (track ? 2 : 0) + tile / 64 : 10 + (tile - 128) / 64;
                int ti = tile % 64;
                int off = bank * 1024 + ti * 16 + (y % 8); int bit = 7 - (px % 8);
                int c = ((chr[off] >> bit) & 1) | (((chr[off + 8] >> bit) & 1) << 1);
                int a = nt[n * 1024 + 960 + (row / 4) * 8 + col / 4];
                int sh = ((row % 4) / 2) * 4 + ((col % 4) / 2) * 2;
                int p = (a >> sh) & 3;
                img[y * 256 + x] = NesRgb[c == 0 ? 0x0F : pal[p * 4 + c]];
            }
        }
        // BMP
        using var fs = File.Create(Path.Combine(root, "build/preview.bmp"));
        using var bw = new BinaryWriter(fs);
        int w = 512, h = 480, size = 54 + w * h * 3;
        bw.Write((byte)'B'); bw.Write((byte)'M'); bw.Write(size); bw.Write(0); bw.Write(54);
        bw.Write(40); bw.Write(w); bw.Write(h); bw.Write((short)1); bw.Write((short)24); bw.Write(0); bw.Write(w * h * 3); bw.Write(2835); bw.Write(2835); bw.Write(0); bw.Write(0);
        for (int y = h - 1; y >= 0; y--) for (int x = 0; x < w; x++) { int v = img[(y / 2) * 256 + x / 2]; bw.Write((byte)v); bw.Write((byte)(v >> 8)); bw.Write((byte)(v >> 16)); }
    }
}

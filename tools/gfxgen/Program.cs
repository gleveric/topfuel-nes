if (args.Length > 0 && args[0] == "tune") { Physics.Tune(); return; }
string root = args.Length > 0 ? args[0] : Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "../../../../.."));
Gfx.Build(root);
Preview.Render(root);


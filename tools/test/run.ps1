param([string]$Script = "race.lua", [int]$Burn = 168, [int]$Launch = 18)
$root = Resolve-Path "$PSScriptRoot\..\.."
$syms = @{}
Get-Content "$root\build\topfuel.dbg" | ForEach-Object { if ($_ -match '^sym\s.*name="([^"]+)".*val=0x([0-9A-Fa-f]+)') { $syms[$Matches[1]] = $Matches[2] } }
$s = Get-Content "$PSScriptRoot\$Script" -Raw
foreach ($k in $syms.Keys) { $s = $s.Replace("%$k%", $syms[$k]) }
$s = $s.Replace("%burn%", "$Burn").Replace("%launch%", "$Launch")
$tmp = "$root\build\run_gen.lua"; Set-Content $tmp $s
Remove-Item "$root\build\shots\*" -ErrorAction SilentlyContinue
$md = "C:\Users\gleve\AppData\Local\Microsoft\WinGet\Packages\SourMesen.Mesen2_Microsoft.Winget.Source_8wekyb3d8bbwe"
# temporary portable-mode settings so the test runner has controllers and Lua file access;
# removed afterwards so your normal Mesen setup is untouched (keeps the run's .sav out too)
$cfg = "$md\settings.json"
Set-Content $cfg '{ "Debug": { "ScriptWindow": { "AllowIoOsAccess": true } }, "Nes": { "Port1": { "Type": "NesController" }, "Port2": { "Type": "NesController" } } }'
$p = Start-Process "$md\Mesen.exe" -ArgumentList "--testrunner", "`"$root\topfuel.nes`"", "`"$tmp`"" -PassThru -NoNewWindow; $h = $p.Handle
if (-not $p.WaitForExit(400000)) { Stop-Process -Id $p.Id -Force; "killed" }
"exit=$($p.ExitCode)"
Remove-Item $cfg -ErrorAction SilentlyContinue
Remove-Item "$md\Saves", "$md\Debugger" -Recurse -Force -ErrorAction SilentlyContinue
Get-Content "$root\build\shots\race_log.txt" -ErrorAction SilentlyContinue



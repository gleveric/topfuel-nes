# Builds topfuel.nes: regenerates graphics/tables, assembles and links.
param([switch]$NoGen)
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
Push-Location $root
try {
    New-Item -ItemType Directory -Force build | Out-Null
    if (-not $NoGen) {
        dotnet run -c Release --project tools/gfxgen -- $root | Write-Host
        if ($LASTEXITCODE -ne 0) { throw "gfxgen failed" }
    }
    & tools/cc65/bin/ca65.exe -I src --bin-include-dir . -g -o build/main.o src/main.s
    if ($LASTEXITCODE -ne 0) { throw "ca65 failed" }
    & tools/cc65/bin/ld65.exe -C nes.cfg -o topfuel.nes -m build/map.txt --dbgfile build/topfuel.dbg build/main.o
    if ($LASTEXITCODE -ne 0) { throw "ld65 failed" }
    Write-Host "built topfuel.nes"
} finally { Pop-Location }

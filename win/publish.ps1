# Build a release Ledgelings.exe for Windows x64: one self-contained folder under win/build.
#   powershell -ExecutionPolicy Bypass -File win/publish.ps1
#   powershell -ExecutionPolicy Bypass -File win/publish.ps1 -SingleFile   # one exe, needs no .NET installed
param([switch]$SingleFile)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$out = Join-Path $PSScriptRoot "build"
# TinyASR first: the project takes the DLL, and the GPL's texts, only when it is there. Without Rust or the MSVC
# tools the app is built all the same: Settings > Dictation then greys out writing it down on the device.
$tiny = Join-Path $PSScriptRoot "build-tinyasr/tinyasr.dll"
foreach ($old in @($tiny, (Join-Path $out "tinyasr.dll"), (Join-Path $out "licences"))) {
    if (Test-Path $old) { Remove-Item $old -Recurse -Force }   # an earlier build's must not pass for this one's
}
$why = ""
try {
    $global:LASTEXITCODE = 0
    & (Join-Path $PSScriptRoot "build-tinyasr.ps1")
    if ($LASTEXITCODE -ne 0) { $why = "cargo ended with code $LASTEXITCODE" }
    elseif (-not (Test-Path $tiny)) { $why = "no tinyasr.dll was made" }
}
catch { $why = $_.Exception.Message }
if ($why) {
    if (Test-Path $tiny) { Remove-Item $tiny -Force }
    Write-Warning "TinyASR was not built: $why"
    Write-Warning "Building Ledgelings WITHOUT dictation on the device. Everything else works. To have it, install Rust (https://rustup.rs) with the MSVC build tools and run this again."
}
$args = @("publish", "Ledgelings/Ledgelings.csproj", "-c", "Release", "-r", "win-x64", "-o", $out, "-nologo")
if ($SingleFile) { $args += @("--self-contained", "true", "-p:PublishSingleFile=true", "-p:IncludeNativeLibrariesForSelfExtract=true") }
else { $args += @("--self-contained", "false") }
& dotnet @args
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
if ($why) { Write-Host "built $out\Ledgelings.exe, without TinyASR" } else { Write-Host "built $out\Ledgelings.exe, with TinyASR (GPL v3 or later as a whole)" }

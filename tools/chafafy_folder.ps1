param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$InputDir,
    [string]$OutputDir = "",
    [string]$Size = "64x36",
    [string]$Symbols = "ascii+half+solid+space",
    [int]$FontSize = 16,
    [switch]$SaveAnsi
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$pyArgs = @("$scriptDir\chafafy_folder.py", $InputDir, "--size", $Size, "--symbols", $Symbols, "--font-size", $FontSize)
if ($OutputDir -ne "") { $pyArgs += @("--output", $OutputDir) }
if ($SaveAnsi) { $pyArgs += "--save-ansi" }

& python @pyArgs

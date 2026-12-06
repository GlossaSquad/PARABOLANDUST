param(
    [ValidateSet("local_fx", "fastsd")]
    [string]$Backend = "local_fx",
    [string]$FastSdUrl = "http://127.0.0.1:8000",
    [string]$Only = "",
    [int]$PixelH = 128,
    [int]$Colors = 40
)

$scriptPath = Join-Path $PSScriptRoot "eerie_sprite_pipeline.py"
$argsList = @(
    $scriptPath,
    "--backend", $Backend,
    "--fastsd-url", $FastSdUrl,
    "--pixel-h", $PixelH,
    "--colors", $Colors
)
if (-not [string]::IsNullOrWhiteSpace($Only)) {
    $argsList += @("--only", $Only)
}

python @argsList
exit $LASTEXITCODE

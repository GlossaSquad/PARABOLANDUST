$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
python (Join-Path $root "package_linux.py") @args
exit $LASTEXITCODE

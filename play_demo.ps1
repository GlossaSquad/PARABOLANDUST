$root = Split-Path -Parent $MyInvocation.MyCommand.Path
& "$root\godot\Godot_v4.7.2-stable_win64_console.exe" --path "$root\parabolan-dust"

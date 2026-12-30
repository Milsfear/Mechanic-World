param([string]$Godot = "godot")
$failed = @()
New-Item -ItemType Directory -Force -Path build | Out-Null
$cases = Get-ChildItem tests -Filter *.gd | Where-Object BaseName -NotIn 'benchmark','restart' | Select-Object -ExpandProperty BaseName
foreach ($case in ($cases + @('restart-write','restart-read'))) {
    $name, $mode = $case.Split('-')
    $extra = @()
    if ($mode) { $extra = @("--","--$mode") }
    $log = & $Godot --headless --log-file "$env:TEMP/mechanic-$case.log" --fixed-fps 60 --quit-after 12000 --script "tests/$name.gd" @extra 2>&1
    $code = $LASTEXITCODE
    Write-Output $case
    $log
    if ($code -ne 0 -or ($log -match 'ERROR:') -or !($log -match 'failures: 0$')) {
        $failed += $case
    }
}
if ($failed.Count) {
    throw "Сбой или незавершённый сценарий — $failed"
}

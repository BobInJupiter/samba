param([string]$LazBuild='C:\lazarus\lazbuild.exe')
$ErrorActionPreference='Stop'
$project=Split-Path $PSScriptRoot
$runtime=Join-Path $project '$Samba'
$debug="$project\Build\Debug"
[IO.Directory]::CreateDirectory($debug)|Out-Null
[xml]$lpi=Get-Content -LiteralPath "$project\Source\samba.lpi" -Raw
$v=$lpi.CONFIG.ProjectOptions.VersionInfo
$expected="$($v.MajorVersionNr.Value).$($v.MinorVersionNr.Value).$($v.RevisionNr.Value).0"
. "$PSScriptRoot\Icon.ps1"
$iconBytes=Update-SambaIconResource $project $LazBuild
Push-Location -LiteralPath "$project\Source"
try {
    foreach($mode in 'Debug','Release'){
        $log="$project\Build\$mode.log"
        $out=if($mode -eq 'Debug'){$debug}else{$runtime}
        $units=if($mode -eq 'Debug'){$debug}else{"$project\Build"}
        $start=[datetime]::UtcNow.AddSeconds(-2)
        & $LazBuild -B "--build-mode=$mode" samba.lpi *> $log
        if($LASTEXITCODE){Get-Content $log -Tail 15;throw "$mode compilation failed"}
        [SambaIconAudit]::Verify("$out\samba.exe",$iconBytes)
        "PASS $mode MAINICON and ten images"
        $exe=Get-Item -LiteralPath "$out\samba.exe"
        if($exe.LastWriteTimeUtc -lt $start -or $exe.VersionInfo.FileVersion -ne $expected){throw "Stale or wrong $mode executable"}
        if(!(Test-Path -LiteralPath "$units\i386-win32\unit1.ppu")){throw 'Incorrect unit path'}
        "$mode $expected $($exe.Length) bytes"
    }
    Copy-Item "$project\Build\Release.log" "$project\Build\candidate-build.log" -Force
    Get-ChildItem -LiteralPath $runtime -Force|Where-Object Name -ne 'samba.exe'|Copy-Item -Destination $debug -Recurse -Force
} finally {Pop-Location}
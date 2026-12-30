$ErrorActionPreference='Stop'
& "$PSScriptRoot\RotatedTwos.ps1"
$project=Split-Path $PSScriptRoot
$compiler='C:\lazarus\fpc\3.2.2\bin\x86_64-win64\ppc386.exe'
$rt=Join-Path $project '$Samba'
. "$PSScriptRoot\Icon.ps1"
$ico=[IO.File]::ReadAllBytes("$project\Source\samba.ico")
[SambaIconAudit]::Verify("$rt\samba.exe",$ico)
[SambaIconAudit]::Verify("$project\Build\Debug\samba.exe",$ico)
$version=(Get-Item "$rt\samba.exe").VersionInfo.FileVersion
if($version -ne (Get-Item "$project\Build\Debug\samba.exe").VersionInfo.FileVersion){throw 'Mismatched versions'}
Push-Location "$project\Build"
try{
    & $compiler -B -Cr -Co '-FE.' '-FU.' '..\Scripts\CheckRuntime.pas'
    if($LASTEXITCODE){throw 'Probe compile failed'}
    & python -u "$PSScriptRoot\Package.py" (Get-Process -Id $PID).Path
    if($LASTEXITCODE){throw 'Package checks failed'}
}finally{Pop-Location}
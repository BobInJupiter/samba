$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
. "$PSScriptRoot\Icon.ps1"
$ico=[IO.File]::ReadAllBytes("$root\Source\samba.ico")
foreach($case in 'direct','shared','temporary','persistent'){
 $base=Join-Path "$root\Build" ("audit-$case-"+[guid]::NewGuid())
 $src="$base\Source"
 $rt=Join-Path $base '$Samba'
 New-Item -ItemType Directory -Path $src,$rt,"$base\Scripts","$base\Build\Debug"|Out-Null
 foreach($name in Get-Content "$PSScriptRoot\source-files.txt"){
   if(!$name -or ($case -ne 'direct' -and $name -eq 'MainIcon.res')){continue}
   Copy-Item -LiteralPath "$root\Source\$name" -Destination $src
 }
 Copy-Item "$PSScriptRoot\Build-Both.ps1","$PSScriptRoot\Icon.ps1" -Destination "$base\Scripts"
 $file="$src\samba.ico"
 $share=if($case -eq 'shared'){'Read'}else{'None'}
 $lock=[IO.File]::Open($file,'Open','Read',$share)
 try{
    if($case -eq 'direct'){
      Push-Location -LiteralPath $src
      try{
       foreach($mode in 'Release','Debug'){
        & C:\lazarus\lazbuild.exe -B "--build-mode=$mode" samba.lpi *> "$base\$mode.log"
        if($LASTEXITCODE){throw "direct $mode"}
       }
      }finally{Pop-Location}
    }elseif($case -eq 'persistent'){
       $failed=$false
       try{ & "$base\Scripts\Build-Both.ps1" }catch{if($_.Exception.Message -notlike '*Cannot read samba.ico*'){throw};$failed=$true}
       if(!$failed -or (Test-Path "$rt\samba.exe") -or (Test-Path "$base\Build\Debug\samba.exe")){throw 'unsafe lock outcome'}
       'PASS persistent lock stopped before compile'
       $lock.Dispose()
       & "$base\Scripts\Build-Both.ps1"
    }elseif($case -eq 'temporary'){
       $job=Start-ThreadJob -ArgumentList $lock -ScriptBlock {param($handle) Start-Sleep -Milliseconds 650;$handle.Dispose()}
       & "$base\Scripts\Build-Both.ps1" 3> "$base\warnings.txt"
       Receive-Job $job -Wait -AutoRemoveJob
       if(!(Select-String -Path "$base\warnings.txt" -Pattern 'busy')){throw 'retry not reached'}
    }else{ & "$base\Scripts\Build-Both.ps1" }
    foreach($exe in "$rt\samba.exe","$base\Build\Debug\samba.exe"){[SambaIconAudit]::Verify($exe,$ico)}
    "PASS $case both fresh builds"
 }finally{$lock.Dispose()}
}
$bad=$ico.Clone()
$bad[$bad.Length-1]=$bad[$bad.Length-1] -bxor 1
$rejected=$false
try{[SambaIconAudit]::Verify("$rt\samba.exe",$bad)}catch{if($_.Exception.Message -notlike '*Incorrect icon image*'){throw};$rejected=$true}
if(!$rejected){throw 'undetected mismatch'}
'PASS altered reference rejected'

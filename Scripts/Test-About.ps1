$ErrorActionPreference='Stop'
$d=Split-Path $PSScriptRoot
$rt=Join-Path $d '$Samba'
$version=(Get-Item -LiteralPath (Join-Path $rt 'samba.exe')).VersionInfo.FileVersionRaw
$minorText=if($version.Minor -eq 0){'0'}else{'{0:D2}' -f $version.Minor}
$label='v{0}.{1}' -f $version.Major,$minorText
if($version.Major -ne 39 -or $version.Minor -ne 0){$label+=" Stage $($version.Build)"}
$t="$d\Build\About test $([guid]::NewGuid())"
New-Item -ItemType Directory "$t\src"|Out-Null
Copy-Item -LiteralPath ($d+'\$Samba\Licenses') -Destination $t -Recurse
Copy-Item "$d\Source\*.pas","$d\Source\*.lfm","$d\Source\*.inc" -Destination "$t\src"
$unit="$t\src\uabout.pas"
$s=[IO.File]::ReadAllText($unit)
$s=$s.Replace('LCLIntf.OpenDocument(Page)','TestOpen(Page)').Replace('procedure TForm2.LicensesClick(Sender:TObject);',@'
function TestOpen(const Page:string):boolean;
begin
 WriteLn('OPEN ',Page);
 Result:=True
end;
procedure TForm2.LicensesClick(Sender:TObject);
'@)
$s=$s.Replace('GetAppConfigDir(False)','ExtractFilePath(Application.ExeName)')
[IO.File]::WriteAllText($unit,$s)
Push-Location $t
try{
@'
program CheckAbout;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, Controls, StdCtrls, SysUtils, uabout;
var host:TForm; f:TForm2; i,pass,total:integer; btn:TButton; c:TControl; versionFound:Boolean;
begin
 Assign(Output,'result.txt'); Rewrite(Output);
 try
 Application.Initialize; Application.ShowMainForm:=False;
 host:=TForm.CreateNew(nil); f:=TForm2.Create(nil);
 for pass:=1 to 2 do begin
   f.ShowAbout(host,ParamStr(1));Application.ProcessMessages;
   total:=0;btn:=nil;versionFound:=False;
   for i:=0 to f.ControlCount-1 do begin
    c:=f.Controls[i];
    if (c is TLabel) and (c.Caption=ParamStr(1)) then versionFound:=True;
    if (c.Left<0) or (c.Top<0) or (c.Left+c.Width>f.ClientWidth) or (c.Top+c.Height>f.ClientHeight) then raise Exception.Create('clipped '+c.Caption);
    if (c is TButton) and (c.Caption='Licenses') then begin btn:=TButton(c);inc(total) end;
   end;
   if not versionFound then raise Exception.Create('version label');
   if (total<>1) or (btn.Left+btn.Width>=f.Button1.Left) then raise Exception.Create('buttons');
   btn.Click;f.Button1.Click;Application.ProcessMessages;
   if f.Visible then raise Exception.Create('close');
 end;
 except on E:Exception do begin writeln(E.Message);Close(Output);Halt(2) end end;
 Close(Output)
end.
'@|Set-Content checkabout.pas
$paths=Get-Content -LiteralPath "$d\Build\candidate-build.log"|ForEach-Object {if($_ -match 'Param\[\d+\]="(-FuC:\\lazarus[^"]+)"'){$Matches[1]}}
& 'C:\lazarus\fpc\3.2.2\bin\x86_64-win64\ppc386.exe' -WG -gl '-Fu.\src' '-FU.\src' -B -dLCL -dLCLwin32 @paths checkabout.pas *> compile.txt
if($LASTEXITCODE){Get-Content compile.txt -Tail 8;throw 'compile'}
$p=Start-Process -FilePath "$t\checkabout.exe" -WorkingDirectory $t -ArgumentList ('"'+$label+'"') -WindowStyle Hidden -PassThru
if(!$p.WaitForExit(12000)){$p.Kill();throw 'timeout'}
$lines=@(Get-Content result.txt)
if($p.ExitCode -or $lines.Count -ne 2 -or ($lines|Where-Object {$_ -ne "OPEN $t\Licenses\index.html"})){throw "$lines"}
'PASS About version, content bounds, Licenses target, Close and repeat'
}finally{Pop-Location}

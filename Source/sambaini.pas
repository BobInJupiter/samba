// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
unit SambaIni;
{$mode objfpc}{$H+}
interface
uses IniFiles;
type
  TSambaIniFile=class(TMemIniFile)
  private
    FFailed:Boolean;
  public
    procedure UpdateFile; override;
    property Failed:Boolean read FFailed;
  end;
function OpenSambaIni(const Path:string; StripQuotes:Boolean=True):TSambaIniFile;

implementation
uses Classes, SysUtils, Windows, SambaDiagnostics;
const Delays:array[0..2] of DWORD=(50,150,350);

procedure Trace(const Op,Status:string; Waits:integer; Code:DWORD);
begin
  SambaWriteDiagnostic('Samba_INI.log','Samba.ini',
    Format('%s %s waits=%d code=%d',[Op,Status,Waits,Code]));
end;

function OpenSambaIni(const Path:string; StripQuotes:Boolean):TSambaIniFile;
var opts:TIniFileOptions; waits:integer;
begin
  opts:=[];
  if StripQuotes then Include(opts,ifoStripQuotes);
  waits:=0;
  repeat
    try
      Result:=TSambaIniFile.Create(Path,opts);
      if waits>0 then Trace('read','recovered',waits,0);
      Exit;
    except
      on E:EFOpenError do begin
        if waits=Length(Delays) then begin
          // Never publish a blank substitute over inaccessible settings.
          SambaWriteDiagnostic('Samba_INI.log','Samba.ini','read unavailable after retries '+E.Message);
          Result:=TSambaIniFile.Create('',opts);
          Result.FFailed:=True;
          Exit;
        end;
        Windows.Sleep(Delays[waits]);
        Inc(waits);
      end;
    end;
  until False;
end;

procedure TSambaIniFile.UpdateFile;
var target,temp:string; id:TGUID; code:DWORD; waits:integer;
begin
  if FFailed or not Dirty then Exit;
  target:=FileName;
  waits:=0;
  try
    // Serialize once, in the same directory. A sharing conflict during
    // publication leaves the previous complete settings file intact.
    if CreateGUID(id)<>0 then raise EInOutError.Create('INI temporary name unavailable');
    temp:=target+'.'+GUIDToString(id)+'.tmp';
    try
      Rename(temp,False);
      try inherited UpdateFile; finally Rename(target,False); end;
      repeat
        if MoveFileExW(PWideChar(UnicodeString(temp)),PWideChar(UnicodeString(target)),
          MOVEFILE_REPLACE_EXISTING) then begin
          temp:='';
          if waits>0 then Trace('replace','recovered',waits,0);
          Exit;
        end;
        code:=Windows.GetLastError;
        if not (code in [ERROR_ACCESS_DENIED,ERROR_SHARING_VIOLATION,ERROR_LOCK_VIOLATION])
          or (waits=Length(Delays)) then begin
          FFailed:=True;
          Trace('replace','skipped',waits,code);
          Exit;
        end;
        Windows.Sleep(Delays[waits]);
        Inc(waits);
      until False;
    finally
      if (temp<>'') and FileExists(temp) and not SysUtils.DeleteFile(temp) then
        Trace('cleanup','failed',waits,Windows.GetLastError);
    end;
  except
    on E:Exception do begin
      FFailed:=True;
      SambaWriteDiagnostic('Samba_INI.log','Samba.ini','write skipped '+E.Message);
    end;
  end;
end;
end.
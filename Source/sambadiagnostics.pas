// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
unit SambaDiagnostics;
{$mode objfpc}{$H+}

interface

const
  DiagnosticLimit = 5*1024*1024;
  TraceMouseDetails = False;
  TraceStockDetails = False;
  TraceLayoutDetails = False;
  TraceAudioDetails = False;

procedure StartDiagnosticSession(const Version:string);
procedure SambaWriteDiagnostic(const FileName,Routine,Detail:string);

implementation

uses Windows, Classes, SysUtils;

var
  Folder,Header:string;
  Started:TStringList;

procedure StartDiagnosticSession(const Version:string);
var Old,Archive:string;
begin
  Started.Clear;
  Header:='=== Samba '+Version+' | session '+FormatDateTime('yyyy-mm-dd hh:nn:ss',Now)+' ==='+LineEnding;
  Folder:=GetEnvironmentVariable('LOCALAPPDATA');
  if Folder='' then Folder:=GetAppConfigDir(False)
  else Folder:=IncludeTrailingPathDelimiter(Folder)+'Samba';
  Folder:=IncludeTrailingPathDelimiter(Folder)+'Diagnostics'+PathDelim;
  // Only the retired Stage 18 trace moves. Never replace an earlier archive.
  try
    Old:=Folder+'Samba_PC_Samba_Stage18.log';
    Archive:=Folder+'Archive'+PathDelim;
    if FileExists(Old) and ForceDirectories(Archive) then
      Windows.MoveFileW(PWideChar(UnicodeString(Old)),
        PWideChar(UnicodeString(Archive+'Samba_PC_Samba_Stage18.log')));
  except
    // An inaccessible archive must not prevent startup.
  end;
end;

function Shift(const Source,Dest:string):boolean;
begin
  Result:=Windows.MoveFileExW(PWideChar(UnicodeString(Source)),
    PWideChar(UnicodeString(Dest)),MOVEFILE_REPLACE_EXISTING);
end;

function Rotate(const Path:string):boolean;
var Previous,Older:string;
begin
  Previous:=Path+'.1'; Older:=Path+'.2';
  // First move the active log to a free staging name. If it is locked,
  // the two generations remain intact. Recover an interrupted move.
  Result:=False;
  if not Windows.MoveFileW(PWideChar(UnicodeString(Path)),
    PWideChar(UnicodeString(Path+'.rotating'))) then Exit;
  if (not FileExists(Previous) or Shift(Previous,Older)) and
     Shift(Path+'.rotating',Previous) then Exit(True);
  if not RenameFile(Path+'.rotating',Path) then
    raise EInOutError.Create('Rotation interrupted: '+Path);
end;

// Keep each event together, including multiline PC layout and inventory reports.
// OPEN_ALWAYS opens an existing file without truncation, even after a failed move.
procedure AppendRecord(const Path,Detail:string);
var H:THandle; Payload,Staged:string; First,NewHeader:boolean; Count:Int64;
  procedure OpenAtEnd;
  begin
    H:=Windows.CreateFileW(PWideChar(UnicodeString(Path)),GENERIC_WRITE,
      FILE_SHARE_READ,nil,OPEN_ALWAYS,FILE_ATTRIBUTE_NORMAL,0);
    if H=INVALID_HANDLE_VALUE then RaiseLastOSError;
    Count:=FileSeek(H,Int64(0),fsFromEnd);
    if Count<0 then RaiseLastOSError;
  end;
begin
  First:=Started.IndexOf(Path)<0;
  if First then begin
    if not ForceDirectories(ExtractFileDir(Path)) then
      raise EInOutError.Create('Diagnostic directory unavailable');
    Staged:=Path+'.rotating';
    if FileExists(Staged) and not FileExists(Path) and not RenameFile(Staged,Path) then
      raise EInOutError.Create('Pending rotation: '+Path);
  end;
  H:=INVALID_HANDLE_VALUE;
  try
    OpenAtEnd;
    NewHeader:=First or (Count=0);
    Payload:=Detail+LineEnding;
    if (Count>0) and (Count+Length(Payload)+Ord(NewHeader)*Length(Header)>DiagnosticLimit) then begin
      Windows.CloseHandle(H);
      H:=INVALID_HANDLE_VALUE;
      // A locked generation postpones rotation. Continue the original file.
      if Rotate(Path) then NewHeader:=True;
      OpenAtEnd;
    end;
    if NewHeader then Payload:=Header+Payload;
    if FileWrite(H,Payload[1],Length(Payload))<>Length(Payload) then
      raise EInOutError.Create('Incomplete diagnostic write');
    if First then Started.Add(Path);
  finally
    if H<>INVALID_HANDLE_VALUE then Windows.CloseHandle(H);
  end;
end;

procedure SambaWriteDiagnostic(const FileName,Routine,Detail:string);
var Msg:string;
begin
  try
    AppendRecord(Folder+FileName,Detail);
  except
    on E:Exception do begin
      Msg:=FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz',Now)+' | '+Routine+
        ' | '+FileName+' | '+E.ClassName+': '+E.Message;
      try
        AppendRecord(Folder+'Samba_File_Errors.log',Msg);
      except
        try
          AppendRecord(IncludeTrailingPathDelimiter(GetTempDir(False))+'Samba_File_Errors.log',Msg);
        except
          // Never recurse or let a logging failure interrupt play.
        end;
      end;
    end;
  end;
end;

initialization
  Started:=TStringList.Create;
finalization
  Started.Free;
end.

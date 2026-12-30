// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
unit SambaStatistics;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, fpjson, jsonparser, SambaOptionsState;
type
  TCounts=array[0..4] of Integer;
  THandResult=record
    GameID,Stamp,Version,Ending:string;
    Rules:TSambaOptions;
    Number,PlayerHand,PCHand,PlayerTotal,PCTotal:Integer;
    Finished:Boolean;
    Human,Computer:TCounts;
  end;
  TResults=array of THandResult;
  TSide=record
    Wins,HandWins,HighestGame,HighestHand,Biggest,Closest,Outs:Integer;
    Sum:Int64;
    Melds:TCounts;
  end;
  TPerformance=record
    Hands,Games,HandTies,GameTies,Exhausted:Integer;
    Human,Computer:TSide;
  end;
  TFilters=array[0..7] of string;
function NewGameID:string;
function StatisticsPath:string;
function ReadResults(const Path:string):TResults;
function AppendResult(const Path:string; const R:THandResult):Boolean;
function FieldValue(const R:THandResult; Index:Integer):string;
function MatchesFilters(const R:THandResult;const Filters:TFilters):Boolean;
procedure Summarize(var P:TPerformance;const R:THandResult);
implementation
uses Windows;

function NewGameID:string;
var id:TGUID;
begin
  if CreateGUID(id)<>0 then Exit('');
  Result:=GUIDToString(id);
end;

function StatisticsPath:string;
begin
  Result:=IncludeTrailingPathDelimiter(GetAppConfigDir(False))+'SambaStatistics.json';
end;

function EncodeHand(const R:THandResult):TJSONObject;
var i:integer; a,b:TJSONArray;
begin
  Result:=TJSONObject.Create;
  Result.Add('gameID',R.GameID);
  Result.Add('date',R.Stamp);
  Result.Add('version',R.Version);
  Result.Add('options',EncodeOptions(R.Rules));
  Result.Add('hand',R.Number);
  Result.Add('ending',R.Ending);
  Result.Add('finished',R.Finished);
  Result.Add('playerHand',R.PlayerHand);
  Result.Add('pcHand',R.PCHand);
  Result.Add('playerTotal',R.PlayerTotal);
  Result.Add('pcTotal',R.PCTotal);
  a:=TJSONArray.Create; b:=TJSONArray.Create;
  Result.Add('playerMelds',a); Result.Add('pcMelds',b);
  for i:=0 to 4 do begin a.Add(R.Human[i]); b.Add(R.Computer[i]); end;
end;

function ReadResults(const Path:string):TResults;
var f:TFileStream; doc:TJSONData; rows:TJSONArray; obj:TJSONObject; i,j:integer;
begin
  Result:=nil;
  if not FileExists(Path) then begin
    if FileExists(Path+'.bak') then raise Exception.Create('Missing statistics file. Preserve the backup.');
    Exit;
  end;
  f:=TFileStream.Create(Path,fmOpenRead or fmShareDenyWrite);
  try doc:=GetJSON(f); finally f.Free; end;
  try
    if not (doc is TJSONArray) then raise Exception.Create('Invalid statistics file');
    rows:=TJSONArray(doc);
    SetLength(Result,rows.Count);
    for i:=0 to High(Result) do with Result[i] do begin
      obj:=rows.Objects[i];
      GameID:=obj.Strings['gameID']; Stamp:=obj.Strings['date'];
      Version:=obj.Strings['version']; Ending:=obj.Strings['ending'];
      Number:=obj.Integers['hand']; Finished:=obj.Booleans['finished'];
      PlayerHand:=obj.Integers['playerHand']; PCHand:=obj.Integers['pcHand'];
      PlayerTotal:=obj.Integers['playerTotal']; PCTotal:=obj.Integers['pcTotal'];
      Rules.JokerCount:=obj.Objects['options'].Integers['jokerCount'];
      Rules:=DecodeOptions(obj,Rules);
      for j:=0 to 4 do begin
        Human[j]:=obj.Arrays['playerMelds'].Integers[j];
        Computer[j]:=obj.Arrays['pcMelds'].Integers[j];
      end;
    end;
  finally doc.Free; end;
end;

procedure ReplaceFileWithRetry(const FromPath,ToPath:string);
const MOVEFILE_WRITE_THROUGH = $00000008; var attempt,code:integer;
begin
  for attempt:=0 to 3 do begin
    if Windows.MoveFileExW(PWideChar(UnicodeString(FromPath)),PWideChar(UnicodeString(ToPath)),
      MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then Exit;
    code:=Windows.GetLastError;
    if (attempt=3) or ((code<>5) and (code<>32)) then RaiseLastOSError(code);
    case attempt of
      0: Windows.Sleep(100);
      1: Windows.Sleep(250);
      2: Windows.Sleep(500);
    end;
  end;
end;

function AppendResult(const Path:string; const R:THandResult):Boolean;
var rows:TResults; i,last:integer; payload:string; data:TJSONArray;
    f:TFileStream; guard:THandle;
begin
  Result:=False;
  if (R.GameID='') or (R.Number<1) then Exit;
  ForceDirectories(ExtractFileDir(Path));
  guard:=Windows.CreateFileW(PWideChar(UnicodeString(Path+'.lock')),GENERIC_WRITE,0,nil,
    OPEN_ALWAYS,FILE_FLAG_DELETE_ON_CLOSE,0);
  if guard=INVALID_HANDLE_VALUE then RaiseLastOSError;
  try
    rows:=ReadResults(Path);
    last:=0;
    for i:=0 to High(rows) do if SameText(rows[i].GameID,R.GameID) then begin
      if rows[i].Finished or (rows[i].Number>=R.Number) then Exit;
      last:=rows[i].Number;
    end;
    // A gap means that this installation lacks the preceding results.
    if last+1<>R.Number then Exit;
    data:=TJSONArray.Create;
    try
      for i:=0 to High(rows) do data.Add(EncodeHand(rows[i]));
      data.Add(EncodeHand(R));
      payload:=data.AsJSON;
    finally data.Free; end;
    f:=TFileStream.Create(Path+'.new',fmCreate);
    try
      f.WriteBuffer(payload[1],Length(payload));
      if not Windows.FlushFileBuffers(f.Handle) then RaiseLastOSError;
    finally f.Free; end;
    if FileExists(Path) then begin
      if not Windows.CopyFileW(PWideChar(UnicodeString(Path)),PWideChar(UnicodeString(Path+'.prior')),False)
        then RaiseLastOSError;
      ReplaceFileWithRetry(Path+'.prior',Path+'.bak');
    end;
    ReplaceFileWithRetry(Path+'.new',Path);
    Result:=True;
  finally Windows.CloseHandle(guard); end;
end;

function FieldValue(const R:THandResult; Index:Integer):string;
begin
  Result:='';
  with R.Rules do case Index of
    0: Result:=PlayerName;
    1: Result:=R.Version;
    2: Result:=IntToStr(JokerCount);
    3: if WildAllowed then Result:='Allowed' else Result:='Off';
    4: if WildMixLimit=2 then Result:='5+2' else Result:='4+3';
    5: if SambaRequired then Result:='Samba + other' else Result:='Pure + mixed';
    6: if Target10000 then Result:='10,000' else Result:='15,000';
    7: if RefillLimit<0 then Result:='Unlimited' else Result:=IntToStr(RefillLimit);
  end;
end;

function MatchesFilters(const R:THandResult;const Filters:TFilters):Boolean;
var i:integer;
begin
  for i:=0 to 7 do if (Filters[i]<>'') and not SameText(Filters[i],FieldValue(R,i)) then Exit(False);
  Result:=True;
end;

procedure Summarize(var P:TPerformance;const R:THandResult);
  procedure AddSide(var S:TSide; hand,other,total,opponent:integer;const Counts:TCounts; wentOut:boolean);
  var i,margin:integer;
  begin
    Inc(S.Sum,hand);
    if hand>other then Inc(S.HandWins);
    if (P.Hands=1) or (hand>S.HighestHand) then S.HighestHand:=hand;
    if wentOut then Inc(S.Outs);
    for i:=0 to 4 do Inc(S.Melds[i],Counts[i]);
    if not R.Finished then Exit;
    if (P.Games=1) or (total>S.HighestGame) then S.HighestGame:=total;
    margin:=total-opponent;
    if margin>0 then begin
      Inc(S.Wins);
      if margin>S.Biggest then S.Biggest:=margin;
      if (S.Closest=0) or (margin<S.Closest) then S.Closest:=margin;
    end;
  end;
begin
  Inc(P.Hands);
  if R.PlayerHand=R.PCHand then Inc(P.HandTies);
  if R.Ending='Stock' then Inc(P.Exhausted);
  if R.Finished then begin
    Inc(P.Games);
    if R.PlayerTotal=R.PCTotal then Inc(P.GameTies);
  end;
  AddSide(P.Human,R.PlayerHand,R.PCHand,R.PlayerTotal,R.PCTotal,R.Human,R.Ending='Player');
  AddSide(P.Computer,R.PCHand,R.PlayerHand,R.PCTotal,R.PlayerTotal,R.Computer,R.Ending='PC');
end;
end.

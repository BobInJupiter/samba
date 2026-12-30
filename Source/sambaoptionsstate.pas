// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
unit SambaOptionsState;
{$mode objfpc}{$H+}
interface
uses SysUtils, IniFiles, SambaIni, fpjson;

type
  TSambaOptions = record
    PlayerName: string[16];
    JokerCount, WildMixLimit, RefillLimit: Integer;
    WildAllowed, SambaRequired, Target10000: Boolean;
  end;

function ReadPreferredName(const path:string):string;
function WritePreferredName(const path,name:string):Boolean;
function OptionChanges(const A,B:TSambaOptions; IncludeName:Boolean=True):string;
function ReadDefaults(const path:string; legacyTarget:Boolean):TSambaOptions;
function WriteDefaults(const path:string; const O:TSambaOptions):Boolean;
function EncodeOptions(const O:TSambaOptions):TJSONObject;
function DecodeOptions(parent:TJSONObject; const fallback:TSambaOptions):TSambaOptions;
function DefaultChoice(row:integer; const O:TSambaOptions):boolean;

function DisplayName(const Value:string):string;
implementation

function DisplayName(const Value:string):string;
var i:integer;
begin
  Result:=Trim(Value);
  if Result='' then Exit('Player');
  if (Length(Result)>16) or SameText(Result,'PC') then Exit('');
  for i:=1 to Length(Result) do
    if not (Result[i] in ['A'..'Z','a'..'z','0'..'9',' ','.','-']) then Exit('');
end;

function DefaultChoice(row:integer; const O:TSambaOptions):boolean;
begin
  case row of
    0,1: Result:=(row=0)=(O.JokerCount=9);
    2,3: Result:=(row=2)=O.WildAllowed;
    4,5: Result:=O.WildAllowed and (O.WildMixLimit=row-2);
    6,7: Result:=(row=7)=O.SambaRequired;
    else Result:=False;
  end;
end;

// An empty change list means the two sets agree, including a disabled mix.
function OptionChanges(const A,B:TSambaOptions; IncludeName:Boolean):string;
var changes:string;
  procedure Add(const text:string);
  begin
    if changes<>'' then changes:=changes+', ';
    changes:=changes+text;
  end;
begin
  changes:='';
  if IncludeName and (A.PlayerName<>B.PlayerName) then Add('Name='+B.PlayerName);
  if A.JokerCount<>B.JokerCount then Add('Jokers='+IntToStr(B.JokerCount));
  if A.WildAllowed<>B.WildAllowed then
    if B.WildAllowed then Add('Wild canastas=Allowed') else Add('Wild canastas=Not allowed');
  if A.WildMixLimit<>B.WildMixLimit then
    if B.WildMixLimit=2 then Add('Wild mix=5+2') else Add('Wild mix=4+3');
  if A.SambaRequired<>B.SambaRequired then
    if B.SambaRequired then Add('Going out=Samba+another canasta') else Add('Going out=Pure+Mixed');
  if A.Target10000<>B.Target10000 then
    if B.Target10000 then Add('Winning score=10,000') else Add('Winning score=15,000');
  if A.RefillLimit<>B.RefillLimit then
    if B.RefillLimit<0 then Add('Stock replenishments=Unlimited')
    else Add('Stock replenishments='+IntToStr(B.RefillLimit));
  Result:=changes;
end;

const Section='DefaultOptions';
      ProfileSection='PlayerProfile';

function WritePreferredName(const path,name:string):Boolean;
var ini:TSambaIniFile; normalized:string;
begin
  Result:=False;
  normalized:=DisplayName(name);
  if normalized='' then Exit;
  ini:=OpenSambaIni(path,False);
  try
    if ini.Failed then Exit;
    ini.WriteString(ProfileSection,'PlayerName',normalized);
    ini.UpdateFile;
    Result:=not ini.Failed;
  finally ini.Free; end;
end;

function ReadPreferredName(const path:string):string;
var ini:TSambaIniFile; migrate:Boolean;
begin
  ini:=OpenSambaIni(path,False);
  try
    // Keep the legacy key intact for older GOODTEST versions.
    migrate:=not ini.Failed and not ini.ValueExists(ProfileSection,'PlayerName')
      and ini.ValueExists(Section,'PlayerName');
    Result:=DisplayName(ini.ReadString(ProfileSection,'PlayerName',
      ini.ReadString(Section,'PlayerName','Player')));
    if Result='' then Result:='Player';
  finally ini.Free; end;
  if migrate then WritePreferredName(path,Result);
end;

function WriteDefaults(const path:string; const O:TSambaOptions):Boolean;
var ini:TSambaIniFile;
begin
  ini:=OpenSambaIni(path,False);
  try
    // The six default rules are independent of the player profile.
    ini.WriteInteger(Section,'JokerCount',O.JokerCount);
    ini.WriteBool(Section,'AllowWildCanastas',O.WildAllowed);
    ini.WriteInteger(Section,'WildMixMaxMinority',O.WildMixLimit);
    ini.WriteBool(Section,'RequireSambaToGoOut',O.SambaRequired);
    ini.WriteBool(Section,'Target10000',O.Target10000);
    ini.WriteInteger(Section,'StockRefillLimit',O.RefillLimit);
    ini.UpdateFile; Result:=not ini.Failed;
  finally ini.Free; end;
end;

function ReadDefaults(const path:string; legacyTarget:Boolean):TSambaOptions;
var ini:TSambaIniFile; migrate:boolean;
begin
  ini:=OpenSambaIni(path,False);
  try
    migrate:=(not ini.Failed) and not ini.SectionExists(Section);
    Result.PlayerName:='Player';
    Result.JokerCount:=ini.ReadInteger(Section,'JokerCount',ini.ReadInteger('Rules','JokerCount',9));
    Result.WildAllowed:=ini.ReadBool(Section,'AllowWildCanastas',ini.ReadBool('Rules','AllowWildCanastas',True));
    Result.WildMixLimit:=ini.ReadInteger(Section,'WildMixMaxMinority',ini.ReadInteger('Rules','WildMixMaxMinority',2));
    Result.SambaRequired:=ini.ReadBool(Section,'RequireSambaToGoOut',ini.ReadBool('Rules','RequireSambaToGoOut',False));
    Result.Target10000:=ini.ReadBool(Section,'Target10000',legacyTarget);
    Result.RefillLimit:=ini.ReadInteger(Section,'StockRefillLimit',ini.ReadInteger('Rules','StockRefillLimit',-1));
    if not (Result.JokerCount in [6,9]) then Result.JokerCount:=9;
    if Result.WildMixLimit<>3 then Result.WildMixLimit:=2;
    if (Result.RefillLimit< -1) or (Result.RefillLimit>3) then Result.RefillLimit:=-1;
  finally ini.Free; end;
  if migrate then WriteDefaults(path,Result);
end;

function EncodeOptions(const O:TSambaOptions):TJSONObject;
begin
  Result:=TJSONObject.Create;
  Result.Add('playerName',DisplayName(O.PlayerName));
  Result.Add('jokerCount',O.JokerCount);
  Result.Add('allowWildCanastas',O.WildAllowed);
  Result.Add('wildMixMaxMinority',O.WildMixLimit);
  Result.Add('requireSambaToGoOut',O.SambaRequired);
  if O.Target10000 then Result.Add('winningScore',10000) else Result.Add('winningScore',15000);
  Result.Add('stockRefillLimit',O.RefillLimit);
end;

// Legacy saves have no options object. New saves must contain all six fields.
function DecodeOptions(parent:TJSONObject; const fallback:TSambaOptions):TSambaOptions;
var obj:TJSONObject; target:integer;
  function Number(const key:string):integer;
  var v:TJSONData;
  begin
    v:=obj.Find(key);
    if (v=nil) or (v.JSONType<>jtNumber) or not TryStrToInt(v.AsString,Result) then
      raise Exception.Create('Invalid saved option '+key);
  end;
  function Flag(const key:string):boolean;
  var v:TJSONData;
  begin
    v:=obj.Find(key);
    if (v=nil) or (v.JSONType<>jtBoolean) then raise Exception.Create('Invalid saved option '+key);
    Result:=v.AsBoolean;
  end;
begin
  if parent.Find('options')=nil then Exit(fallback);
  if not (parent.Find('options') is TJSONObject) then raise Exception.Create('Invalid saved options');
  obj:=TJSONObject(parent.Find('options'));
  Result.PlayerName:=DisplayName(obj.Get('playerName',string(fallback.PlayerName)));
  if Result.PlayerName='' then Result.PlayerName:='Player';
  Result.JokerCount:=Number('jokerCount');
  Result.WildAllowed:=Flag('allowWildCanastas');
  Result.WildMixLimit:=Number('wildMixMaxMinority');
  Result.SambaRequired:=Flag('requireSambaToGoOut');
  target:=Number('winningScore');
  Result.Target10000:=target=10000;
  Result.RefillLimit:=Number('stockRefillLimit');
  if (Result.JokerCount<>fallback.JokerCount) or
     ((Result.WildMixLimit<>2) and (Result.WildMixLimit<>3)) or
     ((target<>10000) and (target<>15000)) or
     (Result.RefillLimit< -1) or (Result.RefillLimit>3) then
    raise Exception.Create('Invalid saved rules or deck size');
end;
end.


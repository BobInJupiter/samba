// Copyright (C) 2026 BobInJupiter for original human contributions only.
// GNU GPL v3, without warranty. See LICENSE.
unit SambaVersion;
{$mode objfpc}{$H+}

interface

function SambaShowsStage(Major,Minor:Integer):Boolean;

function SambaVersionNumber(Major,Minor:Integer):string;

implementation

uses SysUtils;

function SambaShowsStage(Major,Minor:Integer):Boolean;
begin
  Result:=(Major<>39) or (Minor<>0);
end;

function SambaVersionNumber(Major,Minor:Integer):string;
begin
  // Show major releases as 39.0 and retain historical labels such as 38.06.
  if Minor=0 then
    Result:=Format('%d.0',[Major])
  else
    Result:=Format('%d.%.2d',[Major,Minor]);
end;

end.

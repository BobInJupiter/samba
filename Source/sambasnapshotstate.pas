// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  Samba v33.1 stage 4: pointer-free card and layout snapshot DTO.
  Deliberately independent of live TForm1; no SDL surfaces or mutations.
  JSON field names match SambaSnapshotCodec.ValidateCardSnapshot.
*)
unit SambaSnapshotState;
{$mode objfpc}{$H+}
interface
uses SysUtils, fpjson, SambaSnapshotCodec;
const
  SAMBA_CARD_COUNT = 165;
type
  TSambaCardState = record
    Index, Owner, Value, CardCode, Joker, SequenceFlag: Integer;
    PhysicalId, OriginalCardCode: Integer;
    X, Y, RectX, RectY, RectW, RectH: Integer;
    PaintOrder, LockedGroupId: Integer;
    Locked, Rotated: Boolean;
  end;
  TSambaCardStates = array[1..SAMBA_CARD_COUNT] of TSambaCardState;
  TSambaVisualState = record
    Cards: TSambaCardStates;
    PaintSerial, LastCardInFront, NextLockedGroupId: Integer;
  end;
function EncodeVisualState(const State: TSambaVisualState): TJSONObject;
procedure DecodeVisualState(const Source: TJSONObject; out State: TSambaVisualState);
implementation
function RequiredInt(const O:TJSONObject; const K:string):Integer;
var D:TJSONData;
begin
  D:=O.Find(K);
  if (D=nil) or (D.JSONType<>jtNumber) then
    raise ESambaSnapshot.Create('Missing number: '+K);
  Result:=D.AsInteger;
end;
function RequiredBool(const O:TJSONObject; const K:string):Boolean;
var D:TJSONData;
begin
  D:=O.Find(K);
  if (D=nil) or (D.JSONType<>jtBoolean) then
    raise ESambaSnapshot.Create('Missing boolean: '+K);
  Result:=D.AsBoolean;
end;
function EncodeVisualState(const State:TSambaVisualState):TJSONObject;
var A:TJSONArray; C:TJSONObject; I:Integer;
begin
  Result:=TJSONObject.Create;
  try
    Result.Add('paintSerial',State.PaintSerial);
    Result.Add('lastCardInFront',State.LastCardInFront);
    Result.Add('nextLockedGroupId',State.NextLockedGroupId);
    A:=TJSONArray.Create;
    Result.Add('cards',A);
    for I:=1 to SAMBA_CARD_COUNT do begin
      C:=TJSONObject.Create;
      C.Add('index',I);
      C.Add('owner',State.Cards[I].Owner);
      C.Add('value',State.Cards[I].Value);
      C.Add('typ',State.Cards[I].CardCode);
      C.Add('physicalId',State.Cards[I].PhysicalId);
      C.Add('originalTyp',State.Cards[I].OriginalCardCode);
      C.Add('joker',State.Cards[I].Joker);
      C.Add('sequenz',State.Cards[I].SequenceFlag);
      C.Add('x',State.Cards[I].X);
      C.Add('y',State.Cards[I].Y);
      C.Add('rectX',State.Cards[I].RectX);
      C.Add('rectY',State.Cards[I].RectY);
      C.Add('rectW',State.Cards[I].RectW);
      C.Add('rectH',State.Cards[I].RectH);
      C.Add('paintOrder',State.Cards[I].PaintOrder);
      C.Add('lockedGroupId',State.Cards[I].LockedGroupId);
      C.Add('locked',State.Cards[I].Locked);
      C.Add('gedreht',State.Cards[I].Rotated);
      A.Add(C);
    end;
  except
    Result.Free;
    raise;
  end;
end;
procedure DecodeVisualState(const Source:TJSONObject; out State:TSambaVisualState);
var Tmp:TSambaVisualState; A:TJSONArray; C:TJSONObject; I,N:Integer;
begin
  // Validate before writing to caller's record. No partial restore on failure.
  ValidateCardSnapshot(Source,SAMBA_CARD_COUNT);
  Tmp.PaintSerial:=RequiredInt(Source,'paintSerial');
  Tmp.LastCardInFront:=RequiredInt(Source,'lastCardInFront');
  Tmp.NextLockedGroupId:=RequiredInt(Source,'nextLockedGroupId');
  if (Tmp.PaintSerial<0) or (Tmp.LastCardInFront<0) or
     (Tmp.LastCardInFront>SAMBA_CARD_COUNT) or (Tmp.NextLockedGroupId<0) then
    raise ESambaSnapshot.Create('Invalid visual-state counters');
  A:=TJSONArray(Source.Find('cards'));
  for I:=0 to A.Count-1 do begin
    C:=TJSONObject(A.Items[I]);
    N:=RequiredInt(C,'index');
    Tmp.Cards[N].Index:=N;
    Tmp.Cards[N].Owner:=RequiredInt(C,'owner');
    Tmp.Cards[N].Value:=RequiredInt(C,'value');
    Tmp.Cards[N].CardCode:=RequiredInt(C,'typ');
    // Old saves have no trustworthy physical identity. Do not fabricate one.
    if C.Find('physicalId')<>nil then
      Tmp.Cards[N].PhysicalId:=RequiredInt(C,'physicalId')
    else Tmp.Cards[N].PhysicalId:=0;
    if C.Find('originalTyp')<>nil then
      Tmp.Cards[N].OriginalCardCode:=RequiredInt(C,'originalTyp')
    else Tmp.Cards[N].OriginalCardCode:=0;
    Tmp.Cards[N].Joker:=RequiredInt(C,'joker');
    Tmp.Cards[N].SequenceFlag:=RequiredInt(C,'sequenz');
    Tmp.Cards[N].X:=RequiredInt(C,'x');
    Tmp.Cards[N].Y:=RequiredInt(C,'y');
    Tmp.Cards[N].RectX:=RequiredInt(C,'rectX');
    Tmp.Cards[N].RectY:=RequiredInt(C,'rectY');
    Tmp.Cards[N].RectW:=RequiredInt(C,'rectW');
    Tmp.Cards[N].RectH:=RequiredInt(C,'rectH');
    Tmp.Cards[N].PaintOrder:=RequiredInt(C,'paintOrder');
    Tmp.Cards[N].LockedGroupId:=RequiredInt(C,'lockedGroupId');
    Tmp.Cards[N].Locked:=RequiredBool(C,'locked');
    Tmp.Cards[N].Rotated:=RequiredBool(C,'gedreht');
    if (Tmp.Cards[N].RectW<0) or (Tmp.Cards[N].RectH<0) or
       (Tmp.Cards[N].PaintOrder<0) or (Tmp.Cards[N].LockedGroupId<0) then
      raise ESambaSnapshot.Create('Invalid card layout fields');
  end;
  State:=Tmp;
end;
end.

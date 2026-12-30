// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  Samba v33.1 Stage 7 - pointer-free Undo history DTO.
  A complete history entry includes 166 card slots (temporary slot MAX+1),
  locked flags/group IDs, canasta array and score/meld counters.
  No SDL pointers or live game mutation.
*)
unit SambaSnapshotUndo;
{$mode objfpc}{$H+}
interface
uses SysUtils, fpjson, SambaSnapshotCodec;
const
  SAMBA_UNDO_SLOTS=20;
  SAMBA_UNDO_CARDS=166;
  SAMBA_UNDO_CANASTA=700;
type
  TSambaUndoCard = record
    Owner, Value, CardCode, Joker, SequenceFlag: Integer;
    PhysicalId, OriginalCardCode: Integer;
    X,Y,RectX,RectY,RectW,RectH: Integer;
    IsRotated, Locked: Boolean;
    GroupId: Integer;
  end;
  TSambaUndoEntry = record
    Cards:array[1..SAMBA_UNDO_CARDS] of TSambaUndoCard;
    Canasta:array[1..SAMBA_UNDO_CANASTA] of Integer;
    NextGroupId,NextSlot,OpeningMinimum,LaidDown:Integer;
    NaturalCanastas,MixedCanastas,TotalPoints,HandPoints,EarlyMeldPenalties:Integer;
    EnoughCanastas,CollectsJokers,CollectsTwos:Boolean;
  end;
  TSambaUndoHistory = record
    Count:Integer;
    Entries:array[1..SAMBA_UNDO_SLOTS] of TSambaUndoEntry;
  end;
function EncodeUndoHistory(const H:TSambaUndoHistory):TJSONObject;
procedure DecodeUndoHistory(const O:TJSONObject; out H:TSambaUndoHistory);
implementation
function Need(const O:TJSONObject; const K:string; T:TJSONType):TJSONData;
begin
  if O=nil then raise ESambaSnapshot.Create('Missing object');
  Result:=O.Find(K);
  if (Result=nil) or (Result.JSONType<>T) then
    raise ESambaSnapshot.Create('Invalid undo field: '+K);
end;
function N(const O:TJSONObject;const K:string):Integer;
begin Result:=Need(O,K,jtNumber).AsInteger; end;
function B(const O:TJSONObject;const K:string):Boolean;
begin Result:=Need(O,K,jtBoolean).AsBoolean; end;
function EncodeUndoHistory(const H:TSambaUndoHistory):TJSONObject;
var A,Cards,Can:TJSONArray; E,C:TJSONObject; I,J:Integer;
begin
  if (H.Count<0) or (H.Count>SAMBA_UNDO_SLOTS) then
    raise ESambaSnapshot.Create('Invalid undo count');
  Result:=TJSONObject.Create;
  try
    Result.Add('count',H.Count);
    A:=TJSONArray.Create; Result.Add('entries',A);
    for I:=1 to H.Count do begin
      E:=TJSONObject.Create; A.Add(E);
      E.Add('nextGroupId',H.Entries[I].NextGroupId);
      E.Add('nextSlot',H.Entries[I].NextSlot);
      E.Add('openingMinimum',H.Entries[I].OpeningMinimum);
      E.Add('laidDown',H.Entries[I].LaidDown);
      E.Add('naturalCanastas',H.Entries[I].NaturalCanastas);
      E.Add('mixedCanastas',H.Entries[I].MixedCanastas);
      E.Add('totalPoints',H.Entries[I].TotalPoints);
      E.Add('handPoints',H.Entries[I].HandPoints);
      E.Add('earlyMeldPenalties',H.Entries[I].EarlyMeldPenalties);
      E.Add('enoughCanastas',H.Entries[I].EnoughCanastas);
      E.Add('collectsJokers',H.Entries[I].CollectsJokers);
      E.Add('collectsTwos',H.Entries[I].CollectsTwos);
      Cards:=TJSONArray.Create; E.Add('cards',Cards);
      for J:=1 to SAMBA_UNDO_CARDS do begin
        C:=TJSONObject.Create; Cards.Add(C);
        C.Add('owner',H.Entries[I].Cards[J].Owner);
        C.Add('value',H.Entries[I].Cards[J].Value);
        C.Add('typ',H.Entries[I].Cards[J].CardCode);
        C.Add('physicalId',H.Entries[I].Cards[J].PhysicalId);
        C.Add('originalTyp',H.Entries[I].Cards[J].OriginalCardCode);
        C.Add('joker',H.Entries[I].Cards[J].Joker);
        C.Add('sequenz',H.Entries[I].Cards[J].SequenceFlag);
        C.Add('x',H.Entries[I].Cards[J].X);
        C.Add('y',H.Entries[I].Cards[J].Y);
        C.Add('rectX',H.Entries[I].Cards[J].RectX);
        C.Add('rectY',H.Entries[I].Cards[J].RectY);
        C.Add('rectW',H.Entries[I].Cards[J].RectW);
        C.Add('rectH',H.Entries[I].Cards[J].RectH);
        C.Add('gedreht',H.Entries[I].Cards[J].IsRotated);
        C.Add('locked',H.Entries[I].Cards[J].Locked);
        C.Add('groupId',H.Entries[I].Cards[J].GroupId);
      end;
      Can:=TJSONArray.Create; E.Add('canasta',Can);
      for J:=1 to SAMBA_UNDO_CANASTA do
        Can.Add(H.Entries[I].Canasta[J]);
    end;
  except
    Result.Free;
    raise;
  end;
end;
procedure DecodeUndoHistory(const O:TJSONObject; out H:TSambaUndoHistory);
var T:TSambaUndoHistory; A,Cards,Can:TJSONArray; E,C:TJSONObject;
    I,J:Integer;
begin
  T.Count:=N(O,'count');
  if (T.Count<0) or (T.Count>SAMBA_UNDO_SLOTS) then
    raise ESambaSnapshot.Create('Invalid undo count');
  A:=TJSONArray(Need(O,'entries',jtArray));
  if A.Count<>T.Count then raise ESambaSnapshot.Create('Undo entry count mismatch');
  for I:=1 to T.Count do begin
    if A.Items[I-1].JSONType<>jtObject then
      raise ESambaSnapshot.Create('Invalid undo entry');
    E:=TJSONObject(A.Items[I-1]);
    T.Entries[I].NextGroupId:=N(E,'nextGroupId');
    T.Entries[I].NextSlot:=N(E,'nextSlot');
    T.Entries[I].OpeningMinimum:=N(E,'openingMinimum');
    T.Entries[I].LaidDown:=N(E,'laidDown');
    T.Entries[I].NaturalCanastas:=N(E,'naturalCanastas');
    T.Entries[I].MixedCanastas:=N(E,'mixedCanastas');
    T.Entries[I].TotalPoints:=N(E,'totalPoints');
    T.Entries[I].HandPoints:=N(E,'handPoints');
    // Older save files do not contain the per-undo penalty accumulator.
    if E.Find('earlyMeldPenalties')=nil then T.Entries[I].EarlyMeldPenalties:=0
    else T.Entries[I].EarlyMeldPenalties:=N(E,'earlyMeldPenalties');
    if T.Entries[I].EarlyMeldPenalties<0 then
      raise ESambaSnapshot.Create('Invalid undo penalty total');
    T.Entries[I].EnoughCanastas:=B(E,'enoughCanastas');
    T.Entries[I].CollectsJokers:=B(E,'collectsJokers');
    T.Entries[I].CollectsTwos:=B(E,'collectsTwos');
    Cards:=TJSONArray(Need(E,'cards',jtArray));
    if Cards.Count<>SAMBA_UNDO_CARDS then
      raise ESambaSnapshot.Create('Incorrect undo card count');
    for J:=1 to SAMBA_UNDO_CARDS do begin
      if Cards.Items[J-1].JSONType<>jtObject then
        raise ESambaSnapshot.Create('Invalid undo card');
      C:=TJSONObject(Cards.Items[J-1]);
      T.Entries[I].Cards[J].Owner:=N(C,'owner');
      T.Entries[I].Cards[J].Value:=N(C,'value');
      T.Entries[I].Cards[J].CardCode:=N(C,'typ');
      if C.Find('physicalId')<>nil then
        T.Entries[I].Cards[J].PhysicalId:=N(C,'physicalId')
      else T.Entries[I].Cards[J].PhysicalId:=0;
      if C.Find('originalTyp')<>nil then
        T.Entries[I].Cards[J].OriginalCardCode:=N(C,'originalTyp')
      else T.Entries[I].Cards[J].OriginalCardCode:=0;
      T.Entries[I].Cards[J].Joker:=N(C,'joker');
      T.Entries[I].Cards[J].SequenceFlag:=N(C,'sequenz');
      T.Entries[I].Cards[J].X:=N(C,'x');
      T.Entries[I].Cards[J].Y:=N(C,'y');
      T.Entries[I].Cards[J].RectX:=N(C,'rectX');
      T.Entries[I].Cards[J].RectY:=N(C,'rectY');
      T.Entries[I].Cards[J].RectW:=N(C,'rectW');
      T.Entries[I].Cards[J].RectH:=N(C,'rectH');
      T.Entries[I].Cards[J].IsRotated:=B(C,'gedreht');
      T.Entries[I].Cards[J].Locked:=B(C,'locked');
      T.Entries[I].Cards[J].GroupId:=N(C,'groupId');
    end;
    Can:=TJSONArray(Need(E,'canasta',jtArray));
    if Can.Count<>SAMBA_UNDO_CANASTA then
      raise ESambaSnapshot.Create('Incorrect undo canasta length');
    for J:=1 to SAMBA_UNDO_CANASTA do begin
      if Can.Items[J-1].JSONType<>jtNumber then
        raise ESambaSnapshot.Create('Invalid undo canasta entry');
      T.Entries[I].Canasta[J]:=Can.Items[J-1].AsInteger;
    end;
  end;
  H:=T;
end;
end.

// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  Samba v33.1 Stage 8 — live visual capture (read-only).
  Capture the original physical cards and manual display ordering.
  Card 166 is a temporary swap slot and not serialized in visual DTO.
  Restoring these values is NOT implemented in this stage.
*)
procedure TForm1.CaptureVisualSnapshot(out Snapshot: TSambaVisualState);
var
  I: Integer;
begin
  Snapshot.PaintSerial:=handPaintSerial;
  Snapshot.LastCardInFront:=lastHandCardInFront;
  Snapshot.NextLockedGroupId:=nextLockedGroupId;
  for I:=1 to MAX do begin
    Snapshot.Cards[I].Index:=I;
    Snapshot.Cards[I].Owner:=Cards[I].owner;
    Snapshot.Cards[I].Value:=Cards[I].value;
    Snapshot.Cards[I].CardCode:=Cards[I].CardCode;
    Snapshot.Cards[I].PhysicalId:=Cards[I].physicalId;
    Snapshot.Cards[I].OriginalCardCode:=Cards[I].OriginalCardCode;
    Snapshot.Cards[I].Joker:=Cards[I].joker;
    Snapshot.Cards[I].SequenceFlag:=Cards[I].SequenceFlag;
    Snapshot.Cards[I].X:=Cards[I].x;
    Snapshot.Cards[I].Y:=Cards[I].y;
    Snapshot.Cards[I].RectX:=Cards[I].Rect.x;
    Snapshot.Cards[I].RectY:=Cards[I].Rect.y;
    Snapshot.Cards[I].RectW:=Cards[I].Rect.w;
    Snapshot.Cards[I].RectH:=Cards[I].Rect.h;
    Snapshot.Cards[I].PaintOrder:=handPaintOrder[I];
    Snapshot.Cards[I].LockedGroupId:=lockedGroupId[I];
    Snapshot.Cards[I].Locked:=lockedHandCard[I];
    Snapshot.Cards[I].Rotated:=Cards[I].IsRotated;
  end;
end;

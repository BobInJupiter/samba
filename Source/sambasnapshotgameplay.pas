// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(* Samba v33.1 stage 6: expanded pointer-free gameplay snapshot.
   This remains an independent DTO; it is NOT yet connected to TForm1.
   The canasta slots retain their physical ordering. Undo records and
   other strategy state still require mapping before a full save is safe. *)
unit SambaSnapshotGameplay;
{$mode objfpc}{$H+}
interface
uses SysUtils, fpjson, SambaSnapshotCodec;
const SAMBA_CANASTA_SLOTS=700;
type
  TSambaGameplayState = record
    AllowWildCanastas:Boolean;
    StockRefillLimit, StockRefillsUsed: Integer;
    StockCount, PacketCount, Turn, RoundNumber, PlayerTotal, PCTotal, PlayerPoints, PCPoints, Next5Slot, Next6Slot, BlockedPacket, DiscardHeight, NextStockCard, PlayerMinimumMeld, PCMinimumMeld, PlayerNaturalCanastas, PlayerMixedCanastas, PCNaturalCanastas, PCMixedCanastas, PCJokerSlot, PCTwoSlot, PCMixedJokerSlot, PCSequenceThreshold, PCPacketMinimum, PCMeldPause, PCAddPause, MeldUndoCount: Integer;
    // Explicit scoring components retained for eventual exact continuation.
    ScorePlayerRound, ScorePCRound, ScorePlayerHand, ScorePCHand, ScorePlayerMeldCards, ScorePCMeldCards, ScorePlayerCanastaBonus, ScorePCCanastaBonus, ScorePlayerBlackThrees, ScorePCBlackThrees, ScorePlayerRedThreePoints, ScorePCRedThreePoints: Integer;
    GameStarted, PlayerOut, PCOut, FirstCardDrawn, PacketTaken, PacketToStock, PlayerEnoughCanastas, PCEnoughCanastas, PlayerCollectsJoker, PlayerCollectsTwos, NoCardsLeft: Boolean;
    // Persist decision-relevant discard and PC strategy state.
    OpeningMeldState, PlayerPickupPermission, LastPlayerDiscard, PCSequenceHandThreshold: Integer;
    OnlyBlackThreesRemain: Boolean;
    // The selected game-winning target must survive a save/load cycle.
    GameTarget10000: Boolean;
    PlayerEarlyMeldPenalties: Integer; // Positive total for the current hand.
    DealHandNumber: Integer;
    PlayerHasTakenTurn: Boolean;
    PlayerDiscardHistory: array[1..165] of Integer;
    CanastaSlots: array[1..SAMBA_CANASTA_SLOTS] of Integer;
  end;
function EncodeGameplayState(const S:TSambaGameplayState):TJSONObject;
procedure DecodeGameplayState(const O:TJSONObject; out S:TSambaGameplayState);
implementation
function ReadInt(const O:TJSONObject; const K:string):Integer;
var V:TJSONData;
begin
  V:=O.Find(K);
  if (V=nil) or (V.JSONType<>jtNumber) then
    raise ESambaSnapshot.Create('Missing gameplay integer: '+K);
  Result:=V.AsInteger;
end;
function ReadBool(const O:TJSONObject; const K:string):Boolean;
var V:TJSONData;
begin
  V:=O.Find(K);
  if (V=nil) or (V.JSONType<>jtBoolean) then
    raise ESambaSnapshot.Create('Missing gameplay boolean: '+K);
  Result:=V.AsBoolean;
end;
function EncodeGameplayState(const S:TSambaGameplayState):TJSONObject;
var A:TJSONArray; I:Integer;
begin
  Result:=TJSONObject.Create;
  try
    Result.Add('allowWildCanastas',S.AllowWildCanastas);
    Result.Add('StockRefillLimit',S.StockRefillLimit);
    Result.Add('StockRefillsUsed',S.StockRefillsUsed);
    Result.Add('StockCount',S.StockCount);
    Result.Add('PacketCount',S.PacketCount);
    Result.Add('Turn',S.Turn);
    Result.Add('RoundNumber',S.RoundNumber);
    Result.Add('PlayerTotal',S.PlayerTotal);
    Result.Add('PCTotal',S.PCTotal);
    Result.Add('PlayerPoints',S.PlayerPoints);
    Result.Add('PCPoints',S.PCPoints);
    Result.Add('ScorePlayerRound',S.ScorePlayerRound);
    Result.Add('PlayerEarlyMeldPenalties',S.PlayerEarlyMeldPenalties);
    Result.Add('ScorePCRound',S.ScorePCRound);
    Result.Add('ScorePlayerHand',S.ScorePlayerHand);
    Result.Add('ScorePCHand',S.ScorePCHand);
    Result.Add('ScorePlayerMeldCards',S.ScorePlayerMeldCards);
    Result.Add('ScorePCMeldCards',S.ScorePCMeldCards);
    Result.Add('ScorePlayerCanastaBonus',S.ScorePlayerCanastaBonus);
    Result.Add('ScorePCCanastaBonus',S.ScorePCCanastaBonus);
    Result.Add('ScorePlayerBlackThrees',S.ScorePlayerBlackThrees);
    Result.Add('ScorePCBlackThrees',S.ScorePCBlackThrees);
    Result.Add('ScorePlayerRedThreePoints',S.ScorePlayerRedThreePoints);
    Result.Add('ScorePCRedThreePoints',S.ScorePCRedThreePoints);
    Result.Add('Next5Slot',S.Next5Slot);
    Result.Add('Next6Slot',S.Next6Slot);
    Result.Add('BlockedPacket',S.BlockedPacket);
    Result.Add('DiscardHeight',S.DiscardHeight);
    Result.Add('NextStockCard',S.NextStockCard);
    Result.Add('PlayerMinimumMeld',S.PlayerMinimumMeld);
    Result.Add('PCMinimumMeld',S.PCMinimumMeld);
    Result.Add('PlayerNaturalCanastas',S.PlayerNaturalCanastas);
    Result.Add('PlayerMixedCanastas',S.PlayerMixedCanastas);
    Result.Add('PCNaturalCanastas',S.PCNaturalCanastas);
    Result.Add('PCMixedCanastas',S.PCMixedCanastas);
    Result.Add('PCJokerSlot',S.PCJokerSlot);
    Result.Add('PCTwoSlot',S.PCTwoSlot);
    Result.Add('PCMixedJokerSlot',S.PCMixedJokerSlot);
    Result.Add('PCSequenceThreshold',S.PCSequenceThreshold);
    Result.Add('PCPacketMinimum',S.PCPacketMinimum);
    Result.Add('PCMeldPause',S.PCMeldPause);
    Result.Add('PCAddPause',S.PCAddPause);
    Result.Add('MeldUndoCount',S.MeldUndoCount);
    Result.Add('GameStarted',S.GameStarted);
    Result.Add('PlayerOut',S.PlayerOut);
    Result.Add('PCOut',S.PCOut);
    Result.Add('FirstCardDrawn',S.FirstCardDrawn);
    Result.Add('PacketTaken',S.PacketTaken);
    Result.Add('PacketToStock',S.PacketToStock);
    Result.Add('PlayerEnoughCanastas',S.PlayerEnoughCanastas);
    Result.Add('PCEnoughCanastas',S.PCEnoughCanastas);
    Result.Add('PlayerCollectsJoker',S.PlayerCollectsJoker);
    Result.Add('PlayerCollectsTwos',S.PlayerCollectsTwos);
    Result.Add('NoCardsLeft',S.NoCardsLeft);
    Result.Add('OpeningMeldState',S.OpeningMeldState);
    Result.Add('PlayerPickupPermission',S.PlayerPickupPermission);
    Result.Add('LastPlayerDiscard',S.LastPlayerDiscard);
    Result.Add('PCSequenceHandThreshold',S.PCSequenceHandThreshold);
    Result.Add('OnlyBlackThreesRemain',S.OnlyBlackThreesRemain);
    Result.Add('GameTarget10000',S.GameTarget10000);
    Result.Add('DealHandNumber',S.DealHandNumber);
    Result.Add('PlayerHasTakenTurn',S.PlayerHasTakenTurn);
    A:=TJSONArray.Create;
    Result.Add('playerDiscardHistory',A);
    for I:=1 to 165 do A.Add(S.PlayerDiscardHistory[I]);
    A:=TJSONArray.Create;
    Result.Add('canastaSlots',A);
    for I:=1 to SAMBA_CANASTA_SLOTS do A.Add(S.CanastaSlots[I]);
  except
    Result.Free;
    raise;
  end;
end;
procedure DecodeGameplayState(const O:TJSONObject; out S:TSambaGameplayState);
var T:TSambaGameplayState; A:TJSONArray; V:TJSONData; I:Integer;
begin
  if O=nil then raise ESambaSnapshot.Create('Missing gameplay state');
  // Legacy games always permitted wild-only melds.
  if O.Find('allowWildCanastas')=nil then T.AllowWildCanastas:=True
  else T.AllowWildCanastas:=ReadBool(O,'allowWildCanastas');
  T.StockRefillLimit:=O.Get('StockRefillLimit',-1);
  T.StockRefillsUsed:=O.Get('StockRefillsUsed',0);
  if (T.StockRefillLimit< -1) or (T.StockRefillLimit>3) or (T.StockRefillsUsed<0) then
    raise ESambaSnapshot.Create('Invalid stock refill state');
  T.StockCount:=ReadInt(O,'StockCount');
  T.PacketCount:=ReadInt(O,'PacketCount');
  T.Turn:=ReadInt(O,'Turn');
  T.RoundNumber:=ReadInt(O,'RoundNumber');
  T.PlayerTotal:=ReadInt(O,'PlayerTotal');
  T.PCTotal:=ReadInt(O,'PCTotal');
  T.PlayerPoints:=ReadInt(O,'PlayerPoints');
  T.PCPoints:=ReadInt(O,'PCPoints');
  T.ScorePlayerRound:=ReadInt(O,'ScorePlayerRound');
  // Older saved games predate penalty tracking. Preserve load compatibility.
  V:=O.Find('PlayerEarlyMeldPenalties');
  if V=nil then T.PlayerEarlyMeldPenalties:=0
  else if V.JSONType=jtNumber then T.PlayerEarlyMeldPenalties:=V.AsInteger
  else raise ESambaSnapshot.Create('Invalid early-meld penalty total');
  if T.PlayerEarlyMeldPenalties<0 then
    raise ESambaSnapshot.Create('Negative early-meld penalty total');
  T.ScorePCRound:=ReadInt(O,'ScorePCRound');
  T.ScorePlayerHand:=ReadInt(O,'ScorePlayerHand');
  T.ScorePCHand:=ReadInt(O,'ScorePCHand');
  T.ScorePlayerMeldCards:=ReadInt(O,'ScorePlayerMeldCards');
  T.ScorePCMeldCards:=ReadInt(O,'ScorePCMeldCards');
  T.ScorePlayerCanastaBonus:=ReadInt(O,'ScorePlayerCanastaBonus');
  T.ScorePCCanastaBonus:=ReadInt(O,'ScorePCCanastaBonus');
  T.ScorePlayerBlackThrees:=ReadInt(O,'ScorePlayerBlackThrees');
  T.ScorePCBlackThrees:=ReadInt(O,'ScorePCBlackThrees');
  T.ScorePlayerRedThreePoints:=ReadInt(O,'ScorePlayerRedThreePoints');
  T.ScorePCRedThreePoints:=ReadInt(O,'ScorePCRedThreePoints');
  T.Next5Slot:=ReadInt(O,'Next5Slot');
  T.Next6Slot:=ReadInt(O,'Next6Slot');
  T.BlockedPacket:=ReadInt(O,'BlockedPacket');
  T.DiscardHeight:=ReadInt(O,'DiscardHeight');
  T.NextStockCard:=ReadInt(O,'NextStockCard');
  T.PlayerMinimumMeld:=ReadInt(O,'PlayerMinimumMeld');
  T.PCMinimumMeld:=ReadInt(O,'PCMinimumMeld');
  T.PlayerNaturalCanastas:=ReadInt(O,'PlayerNaturalCanastas');
  T.PlayerMixedCanastas:=ReadInt(O,'PlayerMixedCanastas');
  T.PCNaturalCanastas:=ReadInt(O,'PCNaturalCanastas');
  T.PCMixedCanastas:=ReadInt(O,'PCMixedCanastas');
  T.PCJokerSlot:=ReadInt(O,'PCJokerSlot');
  T.PCTwoSlot:=ReadInt(O,'PCTwoSlot');
  T.PCMixedJokerSlot:=ReadInt(O,'PCMixedJokerSlot');
  T.PCSequenceThreshold:=ReadInt(O,'PCSequenceThreshold');
  T.PCPacketMinimum:=ReadInt(O,'PCPacketMinimum');
  T.PCMeldPause:=ReadInt(O,'PCMeldPause');
  T.PCAddPause:=ReadInt(O,'PCAddPause');
  T.MeldUndoCount:=ReadInt(O,'MeldUndoCount');
  T.GameStarted:=ReadBool(O,'GameStarted');
  T.PlayerOut:=ReadBool(O,'PlayerOut');
  T.PCOut:=ReadBool(O,'PCOut');
  T.FirstCardDrawn:=ReadBool(O,'FirstCardDrawn');
  T.PacketTaken:=ReadBool(O,'PacketTaken');
  T.PacketToStock:=ReadBool(O,'PacketToStock');
  T.PlayerEnoughCanastas:=ReadBool(O,'PlayerEnoughCanastas');
  T.PCEnoughCanastas:=ReadBool(O,'PCEnoughCanastas');
  T.PlayerCollectsJoker:=ReadBool(O,'PlayerCollectsJoker');
  T.PlayerCollectsTwos:=ReadBool(O,'PlayerCollectsTwos');
  T.NoCardsLeft:=ReadBool(O,'NoCardsLeft');
  T.OpeningMeldState:=ReadInt(O,'OpeningMeldState');
  T.PlayerPickupPermission:=ReadInt(O,'PlayerPickupPermission');
  T.LastPlayerDiscard:=ReadInt(O,'LastPlayerDiscard');
  T.PCSequenceHandThreshold:=ReadInt(O,'PCSequenceHandThreshold');
  T.OnlyBlackThreesRemain:=ReadBool(O,'OnlyBlackThreesRemain');
  T.GameTarget10000:=ReadBool(O,'GameTarget10000');
  V:=O.Find('DealHandNumber');
  if V<>nil then T.DealHandNumber:=V.AsInteger else T.DealHandNumber:=1;
  V:=O.Find('PlayerHasTakenTurn');
  if V<>nil then T.PlayerHasTakenTurn:=V.AsBoolean else T.PlayerHasTakenTurn:=true;
  V:=O.Find('playerDiscardHistory');
  if (V=nil) or (V.JSONType<>jtArray) then
    raise ESambaSnapshot.Create('Missing player discard history');
  A:=TJSONArray(V);
  if A.Count<>165 then
    raise ESambaSnapshot.Create('Incorrect player discard history length');
  for I:=1 to 165 do begin
    V:=A.Items[I-1];
    if V.JSONType<>jtNumber then
      raise ESambaSnapshot.Create('Invalid player discard history entry');
    T.PlayerDiscardHistory[I]:=V.AsInteger;
  end;
  if (T.StockCount<0) or (T.PacketCount<0) or
     (T.RoundNumber<0) or (T.MeldUndoCount<0) or
     (T.MeldUndoCount>20) or (T.PlayerOut and T.PCOut) then
    raise ESambaSnapshot.Create('Inconsistent gameplay counters');
  V:=O.Find('canastaSlots');
  if (V=nil) or (V.JSONType<>jtArray) then
    raise ESambaSnapshot.Create('Missing canasta slots array');
  A:=TJSONArray(V);
  if A.Count<>SAMBA_CANASTA_SLOTS then
    raise ESambaSnapshot.Create('Incorrect canasta slot count');
  for I:=1 to SAMBA_CANASTA_SLOTS do begin
    V:=A.Items[I-1];
    if V.JSONType<>jtNumber then
      raise ESambaSnapshot.Create('Invalid canasta slot');
    T.CanastaSlots[I]:=V.AsInteger;
  end;
  S:=T;
end;
end.

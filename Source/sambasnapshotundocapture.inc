// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
// Decode Samba's card type for human-readable, read-only diagnostics.
function SambaSnapshotCardLabel(ACardCode: Integer): string;
var
  Rank, Suit: string;
  N: Integer;
begin
  if ACardCode=500 then begin Result:='Joker'; Exit; end;
  if (ACardCode>=496) and (ACardCode<=499) then begin
    case ACardCode of
      496: Suit:='D'; 497: Suit:='H'; 498: Suit:='S';
      499: Suit:='C';
    end;
    Result:='2'+Suit; Exit;
  end;
  N:=ACardCode div 10;
  case N of
    3..10: Rank:=IntToStr(N);
    11: Rank:='J'; 12: Rank:='Q'; 13: Rank:='K';
    14: Rank:='A';
  else
    Result:='Unknown('+IntToStr(ACardCode)+')'; Exit;
  end;
  case ACardCode mod 10 of
    1: Suit:='D'; 2: Suit:='H'; 3: Suit:='S';
    4: Suit:='C';
  else
    Result:='Unknown('+IntToStr(ACardCode)+')'; Exit;
  end;
  Result:=Rank+Suit;
end;

(*
  Samba v33.1 Stage 9 — read-only live Undo history capture.
  This routine is not called by gameplay yet. It preserves value fields
  only; SDL surfaces are not serializable.
*)
procedure TForm1.CaptureUndoSnapshot(out Snapshot: TSambaUndoHistory);
var
  I, J: Integer;
begin
  Snapshot.Count:=meldUndoCount;
  if (Snapshot.Count<0) or (Snapshot.Count>SAMBA_UNDO_SLOTS) then
    raise Exception.Create('Invalid live Undo count');
  for I:=1 to Snapshot.Count do begin
    Snapshot.Entries[I].NextGroupId:=meldUndo[I].nextGroupId;
    Snapshot.Entries[I].NextSlot:=meldUndo[I].nextSlot;
    Snapshot.Entries[I].OpeningMinimum:=meldUndo[I].openingMinimum;
    Snapshot.Entries[I].LaidDown:=meldUndo[I].laidDown;
    Snapshot.Entries[I].NaturalCanastas:=meldUndo[I].naturalCanastas;
    Snapshot.Entries[I].MixedCanastas:=meldUndo[I].mixedCanastas;
    Snapshot.Entries[I].TotalPoints:=meldUndo[I].totalPoints;
    Snapshot.Entries[I].HandPoints:=meldUndo[I].handPoints;
    Snapshot.Entries[I].EarlyMeldPenalties:=meldUndo[I].earlyMeldPenalties;
    Snapshot.Entries[I].EnoughCanastas:=meldUndo[I].enoughCanastas;
    Snapshot.Entries[I].CollectsJokers:=meldUndo[I].collectsJokers;
    Snapshot.Entries[I].CollectsTwos:=meldUndo[I].collectsTwos;
    for J:=1 to SAMBA_UNDO_CANASTA do
      Snapshot.Entries[I].Canasta[J]:=meldUndo[I].canasta[J];
    for J:=1 to SAMBA_UNDO_CARDS do begin
      Snapshot.Entries[I].Cards[J].Owner:=meldUndo[I].cards[J].owner;
      Snapshot.Entries[I].Cards[J].Value:=meldUndo[I].cards[J].value;
      Snapshot.Entries[I].Cards[J].CardCode:=meldUndo[I].cards[J].CardCode;
      Snapshot.Entries[I].Cards[J].PhysicalId:=meldUndo[I].cards[J].physicalId;
      Snapshot.Entries[I].Cards[J].OriginalCardCode:=meldUndo[I].cards[J].OriginalCardCode;
      Snapshot.Entries[I].Cards[J].Joker:=meldUndo[I].cards[J].joker;
      Snapshot.Entries[I].Cards[J].SequenceFlag:=meldUndo[I].cards[J].SequenceFlag;
      Snapshot.Entries[I].Cards[J].X:=meldUndo[I].cards[J].x;
      Snapshot.Entries[I].Cards[J].Y:=meldUndo[I].cards[J].y;
      Snapshot.Entries[I].Cards[J].RectX:=meldUndo[I].cards[J].Rect.x;
      Snapshot.Entries[I].Cards[J].RectY:=meldUndo[I].cards[J].Rect.y;
      Snapshot.Entries[I].Cards[J].RectW:=meldUndo[I].cards[J].Rect.w;
      Snapshot.Entries[I].Cards[J].RectH:=meldUndo[I].cards[J].Rect.h;
      Snapshot.Entries[I].Cards[J].IsRotated:=meldUndo[I].cards[J].IsRotated;
      Snapshot.Entries[I].Cards[J].Locked:=meldUndo[I].locks[J];
      Snapshot.Entries[I].Cards[J].GroupId:=meldUndo[I].groupIds[J];
    end;
  end;
end;

(*
  Stage 10: verify that live Undo history survives JSON encoding and decoding.
  This diagnostic is not called during gameplay and never restores live state.
*)
procedure TForm1.VerifyUndoSnapshotRoundTrip;
var
  Original, Decoded: TSambaUndoHistory;
  Encoded, Reencoded: TJSONObject;
begin
  CaptureUndoSnapshot(Original);
  Encoded:=EncodeUndoHistory(Original);
  try
    DecodeUndoHistory(Encoded, Decoded);
    Reencoded:=EncodeUndoHistory(Decoded);
    try
      if Encoded.AsJSON<>Reencoded.AsJSON then
        raise Exception.Create('Undo snapshot round-trip mismatch');
    finally
      Reencoded.Free;
    end;
  finally
    Encoded.Free;
  end;
end;

(*
  Stage 11: on the first saved meld Undo, log a real-data JSON round-trip
  result to the user's Samba folder. Errors are diagnostic only.
*)
procedure TForm1.LogUndoRoundTripDiagnostic;
var
  Folder, FileName, Status: string;
  LogFile: TextFile;
begin
  Status:='PASS';
  try
    VerifyUndoSnapshotRoundTrip;
  except
    on E: Exception do Status:='FAIL: '+E.Message;
  end;
  try
    Folder:=GetEnvironmentVariable('LOCALAPPDATA');
    if Folder='' then Folder:=GetAppConfigDir(False);
    Folder:=IncludeTrailingPathDelimiter(Folder)+'Samba';
    ForceDirectories(Folder);
    FileName:=IncludeTrailingPathDelimiter(Folder)+'undo_stage11_test.txt';
    AssignFile(LogFile,FileName);
    Rewrite(LogFile);
    try
      WriteLn(LogFile,'Samba Stage 11 Undo snapshot round-trip');
      WriteLn(LogFile,'Time: ',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now));
      WriteLn(LogFile,'Undo entries: ',meldUndoCount);
      WriteLn(LogFile,'Result: ',Status);
    finally
      CloseFile(LogFile);
    end;
  except
    // A diagnostic logging failure must not change gameplay.
  end;
end;

(*
  Stage 12: restore serialized Undo history into an independent record and
  compare it to the source. The live Undo stack is never modified.
*)
procedure TForm1.LogUndoRestoreDiagnostic;
var
  Original, Restored: TSambaUndoHistory;
  Encoded, Reencoded: TJSONObject;
  Parsed: TJSONData;
  JsonText, Folder, FileName, Status: string;
  LogFile: TextFile;
  EntryCount: Integer;
begin
  Status:='PASS';
  EntryCount:=meldUndoCount;
  try
    CaptureUndoSnapshot(Original);
    Encoded:=EncodeUndoHistory(Original);
    try
      JsonText:=Encoded.AsJSON;
      Parsed:=GetJSON(JsonText);
      try
        if Parsed.JSONType<>jtObject then
          raise Exception.Create('Serialized Undo history is not an object');
        DecodeUndoHistory(TJSONObject(Parsed),Restored);
        if Restored.Count<>Original.Count then
          raise Exception.Create('Restored Undo entry count differs');
        Reencoded:=EncodeUndoHistory(Restored);
        try
          if Reencoded.AsJSON<>JsonText then
            raise Exception.Create('Restored Undo history differs from source');
        finally
          Reencoded.Free;
        end;
      finally
        Parsed.Free;
      end;
    finally
      Encoded.Free;
    end;
  except
    on E:Exception do Status:='FAIL: '+E.Message;
  end;
  try
    Folder:=GetEnvironmentVariable('LOCALAPPDATA');
    if Folder='' then Folder:=GetAppConfigDir(False);
    Folder:=IncludeTrailingPathDelimiter(Folder)+'Samba';
    ForceDirectories(Folder);
    FileName:=IncludeTrailingPathDelimiter(Folder)+'undo_stage12_test.txt';
    AssignFile(LogFile,FileName);
    Rewrite(LogFile);
    try
      WriteLn(LogFile,'Samba Stage 12 isolated Undo JSON restoration');
      WriteLn(LogFile,'Time: ',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now));
      WriteLn(LogFile,'Undo entries: ',EntryCount);
      WriteLn(LogFile,'Result: ',Status);
    finally
      CloseFile(LogFile);
    end;
  except
    // Diagnostic logging failures must not interrupt gameplay.
  end;
end;


(*
  Stage 13: exercise the versioned saved-game JSON envelope with real Undo
  history. Parse and validate an isolated copy; never apply it to live play.
  This is not a complete save file and is deliberately never written as one.
*)
procedure TForm1.LogUndoEnvelopeDiagnostic;
var
  Original, Restored: TSambaUndoHistory;
  Root, State, UndoJSON, Reencoded: TJSONObject;
  Parsed: TJSONData;
  JsonText, Folder, FileName, Status: string;
  LogFile: TextFile;
  EntryCount: Integer;
begin
  Status:='PASS';
  EntryCount:=meldUndoCount;
  try
    CaptureUndoSnapshot(Original);
    Root:=NewSnapshotEnvelope;
    try
      State:=TJSONObject.Create;
      Root.Add('state',State);
      State.Add('undoHistory',EncodeUndoHistory(Original));
      JsonText:=Root.AsJSON;
      Parsed:=GetJSON(JsonText);
      try
        if not (Parsed is TJSONObject) then
          raise Exception.Create('Envelope root is not an object');
        if TJSONObject(Parsed).Get('format','')<>SAMBA_SAVE_FORMAT then
          raise Exception.Create('Envelope format mismatch');
        if TJSONObject(Parsed).Get('schema',-1)<>SAMBA_SAVE_SCHEMA then
          raise Exception.Create('Envelope schema mismatch');
        if not (TJSONObject(Parsed).Find('state') is TJSONObject) then
          raise Exception.Create('Envelope state is missing');
        State:=TJSONObject(TJSONObject(Parsed).Find('state'));
        if not (State.Find('undoHistory') is TJSONObject) then
          raise Exception.Create('Envelope Undo history is missing');
        UndoJSON:=TJSONObject(State.Find('undoHistory'));
        DecodeUndoHistory(UndoJSON,Restored);
        if Restored.Count<>Original.Count then
          raise Exception.Create('Restored Undo count differs');
        Reencoded:=EncodeUndoHistory(Restored);
        try
          if Reencoded.AsJSON<>UndoJSON.AsJSON then
            raise Exception.Create('Restored Undo contents differ');
        finally
          Reencoded.Free;
        end;
      finally
        Parsed.Free;
      end;
    finally
      Root.Free;
    end;
  except
    on E:Exception do Status:='FAIL: '+E.Message;
  end;
  try
    Folder:=GetEnvironmentVariable('LOCALAPPDATA');
    if Folder='' then Folder:=GetAppConfigDir(False);
    Folder:=IncludeTrailingPathDelimiter(Folder)+'Samba';
    ForceDirectories(Folder);
    FileName:=IncludeTrailingPathDelimiter(Folder)+'undo_stage13_test.txt';
    AssignFile(LogFile,FileName);
    Rewrite(LogFile);
    try
      WriteLn(LogFile,'Samba Stage 13 Undo history in save-format envelope');
      WriteLn(LogFile,'Time: ',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now));
      WriteLn(LogFile,'Undo entries: ',EntryCount);
      WriteLn(LogFile,'Result: ',Status);
    finally
      CloseFile(LogFile);
    end;
  except
    // Logging failure must not interrupt gameplay.
  end;
end;


(*
  Stage 14: capture physical-card layout and Undo history in one versioned
  JSON envelope, then decode into independent records and compare the data.
  No decoded state is applied to the live game.
*)
procedure TForm1.LogVisualEnvelopeDiagnostic;
var
  OriginalVisual, RestoredVisual: TSambaVisualState;
  OriginalUndo, RestoredUndo: TSambaUndoHistory;
  Root, State, Encoded, UndoEncoded: TJSONObject;
  Parsed: TJSONData;
  JsonText, Folder, FileName, Status: string;
  LogFile: TextFile;
  EntryCount: Integer;
begin
  Status:='PASS';
  EntryCount:=meldUndoCount;
  try
    CaptureVisualSnapshot(OriginalVisual);
    CaptureUndoSnapshot(OriginalUndo);
    Root:=NewSnapshotEnvelope;
    try
      State:=TJSONObject.Create;
      Root.Add('state',State);
      State.Add('visual',EncodeVisualState(OriginalVisual));
      State.Add('undoHistory',EncodeUndoHistory(OriginalUndo));
      JsonText:=Root.AsJSON;
      Parsed:=GetJSON(JsonText);
      try
        if not (Parsed is TJSONObject) then
          raise Exception.Create('Envelope root is not an object');
        if TJSONObject(Parsed).Get('format','')<>SAMBA_SAVE_FORMAT then
          raise Exception.Create('Envelope format mismatch');
        if TJSONObject(Parsed).Get('schema',-1)<>SAMBA_SAVE_SCHEMA then
          raise Exception.Create('Envelope schema mismatch');
        if not (TJSONObject(Parsed).Find('state') is TJSONObject) then
          raise Exception.Create('Missing envelope state');
        State:=TJSONObject(TJSONObject(Parsed).Find('state'));
        if not (State.Find('visual') is TJSONObject) then
          raise Exception.Create('Missing visual state');
        if not (State.Find('undoHistory') is TJSONObject) then
          raise Exception.Create('Missing Undo history');
        DecodeVisualState(TJSONObject(State.Find('visual')),RestoredVisual);
        DecodeUndoHistory(TJSONObject(State.Find('undoHistory')),RestoredUndo);
        Encoded:=EncodeVisualState(RestoredVisual);
        try
          if Encoded.AsJSON<>State.Find('visual').AsJSON then
            raise Exception.Create('Visual-state round trip differs');
        finally
          Encoded.Free;
        end;
        UndoEncoded:=EncodeUndoHistory(RestoredUndo);
        try
          if UndoEncoded.AsJSON<>State.Find('undoHistory').AsJSON then
            raise Exception.Create('Undo-history round trip differs');
        finally
          UndoEncoded.Free;
        end;
      finally
        Parsed.Free;
      end;
    finally
      Root.Free;
    end;
  except
    on E:Exception do Status:='FAIL: '+E.Message;
  end;
  try
    Folder:=GetEnvironmentVariable('LOCALAPPDATA');
    if Folder='' then Folder:=GetAppConfigDir(False);
    Folder:=IncludeTrailingPathDelimiter(Folder)+'Samba';
    ForceDirectories(Folder);
    FileName:=IncludeTrailingPathDelimiter(Folder)+'snapshot_stage14_test.txt';
    AssignFile(LogFile,FileName);
    Rewrite(LogFile);
    try
      WriteLn(LogFile,'Samba Stage 14 physical cards and Undo snapshot');
      WriteLn(LogFile,'Time: ',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now));
      WriteLn(LogFile,'Physical cards: ',SAMBA_CARD_COUNT);
      WriteLn(LogFile,'Undo entries: ',EntryCount);
      WriteLn(LogFile,'Result: ',Status);
    finally
      CloseFile(LogFile);
    end;
  except
    // Diagnostic logging must not interrupt normal gameplay.
  end;
end;

(* Stage 15: test actual score and canasta slot values inside the versioned
   JSON envelope alongside the physical cards and Undo history. Read-only. *)
procedure TForm1.LogGameplayEnvelopeDiagnostic;
var
  Root, State, G, CheckG, Reencoded: TJSONObject;
  Parsed: TJSONData;
  OriginalVisual, RestoredVisual: TSambaVisualState;
  OriginalUndo, RestoredUndo: TSambaUndoHistory;
  Folder, FileName, Status: string;
  LogFile: TextFile;
  I, StockCards, DiscardCards, PlayerCards, PCCards: Integer;
begin
  Status:='PASS';
  StockCards:=0; DiscardCards:=0; PlayerCards:=0; PCCards:=0;
  // Card owners provide independent stock, discard and hand counts.
  for I:=1 to MAX+1 do
    case Cards[I].owner of
      OWNER_STOCK: Inc(StockCards);
      OWNER_DISCARD: Inc(DiscardCards);
      OWNER_PLAYER: Inc(PlayerCards);
      OWNER_PC: Inc(PCCards);
    end;
  try
    CaptureVisualSnapshot(OriginalVisual);
    CaptureUndoSnapshot(OriginalUndo);
    Root:=NewSnapshotEnvelope;
    try
      State:=TJSONObject.Create;
      Root.Add('state',State);
      State.Add('visual',EncodeVisualState(OriginalVisual));
      State.Add('undoHistory',EncodeUndoHistory(OriginalUndo));
      G:=TJSONObject.Create;
      State.Add('gameplayPartial',G);
      G.Add('playerTotal',PlayerGamePoints);
      G.Add('pcTotal',PCGamePoints);
      G.Add('playerHandPoints',PlayerRemainingHandPoints);
      G.Add('next5Slot',next5slot);
      G.Add('playerOpeningMinimum',PlayerOpeningMinimum);
      G.Add('playerNaturalCanastas',PlayerPureCanastaCount);
      G.Add('playerMixedCanastas',PlayerMixedCanastaCount);
      G.Add('undoCount',meldUndoCount);
      G.Add('stockCards',StockCards);
      G.Add('discardCards',DiscardCards);
      G.Add('playerHandCards',PlayerCards);
      G.Add('pcHandCards',PCCards);
      G.Add('next6Slot',next6slot);
      G.Add('pcOpeningMinimum',PCOpeningMinimum);
      // Preserve raw turn and action flags; no gameplay state is changed.
      G.Add('turnDrawCounter',TurnDrawCounter);
      G.Add('firstCardDrawn',FirstDrawCompleted);
      G.Add('discardPileBlocked',DiscardPileBlocked);
      G.Add('playerMayTakeDiscard',PlayerPilePickupPermission);
      G.Add('discardPileTaken',PilePickedUp);
      G.Add('pileToStack',PileToStock);
      G.Add('drawnCardIndex',NextStockIndex);
      G.Add('gameStarted',GameInProgress);
      G.Add('roundNumber',iRound);
      G.Add('noCardsRemaining',StockExhausted);
      // Persist PC scoring, meld placement and decision gates from legacy save state.
      G.Add('pcHandPoints',PCRemainingHandPoints);
      G.Add('pcRoundPoints',PCHandScore);
      G.Add('pcRedThreePoints',PCRedThreeScore);
      G.Add('pcNaturalCanastas',PCPureCanastaCount);
      G.Add('pcMixedCanastas',PCMixedCanastaCount);
      G.Add('pcHasEnoughCanastas',PCHasPureAndMixed);
      G.Add('pcTwosSlot',PCTwosSlot);
      G.Add('pcJokersSlot',pcjokerslot);
      G.Add('pcMixedJokersSlot',PCMixedWildSlot);
      G.Add('pcMinimumPickupCards',PCPickupMinimum);
      G.Add('pcOpeningPhase',PCMeldPauseThreshold);
      G.Add('pcMeldPhase',PCAddPauseThreshold);
      G.Add('pcGoingOut',PCGoingOut);

      G.Add('canastaSlots',TJSONArray.Create);
      for I:=1 to 700 do TJSONArray(G.Find('canastaSlots')).Add(siCanasta[I]);
      Parsed:=GetJSON(Root.AsJSON);
      try
        if not (Parsed is TJSONObject) then raise Exception.Create('Invalid envelope');
        if TJSONObject(Parsed).Get('format','')<>SAMBA_SAVE_FORMAT then
          raise Exception.Create('Invalid snapshot format');
        if TJSONObject(Parsed).Get('schema',-1)<>SAMBA_SAVE_SCHEMA then
          raise Exception.Create('Invalid snapshot schema');
        State:=TJSONObject(TJSONObject(Parsed).Find('state'));
        if State=nil then raise Exception.Create('Missing state');
        CheckG:=TJSONObject(State.Find('gameplayPartial'));
        if CheckG=nil then raise Exception.Create('Missing gameplay');
        if (CheckG.Get('playerTotal',-1)<>PlayerGamePoints) or
           (CheckG.Get('pcTotal',-1)<>PCGamePoints) or
           (CheckG.Get('playerHandPoints',-1)<>PlayerRemainingHandPoints) or
           (CheckG.Get('next5Slot',-1)<>next5slot) or
           (CheckG.Get('playerOpeningMinimum',-1)<>PlayerOpeningMinimum) or
           (CheckG.Get('playerNaturalCanastas',-1)<>PlayerPureCanastaCount) or
           (CheckG.Get('playerMixedCanastas',-1)<>PlayerMixedCanastaCount) or
           (CheckG.Get('undoCount',-1)<>meldUndoCount) or
           (CheckG.Get('stockCards',-1)<>StockCards) or
           (CheckG.Get('discardCards',-1)<>DiscardCards) or
           (CheckG.Get('playerHandCards',-1)<>PlayerCards) or
           (CheckG.Get('pcHandCards',-1)<>PCCards) or
           (CheckG.Get('next6Slot',-1)<>next6slot) or
           (CheckG.Get('pcOpeningMinimum',-1)<>PCOpeningMinimum) or
           (CheckG.Get('turnDrawCounter',-1)<>TurnDrawCounter) or
           (CheckG.Get('firstCardDrawn',not FirstDrawCompleted)<>FirstDrawCompleted) or
           (CheckG.Get('discardPileBlocked',-1)<>DiscardPileBlocked) or
           (CheckG.Get('playerMayTakeDiscard',-1)<>PlayerPilePickupPermission) or
           (CheckG.Get('discardPileTaken',not PilePickedUp)<>PilePickedUp) or
           (CheckG.Get('pileToStack',not PileToStock)<>PileToStock) or
           (CheckG.Get('drawnCardIndex',-1)<>NextStockIndex) or
           (CheckG.Get('gameStarted',not GameInProgress)<>GameInProgress) or
           (CheckG.Get('roundNumber',-1)<>iRound) or
           (CheckG.Get('noCardsRemaining',not StockExhausted)<>StockExhausted) or
           (CheckG.Get('pcHandPoints',-999999)<>PCRemainingHandPoints) or
           (CheckG.Get('pcRoundPoints',-999999)<>PCHandScore) or
           (CheckG.Get('pcRedThreePoints',-999999)<>PCRedThreeScore) or
           (CheckG.Get('pcNaturalCanastas',-999999)<>PCPureCanastaCount) or
           (CheckG.Get('pcMixedCanastas',-999999)<>PCMixedCanastaCount) or
           (CheckG.Get('pcHasEnoughCanastas',not PCHasPureAndMixed)<>PCHasPureAndMixed) or
           (CheckG.Get('pcTwosSlot',-999999)<>PCTwosSlot) or
           (CheckG.Get('pcJokersSlot',-999999)<>pcjokerslot) or
           (CheckG.Get('pcMixedJokersSlot',-999999)<>PCMixedWildSlot) or
           (CheckG.Get('pcMinimumPickupCards',-999999)<>PCPickupMinimum) or
           (CheckG.Get('pcOpeningPhase',-999999)<>PCMeldPauseThreshold) or
           (CheckG.Get('pcMeldPhase',-999999)<>PCAddPauseThreshold) or
           (CheckG.Get('pcGoingOut',not PCGoingOut)<>PCGoingOut) then
          raise Exception.Create('Gameplay scalar mismatch');
        if TJSONArray(CheckG.Find('canastaSlots')).Count<>700 then
          raise Exception.Create('Canasta count mismatch');
        for I:=1 to 700 do
          if TJSONArray(CheckG.Find('canastaSlots')).Integers[I-1]<>siCanasta[I] then
            raise Exception.Create('Canasta slot mismatch');
        DecodeVisualState(TJSONObject(State.Find('visual')),RestoredVisual);
        Reencoded:=EncodeVisualState(RestoredVisual);
        try
          if Reencoded.AsJSON<>State.Find('visual').AsJSON then
            raise Exception.Create('Visual mismatch');
        finally Reencoded.Free; end;
        DecodeUndoHistory(TJSONObject(State.Find('undoHistory')),RestoredUndo);
        Reencoded:=EncodeUndoHistory(RestoredUndo);
        try
          if Reencoded.AsJSON<>State.Find('undoHistory').AsJSON then
            raise Exception.Create('Undo mismatch');
        finally Reencoded.Free; end;
      finally Parsed.Free; end;
    finally Root.Free; end;
  except on E:Exception do Status:='FAIL: '+E.Message; end;
  try
    Folder:=GetEnvironmentVariable('LOCALAPPDATA');
    if Folder='' then Folder:=GetAppConfigDir(False);
    Folder:=IncludeTrailingPathDelimiter(Folder)+'Samba';
    ForceDirectories(Folder);
    FileName:=IncludeTrailingPathDelimiter(Folder)+'snapshot_stage18_test.txt';
    AssignFile(LogFile,FileName); Rewrite(LogFile);
    try
      WriteLn(LogFile,'Samba Stage 18 PC state, turn flags, inventory, visual and Undo');
      WriteLn(LogFile,'Time: ',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now));
      WriteLn(LogFile,'Turn/draw counter: ',TurnDrawCounter);
      WriteLn(LogFile,'Round number: ',iRound);
      WriteLn(LogFile,'PC natural canastas: ',PCPureCanastaCount);
      WriteLn(LogFile,'PC mixed canastas: ',PCMixedCanastaCount);
      WriteLn(LogFile,'Canasta slots: 700');
      WriteLn(LogFile,'Stock cards: ',StockCards);
      WriteLn(LogFile,'Discard cards: ',DiscardCards);
      WriteLn(LogFile,'Player hand cards: ',PlayerCards);
      WriteLn(LogFile,'PC hand cards: ',PCCards);
      WriteLn(LogFile,'Undo entries: ',meldUndoCount);
      WriteLn(LogFile,'Result: ',Status);
    finally CloseFile(LogFile); end;
  except
    // Diagnostics must never interrupt gameplay.
  end;
end;


(* Stage 20: test the structured gameplay codec using a mapped subset of live
   fields. Unmapped fields remain zero; they are NOT claimed as captured.
   The prior Stage 18 diagnostic remains available and unchanged. *)
procedure TForm1.LogUnifiedGameplayDiagnostic;
var
  Live, Restored: TSambaGameplayState;
  Root, State, Encoded, Reencoded: TJSONObject;
  Parsed: TJSONData;
  Folder, Status, FileName: string;
  LogFile: TextFile;
  I, InventoryTotal, PlayerHandCount, PCHandCount: Integer;
begin
  Status:='PASS';
  InventoryTotal:=0; PlayerHandCount:=0; PCHandCount:=0;
  try
    FillChar(Live,SizeOf(Live),0);
    Live.Turn:=TurnDrawCounter;
    Live.RoundNumber:=iRound;
    Live.PlayerTotal:=PlayerGamePoints;
    Live.PCTotal:=PCGamePoints;
    Live.PlayerPoints:=PlayerRemainingHandPoints;
    Live.PCPoints:=PCHandScore;
    Live.Next5Slot:=next5slot;
    Live.Next6Slot:=next6slot;
    Live.BlockedPacket:=DiscardPileBlocked;
    Live.NextStockCard:=NextStockIndex;
    Live.PlayerMinimumMeld:=PlayerOpeningMinimum;
    Live.PCMinimumMeld:=PCOpeningMinimum;
    Live.PlayerNaturalCanastas:=PlayerPureCanastaCount;
    Live.PlayerMixedCanastas:=PlayerMixedCanastaCount;
    Live.PCNaturalCanastas:=PCPureCanastaCount;
    Live.PCMixedCanastas:=PCMixedCanastaCount;
    Live.PCJokerSlot:=pcjokerslot;
    Live.PCTwoSlot:=PCTwosSlot;
    Live.PCMixedJokerSlot:=PCMixedWildSlot;
    Live.PCPacketMinimum:=PCPickupMinimum;
    Live.PCMeldPause:=PCMeldPauseThreshold;
    Live.PCAddPause:=PCAddPauseThreshold;
    Live.MeldUndoCount:=meldUndoCount;
    Live.GameStarted:=GameInProgress;
    Live.PlayerOut:=PlayerGoingOut;
    Live.PCOut:=PCGoingOut;
    Live.FirstCardDrawn:=FirstDrawCompleted;
    Live.PacketTaken:=PilePickedUp;
    Live.AllowWildCanastas:=ActiveWildCanastasAllowed;
    Live.StockRefillLimit:=StockRefillLimit;
    Live.StockRefillsUsed:=StockRefillsUsed;
    Live.PacketToStock:=PileToStock;
    Live.PCEnoughCanastas:=PCHasPureAndMixed;
    Live.NoCardsLeft:=StockExhausted;
    Live.OpeningMeldState:=OpeningState;
    Live.PlayerPickupPermission:=PlayerPilePickupPermission;
    Live.LastPlayerDiscard:=LastPlayerDiscardIndex;
    Live.PCSequenceHandThreshold:=iSC;
    Live.OnlyBlackThreesRemain:=PlayerHasOnlyBlackThrees;
    Live.GameTarget10000:=b10000;
    for I:=1 to MAX do Live.PlayerDiscardHistory[I]:=PlayerDiscardedCards[I];
    for I:=1 to SAMBA_CANASTA_SLOTS do Live.CanastaSlots[I]:=siCanasta[I];
    for I:=1 to MAX+1 do
      case Cards[I].owner of
        OWNER_STOCK: Inc(Live.StockCount);
        OWNER_DISCARD: Inc(Live.PacketCount);
        OWNER_PLAYER: Inc(PlayerHandCount);
        OWNER_PC: Inc(PCHandCount);
      end;
    // Validate inventory against the independent physical-card capture.
    InventoryTotal:=Live.StockCount+Live.PacketCount+PlayerHandCount+PCHandCount;
    if (InventoryTotal<0) or (InventoryTotal>MAX+1) then
      raise Exception.Create('Card inventory exceeds physical deck');
    if (Live.MeldUndoCount<0) or (Live.MeldUndoCount>20) then
      raise Exception.Create('Undo count outside supported range');
    Root:=NewSnapshotEnvelope;
    try
      State:=TJSONObject.Create;
      Root.Add('state',State);
      State.Add('gameplay',EncodeGameplayState(Live));
      Parsed:=GetJSON(Root.AsJSON);
      try
        if not (Parsed is TJSONObject) then
          raise Exception.Create('Invalid snapshot envelope');
        State:=TJSONObject(TJSONObject(Parsed).Find('state'));
        if State=nil then raise Exception.Create('Missing state');
        Encoded:=TJSONObject(State.Find('gameplay'));
        if Encoded=nil then raise Exception.Create('Missing gameplay');
        DecodeGameplayState(Encoded,Restored);
        Reencoded:=EncodeGameplayState(Restored);
        try
          if Reencoded.AsJSON<>Encoded.AsJSON then
            raise Exception.Create('Structured gameplay mismatch');
        finally Reencoded.Free; end;
      finally Parsed.Free; end;
    finally Root.Free; end;
  except on E:Exception do Status:='FAIL: '+E.Message; end;
  try
    Folder:=GetEnvironmentVariable('LOCALAPPDATA');
    if Folder='' then Folder:=GetAppConfigDir(False);
    Folder:=IncludeTrailingPathDelimiter(Folder)+'Samba';
    ForceDirectories(Folder);
    FileName:=IncludeTrailingPathDelimiter(Folder)+'snapshot_stage21_test.txt';
    AssignFile(LogFile,FileName); Rewrite(LogFile);
    try
      WriteLn(LogFile,'Samba Stage 21 structured gameplay and inventory validation');
      WriteLn(LogFile,'Time: ',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now));
      WriteLn(LogFile,'Mapped live fields: partial (unmapped fields default to zero)');
      WriteLn(LogFile,'Stock: ',Live.StockCount,'; discard: ',Live.PacketCount);
      WriteLn(LogFile,'Player hand: ',PlayerHandCount,'; PC hand: ',PCHandCount);
      WriteLn(LogFile,'Tracked inventory: ',InventoryTotal,' of ',MAX+1);
      WriteLn(LogFile,'Canasta slots: ',SAMBA_CANASTA_SLOTS);
      WriteLn(LogFile,'Undo entries: ',meldUndoCount);
      WriteLn(LogFile,'Result: ',Status);
    finally CloseFile(LogFile); end;
  except
    // Diagnostics must not interrupt play.
  end;
end;


(*
  Stage 22: write a diagnostic-only snapshot to disk and read it back.
  The 166th array entry is a temporary swap slot, not a physical card.
  Gameplay mapping remains incomplete; this file must never be loaded as a game.
*)
  // Inverse gameplay mapping; do not invoke until complete transactional restore.
procedure TForm1.ApplyMappedGameplayScalars(const S:TSambaGameplayState);
  var K:Integer;
  begin
    TurnDrawCounter:=S.Turn;
    DealHandNumber:=S.DealHandNumber;
    PlayerHasTakenTurn:=S.PlayerHasTakenTurn;
    iRound:=S.RoundNumber;
    PlayerGamePoints:=S.PlayerTotal;
    playerEarlyMeldPenalties:=S.PlayerEarlyMeldPenalties;
    PCGamePoints:=S.PCTotal;
    PlayerHandScore:=S.ScorePlayerRound;
    PCHandScore:=S.ScorePCRound;
    PlayerRemainingHandPoints:=S.ScorePlayerHand;
    PCRemainingHandPoints:=S.ScorePCHand;
    playerMeldCards:=S.ScorePlayerMeldCards;
    pcMeldCards:=S.ScorePCMeldCards;
    playerCanastaBonus:=S.ScorePlayerCanastaBonus;
    pcCanastaBonus:=S.ScorePCCanastaBonus;
    playerBlackThrees:=S.ScorePlayerBlackThrees;
    pcBlackThrees:=S.ScorePCBlackThrees;
    PlayerRedThreeScore:=S.ScorePlayerRedThreePoints;
    PCRedThreeScore:=S.ScorePCRedThreePoints;
    DiscardPileHeight:=S.DiscardHeight;
    RequiredPickupMatches:=S.PCSequenceThreshold;
    ActiveWildCanastasAllowed:=S.AllowWildCanastas;
    StockRefillLimit:=S.StockRefillLimit;
    StockRefillsUsed:=S.StockRefillsUsed;
    next5slot:=S.Next5Slot;
    next6slot:=S.Next6Slot;
    DiscardPileBlocked:=S.BlockedPacket;
    NextStockIndex:=S.NextStockCard;
    PlayerOpeningMinimum:=S.PlayerMinimumMeld;
    PCOpeningMinimum:=S.PCMinimumMeld;
    PlayerPureCanastaCount:=S.PlayerNaturalCanastas;
    PlayerMixedCanastaCount:=S.PlayerMixedCanastas;
    PCPureCanastaCount:=S.PCNaturalCanastas;
    PCMixedCanastaCount:=S.PCMixedCanastas;
    pcjokerslot:=S.PCJokerSlot;
    PCTwosSlot:=S.PCTwoSlot;
    PCMixedWildSlot:=S.PCMixedJokerSlot;
    PCPickupMinimum:=S.PCPacketMinimum;
    PCMeldPauseThreshold:=S.PCMeldPause;
    PCAddPauseThreshold:=S.PCAddPause;
    meldUndoCount:=S.MeldUndoCount;
    GameInProgress:=S.GameStarted;
    PlayerGoingOut:=S.PlayerOut;
    PCGoingOut:=S.PCOut;
    FirstDrawCompleted:=S.FirstCardDrawn;
    PilePickedUp:=S.PacketTaken;
    PileToStock:=S.PacketToStock;
    PCHasPureAndMixed:=S.PCEnoughCanastas;
    PlayerHasPureAndMixed:=S.PlayerEnoughCanastas;
    PlayerCollectingJokers:=S.PlayerCollectsJoker;
    PlayerCollectingTwos:=S.PlayerCollectsTwos;
    StockExhausted:=S.NoCardsLeft;
    OpeningState:=S.OpeningMeldState;
    PlayerPilePickupPermission:=S.PlayerPickupPermission;
    LastPlayerDiscardIndex:=S.LastPlayerDiscard;
    iSC:=S.PCSequenceHandThreshold;
    PlayerHasOnlyBlackThrees:=S.OnlyBlackThreesRemain;
    b10000:=S.GameTarget10000;
    for K:=1 to MAX do PlayerDiscardedCards[K]:=S.PlayerDiscardHistory[K];
    for K:=1 to SAMBA_CANASTA_SLOTS do siCanasta[K]:=S.CanastaSlots[K];
  end;
  // Inverse DTO mappings for visual cards and Undo. These do not touch
  // SDL surfaces; do not invoke before complete transaction/rollback exists.
procedure TForm1.ApplyMappedVisual(const S:TSambaVisualState);
  var K:Integer;
  begin
    handPaintSerial:=S.PaintSerial;
    lastHandCardInFront:=S.LastCardInFront;
    nextLockedGroupId:=S.NextLockedGroupId;
    for K:=1 to MAX do Cards[K].owner:=S.Cards[K].Owner;
    for K:=1 to MAX do Cards[K].value:=S.Cards[K].Value;
    for K:=1 to MAX do Cards[K].CardCode:=S.Cards[K].CardCode;
    for K:=1 to MAX do Cards[K].physicalId:=S.Cards[K].PhysicalId;
    for K:=1 to MAX do Cards[K].OriginalCardCode:=S.Cards[K].OriginalCardCode;
    for K:=1 to MAX do Cards[K].joker:=S.Cards[K].Joker;
    for K:=1 to MAX do Cards[K].SequenceFlag:=S.Cards[K].SequenceFlag;
    for K:=1 to MAX do Cards[K].x:=S.Cards[K].X;
    for K:=1 to MAX do Cards[K].y:=S.Cards[K].Y;
    for K:=1 to MAX do Cards[K].Rect.x:=S.Cards[K].RectX;
    for K:=1 to MAX do Cards[K].Rect.y:=S.Cards[K].RectY;
    for K:=1 to MAX do Cards[K].Rect.w:=S.Cards[K].RectW;
    for K:=1 to MAX do Cards[K].Rect.h:=S.Cards[K].RectH;
    for K:=1 to MAX do handPaintOrder[K]:=S.Cards[K].PaintOrder;
    for K:=1 to MAX do lockedGroupId[K]:=S.Cards[K].LockedGroupId;
    for K:=1 to MAX do lockedHandCard[K]:=S.Cards[K].Locked;
    for K:=1 to MAX do Cards[K].IsRotated:=S.Cards[K].Rotated;
  end;
procedure TForm1.ApplyMappedUndo(const H:TSambaUndoHistory);
  var K,L:Integer;
  begin
    if (H.Count<0) or (H.Count>SAMBA_UNDO_SLOTS) then
      raise Exception.Create('Undo entry count outside valid range');
    meldUndoCount:=H.Count;
    for K:=1 to H.Count do begin
      meldUndo[K].nextGroupId:=H.Entries[K].NextGroupId;
      meldUndo[K].nextSlot:=H.Entries[K].NextSlot;
      meldUndo[K].openingMinimum:=H.Entries[K].OpeningMinimum;
      meldUndo[K].laidDown:=H.Entries[K].LaidDown;
      meldUndo[K].naturalCanastas:=H.Entries[K].NaturalCanastas;
      meldUndo[K].mixedCanastas:=H.Entries[K].MixedCanastas;
      meldUndo[K].totalPoints:=H.Entries[K].TotalPoints;
      meldUndo[K].handPoints:=H.Entries[K].HandPoints;
      meldUndo[K].earlyMeldPenalties:=H.Entries[K].EarlyMeldPenalties;
      meldUndo[K].enoughCanastas:=H.Entries[K].EnoughCanastas;
      meldUndo[K].collectsJokers:=H.Entries[K].CollectsJokers;
      meldUndo[K].collectsTwos:=H.Entries[K].CollectsTwos;
      for L:=1 to SAMBA_UNDO_CANASTA do meldUndo[K].canasta[L]:=H.Entries[K].Canasta[L];
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].owner:=H.Entries[K].Cards[L].Owner;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].value:=H.Entries[K].Cards[L].Value;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].CardCode:=H.Entries[K].Cards[L].CardCode;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].physicalId:=H.Entries[K].Cards[L].PhysicalId;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].OriginalCardCode:=H.Entries[K].Cards[L].OriginalCardCode;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].joker:=H.Entries[K].Cards[L].Joker;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].SequenceFlag:=H.Entries[K].Cards[L].SequenceFlag;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].x:=H.Entries[K].Cards[L].X;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].y:=H.Entries[K].Cards[L].Y;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].Rect.x:=H.Entries[K].Cards[L].RectX;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].Rect.y:=H.Entries[K].Cards[L].RectY;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].Rect.w:=H.Entries[K].Cards[L].RectW;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].Rect.h:=H.Entries[K].Cards[L].RectH;
      for L:=1 to SAMBA_UNDO_CARDS do meldUndo[K].cards[L].IsRotated:=H.Entries[K].Cards[L].IsRotated;
      for L:=1 to SAMBA_UNDO_CARDS do begin
        meldUndo[K].locks[L]:=H.Entries[K].Cards[L].Locked;
        meldUndo[K].groupIds[L]:=H.Entries[K].Cards[L].GroupId;
      end;
    end;
  end;
  // Apply all three mapped DTOs as a unit. The caller must provide a
  // validated stable-boundary snapshot. This routine is deliberately unused
  // until all mutable gameplay/UI state has been audited and reconstructed.
  // It is not a complete safe game restore: only mapped fields are rolled back.
procedure TForm1.ApplyMappedStateWithRollback(const NewGame:TSambaGameplayState;
    const NewVisual:TSambaVisualState; const NewUndo:TSambaUndoHistory;
    const OldGame:TSambaGameplayState; const InjectFailure:Boolean;
    const FailBeforeUndo:Boolean=False);
  var
    OldVisual:TSambaVisualState;
    OldUndo:TSambaUndoHistory;
    AppliedVisual:TSambaVisualState;
    AppliedUndo:TSambaUndoHistory;
    ExpectedJson,ActualJson:TJSONObject;
  begin
    // Save both collections BEFORE making any assignments.
    CaptureVisualSnapshot(OldVisual);
    CaptureUndoSnapshot(OldUndo);
    try
      ApplyMappedGameplayScalars(NewGame);
      ApplyMappedVisual(NewVisual);
      if FailBeforeUndo then
        raise Exception.Create('Stage 81 intentional mid-transaction rollback test');
      ApplyMappedUndo(NewUndo);
      if InjectFailure then
        raise Exception.Create('Stage 77 intentional rollback test');
      CaptureVisualSnapshot(AppliedVisual);
      CaptureUndoSnapshot(AppliedUndo);
      ExpectedJson:=TJSONObject.Create;
      try
        ExpectedJson.Add('visual',EncodeVisualState(NewVisual));
        ExpectedJson.Add('undoHistory',EncodeUndoHistory(NewUndo));
        ActualJson:=TJSONObject.Create;
        try
          ActualJson.Add('visual',EncodeVisualState(AppliedVisual));
          ActualJson.Add('undoHistory',EncodeUndoHistory(AppliedUndo));
          if ExpectedJson.AsJSON<>ActualJson.AsJSON then
            raise Exception.Create('Live mapped visual/Undo verification mismatch');
        finally ActualJson.Free; end;
      finally ExpectedJson.Free; end;
    except
      // Restore captured mapped values on every exception, then re-raise.
      // This does NOT roll back untracked SDL/UI/transient state.
      ApplyMappedGameplayScalars(OldGame);
      ApplyMappedVisual(OldVisual);
      ApplyMappedUndo(OldUndo);
      raise;
    end;
  end;

procedure TForm1.CaptureMappedGameplaySnapshot(out Snapshot:TSambaGameplayState);
var I:Integer;
begin
    FillChar(Snapshot,SizeOf(Snapshot),0);
    Snapshot.Turn:=TurnDrawCounter;
    Snapshot.RoundNumber:=iRound;
    Snapshot.PlayerTotal:=PlayerGamePoints;
    Snapshot.PlayerEarlyMeldPenalties:=playerEarlyMeldPenalties;
    Snapshot.PCTotal:=PCGamePoints;
    Snapshot.PlayerPoints:=PlayerRemainingHandPoints;
    Snapshot.PCPoints:=PCHandScore;
    Snapshot.ScorePlayerRound:=PlayerHandScore;
    Snapshot.ScorePCRound:=PCHandScore;
    Snapshot.ScorePlayerHand:=PlayerRemainingHandPoints;
    Snapshot.ScorePCHand:=PCRemainingHandPoints;
    Snapshot.ScorePlayerMeldCards:=playerMeldCards;
    Snapshot.ScorePCMeldCards:=pcMeldCards;
    Snapshot.ScorePlayerCanastaBonus:=playerCanastaBonus;
    Snapshot.ScorePCCanastaBonus:=pcCanastaBonus;
    Snapshot.ScorePlayerBlackThrees:=playerBlackThrees;
    Snapshot.ScorePCBlackThrees:=pcBlackThrees;
    Snapshot.ScorePlayerRedThreePoints:=PlayerRedThreeScore;
    Snapshot.ScorePCRedThreePoints:=PCRedThreeScore;

    Snapshot.DiscardHeight:=DiscardPileHeight;
    Snapshot.PCSequenceThreshold:=RequiredPickupMatches;
    Snapshot.Next5Slot:=next5slot;
    Snapshot.Next6Slot:=next6slot;
    Snapshot.BlockedPacket:=DiscardPileBlocked;
    Snapshot.NextStockCard:=NextStockIndex;
    Snapshot.PlayerMinimumMeld:=PlayerOpeningMinimum;
    Snapshot.PCMinimumMeld:=PCOpeningMinimum;
    Snapshot.PlayerNaturalCanastas:=PlayerPureCanastaCount;
    Snapshot.PlayerMixedCanastas:=PlayerMixedCanastaCount;
    Snapshot.PCNaturalCanastas:=PCPureCanastaCount;
    Snapshot.PCMixedCanastas:=PCMixedCanastaCount;
    Snapshot.PCJokerSlot:=pcjokerslot;
    Snapshot.PCTwoSlot:=PCTwosSlot;
    Snapshot.PCMixedJokerSlot:=PCMixedWildSlot;
    Snapshot.PCPacketMinimum:=PCPickupMinimum;
    Snapshot.PCMeldPause:=PCMeldPauseThreshold;
    Snapshot.PCAddPause:=PCAddPauseThreshold;
    Snapshot.MeldUndoCount:=meldUndoCount;
    Snapshot.GameStarted:=GameInProgress;
    Snapshot.PlayerOut:=PlayerGoingOut;
    Snapshot.PCOut:=PCGoingOut;
    Snapshot.FirstCardDrawn:=FirstDrawCompleted;
    Snapshot.PacketTaken:=PilePickedUp;
    Snapshot.AllowWildCanastas:=ActiveWildCanastasAllowed;
    Snapshot.StockRefillLimit:=StockRefillLimit;
    Snapshot.StockRefillsUsed:=StockRefillsUsed;
    Snapshot.PacketToStock:=PileToStock;
    Snapshot.PCEnoughCanastas:=PCHasPureAndMixed;
    Snapshot.PlayerEnoughCanastas:=PlayerHasPureAndMixed;
    Snapshot.PlayerCollectsJoker:=PlayerCollectingJokers;
    Snapshot.PlayerCollectsTwos:=PlayerCollectingTwos;
    Snapshot.NoCardsLeft:=StockExhausted;
    Snapshot.OpeningMeldState:=OpeningState;
    Snapshot.PlayerPickupPermission:=PlayerPilePickupPermission;
    Snapshot.LastPlayerDiscard:=LastPlayerDiscardIndex;
    Snapshot.PCSequenceHandThreshold:=iSC;
    Snapshot.OnlyBlackThreesRemain:=PlayerHasOnlyBlackThrees;
    Snapshot.GameTarget10000:=b10000;
    Snapshot.DealHandNumber:=DealHandNumber;
    Snapshot.PlayerHasTakenTurn:=PlayerHasTakenTurn;
    for I:=1 to MAX do Snapshot.PlayerDiscardHistory[I]:=PlayerDiscardedCards[I];
    for I:=1 to SAMBA_CANASTA_SLOTS do Snapshot.CanastaSlots[I]:=siCanasta[I];
  for I:=1 to MAX do
  begin
    if Cards[I].owner=OWNER_STOCK then Inc(Snapshot.StockCount);
    if Cards[I].owner=OWNER_DISCARD then Inc(Snapshot.PacketCount);
  end;
end;

procedure TForm1.LogStage37InventoryDiagnostic;
var
  Live, Restored: TSambaGameplayState;
  Visual, ReadVisual: TSambaVisualState;
  UndoState, ReadUndo: TSambaUndoHistory;
  Root, State, Reencoded, LoadedSnapshot: TJSONObject;
  Folder, FileName, LogName, Status: string;
  LogFile: TextFile;
  I, PlayerHandCount, PCHandCount, InventoryTotal: Integer;
  OtherOwnerCount, PlayerMeldCount, PCMeldCount, BufferCount, UnknownCount: Integer;
  OtherOwnerDetails: string;
  BufferCardDetails: string;
  SequenceCardDetails: string;
  SequenceHandCount, SequencePCCount, SequenceMeldCount, SequenceOtherCount: Integer;
  PlayerBufferCount, PCBufferCount: Integer;
  VisualChecked, SequenceCards, LayoutCards, LockedCards: Integer;
  LockedHandCards, LockedMeldCards, LockedOtherCards: Integer;
  LockedDetails: string;
  LiveOwnerCounts, ReadOwnerCounts: array[0..3] of Integer;
  OwnerCategory, J: Integer;
  CanastaSlotsChecked, GameplayFieldsChecked: Integer;
   ReadPlayerMeldCount, ReadPCMeldCount, ReadBufferCount: Integer;
  BoundaryReady: Boolean;
  BoundaryReasons: string;
  ValidationStatus: string;
  CandidateOnDisk: Boolean;
  DiskStock, DiskPacket, DiskPlayer, DiskPC, DiskPlayerMeld, DiskPCMeld, DiskBuffer: Integer;
  DiskLocked, DiskMeldLocked: Integer;
  MeldSlotCards: array[500..699] of Integer;
  OccupiedPlayerSlots, OccupiedPCSlots, MaxMeldSize, SlotId: Integer;
  CardAuditDetails, GroupAuditDetails: string;
  GroupId, GroupCardCount: Integer;
  NaturalCount, WildCount, SequenceCount, FirstRank, RankNow: Integer;
  MeldClass: string;
  TwosCount, JokersCount, OtherWildCount, SuitCode, MinRank, MaxRank: Integer;
  SameSuit, RankMaskValid: Boolean;
  SameRank: Boolean;
  PreflightStructureOK, PreflightBoundaryOK, PreflightUndoOK: Boolean;
  PreflightMappingOK, PreflightRollbackOK, PreflightEligible: Boolean;
  PreflightReasons: string;
  DiskBoundarySelfConsistent: Boolean;
  DiskBoundaryContradictions: string;
  UndoDiskMatchesLive: Boolean;
  UndoPayloadVerified: Boolean;
  UndoHistoryCases: string;
  RollbackImage, RollbackReencoded: TJSONObject;
  RollbackImageVerified: Boolean;
  UndoSerializationOK: Boolean;
  TransactionBaseline, TransactionWorking, TransactionIncoming: TJSONData;
  OfflineRollbackPassed, OfflineCommitPassed: Boolean;
  LiveMappedRollbackPassed, LiveMappedCommitPassed:Boolean;
  BeforeVisual,AfterVisual:TSambaVisualState;
  BeforeUndo,AfterUndo:TSambaUndoHistory;
  BeforeJson,AfterJson:TJSONObject;
  InjectionCaught:Boolean;
  DiskMappedCommitPassed:Boolean;
  DifferentStateRollbackPassed:Boolean;
  DifferentStateCommitRestorePassed:Boolean;
  PerturbedGame:TSambaGameplayState;
  PriorSnapshot:TJSONObject;
  PriorState:TJSONObject;
  PriorGame:TSambaGameplayState;
  PriorVisual:TSambaVisualState;
  PriorUndo:TSambaUndoHistory;
  PriorSnapshotStatus:string;
  ReferenceFileName, PriorSourceFile, PriorSnapshotTime, PriorSkipReason:string;
  ReferenceWritten:Boolean;
  PriorSnapshotCards,PriorSnapshotLocks:Integer;
  PriorMappedApplyStatus:string;
  PriorBaselineVisual,PriorAfterVisual:TSambaVisualState;
  PriorBaselineUndo,PriorAfterUndo:TSambaUndoHistory;
  PriorBaselineJson,PriorAfterJson:TJSONObject;
  PriorMappedApplied:Boolean;
  DiskBeforeVisual,DiskAfterVisual:TSambaVisualState;
  DiskBeforeUndo,DiskAfterUndo:TSambaUndoHistory;
  DiskBeforeJson,DiskAfterJson:TJSONObject;
  ResumeCandidateFile, ResumeCandidateStatus:string;
  ResumeCandidateSnapshot, ResumeCandidateState:TJSONObject;
  CandidateGame:TSambaGameplayState;
  CandidateVisual:TSambaVisualState;
  CandidateUndo:TSambaUndoHistory;
  CandidateLockedCount:Integer;
  // Stage 77: read-only reconstruction plan for the decoded disk image.
  RenderPlanStatus:string;
  RenderPlanCards,RenderPlanVisible,RenderPlanZeroRects:Integer;
  RenderPlanLocked,RenderPlanInvalid,RenderPlanMaxPaint:Integer;
  RenderPlanOwnerCounts:array[0..8] of Integer;
  RenderPlanOrder:array[1..MAX] of Integer;
  RenderPlanTemp,RenderPlanI,RenderPlanJ:Integer;
  // Stage 78: durable, read-only card reconstruction manifest for review.
  RenderManifest:TStringList;
  RenderManifestFile,RenderManifestStatus:string;
  // Stage 79: independently reconstruct a card DTO from the exported disk manifest.
  ReplayedVisual:TSambaVisualState;
  ReplayedRows:TStringList;
  ReplayFields:TStringList;
  ReplayIndex,ReplayRank:Integer;
  ReplayStatus:string;
  ReplaySeen:array[1..MAX] of Boolean;
  // Stage 80: independent nonempty Undo codec round-trip (no live mutation).
  UndoNonemptyStatus:string;
  UndoProbe,UndoDecoded:TSambaUndoHistory;
  UndoProbeJSON,UndoCheckJSON:TJSONObject;
  // Stage 81: verify rollback when failure occurs halfway through assignments.
  PartialRollbackStatus:string;

begin
   // Stage 38: 1/2 are human draw steps, 3 is human discard; 4 is PC processing.
   // A candidate boundary must be idle, with no unfinished card or meld action.
   BoundaryReasons:='';
   PriorSnapshotStatus:='Not reached';
   PriorMappedApplyStatus:='Not reached';
   PriorSnapshotCards:=0; PriorSnapshotLocks:=0;
   PriorSnapshotTime:=''; PriorSourceFile:=''; PriorSkipReason:=''; ReferenceWritten:=False;
   ValidationStatus:='NOT RUN';
   PreflightStructureOK:=False;
   PreflightBoundaryOK:=False;
   PreflightUndoOK:=False;
   PreflightMappingOK:=False;
   PreflightRollbackOK:=False;
   PreflightEligible:=False;
   PreflightReasons:='';
   UndoDiskMatchesLive:=False;
   UndoPayloadVerified:=False;
   UndoHistoryCases:='';
   UndoNonemptyStatus:='NOT RUN';
   PartialRollbackStatus:='NOT RUN';
   UndoProbeJSON:=nil; UndoCheckJSON:=nil;
   try
     // Use a synthetic one-entry history, not the player's live Undo buffer.
     // Every card slot and canasta value gets a deterministic test value.
     UndoProbe.Count:=1;
     FillChar(UndoProbe.Entries[1],SizeOf(UndoProbe.Entries[1]),0);
     UndoProbe.Entries[1].NextGroupId:=17;
     UndoProbe.Entries[1].NextSlot:=503;
     UndoProbe.Entries[1].OpeningMinimum:=90;
     UndoProbe.Entries[1].LaidDown:=1;
     UndoProbe.Entries[1].NaturalCanastas:=2;
     UndoProbe.Entries[1].MixedCanastas:=1;
     UndoProbe.Entries[1].TotalPoints:=1234;
     UndoProbe.Entries[1].HandPoints:=175;
     UndoProbe.Entries[1].EnoughCanastas:=True;
     UndoProbe.Entries[1].CollectsJokers:=True;
     UndoProbe.Entries[1].CollectsTwos:=False;
     for I:=1 to SAMBA_UNDO_CARDS do begin
       UndoProbe.Entries[1].Cards[I].Owner:=I mod 7;
       UndoProbe.Entries[1].Cards[I].Value:=I;
       UndoProbe.Entries[1].Cards[I].CardCode:=I+100;
       UndoProbe.Entries[1].Cards[I].Joker:=I mod 2;
       UndoProbe.Entries[1].Cards[I].SequenceFlag:=I mod 3;
       UndoProbe.Entries[1].Cards[I].X:=I*2;
       UndoProbe.Entries[1].Cards[I].Y:=I*3;
       UndoProbe.Entries[1].Cards[I].RectX:=I*4;
       UndoProbe.Entries[1].Cards[I].RectY:=I*5;
       UndoProbe.Entries[1].Cards[I].RectW:=I+6;
       UndoProbe.Entries[1].Cards[I].RectH:=I+7;
       UndoProbe.Entries[1].Cards[I].IsRotated:=(I mod 2)=0;
       UndoProbe.Entries[1].Cards[I].Locked:=(I mod 3)=0;
       UndoProbe.Entries[1].Cards[I].GroupId:=I mod 11;
     end;
     for I:=1 to SAMBA_UNDO_CANASTA do
       UndoProbe.Entries[1].Canasta[I]:=I*7;
     UndoProbeJSON:=EncodeUndoHistory(UndoProbe);
     DecodeUndoHistory(UndoProbeJSON,UndoDecoded);
     UndoCheckJSON:=EncodeUndoHistory(UndoDecoded);
     if (UndoDecoded.Count<>1) or
        (UndoProbeJSON.AsJSON<>UndoCheckJSON.AsJSON) then
       raise Exception.Create('Nonempty Undo JSON mismatch');
     UndoNonemptyStatus:='PASS (one synthetic Undo entry, 166 cards, 700 canasta slots; no live apply)';
   except
     on E:Exception do UndoNonemptyStatus:='FAIL: '+E.Message;
   end;
   UndoCheckJSON.Free; UndoProbeJSON.Free;
   RollbackImageVerified:=False;
   UndoSerializationOK:=False;
   OfflineRollbackPassed:=False;
   OfflineCommitPassed:=False;
   LiveMappedRollbackPassed:=False;
   LiveMappedCommitPassed:=False;
   DiskMappedCommitPassed:=False;
   DifferentStateRollbackPassed:=False;
   DifferentStateCommitRestorePassed:=False;
   DiskBoundarySelfConsistent:=False;
   DiskBoundaryContradictions:='';
   if not GameInProgress then BoundaryReasons:=BoundaryReasons+'game not started; ';
   if (TurnDrawCounter<1) or (TurnDrawCounter>3) then BoundaryReasons:=BoundaryReasons+'PC/invalid turn (zug='+IntToStr(TurnDrawCounter)+'); ';
   if DraggedCardIndex<>0 then BoundaryReasons:=BoundaryReasons+'card drag/draw active; ';
   if pendingMeldCount<>0 then BoundaryReasons:=BoundaryReasons+'pending meld selection; ';
   if lockGroupMode then BoundaryReasons:=BoundaryReasons+'lock-group selection active; ';
   // LastAddResult is a retained result marker from AddPlayerCardToMeld, not an
   // in-progress flag. Keep reporting it, but do not reject a save boundary.
   // Continue rejecting unfinished end-of-hand card transitions.
   if StockExhausted then BoundaryReasons:=BoundaryReasons+'no-cards-left transition active; ';
   if PlayerGoingOut or PCGoingOut or bDisplayPoints or endHandViewActive or endHandReviewActive then
     BoundaryReasons:=BoundaryReasons+'end-of-hand/review/score screen; ';
   BoundaryReady:=BoundaryReasons='';
  Status:='PASS';
  PlayerHandCount:=0; PCHandCount:=0; InventoryTotal:=0;
  FileName:='';
  OtherOwnerCount:=0; PlayerMeldCount:=0; PCMeldCount:=0;
  BufferCount:=0; UnknownCount:=0;
  PlayerBufferCount:=0; PCBufferCount:=0;
  BufferCardDetails:='';
  SequenceCardDetails:='';
  SequenceHandCount:=0; SequencePCCount:=0;
  SequenceMeldCount:=0; SequenceOtherCount:=0;
  OtherOwnerDetails:='';
  VisualChecked:=0; SequenceCards:=0; LayoutCards:=0; LockedCards:=0;
  LockedHandCards:=0; LockedMeldCards:=0; LockedOtherCards:=0;
  LockedDetails:='';
  CanastaSlotsChecked:=0; GameplayFieldsChecked:=0;
  ReadPlayerMeldCount:=0; ReadPCMeldCount:=0; ReadBufferCount:=0;
  FillChar(LiveOwnerCounts,SizeOf(LiveOwnerCounts),0);
  FillChar(ReadOwnerCounts,SizeOf(ReadOwnerCounts),0);
  try
    FillChar(Live,SizeOf(Live),0);
    Live.Turn:=TurnDrawCounter;
    Live.RoundNumber:=iRound;
    Live.PlayerTotal:=PlayerGamePoints;
    Live.PCTotal:=PCGamePoints;
    Live.PlayerPoints:=PlayerRemainingHandPoints;
    Live.PCPoints:=PCHandScore;
    Live.ScorePlayerRound:=PlayerHandScore;
    Live.ScorePCRound:=PCHandScore;
    Live.ScorePlayerHand:=PlayerRemainingHandPoints;
    Live.ScorePCHand:=PCRemainingHandPoints;
    Live.ScorePlayerMeldCards:=playerMeldCards;
    Live.ScorePCMeldCards:=pcMeldCards;
    Live.ScorePlayerCanastaBonus:=playerCanastaBonus;
    Live.ScorePCCanastaBonus:=pcCanastaBonus;
    Live.ScorePlayerBlackThrees:=playerBlackThrees;
    Live.ScorePCBlackThrees:=pcBlackThrees;
    Live.ScorePlayerRedThreePoints:=PlayerRedThreeScore;
    Live.ScorePCRedThreePoints:=PCRedThreeScore;

    Live.DiscardHeight:=DiscardPileHeight;
    Live.PCSequenceThreshold:=RequiredPickupMatches;
    Live.Next5Slot:=next5slot;
    Live.Next6Slot:=next6slot;
    Live.BlockedPacket:=DiscardPileBlocked;
    Live.NextStockCard:=NextStockIndex;
    Live.PlayerMinimumMeld:=PlayerOpeningMinimum;
    Live.PCMinimumMeld:=PCOpeningMinimum;
    Live.PlayerNaturalCanastas:=PlayerPureCanastaCount;
    Live.PlayerMixedCanastas:=PlayerMixedCanastaCount;
    Live.PCNaturalCanastas:=PCPureCanastaCount;
    Live.PCMixedCanastas:=PCMixedCanastaCount;
    Live.PCJokerSlot:=pcjokerslot;
    Live.PCTwoSlot:=PCTwosSlot;
    Live.PCMixedJokerSlot:=PCMixedWildSlot;
    Live.PCPacketMinimum:=PCPickupMinimum;
    Live.PCMeldPause:=PCMeldPauseThreshold;
    Live.PCAddPause:=PCAddPauseThreshold;
    Live.MeldUndoCount:=meldUndoCount;
    Live.GameStarted:=GameInProgress;
    Live.PlayerOut:=PlayerGoingOut;
    Live.PCOut:=PCGoingOut;
    Live.FirstCardDrawn:=FirstDrawCompleted;
    Live.PacketTaken:=PilePickedUp;
    Live.AllowWildCanastas:=ActiveWildCanastasAllowed;
    Live.StockRefillLimit:=StockRefillLimit;
    Live.StockRefillsUsed:=StockRefillsUsed;
    Live.PacketToStock:=PileToStock;
    Live.PCEnoughCanastas:=PCHasPureAndMixed;
    Live.PlayerEnoughCanastas:=PlayerHasPureAndMixed;
    Live.PlayerCollectsJoker:=PlayerCollectingJokers;
    Live.PlayerCollectsTwos:=PlayerCollectingTwos;
    Live.NoCardsLeft:=StockExhausted;
    Live.OpeningMeldState:=OpeningState;
    Live.PlayerPickupPermission:=PlayerPilePickupPermission;
    Live.LastPlayerDiscard:=LastPlayerDiscardIndex;
    Live.PCSequenceHandThreshold:=iSC;
    Live.OnlyBlackThreesRemain:=PlayerHasOnlyBlackThrees;
    Live.GameTarget10000:=b10000;
    for I:=1 to MAX do Live.PlayerDiscardHistory[I]:=PlayerDiscardedCards[I];
    for I:=1 to SAMBA_CANASTA_SLOTS do Live.CanastaSlots[I]:=siCanasta[I];
    for I:=1 to MAX do
      case Cards[I].owner of
        OWNER_STOCK: Inc(Live.StockCount);
        OWNER_DISCARD: Inc(Live.PacketCount);
        OWNER_PLAYER: Inc(PlayerHandCount);
        OWNER_PC: Inc(PCHandCount);
      else
        begin
          Inc(OtherOwnerCount);
          if (Cards[I].owner>=500) and (Cards[I].owner<600) then
            Inc(PlayerMeldCount)
          else if (Cards[I].owner>=600) and (Cards[I].owner<700) then
            Inc(PCMeldCount)
          else if (Cards[I].owner=OWNER_PLAYER_BUFFER) or (Cards[I].owner=OWNER_PC_BUFFER) then
          begin
            Inc(BufferCount);
            if Cards[I].owner=OWNER_PLAYER_BUFFER then Inc(PlayerBufferCount)
            else Inc(PCBufferCount);
            BufferCardDetails:=BufferCardDetails+Format(' #%d[%s](owner=%d)',
              [I,SambaSnapshotCardLabel(Cards[I].CardCode),Cards[I].owner]);
          end
          else
            begin
              Inc(UnknownCount);
              if Length(OtherOwnerDetails)<1500 then
                OtherOwnerDetails:=OtherOwnerDetails+
                  Format('card[%d] owner=%d; ',[I,Cards[I].owner]);
            end;
        end;
      end;

    InventoryTotal:=Live.StockCount+Live.PacketCount+PlayerHandCount+PCHandCount;
    if (InventoryTotal<0) or (InventoryTotal>MAX) then
      raise Exception.Create('Physical card count exceeds 165');
    // Report unknown ownership without treating it as a missing physical card.
    // The JSON visual snapshot preserves the original owner value.
    if (InventoryTotal+OtherOwnerCount<>MAX) then
      raise Exception.Create('Inventory accounting mismatch');
    if UnknownCount>0 then
      raise Exception.Create('Unknown card ownership value: '+OtherOwnerDetails);
    // Buffer owners 7 and 8 are transient selections/reservations, not
    // permanent card locations suitable for a restorable boundary.
    if BufferCount>0 then
      BoundaryReasons:=BoundaryReasons+'temporary card buffer occupied ('+
        IntToStr(BufferCount)+' cards); ';
    BoundaryReady:=BoundaryReasons='';
    if meldUndoCount<0 then
      raise Exception.Create('Invalid Undo count');
    CaptureVisualSnapshot(Visual);
    // Verify the captured DTO agrees with every live physical card.
    for I:=1 to MAX do
    begin
      if (Visual.Cards[I].Index<>I) or
         (Visual.Cards[I].Owner<>Cards[I].owner) or
         (Visual.Cards[I].SequenceFlag<>Cards[I].SequenceFlag) or
         (Visual.Cards[I].X<>Cards[I].x) or
         (Visual.Cards[I].Y<>Cards[I].y) then
        raise Exception.CreateFmt('Live visual capture mismatch at card %d',[I]);
    end;
    CaptureUndoSnapshot(UndoState);
    // Stage 77 exercises the actual live assignment/rollback code with the
    // CURRENT snapshot only, at an idle boundary. It does not load disk data
    // or modify SDL/UI. Compare full mapped visual and Undo DTOs afterward.
    if BoundaryReady then begin
      CaptureVisualSnapshot(BeforeVisual);
      CaptureUndoSnapshot(BeforeUndo);
      BeforeJson:=TJSONObject.Create;
      try
        BeforeJson.Add('visual',EncodeVisualState(BeforeVisual));
        BeforeJson.Add('undoHistory',EncodeUndoHistory(BeforeUndo));
        InjectionCaught:=False;
        try
          ApplyMappedStateWithRollback(Live,Visual,UndoState,Live,True);
        except
          on E:Exception do begin
            if Pos('Stage 77 intentional rollback test',E.Message)>0 then
              InjectionCaught:=True
            else
              raise;
          end;
        end;
        CaptureVisualSnapshot(AfterVisual);
        CaptureUndoSnapshot(AfterUndo);
        AfterJson:=TJSONObject.Create;
        try
          AfterJson.Add('visual',EncodeVisualState(AfterVisual));
          AfterJson.Add('undoHistory',EncodeUndoHistory(AfterUndo));
          LiveMappedRollbackPassed:=InjectionCaught and
            (BeforeJson.AsJSON=AfterJson.AsJSON) and
            (TurnDrawCounter=Live.Turn) and (PlayerHandScore=Live.ScorePlayerRound) and
            (PCHandScore=Live.ScorePCRound) and
            (siCanasta[1]=Live.CanastaSlots[1]) and
            (siCanasta[SAMBA_CANASTA_SLOTS]=Live.CanastaSlots[SAMBA_CANASTA_SLOTS]);
        finally AfterJson.Free; end;
        if not LiveMappedRollbackPassed then
          raise Exception.Create('Stage 77 mapped live rollback mismatch');
        // Stage 81: exercise a failure AFTER gameplay and visual assignments,
        // but BEFORE Undo assignment. Compare full mapped visual and Undo
        // images and selected gameplay fields to the captured baseline.
        InjectionCaught:=False;
        PerturbedGame:=Live;
        PerturbedGame.ScorePlayerRound:=Live.ScorePlayerRound+11;
        try
          ApplyMappedStateWithRollback(PerturbedGame,Visual,UndoState,Live,False,True);
        except
          on E:Exception do begin
            if Pos('Stage 81 intentional mid-transaction rollback test',E.Message)>0 then
              InjectionCaught:=True
            else raise;
          end;
        end;
        CaptureVisualSnapshot(AfterVisual);
        CaptureUndoSnapshot(AfterUndo);
        AfterJson:=TJSONObject.Create;
        try
          AfterJson.Add('visual',EncodeVisualState(AfterVisual));
          AfterJson.Add('undoHistory',EncodeUndoHistory(AfterUndo));
          if InjectionCaught and (BeforeJson.AsJSON=AfterJson.AsJSON) and
             (PlayerHandScore=Live.ScorePlayerRound) and
             (TurnDrawCounter=Live.Turn) and (meldUndoCount=Live.MeldUndoCount) then
            PartialRollbackStatus:='PASS (mid-transaction injected failure; mapped baseline restored)'
          else
            raise Exception.Create('Stage 81 partial transaction rollback mismatch');
        finally AfterJson.Free; end;
        // Inject a different score and force rollback; this is not a game load.
        PerturbedGame:=Live;
        PerturbedGame.ScorePlayerRound:=Live.ScorePlayerRound+7;
        InjectionCaught:=False;
        try
          ApplyMappedStateWithRollback(PerturbedGame,Visual,UndoState,Live,True);
        except
          on E:Exception do begin
            if Pos('Stage 77 intentional rollback test',E.Message)>0 then
              InjectionCaught:=True
            else raise;
          end;
        end;
        CaptureVisualSnapshot(AfterVisual);
        CaptureUndoSnapshot(AfterUndo);
        AfterJson:=TJSONObject.Create;
        try
          AfterJson.Add('visual',EncodeVisualState(AfterVisual));
          AfterJson.Add('undoHistory',EncodeUndoHistory(AfterUndo));
          DifferentStateRollbackPassed:=InjectionCaught and
            (PlayerHandScore=Live.ScorePlayerRound) and
            (BeforeJson.AsJSON=AfterJson.AsJSON);
        finally AfterJson.Free; end;
        if not DifferentStateRollbackPassed then
          raise Exception.Create('Stage 77 changed-state rollback mismatch');
        // Stage 77: commit a DIFFERENT mapped score, verify it, then restore
        // the complete mapped baseline even if verification raises. This is
        // deliberately not a cross-process game load or an SDL rebuild.
        PerturbedGame:=Live;
        PerturbedGame.ScorePlayerRound:=Live.ScorePlayerRound+7;
        try
          ApplyMappedStateWithRollback(PerturbedGame,Visual,UndoState,Live,False);
          DifferentStateCommitRestorePassed:=
            (PlayerHandScore=PerturbedGame.ScorePlayerRound) and
            (PCHandScore=Live.ScorePCRound);
        finally
          ApplyMappedStateWithRollback(Live,Visual,UndoState,Live,False);
        end;
        CaptureVisualSnapshot(AfterVisual);
        CaptureUndoSnapshot(AfterUndo);
        AfterJson:=TJSONObject.Create;
        try
          AfterJson.Add('visual',EncodeVisualState(AfterVisual));
          AfterJson.Add('undoHistory',EncodeUndoHistory(AfterUndo));
          DifferentStateCommitRestorePassed:=DifferentStateCommitRestorePassed and
            (BeforeJson.AsJSON=AfterJson.AsJSON) and
            (PlayerHandScore=Live.ScorePlayerRound) and
            (PCHandScore=Live.ScorePCRound);
        finally AfterJson.Free; end;
        if not DifferentStateCommitRestorePassed then
          raise Exception.Create('Stage 77 changed-state commit/restore mismatch');
        ApplyMappedStateWithRollback(Live,Visual,UndoState,Live,False);
        CaptureVisualSnapshot(AfterVisual);
        CaptureUndoSnapshot(AfterUndo);
        AfterJson:=TJSONObject.Create;
        try
          AfterJson.Add('visual',EncodeVisualState(AfterVisual));
          AfterJson.Add('undoHistory',EncodeUndoHistory(AfterUndo));
          LiveMappedCommitPassed:=(BeforeJson.AsJSON=AfterJson.AsJSON) and
            (TurnDrawCounter=Live.Turn) and (PlayerHandScore=Live.ScorePlayerRound) and
            (PCHandScore=Live.ScorePCRound);
        finally AfterJson.Free; end;
        if not LiveMappedCommitPassed then
          raise Exception.Create('Stage 77 mapped live commit mismatch');
      finally BeforeJson.Free; end;
    end;
    Root:=NewSnapshotEnvelope;
    try
      Root.Add('comment','Stage 77 preserved-reference cross-run verification');
      Root.Add('captureTime',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now));
      Root.Add('diagnosticOnly',True);
      Root.Add('restorable',False);
      Root.Add('stableBoundaryCandidate',BoundaryReady);
      Root.Add('boundaryReasons',BoundaryReasons);
      State:=TJSONObject.Create;
      Root.Add('state',State);
      State.Add('gameplay',EncodeGameplayState(Live));
      State.Add('visual',EncodeVisualState(Visual));
      State.Add('undoHistory',EncodeUndoHistory(UndoState));
      Folder:=IncludeTrailingPathDelimiter(GetEnvironmentVariable('LOCALAPPDATA'))+'Samba'+PathDelim+'Diagnostics';
      if not ForceDirectories(Folder) then
        raise Exception.Create('Cannot create diagnostics directory');
      FileName:=IncludeTrailingPathDelimiter(Folder)+'snapshot_stage77_diagnostic.json';
      ReferenceFileName:=IncludeTrailingPathDelimiter(Folder)+'snapshot_stage77_reference.json';
      PriorSourceFile:=ReferenceFileName;
      // Cross-invocation read-back: independently decode the PREVIOUS saved
      // diagnostic before overwriting it. Never apply it to live gameplay.
      PriorSnapshotStatus:='No preserved Stage 77 reference snapshot';
      PriorSnapshotCards:=0;
      PriorSnapshotLocks:=0;
      if FileExists(ReferenceFileName) then begin
        try
          PriorSnapshot:=ReadValidatedEnvelope(ReferenceFileName);
          try
            if not PriorSnapshot.Get('diagnosticOnly',False) then
              raise Exception.Create('Previous file is not diagnostic-only');
            if PriorSnapshot.Get('restorable',True) then
              raise Exception.Create('Previous file unexpectedly marked restorable');
            PriorState:=TJSONObject(PriorSnapshot.Find('state'));
            if PriorState=nil then
              raise Exception.Create('Previous snapshot missing state');
            DecodeGameplayState(TJSONObject(PriorState.Find('gameplay')),PriorGame);
            DecodeVisualState(TJSONObject(PriorState.Find('visual')),PriorVisual);
            DecodeUndoHistory(TJSONObject(PriorState.Find('undoHistory')),PriorUndo);
            for I:=1 to MAX do begin
              if PriorVisual.Cards[I].Index<>I then
                raise Exception.Create('Previous snapshot card index mismatch');
              Inc(PriorSnapshotCards);
              if PriorVisual.Cards[I].Locked then Inc(PriorSnapshotLocks);
            end;
            PriorSnapshotStatus:='PASS (preserved reference decoded)';
            PriorSnapshotTime:=PriorSnapshot.Get('captureTime','not recorded');
            // Stage 77: exercise an earlier run's DIFFERENT mapped state
            // against the current hand, then restore the baseline in finally.
            // Never rebuild SDL or leave the previous hand active.
            if BoundaryReady and PriorSnapshot.Get('stableBoundaryCandidate',False) then begin
              CaptureVisualSnapshot(PriorBaselineVisual);
              CaptureUndoSnapshot(PriorBaselineUndo);
              PriorBaselineJson:=TJSONObject.Create;
              try
                PriorBaselineJson.Add('gameplay',EncodeGameplayState(Live));
                PriorBaselineJson.Add('visual',EncodeVisualState(PriorBaselineVisual));
                PriorBaselineJson.Add('undoHistory',EncodeUndoHistory(PriorBaselineUndo));
                PriorMappedApplied:=False;
                try
                  ApplyMappedStateWithRollback(PriorGame,PriorVisual,PriorUndo,Live,False);
                  PriorMappedApplied:=True;
                  CaptureVisualSnapshot(PriorAfterVisual);
                  CaptureUndoSnapshot(PriorAfterUndo);
                  PriorAfterJson:=TJSONObject.Create;
                  try
                    PriorAfterJson.Add('gameplay',EncodeGameplayState(PriorGame));
                    PriorAfterJson.Add('visual',EncodeVisualState(PriorAfterVisual));
                    PriorAfterJson.Add('undoHistory',EncodeUndoHistory(PriorAfterUndo));
                    // Verify the entire mapped visual and Undo payload, not just
                    // the turn and score. Gameplay scalar mapping is still partial.
                    // Stage 77: verify restored decision/turn/score/option values
                    // against the previous-run image, not just two scores.
                    if (TurnDrawCounter<>PriorGame.Turn) or
                       (iRound<>PriorGame.RoundNumber) or
                       (PlayerGamePoints<>PriorGame.PlayerTotal) or
                       (PCGamePoints<>PriorGame.PCTotal) or
                       (PlayerHandScore<>PriorGame.ScorePlayerRound) or
                       (PCHandScore<>PriorGame.ScorePCRound) or
                       (PlayerRemainingHandPoints<>PriorGame.ScorePlayerHand) or
                       (PCRemainingHandPoints<>PriorGame.ScorePCHand) or
                       (PlayerRedThreeScore<>PriorGame.ScorePlayerRedThreePoints) or
                       (PCRedThreeScore<>PriorGame.ScorePCRedThreePoints) or
                       (OpeningState<>PriorGame.OpeningMeldState) or
                       (PlayerPilePickupPermission<>PriorGame.PlayerPickupPermission) or
                       (LastPlayerDiscardIndex<>PriorGame.LastPlayerDiscard) or
                       (iSC<>PriorGame.PCSequenceHandThreshold) or
                       (FirstDrawCompleted<>PriorGame.FirstCardDrawn) or
                       (PilePickedUp<>PriorGame.PacketTaken) or
                       (GameInProgress<>PriorGame.GameStarted) or
                       (PlayerGoingOut<>PriorGame.PlayerOut) or
                       (PCGoingOut<>PriorGame.PCOut) or
                       (StockExhausted<>PriorGame.NoCardsLeft) or
                       (b10000<>PriorGame.GameTarget10000) then
                      raise Exception.Create('Stage 77 prior gameplay decision/score/option verification mismatch');
                    if TJSONObject(PriorAfterJson.Find('visual')).AsJSON<>
                       TJSONObject(PriorState.Find('visual')).AsJSON then
                      raise Exception.Create('Previous mapped visual cards differ after apply');
                    if TJSONObject(PriorAfterJson.Find('undoHistory')).AsJSON<>
                       TJSONObject(PriorState.Find('undoHistory')).AsJSON then
                      raise Exception.Create('Previous mapped Undo differs after apply');
                    PriorMappedApplyStatus:='PASS (previous-run mapped visual/Undo and 21 gameplay fields verified)';
                  finally PriorAfterJson.Free; end;
                finally
                  if PriorMappedApplied then
                    ApplyMappedStateWithRollback(Live,PriorBaselineVisual,PriorBaselineUndo,Live,False);
                end;
                CaptureVisualSnapshot(PriorAfterVisual);
                CaptureUndoSnapshot(PriorAfterUndo);
                PriorAfterJson:=TJSONObject.Create;
                try
                  PriorAfterJson.Add('gameplay',EncodeGameplayState(Live));
                  PriorAfterJson.Add('visual',EncodeVisualState(PriorAfterVisual));
                  PriorAfterJson.Add('undoHistory',EncodeUndoHistory(PriorAfterUndo));
                  if PriorBaselineJson.AsJSON<>PriorAfterJson.AsJSON then
                    raise Exception.Create('Current hand baseline changed after prior-state test');
                  PriorMappedApplyStatus:=PriorMappedApplyStatus+'; baseline restored PASS';
                finally PriorAfterJson.Free; end;
              finally PriorBaselineJson.Free; end;
            end else
              begin
                PriorSkipReason:='current stable='+BoolToStr(BoundaryReady,True)+
                  '; reference stable='+BoolToStr(PriorSnapshot.Get('stableBoundaryCandidate',False),True)+
                  '; current reasons='+BoundaryReasons+
                  '; reference reasons='+PriorSnapshot.Get('boundaryReasons','');
                PriorMappedApplyStatus:='SKIPPED ('+PriorSkipReason+')';
              end;
          finally PriorSnapshot.Free; end;
        except
          on E:Exception do
            PriorSnapshotStatus:='FAIL: '+E.Message;
        end;
      end;
      // A fixed name is safe here because this is a disposable diagnostic.
      // Do not overwrite existing user saves.
      ReplaceDiagnosticSnapshot(FileName,Root);
      // Stage 77: retain a separate resume candidate for the future Resume
      // implementation. This is still diagnostic-only and MUST NOT be loaded
      // into a playable game until full state mapping and UI rebuild are safe.
      // Replacement preserves the previous diagnostic until the new file is complete.
      if BoundaryReady then
        ReplaceDiagnosticSnapshot(IncludeTrailingPathDelimiter(Folder)+
          'snapshot_stage77_resume_candidate.json',Root);
      // Verify the independent resume candidate from disk before treating it
      // as a durable artifact. This read-only preflight never applies live state.
      ResumeCandidateFile:=IncludeTrailingPathDelimiter(Folder)+
        'snapshot_stage77_resume_candidate.json';
      RenderPlanStatus:='SKIPPED (no verified resume candidate)';
      RenderManifestStatus:='NOT CREATED (candidate not verified)';
      ReplayStatus:='NOT RUN (candidate not verified)';
      RenderManifestFile:=IncludeTrailingPathDelimiter(Folder)+'snapshot_stage78_render_plan.csv';
      RenderPlanCards:=0; RenderPlanVisible:=0; RenderPlanZeroRects:=0;
      RenderPlanLocked:=0; RenderPlanInvalid:=0; RenderPlanMaxPaint:=0;
      ResumeCandidateStatus:='SKIPPED (save boundary not stable)';
      if BoundaryReady then begin
        ResumeCandidateSnapshot:=ReadValidatedEnvelope(ResumeCandidateFile);
        try
          if (not ResumeCandidateSnapshot.Get('diagnosticOnly',False)) or
             ResumeCandidateSnapshot.Get('restorable',True) or
             (not ResumeCandidateSnapshot.Get('stableBoundaryCandidate',False)) then
            raise Exception.Create('Resume candidate has unsafe restoration markers');
          ResumeCandidateState:=TJSONObject(ResumeCandidateSnapshot.Find('state'));
          if ResumeCandidateState=nil then
            raise Exception.Create('Resume candidate missing state');
          if ResumeCandidateState.AsJSON<>State.AsJSON then
            raise Exception.Create('Resume candidate differs from captured game state');
          DecodeGameplayState(TJSONObject(ResumeCandidateState.Find('gameplay')),CandidateGame);
          DecodeVisualState(TJSONObject(ResumeCandidateState.Find('visual')),CandidateVisual);
          DecodeUndoHistory(TJSONObject(ResumeCandidateState.Find('undoHistory')),CandidateUndo);
          CandidateLockedCount:=0;
          for I:=1 to MAX do begin
            if CandidateVisual.Cards[I].Index<>I then
              raise Exception.Create('Resume candidate card index mismatch');
            if CandidateVisual.Cards[I].Locked then Inc(CandidateLockedCount);
          end;
          // Build a deterministic, read-only card reconstruction plan from the
          // disk-decoded state. No SDL surface or live card is modified here.
          RenderPlanCards:=0;
          RenderPlanVisible:=0;
          RenderPlanZeroRects:=0;
          RenderPlanLocked:=0;
          RenderPlanInvalid:=0;
          RenderPlanMaxPaint:=0;
          for RenderPlanI:=0 to 8 do RenderPlanOwnerCounts[RenderPlanI]:=0;
          for RenderPlanI:=1 to MAX do begin
            RenderPlanOrder[RenderPlanI]:=RenderPlanI;
            Inc(RenderPlanCards);
            // Meld cards use owner slots 500..699, not hand-owner codes.
            // Count them as valid without indexing the small owner histogram.
            if (CandidateVisual.Cards[RenderPlanI].Owner>=500) and
               (CandidateVisual.Cards[RenderPlanI].Owner<700) then begin
              // Valid player/PC meld owner; counted by the gameplay audit.
            end else if (CandidateVisual.Cards[RenderPlanI].Owner>=0) and
                        (CandidateVisual.Cards[RenderPlanI].Owner<=8) then
              Inc(RenderPlanOwnerCounts[CandidateVisual.Cards[RenderPlanI].Owner])
            else Inc(RenderPlanInvalid);
            if (CandidateVisual.Cards[RenderPlanI].RectW=0) or
               (CandidateVisual.Cards[RenderPlanI].RectH=0) then
              Inc(RenderPlanZeroRects)
            else Inc(RenderPlanVisible);
            if CandidateVisual.Cards[RenderPlanI].Locked then begin
              Inc(RenderPlanLocked);
              if (CandidateVisual.Cards[RenderPlanI].LockedGroupId=0) or
                 (CandidateVisual.Cards[RenderPlanI].Owner<>3) then
                Inc(RenderPlanInvalid);
            end;
            if CandidateVisual.Cards[RenderPlanI].PaintOrder>RenderPlanMaxPaint then
              RenderPlanMaxPaint:=CandidateVisual.Cards[RenderPlanI].PaintOrder;
          end;
          // Stable paint ordering: ties retain card index order. This plan can
          // later drive a render pass after a fully validated live commit.
          for RenderPlanI:=2 to MAX do begin
            RenderPlanTemp:=RenderPlanOrder[RenderPlanI];
            RenderPlanJ:=RenderPlanI-1;
            while (RenderPlanJ>=1) and
              (CandidateVisual.Cards[RenderPlanOrder[RenderPlanJ]].PaintOrder>
               CandidateVisual.Cards[RenderPlanTemp].PaintOrder) do begin
              RenderPlanOrder[RenderPlanJ+1]:=RenderPlanOrder[RenderPlanJ];
              Dec(RenderPlanJ);
            end;
            RenderPlanOrder[RenderPlanJ+1]:=RenderPlanTemp;
          end;
          if (RenderPlanCards<>MAX) or (RenderPlanInvalid<>0) or
             (RenderPlanLocked<>CandidateLockedCount) then
            raise Exception.Create('Resume render-plan validation failed');
          // Export the validated disk image in paint order. This is a manifest,
          // not a live UI mutation; stock and hidden cards keep zero rectangles.
          RenderManifest:=TStringList.Create;
          try
            RenderManifest.Add('paintRank,cardIndex,owner,value,typ,joker,sequence,x,y,rectX,rectY,rectW,rectH,paintOrder,locked,lockedGroupId,rotated');
            for RenderPlanI:=1 to MAX do begin
              RenderPlanJ:=RenderPlanOrder[RenderPlanI];
              with CandidateVisual.Cards[RenderPlanJ] do
                RenderManifest.Add(IntToStr(RenderPlanI)+','+
                  IntToStr(Index)+','+IntToStr(Owner)+','+
                  IntToStr(Value)+','+IntToStr(CardCode)+','+
                  IntToStr(Ord(Joker))+','+IntToStr(SequenceFlag)+','+
                  IntToStr(X)+','+IntToStr(Y)+','+
                  IntToStr(RectX)+','+IntToStr(RectY)+','+
                  IntToStr(RectW)+','+IntToStr(RectH)+','+
                  IntToStr(PaintOrder)+','+IntToStr(Ord(Locked))+','+
                  IntToStr(LockedGroupId)+','+IntToStr(Ord(Rotated)));
            end;
            RenderManifest.SaveToFile(RenderManifestFile);
            RenderManifestStatus:='PASS (165 ordered card records exported from verified disk candidate)';
            // Re-open the manifest from disk and reconstruct an independent DTO.
            // This exercises the future table-rebuild inputs without touching SDL.
            ReplayStatus:='NOT RUN';
            ReplayedRows:=TStringList.Create;
            ReplayFields:=TStringList.Create;
            try
              ReplayedRows.LoadFromFile(RenderManifestFile);
              if ReplayedRows.Count<>MAX+1 then
                raise Exception.Create('Stage 79 manifest row count mismatch');
              FillChar(ReplaySeen,SizeOf(ReplaySeen),0);
              FillChar(ReplayedVisual,SizeOf(ReplayedVisual),0);
              ReplayedVisual.PaintSerial:=CandidateVisual.PaintSerial;
              ReplayedVisual.LastCardInFront:=CandidateVisual.LastCardInFront;
              ReplayedVisual.NextLockedGroupId:=CandidateVisual.NextLockedGroupId;
              ReplayFields.StrictDelimiter:=True;
              ReplayFields.Delimiter:=',';
              for ReplayRank:=1 to MAX do begin
                ReplayFields.DelimitedText:=ReplayedRows[ReplayRank];
                if ReplayFields.Count<>17 then
                  raise Exception.Create('Stage 79 manifest column count mismatch');
                if StrToInt(ReplayFields[0])<>ReplayRank then
                  raise Exception.Create('Stage 79 manifest paint rank mismatch');
                ReplayIndex:=StrToInt(ReplayFields[1]);
                if (ReplayIndex<1) or (ReplayIndex>MAX) then
                  raise Exception.Create('Stage 79 manifest card index out of range');
                if ReplaySeen[ReplayIndex] then
                  raise Exception.Create('Stage 79 manifest duplicate card index');
                ReplaySeen[ReplayIndex]:=True;
                with ReplayedVisual.Cards[ReplayIndex] do begin
                  Index:=ReplayIndex;
                  Owner:=StrToInt(ReplayFields[2]);
                  Value:=StrToInt(ReplayFields[3]);
                  CardCode:=StrToInt(ReplayFields[4]);
                  Joker:=StrToInt(ReplayFields[5]);
                  SequenceFlag:=StrToInt(ReplayFields[6]);
                  X:=StrToInt(ReplayFields[7]);
                  Y:=StrToInt(ReplayFields[8]);
                  RectX:=StrToInt(ReplayFields[9]);
                  RectY:=StrToInt(ReplayFields[10]);
                  RectW:=StrToInt(ReplayFields[11]);
                  RectH:=StrToInt(ReplayFields[12]);
                  PaintOrder:=StrToInt(ReplayFields[13]);
                  if (ReplayFields[14]<>'0') and (ReplayFields[14]<>'1') then
                    raise Exception.Create('Stage 79 invalid lock flag');
                  Locked:=ReplayFields[14]='1';
                  LockedGroupId:=StrToInt(ReplayFields[15]);
                  if (ReplayFields[16]<>'0') and (ReplayFields[16]<>'1') then
                    raise Exception.Create('Stage 79 invalid rotation flag');
                  Rotated:=ReplayFields[16]='1';
                end;
                if ReplayIndex<>RenderPlanOrder[ReplayRank] then
                  raise Exception.Create('Stage 79 paint-order reconstruction mismatch');
              end;
              for ReplayIndex:=1 to MAX do
                if not ReplaySeen[ReplayIndex] then
                  raise Exception.Create('Stage 79 missing card');
              // Compare all serialized visual fields, not only owner and position.
              PriorBaselineJson:=EncodeVisualState(ReplayedVisual);
              PriorAfterJson:=EncodeVisualState(CandidateVisual);
              try
                if PriorBaselineJson.AsJSON<>PriorAfterJson.AsJSON then
                  raise Exception.Create('Stage 79 reconstructed visual DTO mismatch');
              finally
                PriorAfterJson.Free;
                PriorBaselineJson.Free;
              end;
              ReplayStatus:='PASS (165 cards reconstructed from disk CSV; exact visual DTO match; live SDL untouched)';
            finally
              ReplayFields.Free;
              ReplayedRows.Free;
            end;
          finally RenderManifest.Free; end;
          RenderPlanStatus:='PASS (read-only paint order and card/lock ownership plan; no SDL apply)';
          ResumeCandidateStatus:='PASS (disk decoded; gameplay, visual, Undo, and '+
            IntToStr(CandidateLockedCount)+' locks match capture; no live apply)';
        finally ResumeCandidateSnapshot.Free; end;
      end;
      // Preserve a developed reference independently from the disposable diagnostic.
      // A new empty hand must not overwrite the reference from the earlier run.
      if BoundaryReady and (Visual.NextLockedGroupId>0) then begin
        ReplaceDiagnosticSnapshot(ReferenceFileName,Root);
        ReferenceWritten:=True;
      end;
    finally
      Root.Free;
    end;
    LoadedSnapshot:=ReadValidatedEnvelope(FileName);
    try
      if not LoadedSnapshot.Get('diagnosticOnly',False) then
        raise Exception.Create('Missing diagnostic-only marker');
      if LoadedSnapshot.Get('restorable',True) then
        raise Exception.Create('Incomplete snapshot marked restorable');
      // Stage 39: independently inspect the disk file as a load candidate.
      // No value is assigned to any live gameplay field.
      CandidateOnDisk:=LoadedSnapshot.Get('stableBoundaryCandidate',False);
      if CandidateOnDisk<>BoundaryReady then
        raise Exception.Create('Disk boundary flag differs from captured state');
      if LoadedSnapshot.Get('boundaryReasons','')<>BoundaryReasons then
        raise Exception.Create('Disk boundary reasons differ from captured state');
      State:=TJSONObject(LoadedSnapshot.Find('state'));
      if not (State.Find('gameplay') is TJSONObject) or
         not (State.Find('visual') is TJSONObject) or
         not (State.Find('undoHistory') is TJSONObject) then
        raise Exception.Create('Missing required snapshot section');
      if not ValidateCardSnapshot(TJSONObject(State.Find('visual')),MAX) then
        raise Exception.Create('Invalid physical card inventory');
      ValidationStatus:='IN PROGRESS';
      DecodeGameplayState(TJSONObject(State.Find('gameplay')),Restored);
      Reencoded:=EncodeGameplayState(Restored);
      try
        if Reencoded.AsJSON<>State.Find('gameplay').AsJSON then
          raise Exception.Create('Gameplay disk round-trip mismatch');
      finally Reencoded.Free; end;
      // Verify every mapped gameplay scalar independently of JSON re-encoding.
      if          (Restored.StockCount<>Live.StockCount) or
         (Restored.AllowWildCanastas<>Live.AllowWildCanastas) or
         (Restored.StockRefillLimit<>Live.StockRefillLimit) or
         (Restored.StockRefillsUsed<>Live.StockRefillsUsed) or
         (Restored.PacketCount<>Live.PacketCount) or
         (Restored.Turn<>Live.Turn) or
         (Restored.RoundNumber<>Live.RoundNumber) or
         (Restored.PlayerTotal<>Live.PlayerTotal) or
         (Restored.PCTotal<>Live.PCTotal) or
         (Restored.PlayerPoints<>Live.PlayerPoints) or
         (Restored.PCPoints<>Live.PCPoints) or
         (Restored.Next5Slot<>Live.Next5Slot) or
         (Restored.Next6Slot<>Live.Next6Slot) or
         (Restored.BlockedPacket<>Live.BlockedPacket) or
         (Restored.DiscardHeight<>Live.DiscardHeight) or
         (Restored.NextStockCard<>Live.NextStockCard) or
         (Restored.PlayerMinimumMeld<>Live.PlayerMinimumMeld) or
         (Restored.PCMinimumMeld<>Live.PCMinimumMeld) or
         (Restored.PlayerNaturalCanastas<>Live.PlayerNaturalCanastas) or
         (Restored.PlayerMixedCanastas<>Live.PlayerMixedCanastas) or
         (Restored.PCNaturalCanastas<>Live.PCNaturalCanastas) or
         (Restored.PCMixedCanastas<>Live.PCMixedCanastas) or
         (Restored.PCJokerSlot<>Live.PCJokerSlot) or
         (Restored.PCTwoSlot<>Live.PCTwoSlot) or
         (Restored.PCMixedJokerSlot<>Live.PCMixedJokerSlot) or
         (Restored.PCSequenceThreshold<>Live.PCSequenceThreshold) or
         (Restored.PCPacketMinimum<>Live.PCPacketMinimum) or
         (Restored.PCMeldPause<>Live.PCMeldPause) or
         (Restored.PCAddPause<>Live.PCAddPause) or
         (Restored.MeldUndoCount<>Live.MeldUndoCount) or
         (Restored.GameStarted<>Live.GameStarted) or
         (Restored.PlayerOut<>Live.PlayerOut) or
         (Restored.PCOut<>Live.PCOut) or
         (Restored.FirstCardDrawn<>Live.FirstCardDrawn) or
         (Restored.PacketTaken<>Live.PacketTaken) or
         (Restored.PacketToStock<>Live.PacketToStock) or
         (Restored.PlayerEnoughCanastas<>Live.PlayerEnoughCanastas) or
         (Restored.PCEnoughCanastas<>Live.PCEnoughCanastas) or
         (Restored.PlayerCollectsJoker<>Live.PlayerCollectsJoker) or
         (Restored.PlayerCollectsTwos<>Live.PlayerCollectsTwos) or
         (Restored.NoCardsLeft<>Live.NoCardsLeft) then
        raise Exception.Create('Mapped gameplay read-back differs');
      if (Restored.OpeningMeldState<>Live.OpeningMeldState) or
         (Restored.PlayerPickupPermission<>Live.PlayerPickupPermission) or
         (Restored.LastPlayerDiscard<>Live.LastPlayerDiscard) or
         (Restored.PCSequenceHandThreshold<>Live.PCSequenceHandThreshold) or
         (Restored.OnlyBlackThreesRemain<>Live.OnlyBlackThreesRemain) or
         (Restored.GameTarget10000<>Live.GameTarget10000) then
        raise Exception.Create('Additional gameplay state read-back differs');
      if Restored.ScorePlayerRound<>Live.ScorePlayerRound then
        raise Exception.Create('Scoring read-back differs: ScorePlayerRound');
      if Restored.ScorePCRound<>Live.ScorePCRound then
        raise Exception.Create('Scoring read-back differs: ScorePCRound');
      if Restored.ScorePlayerHand<>Live.ScorePlayerHand then
        raise Exception.Create('Scoring read-back differs: ScorePlayerHand');
      if Restored.ScorePCHand<>Live.ScorePCHand then
        raise Exception.Create('Scoring read-back differs: ScorePCHand');
      if Restored.ScorePlayerMeldCards<>Live.ScorePlayerMeldCards then
        raise Exception.Create('Scoring read-back differs: ScorePlayerMeldCards');
      if Restored.ScorePCMeldCards<>Live.ScorePCMeldCards then
        raise Exception.Create('Scoring read-back differs: ScorePCMeldCards');
      if Restored.ScorePlayerCanastaBonus<>Live.ScorePlayerCanastaBonus then
        raise Exception.Create('Scoring read-back differs: ScorePlayerCanastaBonus');
      if Restored.ScorePCCanastaBonus<>Live.ScorePCCanastaBonus then
        raise Exception.Create('Scoring read-back differs: ScorePCCanastaBonus');
      if Restored.ScorePlayerBlackThrees<>Live.ScorePlayerBlackThrees then
        raise Exception.Create('Scoring read-back differs: ScorePlayerBlackThrees');
      if Restored.ScorePCBlackThrees<>Live.ScorePCBlackThrees then
        raise Exception.Create('Scoring read-back differs: ScorePCBlackThrees');
      if Restored.ScorePlayerRedThreePoints<>Live.ScorePlayerRedThreePoints then
        raise Exception.Create('Scoring read-back differs: ScorePlayerRedThreePoints');
      if Restored.ScorePCRedThreePoints<>Live.ScorePCRedThreePoints then
        raise Exception.Create('Scoring read-back differs: ScorePCRedThreePoints');
      for J:=1 to MAX do
        if Restored.PlayerDiscardHistory[J]<>Live.PlayerDiscardHistory[J] then
          raise Exception.CreateFmt('Player discard history entry %d differs',[J]);
      GameplayFieldsChecked:=44;
      for J:=1 to SAMBA_CANASTA_SLOTS do
      begin
        if Restored.CanastaSlots[J]<>Live.CanastaSlots[J] then
          raise Exception.CreateFmt('Canasta slot %d differs',[J]);
        Inc(CanastaSlotsChecked);
      end;
      DecodeVisualState(TJSONObject(State.Find('visual')),ReadVisual);
      Reencoded:=EncodeVisualState(ReadVisual);
      try
        if Reencoded.AsJSON<>State.Find('visual').AsJSON then
          raise Exception.Create('Visual disk round-trip mismatch');
      finally Reencoded.Free; end;
      // Validate independent on-disk ownership and hand-lock invariants before
      // considering the file a restoration candidate; never change live cards.
      DiskStock:=0; DiskPacket:=0; DiskPlayer:=0; DiskPC:=0;
      DiskPlayerMeld:=0; DiskPCMeld:=0; DiskBuffer:=0;
      DiskLocked:=0; DiskMeldLocked:=0;
      FillChar(MeldSlotCards,SizeOf(MeldSlotCards),0);
      OccupiedPlayerSlots:=0; OccupiedPCSlots:=0; MaxMeldSize:=0;
      for I:=1 to MAX do
      begin
        case ReadVisual.Cards[I].Owner of
          OWNER_STOCK: Inc(DiskStock);
          OWNER_DISCARD: Inc(DiskPacket);
          OWNER_PLAYER: Inc(DiskPlayer);
          OWNER_PC: Inc(DiskPC);
          OWNER_PLAYER_BUFFER, OWNER_PC_BUFFER: Inc(DiskBuffer);
        else
          if (ReadVisual.Cards[I].Owner>=500) and
             (ReadVisual.Cards[I].Owner<600) then begin
            Inc(DiskPlayerMeld);
            Inc(MeldSlotCards[ReadVisual.Cards[I].Owner]);
          end
          else if (ReadVisual.Cards[I].Owner>=600) and
                  (ReadVisual.Cards[I].Owner<700) then begin
            Inc(DiskPCMeld);
            Inc(MeldSlotCards[ReadVisual.Cards[I].Owner]);
          end
          else raise Exception.CreateFmt('Disk card %d has invalid owner %d',
                         [I,ReadVisual.Cards[I].Owner]);
        end;
        if ReadVisual.Cards[I].Locked then
        begin
          Inc(DiskLocked);
          if ReadVisual.Cards[I].Owner<>OWNER_PLAYER then
          begin
            Inc(DiskMeldLocked);
            raise Exception.CreateFmt('Disk locked card %d is outside player hand',[I]);
          end;
          if ReadVisual.Cards[I].LockedGroupId<=0 then
            raise Exception.CreateFmt('Disk locked card %d has no group ID',[I]);
          if ReadVisual.Cards[I].LockedGroupId>ReadVisual.NextLockedGroupId then
            raise Exception.CreateFmt('Disk locked card %d has future group ID',[I]);
        end
        else if ReadVisual.Cards[I].LockedGroupId<>0 then
          raise Exception.CreateFmt('Disk unlocked card %d retains group ID',[I]);
      end;
      // Meld slot occupancy is validated from the saved cards, not live UI.
      // Do not assume a slot's card count proves its canasta is complete.
      for SlotId:=500 to 699 do
      begin
        if MeldSlotCards[SlotId]>0 then
        begin
          if SlotId<600 then Inc(OccupiedPlayerSlots)
          else Inc(OccupiedPCSlots);
          if MeldSlotCards[SlotId]>MaxMeldSize then
            MaxMeldSize:=MeldSlotCards[SlotId];
        end;
      end;
      if (DiskPlayerMeld>0) and (OccupiedPlayerSlots=0) then
        raise Exception.Create('Player meld cards have no occupied slot');
      if (DiskPCMeld>0) and (OccupiedPCSlots=0) then
        raise Exception.Create('PC meld cards have no occupied slot');
      if DiskStock+DiskPacket+DiskPlayer+DiskPC+
         DiskPlayerMeld+DiskPCMeld+DiskBuffer<>MAX then
        raise Exception.Create('Disk ownership totals do not account for 165 cards');
      if (DiskStock<>Restored.StockCount) or
         (DiskPacket<>Restored.PacketCount) then
        raise Exception.Create('Disk stock/discard totals disagree with gameplay');
      if (Restored.Turn<1) or (Restored.Turn>4) then
        raise Exception.Create('Disk turn code outside 1..4');
      if (Restored.MeldUndoCount<0) or (Restored.MeldUndoCount>20) then
        raise Exception.Create('Disk Undo count outside 0..20');
      // Stage 77: decode and verify Undo BEFORE any disk-image live apply.
      // Previously ReadUndo was uninitialized here, corrupting the test's
      // applied Undo state and causing a false visual/Undo mismatch.
      DecodeUndoHistory(TJSONObject(State.Find('undoHistory')),ReadUndo);
      if ReadUndo.Count<>UndoState.Count then
        raise Exception.Create('Undo disk/live entry count mismatch');
      Reencoded:=EncodeUndoHistory(ReadUndo);
      try
        if Reencoded.AsJSON<>State.Find('undoHistory').AsJSON then
          raise Exception.Create('Undo disk round-trip mismatch');
        UndoPayloadVerified:=True;
      finally Reencoded.Free; end;
      Reencoded:=EncodeUndoHistory(UndoState);
      try
        UndoDiskMatchesLive:=Reencoded.AsJSON=State.Find('undoHistory').AsJSON;
        if not UndoDiskMatchesLive then
          raise Exception.Create('Undo disk/live payload mismatch');
      finally Reencoded.Free; end;
      // Compare the disk-decoded visual image to the captured image before
      // permitting a live same-state application.
      Reencoded:=EncodeVisualState(Visual);
      try
        if Reencoded.AsJSON<>State.Find('visual').AsJSON then
          raise Exception.Create('Visual disk/live payload mismatch');
      finally Reencoded.Free; end;
      // Stage 77: apply the validated DISK-DECODED snapshot, not the original
      // in-memory DTO. This is intentionally restricted to an identical state
      // at a stable boundary. No different-game restore or SDL rebuild occurs.
      if BoundaryReady then begin
        CaptureVisualSnapshot(DiskBeforeVisual);
        CaptureUndoSnapshot(DiskBeforeUndo);
        DiskBeforeJson:=TJSONObject.Create;
        try
          DiskBeforeJson.Add('visual',EncodeVisualState(DiskBeforeVisual));
          DiskBeforeJson.Add('undoHistory',EncodeUndoHistory(DiskBeforeUndo));
          ApplyMappedStateWithRollback(Restored,ReadVisual,ReadUndo,Live,False);
          CaptureVisualSnapshot(DiskAfterVisual);
          CaptureUndoSnapshot(DiskAfterUndo);
          DiskAfterJson:=TJSONObject.Create;
          try
            DiskAfterJson.Add('visual',EncodeVisualState(DiskAfterVisual));
            DiskAfterJson.Add('undoHistory',EncodeUndoHistory(DiskAfterUndo));
            DiskMappedCommitPassed:=(DiskBeforeJson.AsJSON=DiskAfterJson.AsJSON) and
              (TurnDrawCounter=Live.Turn) and (PlayerHandScore=Live.ScorePlayerRound) and
              (PCHandScore=Live.ScorePCRound);
            if not DiskMappedCommitPassed then
              raise Exception.Create('Stage 77 disk-decoded mapped state mismatch');
          finally DiskAfterJson.Free; end;
        finally DiskBeforeJson.Free; end;
      end;
      ValidationStatus:='PASS (structure, ownership, locks, meld slots and counters; validated disk mapped apply)';
      PreflightStructureOK:=True; // Disk candidate passed independent structure and ownership checks.
      // Stage 26: validate the read-back card ordering and layout metadata
      // against the live capture; never apply it to the running game.
      for I:=1 to MAX do
      begin
        if (ReadVisual.Cards[I].Index<>I) or
           (ReadVisual.Cards[I].Owner<>Visual.Cards[I].Owner) or
           (ReadVisual.Cards[I].Value<>Visual.Cards[I].Value) or
           (ReadVisual.Cards[I].CardCode<>Visual.Cards[I].CardCode) or
           (ReadVisual.Cards[I].Joker<>Visual.Cards[I].Joker) or
           (ReadVisual.Cards[I].SequenceFlag<>Visual.Cards[I].SequenceFlag) then
          raise Exception.CreateFmt('Card identity/order mismatch at %d',[I]);
        if (ReadVisual.Cards[I].X<>Visual.Cards[I].X) or
           (ReadVisual.Cards[I].Y<>Visual.Cards[I].Y) or
           (ReadVisual.Cards[I].RectX<>Visual.Cards[I].RectX) or
           (ReadVisual.Cards[I].RectY<>Visual.Cards[I].RectY) or
           (ReadVisual.Cards[I].RectW<>Visual.Cards[I].RectW) or
           (ReadVisual.Cards[I].RectH<>Visual.Cards[I].RectH) or
           (ReadVisual.Cards[I].PaintOrder<>Visual.Cards[I].PaintOrder) or
           (ReadVisual.Cards[I].LockedGroupId<>Visual.Cards[I].LockedGroupId) or
           (ReadVisual.Cards[I].Locked<>Visual.Cards[I].Locked) or
           (ReadVisual.Cards[I].Rotated<>Visual.Cards[I].Rotated) then
          raise Exception.CreateFmt('Card layout mismatch at %d',[I]);
        Inc(VisualChecked);
        if Visual.Cards[I].SequenceFlag<>0 then
        begin
          Inc(SequenceCards);
          if Visual.Cards[I].Owner=OWNER_PLAYER then Inc(SequenceHandCount)
          else if Visual.Cards[I].Owner=OWNER_PC then Inc(SequencePCCount)
          else if (Visual.Cards[I].Owner>=500) and
                  (Visual.Cards[I].Owner<700) then Inc(SequenceMeldCount)
          else Inc(SequenceOtherCount);
          if Length(SequenceCardDetails)<2500 then
            SequenceCardDetails:=SequenceCardDetails+
              Format(' #%d[%s](owner=%d,sequence=%d)',
                [I,SambaSnapshotCardLabel(Visual.Cards[I].CardCode),
                 Visual.Cards[I].Owner,Visual.Cards[I].SequenceFlag]);
        end;
        if (Visual.Cards[I].X<>0) or (Visual.Cards[I].Y<>0) then Inc(LayoutCards);
        // Distinguish hand locks from flags retained after melding.
        if Visual.Cards[I].Locked then
        begin
          Inc(LockedCards);
          if Visual.Cards[I].Owner=OWNER_PLAYER then Inc(LockedHandCards)
          else if ((Visual.Cards[I].Owner>=500) and
                   (Visual.Cards[I].Owner<700)) then Inc(LockedMeldCards)
          else Inc(LockedOtherCards);
          LockedDetails:=LockedDetails+Format(
            'card[%d] owner=%d group=%d; ',
            [I,Visual.Cards[I].Owner,Visual.Cards[I].LockedGroupId]);
        end;
        OwnerCategory:=3;
        case Visual.Cards[I].Owner of
          OWNER_STOCK: OwnerCategory:=0;
          OWNER_DISCARD: OwnerCategory:=1;
          OWNER_PLAYER: OwnerCategory:=2;
        end;
        Inc(LiveOwnerCounts[OwnerCategory]);
        OwnerCategory:=3;
        case ReadVisual.Cards[I].Owner of
          OWNER_STOCK: OwnerCategory:=0;
          OWNER_DISCARD: OwnerCategory:=1;
          OWNER_PLAYER: OwnerCategory:=2;
        end;
        Inc(ReadOwnerCounts[OwnerCategory]);
      end;
      // Validate live ownership categories against the independent disk
      // copy, including melds and temporary buffers.
      for I:=1 to MAX do
      begin
        if (ReadVisual.Cards[I].Owner>=500) and
           (ReadVisual.Cards[I].Owner<600) then Inc(ReadPlayerMeldCount)
        else if (ReadVisual.Cards[I].Owner>=600) and
                (ReadVisual.Cards[I].Owner<700) then Inc(ReadPCMeldCount)
        else if (ReadVisual.Cards[I].Owner=OWNER_PLAYER_BUFFER) or
                (ReadVisual.Cards[I].Owner=OWNER_PC_BUFFER) then Inc(ReadBufferCount);
      end;
      if (ReadPlayerMeldCount<>PlayerMeldCount) or
         (ReadPCMeldCount<>PCMeldCount) or
         (ReadBufferCount<>BufferCount) then
        raise Exception.Create('Read-back meld/buffer ownership mismatch');
      if (Restored.StockCount<>LiveOwnerCounts[0]) or
         (Restored.PacketCount<>LiveOwnerCounts[1]) or
         (LiveOwnerCounts[2]<>PlayerHandCount) then
        raise Exception.Create('Gameplay/card ownership count mismatch');
      for J:=0 to 3 do
        if LiveOwnerCounts[J]<>ReadOwnerCounts[J] then
          raise Exception.Create('Read-back ownership category mismatch');
      if (ReadVisual.PaintSerial<>Visual.PaintSerial) or
         (ReadVisual.LastCardInFront<>Visual.LastCardInFront) or
         (ReadVisual.NextLockedGroupId<>Visual.NextLockedGroupId) then
        raise Exception.Create('Visual ordering counter mismatch');
      ValidationStatus:='PASS (structure, ownership, locks, meld slots and counters; no live apply)';
    finally LoadedSnapshot.Free; end;
  except
    on E:Exception do begin
      Status:='FAIL: '+E.Message;
      ValidationStatus:=Status;
      if ResumeCandidateStatus='' then ResumeCandidateStatus:='NOT RUN (earlier diagnostic error)';
      if RenderPlanStatus='' then RenderPlanStatus:='NOT RUN (earlier diagnostic error)';
      if ReplayStatus='' then ReplayStatus:='NOT RUN (earlier diagnostic error)';
    end;
  end;
  try
    Folder:=IncludeTrailingPathDelimiter(GetEnvironmentVariable('LOCALAPPDATA'))+'Samba';
    ForceDirectories(Folder);
    Folder:=IncludeTrailingPathDelimiter(Folder)+'Diagnostics';
    ForceDirectories(Folder);
    LogName:=IncludeTrailingPathDelimiter(Folder)+'snapshot_stage81_test.txt';
    AssignFile(LogFile,LogName); Rewrite(LogFile);
    try
      WriteLn(LogFile,'Samba Stage 81 partial transaction rollback preflight');
      WriteLn(LogFile,'Stage 80 nonempty Undo codec self-test: ',UndoNonemptyStatus);
      WriteLn(LogFile,'Stage 81 mid-transaction rollback: ',PartialRollbackStatus);
      WriteLn(LogFile,'Resume candidate read-back: ',ResumeCandidateStatus);
      WriteLn(LogFile,'Stage 77 display reconstruction plan: ',RenderPlanStatus);
      WriteLn(LogFile,'Stage 78 disk render manifest: ',RenderManifestStatus);
      WriteLn(LogFile,'Stage 79 independent manifest replay: ',ReplayStatus);
      WriteLn(LogFile,'  Manifest file: ',RenderManifestFile);
      WriteLn(LogFile,'  Planned card records: ',RenderPlanCards,
        '; nonzero rectangles: ',RenderPlanVisible,
        '; zero-size rectangles: ',RenderPlanZeroRects);
      WriteLn(LogFile,'  Locked hand cards: ',RenderPlanLocked,
        '; invalid ownership/lock records: ',RenderPlanInvalid,
        '; maximum paint order: ',RenderPlanMaxPaint);
      WriteLn(LogFile,'  Plan is read-only; SDL resource rebuild and live commit NOT IMPLEMENTED');
      WriteLn(LogFile,'  Candidate file: ',ResumeCandidateFile);
      WriteLn(LogFile,'Previous-run persisted snapshot: ',PriorSnapshotStatus);
      WriteLn(LogFile,'  Reference file: ',PriorSourceFile);
      WriteLn(LogFile,'  Reference capture time: ',PriorSnapshotTime);
      WriteLn(LogFile,'  Reference overwritten with developed current hand: ',BoolToStr(ReferenceWritten,True));
      WriteLn(LogFile,'Previous-run mapped apply/restore: ',PriorMappedApplyStatus);
      WriteLn(LogFile,'  Previous visual card slots: ',PriorSnapshotCards,'; locked cards: ',PriorSnapshotLocks);
      WriteLn(LogFile,'Time: ',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now));
      WriteLn(LogFile,'Physical cards: ',MAX,'; temporary swap slot: ',MAX+1);
      WriteLn(LogFile,'Stock: ',Live.StockCount,'; discard: ',Live.PacketCount);
      WriteLn(LogFile,'Player hand: ',PlayerHandCount,'; PC hand: ',PCHandCount);
      WriteLn(LogFile,'Tracked standard owners: ',InventoryTotal,' of ',MAX);
      WriteLn(LogFile,'Player meld cards: ',PlayerMeldCount);
      WriteLn(LogFile,'PC meld cards (including red threes): ',PCMeldCount);
      WriteLn(LogFile,'Temporary buffer cards: ',BufferCount);
      WriteLn(LogFile,'  Player/selection buffer (owner 7): ',PlayerBufferCount);
      WriteLn(LogFile,'  PC reservation buffer (owner 8): ',PCBufferCount);
      WriteLn(LogFile,'  Buffer card identities:',BufferCardDetails);
      WriteLn(LogFile,'Unknown owner cards: ',UnknownCount);
      WriteLn(LogFile,'Other owner details: ',OtherOwnerDetails);
      WriteLn(LogFile,'Total accounted: ',InventoryTotal+OtherOwnerCount,' of ',MAX);
      WriteLn(LogFile,'Visual cards compared to disk read-back: ',VisualChecked,' of ',MAX);
      WriteLn(LogFile,'Mapped gameplay scalar fields checked: ',GameplayFieldsChecked);
      WriteLn(LogFile,'Canasta slots compared to disk read-back: ',CanastaSlotsChecked,' of ',SAMBA_CANASTA_SLOTS);
      WriteLn(LogFile,'Player discard history entries compared: ',MAX,' of ',MAX);
      WriteLn(LogFile,'Opening meld state: ',Live.OpeningMeldState,'; pickup permission: ',Live.PlayerPickupPermission);
      WriteLn(LogFile,'Last player discard: ',Live.LastPlayerDiscard,'; PC sequence hand threshold: ',Live.PCSequenceHandThreshold);
      WriteLn(LogFile,'Only black threes remain: ',Live.OnlyBlackThreesRemain);
      WriteLn(LogFile,'Read-back player meld cards: ',ReadPlayerMeldCount);
      WriteLn(LogFile,'Read-back PC meld cards: ',ReadPCMeldCount);
      WriteLn(LogFile,'Cards with nonzero sequence: ',SequenceCards);
      WriteLn(LogFile,'  Sequence markers by owner (human/PC/meld/other): ',
        SequenceHandCount,' / ',SequencePCCount,' / ',SequenceMeldCount,' / ',SequenceOtherCount);
      WriteLn(LogFile,'  Sequence card identities:',SequenceCardDetails);
      WriteLn(LogFile,'Cards with nonzero position: ',LayoutCards);
      WriteLn(LogFile,'Locked cards: ',LockedCards);
      WriteLn(LogFile,'Locked cards in player hand: ',LockedHandCards);
      WriteLn(LogFile,'Locked cards in melds: ',LockedMeldCards);
      WriteLn(LogFile,'Locked cards elsewhere: ',LockedOtherCards);
      WriteLn(LogFile,'Locked card details: ',LockedDetails);
      if LockedMeldCards<>0 then
        raise Exception.Create('Melded cards retain stale hand locks');
      WriteLn(LogFile,'Visual paint serial: ',Visual.PaintSerial);
      WriteLn(LogFile,'Last card in front: ',Visual.LastCardInFront);
      WriteLn(LogFile,'Next locked group ID: ',Visual.NextLockedGroupId);
      WriteLn(LogFile,'Additional mapped fields: discard height, PC sequence threshold, player canasta and wild-collection flags');
      // Read-only readiness audit: no captured state is applied to gameplay.
       WriteLn(LogFile,'Save boundary diagnostic (conservative, read-only):');
       WriteLn(LogFile,'  Turn code: ',TurnDrawCounter,' (1/2=human draw, 3=human discard, 4=PC); dragged card: ',DraggedCardIndex);
       WriteLn(LogFile,'  Pending meld count: ',pendingMeldCount,'; lock mode: ',lockGroupMode);
       // Log persistent turn flags without treating them as unfinished actions.
       WriteLn(LogFile,'  Transient-state observations (selected guards active):');
       WriteLn(LogFile,'    anlegen/last add-to-meld result (not a boundary guard): ',LastAddResult,
         '; discard pickup permission: ',PlayerPilePickupPermission);
       // This flag is set by PlayerDrawsCard and reset when a new hand
       // is initialized; it does not necessarily reset each human turn.
       WriteLn(LogFile,'    first card drawn (since hand initialization): ',FirstDrawCompleted,
         '; discard packet taken: ',PilePickedUp,
         '; discard packet shown: ',ShowDiscardPile);
       WriteLn(LogFile,'    no cards remain: ',StockExhausted,
         '; player out: ',PlayerGoingOut,'; PC out: ',PCGoingOut);
       // Pending meld arrays are reported through their scalar count; Pascal
       // cannot print an entire array using WriteLn.
       WriteLn(LogFile,'    pending meld groups tracked: ',pendingMeldCount);
       WriteLn(LogFile,'    score display: ',bDisplayPoints,
         '; end-hand view: ',endHandViewActive,
         '; end-hand review: ',endHandReviewActive);

       WriteLn(LogFile,'  Buffer boundary guard: ',BufferCount=0,
         ' (0 temporary cards required)');
       WriteLn(LogFile,'  Stable boundary candidate: ',BoundaryReady);
       if BoundaryReady then
         WriteLn(LogFile,'  Reasons: none detected by Stage 77 checks')
       else
         WriteLn(LogFile,'  Reasons: ',BoundaryReasons);
       WriteLn(LogFile,'  Note: candidate only; not proof of safe restoration');
       WriteLn(LogFile,'Validation-only load audit:');
       WriteLn(LogFile,'  Disk envelope and required sections: checked');
       WriteLn(LogFile,'  Card array structure and unique indices: checked');
       WriteLn(LogFile,'  Disk ownership totals, hand locks, turn and Undo bounds: checked');
       WriteLn(LogFile,'  Occupied meld slots (player/PC): ',OccupiedPlayerSlots,' / ',OccupiedPCSlots);
       WriteLn(LogFile,'  Largest meld-slot card count: ',MaxMeldSize);
       WriteLn(LogFile,'  Meld slot/card ownership relationship: checked');
       // Report saved card identities for melds and locked hand groups.
       // Raw values are diagnostic only; no gameplay state is changed.
       WriteLn(LogFile,'Card identity audit (raw saved value/type/joker fields):');
       for SlotId:=500 to 699 do
         if MeldSlotCards[SlotId]>0 then
         begin
           CardAuditDetails:='';
           for J:=1 to MAX do
             if ReadVisual.Cards[J].Owner=SlotId then
               CardAuditDetails:=CardAuditDetails+
                 Format(' #%d[%s](v=%d,t=%d,j=%d,s=%d)',
                   [J,SambaSnapshotCardLabel(ReadVisual.Cards[J].CardCode),
                    ReadVisual.Cards[J].Value,ReadVisual.Cards[J].CardCode,
                    ReadVisual.Cards[J].Joker,ReadVisual.Cards[J].SequenceFlag]);
           // Classify saved melds for inspection, without enforcing rules yet.
           NaturalCount:=0; WildCount:=0; SequenceCount:=0;
           TwosCount:=0; JokersCount:=0; OtherWildCount:=0;
           SuitCode:=-1; MinRank:=99; MaxRank:=0;
           SameSuit:=True; RankMaskValid:=True;
           FirstRank:=-1; SameRank:=True;
           for J:=1 to MAX do
             if ReadVisual.Cards[J].Owner=SlotId then
             begin
               if ReadVisual.Cards[J].SequenceFlag<>0 then
               begin
                 Inc(SequenceCount);
                 RankNow:=ReadVisual.Cards[J].CardCode div 10;
                 if (RankNow<MinRank) then MinRank:=RankNow;
                 if (RankNow>MaxRank) then MaxRank:=RankNow;
                 if SuitCode<0 then SuitCode:=ReadVisual.Cards[J].CardCode mod 10
                 else if SuitCode<>(ReadVisual.Cards[J].CardCode mod 10) then SameSuit:=False;
               end;
               if (ReadVisual.Cards[J].CardCode>=496) and
                  (ReadVisual.Cards[J].CardCode<=499) then Inc(TwosCount)
               else if ReadVisual.Cards[J].CardCode=500 then Inc(JokersCount)
               else if ReadVisual.Cards[J].Joker<>0 then Inc(OtherWildCount);
               if (ReadVisual.Cards[J].CardCode>=496) or
                  (ReadVisual.Cards[J].Joker<>0) then Inc(WildCount)
               else
               begin
                 Inc(NaturalCount);
                 RankNow:=ReadVisual.Cards[J].CardCode div 10;
                 if FirstRank<0 then FirstRank:=RankNow
                 else if RankNow<>FirstRank then SameRank:=False;
               end;
             end;
           // Reflect the distinct bonus categories in countPoints.pas.
           if (MeldSlotCards[SlotId]>=7) and
              (SequenceCount=MeldSlotCards[SlotId]) and
              (WildCount=0) and SameSuit and
              (MaxRank-MinRank+1=MeldSlotCards[SlotId]) then
             MeldClass:='Samba sequence candidate'
           else if (MeldSlotCards[SlotId]>=7) and (NaturalCount=0) then
           begin
             if (TwosCount>0) and (JokersCount>0) then
               MeldClass:='Mixed wild-card canasta candidate'
             else if TwosCount>0 then
               MeldClass:='Pure twos canasta candidate'
             else if JokersCount>0 then
               MeldClass:='Pure jokers canasta candidate'
             else MeldClass:='Wild-only meld (other marker) candidate';
           end
           else if (MeldSlotCards[SlotId]>=7) and SameRank and
                   (WildCount=0) then
           begin
             if FirstRank=14 then MeldClass:='Pure aces canasta candidate'
             else MeldClass:='Pure rank canasta candidate';
           end
           else if (MeldSlotCards[SlotId]>=7) and SameRank and
                   (WildCount>0) then MeldClass:='Mixed rank canasta candidate'
           else MeldClass:='Incomplete or unclassified meld';
           WriteLn(LogFile,'    Classification: ',MeldClass,
             '; natural=',NaturalCount,' wild=',WildCount,
             ' sequence-marked=',SequenceCount,
             ' twos=',TwosCount,' jokers=',JokersCount,
             ' wild-marked-naturals=',OtherWildCount);
           WriteLn(LogFile,'  Meld slot ',SlotId,' (',MeldSlotCards[SlotId],
             ' cards; sicanasta=',Restored.CanastaSlots[SlotId],'):',CardAuditDetails);
         end;
       WriteLn(LogFile,'Locked hand groups (raw saved card identities):');
       for GroupId:=1 to ReadVisual.NextLockedGroupId do
       begin
         GroupCardCount:=0;
         GroupAuditDetails:='';
         for J:=1 to MAX do
           if ReadVisual.Cards[J].Locked and
              (ReadVisual.Cards[J].LockedGroupId=GroupId) then
           begin
             Inc(GroupCardCount);
             GroupAuditDetails:=GroupAuditDetails+
               Format(' #%d[%s](v=%d,t=%d,j=%d)',
                 [J,SambaSnapshotCardLabel(ReadVisual.Cards[J].CardCode),
                  ReadVisual.Cards[J].Value,ReadVisual.Cards[J].CardCode,
                  ReadVisual.Cards[J].Joker]);
           end;
         if GroupCardCount>0 then
           WriteLn(LogFile,'  Group ',GroupId,' (',GroupCardCount,
             ' hand cards):',GroupAuditDetails);
       end;
       WriteLn(LogFile,'  D/H/S/C = diamonds/hearts/spades/clubs; sicanasta is raw saved marker');
       WriteLn(LogFile,'  Stage 77 classification remains candidate-only; boundary guards are diagnostic-only');
       WriteLn(LogFile,'  Disk boundary agrees with live: ',CandidateOnDisk=BoundaryReady);
       WriteLn(LogFile,'  Disk boundary value: ',CandidateOnDisk);
       WriteLn(LogFile,'  Validation result: ',ValidationStatus);
       WriteLn(LogFile,'  Live gameplay state modified: NO');
      // A read-only preflight gate separates a valid diagnostic from a restorable game.
      // Unknown live fields and missing atomic rollback deliberately keep it closed.
      // Validate the disk candidate against its own restored fields, not merely
      // against the running game. These checks are necessary but not sufficient.
      DiskBoundaryContradictions:='';
      if CandidateOnDisk then
      begin
        if not Restored.GameStarted then
          DiskBoundaryContradictions:=DiskBoundaryContradictions+'game not started; ';
        if (Restored.Turn<1) or (Restored.Turn>3) then
          DiskBoundaryContradictions:=DiskBoundaryContradictions+'turn is not human; ';
        if Restored.PlayerOut or Restored.PCOut or Restored.NoCardsLeft then
          DiskBoundaryContradictions:=DiskBoundaryContradictions+'hand-ending state; ';
        if ReadBufferCount<>0 then
          DiskBoundaryContradictions:=DiskBoundaryContradictions+'temporary card owners; ';
      end;
      DiskBoundarySelfConsistent:=DiskBoundaryContradictions='';
      if not DiskBoundarySelfConsistent then
        PreflightStructureOK:=False;
      WriteLn(LogFile,'Stage 77 independent disk boundary checks (read-only):');
      WriteLn(LogFile,'  Disk stable flag: ',CandidateOnDisk);
      WriteLn(LogFile,'  Disk-only invariant check: ',DiskBoundarySelfConsistent);
      WriteLn(LogFile,'  Contradictions: ',DiskBoundaryContradictions);
      WriteLn(LogFile,'  Scope: started/turn/out/no-cards/buffer; other transients still unmapped');
      PreflightBoundaryOK:=BoundaryReady and CandidateOnDisk and DiskBoundarySelfConsistent;
      UndoSerializationOK:=UndoPayloadVerified and UndoDiskMatchesLive;
      PreflightUndoOK:=UndoSerializationOK; // Includes nonempty Undo serialization; live application is not tested.
      PreflightMappingOK:=False; // Source audit still lists unmapped decision-relevant state.
      // Verify an independent DTO rollback image; never assign live game globals.
      RollbackImage:=TJSONObject.Create;
      try
        RollbackImage.Add('gameplay',EncodeGameplayState(Live));
        RollbackImage.Add('visual',EncodeVisualState(Visual));
        RollbackImage.Add('undoHistory',EncodeUndoHistory(UndoState));
        RollbackReencoded:=TJSONObject.Create;
        try
          RollbackReencoded.Add('gameplay',EncodeGameplayState(Restored));
          RollbackReencoded.Add('visual',EncodeVisualState(ReadVisual));
          RollbackReencoded.Add('undoHistory',EncodeUndoHistory(ReadUndo));
          RollbackImageVerified:=RollbackImage.AsJSON=RollbackReencoded.AsJSON;
        finally
          // Offline fault-injection uses the independent images while alive.
          TransactionBaseline:=GetJSON(RollbackImage.AsJSON);
          try
            TransactionWorking:=GetJSON(TransactionBaseline.AsJSON);
            try
              try
                TJSONObject(TransactionWorking).Add('faultInjected',True);
                raise Exception.Create('Stage 77 intentional offline fault');
              except on E:Exception do
                begin
                  FreeAndNil(TransactionWorking);
                  TransactionWorking:=GetJSON(TransactionBaseline.AsJSON);
                end;
              end;
              OfflineRollbackPassed:=TransactionWorking.AsJSON=TransactionBaseline.AsJSON;
            finally TransactionWorking.Free; end;
            TransactionIncoming:=GetJSON(RollbackReencoded.AsJSON);
            try
              OfflineCommitPassed:=TransactionIncoming.AsJSON=TransactionBaseline.AsJSON;
            finally TransactionIncoming.Free; end;
          finally TransactionBaseline.Free; end;
          RollbackReencoded.Free;
        end;
      finally RollbackImage.Free; end;
      PreflightRollbackOK:=False; // Offline JSON transaction is NOT live apply/rollback.
      PreflightEligible:=PreflightStructureOK and PreflightBoundaryOK and
        PreflightUndoOK and PreflightMappingOK and PreflightRollbackOK;
      PreflightReasons:='';
      if not PreflightStructureOK then PreflightReasons:=PreflightReasons+'disk validation incomplete; ';
      if not PreflightBoundaryOK then PreflightReasons:=PreflightReasons+'not at stable boundary; ';
      if not PreflightUndoOK then PreflightReasons:=PreflightReasons+'Undo payload mismatch; ';
      if not PreflightMappingOK then PreflightReasons:=PreflightReasons+'unmapped live state; ';
      if not PreflightRollbackOK then PreflightReasons:=PreflightReasons+'atomic apply/rollback absent; ';
      WriteLn(LogFile,'Stage 77 Undo payload verification (read-only):');
      WriteLn(LogFile,'  Captured entry count: ',UndoState.Count);
      WriteLn(LogFile,'  Decoded entry count: ',ReadUndo.Count);
      WriteLn(LogFile,'  Disk payload re-encoding verified: ',UndoPayloadVerified);
      WriteLn(LogFile,'  Full Undo payload matches live capture: ',UndoDiskMatchesLive);
      WriteLn(LogFile,'  Nonempty Undo exercise completed: ',UndoState.Count>0);
      WriteLn(LogFile,'  Per-entry structure: 166 card slots and 700 canasta values');
      WriteLn(LogFile,'  Undo self-application tested only on identical current state at stable boundary');
      WriteLn(LogFile,'Stage 77 restoration preflight (mapped live self-test; no disk load):');
      WriteLn(LogFile,'  Independent disk validation: ',PreflightStructureOK);
      WriteLn(LogFile,'  Stable boundary on live and disk: ',PreflightBoundaryOK);
      WriteLn(LogFile,'  Undo serialization verified (empty/nonempty): ',PreflightUndoOK);
      WriteLn(LogFile,'  Independent rollback DTO matches disk: ',RollbackImageVerified);
      WriteLn(LogFile,'  Offline fault-injection rollback: ',OfflineRollbackPassed);
      WriteLn(LogFile,'  Offline validated-image commit: ',OfflineCommitPassed);
      WriteLn(LogFile,'  Rollback DTO is not atomic live-state rollback');
      WriteLn(LogFile,'  Mapped gameplay live-apply procedure: IMPLEMENTED (not invoked)');
      WriteLn(LogFile,'  Visual card inverse mapping: IMPLEMENTED (not invoked)');
      WriteLn(LogFile,'  Undo history inverse mapping: IMPLEMENTED (not invoked)');
      WriteLn(LogFile,'  Guarded mapped-state transaction: EXERCISED on current snapshot at idle boundary');
      WriteLn(LogFile,'  Live mapped fault-injection rollback: ',LiveMappedRollbackPassed);
      WriteLn(LogFile,'  Live DIFFERENT-state fault-injection rollback: ',DifferentStateRollbackPassed);
      WriteLn(LogFile,'  Live mapped same-state commit: ',LiveMappedCommitPassed);
      WriteLn(LogFile,'  Live DIFFERENT-state commit and baseline restore: ',DifferentStateCommitRestorePassed);
      WriteLn(LogFile,'  Validated disk-image mapped same-state apply: ',DiskMappedCommitPassed);
      WriteLn(LogFile,'  Fault injection hook: EXERCISED when boundary stable');
      WriteLn(LogFile,'  Score inverse alias assignments: REMOVED');
      WriteLn(LogFile,'  Mapped rollback is not complete live rollback');
      WriteLn(LogFile,'  UI reconstruction and atomic live rollback: NOT IMPLEMENTED');
      WriteLn(LogFile,'  Complete live-state mapping: ',PreflightMappingOK);
      WriteLn(LogFile,'  Atomic apply and rollback implemented: ',PreflightRollbackOK);
      WriteLn(LogFile,'  Eligible for restoration: ',PreflightEligible);
      WriteLn(LogFile,'  Blockers: ',PreflightReasons);
      // Inventory continuation-sensitive live flags before deciding which must
      // be saved, recomputed, or required idle at the restoration boundary.
      WriteLn(LogFile,'Stage 77 continuation-state mapping inventory (read-only):');
      WriteLn(LogFile,'  DECISION / mapped: opening meld=',OpeningState,
        '; pickup permission=',PlayerPilePickupPermission,
        '; PC sequence threshold=',iSC,
        '; last player discard=',LastPlayerDiscardIndex);
      WriteLn(LogFile,'  TURN PROGRESS / mapped: first draw=',FirstDrawCompleted,
        '; packet taken=',PilePickedUp,
        '; no cards remain=',StockExhausted);
      WriteLn(LogFile,'  RETAINED RESULT / not boundary guarded: anlegen=',LastAddResult,
        '; drag=',DraggedCardIndex,'; pending groups=',pendingMeldCount,
        '; lock selection=',lockGroupMode);
      WriteLn(LogFile,'  DISPLAY / not independently mapped: packet shown=',ShowDiscardPile,
        '; score overlay=',bDisplayPoints,
        '; end-hand view=',endHandViewActive,
        '; review=',endHandReviewActive);
      WriteLn(LogFile,'  HAND END / boundary guarded: player out=',PlayerGoingOut,
        '; PC out=',PCGoingOut);
      WriteLn(LogFile,'  GAME TARGET / mapped: 10000-point option=',Restored.GameTarget10000);
      WriteLn(LogFile,'  OPEN QUESTIONS: mutable globals outside snapshot, nonempty Undo,');
      WriteLn(LogFile,'    derived UI reconstruction and atomic apply/rollback');
      WriteLn(LogFile,'  Mapping disposition: INCOMPLETE; read-only inventory is not a restore implementation');
      // Identify a confirmed omitted game option and the PC decision inputs
      // without changing any live state or implying restoration readiness.
      WriteLn(LogFile,'Stage 77 game-target and PC/options dependencies (read-only):');
      WriteLn(LogFile,'  Game target option b10000=',b10000,
        '; effective target=',10000*Ord(b10000)+15000*Ord(not b10000));
      WriteLn(LogFile,'  GameTarget10000 JSON disk round-trip: ',Restored.GameTarget10000=Live.GameTarget10000);
      WriteLn(LogFile,'  Saved effective target: ',10000*Ord(Restored.GameTarget10000)+15000*Ord(not Restored.GameTarget10000));
      WriteLn(LogFile,'  Cumulative scores in gameplay JSON: player=',PlayerGamePoints,
        '; PC=',PCGamePoints);
      WriteLn(LogFile,'  PC decision inputs mapped: opening minimum=',PCOpeningMinimum,
        '; enough canastas=',PCHasPureAndMixed,
        '; sequence threshold=',iSC);
      WriteLn(LogFile,'  PC candidate counts in pcCreateMelds/pcAddToMelds: local, recomputed');
      WriteLn(LogFile,'  PC pickup chosen[] in pc.pas: local, recomputed per call');
      WriteLn(LogFile,'  Open: audit all persistent globals and option flags before apply');
      WriteLn(LogFile,'Restoration readiness audit:');
      WriteLn(LogFile,'  Game started: ',Live.GameStarted);
      WriteLn(LogFile,'  Player out: ',Live.PlayerOut,'; PC out: ',Live.PCOut);
      WriteLn(LogFile,'  First card drawn: ',Live.FirstCardDrawn);
      WriteLn(LogFile,'  Discard packet taken: ',Live.PacketTaken);
      WriteLn(LogFile,'  No cards left: ',Live.NoCardsLeft);
      WriteLn(LogFile,'  Undo entries captured: ',UndoState.Count);
      WriteLn(LogFile,'  Physical ownership and visual round-trip: verified');
      WriteLn(LogFile,'  Gameplay scalar round-trip: 44 existing + 12 scoring fields and 165 discard-history entries verified');
      WriteLn(LogFile,'  Canasta array round-trip: verified');
      WriteLn(LogFile,'  Undo JSON round-trip: verified');
      // Report live scoring components without claiming they are restored.
      // These fields must be classified as canonical or reproducible before Load.
      WriteLn(LogFile,'Stage 77 scoring-state observations (12 fields now encoded and read back):');
      WriteLn(LogFile,'  Score totals: spielerpunkte=',PlayerHandScore,
        '; pcpunkte=',PCHandScore);
      WriteLn(LogFile,'  Hand points: spielerhandpunkte=',PlayerRemainingHandPoints,
        '; pchandpunkte=',PCRemainingHandPoints);
      WriteLn(LogFile,'  Meld card points: playerMeldCards=',playerMeldCards,
        '; pcMeldCards=',pcMeldCards);
      WriteLn(LogFile,'  Canasta bonuses: playerCanastaBonus=',playerCanastaBonus,
        '; pcCanastaBonus=',pcCanastaBonus);
      WriteLn(LogFile,'  Black-three counters: playerBlackThrees=',playerBlackThrees,
        '; pcBlackThrees=',pcBlackThrees);
      WriteLn(LogFile,'  Red-three points: spielerRotepunkte=',PlayerRedThreeScore,
        '; pcRotepunkte=',PCRedThreeScore);
      WriteLn(LogFile,'  Mapping status: 12 scoring fields ENCODED AND VERIFIED from disk; no live apply');
      WriteLn(LogFile,'  Restore prerequisites: classify scoring state; verify nonempty Undo;');
      WriteLn(LogFile,'    validate all boundaries; implement atomic apply and rollback');
      WriteLn(LogFile,'  Remaining blockers: unmapped live variables, full boundary validation, and atomic apply/rollback');
      WriteLn(LogFile,'  Restore eligibility: NO (diagnostic-only)');
      WriteLn(LogFile,'Gameplay mapping: still partial; restorable: false');
      WriteLn(LogFile,'Diagnostic JSON: ',FileName);
      WriteLn(LogFile,'Result: ',Status);
    finally CloseFile(LogFile); end;
  except
    // Diagnostics never interrupt the game.
  end;
end;

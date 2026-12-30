// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
{ Player melds, discards, draws and discard-pile pickups. Included in the main form implementation. }

{Samba Canasta with 165 Cards and 9 Joker>
    Copyright (C) <2012>  <Fritz Dahlke>

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, version 3 of the License.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <http://www.gnu.org/licenses/>.}


{$I  countPoints.pas }


//-----------------------------------------------------------------------------------
// Human player: creating melds
//-----------------------------------------------------------------------------------
// Use the same minority limit as adding a single card to an existing mixed meld.
function PlayerWildMixLegal(twos,jokers:integer):boolean;
begin
  Result:=(twos=0) or (jokers=0) or WildMixAllows(twos,jokers-1,True);
end;

// Follow overlapping cards from the selected card. Only compatible cards
// can extend the stack. Leave ownership unchanged until the scoring pass.
function TForm1.CheckPlayerMeld(i:integer):integer;
var n,value,count,jcount,TwosHeld,CardCodeArg:integer;
    leaveJoker:boolean;
    selected:array[1..MAX] of Boolean;

  procedure FindStack;
  var queue:array[1..MAX] of Integer;
      head,tail,anchor,k,code:Integer;
  begin
    FillChar(selected,SizeOf(selected),0);
    selected[i]:=True;
    if Cards[i].CardCode<=34 then Exit;
    head:=1; tail:=1; queue[1]:=i;
    while head<=tail do
    begin
      anchor:=queue[head];
      Inc(head);
      for k:=1 to MAX do
      begin
        if selected[k] or (Cards[k].owner<>OWNER_PLAYER) or
           (pendingMeldGroup[k]<>0) then Continue;
        if (Abs(Cards[anchor].Rect.X-Cards[k].Rect.X)>=77) or
           (Abs(Cards[anchor].Rect.Y-Cards[k].Rect.Y)>=120) then Continue;
        code:=Cards[k].CardCode;
        if code<=34 then Continue;
        if code<400 then
        begin
          // A clicked wild takes the first reachable natural rank.
          if CardCodeArg=0 then CardCodeArg:=code;
          if CompareCardCodes(CardCodeArg,code)>=9 then Continue;
        end;
        selected[k]:=True;
        Inc(tail);
        queue[tail]:=k;
      end;
    end;
  end;

begin
    value:=0;
    count:=0;
    CardCodeArg:=0;
    if Cards[i].CardCode<400 then
    begin
      count:=1;
      CardCodeArg:=Cards[i].CardCode;
    end;
    jcount:=0;
    TwosHeld:=0;
    if Cards[i].CardCode=500 then jcount:=1;
    if (Cards[i].CardCode>400) and (Cards[i].CardCode<500) then TwosHeld:=1;
    FindStack;
    Cards[i].owner:=7;
    Value:=Value+Cards[i].value;
    for n:=1 to MAX do
    begin
      if selected[n] and (n<>i) then
      begin
                           // Matching ranks
        if (CompareCardCodes(CardCodeArg,Cards[n].CardCode)<9) and (Cards[n].CardCode<400) then
        begin
          Value:=Value+Cards[n].value;
          count:=count+1;
          Cards[n].owner:=7;
        end;
        if count>=7 then value:=500;// A complete same-rank canasta can be melded

                                // Twos (wild cards)
        if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) then
        begin
          Cards[n].owner:=7;
          TwosHeld:=TwosHeld+1;
          Value:=Value+Cards[n].value;
        end;
        if TwosHeld>=7 then value:=3000;// A complete canasta of twos can be melded
                                 // Jokers (wild cards)
        if (Cards[n].CardCode=500) then
        begin
          Cards[n].owner:=7;
          jcount:=jcount+1;
          Value:=Value+Cards[n].value;
        end;
        if jcount>=7 then value:=4000;// A complete Joker canasta can be melded
      end;
    end;

    // A wild may still substitute in a natural rank group.
    if not ActiveWildCanastasAllowed and (count=0) and (jcount+TwosHeld>=3) then
    begin
      for n:=1 to MAX do if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
      sInfo:='Wild-only melds are disabled';
      Exit(-1);
    end;
  // Leave the excess minority card in hand before checking points or going out.
  if (count=0) and not PlayerWildMixLegal(TwosHeld,jcount) then
  begin
    if (TwosHeld+jcount<=7) and (TwosHeld>=3) and (jcount>=3) then
    begin
      // For a 3 + 3 tie keep three of the type the player selected.
      leaveJoker:=(jcount<TwosHeld) or ((jcount=TwosHeld) and (Cards[i].CardCode<>500));
      for n:=MAX downto 1 do
        if (n<>i) and (Cards[n].owner=OWNER_PLAYER_BUFFER) and
           ((Cards[n].CardCode=500)=leaveJoker) then
        begin
          Cards[n].owner:=OWNER_PLAYER;
          Dec(value,Cards[n].value);
          if leaveJoker then Dec(jcount) else Dec(TwosHeld);
          Break;
        end;
    end;
    if not PlayerWildMixLegal(TwosHeld,jcount) then
    begin
      for n:=1 to MAX do if Cards[n].owner=OWNER_PLAYER_BUFFER then Cards[n].owner:=OWNER_PLAYER;
      sInfo:='Check wild canasta mix and seven-card limit';
      Exit(-1);
    end;
  end;
    if (count=0) and (jcount+TwosHeld>=3) then count:=jcount+TwosHeld // Wild cards only
    else
    begin
      if not RankWildsLegal(count,jcount+TwosHeld) then count:=0
      else count:=count+jcount+TwosHeld;
    end;

    if (count>=7) and (jcount+TwosHeld in [1,2]) then value:=300;// Meld a mixed canasta

    if count<3 then // No three-of-a-kind found: search for a same-suit sequence
    begin
      for n:=1 to MAX do if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER; // First restore temporarily selected cards
      count:=CheckPlayerSequence(i);   // Check whether a sequence exists
      if count=-1 then begin sInfo:='Samba maximum is 7 cards'; Result:=-1; Exit; end;
      value:=0;
      for n:=1 to MAX do
      begin
        if Cards[n].owner=7 then value:=value+Cards[n].value;  // Count the points in the sequence
      end;
      if count=7 then value:=1500;
      // Display feedback is updated after BOTH rank and sequence checks below.

      if value=0 then
      begin
        for n:=1 to MAX do
        begin
          if Cards[n].owner=7 then  // Restore cards if matching-rank cards were included
          begin
            Cards[n].owner:=OWNER_PLAYER;
            Cards[n].SequenceFlag:=0;
          end;
        end;
      end;
    end;          // End of sequence search


    if (count>=3) and (getcount(OWNER_PLAYER)<1) and
       (not FinalMeldWouldAllowGoingOut) then count:=0;

    // Do not meld fewer than three cards, or leave no card available for discarding
    if count<3  then
    begin
       Value:=-1;
       for n:=1 to MAX do
       begin
         if Cards[n].owner=7 then Cards[n].owner:=3;
       end;
    end;
  // 11/04/2026: The old feedback assignment was inside the sequence-only
  // branch, so a valid three-of-a-kind could leave a stale 0 on screen.
  // Keep pending opening-meld totals under TogglePendingMeld's control.
  if pendingMeldCount=0 then
  begin
    if Value>0 then sInfo:=inttostr(Value)
    else sInfo:='0';
  end;
  Result:=Value;
end;

// Added 10/30/2026 - Store each right-clicked opening group independently.
{ Mouse-only opening meld: each right-clicked group is stored independently.
  Owner 7 remains reserved for the original single-group candidate. }
procedure TForm1.ClearPendingMelds;
var n:integer;
begin
  for n:=1 to MAX do begin
    pendingMeldGroup[n]:=0;
    pendingMeldValue[n]:=0;
  end;
  pendingMeldCount:=0;
end;

function TForm1.PendingMeldPoints:integer;
var n:integer;
begin
  Result:=0;
  for n:=1 to pendingMeldCount do Result:=Result+pendingMeldValue[n];
end;

procedure TForm1.TogglePendingMeld(i:integer);
var n,g,v,oldgroup,found:integer;
begin
  if (i<1) or (i>MAX) or (iRound<=0) or (not PlayerHasTakenTurn) or
     (PlayerOpeningMinimum<=15) or (Cards[i].owner<>OWNER_PLAYER) then exit;
  // Test 12: Lock Group protects card positions and automatic pickup,
  // but must not block a deliberate right-click pending-meld selection.
  oldgroup:=pendingMeldGroup[i];
  if oldgroup>0 then begin
    for n:=1 to MAX do if pendingMeldGroup[n]=oldgroup then pendingMeldGroup[n]:=0;
    for g:=oldgroup to pendingMeldCount-1 do begin
      pendingMeldValue[g]:=pendingMeldValue[g+1];
      for n:=1 to MAX do if pendingMeldGroup[n]=g+1 then pendingMeldGroup[n]:=g;
    end;
    pendingMeldValue[pendingMeldCount]:=0;
    dec(pendingMeldCount);
    sInfo:='Pending opening meld: '+inttostr(PendingMeldPoints)+' points';
    exit;
  end;
  { Remove the temporary hovered candidate, without disturbing held groups. }
  for n:=1 to MAX do if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
  v:=CheckPlayerMeld(i);
  found:=0;
  for n:=1 to MAX do if Cards[n].owner=7 then inc(found);
  if (v>0) and (found>=3) and (pendingMeldCount<MAX) then begin
    inc(pendingMeldCount);
    pendingMeldValue[pendingMeldCount]:=v;
    for n:=1 to MAX do if Cards[n].owner=7 then
      pendingMeldGroup[n]:=pendingMeldCount;
  end;
  for n:=1 to MAX do if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
  sInfo:='Pending opening meld: '+inttostr(PendingMeldPoints)+' points';
end;

// PASS is a turn state, not a consequence of an attempted illegal discard.
// Recompute it after a committed meld or an undo, without disturbing a
// temporary last-card discard preview.
procedure TForm1.RefreshAutomaticPass;
begin
  if (PendingPassCard>0) or (not GameInProgress) or
     PCGoingOut or PlayerGoingOut or bDisplayPoints then Exit;
  if (TurnDrawCounter=3) and (getcount(OWNER_PLAYER)=1) and
     (not HasGoingOutCanastas(OWNER_PLAYER)) then
  begin
    PendingPassCard:=-1;
    GoOutMenuVisible:=True;
    sInfo:='Click PASS to end your turn.';
  end
  else if PendingPassCard=-1 then
  begin
    PendingPassCard:=0;
    GoOutMenuVisible:=False;
    if TurnDrawCounter=3 then sInfo:='discard a card';
  end;
end;

// Test a final card in its actual existing meld without changing the hand.
// A Joker completing a six-card mixed canasta may make going out legal.
function TForm1.FinalCardCompletesCanastas(iCard,iSlot:integer):boolean;
var oldOwner,PreviousCardCode,oldJoker,n:integer;
begin
  Result:=False;
  if (iCard<1) or (iCard>MAX) or (iSlot<=500) or (iSlot>=600) then Exit;
  oldOwner:=Cards[iCard].owner;
  PreviousCardCode:=Cards[iCard].CardCode;
  oldJoker:=Cards[iCard].Joker;
  try
    Cards[iCard].owner:=iSlot;
    if PreviousCardCode>400 then
      for n:=1 to MAX do
        if (n<>iCard) and (Cards[n].owner=iSlot) and
           (Cards[n].CardCode<400) then
        begin
          Cards[iCard].CardCode:=Cards[n].CardCode;
          Cards[iCard].Joker:=1;
          Break;
        end;
    Result:=HasGoingOutCanastas(OWNER_PLAYER);
  finally
    Cards[iCard].owner:=oldOwner;
    Cards[iCard].CardCode:=PreviousCardCode;
    Cards[iCard].Joker:=oldJoker;
  end;
end;

// A pending opening meld would consume every remaining hand card.
function TForm1.FinalMeldConsumesHand:boolean;
var n,remaining,selected:integer;
begin
  remaining:=0;
  selected:=0;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PLAYER) or (Cards[n].owner=7) then
    begin
      Inc(remaining);
      if (Cards[n].owner=7) or (pendingMeldGroup[n]>0) then
        Inc(selected);
    end;
  Result:=(remaining>0) and (remaining=selected);
end;

// Evaluate the complete proposed opening meld without changing live game
// state. Include every held group and the hovered group in the simulation.
function TForm1.FinalMeldWouldAllowGoingOut:boolean;
var
  n,g,slot,savedNext,NaturalCardCode:integer;
  originalOwner,OriginalCardCode,originalJoker:array[1..MAX] of integer;
  selected:boolean;
begin
  Result:=HasGoingOutCanastas(OWNER_PLAYER);
  if Result then Exit;
  savedNext:=next5slot;
  for n:=1 to MAX do
  begin
    originalOwner[n]:=Cards[n].owner;
    OriginalCardCode[n]:=Cards[n].CardCode;
    originalJoker[n]:=Cards[n].Joker;
  end;
  try
    for g:=1 to pendingMeldCount+1 do
    begin
      slot:=next5slot;
      NaturalCardCode:=0;
      selected:=False;
      for n:=1 to MAX do
        if ((g<=pendingMeldCount) and (pendingMeldGroup[n]=g) and
            (originalOwner[n]=OWNER_PLAYER)) or
           ((g=pendingMeldCount+1) and (originalOwner[n]=7) and
            (pendingMeldGroup[n]=0)) then
        begin
          selected:=True;
          Cards[n].owner:=slot;
          if Cards[n].CardCode<400 then NaturalCardCode:=Cards[n].CardCode;
        end;
      if selected then
      begin
        if NaturalCardCode<>0 then
          for n:=1 to MAX do
            if (Cards[n].owner=slot) and (Cards[n].CardCode>400) then
            begin
              Cards[n].CardCode:=NaturalCardCode;
              Cards[n].Joker:=1;
            end;
        Inc(next5slot);
      end;
    end;
    Result:=HasGoingOutCanastas(OWNER_PLAYER);
  finally
    next5slot:=savedNext;
    for n:=1 to MAX do
    begin
      Cards[n].owner:=originalOwner[n];
      Cards[n].CardCode:=OriginalCardCode[n];
      Cards[n].Joker:=originalJoker[n];
    end;
  end;
end;

// Added 10/30/2026 - Commit held groups separately, followed by the hovered group.
function TForm1.CommitPendingMelds:boolean;
var n,g,twos,jokers,naturals:integer;
    hoverSelected:array[1..MAX] of boolean;
begin
  // Validate all groups before the first undo snapshot, penalty or score change.
  for g:=0 to pendingMeldCount do
  begin
    twos:=0; jokers:=0; naturals:=0;
    for n:=1 to MAX do
      if (pendingMeldGroup[n]=g) and
         (((g=0) and (Cards[n].owner=OWNER_PLAYER_BUFFER)) or
          ((g>0) and (Cards[n].owner=OWNER_PLAYER))) then
      begin
        if Cards[n].CardCode=500 then Inc(jokers)
        else if Cards[n].CardCode>400 then Inc(twos)
        else Inc(naturals);
      end;
    if (naturals=0) and (twos+jokers>0) and
       (not ActiveWildCanastasAllowed or not PlayerWildMixLegal(twos,jokers)) then
    begin
      for n:=1 to MAX do if Cards[n].owner=OWNER_PLAYER_BUFFER then Cards[n].owner:=OWNER_PLAYER;
      hoverMeldCard:=0;
      sInfo:='Check wild cards in meld';
      Exit(False);
    end;
  end;
  Result:=True;
  { Hovered group is committed last. Its owner-7 membership is saved
    temporarily, while each held group is committed to a distinct slot. }
  if pendingMeldCount=0 then begin CommitPlayerMeld; exit; end;
  for n:=1 to MAX do begin
    hoverSelected[n]:=(Cards[n].owner=7) and (pendingMeldGroup[n]=0);
    if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
  end;
  for g:=1 to pendingMeldCount do begin
    for n:=1 to MAX do if pendingMeldGroup[n]=g then Cards[n].owner:=7;
    CommitPlayerMeld;
  end;
  g:=0;
  for n:=1 to MAX do if hoverSelected[n] and (Cards[n].owner=OWNER_PLAYER) then begin
    Cards[n].owner:=7;
    inc(g);
  end;
  if g>=3 then CommitPlayerMeld;
  hoverMeldCard:=0;
  ClearPendingMelds;
end;

// Added 11/02/2026 - Store full card identity and scoring state before a meld.
// Undo snapshots never survive a discard or a new game.
procedure TForm1.ClearMeldUndo;
begin
  meldUndoCount:=0;
end;

procedure TForm1.SaveMeldUndo;
var n:integer;
begin
  if meldUndoCount>=20 then exit;
  inc(meldUndoCount);
  for n:=1 to MAX+1 do begin
    meldUndo[meldUndoCount].cards[n]:=Cards[n];
    meldUndo[meldUndoCount].locks[n]:=lockedHandCard[n];
    meldUndo[meldUndoCount].groupIds[n]:=lockedGroupId[n];
  end;
  meldUndo[meldUndoCount].nextGroupId:=nextLockedGroupId;
  meldUndo[meldUndoCount].nextSlot:=next5slot;
  meldUndo[meldUndoCount].openingMinimum:=PlayerOpeningMinimum;
  meldUndo[meldUndoCount].laidDown:=OpeningState;
  meldUndo[meldUndoCount].canasta:=siCanasta;
  meldUndo[meldUndoCount].naturalCanastas:=PlayerPureCanastaCount;
  meldUndo[meldUndoCount].mixedCanastas:=PlayerMixedCanastaCount;
  meldUndo[meldUndoCount].enoughCanastas:=PlayerHasPureAndMixed;
  meldUndo[meldUndoCount].collectsJokers:=PlayerCollectingJokers;
  meldUndo[meldUndoCount].collectsTwos:=PlayerCollectingTwos;
  meldUndo[meldUndoCount].totalPoints:=PlayerGamePoints;
  meldUndo[meldUndoCount].handPoints:=PlayerRemainingHandPoints;
  meldUndo[meldUndoCount].earlyMeldPenalties:=playerEarlyMeldPenalties;
  // Keep Undo capture in memory. The legacy snapshot/rollback self-test
  // is not part of an interactive card release.
end;

procedure TForm1.UndoLastMeld;
var
  n, id:integer;
  // SDL surfaces are process-local pointers and are not part of saved Undo JSON.
  // Keep live surfaces keyed by permanent physical card ID before restoring data.
  frontById, backById:array[1..MAX] of PSDL_Surface;
  frontBySlot, backBySlot:array[1..MAX+1] of PSDL_Surface;
begin
  if (meldUndoCount<1) or (not GameInProgress) or
     PCGoingOut or PlayerGoingOut or bDisplayPoints then exit;
  FillChar(frontById,SizeOf(frontById),0);
  FillChar(backById,SizeOf(backById),0);
  for n:=1 to MAX+1 do begin
    frontBySlot[n]:=Cards[n].iFront;
    backBySlot[n]:=Cards[n].iBack;
    id:=Cards[n].physicalId;
    if (id>=1) and (id<=MAX) then begin
      frontById[id]:=Cards[n].iFront;
      backById[id]:=Cards[n].iBack;
    end;
  end;
  for n:=1 to MAX+1 do begin
    Cards[n]:=meldUndo[meldUndoCount].cards[n];
    if (Cards[n].owner=OWNER_DISCARD) and Cards[n].IsRotated then PositionDiscard(n);
    id:=Cards[n].physicalId;
    if (id>=1) and (id<=MAX) then begin
      Cards[n].iFront:=frontById[id];
      Cards[n].iBack:=backById[id];
    end else begin
      // Legacy saves have no physical ID; retain a valid live slot surface.
      Cards[n].iFront:=frontBySlot[n];
      Cards[n].iBack:=backBySlot[n];
    end;
    lockedHandCard[n]:=meldUndo[meldUndoCount].locks[n];
    lockedGroupId[n]:=meldUndo[meldUndoCount].groupIds[n];
    // Owner 7 is an ephemeral selection buffer, never restore it as a meld.
    if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
  end;
  nextLockedGroupId:=meldUndo[meldUndoCount].nextGroupId;
  next5slot:=meldUndo[meldUndoCount].nextSlot;
  PlayerOpeningMinimum:=meldUndo[meldUndoCount].openingMinimum;
  OpeningState:=meldUndo[meldUndoCount].laidDown;
  siCanasta:=meldUndo[meldUndoCount].canasta;
  PlayerPureCanastaCount:=meldUndo[meldUndoCount].naturalCanastas;
  PlayerMixedCanastaCount:=meldUndo[meldUndoCount].mixedCanastas;
  PlayerHasPureAndMixed:=meldUndo[meldUndoCount].enoughCanastas;
  PlayerCollectingJokers:=meldUndo[meldUndoCount].collectsJokers;
  PlayerCollectingTwos:=meldUndo[meldUndoCount].collectsTwos;
  PlayerGamePoints:=meldUndo[meldUndoCount].totalPoints;
  PlayerRemainingHandPoints:=meldUndo[meldUndoCount].handPoints;
  playerEarlyMeldPenalties:=meldUndo[meldUndoCount].earlyMeldPenalties;
  dec(meldUndoCount);
  ClearPendingMelds;
  MeldButtonRect.x:=0;
  hoverMeldCard:=0;
  pendingMeldButtonX:=0;
  pendingMeldButtonY:=0;
  // Undo restores card ownership and grouping; normalize the hand using
  // the same layout as the Arrange Hand button, preserving locked groups.
  for n:=501 to next5slot-1 do NormalizeRankWilds(n);
  ArrangeAndScorePlayerMelds;
  ArrangePlayerHand;
  sInfo:='Meld undone';
  RefreshAutomaticPass;
end;

// Commit cards temporarily marked with owner code 7 to a meld
// Commit the selected human-player meld to the table.
procedure TForm1.CommitPlayerMeld;
var n,nk,jk,zk,CardCodeArg,selectedCount:integer;
    sequenceSelected:boolean;
begin
  // Enforce the limit again at commit, including pending opening groups.
  selectedCount:=0; sequenceSelected:=False;
  for n:=1 to MAX do if Cards[n].owner=7 then begin
    Inc(selectedCount);
    if Cards[n].SequenceFlag=1 then sequenceSelected:=True;
  end;
  if not ActiveWildCanastasAllowed and (selectedCount>0) and (WildMeldKind(7)<>0) then
  begin
    for n:=1 to MAX do if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
    sInfo:='Wild-only melds are disabled';
    Exit;
  end;
  jk:=CountSlotWilds(7);
  if not sequenceSelected and (selectedCount>0) and (WildMeldKind(7)=0) and
     not RankWildsLegal(selectedCount-jk,jk) then
  begin
    for n:=1 to MAX do if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
    sInfo:='Need 2 naturals per wild, maximum 2 wilds';
    Exit;
  end;
  if sequenceSelected and (selectedCount>7) then begin
    for n:=1 to MAX do if Cards[n].owner=7 then begin
      Cards[n].owner:=OWNER_PLAYER; Cards[n].SequenceFlag:=0;
    end;
    sInfo:='Samba maximum is 7 cards';
    Exit;
  end;
  // Added 11/02/2026 - Save each meld before changing ownership or scoring.
  SaveMeldUndo;
  jk:=0;
  zk:=0;
  nk:=0;

  if TurnDrawCounter<3 then
  begin
    ShowMessageByNumber(24);
    playsound('error_f.wav');
    PlayerGamePoints:=PlayerGamePoints-10;
    Inc(playerEarlyMeldPenalties,10);
  end;

  for n:=1 to MAX do
  begin
    if Cards[n].owner=7 then
    begin
      Cards[n].owner:=next5slot;
      // Melded cards no longer belong to a locked hand group.
      lockedHandCard[n]:=false;
      lockedGroupId[n]:=0;
      if Cards[n].CardCode=500 then jk:=1;
      if (Cards[n].CardCode<500) and (Cards[n].CardCode>400) then zk:=1;
      if Cards[n].CardCode<400 then
      begin
        nk:=1;
        CardCodeArg:=Cards[n].CardCode;
      end;
    end;
  end;
  if (jk=1) and (zk=0) and (nk=0) then PlayerCollectingJokers:=TRUE;
  if (zk=1) and (jk=0) and (nk=0) then PlayerCollectingTwos:=TRUE;

  if (nk=1) and ((zk=1) or (jk=1)) then // Ordinary cards mixed with wild cards
  begin
   for n:=1 to MAX do
   begin
     if (Cards[n].owner=next5slot) and (Cards[n].CardCode>400) then
     begin
       Cards[n].CardCode:=CardCodeArg;// Mark the substituted rank on the wild card
       Cards[n].Joker:=1;// Prevent this meld from later being counted as a natural canasta
     end;
   end;
  end;
  sort(next5slot);
  ArrangeAndScorePlayerMelds;
  OpeningState:=1;
  next5slot:=next5slot+1;
  RefreshAutomaticPass;
end;

// Check whether cards can be added to existing melds
// Determine whether a card can be added to an existing meld.
// A card code advances by ten per rank, retaining the suit digit.
function TForm1.CanExtendSequence(cardIndex,member:integer):boolean;
var code,slot:integer;
begin
  Result:=False;
  code:=Cards[cardIndex].CardCode;
  slot:=Cards[member].owner;
  if (slot<=500) or (slot>=600) or (Cards[member].SequenceFlag<>1)
     or (code<=40) or (code>=400) then Exit;
  if (siCanasta[slot]<>0) or (getcount(slot)>=7) then Exit;
  Result:=(code=SequenceEndpointCode(member,1)+10) or
          (code=SequenceEndpointCode(member,0)-10);
end;

// Use the same wild-only rules when drawing a target and accepting a drop.
function TForm1.CanExtendWildMeld(cardIndex,member:integer):boolean;
var code,slot,kind:integer;
begin
  Result:=False;
  code:=Cards[cardIndex].CardCode;
  slot:=Cards[member].owner;
  if (code<=400) or (slot<=500) or (slot>=600) or
     (Cards[member].SequenceFlag<>0) or not ActiveWildCanastasAllowed then Exit;
  kind:=WildMeldKind(slot);
  if siCanasta[slot]<>0 then
    Exit(((kind=1) and (code<500)) or ((kind=2) and (code=500)));
  case kind of
    1,2: Result:=True;
    3: if code=500 then
         Result:=not PlayerCollectingJokers and
           WildMixAllows(CountMixedWildTwos(slot),CountMixedWildJokers(slot),True)
       else
         Result:=not PlayerCollectingTwos and
           WildMixAllows(CountMixedWildTwos(slot),CountMixedWildJokers(slot),False);
  end;
end;

function TForm1.TryAddPlayerCard:BOOLEAN;
var n,slot:integer;
    AddedToMeld,savedUndo:boolean;
begin
  // Changed 11/02/2026 - Capture BEFORE validation changes a wild card's
  // rank or sequence marker. Discard this snapshot if no addition occurs.
  savedUndo:=meldUndoCount<20;
  if savedUndo then SaveMeldUndo;
  AddedToMeld:=FALSE;
  // Final wild-card drop: validate the destination as a completed meld before
  // generic addition scanning can change the Joker rank or select another slot.
  // This path is restricted to the last card and an actual seven-card mixed
  // canasta that satisfies the player's going-out requirements.
  if (TurnDrawCounter=3) and (getcount(OWNER_PLAYER)=1) and
     (Cards[DraggedCardIndex].owner=OWNER_PLAYER) and
     (Cards[DraggedCardIndex].CardCode>400) then
  begin
    slot:=0;
    for n:=1 to MAX do
      if (Cards[n].owner>500) and (Cards[n].owner<600) and
         (Cards[n].SequenceFlag=0) and
         (siCanasta[Cards[n].owner]=0) and
         (Abs(Cards[DraggedCardIndex].rect.x-Cards[n].rect.x)<78) and
         (Abs(Cards[DraggedCardIndex].rect.y-Cards[n].rect.y)<120) and
         (getcount(Cards[n].owner)=6) and
         CanAddRankWild(Cards[n].owner) and
         (WildMeldKind(Cards[n].owner)=0) and
         FinalCardCompletesCanastas(DraggedCardIndex,Cards[n].owner) then
      begin
        slot:=Cards[n].owner;
        // A wild card in a natural-rank meld inherits the meld rank.
        Cards[DraggedCardIndex].CardCode:=Cards[n].CardCode;
        Cards[DraggedCardIndex].Joker:=1;
        Break;
      end;
    if slot>0 then
    begin
      AddPlayerCardToMeld(DraggedCardIndex,slot);
      Result:=True;
      Exit;
    end;
  end;
             // Keep at least one card in hand unless the player is allowed to go out
  if (PlayerCanAddToMeld) or ((TurnDrawCounter=3) and (getcount(OWNER_PLAYER)=1)) then
  begin
    slot:=0;
    for n:=1 to MAX do
    begin
      if (Cards[n].owner>500) and (Cards[n].owner<600) then
      begin
        if not ActiveWildCanastasAllowed and (Cards[n].CardCode>400) then Continue;
                    // Add a card of the same rank
        if (CompareCardCodes(Cards[DraggedCardIndex].CardCode,Cards[n].CardCode)<9) and (Cards[DraggedCardIndex].CardCode<400) and
           (Cards[n].SequenceFlag=0) then
        begin
          if (abs(Cards[DraggedCardIndex].rect.y-Cards[n].rect.y)<120) and
             (abs(Cards[DraggedCardIndex].rect.x-Cards[n].rect.x)<78) then
          begin
            slot:=Cards[n].owner;
          end;
        end;
        if (Cards[DraggedCardIndex].CardCode>400) and
           (Abs(Cards[DraggedCardIndex].Rect.x-Cards[n].Rect.x)<78) and
           (Abs(Cards[DraggedCardIndex].Rect.y-Cards[n].Rect.y)<120) then
        begin
          if CanExtendWildMeld(DraggedCardIndex,n) then
          begin
            slot:=Cards[n].owner;
            if Cards[DraggedCardIndex].CardCode=500 then
            begin
              if WildMeldKind(slot)=1 then PlayerCollectingTwos:=False;
            end
            else if WildMeldKind(slot)=2 then PlayerCollectingJokers:=False;
          end
          else if (siCanasta[Cards[n].owner]=0) and
                  (Cards[n].SequenceFlag=0) and
                  (WildMeldKind(Cards[n].owner)=0) and
                  CanAddRankWild(Cards[n].owner) and
                  (((Cards[DraggedCardIndex].CardCode=500) and not PlayerCollectingJokers) or
                   ((Cards[DraggedCardIndex].CardCode<500) and not PlayerCollectingTwos)) then
          begin
            Cards[DraggedCardIndex].CardCode:=Cards[n].CardCode;
            Cards[DraggedCardIndex].Joker:=1;
            slot:=Cards[n].owner;
          end;
        end;

        if (abs(Cards[DraggedCardIndex].rect.y-Cards[n].rect.y)<120) and
           (abs(Cards[DraggedCardIndex].rect.x-Cards[n].rect.x)<78) and
           CanExtendSequence(DraggedCardIndex,n) then
        begin
          slot:=Cards[n].owner;
          Cards[DraggedCardIndex].SequenceFlag:=1;
        end;
      end; //if (Cards[n].owner>500) and (Cards[n].owner<600) then
    end; //for n:=1 to MAX do

    // A final-card addition is legal only when the destination meld
    // completes the canastas required to go out.
    if (slot>0) and (getcount(OWNER_PLAYER)=1) and
       (not HasGoingOutCanastas(OWNER_PLAYER)) and
       (not FinalCardCompletesCanastas(DraggedCardIndex,slot)) then slot:=0;
    if slot>0 then        // Successfully added the card to a meld
    begin
      AddPlayerCardToMeld(DraggedCardIndex,slot);
      AddedToMeld:=TRUE;
    end
    else
    begin
      // Changed 11/02/2026 - No meld occurred; remove the provisional undo.
      if savedUndo and (meldUndoCount>0) then dec(meldUndoCount);
      // Could not add card; restore its higher position (except red threes)
      if (Cards[DraggedCardIndex].CardCode<>32) and (Cards[DraggedCardIndex].CardCode<>31) then
      begin
        if Cards[DraggedCardIndex].rect.y>DiscardPileHeight then Cards[DraggedCardIndex].y:=DiscardPileHeight;
      end;
    end;
  end;
  result:=AddedToMeld;
end;
               // Human player: add cards to melds
procedure TForm1.AddPlayerCardToMeld(i,PlayerMeldSlot: integer);
begin
  LastAddResult:=0;
  Cards[i].owner:=PlayerMeldSlot;
  // Clear hand-only lock metadata when adding a card to a meld.
  lockedHandCard[i]:=false;
  lockedGroupId[i]:=0;
  if Cards[i].SequenceFlag=1 then sort(Cards[i].owner);
  ArrangeAndScorePlayerMelds;
  LastAddResult:=1;
  RefreshAutomaticPass;
  // Completing the required canastas with the final card ends the hand.
  if (TurnDrawCounter=3) and (getcount(OWNER_PLAYER)=0) and
     HasGoingOutCanastas(OWNER_PLAYER) then
  begin
    PendingPassCard:=0;
    GoOutMenuVisible:=False;
    PlayerGoingOut:=True;
    PlayerGoesOut;
    Exit;
  end;
  if TurnDrawCounter<3 then
  begin
    ShowMessageByNumber(24);
    playsound('error_f.wav');
    PlayerGamePoints:=PlayerGamePoints-10;
    Inc(playerEarlyMeldPenalties,10);
  end;
end;


// Handle the human player discarding a card and advancing the turn.
procedure TForm1.PlayerDiscardsCard(CardIdx:integer);
var n:integer; goOutDetail:string;
begin
      // A discard (including a proposed PASS) is legal only after the draw phase.
      // Keep the card in hand and do not advance the turn when draws remain.
      if TurnDrawCounter<>3 then
      begin
        Cards[CardIdx].y:=210;
        playsound('error_f.wav');
        Exit;
      end;
      // Preview an illegal final discard without changing card ownership or the pile.
      if (getcount(OWNER_PLAYER)=1) and (not HasGoingOutCanastas(OWNER_PLAYER)) then
      begin
        PendingPassCard:=CardIdx;
        Cards[CardIdx].x:=120;
        Cards[CardIdx].y:=10;
        GoOutMenuVisible:=TRUE;
        sInfo:='Last card must be kept. Click PASS to end your turn.';
        Exit;
      end;
      // Test 30.5: close the PC inspection view as soon as the player discards.
      // End-hand review can still toggle the PC melds independently.
      if ShowPCMelds then
      begin
        ShowPCMelds:=FALSE;
        ArrangeAndScorePlayerMelds;
        ArrangeAndScorePCMelds(0);
      end;
      // Added 11/02/2026 - Pending opening melds are turn-local.
      // Discarding cancels uncommitted selections, points, and gold borders.
      ClearPendingMelds;
      // Added 11/02/2026 - No undo after discarding.
      ClearMeldUndo;
      pendingMeldButtonX:=0;
      pendingMeldButtonY:=0;
      hoverMeldCard:=0;
      MeldButtonRect.x:=0;
      MeldPopupShown:=FALSE;
      sInfo:='';
      // if DEBUG then AddText('Discard height: '+IntToStr(Cards[CardIdx].Rect.y),True);

      Cards[CardIdx].owner:=OWNER_DISCARD;
      CardIdx:=MoveCardToTop(CardIdx);

      // DiscardLabel.Caption:=IntToStr(GetCount(2))+' ['+IntToStr(RequiredPickupMatches)+']';
      RememberPlayerDiscard(Cards[CardIdx].CardCode);

      if (Cards[CardIdx].CardCode>400) then                      // Freeze the discard pile
      begin
        if (Cards[CardIdx].CardCode>400) then RequiredPickupMatches:=3;
        RotateCard(CardIdx);
      end;
      PositionDiscard(CardIdx);

      LastPlayerDiscardIndex:=CardIdx;
      GoOutMenuVisible:=FALSE;

      // Test 29: capture final-discard state, including eligibility.
      if getcount(OWNER_PLAYER)=0 then
      begin




        WriteStr(goOutDetail,FormatDateTime('yyyy-mm-dd hh:nn:ss',Now),
          ' | player final discard | hand=',getcount(OWNER_PLAYER),
          ' | pending=',getcount(7),
          ' | eligible=',BoolToStr(HasGoingOutCanastas(OWNER_PLAYER),True),
          ' | oldFlag=',BoolToStr(PlayerHasPureAndMixed,True),
          ' | discardType=',Cards[CardIdx].CardCode,
          ' | popup=',BoolToStr(MeldPopupShown,True));
        SambaWriteDiagnostic('Samba_GoOut_Diagnostics.log','PlayerDiscardsCard',goOutDetail);
      end;
      // Test 30: a legal last-card discard ends the hand immediately.
      // Do not advance to another PC turn or depend on a transient button.
      if (getcount(OWNER_PLAYER)=0) and (getcount(7)=0) and
         HasGoingOutCanastas(OWNER_PLAYER) and (not MeldPopupShown) then
      begin
        PlayerGoingOut:=TRUE;
        PlayerGoesOut;
        Exit;
      end;
      // When the discard leaves only black threes, keep control with the
      // human and offer GO OUT immediately.  Do not start another PC turn.
      if OnlyBlackThreesLeft(OWNER_PLAYER) and
         HasGoingOutCanastas(OWNER_PLAYER) then
      begin
        PlayerHasOnlyBlackThrees:=TRUE;
        sInfo:='Only black threes remain. Click GO OUT to finish.';
        Exit;
      end;
      if (PickupArrowX>=0) and ((PickupPageSize<PickupActiveCount) or PickupOverlay) then
        ArrangePlayerHand;
      PickupArrowX:=-1;
      PlayerHasTakenTurn:=true;
      TurnDrawCounter:=4;
      PlayPCTurn;
      TurnSavePending:=True;
end;

procedure TForm1.PlayerDrawsCard(CardIdx:integer);
begin
     TraceStockDraw('SpielerziehtKarte entry',CardIdx);
     FirstDrawCompleted:=TRUE;
      ShowDiscardPile:=FALSE;
      PlayerPilePickupPermission:=0;
      playsound('button2.wav');
      Cards[CardIdx].owner:=OWNER_PLAYER;

      if (anim) then  FlipCard(CardIdx);


       // ------------------- Red three drawn -------------------
      if (Cards[CardIdx].CardCode=31) or (Cards[CardIdx].CardCode=32) then
      begin
        ShowMessageByNumber(1);
        playsound('rote3.wav');
      end;
      UpdatePileCounts;
      TurnDrawCounter:=TurnDrawCounter+1;
      TraceStockDraw('SpielerziehtKarte after owner and counter',CardIdx);
      if (UseGerman) then sInfo:=inttostr(3-TurnDrawCounter)+' karten ziehen'
                                else sInfo:='draw '+inttostr(3-TurnDrawCounter)+' cards';
      if stockReplenishedNotice and (TurnDrawCounter<3) then
      begin
        if UseGerman then sInfo:='Stapel aufgefuellt - '+sInfo
                    else sInfo:='Stock replenished - '+sInfo;
      end;
      if TurnDrawCounter=3 then
      begin
        stockReplenishedNotice:=FALSE;
        ShowStockPile:=FALSE;
        ShowDiscardPile:=TRUE;
        if (UseGerman) then sInfo:='Karte ablegen'
                                else sInfo:='discard a card';
      end;
end;

// Handle the human player taking the discard pile.
procedure TForm1.PlayerPicksUpDiscardPile(CardIdx:integer);          // Human player takes the discard pile
var pos,itop,z,n,g,matchCount,openingPoints,pilePosition,naturals,wilds,jokers:integer;
    qualifyingHand:array[1..MAX] of boolean;
    selectedExtra:array[1..MAX] of boolean;
    isSequence:boolean;
begin
      // Clear temporary hover ownership; preserve right-clicked groups.
      for n:=1 to MAX do if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
      // Capture the matching cards in the original hand BEFORE transferring
      // the discard pile. Cards from the pile must not count as qualifying cards.
      for n:=1 to MAX do
        qualifyingHand[n]:=(Cards[n].owner=OWNER_PLAYER) and
          (not lockedHandCard[n]) and
          // A right-clicked opening group must remain intact. In particular,
          // a card matching the discard rank must NOT be stolen from its
          // selected sequence or rank group during pickup.
          (pendingMeldGroup[n]=0) and
          (CompareCardCodes(Cards[n].CardCode,Cards[CardIdx].CardCode)<9);
      // Validate the entire opening meld BEFORE changing a single card.
      // Only the top discard and cards in the pre-pickup hand count.
      matchCount:=0;
      openingPoints:=Cards[CardIdx].value;
      for n:=1 to MAX do
      begin
        selectedExtra[n]:=(pendingMeldGroup[n]>0) and
          // A deliberately right-clicked group may be locked. It is
          // explicitly selected, unlike automatic matching-card pickup.
          (Cards[n].owner=OWNER_PLAYER) and
          (not qualifyingHand[n]);
        if qualifyingHand[n] then
        begin
          inc(matchCount);
          inc(openingPoints,Cards[n].value);
        end;
        if selectedExtra[n] then inc(openingPoints,Cards[n].value);
      end;
      for g:=1 to pendingMeldCount do
      begin
    naturals:=0; wilds:=0; jokers:=0;
        for n:=1 to MAX do if selectedExtra[n] and (pendingMeldGroup[n]=g) then
      if Cards[n].CardCode>400 then
      begin
        Inc(wilds);
        if Cards[n].CardCode=500 then Inc(jokers);
      end else Inc(naturals);
        if ((naturals>0) and not RankWildsLegal(naturals,wilds)) or
       ((naturals=0) and (wilds>0) and (not ActiveWildCanastasAllowed or
        not PlayerWildMixLegal(wilds-jokers,jokers))) then
        begin
          sInfo:='Check wild cards in opening meld';
          Exit;
        end;
      end;
      if (matchCount<RequiredPickupMatches) or
         ((PlayerOpeningMinimum>15) and (openingPoints<PlayerOpeningMinimum)) then
      begin
        playsound('error_f.wav');
        sInfo:='Pickup needs '+inttostr(PlayerOpeningMinimum)+
          ' points; selected '+inttostr(openingPoints);
        exit;
      end;
      // Added 11/02/2026 - Pickup is a new action, not an undoable meld.
      ClearMeldUndo;
      PCPickupMinimum:=1; // Computer now responds immediately
      PilePickedUp:=true;  // Competition for the discard pile is finished
      PlayerPilePickupPermission:=0;
      RequiredPickupMatches:=2;
      // Changed 11/02/2026 - Stage discard-pile cards below the hand,
      // rather than fanning them across the rank used to buy the pile.
      PickupCount:=0; PickupPoints:=0; PickupArrowX:=-1;
      PickupPageStart:=1; PickupPageSize:=0;
      FillChar(PickupCardIDs,SizeOf(PickupCardIDs),0);
      FillChar(PickupCardOrder,SizeOf(PickupCardOrder),0);
      pilePosition:=0;
      pos:=10;
      itop:=display^.h-215; // Raise pickup fan to expose its rank/suit above melds.
      z:=0;
      Inc(PickupCount); Inc(PickupPoints,Cards[CardIdx].value);
      Cards[CardIdx].owner:=next5slot;
      for n:=MAX downto 1 do
      begin
        if Cards[n].owner=2 then
        begin
          // Changed 11/02/2026 - Compact row, wrapping large pickups.
          if pos+80>display^.w then begin
            pos:=10;
            itop:=itop-135;
          end;
          Inc(PickupCount); Inc(PickupPoints,Cards[n].value);
          Inc(pilePosition);
          if (Cards[n].physicalId>=1) and (Cards[n].physicalId<=MAX) then
          begin
            PickupCardIDs[Cards[n].physicalId]:=true;
            PickupCardOrder[Cards[n].physicalId]:=pilePosition;
          end;
          // A formerly discarded card must not regain its old hand-paint priority.
          handPaintOrder[n]:=0;
          if lastHandCardInFront=n then lastHandCardInFront:=0;
          Cards[n].owner:=3;
          Cards[n].y:=itop;
          Cards[n].x:=pos;
          Cards[n].Rect.y:=itop;
          Cards[n].Rect.x:=pos;
          pos:=pos+24;
          if Cards[n].IsRotated then RotateCard(n);
           // ------------------- Red three drawn -------------------
         if (Cards[n].CardCode=31) or (Cards[n].CardCode=32) then
         begin
           ShowMessageByNumber(1);
           playsound('rote3.wav');
         end;
        end;
      end;

      // Refresh the displayed pile counts after the last card has moved.
      UpdatePileCounts;
      playsound('packen.wav');
      // Meld ALL matching cards from the pre-pickup hand, not just two.
      // Example: four Tens plus the top discard Ten form a 50-point
      // opening meld. The two/three-card rule is a MINIMUM for eligibility.
      // The top discard was already assigned to next5slot above.
      for n:=1 to MAX do
      begin
        if qualifyingHand[n] then
        begin
          Cards[n].owner:=next5slot;
          inc(z);
        end;
      end;
      RecordPickupHistory('Player',CardIdx,next5slot,PickupCount);
      // Test 21: Do not sort here. Sorting swaps card records and used to
      // invalidate the index-based snapshot of selected opening groups.
      // Commit ALL groups before sorting any of their cards.
      next5slot:=next5slot+1;
      // Commit each previously selected opening group to its own meld slot.
      // Do not call CommitPlayerMeld here: pickup already owns the turn and has
      // validated the full pre-pickup transaction.
      for g:=1 to pendingMeldCount do
      begin
        z:=0;
        isSequence:=False;
        for n:=1 to MAX do
          if selectedExtra[n] and (pendingMeldGroup[n]=g) then
          begin
            Cards[n].owner:=next5slot;
            if Cards[n].SequenceFlag=1 then isSequence:=True;
            inc(z);
          end;
        if z>=3 then
        begin
          NormalizeRankWilds(next5slot);
          // The pickup itself was already reported. Describe only the extra group.
          if PlayerOpeningMinimum>15 then
          begin
            if not isSequence then AnnounceRankMeld('Player',next5slot,True)
            else if z=7 then RecordMessageHistory('Player opens with a Samba: '+SambaMeldDescription(next5slot))
            else RecordMessageHistory('Player opens with a sequence: '+SambaMeldDescription(next5slot));
          end;
          sort(next5slot);
          inc(next5slot);
        end;
      end;
      // Test 21: Now all cards have their intended owners; sorting is safe.
      // Each group is sorted separately without merging group membership.
      for g:=500 to next5slot-1 do
        if getcount(g)>1 then sort(g);
      ClearPendingMelds;
      hoverMeldCard:=0;
      // An opening pickup immediately melds its qualifying cards.
      OpeningState:=1;
      RecordOpeningPoints(OWNER_PLAYER);
      PlayerOpeningMinimum:=15;
      ArrangeAndScorePlayerMelds;
      LayoutPickupCards;
      TurnDrawCounter:=3;
      if (UseGerman) then sInfo:='Karte ablegen'
                                else sInfo:='discard a card';
      ShowStockPile:=FALSE;
      ShowDiscardPile:=TRUE;
      for n:=1 to MAX do PlayerDiscardedCards[n]:=0;
end;




// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(* Arrange melds and calculate scores. These routines also update card positions, play sounds and record completed canastas. *)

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


// -------------------- Arrange human melds and calculate points --------------------

// Arrange the human player's melds and calculate the player's score.
// Arrange the player's melds and calculate their score.
// Return value: calculated player points.
function TForm1.ArrangeAndScorePlayerMelds(FanSlot:integer):integer;
var iz,n,m,VerticalSpacing,HorizontalSpacing,CardSpacing,count,kp,RedThreePoints,RemainingHandValue,CalculatedPlayerPoints,idiv,meldWidth: integer;
    HandEnding,UseMixedMarker,bgjoker,IsSequenceMeld: boolean;
    meldOwners: array[0..MAX] of integer;
    meldKeys: array[0..MAX] of integer;
    meldCount, i, j, tmpOwner, tmpKey, FirstCardCode, rowIndex, rowCount,
    rowStep, rowBase, rowX, groupWidth, maxRight, higherRankCount, rankScan, seqSuit, seqLow, seqHigh, seqCards: integer;

begin
  HandEnding:=FALSE;
  if (PlayerGoingOut) or (PCGoingOut) then HandEnding:=TRUE;

  //if (HandEnding) then ShowMessageByNumber(26);

  // Test 15: The human melds are hidden while PC melds are shown.
  // Do not squeeze or push human melds into the hand area.
  idiv:=1;
  HorizontalSpacing:=0;
  VerticalSpacing:=180;
  DiscardPileHeight:=display^.h-VerticalSpacing-120;
  CalculatedPlayerPoints:=0;
  playerMeldCards:=0; playerCanastaBonus:=0; playerBlackThrees:=0;
  RedThreePoints:=0;
  FillChar(playerMeldBonusBySlot,SizeOf(playerMeldBonusBySlot),0);
  // Test 24: build a presentation order without changing owner IDs or scoring.
  // Incomplete melds first; within each category, sort by card rank.
  meldCount:=0;
  for m:=500 to next5slot do
    if getcount(m)>0 then
    begin
      FirstCardCode:=9999;
      for n:=1 to MAX do
        if (Cards[n].owner=m) and (Cards[n].CardCode<FirstCardCode) then
          FirstCardCode:=Cards[n].CardCode;
      meldOwners[meldCount]:=m;
      // Preserve the original bottom-row arrangement: incomplete melds
      // first. Among completed melds only, put taller Sambas ahead of
      // ordinary canastas when wrapping creates additional rows.
      meldKeys[meldCount]:=FirstCardCode;
      if getcount(m)>=7 then
      begin
        meldKeys[meldCount]:=100000+FirstCardCode;
        for n:=1 to MAX do
          if (Cards[n].owner=m) and (Cards[n].SequenceFlag=1) then
          begin
            meldKeys[meldCount]:=50000+FirstCardCode;
            Break;
          end;
      end;
      Inc(meldCount);
    end;
  for i:=0 to meldCount-1 do
    for j:=i+1 to meldCount-1 do
      if meldKeys[j]<meldKeys[i] then
      begin
        tmpKey:=meldKeys[i]; meldKeys[i]:=meldKeys[j]; meldKeys[j]:=tmpKey;
        tmpOwner:=meldOwners[i]; meldOwners[i]:=meldOwners[j]; meldOwners[j]:=tmpOwner;
      end;

  // Reserve 34 pixels per visible meld card so two-digit ranks remain readable.
  // Use the same pitch for preflight wrapping and final card placement.
  // Preflight the horizontal packing to choose a vertical row pitch.
  // All coordinates are recalculated on every Arrange Hand invocation.
  maxRight:=display^.w-16;
  rowCount:=1;
  rowX:=8;
  for i:=0 to meldCount-1 do
  begin
    count:=getcount(meldOwners[i]);
    if count<7 then groupWidth:=(count-1)*34+78
    else if (FanSlot>0) and (FanSlot<=MAX) and
            (Cards[FanSlot].owner=meldOwners[i]) then
      groupWidth:=(count-1)*34+78
    else groupWidth:=78;
    if (rowX>8) and (rowX+groupWidth>maxRight) then
    begin
      Inc(rowCount); rowX:=8;
    end;
    Inc(rowX,groupWidth+22);
  end;
  // Keep the uppermost meld below the hand (hand starts at y=190).
  // The lower rows cover lower portions of the upper rows, like a card fan.
  rowStep:=95;
  if rowCount>1 then
  begin
    if HandEnding and (rowCount<=3) then
    begin
      // End-hand meld rows: keep the lowest row above the toolbar while
      // placing upper-row bonus tags below the final-score buttons.
      // Two rows can spread farther apart; three use a smaller pitch.
      if rowCount=2 then rowStep:=115 else rowStep:=78;
    end
    else
    begin
      rowStep:=(display^.h-180-330) div (rowCount-1);
      if rowStep>95 then rowStep:=95;
      if rowStep<32 then rowStep:=32;
    end;
  end;
  rowBase:=display^.h-180;
  rowIndex:=0;
  rowX:=8;
  for i:=0 to meldCount-1 do
  begin
    m:=meldOwners[i];
    count:=getcount(m);
    if count<7 then groupWidth:=(count-1)*34+78
    else if (FanSlot>0) and (FanSlot<=MAX) and
            (Cards[FanSlot].owner=meldOwners[i]) then
      groupWidth:=(count-1)*34+78
    else groupWidth:=78;
    if (rowX>8) and (rowX+groupWidth>maxRight) then
    begin
      Inc(rowIndex); rowX:=8;
    end;
    HorizontalSpacing:=rowX;
    VerticalSpacing:=display^.h-(rowBase-rowIndex*rowStep);
    DiscardPileHeight:=display^.h-VerticalSpacing-120;
    UseMixedMarker:=FALSE;
    bgjoker:=FALSE;
    IsSequenceMeld:=FALSE;
    CardSpacing:=0;
    kp:=0;
    count:=getcount(m);
    // Recognize incomplete suit runs by their physical cards, including older
    // saved games whose sequence flags may be absent. Display only: do not
    // change owners, flags, card array order, or scoring.
    seqSuit:=-1; seqLow:=999; seqHigh:=-1; seqCards:=0;
    for rankScan:=1 to MAX do
      if Cards[rankScan].owner=m then
      begin
        if (Cards[rankScan].CardCode<40) or (Cards[rankScan].CardCode>144) then
          seqSuit:=-2
        else if seqSuit<>-2 then
        begin
          if seqSuit=-1 then seqSuit:=Cards[rankScan].CardCode mod 10
          else if seqSuit<>Cards[rankScan].CardCode mod 10 then seqSuit:=-2;
          if Cards[rankScan].CardCode div 10<seqLow then seqLow:=Cards[rankScan].CardCode div 10;
          if Cards[rankScan].CardCode div 10>seqHigh then seqHigh:=Cards[rankScan].CardCode div 10;
          Inc(seqCards);
        end;
      end;
    IsSequenceMeld:=(count<7) and (seqSuit>0) and (seqCards=count) and
              (seqHigh-seqLow+1=count);
    if count<7 then
      for rankScan:=1 to MAX do
        if (Cards[rankScan].owner=m) and (Cards[rankScan].SequenceFlag=1) then
          IsSequenceMeld:=TRUE;
    // Test 24: row selection was made in the packing preflight above.
      for iz:=1 to MAX do
      begin
        n:=iz;

        if Cards[n].owner=m then
        begin
          if (count>=7) and (seqSuit>0) and (seqCards=count) and
              (seqHigh-seqLow+1=count) then IsSequenceMeld:=TRUE;
          Cards[n].y:=(display^.h-VerticalSpacing-CardSpacing) div idiv;
          // 31.29: sequence melds are displayed high-to-low, matching
          // locked hand groups. Do not reorder the underlying card array:
          // the existing meld validation, scoring and insertion remain intact.
          if (count<7) and IsSequenceMeld then
          begin
            higherRankCount:=0;
            for rankScan:=1 to MAX do
              if (Cards[rankScan].owner=m) and
                 (Cards[rankScan].CardCode>Cards[n].CardCode) then
                Inc(higherRankCount);
            Cards[n].x:=rowX+34*higherRankCount;
          end
          else if (count>=7) and (FanSlot>0) and
                  (FanSlot<=MAX) and (Cards[FanSlot].owner=m) then
          begin
            // A completed Samba expands left-to-right from highest to lowest
            // rank. Other completed canastas retain their existing fan order.
            if Cards[n].SequenceFlag=1 then
            begin
              higherRankCount:=0;
              for rankScan:=1 to MAX do
                if (Cards[rankScan].owner=m) and
                   (Cards[rankScan].CardCode>Cards[n].CardCode) then
                  Inc(higherRankCount);
              Cards[n].x:=rowX+34*higherRankCount;
            end
            else
            begin
              Cards[n].x:=HorizontalSpacing;
              Inc(HorizontalSpacing,34);
            end;
          end
          else Cards[n].x:=HorizontalSpacing;

          // Count every melded card once, independently of the completion bonus.
          if Cards[n].CardCode>32 then begin
            CalculatedPlayerPoints:=CalculatedPlayerPoints+Cards[n].value;
            if (Cards[n].CardCode=33) or (Cards[n].CardCode=34) then
              Inc(playerBlackThrees,Cards[n].value)
            else Inc(playerMeldCards,Cards[n].value);
          end;
          if count<7 then   // Not yet a completed canasta (fewer than seven cards)
          begin
            HorizontalSpacing:=HorizontalSpacing+34; // Expose full two-digit ranks and match the reserved meld width
          end
          else
          begin
            CardSpacing:=CardSpacing+1;
            if (CountSlotWilds(m)>0) then //  Mixed canasta (contains wild cards)
            begin
              UseMixedMarker:=TRUE;
              kp:=MIXED_CANASTA_POINTS;
              // Award a newly completed meld once, not on every redraw.
              // The flag also controls the sound and completion counter.
              if siCanasta[m]=0 then
              begin
                playsound('canasta-unecht.wav');
                if not UseGerman then addtext('Player completes mixed canasta of '+CardName(Cards[n].CardCode,true)+'s');
                siCanasta[m]:=1;
                PlayerMixedCanastaCount:=PlayerMixedCanastaCount+1;
                sprite[5].Rect.x:=HorizontalSpacing;
                sprite[5].Rect.y:=display^.h-VerticalSpacing;
              end;
            end
            else
            begin               // No ordinary jokers in this meld: natural canasta or special wild-card canasta
              if IsSequenceMeld then CardSpacing:=CardSpacing+3; // Compact completed Samba; retain visible end cards
              kp:=PURE_CANASTA_POINTS;                           // Canasta bonus points
              if (Cards[n].CardCode>140) and (Cards[n].CardCode<145) then kp:=ACE_CANASTA_POINTS;
              if Cards[n].CardCode>400 then
              begin
                kp:=TWOS_CANASTA_POINTS;
                PlayerCollectingTwos:=FALSE;
              end;
              if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) and
                 (CountMixedWildJokers(m)>0) then            // Mixed wild-card canasta
                 begin
                   kp:=MIXED_WILD_CANASTA_POINTS;
                   UseMixedMarker:=TRUE;
                   bgjoker:=TRUE;
                 end;
              if Cards[n].CardCode=500 then
              begin
                kp:=PURE_JOKER_CANASTA_POINTS;
                PlayerCollectingJokers:=FALSE;
              end;
              if (Cards[n].CardCode=500) and
                 (CountMixedWildTwos(m)>0) then            // Mixed wild-card canasta
                 begin
                   kp:=MIXED_WILD_CANASTA_POINTS;
                   UseMixedMarker:=TRUE;
                   bgjoker:=TRUE;
                 end;
              if IsSequenceMeld then kp:=SAMBA_POINTS;
              if siCanasta[m]=0 then
              begin
                if kp=PURE_CANASTA_POINTS then playsound('canasta-echt.wav');
                if kp=MIXED_WILD_CANASTA_POINTS then playsound('canasta-unecht.wav');
                if kp=ACE_CANASTA_POINTS then playsound('asscanasta.wav');
                if kp=TWOS_CANASTA_POINTS then playsound('zweiercanasta.wav');
                if kp=PURE_JOKER_CANASTA_POINTS then playsound('jokercanasta.wav');
                if kp=SAMBA_POINTS then playsound('sambacanasta.wav');
                if not UseGerman then
                  if kp=SAMBA_POINTS then addtext('Player completes Samba '+SambaMeldDescription(m))
                  else if kp=MIXED_WILD_CANASTA_POINTS then addtext('Player completes mixed wild canasta')
                  else if Cards[n].CardCode>400 then addtext('Player completes pure wild canasta of '+CardName(Cards[n].CardCode,true)+'s')
                  else addtext('Player completes pure canasta of '+CardName(Cards[n].CardCode,true)+'s');
                siCanasta[m]:=1;
                if kp=MIXED_WILD_CANASTA_POINTS then
                begin
                  PlayerMixedCanastaCount:=PlayerMixedCanastaCount+1;
                  sprite[5].Rect.x:=HorizontalSpacing;
                  sprite[5].Rect.y:=display^.h-VerticalSpacing;
                end
                else
                begin
                  PlayerPureCanastaCount:=PlayerPureCanastaCount+1;
                  sprite[4].Rect.x:=HorizontalSpacing;
                  sprite[4].Rect.y:=display^.h-VerticalSpacing;
                end;
              end;
            end;
          end; // Seven or more cards in this meld
          if (Cards[n].CardCode=31) or (Cards[n].CardCode=32) then RedThreePoints:= RedThreePoints+100;
        end;
      end; // End of the scan through all cards

    // Completed Samba hover: display the sequence as a horizontal fan,
    // highest rank at left, with every card aligned at the same height.
    // The compact vertical fan is restored when the pointer leaves.
    if (count>=7) and IsSequenceMeld and (FanSlot>0) and
       (FanSlot<=MAX) and (Cards[FanSlot].owner=m) then
      for rankScan:=1 to MAX do
        if Cards[rankScan].owner=m then
        begin
          Cards[rankScan].y:=display^.h-VerticalSpacing;
          Cards[rankScan].Rect.y:=Cards[rankScan].y;
        end;

    // 31.30: On a completed Samba, expose the highest card's corner
    // above the existing vertical fan.  Leave all other cards and their
    // established stacking positions unchanged.
    if (count>=7) and IsSequenceMeld and
       ((FanSlot<=0) or (Cards[FanSlot].owner<>m)) then
    begin
      higherRankCount:=0;
      for rankScan:=1 to MAX do
        if (Cards[rankScan].owner=m) and
           ((higherRankCount=0) or
            (Cards[rankScan].CardCode>Cards[higherRankCount].CardCode)) then
          higherRankCount:=rankScan;
      if higherRankCount>0 then
        Dec(Cards[higherRankCount].y,18);
      // Match the PC collapsed Samba: expose the low endpoint as well.
      j:=0;
      for rankScan:=1 to MAX do
        if (Cards[rankScan].owner=m) and
           ((j=0) or (Cards[rankScan].CardCode<Cards[j].CardCode)) then
          j:=rankScan;
      if (j>0) and (j<>higherRankCount) then
        Inc(Cards[j].y,28);
    end;

    // Keep SDL drawing rectangles synchronized with the normalized meld
    // coordinates. Incomplete melds do not pass through ArrangeMixedCanastaTop or
    // ArrangePureCanastaTop, so their Rect values could otherwise remain stale
    // after loading or rearranging, causing irregular visible spacing.
    for rankScan:=1 to MAX do
      if Cards[rankScan].owner=m then
      begin
        Cards[rankScan].Rect.x:=Cards[rankScan].x;
        Cards[rankScan].Rect.y:=Cards[rankScan].y;
      end;

    // Stage 9: Detect an incomplete run from its visible rank pattern, not
    // solely from saved sequence flags. Ordinary rank melds contain repeated
    // ranks, so only a distinct-rank same-suit group is reordered.
    if (count>=3) and (count<7) then
    begin
      seqSuit:=-1; seqCards:=0; IsSequenceMeld:=TRUE;
      for rankScan:=1 to MAX do
        if Cards[rankScan].owner=m then
        begin
          if (Cards[rankScan].CardCode<41) or (Cards[rankScan].CardCode>144) then
            IsSequenceMeld:=FALSE
          else
          begin
            if seqSuit=-1 then seqSuit:=Cards[rankScan].CardCode mod 10
            else if seqSuit<>Cards[rankScan].CardCode mod 10 then IsSequenceMeld:=FALSE;
            for j:=1 to MAX do
              if (j<>rankScan) and (Cards[j].owner=m) and
                 (Cards[j].CardCode div 10=Cards[rankScan].CardCode div 10) then
                IsSequenceMeld:=FALSE;
            Inc(seqCards);
          end;
        end;
      if IsSequenceMeld and (seqCards=count) then
        for rankScan:=1 to MAX do
          if Cards[rankScan].owner=m then
          begin
            higherRankCount:=0;
            for j:=1 to MAX do
              if (Cards[j].owner=m) and
                 (Cards[j].CardCode div 10>Cards[rankScan].CardCode div 10) then
                Inc(higherRankCount);
            Cards[rankScan].x:=rowX+34*higherRankCount;
            Cards[rankScan].Rect.x:=Cards[rankScan].x;
          end;
    end;

    // Stage 5: Incomplete melds must have one unique 34-pixel slot per card.
    // Rebuild from owner membership after all meld-specific positioning,
    // independent of saved coordinates or prior card paint order. Completed
    // canastas and Samba sequences retain their special stacking layout.
    if (count<7) and (not IsSequenceMeld) then
    begin
      j:=0;
      for rankScan:=1 to MAX do
        if Cards[rankScan].owner=m then
        begin
          Cards[rankScan].x:=rowX+34*j;
          Cards[rankScan].Rect.x:=Cards[rankScan].x;
          Cards[rankScan].Rect.y:=Cards[rankScan].y;
          Inc(j);
        end;
    end;

    rowX:=rowX+groupWidth+22; // Half the former inter-meld gap; packing and placement agree.
    playerMeldBonusBySlot[m]:=kp;
    Inc(playerCanastaBonus,kp);
    CalculatedPlayerPoints:=CalculatedPlayerPoints+kp;// Canasta bonus points

    if (IsSequenceMeld=FALSE) and (count>=7) and (m>500) and (UseMixedMarker) then ArrangeMixedCanastaTop(m);
    if (IsSequenceMeld=FALSE) and (count>=7) and (m>500) and (UseMixedMarker=FALSE) then ArrangePureCanastaTop(m);
    // Test 20: do not overwrite the chosen mixed-wild top card.
  end;  // End of the loop through meld slots

  // Determine whether the human player has the required combination:
  // at least one natural and one mixed canasta, or two natural canastas.
  // TODO (rules): This does not explicitly allow two mixed canastas.
  // Review before implementing the agreed two-canasta requirement.
  // Test 27: Dahlke requires BOTH types, regardless of how many pure melds exist.
  PlayerHasPureAndMixed:=(PlayerPureCanastaCount>0) and
                           (PlayerMixedCanastaCount>0);

  // Final row only. rowX is the first free column after packing all melds.
  // Keep a completed stack and its tag together when the buttons intervene.
  if HandEnding or StockExhausted then
    for i:=0 to meldCount-1 do begin
      m:=meldOwners[i];
      if (playerMeldBonusBySlot[m]<=0) or (getcount(m)<7) or
         ((FanSlot>0) and (FanSlot<=MAX) and (Cards[FanSlot].owner=m)) then Continue;
      j:=Display^.h;
      tmpKey:=0;
      for n:=1 to MAX do if Cards[n].owner=m then begin
        if Cards[n].Rect.y<j then j:=Cards[n].Rect.y;
        tmpKey:=Cards[n].Rect.x;
      end;
      if (j-31>=378) or (j-3<=342) or (tmpKey>=Display^.w div 4+375)
         or (tmpKey+78<=Display^.w div 4+75) or
         (Abs(j-(rowBase-rowIndex*rowStep))>48) then Continue;
      if rowX<Display^.w div 4+381 then rowX:=Display^.w div 4+381;
      if rowX+78<=maxRight then begin
        for n:=1 to MAX do if Cards[n].owner=m then begin
          Cards[n].x:=rowX;
          Cards[n].Rect.x:=rowX;
        end;
        Inc(rowX,100);
      end else begin
        // No free column. Keep the tag below the buttons in its own column.
        for n:=1 to MAX do if Cards[n].owner=m then begin
          Inc(Cards[n].y,413-j);
          Cards[n].Rect.y:=Cards[n].y;
        end;
      end;
    end;

  // Total the card values still held in the player's hand.
  // Hand-owner codes: human = 3; computer = 4.
  RemainingHandValue:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=3 then RemainingHandValue:=RemainingHandValue+Cards[n].value;
  end;

  // The human went out: award going-out and red-three bonuses.
  // Award the six-red-three bonus to either qualifying player, regardless of who ends the hand.
  if (RedThreePoints=600) and (PlayerHasPureAndMixed or PlayerGoingOut) then RedThreePoints:=1000;
  if (PlayerGoingOut) then // Went out: calculate final points
  begin
    CalculatedPlayerPoints:=CalculatedPlayerPoints+GOING_OUT_BONUS;// 300-point bonus for going out
    CalculatedPlayerPoints:=CalculatedPlayerPoints+RedThreePoints;
  end;
                       // Computer went out or the stock is exhausted
  if (PCGoingOut) or (StockExhausted) then
  begin
    if (PlayerHasPureAndMixed) then CalculatedPlayerPoints:=CalculatedPlayerPoints+RedThreePoints // Add red-three points if the required canastas are complete
                              else CalculatedPlayerPoints:=CalculatedPlayerPoints-RedThreePoints;  // Otherwise subtract red-three points

    CalculatedPlayerPoints:=CalculatedPlayerPoints-RemainingHandValue; // Subtract the value of cards left in hand
  end;

  // Show early-meld fines in this hand without deducting them twice from Game.
  PlayerHandScore:=CalculatedPlayerPoints-playerEarlyMeldPenalties;
  if (PlayerHasPureAndMixed=FALSE) and (not PlayerGoingOut) then RedThreePoints:=RedThreePoints*-1;
  PlayerRedThreeScore:=RedThreePoints;
  PlayerRemainingHandPoints:=RemainingHandValue;

  Result:=CalculatedPlayerPoints;
end;


// -------------------- Arrange computer melds and calculate points --------------------

// Arrange the computer's melds and calculate the computer's score.
// Arrange the PC's melds and calculate its score.
// FanSlot controls spacing when one meld is fanned out.
// Return value: calculated computer points.

function TForm1.ArrangeAndScorePCMelds(FanSlot:integer):integer;
const PCFanStep = 48; // Expose the full rank and suit of each fanned card.
var iz,n,m,VerticalSpacing,HorizontalSpacing,CardSpacing,count,kp,RedThreePoints,RemainingHandValue,CalculatedPCPoints,FanSpacing,MeldOffset,meldWidth: integer;
    HandEnding,UseMixedMarker,bgJoker,IsSequenceMeld: boolean;
    meldOwners: array[0..MAX] of integer;
    meldKeys: array[0..MAX] of integer;
    meldCount, idx, j, tmpOwner, tmpKey, FirstCardCode: integer;
    rowCount, rowIndex, rowX, rowStep, rowBase, groupWidth, maxRight: integer;
    topLimit, bottomLimit, availableHeight, handBottom, scan: integer;
    higherRankCount, rankScan, rightEdge, shiftLeft, topCard, bottomCard, seqSuit, seqLow, seqHigh, seqCards: integer;

// Stage 18 diagnostic: append to a log outside Messages.
// Never modify card positions or game state.
procedure TracePCStack16(const phase:string; mouseX,mouseY,hoverIndex:integer);
var report,line:string; slot,c,first,low,n,ct:integer;
begin
  if not TraceLayoutDetails or not ShowPCMelds then Exit;
  try









      c:=0; if (hoverIndex>=1) and (hoverIndex<=MAX) then c:=Cards[hoverIndex].owner;
      WriteStr(report,FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz',Now),' ',phase,
        ' mouse=',mouseX,',',mouseY,' hover=',hoverIndex,
        ' hoverOwner=',c);
      for slot:=600 to next6slot do
        if getcount(slot)>0 then
        begin
          first:=0;low:=0;ct:=0;
          for n:=1 to MAX do if Cards[n].owner=slot then
          begin
            Inc(ct);
            if (first=0) or (Cards[n].CardCode>Cards[first].CardCode) then first:=n;
            if (low=0) or (Cards[n].CardCode<Cards[low].CardCode) then low:=n;
          end;
          if first>0 then
          begin
            WriteStr(line,'  slot=',slot,' count=',ct,' first=',first,
              ' seq=',Cards[first].SequenceFlag,' typ=',Cards[first].CardCode,
              ' pos=',Cards[first].x,',',Cards[first].y,
              ' rect=',Cards[first].Rect.x,',',Cards[first].Rect.y,
              ' size=',Cards[first].Rect.w,',',Cards[first].Rect.h,
              ' low=',low,' lowpos=',Cards[low].x,',',Cards[low].y);
            report:=report+LineEnding+line;
          end;
        end;
    SambaWriteDiagnostic('Samba_PC_Samba_v38_19.log','TracePCStack16',report);
  except
    // Never interrupt the game for a diagnostic write failure.
  end;
end;


// Plan the collapsed PC melds in clear felt, using the actual player-card
// rectangles rather than a single hand-bottom line. Only presentation
// coordinates are changed; the existing completion/scoring pass is retained.
procedure PlaceVisiblePCMelds;
const
  CardW=78; CardH=120; Side=8; Grid=4;
  MaxObstacles=MAX+8; HeaderStep=34;
type
  TIntList=array[0..MAX] of integer;
  TBound=record x,y,w,h:integer; end;
var
  gx,gy,gw,gh,gn,gPitch,gDepth,gTag,order:TIntList;
  gSamba,gPlaced:array[0..MAX] of boolean;
  obstacles:array[1..MaxObstacles] of TBound;
  members:array[1..MAX] of integer;
  obstacleCount,fieldTop,fieldBottom,attempt,pass,g,h,q,t,c,px,py,
  ow,oh,step,depth,memberCount,a,b,tmp,hoverOwner,fanX,fanY:integer;
  finalView,ok,found,anyOverlap,allowOverlap,runValid:boolean;
  runSuit,runLow,runHigh,r,laneLeft,laneRight,fanWidth,offsetY,testY,pitch:integer;

  procedure AddObstacle(xx,yy,ww,hh:integer);
  begin
    if (xx+ww<=Side) or (xx>=display^.w-Side) or
       (yy+hh<=fieldTop) or (yy>=fieldBottom) then Exit;
    if obstacleCount>=MaxObstacles then Exit;
    Inc(obstacleCount);
    with obstacles[obstacleCount] do begin x:=xx; y:=yy; w:=ww; h:=hh; end;
  end;

  // Skip directly past the right edge of a blocking rectangle.
  function ClearAt(xx,yy,ww,hh,groupIndex,gap:integer; out nextX:integer):boolean;
  var i:integer;
  begin
    nextX:=xx+Grid;
    for i:=1 to obstacleCount do
      with obstacles[i] do
        if (xx<x+w+gap) and (xx+ww+gap>x) and
           (yy<y+h+gap) and (yy+hh+gap>y) then
        begin nextX:=x+w+gap; Exit(False); end;
    for i:=0 to meldCount-1 do
      if gPlaced[i] then
        if (xx<gx[i]+gw[i]+gap) and (xx+ww+gap>gx[i]) and
           (yy<gy[i]+gh[i]+gap) and (yy+hh+gap>gy[i]) then
        begin
          // Only regular completed canastas may overlap in the last
          // active-hand pass, vertically, with a full rank/suit header.
          // No incomplete meld or Samba is ever overlapped by this plan.
          if allowOverlap and (gn[i]>=7) and not gSamba[i] and
             (gn[groupIndex]>=7) and not gSamba[groupIndex] and
             (xx=gx[i]) and (Abs(yy-gy[i])>=48) then Continue;
          nextX:=gx[i]+gw[i]+gap; Exit(False);
        end;
    Result:=True;
  end;

  function FindSpace(groupIndex,ww,hh,gap:integer; out xx,yy:integer):boolean;
  var sx,sy,nextX,rowTop,i:integer;
  begin
    // Within each category read left to right, then up a row.
    // A later, narrower group must not backfill an earlier gap.
    sy:=fieldBottom-hh;
    if (attempt<6) and (groupIndex>0) then
      sy:=gy[groupIndex-1]+gh[groupIndex-1]-hh;
    while sy>=fieldTop do
    begin
      sx:=Side;
      if (attempt<6) and (groupIndex>0) and
         (sy+hh=gy[groupIndex-1]+gh[groupIndex-1]) then
        sx:=gx[groupIndex-1]+gw[groupIndex-1]+gap;
      while sx+ww<=display^.w-Side do
      begin
        if ClearAt(sx,sy,ww,hh,groupIndex,gap,nextX) then
        begin xx:=sx; yy:=sy; Exit(True); end;
        if nextX<=sx then Inc(sx,Grid) else sx:=nextX;
      end;
      // Start a new row above the tallest group, including bonus tags.
      // Stepping upward by a few pixels can put a later rank on the left
      // while its face is still beside the previous group.
      if (attempt<6) and (groupIndex>0) and
         (sy+hh=gy[groupIndex-1]+gh[groupIndex-1]) then
      begin
        rowTop:=gy[groupIndex-1];
        for i:=0 to groupIndex-2 do
          if (gy[i]+gh[i]=sy+hh) and (gy[i]<rowTop) then rowTop:=gy[i];
        sy:=rowTop-gap-hh;
      end
      else Dec(sy,Grid);
    end;
    Result:=False;
  end;

  // When the anchor is boxed in, look for a wider row elsewhere.
  // Free space starts at the field edge or just below a hand obstacle.
  procedure FindRemoteFan;
  var row,i,xx,yy,limit,jump,spacing,startX,distance,bestDistance:integer;
  begin
    bestDistance:=0; // Prefer the anchored fan on equal spacing.
    for row:=0 to obstacleCount do begin
      if row=0 then yy:=fieldTop
      else yy:=obstacles[row].y+obstacles[row].h;
      if (yy<fieldTop) or (yy+gTag[g]+CardH>fieldBottom) then Continue;
      xx:=Side;
      while xx+CardW<=display^.w-Side do begin
        limit:=display^.w-Side;
        jump:=limit;
        for i:=1 to obstacleCount do
          with obstacles[i] do
            if (yy<y+h) and (yy+gTag[g]+CardH>y) and (x+w>xx) and (x<limit) then
            begin limit:=x; jump:=x+w; end;
        spacing:=(limit-xx-CardW) div (memberCount-1);
        if spacing>PCFanStep then spacing:=PCFanStep;
        if (spacing>=c) and (spacing>0) then begin
          startX:=px;
          if startX>limit-CardW-spacing*(memberCount-1) then
            startX:=limit-CardW-spacing*(memberCount-1);
          if startX<xx then startX:=xx;
          distance:=Abs(startX-px)+Abs(yy+gTag[g]-py);
          if (spacing>c) or (distance<bestDistance) then begin
            c:=spacing; fanX:=startX; fanY:=yy+gTag[g]; bestDistance:=distance;
          end;
        end;
        xx:=jump;
      end;
    end;
  end;

  procedure SetCard(cardIndex,xx,yy:integer);
  begin
    Cards[cardIndex].x:=xx; Cards[cardIndex].y:=yy;
    Cards[cardIndex].Rect.x:=xx; Cards[cardIndex].Rect.y:=yy;
    if Cards[cardIndex].iFront<>nil then
    begin
      Cards[cardIndex].Rect.w:=Cards[cardIndex].iFront^.w;
      Cards[cardIndex].Rect.h:=Cards[cardIndex].iFront^.h;
    end;
  end;

  procedure SortSequence;
  var i,j,z:integer;
  begin
    for i:=1 to memberCount-1 do
      for j:=i+1 to memberCount do
        if Cards[members[j]].CardCode>Cards[members[i]].CardCode then
        begin z:=members[i]; members[i]:=members[j]; members[j]:=z; end;
  end;

begin
  PCFanAnchorRect.w:=0; PCFanAnchorRect.h:=0;
  if not ShowPCMelds or (meldCount=0) or endHandReviewActive or endHandViewActive then Exit;
  finalView:=HandEnding or StockExhausted or bDisplayPoints;
  fieldTop:=190; fieldBottom:=display^.h-60;
  // The score panel occupies the upper center; its side regions can
  // still accommodate melds at the end of a hand.
  if fieldBottom-fieldTop<CardH then Exit;
  obstacleCount:=0;
  if not HandEnding and not (StockExhausted and not stockEndAwaitingConfirm) then
  begin
    for q:=1 to MAX do
      if (Cards[q].owner=OWNER_PLAYER) or (Cards[q].owner=7) then
        AddObstacle(Cards[q].Rect.x,Cards[q].Rect.y,CardW,CardH);
    if (PickupArrowX>=0) and (PickupCount>0) then
      AddObstacle(PickupArrowX,PickupArrowY,225,60);
  end;
  if finalView then
  begin
    AddObstacle(display^.w div 4-12,46,448,283);
    AddObstacle(display^.w div 4+75,342,300,36);
    AddObstacle(display^.w-284,190,276,115);
  end;
  hoverOwner:=0;
  if (FanSlot>=1) and (FanSlot<=MAX) then
    hoverOwner:=Cards[FanSlot].owner;
  for g:=0 to meldCount-1 do
  begin
    gn[g]:=getcount(meldOwners[g]); gSamba[g]:=False;
    for q:=1 to MAX do
      if (Cards[q].owner=meldOwners[g]) and (Cards[q].SequenceFlag=1) then
        gSamba[g]:=True;
    // Older saves may lack sequence flags for an incomplete natural run.
    if (not gSamba[g]) and (gn[g]>=3) and (gn[g]<7) then
    begin
      runSuit:=0; runLow:=15; runHigh:=0; runValid:=True;
      for q:=1 to MAX do if Cards[q].owner=meldOwners[g] then
      begin
        r:=Cards[q].CardCode div 10;
        if (Cards[q].CardCode<41) or (Cards[q].CardCode>144) then runValid:=False;
        if runSuit=0 then runSuit:=Cards[q].CardCode mod 10
        else if runSuit<>Cards[q].CardCode mod 10 then runValid:=False;
        if r<runLow then runLow:=r;
        if r>runHigh then runHigh:=r;
        for t:=q+1 to MAX do
          if (Cards[t].owner=meldOwners[g]) and (Cards[t].CardCode div 10=r) then runValid:=False;
      end;
      gSamba[g]:=runValid and (runHigh-runLow+1=gn[g]);
    end;
    gTag[g]:=0;
    if (HandEnding or (StockExhausted and not stockEndAwaitingConfirm)) and
       ((gn[g]>=7) or (meldOwners[g]=600)) then gTag[g]:=31;
  end;
  ok:=False;
  // Keep full corners visible. Try tighter gaps before changing the
  // fan pitch, then plan whole groups as columns before placing them.
  // Exhaust the rank-ordered plans before repacking for space.
  for attempt:=0 to 19 do
  begin
    if attempt<6 then pass:=attempt*2 else pass:=attempt-6;
    allowOverlap:=(pass>=12) and not finalView;
    if (pass>=12) and finalView then Break;
    FillChar(gPlaced,SizeOf(gPlaced),0);
    for g:=0 to meldCount-1 do
    begin
      order[g]:=g;
      if pass<6 then gPitch[g]:=PCFanStep else gPitch[g]:=42;
      gDepth[g]:=1;
      gw[g]:=CardW;
      gh[g]:=CardH+gTag[g];
      if gn[g]<7 then
      begin
        if pass>=10 then gDepth[g]:=gn[g]
        else if pass>=8 then gDepth[g]:=(gn[g]+1) div 2;
        Inc(gw[g],((gn[g]-1) div gDepth[g])*gPitch[g]);
        Inc(gh[g],(gDepth[g]-1)*HeaderStep);
      end
      else if gSamba[g] then Inc(gh[g],55);
    end;
    if (attempt>=6) and (pass mod 2=0) then
      for a:=0 to meldCount-2 do
        for b:=a+1 to meldCount-1 do
          if gw[order[b]]*gh[order[b]]>gw[order[a]]*gh[order[a]] then
          begin tmp:=order[a]; order[a]:=order[b]; order[b]:=tmp; end;
    if pass<2 then step:=10 else if pass<6 then step:=4 else if pass=10 then step:=2 else step:=3;
    ok:=True;
    for h:=0 to meldCount-1 do
    begin
      g:=order[h];
      found:=FindSpace(g,gw[g],gh[g],step,px,py);
      // A different column depth can fit around a second hand row.
      if not found and (pass>=4) and (gn[g]<7) then
        for depth:=1 to gn[g] do
        begin
          ow:=CardW+((gn[g]-1) div depth)*gPitch[g];
          oh:=CardH+(depth-1)*HeaderStep+gTag[g];
          if FindSpace(g,ow,oh,step,px,py) then
          begin
            gw[g]:=ow; gh[g]:=oh; gDepth[g]:=depth;
            found:=True; Break;
          end;
        end;
      if not found then begin ok:=False; Break; end;
      gx[g]:=px; gy[g]:=py; gPlaced[g]:=True;
    end;
    if ok then Break;
  end;
  // Extreme congestion: retain the existing display rather than hide
  // any cards or move the player's hand. Record it for later diagnosis.
  if not ok then
  begin TracePCStack16('FREE SPACE fallback: no complete plan',-1,-1,FanSlot); Exit; end;
  anyOverlap:=False;
  for g:=0 to meldCount-1 do
    for h:=g+1 to meldCount-1 do
      if (gx[g]<gx[h]+gw[h]) and (gx[g]+gw[g]>gx[h]) and
         (gy[g]<gy[h]+gh[h]) and (gy[g]+gh[g]>gy[h]) then anyOverlap:=True;
  for g:=0 to meldCount-1 do
  begin
    memberCount:=0;
    for q:=1 to MAX do if Cards[q].owner=meldOwners[g] then
    begin Inc(memberCount); members[memberCount]:=q; end;
    // Descending rank order for both completed and incomplete Sambas.
    if gSamba[g] then SortSequence;
    px:=gx[g]; py:=gy[g]+gTag[g];
    if gn[g]<7 then
      for q:=1 to memberCount do
        SetCard(members[q],px+((q-1) div gDepth[g])*gPitch[g],
          py+((q-1) mod gDepth[g])*HeaderStep)
    else if gSamba[g] then
      for q:=1 to memberCount do
      begin
        if q=1 then t:=0
        else if q=memberCount then t:=55
        else t:=30+(q-2)*5;
        SetCard(members[q],px,py+t);
      end
    else
      for q:=1 to memberCount do SetCard(members[q],px,py);
    // Keep the original hover target active even when the expanded
    // cards need a separate row. Other groups retain their positions.
    if (hoverOwner=meldOwners[g]) and (gn[g]>=7) then
    begin
      PCFanAnchorRect.x:=px; PCFanAnchorRect.y:=py;
      PCFanAnchorRect.w:=CardW; PCFanAnchorRect.h:=gh[g]-gTag[g];
      // Expand within the clear interval containing the anchor. Other
      // PC groups may be covered temporarily, never the hand or controls.
      c:=0; fanX:=px; fanY:=py;
      // Try nearby rows that still intersect the original anchor.
      for offsetY:=0 to 2*((CardH-Grid) div Grid) do
      begin
        if Odd(offsetY) then testY:=py+((offsetY+1) div 2)*Grid
        else testY:=py-(offsetY div 2)*Grid;
        if (testY-gTag[g]<fieldTop) or (testY+CardH>fieldBottom) then Continue;
        laneLeft:=Side; laneRight:=display^.w-Side;
        for t:=1 to obstacleCount do
          with obstacles[t] do
            if (testY-gTag[g]<y+h) and (testY+CardH>y) then
            begin
              if x+w<=px then begin if x+w>laneLeft then laneLeft:=x+w; end
              else if x>=px+CardW then begin if x<laneRight then laneRight:=x; end
              else begin laneRight:=laneLeft; Break; end;
            end;
        pitch:=(laneRight-laneLeft-CardW) div (memberCount-1);
        if pitch<=c then Continue;
        c:=pitch; if c>PCFanStep then c:=PCFanStep;
        fanWidth:=CardW+(memberCount-1)*c;
        fanX:=px; fanY:=testY;
        if fanX+fanWidth>laneRight then fanX:=laneRight-fanWidth;
        if c=PCFanStep then Break;
      end;
      if c<PCFanStep then FindRemoteFan;
      if c=0 then Continue;
      for q:=1 to memberCount do SetCard(members[q],fanX+(q-1)*c,fanY);
    end;
  end;
  TracePCStack16('FREE SPACE packed pass='+IntToStr(pass)+
    ' rankOrder='+BoolToStr(attempt<6,True)+
    ' overlap='+BoolToStr(anyOverlap,True),-1,-1,FanSlot);
end;



begin
  HandEnding:=FALSE;

  if (PlayerGoingOut) or (PCGoingOut) then HandEnding:=TRUE;

  HorizontalSpacing:=0;
  if (ShowPCMelds) then MeldOffset:=0 else MeldOffset:=display^.w;
  VerticalSpacing:=180; // Actual row positions are calculated after sorting.
  CalculatedPCPoints:=0;
  pcMeldCards:=0; pcCanastaBonus:=0; pcBlackThrees:=0;
  RedThreePoints:=0;
  FillChar(pcMeldBonusBySlot,SizeOf(pcMeldBonusBySlot),0);
  // Test 25: presentation-only sort. Owner IDs and scoring remain unchanged.
  // Incomplete melds first, then completed canastas; rank within each group.
  meldCount:=0;
  for m:=600 to next6slot do
    if getcount(m)>0 then
    begin
      FirstCardCode:=9999;
      for n:=1 to MAX do
        if (Cards[n].owner=m) and (Cards[n].CardCode<FirstCardCode) then
          FirstCardCode:=Cards[n].CardCode;
      meldOwners[meldCount]:=m;
      // Keep red threes in their reserved leftmost area and preserve
      // incomplete meld order. Prioritize Sambas only among completed melds.
      if (FirstCardCode=31) or (FirstCardCode=32) then meldKeys[meldCount]:=FirstCardCode-10000
      else if getcount(m)>=7 then
      begin
        meldKeys[meldCount]:=100000+FirstCardCode;
        for n:=1 to MAX do
          if (Cards[n].owner=m) and (Cards[n].SequenceFlag=1) then
          begin
            meldKeys[meldCount]:=50000+FirstCardCode;
            Break;
          end;
      end
      else meldKeys[meldCount]:=FirstCardCode;
      Inc(meldCount);
    end;
  for idx:=0 to meldCount-1 do
    for j:=idx+1 to meldCount-1 do
      if meldKeys[j]<meldKeys[idx] then
      begin
        tmpKey:=meldKeys[idx]; meldKeys[idx]:=meldKeys[j]; meldKeys[j]:=tmpKey;
        tmpOwner:=meldOwners[idx]; meldOwners[idx]:=meldOwners[j]; meldOwners[j]:=tmpOwner;
      end;
  // Test 30.4: use the same bottom-up presentation plan as the player.
  // Red threes, incomplete melds by rank, then completed canastas.
  // This changes display coordinates only, never owners or scoring.
  maxRight:=display^.w-16;
  rowCount:=1; rowX:=8;
  for idx:=0 to meldCount-1 do
  begin
    count:=getcount(meldOwners[idx]);
    if count<7 then groupWidth:=(count-1)*PCFanStep+78
    else if (FanSlot>=1) and (FanSlot<=MAX) and
            (Cards[FanSlot].owner=meldOwners[idx]) then
      groupWidth:=(count-1)*PCFanStep+78+PCFanStep // Include clearance for expanded fan and following meld.
    else groupWidth:=78;
    if (rowX>8) and (rowX+groupWidth>maxRight) then
    begin
      Inc(rowCount); rowX:=8;
    end;
    Inc(rowX,groupWidth+22);
    if count>=7 then
      for scan:=1 to MAX do
        if (Cards[scan].owner=meldOwners[idx]) and (Cards[scan].SequenceFlag=1) then
        begin Inc(rowX,12); Break; end;
  end;
  rowBase:=display^.h-180; // Cards end above the bottom buttons.
  rowStep:=95;
  if rowCount>1 then
  begin
    if HandEnding then
    begin
      // Keep even the uppermost bonus label below the score panel.
      rowStep:=125 div (rowCount-1);
      if rowStep>95 then rowStep:=95;
      if rowStep<24 then rowStep:=24;
    end
    else
    begin
      // Use the available gap beneath the human hand. Show about half
      // of each card when room permits; compress further only if needed.
      if ShowPCMelds then
      begin
        bottomLimit:=display^.h-180;
        handBottom:=190;
        for scan:=1 to MAX do
          if Cards[scan].owner=OWNER_PLAYER then
            if Cards[scan].Rect.y+120>handBottom then
              handBottom:=Cards[scan].Rect.y+120;
        topLimit:=handBottom+8;
        if topLimit>bottomLimit-20 then topLimit:=bottomLimit-20;
        availableHeight:=bottomLimit-topLimit;
        // Elastic PC meld layout: use spare felt when the player's hand
        // shrinks, while leaving a readable header in crowded layouts.
        rowStep:=availableHeight div (rowCount-1);
        // A completed Samba paints 175 pixels tall. When felt permits,
        // keep adjacent PC meld rows apart by that full visible height.
        if rowStep>180 then rowStep:=180;
        if rowStep<32 then rowStep:=32; // Always expose rank and suit.
      end
      else
      begin
        rowStep:=(display^.h-180-330) div (rowCount-1);
        if rowStep>95 then rowStep:=95;
        if rowStep<32 then rowStep:=32;
      end;
    end;
  end;
  rowIndex:=0; rowX:=8;
  for idx:=0 to meldCount-1 do
  begin
    m:=meldOwners[idx];
    count:=getcount(m);
    if count<7 then groupWidth:=(count-1)*PCFanStep+78
    else if (FanSlot>=1) and (FanSlot<=MAX) and
            (Cards[FanSlot].owner=meldOwners[idx]) then
      groupWidth:=(count-1)*PCFanStep+78+PCFanStep // Include clearance for expanded fan and following meld.
    else groupWidth:=78;
    if (rowX>8) and (rowX+groupWidth>maxRight) then
    begin
      Inc(rowIndex); rowX:=8;
    end;
    HorizontalSpacing:=rowX;
    UseMixedMarker:=FALSE;
    bgJoker:=FALSE;
    IsSequenceMeld:=FALSE;
    kp:=0;
    CardSpacing:=0;
    // Detect incomplete same-suit runs even in older saved games without
    // sequence flags. This is presentation-only; game state is unchanged.
    seqSuit:=-1; seqLow:=999; seqHigh:=-1; seqCards:=0;
    for rankScan:=1 to MAX do
      if Cards[rankScan].owner=m then
      begin
        if (Cards[rankScan].CardCode<40) or (Cards[rankScan].CardCode>144) then
          seqSuit:=-2
        else if seqSuit<>-2 then
        begin
          if seqSuit=-1 then seqSuit:=Cards[rankScan].CardCode mod 10
          else if seqSuit<>Cards[rankScan].CardCode mod 10 then seqSuit:=-2;
          if Cards[rankScan].CardCode div 10<seqLow then seqLow:=Cards[rankScan].CardCode div 10;
          if Cards[rankScan].CardCode div 10>seqHigh then seqHigh:=Cards[rankScan].CardCode div 10;
          Inc(seqCards);
        end;
      end;
    IsSequenceMeld:=(count<7) and (seqSuit>0) and (seqCards=count) and
              (seqHigh-seqLow+1=count);
    // A completed Samba is a property of the whole meld. Some saved cards
    // lack the sequence flag, so detect it BEFORE positioning any card.
    for rankScan:=1 to MAX do
      if (Cards[rankScan].owner=m) and (Cards[rankScan].SequenceFlag=1) then
        IsSequenceMeld:=TRUE;
    // Preserve the off-screen placement when PC melds are hidden.
    // Hover expansion still uses the existing per-card spacing below.
      for iz:=1 to MAX do
      begin
        n:=iz;
        if Cards[n].owner=m then
        begin
          if (FanSlot>=1) and (FanSlot<=MAX) and
             (Cards[FanSlot].owner=m) then FanSpacing:=PCFanStep else FanSpacing:=0;
          if (count<7) or IsSequenceMeld then
            FanSpacing:=0; // Samba fan uses rank-based x coordinates.
          HorizontalSpacing:=HorizontalSpacing+FanSpacing;
          if (count<7) and IsSequenceMeld then
          begin
            higherRankCount:=0;
            for rankScan:=1 to MAX do
              if (Cards[rankScan].owner=m) and
                 (Cards[rankScan].CardCode>Cards[n].CardCode) then
                Inc(higherRankCount);
            Cards[n].x:=1+rowX+MeldOffset+PCFanStep*higherRankCount;
          end
          else if (count>=7) and IsSequenceMeld and
                  (FanSlot>=1) and (FanSlot<=MAX) and
                  (Cards[FanSlot].owner=m) then
          begin
            // Expanded Samba: rank-ordered horizontal fan, like the player view.
            higherRankCount:=0;
            for rankScan:=1 to MAX do
              if (Cards[rankScan].owner=m) and
                 (Cards[rankScan].CardCode>Cards[n].CardCode) then Inc(higherRankCount);
            Cards[n].x:=1+rowX+MeldOffset+PCFanStep*higherRankCount;
          end
          else Cards[n].x:=1+HorizontalSpacing+MeldOffset;
          Cards[n].y:=rowBase-rowIndex*rowStep;
          if (count>=7) and IsSequenceMeld and
             not ((FanSlot>=1) and (FanSlot<=MAX) and
                  (Cards[FanSlot].owner=m)) then
            Cards[n].y:=Cards[n].y+5*(seqHigh-Cards[n].CardCode div 10); // Rank-ordered compact Samba.
          // Count every melded card once, independently of the completion bonus.
          if Cards[n].CardCode>32 then begin
            CalculatedPCPoints:=CalculatedPCPoints+Cards[n].value;
            if (Cards[n].CardCode=33) or (Cards[n].CardCode=34) then
              Inc(pcBlackThrees,Cards[n].value)
            else Inc(pcMeldCards,Cards[n].value);
          end;
          if count<7 then
          begin
            HorizontalSpacing:=HorizontalSpacing+PCFanStep; // Expose full two-digit ranks and match the reserved meld width
          end
          else
          begin                  // Seven or more cards: a completed canasta
            CardSpacing:=CardSpacing-2-FanSpacing;
            if (CountSlotWilds(m)>0) then //  Mixed canasta (contains wild cards)
            begin
              UseMixedMarker:=TRUE;
              kp:=MIXED_CANASTA_POINTS;
              if siCanasta[m]=0 then
              begin
                playsound('canasta-unecht.wav');
                if not UseGerman then addtext('PC completes mixed canasta of '+CardName(Cards[n].CardCode,true)+'s');
                siCanasta[m]:=1;
                PCMixedCanastaCount:=PCMixedCanastaCount+1;
                sprite[7].Rect.x:=display^.w-10;
                sprite[7].Rect.y:=display^.h-PCMeldRectY;
              end;
            end
            else
            begin             // Natural canasta
              if IsSequenceMeld then CardSpacing:=CardSpacing-3; // Compact completed Samba fan
              kp:=PURE_CANASTA_POINTS;                            // Canasta bonus points
              if (Cards[n].CardCode>140) and (Cards[n].CardCode<145) then kp:=ACE_CANASTA_POINTS;
              if Cards[n].CardCode>400 then
              begin
                kp:=TWOS_CANASTA_POINTS;

              end;
              if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) and
                 (CountMixedWildJokers(m)>0) then               // Mixed wild-card canasta
                 begin
                   kp:=MIXED_WILD_CANASTA_POINTS;
                   UseMixedMarker:=TRUE;
                   bgJoker:=TRUE;
                 end;
              if Cards[n].CardCode=500 then
              begin
                kp:=PURE_JOKER_CANASTA_POINTS;

              end;
              if (Cards[n].CardCode=500) and
                 (CountMixedWildTwos(m)>0) then              // Mixed wild-card canasta
                 begin
                   kp:=MIXED_WILD_CANASTA_POINTS;
                   UseMixedMarker:=TRUE;
                   bgJoker:=TRUE;
                 end;
              if IsSequenceMeld then kp:=SAMBA_POINTS;
              if siCanasta[m]=0 then
              begin
                if kp=PURE_CANASTA_POINTS then
                begin
                  playsound('canasta-echt.wav');
                  if UseGerman then ShowMessageByNumber(5);
                end;
                if kp=ACE_CANASTA_POINTS then
                begin
                  playsound('asscanasta.wav');
                  if UseGerman then ShowMessageByNumber(6);
                end;
                if kp=MIXED_WILD_CANASTA_POINTS then
                begin
                  playsound('canasta-unecht.wav');
                  if UseGerman then ShowMessageByNumber(7);
                end;
                if kp=TWOS_CANASTA_POINTS then
                begin
                  playsound('zweiercanasta.wav');
                  if UseGerman then ShowMessageByNumber(8);
                end;
                if kp=PURE_JOKER_CANASTA_POINTS then
                begin
                  playsound('jokercanasta.wav');
                  if UseGerman then ShowMessageByNumber(9);
                end;
                if kp=SAMBA_POINTS then
                begin
                  playsound('sambacanasta.wav');
                  if UseGerman then ShowMessageByNumber(10);
                end;
                if not UseGerman then
                  if kp=SAMBA_POINTS then addtext('PC completes Samba '+SambaMeldDescription(m))
                  else if kp=MIXED_WILD_CANASTA_POINTS then addtext('PC completes mixed wild canasta')
                  else if Cards[n].CardCode>400 then addtext('PC completes pure wild canasta of '+CardName(Cards[n].CardCode,true)+'s')
                  else addtext('PC completes pure canasta of '+CardName(Cards[n].CardCode,true)+'s');
                siCanasta[m]:=1;
                if kp=MIXED_WILD_CANASTA_POINTS then
                begin
                  PCMixedCanastaCount:=PCMixedCanastaCount+1;
                  sprite[7].Rect.x:=display^.w-10;
                  sprite[7].Rect.y:=display^.h-PCMeldRectY;
                end
                else
                begin
                  PCPureCanastaCount:=PCPureCanastaCount+1;
                  sprite[6].Rect.x:=display^.w-10;
                  sprite[6].Rect.y:=display^.h-PCMeldRectY;
                end;
              end;
            end;
          end;    // Canasta
          if (Cards[n].CardCode=31) or (Cards[n].CardCode=32) then RedThreePoints:= RedThreePoints+100;
        end;
      end;

    // Expanded PC Sambas use the same single horizontal row as the player.
    // Preserve the PC row's normal vertical anchor, including hidden melds.
    if (count>=7) and IsSequenceMeld and
       (FanSlot>=1) and (FanSlot<=MAX) and
       (Cards[FanSlot].owner=m) then
      for rankScan:=1 to MAX do
        if Cards[rankScan].owner=m then
          Cards[rankScan].y:=rowBase-rowIndex*rowStep;

    // Collapsed completed Samba: reveal the highest and lowest card corners.
    // Do not change the underlying meld or the horizontal hover layout.
    if (count>=7) and IsSequenceMeld and
       not ((FanSlot>=1) and (FanSlot<=MAX) and
            (Cards[FanSlot].owner=m)) then
    begin
      topCard:=0; bottomCard:=0;
      for rankScan:=1 to MAX do
        if Cards[rankScan].owner=m then
        begin
          if (topCard=0) or (Cards[rankScan].CardCode>Cards[topCard].CardCode) then
            topCard:=rankScan;
          if (bottomCard=0) or (Cards[rankScan].CardCode<Cards[bottomCard].CardCode) then
            bottomCard:=rankScan;
        end;
      if topCard>0 then Dec(Cards[topCard].y,18);
      if (bottomCard>0) and (bottomCard<>topCard) then
        Inc(Cards[bottomCard].y,28);
    end;
    // Stage 9: Detect an incomplete run from its visible rank pattern, not
    // solely from saved sequence flags. Ordinary rank melds contain repeated
    // ranks, so only a distinct-rank same-suit group is reordered.
    if (count>=3) and (count<7) then
    begin
      seqSuit:=-1; seqCards:=0; IsSequenceMeld:=TRUE;
      for rankScan:=1 to MAX do
        if Cards[rankScan].owner=m then
        begin
          if (Cards[rankScan].CardCode<41) or (Cards[rankScan].CardCode>144) then
            IsSequenceMeld:=FALSE
          else
          begin
            if seqSuit=-1 then seqSuit:=Cards[rankScan].CardCode mod 10
            else if seqSuit<>Cards[rankScan].CardCode mod 10 then IsSequenceMeld:=FALSE;
            for j:=1 to MAX do
              if (j<>rankScan) and (Cards[j].owner=m) and
                 (Cards[j].CardCode div 10=Cards[rankScan].CardCode div 10) then
                IsSequenceMeld:=FALSE;
            Inc(seqCards);
          end;
        end;
      if IsSequenceMeld and (seqCards=count) then
        for rankScan:=1 to MAX do
          if Cards[rankScan].owner=m then
          begin
            higherRankCount:=0;
            for j:=1 to MAX do
              if (Cards[j].owner=m) and
                 (Cards[j].CardCode div 10>Cards[rankScan].CardCode div 10) then
                Inc(higherRankCount);
            Cards[rankScan].x:=rowX+PCFanStep*higherRankCount;
            Cards[rankScan].Rect.x:=Cards[rankScan].x;
          end;
    end;
    for rankScan:=1 to MAX do
      if Cards[rankScan].owner=m then
      begin
        Cards[rankScan].Rect.x:=Cards[rankScan].x;
        Cards[rankScan].Rect.y:=Cards[rankScan].y;
      end;

    rowX:=rowX+groupWidth+22; // Keep the accepted ordinary meld gap.
    if (count>=7) and IsSequenceMeld then Inc(rowX,12); // Extra Samba clearance.
    // Changed 11/02/2026 - PC view button remains fixed while toggling.
    PCMeldRect.y:=display^.h-55;
    PCMeldRect.x:=display^.w-370;
    PCMeldRect.w:=180;
    PCMeldRect.h:=36;
    pcMeldBonusBySlot[m]:=kp;
    Inc(pcCanastaBonus,kp);
    CalculatedPCPoints:=CalculatedPCPoints+kp;// Canasta bonus points

    if (IsSequenceMeld=FALSE) and (count>=7) and (m>600) and (UseMixedMarker) then ArrangeMixedCanastaTop(m);
    if (IsSequenceMeld=FALSE) and (count>=7) and (m>600) and (UseMixedMarker=FALSE) then ArrangePureCanastaTop(m);
    // Stage 17: expanded cards keep their original left-hand anchor.
    // They may temporarily fan over another meld; no neighboring meld moves.
    // Test 20: do not overwrite the chosen mixed-wild top card.
  end;  // End of the loop through meld slots

  // Stage 17: no post-layout relocation. The previous collision scan
  // moved the hovered meld away from the mouse and invalidated hit-testing.
  // Keep every meld's anchor stable across collapsed/expanded redraws.

  PlaceVisiblePCMelds;
  TracePCStack16('LAYOUT END expanded='+IntToStr(FanSlot),-1,-1,FanSlot);

  // Determine whether the computer meets the current going-out condition.
  // TODO (rules): Like the human check, two mixed canastas are excluded.
  // Test 27: three pure canastas do not replace the required mixed canasta.
  PCHasPureAndMixed:=(PCPureCanastaCount>0) and
                      (PCMixedCanastaCount>0);

  // Total the card values still held by the computer (owner = 4).
  RemainingHandValue:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=4 then RemainingHandValue:=RemainingHandValue+Cards[n].value;
  end;

  // The computer went out: award going-out and red-three bonuses.
  // Award the six-red-three bonus to either qualifying player, regardless of who ends the hand.
  if (RedThreePoints=600) and (PCHasPureAndMixed or PCGoingOut) then RedThreePoints:=1000;
  if (PCGoingOut) then
  begin         // Went out: calculate final points
    CalculatedPCPoints:=CalculatedPCPoints+GOING_OUT_BONUS;// 300-point bonus for going out
    CalculatedPCPoints:=CalculatedPCPoints+RedThreePoints;
  end;
               // Did the human player go out?
  if (PlayerGoingOut) or (StockExhausted) then
  begin
    if (PCHasPureAndMixed) then CalculatedPCPoints:=CalculatedPCPoints+RedThreePoints // Add red-three points if the required canastas are complete
                         else CalculatedPCPoints:=CalculatedPCPoints-RedThreePoints; // Otherwise subtract red-three points
    CalculatedPCPoints:=CalculatedPCPoints-RemainingHandValue;       // Subtract the value of cards left in hand
  end;

  PCHandScore:=CalculatedPCPoints;// Store for display
  //if (PlayerGoingOut) or (PCGoingOut) then PCGamePoints:=PCGamePoints+CalculatedPCPoints;
  PCRemainingHandPoints:=RemainingHandValue;
  if (PCHasPureAndMixed=FALSE) and (not PCGoingOut) then RedThreePoints:=RedThreePoints*-1;
  PCRedThreeScore:=RedThreePoints;

  Result:=CalculatedPCPoints;
end;


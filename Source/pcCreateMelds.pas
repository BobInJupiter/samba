// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
{ Computer opening decisions and transfers to rank melds. Included in the main form implementation. }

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

// PC checks whether it can make a meld.

// TryPCMelds (PC checks whether it can meld):
// Scan cards in the computer's hand, look for groups of at least three matching
// ranks, optionally augment with wild cards, and decide whether to lay them down.
// Parameter aa participates in the strategic decision to meld immediately.
// Returns TRUE if this invocation actually melded at least one group.
function TForm1.TryPCMelds(aa:boolean): boolean;
var n,value,jcount,zcount,acount,x:integer;
    PCMadeMeld, WasOpening:Boolean;

  // Plan a complete opening before moving cards. Prefer natural groups,
  // leave reserved Samba cards in hand, and use wilds only when needed
  // to reach the opening minimum or make a legal group of three.
  function TryOpening: boolean;
  var r,k,mask,limit,pts,PlannedCardCount,cost,bestCost,bestMask,
      bestJ,bestZ,bestRank,bestPoints,j,z,wRank,handCount,jAvail,zAvail,
      total,used,penalty,twoRank,sambaSuit,sambaStart,sambaCount,sambaScore,
      attempt,suit,st,seqPts,seqSize,trialPts,trialSize,chosenIndex:integer;
      idx,cnt,points:array[4..14] of integer;
      blocked:array[4..14] of boolean;
      conserveWilds,earlyPatient,readyBonus,planCompletes:boolean;
      reserve,baseReserve,seqSelected:array[1..MAX] of boolean;
      trialSeq,bestSeq:array[4..14] of integer;
      sambaRequired:boolean;
      masksChecked:integer;
      readsBefore,readsAtSearch:QWord;
      started,searchStart,finished:Int64;

    function OpeningMicros:Int64;
    {$IFDEF WINDOWS}
    var ticks,freq:Int64;
    {$ENDIF}
    begin
      {$IFDEF WINDOWS}
      if QueryPerformanceFrequency(freq) and QueryPerformanceCounter(ticks) then
        Exit((ticks div freq)*1000000+((ticks mod freq)*1000000) div freq);
      {$ENDIF}
      Result:=Int64(GetTickCount64)*1000;
    end;
  begin
    Result:=False;
    started:=OpeningMicros;
    readsBefore:=SambaRuleReadCount;
    // The rule stays fixed for this decision. Read it again on the next call.
    sambaRequired:=RequireSambaToGoOut;
    masksChecked:=0;
    handCount:=getcount(OWNER_PC)+getcount(8);
    jAvail:=CountOwnerJokers(OWNER_PC); zAvail:=CountOwnerTwos(OWNER_PC);
    // A large discard pile is not a reason to spend a wild on an
    // unrelated opening. Preserve early wilds unless they finish a
    // canasta or defensive scoring is needed.
    conserveWilds:=(getcount(OWNER_STOCK)>65) and not PCScoringUrgent;
    // Early incomplete ranks are better retained as discard-pickup matches.
    // A complete canasta, a ready sequence/wild bonus, hand growth or
    // defensive urgency can justify an opening even without a pickup.
    earlyPatient:=(getcount(OWNER_STOCK)>90) and (handCount<24) and not PCScoringUrgent;
    readyBonus:=False;
    if earlyPatient then
    begin
      if sambaRequired then
      begin
        EvaluatePCSamba(sambaSuit,sambaStart,sambaCount,sambaScore);
        readyBonus:=sambaCount=7;
      end;
      for j:=1 to 6 do
        if ActiveWildCanastasAllowed and (j<=jAvail) and (7-j<=zAvail) and WildMixAllows(7-j,j-1,True) then
          readyBonus:=True;
    end;
    // First try a complete Samba plus ordinary groups as one opening.
    // Use actual card values, not the completion bonus, and keep exactly
    // one physical copy per rank out of the ordinary rank allocation.
    for k:=1 to MAX do
    begin
      baseReserve[k]:=PCReserveRankCard(k);
      seqSelected[k]:=False;
    end;
    seqPts:=0;
    for r:=4 to 14 do bestSeq[r]:=0;
    for suit:=1 to 4 do
      for st:=4 to 8 do
      begin
        for r:=4 to 14 do trialSeq[r]:=0;
        trialPts:=0; trialSize:=0;
        for r:=st to st+6 do
        begin
          chosenIndex:=0;
          for k:=1 to MAX do
            if (Cards[k].owner=OWNER_PC) and (Cards[k].CardCode=r*10+suit) and
               (Cards[k].OriginalCardCode=Cards[k].CardCode) then
            begin
              chosenIndex:=k;
              if baseReserve[k] then Break;
            end;
          if chosenIndex<>0 then
          begin
            trialSeq[r]:=chosenIndex;
            Inc(trialSize);
            Inc(trialPts,Cards[chosenIndex].value);
          end;
        end;
        if (trialSize=7) and (trialPts>seqPts) then
        begin
          seqPts:=trialPts;
          bestSeq:=trialSeq;
        end;
      end;
    seqSize:=0;
    if seqPts>0 then
    begin
      seqSize:=7;
      for r:=4 to 14 do
        if bestSeq[r]<>0 then seqSelected[bestSeq[r]]:=True;
    end;
    // If the combined plan cannot qualify without breaking the discard
    // reserve, retry the unchanged ordinary-only planner.
    readsAtSearch:=SambaRuleReadCount;
    searchStart:=OpeningMicros;
    for attempt:=1 to 2 do
    begin
      if attempt=2 then
      begin
        if seqSize=0 then Break;
        seqPts:=0; seqSize:=0;
        for k:=1 to MAX do seqSelected[k]:=False;
      end;
      for k:=1 to MAX do reserve[k]:=baseReserve[k] or seqSelected[k];
      for r:=4 to 14 do
      begin
        idx[r]:=0; cnt[r]:=0; points[r]:=0; blocked[r]:=False;
      end;
      for k:=1 to MAX do
        if (not reserve[k]) and (Cards[k].owner=OWNER_PC) and (Cards[k].CardCode>40) and (Cards[k].CardCode<400) then
        begin
          r:=Cards[k].CardCode div 10;
          if (r<4) or (r>14) then Continue;
          idx[r]:=k; Inc(cnt[r]); Inc(points[r],Cards[k].value);
        end;
      for r:=4 to 14 do
        if cnt[r]>=2 then
        begin
          blocked[r]:=PCAlreadyHasRankMeld(Cards[idx[r]].CardCode);
        end;
      bestMask:=0; bestCost:=MaxInt; bestJ:=0; bestZ:=0; bestRank:=0; bestPoints:=0;
      if (seqSize=7) and (seqPts>=PCOpeningMinimum) and (getcount(OWNER_PC)-seqSize>=2) then
      begin
        bestCost:=seqSize*2+(seqPts-PCOpeningMinimum);
        bestPoints:=seqPts;
      end;
      limit:=1 shl 11;
      for mask:=1 to limit-1 do
      begin
        Inc(masksChecked);
        pts:=seqPts; PlannedCardCount:=seqSize; twoRank:=0; planCompletes:=seqSize=7;
        for r:=4 to 14 do
          if (mask and (1 shl (r-4)))<>0 then
          begin
            if (cnt[r]<2) or blocked[r] then begin PlannedCardCount:=handCount; Break; end;
            if cnt[r]=2 then
            begin
              if conserveWilds or (twoRank<>0) then begin PlannedCardCount:=handCount; Break; end;
              twoRank:=r;
            end;
            if (cnt[r]>=7) or
               ((not sambaRequired) and (cnt[r]>=5) and
                (cnt[r]+jAvail+zAvail>=7)) then planCompletes:=True;
            Inc(pts,points[r]); Inc(PlannedCardCount,cnt[r]);
          end;
        if handCount-PlannedCardCount<2 then Continue;
        if earlyPatient and not (readyBonus or planCompletes) then Continue;
        // At most two wilds in one group, and only if natural points fall short.
        for wRank:=4 to 14 do
          if (mask and (1 shl (wRank-4)))<>0 then
            for j:=0 to 2 do
              for z:=0 to 2-j do
              begin
                if not RankWildsLegal(cnt[wRank],j+z) then Continue;
                if (j>jAvail) or (z>zAvail) then Continue;
                if conserveWilds and (j+z>0) and
                   not ((cnt[wRank]>=5) and (cnt[wRank]+j+z=7)) then Continue;
                if (twoRank<>0) and ((wRank<>twoRank) or (j+z<>1)) then Continue;
                if (twoRank=0) and (pts>=PCOpeningMinimum) and (j+z>0) then Continue;
                total:=pts+50*j+20*z; used:=PlannedCardCount+j+z;
                if (total<PCOpeningMinimum) or (handCount-used<2) then Continue;
                penalty:=0;
                if handCount-used<PCMeldReserve then penalty:=25;
                cost:=penalty+180*j+60*z+used*2+(total-PCOpeningMinimum);
                if cost<bestCost then
                begin
                  bestCost:=cost; bestMask:=mask; bestJ:=j; bestZ:=z;
                  bestRank:=wRank; bestPoints:=total;
                end;
              end;
      end;
      if bestCost<>MaxInt then Break;
    end;
    // Stop before diagnostics, sounds and committing the selected cards.
    finished:=OpeningMicros;
    if SAMBA_PC_DIAGNOSTICS then
      SambaPCLog('OPENING TIMING | stock='+IntToStr(getcount(OWNER_STOCK))+
        ' | hand='+IntToStr(handCount)+' | minimum='+IntToStr(PCOpeningMinimum)+
        ' | required='+BoolToStr(sambaRequired,True)+
        ' | masks='+IntToStr(masksChecked)+' | ruleReads='+IntToStr(SambaRuleReadCount-readsBefore)+
        ' | searchRuleReads='+IntToStr(SambaRuleReadCount-readsAtSearch)+
        ' | setupMs='+FormatFloat('0.000',(searchStart-started)/1000)+
        ' | searchMs='+FormatFloat('0.000',(finished-searchStart)/1000)+
        ' | planMs='+FormatFloat('0.000',(finished-started)/1000)+
        ' | found='+BoolToStr(bestCost<>MaxInt,True));
    if bestCost=MaxInt then
    begin
      if earlyPatient then
        SambaPCLog('OPENING | early patience | stock='+IntToStr(getcount(OWNER_STOCK))+
          ' | hand='+IntToStr(handCount));
      SambaPCLog('OPENING | no qualifying combined or ordinary plan | minimum='+IntToStr(PCOpeningMinimum)+
        ' | conserving wilds='+BoolToStr(conserveWilds,True));
      Exit;
    end;
    SambaPCLog('OPENING | planned points='+IntToStr(bestPoints)+' | minimum='+IntToStr(PCOpeningMinimum)+
      ' | Samba cards='+IntToStr(seqSize)+' | Samba card points='+IntToStr(seqPts)+
      ' | jokers='+IntToStr(bestJ)+' | twos='+IntToStr(bestZ)+' | cost='+IntToStr(bestCost));
    // Hold the planned reservations outside the transfer loop until the
    // entire opening has been committed. Owner 8 remains part of the hand.
    for k:=1 to MAX do
      if reserve[k] then Cards[k].owner:=8;
    try
      for r:=4 to 14 do
        if (bestMask and (1 shl (r-4)))<>0 then
        begin
          if UseGerman then addtext('PC eroeffnet mit '+CardName(Cards[idx[r]].CardCode,true));
          SambaPCLog('OPENING | rank='+IntToStr(r)+' | naturals='+IntToStr(cnt[r])+
            ' | reserved copies excluded');
          if r=bestRank then CommitPCRankMeld(idx[r],0,bestJ,bestZ,False)
                        else CommitPCRankMeld(idx[r],0,0,0,False);
        end;
      if seqSize=7 then
      begin
        for k:=1 to MAX do
          if seqSelected[k] then
          begin
            Cards[k].owner:=next6slot;
            Cards[k].SequenceFlag:=1;
            Cards[k].y:=80;
          end;
        sort(next6slot);
        Inc(next6slot);
        SambaPCLog('OPENING | complete Samba committed with qualifying card points');
        ShowMessageByNumber(22);
      end;
    finally
      for k:=1 to MAX do
        if reserve[k] and (Cards[k].owner=8) then Cards[k].owner:=OWNER_PC;
    end;
    playsound('rote3.wav');
    RecordOpeningPoints(OWNER_PC);
    PCOpeningMinimum:=15;
    if seqSize=7 then ArrangeAndScorePCMelds(0);
    Result:=True;
  end;
begin
  if (PCHasPureAndMixed) then x:=1 else x:=0; // Number of cards that must remain in the computer hand (existing logic; review later).
  PCMadeMeld:=false;
  WasOpening:=PCOpeningMinimum>15;
  if WasOpening and TryOpening then Exit(True);
  // Examine each card as a potential starting point for a same-rank meld.
  // Candidate totals are recomputed on each iteration.
  for n:=1 to MAX do
    begin
      value:=0;
      jcount:=0;
      zcount:=0;
      if Cards[n].owner<>OWNER_PC then Continue;
      if not ActiveWildCanastasAllowed and (Cards[n].CardCode>400) then Continue;
      if (Cards[n].CardCode>=41) and (Cards[n].CardCode<=144) then
      begin
        if PCReserveRankCard(n) then Continue;
        acount:=PCAvailableRankCount(Cards[n].CardCode);
        if (acount<3) and (CountRankCards(Cards[n].CardCode,OWNER_PC)>=3) then
          SambaPCLog('RANK HELD for Samba | rank='+IntToStr(Cards[n].CardCode div 10)+
            ' | available='+IntToStr(acount));
      end else acount:=CountRankCards(Cards[n].CardCode,OWNER_PC);
      if (acount>=3) and (not PCAlreadyHasRankMeld(Cards[n].CardCode)) then
      begin
        value:=Cards[n].value*acount;
        if acount>=7 then value:=500;
                                              // Not enough points yet: consider adding wild cards (Jokers or 2s).
        // When the candidate falls below the opening threshold, test permitted
        // Joker/2 combinations. The existing ordering affects which combination
        // is selected; this pass intentionally does not alter that behavior.
        if (value<PCOpeningMinimum) and (Cards[n].CardCode<400) and ((PCOpeningMinimum>=90) or (PlayerOpeningMinimum=15)) then
        begin
          jcount:=CountOwnerJokers(Cards[n].owner);
          zcount:=CountOwnerTwos(Cards[n].owner);
          if (acount=3) and (zcount>=1) and (value+20>PCOpeningMinimum) then
          begin
            zcount:=1;jcount:=0;// Add one 2.
          end
          else
          if (acount=3) and (jcount>=1) and (value+50>PCOpeningMinimum) then
          begin
            jcount:=1;zcount:=0;// Add one Joker.
          end
          else
          if (acount=4) and (zcount>=1) and (value+20>PCOpeningMinimum) then
          begin
            zcount:=1;jcount:=0;// Add one 2.
          end
          else
          if (acount=4) and (zcount>1) and (value+40>PCOpeningMinimum) then
          begin
            zcount:=2;jcount:=0;// Add two 2s.
          end
          else
          if (acount=4) and (jcount>=1) and (value+50>PCOpeningMinimum) then
          begin
            jcount:=1;zcount:=0;// Add one Joker.
          end
          else
          if (acount=4) and (jcount>1) and (value+100>PCOpeningMinimum) then
          begin
            jcount:=2;zcount:=0;// Add two Jokers.
          end
          else
          if (acount=4) and (zcount>=1) and (jcount>=1) and (value+70>PCOpeningMinimum) then// Add one Joker and one 2.
          begin
            jcount:=1;zcount:=1;
          end
          else
          if (acount>4) and (zcount>=1) and (value+20>PCOpeningMinimum) then
          begin
            zcount:=1;jcount:=0;// Add one 2.
          end
          else
          if (acount>4) and (zcount>1) and (value+40>PCOpeningMinimum) then
          begin
            zcount:=2;jcount:=0;// Add two 2s.
          end
          else
          if (acount>4) and (jcount>=1) and (value+50>PCOpeningMinimum) then
          begin
            jcount:=1;zcount:=0;// Add one Joker.
          end
          else
          if (acount>4) and (jcount>1) and (value+100>PCOpeningMinimum) then
          begin
            jcount:=2;zcount:=0;// Add two Jokers.
          end
          else
          if (acount>4) and (zcount>=1) and (jcount>=1) and (value+70>PCOpeningMinimum) then
          begin                                                            // Add one 2 and one Joker.
            zcount:=1;
            jcount:=1;
          end
          else
          begin
            zcount:=0;
            jcount:=0;
          end;
          value:=value+(zcount*20)+(jcount*50);
          if (acount>=5) and (acount+jcount+zcount>=7) and (jcount+zcount<3) then value:=300;// Meld a mixed canasta.
        end; // Finished considering wild cards.


        // Expose a finishable natural group without spending its wilds
        // yet. The add-to-meld pass allocates wilds across all candidates.
        if (PCScoringUrgent or HasCompletedSamba(OWNER_PC)) and
           (PCOpeningMinimum=15) and (acount>=5) and (acount<7) and
           (Cards[n].CardCode>40) and (Cards[n].CardCode<400) and
           (acount+CountOwnerJokers(OWNER_PC)+CountOwnerTwos(OWNER_PC)>=7) then
          value:=300;
        // Commit a candidate only if it meets the opening requirement,
        // leaves the number of cards demanded by the existing x calculation,
        // and has not already been placed on the table.
        // TODO (future rules audit): Verify the x/eligibility condition.
        if (value>=PCOpeningMinimum) and                  // Minimum points needed for the opening meld.
           ((getcount(OWNER_PC)+x)>(acount+jcount+zcount)) and  // More cards must remain in hand than the number being melded (including x).
           (getcount(OWNER_PC)+getcount(8)-acount-jcount-zcount>=PCMeldReserve) and
           (CountMeldedRank(n,OWNER_PC)=0) then               // These cards have not already been melded.
        begin
                         // If the human player is not yet able to go out and
                         // the discard pile looks promising, postpone melding and collect more cards.
          // Strategic delay: the PC may hold its cards instead of opening,
          // unless a listed exception favors melding now.
          if PCScoringUrgent or (PlayerHasPureAndMixed) or
             (getcount(OWNER_DISCARD)<PCMeldPauseThreshold) or (PCOpeningMinimum>15) or (aa) or (value>299) then
          begin
            // Normal ranked meld:
            // Transfer the cards before reporting their counts.
            if (not WasOpening) and (Cards[n].CardCode<400) and (Cards[n].CardCode>40) then  // Opening ordinary ranks are handled by the planner.
            begin
              if HoldFinishingMeld(Self,acount+jcount+zcount,0,'rank meld',n,zcount,jcount) then Continue;
              if PCOpeningMinimum>15 then
              begin
                if UseGerman then addtext('PC eroeffnet mit '+CardName(Cards[n].CardCode,true));
                playsound('rote3.wav');
              end
              else
              begin
                if UseGerman then addtext('PC legt '+CardName(Cards[n].CardCode,true)+' aus');
              end;
              CommitPCRankMeld(n,0,jcount,zcount);
              PCMadeMeld:=true;
              RecordOpeningPoints(OWNER_PC);
              PCOpeningMinimum:=15;
              // Stage 8: avoid automatically exposing additional ranks on
              // the opening turn after a qualifying natural-rank meld.
              if WasOpening then Break;
            end;
         end;
                                // Meld 2s toward a canasta of 2s.
         // Special wild-card melds are handled separately from ranked melds.
         if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) and (CountRankCards(Cards[n].CardCode,OWNER_PC)>=5) and
            ((CountRankCards(Cards[n].CardCode,OWNER_PC)>=7) or PCFinalScoring) and
            ((not WasOpening) or (acount*Cards[n].value>=PCOpeningMinimum)) then
         begin
           if PCOpeningMinimum>15 then
           begin
             if UseGerman then ShowMessageByNumber(17);
             playsound('rote3.wav');
           end
           else if UseGerman then ShowMessageByNumber(18);
           if (CountOwnerTwos(OWNER_PC)>=7) and HoldBonusFinish(Self,CountOwnerTwos(OWNER_PC),
             20*CountOwnerTwos(OWNER_PC),TWOS_CANASTA_POINTS,'new twos') then Continue;
           PCTwosSlot:=next6slot;
           CommitPCRankMeld(n,0,0,0);
           PCMadeMeld:=true;
           RecordOpeningPoints(OWNER_PC);
           PCOpeningMinimum:=15;
         end;
                              // Meld Jokers toward a Joker canasta.
         if (Cards[n].CardCode=500) and (CountRankCards(Cards[n].CardCode,OWNER_PC)>=5) and
            ((CountRankCards(Cards[n].CardCode,OWNER_PC)>=7) or PCFinalScoring) and
            ((not WasOpening) or (acount*Cards[n].value>=PCOpeningMinimum)) then
         begin
           if PCOpeningMinimum>15 then
           begin
             if UseGerman then ShowMessageByNumber(19);
             playsound('rote3.wav');
           end
           else if UseGerman then ShowMessageByNumber(20);
           if (CountOwnerJokers(OWNER_PC)>=7) and HoldBonusFinish(Self,CountOwnerJokers(OWNER_PC),
             50*CountOwnerJokers(OWNER_PC),PURE_JOKER_CANASTA_POINTS,'new Jokers') then Continue;
           pcjokerslot:=next6slot;
           CommitPCRankMeld(n,0,0,0);
           PCMadeMeld:=true;
           RecordOpeningPoints(OWNER_PC);
           PCOpeningMinimum:=15;
         end;
                   // Meld mixed wild cards toward a mixed wild-card canasta.
                   // Do not use this mixed wild-card meld as the opening meld.
         if (Cards[n].CardCode>400) and (CountPCWilds>=6) and PCFinalScoring and (getcount(OWNER_PC)+getcount(8)-CountPCWilds>=PCMeldReserve) and (PCOpeningMinimum=15) then
         begin
           if UseGerman then ShowMessageByNumber(21);
           PCMixedWildSlot:=next6slot;
           CommitPCRankMeld(n,1,0,0);
           PCMadeMeld:=true;
           RecordOpeningPoints(OWNER_PC);
           PCOpeningMinimum:=15;
         end;
      end;
     end;
    end;// End of the loop through all cards.
  result:=PCMadeMeld;
end;

// Computer melding routine.
// Arguments: starting card, mixed-wild-card flag, number of Jokers, number of 2s.
// CommitPCRankMeld (PC lays down/melds cards):
// Move matching cards from the computer's hand to the next meld slot.
// Optional j and z specify the number of Jokers and 2s to attach.
// MixedWildMode indicates the special mixed-wild-card handling path.
procedure TForm1.CommitPCRankMeld(ink,MixedWildMode,j,z: integer; KeepSamba:boolean);
var n,naturals: integer;
    reserve:array[1..MAX] of boolean;
begin
  if not ActiveWildCanastasAllowed and ((Cards[ink].CardCode>400) or (MixedWildMode<>0)) then Exit;
  for n:=1 to MAX do
    reserve[n]:=KeepSamba and (Cards[ink].CardCode>=41) and
      (Cards[ink].CardCode<=144) and (Cards[n].CardCode div 10=Cards[ink].CardCode div 10) and PCReserveRankCard(n);
  if reserve[ink] then Exit;
  if (Cards[ink].CardCode<400) and (j+z>0) then
  begin
    naturals:=0;
    for n:=1 to MAX do
      if (Cards[n].owner=OWNER_PC) and not reserve[n] and
         (CompareCardCodes(Cards[n].CardCode,Cards[ink].CardCode)<9) then Inc(naturals);
    if not RankWildsLegal(naturals,j+z) then Exit;
  end;
  // Start a new computer meld slot and play the existing sound effect.
  TraceRankCommit(Self,ink,'rank meld');
  Cards[ink].owner:=next6slot;
  playsound('button2.wav');
  // Search the computer's cards and move eligible cards to the slot.
  for n:=1 to MAX do
  begin
    if (Cards[n].owner=OWNER_PC) then
    begin
      // Matching rank: move this card to the same meld.
      if (not reserve[n]) and (CompareCardCodes(Cards[n].CardCode,Cards[ink].CardCode)<9) then //and (getcount(PC)>1) then
      begin
        TraceRankCommit(Self,n,'rank meld');
          Cards[n].owner:=next6slot;
              Cards[n].y:=180;
            //FlipCard(n);

      end;
      // Use a Joker as a substitute card in this meld, if requested.
      if (Cards[n].CardCode=500) and (j>0) then
      begin
        Cards[n].CardCode:=Cards[ink].CardCode;
        Cards[n].joker:=1;
        Cards[n].owner:=next6slot;
            Cards[n].y:=180;
          //FlipCard(n);
        j:=j-1;
      end;
      // Use a 2 as a substitute card in this meld, if requested.
      if (Cards[n].CardCode<500) and (Cards[n].CardCode>400) and (z>0) then
      begin
        Cards[n].CardCode:=Cards[ink].CardCode;
        Cards[n].joker:=1;
        Cards[n].owner:=next6slot;
            Cards[n].y:=180;
          //FlipCard(n);
        z:=z-1;
      end;
      // For the mixed-wild-card path, move qualifying wild cards up to
      // the original limit of five cards in the destination slot.
      if (CompareCardCodes(Cards[n].CardCode,Cards[ink].CardCode)=9) and //(getcount(PC)>1) and
         (MixedWildMode=1) and (getcount(next6Slot)<5) then
      begin
        Cards[n].owner:=next6slot;
            Cards[n].y:=180;
          //FlipCard(n);

        if Cards[n].CardCode<500 then Cards[n].joker:=1;
      end;
    end;
  end;
  if not UseGerman then AnnounceRankMeld('PC',next6slot,PCOpeningMinimum>15);
  // Reserve the next meld slot for a subsequent computer meld.
  next6slot:=next6slot+1;

end;

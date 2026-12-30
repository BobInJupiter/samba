// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — COMPUTER PLAYER: ADD TO EXISTING MELDS
  File: pcAddToMelds.pas
  Purpose: Computer strategy for extending existing melds, completing sequences, and selectively using wild cards.
*)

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

// Check whether the PC can add to existing melds.

// Find and optionally play computer cards that extend existing melds.
// The strategy weighs extending Sambas, matching ranks, and using wild
// cards against the need to retain cards for later turns.
function TForm1.TryPCAddToMelds(aa:boolean): boolean;
var n,m,slot,RankCode,cardCount,wildCount,need,availableWilds,
    minLeft,bestSlot,bestNeed,BestCardCode,bestCount,bestCard,k:integer;
    addedType,bestPriority,priorityNow:integer;
    accept,PCAddedToMeld,CardAdded,needsOrdinaryCompletion,hasMixed,hasPureNow,saveWilds:boolean;
  // Compare equal-cost completions without sacrificing a pure Ace meld
  // when an already mixed rank can earn the same bonus.
  function RankPriority(code,wilds:integer):integer;
  begin
    if wilds>0 then Exit(3);
    if code div 10=14 then Exit(1);
    Result:=2;
  end;

  // Only PC and public cards reduce the pool. The discard pile is
  // unavailable for a stock draw, even if a later pickup could recover it.
  function ReserveWilds:boolean;
  var i,t,j,leftT,leftJ,wantT,wantJ,missing,bonus,high,dist:integer;
  begin
    Result:=False;
    if not ActiveWildCanastasAllowed or PCScoringUrgent or
       (getcount(OWNER_STOCK)<=20) or (availableWilds<5) then Exit;
    t:=CountOwnerTwos(OWNER_PC); j:=CountOwnerJokers(OWNER_PC);
    leftT:=12-t; leftJ:=ActiveJokerCount-j;
    for i:=1 to MAX do if (Cards[i].owner=OWNER_DISCARD) or
      ((Cards[i].owner>=500) and (Cards[i].owner<700)) then begin
      if Cards[i].OriginalCardCode=500 then Dec(leftJ)
      else if Cards[i].OriginalCardCode>=496 then Dec(leftT);
    end;
    high:=0; dist:=3;
    for wantT:=0 to 7 do begin
      wantJ:=7-wantT;
      if (wantT>t+leftT) or (wantJ>j+leftJ) then Continue;
      if wantT=0 then bonus:=PURE_JOKER_CANASTA_POINTS
      else if wantJ=0 then bonus:=TWOS_CANASTA_POINTS
      else begin
        if not WildMixAllows(wantT,wantJ-1,True) then Continue;
        bonus:=MIXED_WILD_CANASTA_POINTS;
      end;
      missing:=0;
      if wantT>t then Inc(missing,wantT-t);
      if wantJ>j then Inc(missing,wantJ-j);
      if (missing<dist) or ((missing=dist) and (bonus>high)) then begin
        dist:=missing; high:=bonus;
      end;
    end;
    Result:=(dist=1) or ((dist=2) and (getcount(OWNER_STOCK)>40));
    if Result then SambaPCLog(Format('WILD reserve | S%d | twos=%d jokers=%d | unseen=%d/%d | missing=%d bonus=%d',
      [getcount(OWNER_STOCK),t,j,leftT,leftJ,dist,high]));
  end;

  // Bank one high-value wild without completing a rank. Leave enough
  // cards for a discard and a continued hand. Prefer an existing mix.
  function BankOneWild:boolean;
  var s,i,c,w,code,priority,chosenSlot,chosenCode,highest,idx,face:integer;
  begin
    Result:=False;
    // After declining a finish, bank points while the Player can go out,
    // even with more than three cards. Keep the stricter endgame rule elsewhere.
    if not PCScoringUrgent or (getcount(OWNER_PC)<3) or
       (getcount(OWNER_PC_BUFFER)>0) or not HasGoingOutCanastas(OWNER_PC) then Exit;
    idx:=0; highest:=0; chosenSlot:=0; chosenCode:=0;
    for i:=1 to MAX do if (Cards[i].owner=OWNER_PC) and (Cards[i].CardCode>400) then
      if (idx=0) or (Cards[i].value>Cards[idx].value) then idx:=i;
    if idx=0 then Exit;
    for s:=601 to next6slot-1 do begin
      c:=getcount(s);
      if (c<3) or (c>5) or (siCanasta[s]<>0) or not CanAddRankWild(s) then Continue;
      code:=0;
      for i:=1 to MAX do if (Cards[i].owner=s) and (Cards[i].SequenceFlag=0) and
        (Cards[i].joker=0) and (Cards[i].CardCode>=41) and (Cards[i].CardCode<=144) then begin
        code:=Cards[i].CardCode; Break;
      end;
      if code=0 then Continue;
      w:=CountSlotWilds(s);
      priority:=10*RankPriority(code,w)+c;
      if priority>highest then begin highest:=priority;chosenSlot:=s;chosenCode:=code;end;
    end;
    if chosenSlot=0 then begin
      SambaPCLog('WILD partial skipped | no legal unfinished rank');
      Exit;
    end;
    face:=Cards[idx].CardCode;
    Cards[idx].owner:=chosenSlot; Cards[idx].CardCode:=chosenCode;
    Cards[idx].joker:=1; Cards[idx].y:=180;
    if UseGerman then ShowMessageByNumber(15)
    else addtext('PC adds '+PCCardDescription(face)+' to '+CardName(chosenCode,True)+'s');
    SambaPCLog(Format('WILD partial | S%d | slot=%d face=%d points=%d | remaining=%d',
      [getcount(OWNER_STOCK),chosenSlot,face,Cards[idx].value,getcount(OWNER_PC)]));
    Result:=True;
  end;

  function PreferWildToNatural(idx,s:integer):boolean;
  var pointsSlot,points,highest:integer;
  begin
    Result:=False;
    if (getcount(OWNER_PC)<>3) or (getcount(s)<>4) or (CountPCWilds<>2) or
       (CountSlotWilds(s)<>0) or (getcount(OWNER_PLAYER)>=RequiredPickupMatches) or
       not HasGoingOutCanastas(OWNER_PLAYER) or not HasGoingOutCanastas(OWNER_PC) or
       (getcount(OWNER_PC_BUFFER)>0) or (PCTwosSlot>0) or (pcJokerSlot>0) or
       (PCMixedWildSlot>0) then Exit;
    points:=20*CountOwnerTwos(OWNER_PC)+50*CountOwnerJokers(OWNER_PC);
    highest:=20;
    if CountOwnerJokers(OWNER_PC)>0 then highest:=50;
    if highest<=Cards[idx].value then Exit;
    // Do not replace a profitable one-wild completion or a winning finish.
    for pointsSlot:=601 to next6slot-1 do
      if (getcount(pointsSlot)=6) and CanAddRankWild(pointsSlot) then Exit;
    if not HoldBonusFinish(Self,3,points+Cards[idx].value,MIXED_CANASTA_POINTS,'natural plus wilds') then Exit;
    SambaPCLog(Format('WILD plan | S%d | safe natural=%d | bank=%d instead of %d | gain=%d',
      [getcount(OWNER_STOCK),Cards[idx].CardCode,highest,Cards[idx].value,highest-Cards[idx].value]));
    Result:=BankOneWild;
  end;
begin
    PCAddedToMeld:=FALSE;
    CardAdded:=false;
    if PCOpeningMinimum<50 then
    begin
      for n:=1 to MAX do
      begin
        if Cards[n].owner=OWNER_PC then
        begin
          if (CardAdded) then playsound('button2.wav');
          CardAdded:=false;
          // --------------------------        Extend an existing sequence (Samba) ---------------------------------
          for m:=1 to MAX do
          begin
            if (Cards[m].owner>=600) and (CardAdded=false) and (Cards[m].SequenceFlag=1) then
            begin
              if (Cards[n].CardCode>40) and (getcount(Cards[m].owner)<7) and (sicanasta[Cards[m].owner]=0) then
              begin
                if (Cards[n].CardCode=SequenceEndpointCode(m,1)+10) or
                   (Cards[n].CardCode=SequenceEndpointCode(m,0)-10) then
                 begin
                  if HoldFinishingMeld(Self,1,Cards[m].owner,'sequence addition',n) then Break;
                   Cards[n].owner:=Cards[m].owner;
                   Cards[n].SequenceFlag:=1;
                   sort(Cards[m].owner);
                   Cards[n].y:=180;


                     // FlipCard(n);

                   ShowMessageByNumber(16);
                   CardAdded:=TRUE;
                   PCAddedToMeld:=TRUE;
                 end;
              end;
            end; // if Cards[m].owner>600 then
          end; // for m:=1 to MAX do
        end;
      end;// -------------------------------------- Extend an existing sequence (Samba)--------------------

      for n:=1 to MAX do
      begin
        if (Cards[n].owner=OWNER_PC) and (getcount(OWNER_PC)+getcount(8)>PCMeldReserve) then
        begin
          CardAdded:=False;
          for m:=1 to MAX do
          begin
            if (Cards[m].owner>600) and (CardAdded=False) and (Cards[m].SequenceFlag=0) then
            begin
              if (CardsMatchByRank(n,m)) and (Cards[m].CardCode<400) and
                 (not PCProtectSambaCard(n)) and
                 ((getcount(OWNER_DISCARD)<PCAddPauseThreshold) or (aa) or (CountMeldedRank(m,OWNER_PC)>=5) or (PilePickedUp)) then
              begin
                // Add cards if the human player may soon go out
                // Avoid adding cards when the discard pile is large.
                // Keep cards the PC is deliberately holding back.



                // ------------------------------------Add matching-rank cards to an existing meld---------------
                  if PreferWildToNatural(n,Cards[m].owner) then Exit(True);
                  if HoldFinishingMeld(Self,1,Cards[m].owner,'rank addition',n) then Break;
          TraceRankCommit(Self,n,'rank addition');
                  Cards[n].owner:=Cards[m].owner;
                      Cards[n].y:=180;

                    // FlipCard(n);

                  if (UseGerman) then stext[MAXTXT].g:='PC legt '+CardName(Cards[n].CardCode,false)+' an'
                                            else stext[MAXTXT].e:='PC adds '+PCCardDescription(Cards[n].CardCode);
                  ShowMessageByNumber(MAXTXT);
                  CardAdded:=True;
                  PCAddedToMeld:=TRUE;
              end;

              if not ActiveWildCanastasAllowed then Continue;
              // Finish joker and two canastas only if the player is unlikely to go out soon.

                                  // Add a two to complete a twos canasta
              if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) and (PCTwosSlot>0) and
                 (Cards[m].owner=PCTwosSlot) and (CardAdded=False) then
              begin
          if HoldFinishingMeld(Self,1,Cards[m].owner,'two addition',n) then Break;
                Cards[n].owner:=Cards[m].owner;

                    Cards[n].y:=180;

                  // FlipCard(n);

                if UseGerman then ShowMessageByNumber(12) else addtext('PC adds '+PCCardDescription(Cards[n].CardCode)+' to 2s');
                CardAdded:=true;
                PCAddedToMeld:=TRUE;
              end;
                                // Add a joker to complete a joker canasta
              if   (Cards[n].CardCode=500) and (pcjokerslot>0) and
                   (Cards[m].owner=pcjokerslot) and (CardAdded=false) then
              begin
          if HoldFinishingMeld(Self,1,Cards[m].owner,'joker addition',n) then Break;
                Cards[n].owner:=Cards[m].owner;
                    Cards[n].y:=180;
                  // FlipCard(n);

                if UseGerman then ShowMessageByNumber(13) else addtext('PC adds Joker to Jokers');
                CardAdded:=true;
                PCAddedToMeld:=TRUE;
              end;

                      // Add a two or joker to complete a mixed wild-card canasta

              if (Cards[n].CardCode>400)  and
                 (Cards[m].owner=PCMixedWildSlot) and (CardAdded=false) and
                 (sicanasta[Cards[m].owner]=0) and
                 ((getcount(OWNER_DISCARD)<PCAddPauseThreshold) or (aa) or (PilePickedUp)) then
              begin
                 accept:=WildMixAllows(CountOwnerTwos(Cards[m].owner),
                   CountOwnerJokers(Cards[m].owner),Cards[n].CardCode=500);
                if (accept) then
                begin
            if HoldFinishingMeld(Self,1,Cards[m].owner,'mixed wild addition',n) then Break;
                  Cards[n].owner:=Cards[m].owner;
                  if Cards[n].CardCode<500 then Cards[n].joker:=1;
                      Cards[n].y:=180;
                  if UseGerman then ShowMessageByNumber(14) else addtext('PC adds '+PCCardDescription(Cards[n].CardCode)+' to mixed wilds');
                  CardAdded:=true;
                  PCAddedToMeld:=TRUE;
                end;
              end;

            end; // if Cards[m].owner>600 then
          end; // for m:=1 to MAX do
        end;
      end;// for n:=
      // Allocate ordinary-meld wilds only after natural cards have been
      // added. Complete the canasta requiring the fewest wilds first,
      // using twos before Jokers and preserving the legal hand reserve.
      repeat
        bestSlot:=0; bestPriority:=0; bestNeed:=3; BestCardCode:=0; bestCount:=0;
        availableWilds:=CountPCWilds;
        minLeft:=PCMeldReserve;
        if (not HasGoingOutCanastas(OWNER_PC)) and (minLeft<2) then minLeft:=2;
        for slot:=601 to next6slot-1 do
        begin
          cardCount:=getcount(slot);
          if (cardCount<5) or (cardCount>=7) or (sicanasta[slot]<>0) then Continue;
          RankCode:=0;
          for k:=1 to MAX do
            if (Cards[k].owner=slot) and (Cards[k].SequenceFlag=0) and
               (Cards[k].joker=0) and (Cards[k].CardCode>=41) and (Cards[k].CardCode<=144) then
            begin RankCode:=Cards[k].CardCode; Break; end;
          if RankCode=0 then Continue;
          wildCount:=CountSlotWilds(slot);
          need:=7-cardCount;
          if not RankWildsLegal(cardCount-wildCount,wildCount+need) or (availableWilds<need) or
             (getcount(OWNER_PC)+getcount(8)-need<minLeft) then Continue;
          priorityNow:=RankPriority(RankCode,wildCount);
          if (need=bestNeed) and (bestSlot>0) then
            SambaPCLog(Format('WILD compare | S%d | slot=%d priority=%d | slot=%d priority=%d | need=%d',
              [getcount(OWNER_STOCK),bestSlot,bestPriority,slot,priorityNow,need]));
          if (need<bestNeed) or ((need=bestNeed) and (priorityNow>bestPriority)) then
          begin
            bestPriority:=priorityNow; bestSlot:=slot; bestNeed:=need; BestCardCode:=RankCode; bestCount:=cardCount;
          end;
        end;

        // A small hand cannot finish without a pure canasta. Protect
        // natural ranks and a near-ready wild holding while time permits.
        if (bestSlot<>0) and HasGoingOutCanastas(OWNER_PC) and ReserveWilds then Break;
        saveWilds:=False;
        if (bestSlot<>0) and not RequireSambaToGoOut and
           (getcount(OWNER_STOCK)>20) and not PCFinalScoring and
           (not PCScoringUrgent or (getcount(OWNER_PLAYER)>6)) and
           not HasGoingOutCanastas(OWNER_PC) then
        begin
          hasMixed:=False; hasPureNow:=False;
          for slot:=601 to next6slot-1 do
            if getcount(slot)>=7 then
            begin
              if (CountSlotWilds(slot)>0) or
                 ((CountOwnerTwos(slot)>0) and (CountOwnerJokers(slot)>0)) then
                hasMixed:=True
              else hasPureNow:=True;
            end;
          // With no completed canasta, five wilds can still supply the
          // first mixed bonus. Release them if a mixed would allow exit.
          if (hasMixed and ((CountSlotWilds(bestSlot)=0) or (ActiveWildCanastasAllowed and (availableWilds>=5)))) or
             ((ActiveWildCanastasAllowed and (availableWilds>=5)) and not hasPureNow and not PCScoringUrgent) then
          begin
            SambaPCLog('WILD held | pure missing | mixed='+BoolToStr(hasMixed,True)+
              ' | stock='+IntToStr(getcount(OWNER_STOCK))+' | wilds='+IntToStr(availableWilds)+
              ' | slot='+IntToStr(bestSlot)+' | needed='+IntToStr(bestNeed));
            Break;
          end;
        end;
        if (bestSlot<>0) and not RequireSambaToGoOut and
           (getcount(OWNER_PC)+getcount(8)>10) and (getcount(OWNER_STOCK)>20) then
          saveWilds:=(ActiveWildCanastasAllowed and (availableWilds>=5)) or (CountSlotWilds(bestSlot)=0);
        if (bestSlot<>0) and ((getcount(OWNER_STOCK)>65) or saveWilds) and not PCScoringUrgent then
        begin
          // Early wilds are worth retaining unless the completion supplies
          // a missing going-out requirement. Samba rules count any other
          // canasta; original rules require a mixed as well as a pure one.
          if RequireSambaToGoOut then
            needsOrdinaryCompletion:=HasCompletedSamba(OWNER_PC) and not HasGoingOutCanastas(OWNER_PC)
          else
          begin
            hasMixed:=False;
            for slot:=601 to next6slot-1 do
              if (getcount(slot)>=7) and
                 ((CountSlotWilds(slot)>0) or
                  ((CountOwnerTwos(slot)>0) and (CountOwnerJokers(slot)>0))) then
                hasMixed:=True;
            needsOrdinaryCompletion:=not hasMixed;
          end;
          if not needsOrdinaryCompletion then
          begin
            SambaPCLog('WILD allocation deferred | wilds='+IntToStr(availableWilds)+' | stock='+
              IntToStr(getcount(OWNER_STOCK))+' | slot='+IntToStr(bestSlot)+' | needed='+IntToStr(bestNeed)+
              ' | Samba required='+BoolToStr(RequireSambaToGoOut,True));
            Break;
          end;
        end;

        // When a hand may end imminently, bank otherwise stranded wilds
        // only after all attainable canasta bonuses have been considered.
        if (bestSlot=0) and PCFinalScoring and (availableWilds>0) and
           (getcount(OWNER_PC)+getcount(8)>minLeft) then
          for slot:=601 to next6slot-1 do
          begin
            cardCount:=getcount(slot); wildCount:=CountSlotWilds(slot);
            if (cardCount<3) or (cardCount>=7) or (sicanasta[slot]<>0) or
               not RankWildsLegal(cardCount-wildCount,wildCount+1) then Continue;
            RankCode:=0;
            for k:=1 to MAX do
              if (Cards[k].owner=slot) and (Cards[k].SequenceFlag=0) and
                 (Cards[k].joker=0) and (Cards[k].CardCode>=41) and (Cards[k].CardCode<=144) then
              begin RankCode:=Cards[k].CardCode; Break; end;
            if (RankCode<>0) and (cardCount>bestCount) then
            begin
              bestSlot:=slot; bestNeed:=1; BestCardCode:=RankCode; bestCount:=cardCount;
            end;
          end;
        if bestSlot<>0 then
        begin
          if HoldFinishingMeld(Self,bestNeed,bestSlot,'wild allocation') then begin
            SambaPCLog(Format('WILD after hold | S%d | Player cards=%d eligible=%s | PC cards=%d need=%d | final scoring=%s',
              [getcount(OWNER_STOCK),getcount(OWNER_PLAYER),BoolToStr(HasGoingOutCanastas(OWNER_PLAYER),True),
               getcount(OWNER_PC),bestNeed,BoolToStr(PCFinalScoring,True)]));
            if (bestNeed=2) and BankOneWild then PCAddedToMeld:=True
            else if getcount(OWNER_PC)<3 then
              SambaPCLog('WILD partial skipped | preserve discard and next turn')
            else if not PCScoringUrgent then
              SambaPCLog('WILD partial skipped | Player ineligible and no final scoring urgency');
            Break;
          end;
          SambaPCLog('WILD allocation | slot='+IntToStr(bestSlot)+
            ' | cards='+IntToStr(bestCount)+' | wilds='+IntToStr(bestNeed)+
            ' | completes='+BoolToStr(bestCount+bestNeed=7,True));
          for k:=1 to bestNeed do
          begin
            bestCard:=0;
            for n:=1 to MAX do
              if (Cards[n].owner=OWNER_PC) and (Cards[n].CardCode>400) and
                 ((bestCard=0) or (Cards[n].CardCode<Cards[bestCard].CardCode)) then bestCard:=n;
            if bestCard=0 then Break;
            addedType:=Cards[bestCard].CardCode;
            Cards[bestCard].owner:=bestSlot;
            Cards[bestCard].CardCode:=BestCardCode;
            Cards[bestCard].joker:=1;
            Cards[bestCard].y:=180;
            if UseGerman then ShowMessageByNumber(15)
            else addtext('PC adds '+PCCardDescription(addedType)+' to '+CardName(BestCardCode,True)+'s');
            PCAddedToMeld:=True;
          end;
          if bestCard=0 then bestSlot:=0;
        end;
      until bestSlot=0;
    end; // if PCOpeningMinimum<50 then
   Result:=PCAddedToMeld;
end;


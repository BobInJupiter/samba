// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA - ENGLISH SOURCE GUIDE
  Module: pc.pas
  Name in English: Computer player
  Purpose: Coordinates the computer turn, drawing, melding, and discarding.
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




//---------------------------------------------------------------------------------------------
// Computer turn
//---------------------------------------------------------------------------------------------

// PlayPCTurn = "computer takes its turn".
// Handles drawing or buying the discard pile, red threes, melding,
// deciding whether to go out, and choosing a discard.


// Test 27 diagnostic: append PC decisions to a plain-text log in the game folder.
// Logging failures must never interrupt gameplay. Disable by setting to FALSE.
const SAMBA_PC_DIAGNOSTICS = TRUE;
procedure SambaPCLog(const Detail: string);
begin
  if not SAMBA_PC_DIAGNOSTICS then Exit;
  SambaWriteDiagnostic('Samba_PC_Diagnostics.log','SambaPCLog',
    FormatDateTime('yyyy-mm-dd hh:nn:ss',Now)+' | '+Detail);
  Form1.pcDiagInitialized:=True;
end;
{$I pcEndgameTrace.inc}
{$I pcGameDecision.inc}
// Diagnostic-only snapshot of PC hand and chosen Samba opportunity.
// Never modifies cards or influences the PC decision routines.
procedure SambaPCStrategySnapshot(const Phase:string);
var suit,startRank,held,score,n,rank,s,st,c,v,ignoredSuit:integer;
    HandCardText,protectedCards,missing:string;
    q,committed,pile,heldCopies:integer;
    suitName:string;
begin
  if not SAMBA_PC_DIAGNOSTICS then Exit;
  Form1.EvaluatePCSamba(suit,startRank,held,score);
  case suit of
    1:suitName:='D'; 2:suitName:='H'; 3:suitName:='S'; 4:suitName:='C';
  else suitName:='none'; end;
  HandCardText:=''; protectedCards:='';
  for n:=1 to MAX do
    if Form1.Cards[n].owner=OWNER_PC then
    begin
      if HandCardText<>'' then HandCardText:=HandCardText+',';
      HandCardText:=HandCardText+IntToStr(Form1.Cards[n].CardCode)+'#'+IntToStr(n);
      if Form1.PCReserveRankCard(n) then
      begin
        if protectedCards<>'' then protectedCards:=protectedCards+',';
        rank:=Form1.Cards[n].CardCode div 10;
        protectedCards:=protectedCards+IntToStr(rank)+Copy('DHSC',Form1.Cards[n].CardCode mod 10,1)+'#'+IntToStr(n);
      end;
    end;
  for s:=1 to 4 do
  begin
    Form1.EvaluatePCSambaAfterRank(0,ignoredSuit,st,c,v,s);
    if ignoredSuit<>0 then
      SambaPCLog('SUIT | '+Copy('DHSC',s,1)+' '+IntToStr(st)+'-'+IntToStr(st+6)+
        ' | held='+IntToStr(c)+' | score='+IntToStr(v));
  end;
  missing:='';
  if suit>0 then for rank:=startRank to startRank+6 do
  begin
    committed:=0; pile:=0; heldCopies:=0;
    for q:=1 to MAX do if Form1.Cards[q].OriginalCardCode=rank*10+suit then
    begin
      if Form1.Cards[q].owner=OWNER_PC then Inc(heldCopies);
      if (Form1.Cards[q].owner>=500) and (Form1.Cards[q].owner<700) then Inc(committed);
      if Form1.Cards[q].owner=OWNER_DISCARD then Inc(pile);
    end;
    if heldCopies=0 then missing:=missing+' '+IntToStr(rank)+':table='+IntToStr(committed)+',pile='+IntToStr(pile);
  end;
  SambaPCLog('AVAILABILITY | stock='+IntToStr(Form1.getcount(OWNER_STOCK))+' | absent from hand:'+missing);
  SambaPCLog(Phase+' | hand='+IntToStr(Form1.getcount(OWNER_PC))+
    ' | target='+suitName+' '+IntToStr(startRank)+'-'+IntToStr(startRank+6)+
    ' | held='+IntToStr(held)+' of 7 | score='+IntToStr(score)+
    ' | protected=['+protectedCards+'] | cards typ#index=['+HandCardText+']');
end;

procedure TForm1.PlayPCTurn;   //
var DiscardIndex,i,n,count:integer;
    reserved1,reserved2,ss,st,sc,sv,r,runStart,runLen,bestStart,bestLen,k,pts:integer;
    seqCards:array[4..14] of integer;
    previousTop, selectedPhysical:integer;
    selectedName:string;
    PCTookDiscardPile,PCAddedToMeld,PCMadeMeld,MeldAllAvailable,wasUnopened: boolean;
    ownerBefore:array[1..MAX] of integer;
    protectedBefore:array[1..MAX] of boolean;
    traceN:integer;


  // A what-if score only. No rule reads, sorting, or move selection.
  procedure LogEndgame(const phase:string; includeReserve:boolean);
  const EstimatedCardValue=10;
  var idx,held,heldPoints,playerCount,target,playerTable,pcTable,
      playerRed,pcRed,penalty,playerTotal,pcTotal,margin,stock:integer;
      playerOnTable,pcOnTable:boolean;
      advice:string;
      viable:integer; required,completed,eligible:boolean;
  begin
    if not SAMBA_PC_DIAGNOSTICS then Exit;
    held:=0; heldPoints:=0; playerCount:=0; stock:=0;
    playerOnTable:=False; pcOnTable:=False;
    for idx:=1 to MAX do
    begin
      if (Cards[idx].owner=OWNER_PC) or
         (includeReserve and (Cards[idx].owner=8) and
          ((idx=reserved1) or (idx=reserved2))) then
      begin
        Inc(held);
        Inc(heldPoints,Cards[idx].value);
      end
      else if Cards[idx].owner=OWNER_PLAYER then Inc(playerCount)
      else if Cards[idx].owner=OWNER_STOCK then Inc(stock)
      else if (Cards[idx].owner>=500) and (Cards[idx].owner<=next5slot) then playerOnTable:=True
      else if (Cards[idx].owner>=600) and (Cards[idx].owner<=next6slot) then pcOnTable:=True;
    end;
    if b10000 then target:=10000 else target:=15000;
    // Ignore previous-hand display components on an empty table.
    playerTable:=0; playerRed:=0; pcTable:=0; pcRed:=0;
    if playerOnTable then
    begin
      playerTable:=playerMeldCards+playerBlackThrees+playerCanastaBonus;
      playerRed:=PlayerRedThreeScore; // already signed by countPoints
    end;
    if pcOnTable then
    begin
      pcTable:=pcMeldCards+pcBlackThrees+pcCanastaBonus;
      pcRed:=Abs(PCRedThreeScore);
      if pcRed=600 then pcRed:=1000; // all six when PC goes out
    end;
    viable:=TraceSambaState(Self,phase,stock,playerCount,required,completed,eligible);
    if (held>10) and (playerCount>3) and (stock>20) and
       (PlayerGamePoints+playerTable+playerRed<target) and
       (PCGamePoints+pcTable+pcRed+GOING_OUT_BONUS<target) then Exit;

    // Freeze the table. Extra melds and a final discard are not predicted.
    // Early meld fines are already in the running game score.
    penalty:=playerCount*EstimatedCardValue;
    playerTotal:=PlayerGamePoints+playerTable+playerRed-penalty;
    pcTotal:=PCGamePoints+pcTable+pcRed+GOING_OUT_BONUS;
    margin:=pcTotal-playerTotal;
    if required and not completed and (viable=0) then advice:='maximize hand score (Samba blocked)'
    else if required and not completed then advice:='develop Samba'
    else if not eligible then advice:='complete required canastas'
    else if (playerTotal<target) and (pcTotal<target) then advice:='continue game'
    else if margin=0 then advice:='projected tie'
    else if margin<0 then advice:='consider delay'
    else advice:='favor closing';
    SambaPCLog('ENDGAME | '+phase+' | S'+IntToStr(stock)+
      ' | target='+IntToStr(target)+' | PC cards='+IntToStr(held)+
      ' value='+IntToStr(heldPoints)+' | Player cards='+IntToStr(playerCount)+
      ' | PC base='+IntToStr(PCGamePoints)+' table='+IntToStr(pcTable)+
      ' red='+IntToStr(pcRed)+' out='+IntToStr(GOING_OUT_BONUS)+
      ' | Player base='+IntToStr(PlayerGamePoints)+' table='+IntToStr(playerTable)+
      ' red='+IntToStr(playerRed)+' estPenalty='+IntToStr(penalty)+
      ' | if PC out on current table: PC='+IntToStr(pcTotal)+
      ' Player~'+IntToStr(playerTotal)+' PC margin~'+IntToStr(margin)+
      ' | '+advice);
  end;


  // An eligible small hand can spend a wild on a legal pair to get
  // closer to going out. Complete canastas first and retain strong Sambas.
  procedure FinishSmallHand;
  var n,r,idx,rankCount,handCount,bestIndex,bestValue,twos,jokers:integer;
  begin
    if (iRound=0) or not HasGoingOutCanastas(OWNER_PC) then Exit;
    if (getcount(OWNER_PLAYER)<10) and (getcount(OWNER_PLAYER)>5) and
       not PCScoringUrgent and ((getcount(OWNER_PC)>4) or
       (PCGamePreference(Self,'small hand')<>fpClose)) then Exit;
    repeat
      handCount:=getcount(OWNER_PC);
      if (handCount<3) or (handCount>7) then Exit;
      twos:=CountOwnerTwos(OWNER_PC); jokers:=CountOwnerJokers(OWNER_PC);
      if twos+jokers=0 then Exit;
      bestIndex:=0; bestValue:=-1;
      for r:=4 to 14 do
      begin
        idx:=0; rankCount:=0;
        for n:=1 to MAX do
          if (Cards[n].owner=OWNER_PC) and (Cards[n].CardCode div 10=r) and
             not PCReserveRankCard(n) then
          begin
            Inc(rankCount); idx:=n;
          end;
        if (rankCount=2) and (idx<>0) then
          if (CountMeldedRank(idx,OWNER_PC)=0) and (not PCAlreadyHasRankMeld(Cards[idx].CardCode)) and
             (Cards[idx].value>bestValue) then
          begin bestIndex:=idx; bestValue:=Cards[idx].value; end;
      end;
      if bestIndex=0 then Exit;
      if HoldFinishingMeld(Self,3,0,'pair plus wild') then Exit;
      SambaPCLog('FINISH | pair plus wild | rank='+IntToStr(Cards[bestIndex].CardCode div 10)+
        ' | hand='+IntToStr(handCount)+' | opponent='+IntToStr(getcount(OWNER_PLAYER)));
      if UseGerman then addtext('PC legt '+CardName(Cards[bestIndex].CardCode,true)+' aus');
      if twos>0 then CommitPCRankMeld(bestIndex,0,0,1,True)
                else CommitPCRankMeld(bestIndex,0,1,0,True);
      PCMeldRect.y:=display^.h-PCMeldRectY;
      PCMeldRect.x:=display^.w-100;
      ArrangeAndScorePCMelds(0);
      if getcount(OWNER_PC)>=handCount then Exit;
    until getcount(OWNER_PC)<=1;
  end;

  // Bank every complete seven-card sequence before rank melding can
  // consume its cards. Re-scan after each transfer; retain a legal hand
  // until the computer has satisfied the going-out requirements.
  procedure CompleteHandSambas;
  var n,count:integer;
  begin
    if iRound=0 then Exit;
    // Let the combined opening planner qualify an optional Samba.
    if not RequireSambaToGoOut and (PCOpeningMinimum>15) then Exit;
    repeat
      count:=0;
      if (getcount(OWNER_PC)>=9) or
         (RequireSambaToGoOut and (getcount(OWNER_PC)>=7) and
          (HasGoingOutCanastas(OWNER_PC) or
           ((not HasCompletedSamba(OWNER_PC)) and
            (PCPureCanastaCount+PCMixedCanastaCount>0)))) then
      begin
        n:=1;
        while (n<=MAX) and (count<7) do
        begin
          if (Cards[n].owner=OWNER_PC) and (Cards[n].CardCode>=41) and
             (Cards[n].CardCode<=144) then count:=CheckPCSequence(n,7,PCOpeningMinimum);
          Inc(n);
        end;
      end;
      if count=7 then
      begin
        ShowMessageByNumber(22);
        for n:=1 to MAX do
          if Cards[n].owner=7 then
          begin
            Cards[n].owner:=next6slot;
            Cards[n].y:=80;
          end;
        sort(next6slot);
        Inc(next6slot);
        PCMeldRect.y:=display^.h-PCMeldRectY;
        PCMeldRect.x:=display^.w-100;
        RecordOpeningPoints(OWNER_PC);
        PCOpeningMinimum:=15;
        ArrangeAndScorePCMelds(0);
        SambaPCLog('SAMBA | completed seven-rank hand sequence melded');
      end;
    until count<>7;
  end;

  // Commit exactly seven legal wild cards before ordinary melds spend them.
  // Preserve an existing unfinished wild meld, and leave a legal discard reserve.
  procedure CompleteWildCanasta;
  var twos,jokers,t,j,k,slot,kind,bestKind,bestT,bestJ,bestBonus,bonus,
      existing,need,haveT,haveJ,minimumLeft:integer;
  begin
    if (iRound=0) or not ActiveWildCanastasAllowed then Exit;
    twos:=CountOwnerTwos(OWNER_PC); jokers:=CountOwnerJokers(OWNER_PC);
    minimumLeft:=2;
    if HasGoingOutCanastas(OWNER_PC) then minimumLeft:=1;
    bestKind:=0; bestBonus:=0; bestT:=0; bestJ:=0;
    for kind:=1 to 3 do
    begin
      case kind of
        1:slot:=PCTwosSlot;
        2:slot:=pcjokerslot;
        3:slot:=PCMixedWildSlot;
      end;
      existing:=0; haveT:=0; haveJ:=0;
      if slot>0 then
      begin
        existing:=getcount(slot);
        if existing>=7 then Continue;
        haveT:=CountOwnerTwos(slot); haveJ:=CountOwnerJokers(slot);
        if haveT+haveJ<>existing then Continue;
      end;
      need:=7-existing;
      if getcount(OWNER_PC)-need<minimumLeft then Continue;
      for t:=0 to need do
      begin
        j:=need-t;
        if (t>twos) or (j>jokers) then Continue;
        if (kind=1) and (haveJ+j<>0) then Continue;
        if (kind=2) and (haveT+t<>0) then Continue;
        if kind=3 then
        begin
          if (haveT+t=0) or (haveJ+j=0) or (PCOpeningMinimum>15) then Continue;
          if not WildMixAllows(haveT+t,haveJ+j-1,True) then Continue;
        end;
        if (PCOpeningMinimum>15) and (20*t+50*j<PCOpeningMinimum) then Continue;
        case kind of
          1:bonus:=TWOS_CANASTA_POINTS;
          2:bonus:=PURE_JOKER_CANASTA_POINTS;
          3:bonus:=MIXED_WILD_CANASTA_POINTS;
        end;
        if bonus>bestBonus then
        begin
          bestBonus:=bonus; bestKind:=kind; bestT:=t; bestJ:=j;
        end;
      end;
    end;
    if bestKind=0 then Exit;
    if HoldBonusFinish(Self,bestT+bestJ,20*bestT+50*bestJ,bestBonus,'wild priority') then Exit;
    case bestKind of
      1:slot:=PCTwosSlot;
      2:slot:=pcjokerslot;
      3:slot:=PCMixedWildSlot;
    end;
    if slot=0 then
    begin
      slot:=next6slot; Inc(next6slot);
      case bestKind of
        1:PCTwosSlot:=slot;
        2:pcjokerslot:=slot;
        3:PCMixedWildSlot:=slot;
      end;
    end;
    SambaPCLog('WILD PRIORITY | slot='+IntToStr(slot)+' | twos='+IntToStr(bestT)+
      ' | jokers='+IntToStr(bestJ)+' | bonus='+IntToStr(bestBonus));
    for k:=1 to MAX do
      if Cards[k].owner=OWNER_PC then
      begin
        if (Cards[k].CardCode>400) and (Cards[k].CardCode<500) and (bestT>0) then
        begin
          Cards[k].owner:=slot; Cards[k].y:=180; Dec(bestT);
        end
        else if (Cards[k].CardCode=500) and (bestJ>0) then
        begin
          Cards[k].owner:=slot; Cards[k].y:=180; Dec(bestJ);
        end;
      end;
    RecordOpeningPoints(OWNER_PC);
    PCOpeningMinimum:=15;
    sort(slot);
    PCMeldRect.y:=display^.h-PCMeldRectY;
    PCMeldRect.x:=display^.w-100;
    ArrangeAndScorePCMelds(0);
  end;
begin
  if (PCGoingOut=false) and (PlayerGoingOut=false) and (StockExhausted=FALSE) then
  begin
  PCCompletionHolding:=False;
  LogEndgame('before pickup',False);
  SambaPCStrategySnapshot('TURN before pickup decision');
  for traceN:=1 to MAX do
  begin
    ownerBefore[traceN]:=Cards[traceN].owner;
    protectedBefore[traceN]:=(Cards[traceN].owner=OWNER_PC) and PCProtectSambaCard(traceN);
  end;
  PCTookDiscardPile:=false;
  if iRound>0 then PCTookDiscardPile:=TryPCDiscardPilePickup;
  if PCTookDiscardPile then SambaPCLog('DPPU accepted')
  else SambaPCLog('DPPU not taken; stock draw follows');
  for traceN:=1 to MAX do
    if (ownerBefore[traceN]=OWNER_PC) and (Cards[traceN].owner<>OWNER_PC) then
      SambaPCLog('DPPU used hand card | typ='+IntToStr(Cards[traceN].CardCode)+
        ' | index='+IntToStr(traceN)+' | old owner=PC | new owner='+
        IntToStr(Cards[traceN].owner)+' | protected before='+
        BoolToStr(protectedBefore[traceN],True));

  if PCTookDiscardPile=FALSE then    // Computer draws two cards
  begin
    if not PrepareStockDraw(2) then Exit;
    i:=TopStockIndex;
    if i=0 then Exit;
    Cards[i].owner:=OWNER_PC;
    SambaPCLog('STOCK draw 1 | card='+IntToStr(Cards[i].CardCode));
    i:=TopStockIndex;
    if i=0 then Exit;
    Cards[i].owner:=OWNER_PC;
    SambaPCLog('STOCK draw 2 | card='+IntToStr(Cards[i].CardCode));
    UpdatePileCounts;
  end;
  sort(OWNER_PC);
  SambaPCLog('TURN start | hand=' + IntToStr(getcount(OWNER_PC)) +
    ' | wild canastas='+BoolToStr(ActiveWildCanastasAllowed,True)+
    ' | pure=' + IntToStr(PCPureCanastaCount) +
    ' | mixed=' + IntToStr(PCMixedCanastaCount));
  if (PCPureCanastaCount>0) and (PCMixedCanastaCount=0) then
    SambaPCLog('STRATEGY | pure complete, mixed missing: prioritize mixed canasta');

  //for n:=1 to 100 do movecards;

  while PCRedThreeIndex>0 do  MeldPCRedThree(PCRedThreeIndex); // Computer checks for a red 3

  // Bank a full run before rank melds can take its only copy.
  CompleteHandSambas;

  // Bank a consecutive portion of the chosen Samba when scoring is urgent.
  if (iRound>0) and PCFinalScoring and RequireSambaToGoOut and
     (not HasCompletedSamba(OWNER_PC)) then
  begin
    EvaluatePCSamba(ss,st,sc,sv);
    if (ss>0) and (sc>=4) then
    begin
      for r:=4 to 14 do seqCards[r]:=0;
      for n:=1 to MAX do
        if (Cards[n].owner=OWNER_PC) and (Cards[n].CardCode mod 10=ss) and
           (Cards[n].CardCode div 10>=st) and (Cards[n].CardCode div 10<=st+6) then
          seqCards[Cards[n].CardCode div 10]:=n;
      bestLen:=0; runLen:=0; runStart:=st; bestStart:=st;
      for r:=st to st+6 do
      begin
        if seqCards[r]=0 then runLen:=0 else
        begin
          if runLen=0 then runStart:=r;
          Inc(runLen);
          if runLen>bestLen then begin bestLen:=runLen; bestStart:=runStart; end;
        end;
      end;
      // Do not create a second overlapping table sequence in this suit.
      for n:=1 to MAX do
        if (Cards[n].owner>=601) and (Cards[n].owner<700) and
           (Cards[n].SequenceFlag=1) and (Cards[n].CardCode mod 10=ss) and
           (sicanasta[Cards[n].owner]=0) then bestLen:=0;
      if (bestLen>=4) and (bestLen<=6) and (getcount(OWNER_PC)-bestLen>=2) then
      begin
        pts:=0;
        for r:=bestStart to bestStart+bestLen-1 do Inc(pts,Cards[seqCards[r]].value);
        if pts>=PCOpeningMinimum then
        begin
          for r:=bestStart to bestStart+bestLen-1 do
          begin
            k:=seqCards[r]; Cards[k].owner:=next6slot;
            Cards[k].SequenceFlag:=1; Cards[k].y:=80;
          end;
          sort(next6slot); Inc(next6slot);
          RecordOpeningPoints(OWNER_PC);
          PCOpeningMinimum:=15;
          ArrangeAndScorePCMelds(0);
          SambaPCLog('SAMBA | urgent partial sequence banked | cards='+IntToStr(bestLen));
        end;
      end;
    end;
  end;

  CompleteWildCanasta;

  SambaPCStrategySnapshot('AFTER pickup/draw before melding');
  // Keep two cards outside automatic PC melding until the discard decision.
  // Unless the PC is already eligible to go out, one must survive its discard.
  // Owner 8 is a temporary holding area, restored before the turn ends.
  reserved1:=0;
  reserved2:=0;
  LogEndgame('before rank melds',False);
  if not HasGoingOutCanastas(OWNER_PC) and (PCMeldReserve=0) then
  begin
    for n:=1 to MAX do
      if (Cards[n].owner=OWNER_PC) and
         (not PCProtectSambaCard(n)) and
         ((reserved1=0) or (Cards[n].value<Cards[reserved1].value)) then
        reserved1:=n;
    if reserved1<>0 then
      Cards[reserved1].owner:=8;
    for n:=1 to MAX do
      if (Cards[n].owner=OWNER_PC) and
         (not PCProtectSambaCard(n)) and
         ((reserved2=0) or (Cards[n].value<Cards[reserved2].value)) then
        reserved2:=n;
    if reserved2<>0 then
      Cards[reserved2].owner:=8;
  end;

  if iRound>0 then   // Do not meld or add cards in round one
  begin
    MeldAllAvailable:=PCCouldGoOut;
    // An eligible small hand should shed meldable cards even with a large pile.
    if HasGoingOutCanastas(OWNER_PC) and ((getcount(OWNER_PC)<=10) or PCFinalScoring or
       (PCGamePreference(Self,'rank priority')=fpClose)) then
      MeldAllAvailable:=True;


    SambaPCLog('STRATEGY | near Samba protection; meld reserve='+IntToStr(PCMeldReserve));
    SambaPCStrategySnapshot('BEFORE rank melds');
    for traceN:=1 to MAX do
    begin
      ownerBefore[traceN]:=Cards[traceN].owner;
      protectedBefore[traceN]:=(Cards[traceN].owner=OWNER_PC) and PCProtectSambaCard(traceN);
    end;
    PCAddedToMeld:=False;
    wasUnopened:=PCOpeningMinimum>15;
    PCMadeMeld:=TryPCMelds(MeldAllAvailable);  // Computer meld
    for traceN:=1 to MAX do
      if (ownerBefore[traceN]=OWNER_PC) and (Cards[traceN].owner<>OWNER_PC) then
        SambaPCLog('RANK MELD consumed | typ='+IntToStr(Cards[traceN].CardCode)+
          ' | index='+IntToStr(traceN)+' | new owner='+IntToStr(Cards[traceN].owner)+
          ' | protected before='+BoolToStr(protectedBefore[traceN],True));
    SambaPCStrategySnapshot('AFTER rank melds');

    // An ordinary opening can unlock an already-held mixed wild canasta.
    // Give it priority before a rank meld can consume the needed wilds.
    if wasUnopened and PCMadeMeld and (PCOpeningMinimum=15) then CompleteWildCanasta;

    for traceN:=1 to MAX do
    begin
      ownerBefore[traceN]:=Cards[traceN].owner;
      protectedBefore[traceN]:=(Cards[traceN].owner=OWNER_PC) and PCProtectSambaCard(traceN);
    end;
    LogEndgame('before additions',True);
    if (PCCanAddToMeld) then PCAddedToMeld:=TryPCAddToMelds(MeldAllAvailable);  // Computer adds to melds
    for traceN:=1 to MAX do
      if (ownerBefore[traceN]=OWNER_PC) and (Cards[traceN].owner<>OWNER_PC) then
        SambaPCLog('ADD TO MELD consumed | typ='+IntToStr(Cards[traceN].CardCode)+
          ' | index='+IntToStr(traceN)+' | new owner='+IntToStr(Cards[traceN].owner)+
          ' | protected before='+BoolToStr(protectedBefore[traceN],True));
    SambaPCStrategySnapshot('AFTER add-to-meld');

    // Reconsider legal rank canastas after adding cards, especially when
    // the opponent can go out. One bounded extra pass, never a second opening.
    if PCScoringUrgent and (PCOpeningMinimum=15) then
      if TryPCMelds(True) then
      begin
        PCMadeMeld:=True;
        SambaPCStrategySnapshot('AFTER defensive rank reconsideration');
      end;
    if (PCAddedToMeld) or (PCMadeMeld) or(PCTookDiscardPile) then
    begin
      PCMeldRect.y:=display^.h-PCMeldRectY;
      PCMeldRect.x:=display^.w-100;
      ArrangeAndScorePCMelds(0);
    end;

    if not RequireSambaToGoOut then
    begin
      count:=0;
      n:=1;
      while (n<MAX) and (count<iSC) do   // Look for a sequence
      begin
        if (Cards[n].owner=4) and (Cards[n].CardCode>40) and (Cards[n].CardCode<400) then count:=CheckPCSequence(n,iSC,PCOpeningMinimum);
        n:=n+1;
      end;
      if count>=iSC then // Computer melds a sequence
      begin
        ShowMessageByNumber(22);
        for n:=1 to MAX do
        begin
            if Cards[n].owner=7 then
            begin
              Cards[n].owner:=next6slot;
              Cards[n].y:=80;
            end;
        end;
        sort(next6slot);
        next6slot:=next6slot+1;
        PCMeldRect.y:=display^.h-PCMeldRectY;
        PCMeldRect.x:=display^.w-100;
        RecordOpeningPoints(OWNER_PC);
        PCOpeningMinimum:=15;
        ArrangeAndScorePCMelds(0);
        if iSC<7 then Inc(iSC);// Never require an illegal eight-card sequence
      end;

    end;
  end; // End of the first-round melding section.

  // Restore the protected cards before selecting a discard. If the
  // PC completed its required canastas during melding, it may now go out.
  if reserved1<>0 then Cards[reserved1].owner:=OWNER_PC;
  if reserved2<>0 then Cards[reserved2].owner:=OWNER_PC;
  if (reserved1<>0) or (reserved2<>0) then sort(OWNER_PC);

  // An ordinary opening or wild canasta may have unlocked a sequence
  // whose card points alone did not meet the initial opening minimum.
  if (iRound>0) and (PCOpeningMinimum=15) then
  begin
    EvaluatePCSamba(ss,st,sc,sv);
    if sc=7 then CompleteHandSambas;
  end;

  LogEndgame('before finish',False);
  FinishSmallHand;

      // Computer checks whether it can go out
  if HasGoingOutCanastas(OWNER_PC) then
  begin
    count:=CountExactCards(33,OWNER_PC)+CountExactCards(34,OWNER_PC);
    if (count>=3) and (getcount(OWNER_PC)=count+1) and
       not HoldFinishingMeld(Self,count,0,'black threes with discard') then
    begin
      for n:=1 to MAX do
        if (Cards[n].owner=OWNER_PC) and ((Cards[n].CardCode=33) or (Cards[n].CardCode=34)) then
          Cards[n].owner:=next6slot;
      Inc(next6slot);
      ArrangeAndScorePCMelds(0);
      PCGoingOut:=True;
      SambaPCLog('FINISH | black threes melded with one final discard');
    end;
           // The computer may delay going out if the human has no canasta, allowing more time to collect cards.
           // However, it may go out if the human still holds at least ten cards,
           // or if the combined draw pile and discard pile are nearly exhausted.
    if (PlayerPureCanastaCount+PlayerMixedCanastaCount>0) or
       (getcount(OWNER_PLAYER)>=10) or (getcount(OWNER_STOCK)+getcount(OWNER_DISCARD)<10) or PCFinalScoring or
       ((getcount(OWNER_PC)>=3) and (OnlyBlackThreesLeft(OWNER_PC) or
       (ActiveWildCanastasAllowed and (CountPCWilds=getcount(OWNER_PC)))) and
       (PCGamePreference(Self,'special finish')=fpClose)) then
    begin
      if getcount(OWNER_PC)=0 then PCGoingOut:=true // With zero cards remaining, the computer can go out.
      else                                      // A black three may also be the final discard.
      if (getcount(OWNER_PC)=1) then PCGoingOut:=true
      else
      begin                  // Meld the remaining black threes and go out.
        if OnlyBlackThreesLeft(OWNER_PC) and
           not HoldFinishingMeld(Self,getcount(OWNER_PC),0,'black threes') then
        begin
          PCGoingOut:=true;
          for n:=1 to MAX do
          begin
            if (Cards[n].owner=OWNER_PC) then
            begin
              Cards[n].owner:=next6slot;
            end;
          end;
          ArrangeAndScorePCMelds(0);
        end;                 // Meld remaining wild cards and go out.
        if ActiveWildCanastasAllowed and (getcount(OWNER_PC)>2) and (CountPCWilds=getcount(OWNER_PC)) and
           not HoldFinishingMeld(Self,getcount(OWNER_PC),0,'remaining wilds') then
        begin
          PCGoingOut:=true;
          for n:=1 to MAX do
          begin
            if (Cards[n].owner=OWNER_PC) then
            begin
              Cards[n].owner:=next6slot;
            end;
          end;
          ArrangeAndScorePCMelds(0);
        end;
      end;
    end;
  end;


  SambaPCStrategySnapshot('AFTER all melds');
  SambaPCLog('AFTER MELDS | hand=' + IntToStr(getcount(OWNER_PC)) +
    ' | pure=' + IntToStr(PCPureCanastaCount) +
    ' | mixed=' + IntToStr(PCMixedCanastaCount) +
    ' | may-go-out=' + BoolToStr(HasGoingOutCanastas(OWNER_PC), TRUE));

  // Never end a PC turn with an empty hand unless the hand is legally over.
  // The old strategic-delay branch could discard the sole remaining card
  // despite having the necessary canastas, leaving zero concealed cards.
  if (getcount(OWNER_PC)=1) and HasGoingOutCanastas(OWNER_PC) then
  begin
    PCGoingOut:=true;
    SambaPCLog('FINAL CARD | legal going out via final discard');
  end;
  if (getcount(OWNER_PC)=1) and (not PCGoingOut) then
  begin
    // Keep the final card when going out is not legal.
    SambaPCLog('PASS without discard | hand=' + IntToStr(getcount(OWNER_PC)) +
      ' | top index=' + IntToStr(TopDiscardIndex));
    RecordMessageHistory('PC must pass, your turn');
    sInfo:='PC must pass, your turn';
    iRound:=1;
    TurnDrawCounter:=1;
    Exit;
  end;

  if getcount(OWNER_PC)>0 then           // Computer discards a card.
  begin
    previousTop:=TopDiscardIndex;
    DiscardIndex:=ChoosePCDiscard;
    selectedPhysical:=0;
    selectedName:='';
    if (DiscardIndex>=1) and (DiscardIndex<=MAX) then
    begin
      selectedPhysical:=Cards[DiscardIndex].physicalId;
      selectedName:=CardName(Cards[DiscardIndex].CardCode,false);
    end;
    SambaPCLog('DISCARD | target protected='+BoolToStr(PCProtectSambaCard(DiscardIndex),True));
    SambaPCLog('selected ' + selectedName +
      ' | physical ID=' + IntToStr(selectedPhysical) +
      ' | prior top ID=' + IntToStr(Cards[previousTop].physicalId));
    if (DEBUG) then addtext('PC wirft ab Karte Nr: '+CardName(Cards[DiscardIndex].CardCode,false));

    Cards[DiscardIndex].owner:=OWNER_DISCARD;
    DiscardIndex:=MoveCardToTop(DiscardIndex);

    if (Cards[DiscardIndex].CardCode>400) then
    begin
        if (Cards[DiscardIndex].CardCode>400) then RequiredPickupMatches:=3;
        RotateCard(DiscardIndex);
    end;
    PositionDiscard(DiscardIndex);
    SambaPCLog('logical top ' + CardName(Cards[TopDiscardIndex].CardCode,false) +
      ' | physical ID=' + IntToStr(Cards[TopDiscardIndex].physicalId) +
      ' | array index=' + IntToStr(TopDiscardIndex) +
      ' | selected ID=' + IntToStr(selectedPhysical));
    pcDiscardRenderPending:=true;
    ArrangeHands(1);
    // Test 30: display the final discard even when the PC is going out.
    // The review dialog redraws synchronously before normal turn cleanup.
    ShowDiscardPile:=TRUE;
  end else PCGoingOut:=HasGoingOutCanastas(OWNER_PC);
  //PCGoingOut:=FALSE;

  SambaPCStrategySnapshot('TURN end');
  if PCGoingOut then LogEndgame('PC going out',False);
  if PCGoingOut then SambaPCLog('TURN end | PC GOES OUT')
  else SambaPCLog('TURN end | PC continues | hand=' + IntToStr(getcount(OWNER_PC)));

  if (PCGoingOut) then PCGoesOut
  else
  begin
    // ShowMessageByNumber(23);   // Card discarded

    iRound:=1;
    TurnDrawCounter:=1;                                   // Return control to the human player.
    playsound('click1.wav');
    for n:=1 to MAX do
    begin
      if PlayerHasTakenTurn and (Cards[n].owner=OWNER_PLAYER) and (Cards[n].CardCode<33) then
      begin
           ShowMessageByNumber(28);           // The human player has not laid down a red three.
           playsound('error_f.wav');
           PlayerGamePoints:=PlayerGamePoints-100;
      end;
    end;

    PlayerPilePickupPermission:=0;
    // 2026-11-03: An opening pickup may itself provide the opening meld.
    // This first pass supports a qualifying single-rank opening group.
    if (CheckDiscardPickup(DiscardIndex,OWNER_PLAYER)>=RequiredPickupMatches) and
       (Cards[DiscardIndex].CardCode>40) and (Cards[DiscardIndex].CardCode<400) and
       ((OpeningState=1) or
        ((CheckDiscardPickup(DiscardIndex,OWNER_PLAYER)+1)*Cards[DiscardIndex].value>=PlayerOpeningMinimum)) then
    begin
      PlayerPilePickupPermission:=1; // The human player is eligible to take the discard pile.
      ShowDiscardPile:=TRUE;
      ShowStockPile:=TRUE;
    end
    else
    begin
      ShowStockPile:=TRUE;
      ShowDiscardPile:=FALSE;
    end;
    UpdatePileCounts;
    if (StockPileCount=0) and (DiscardPileCount<=1) then
      PrepareStockDraw(2);
    if not StockExhausted then
    begin
      if (StockPileCount=0) and (DiscardPileCount>1) then
        sInfo:='Stock empty - draw to replenish from discard pile'
      else if (UseGerman) then sInfo:='2 karten ziehen'
      else sInfo:='draw 2 cards';
    end;
    // StockLabel.Caption:=IntToStr(StockPileCount);
    // DiscardLabel.Caption:=IntToStr(DiscardPileCount)+' ['+IntToStr(RequiredPickupMatches)+']';
  end;
  end;
end;    // End of the computer-turn routine.


{$I  pcCreateMelds.pas }
{$I  pcAddToMelds.pas }



// Check whether the computer can take the discard pile.
// TryPCDiscardPilePickup = "computer checks whether it can buy the pile".
// Uses the current discard and opening-meld requirements to decide whether to take it.

function TForm1.TryPCDiscardPilePickup: boolean;
var
  PCTookDiscardPile: boolean;
  n, m, groupCount, groupPoints, openingPoints, otherCount: integer;
  matchingCount, openingMinimum: integer;
  projectedLeft, immediateBonus, handBefore, rankSize, rankWilds:integer;
  rankCount, tableCount, tableWilds:array[4..14] of integer;
  pickupSize, opportunity, pickupThreshold, pass, slot, r, suit, st, k, j, baseCount,
  pileCount, target, gain, bestGain, bestCount, twos, jokers, naturals,
  bs,bt,bc,bv,asuit,astart,acount,av,cost,suitCost,suitLoss,ignoredSuit: integer;
  beforeCount,beforeScore,beforeStart,afterCount,afterScore: array[1..4] of integer;
  lostCore,bankedSuit: array[1..4] of boolean;
  relaxed, valid, usefulTie: boolean;
  totalMatches, denialCredit, lateCost, seqPoints, bestSeqPoints, pureKind,
  openingWild, wildTotal, neededPoints, candidateWild, chosenCount, openingSequenceSlot:integer;
  openingSeq, openingPure:array[1..MAX] of boolean;
  sequenceTrial, sequenceBest:array[4..14] of integer;
  used, candidate, best, trial, finishUsed: array[1..MAX] of boolean;
  savedOwner: array[1..MAX] of integer;
  present: array[4..14] of boolean;
  chosen: array[1..MAX] of boolean;
  pickupEvent: TSDL_Event;
  pickupAccepted: boolean;
  pickupButtonX, pickupButtonY, pickupPanelWidth: integer;
  pickupMessage: string;
  reserved:array[1..MAX] of boolean;
  beforeValue,leftValue,lowValue,openingCredit,shrinkCredit,valueDelta,
  wildCredit,pressure,adjustment:integer;
  matureLoss:boolean;

  function InTargetRun(code:integer):boolean;
  var i,h:integer; fits:boolean;
  begin
    for i:=1 to MAX do
      if (Cards[i].owner>=601) and (Cards[i].owner<next6slot) and
         (Cards[i].SequenceFlag=1) and (Cards[i].OriginalCardCode=code) and
         (siCanasta[Cards[i].owner]=0) then begin
        fits:=True;
        for h:=1 to MAX do if Cards[h].owner=Cards[i].owner then
          if (Cards[h].CardCode div 10<bt) or (Cards[h].CardCode div 10>bt+6) then fits:=False;
        if fits then Exit(True);
      end;
    Result:=False;
  end;

  // A pass exposes our NEXT discard. Estimate risk from the present hand
  // only. A blocker or an exhausted rank gives us a safe alternative.
  function ExposureCredit:integer;
  var i,rank:integer; unseen:array[4..14] of integer;
  begin
    Result:=0;
    if (pickupSize<10) or (getcount(OWNER_PLAYER)<RequiredPickupMatches) then Exit;
    for rank:=4 to 14 do unseen[rank]:=12;
    for i:=1 to MAX do
      if (Cards[i].owner=OWNER_PC) or (Cards[i].owner=OWNER_DISCARD) or
         (Cards[i].owner>=500) then begin
        rank:=Cards[i].OriginalCardCode div 10;
        if rank in [4..14] then Dec(unseen[rank]);
      end;
    for i:=1 to MAX do if Cards[i].owner=OWNER_PC then begin
      rank:=Cards[i].OriginalCardCode div 10;
      if not (rank in [4..14]) then Exit;
      if unseen[rank]<RequiredPickupMatches then Exit;
    end;
    if PlayerOpeningMinimum=15 then Result:=4 else Result:=2;
  end;
begin
  Result:=false;
  for n:=1 to MAX do
  begin
    chosen[n]:=false;
    openingSeq[n]:=false;
    openingPure[n]:=false;
    pcPickupRevealCard[n]:=false;
  end;
  // Eligibility alone does not justify breaking another mature Samba.
  EvaluatePCSamba(bs,bt,bc,bv);
  relaxed:=HasGoingOutCanastas(OWNER_PC) and
    ((not RequireSambaToGoOut) or (bc<5) or (bv<10) or PCFinalScoring);
  pickupSize:=getcount(OWNER_DISCARD);
  if pickupSize<1 then begin SambaPCLog('DPPU declined | empty pile'); Exit; end;
  // Use the actual logical top, and log every non-first-turn decision.
  LastPlayerDiscardIndex:=TopDiscardIndex;
  SambaPCLog('DPPU evaluate | pile='+IntToStr(pickupSize)+
    ' | top typ='+IntToStr(Cards[LastPlayerDiscardIndex].CardCode)+
    ' | required naturals='+IntToStr(RequiredPickupMatches)+
    ' | opening minimum='+IntToStr(PCOpeningMinimum));
  if (Cards[LastPlayerDiscardIndex].CardCode<=40) or
     (Cards[LastPlayerDiscardIndex].CardCode>=400) then
  begin SambaPCLog('DPPU declined | top is a blocking three or wild'); Exit; end;
  totalMatches:=0;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PC) and
       (CompareCardCodes(Cards[n].CardCode,Cards[LastPlayerDiscardIndex].CardCode)<9) then Inc(totalMatches);
  if totalMatches<RequiredPickupMatches then begin
    SambaPCLog('DPPU declined | insufficient natural matches | have='+IntToStr(totalMatches)); Exit;
  end;
  // Select only the required matching naturals. Temporarily remove selected
  // copies from the evaluator so the last essential duplicate stays protected.
  matchingCount:=0;
  openingPoints:=Cards[LastPlayerDiscardIndex].value;
  for n:=1 to MAX do savedOwner[n]:=Cards[n].owner;
  try
    for n:=1 to MAX do
      if (Cards[n].owner=OWNER_PC) and
         (CompareCardCodes(Cards[n].CardCode,Cards[LastPlayerDiscardIndex].CardCode)<9) and
         (relaxed or not PCProtectSambaCard(n)) then
      begin
        chosen[n]:=true;
        Inc(matchingCount); Inc(openingPoints,Cards[n].value);
        Cards[n].owner:=600;
        if matchingCount>=RequiredPickupMatches then Break;
      end;
  finally
    for n:=1 to MAX do Cards[n].owner:=savedOwner[n];
  end;
  // A reserved matching card may be used if another exact copy is
  // acquired from the pile (the compulsory top card is not a replacement).
  if matchingCount<RequiredPickupMatches then
    for n:=1 to MAX do
      if (Cards[n].owner=OWNER_PC) and not chosen[n] and
         (CompareCardCodes(Cards[n].CardCode,Cards[LastPlayerDiscardIndex].CardCode)<9) then
      begin
        valid:=False;
        for m:=1 to MAX do
          if (m<>LastPlayerDiscardIndex) and (Cards[m].owner=OWNER_DISCARD) and
             (Cards[m].OriginalCardCode=Cards[n].OriginalCardCode) then
            begin valid:=True; Break; end;
        if not valid then Continue;
        chosen[n]:=True;
        Inc(matchingCount); Inc(openingPoints,Cards[n].value);
        if matchingCount>=RequiredPickupMatches then Break;
      end;
  // A large pile can rebuild a weak prospect. Tentatively select the
  // cheapest reserved matches, then validate every suit after the pickup.
  // Do not take a needed extension of an existing unfinished table Samba.
  if (matchingCount<RequiredPickupMatches) and (pickupSize>=8) then
  begin
    for n:=1 to MAX do savedOwner[n]:=Cards[n].owner;
    try
      for n:=1 to MAX do if chosen[n] then Cards[n].owner:=600;
      while matchingCount<RequiredPickupMatches do
      begin
        k:=0; bestGain:=MaxInt;
        for n:=1 to MAX do
          if (Cards[n].owner=OWNER_PC) and not chosen[n] and
             (CompareCardCodes(Cards[n].CardCode,Cards[LastPlayerDiscardIndex].CardCode)<9) and
             not PCExistingSequenceNeed(n) then
          begin
            EvaluatePCSambaAfterRank(0,ignoredSuit,st,baseCount,gain,Cards[n].CardCode mod 10);
            target:=gain*2+baseCount*3;
            if (Cards[n].CardCode div 10>=8) and (Cards[n].CardCode div 10<=10) then Inc(target,20);
            if (target<bestGain) then begin k:=n; bestGain:=target; end;
          end;
        if k=0 then Break;
        chosen[k]:=True; Cards[k].owner:=600;
        Inc(matchingCount); Inc(openingPoints,Cards[k].value);
        SambaPCLog('DPPU trial reserved match | typ='+IntToStr(Cards[k].CardCode));
      end;
    finally
      for n:=1 to MAX do Cards[n].owner:=savedOwner[n];
    end;
  end;
  if matchingCount<RequiredPickupMatches then
  begin
    SambaPCLog('DPPU declined | protected matches | natural='+IntToStr(totalMatches)+
      ' | selected='+IntToStr(matchingCount)); Exit;
  end;

  openingMinimum:=PCOpeningMinimum;
  openingWild:=0; pureKind:=0; openingSequenceSlot:=0;
  if openingMinimum>15 then
  begin
    // Extra natural copies may satisfy the minimum without another meld.
    for n:=1 to MAX do
      if (openingPoints<openingMinimum) and (matchingCount<6) and
         (Cards[n].owner=OWNER_PC) and not chosen[n] and not PCReserveRankCard(n) and
         (CompareCardCodes(Cards[n].CardCode,Cards[LastPlayerDiscardIndex].CardCode)<9) then
      begin chosen[n]:=True; Inc(matchingCount); Inc(openingPoints,Cards[n].value); end;
    // A complete hand Samba is a legal additional opening group. Only
    // cards already held before pickup qualify, never buried pile cards.
    if openingPoints<openingMinimum then
    begin
      bestSeqPoints:=0;
      for r:=4 to 14 do sequenceBest[r]:=0;
      for suit:=1 to 4 do for st:=4 to 8 do
      begin
        seqPoints:=0; baseCount:=0;
        for r:=4 to 14 do sequenceTrial[r]:=0;
        for r:=st to st+6 do
          for n:=1 to MAX do
            if (Cards[n].owner=OWNER_PC) and not chosen[n] and
               (Cards[n].CardCode=r*10+suit) and (Cards[n].OriginalCardCode=Cards[n].CardCode) then
            begin sequenceTrial[r]:=n; Inc(baseCount); Inc(seqPoints,Cards[n].value); Break; end;
        if (baseCount=7) and (seqPoints>bestSeqPoints) then
        begin bestSeqPoints:=seqPoints; sequenceBest:=sequenceTrial; end;
      end;
      if bestSeqPoints>0 then
      begin
        for r:=4 to 14 do if sequenceBest[r]<>0 then
        begin chosen[sequenceBest[r]]:=True; openingSeq[sequenceBest[r]]:=True; end;
        Inc(openingPoints,bestSeqPoints);
        SambaPCLog('DPPU opening | completed hand Samba points='+IntToStr(bestSeqPoints));
      end;
    end;
    // Additional natural rank groups are selected before pickup, never
    // retrospectively from cards acquired in the discard pile.
    for n:=1 to MAX do
    begin
      if openingPoints>=openingMinimum then Break;
      if (Cards[n].owner<>OWNER_PC) or chosen[n] or
         (Cards[n].CardCode<=40) or (Cards[n].CardCode>=400) or
         (CompareCardCodes(Cards[n].CardCode,Cards[LastPlayerDiscardIndex].CardCode)<9) or
         ((not relaxed) and PCReserveRankCard(n)) then Continue;
      groupCount:=0;
      groupPoints:=0;
      for m:=1 to MAX do
        if (Cards[m].owner=OWNER_PC) and (not chosen[m]) and
           (relaxed or not PCReserveRankCard(m)) and
           (CompareCardCodes(Cards[m].CardCode,Cards[n].CardCode)<9) then
        begin
          Inc(groupCount);
          Inc(groupPoints,Cards[m].value);
        end;
      if groupCount>=3 then
      begin
        for m:=1 to MAX do
          if (Cards[m].owner=OWNER_PC) and (not chosen[m]) and
             (relaxed or not PCReserveRankCard(m)) and
             (CompareCardCodes(Cards[m].CardCode,Cards[n].CardCode)<9) then chosen[m]:=true;
        Inc(openingPoints,groupPoints);
      end;
    end;
    // A complete pure wild canasta is already permitted as an opening
    // meld. Retain the established restriction on mixed wild openings.
    if openingPoints<openingMinimum then
    begin
      if ActiveWildCanastasAllowed and (CountOwnerJokers(OWNER_PC)>=7) then pureKind:=2
      else if ActiveWildCanastasAllowed and (CountOwnerTwos(OWNER_PC)>=7) then pureKind:=1;
      if pureKind<>0 then
      begin
        k:=0;
        for n:=1 to MAX do
          if (Cards[n].owner=OWNER_PC) and not chosen[n] and (k<7) and
             (((pureKind=1) and (Cards[n].CardCode>400) and (Cards[n].CardCode<500)) or
              ((pureKind=2) and (Cards[n].CardCode=500))) then
          begin chosen[n]:=True; openingPure[n]:=True; Inc(k); Inc(openingPoints,Cards[n].value); end;
      end;
    end;
    // For a valuable pile, a single wild may supplement the qualifying
    // natural group, but never cannibalize a near-complete wild canasta.
    if (openingPoints<openingMinimum) and (pickupSize>=12) and
       (matchingCount<6) and RankWildsLegal(matchingCount+1,1) and (pureKind=0) then
    begin
      wildTotal:=CountOwnerJokers(OWNER_PC)+CountOwnerTwos(OWNER_PC);
      neededPoints:=openingMinimum-openingPoints; candidateWild:=0;
      if not ActiveWildCanastasAllowed or (wildTotal<=4) then
        for n:=1 to MAX do
          if (Cards[n].owner=OWNER_PC) and not chosen[n] and (Cards[n].CardCode>400) and
             (Cards[n].value>=neededPoints) and
             ((candidateWild=0) or (Cards[n].value<Cards[candidateWild].value)) then candidateWild:=n;
      if candidateWild<>0 then
      begin openingWild:=candidateWild; chosen[openingWild]:=True;
        Inc(openingPoints,Cards[openingWild].value);
        SambaPCLog('DPPU opening | one supplementary wild | typ='+IntToStr(Cards[openingWild].CardCode)); end;
    end;
    if openingPoints<openingMinimum then
    begin SambaPCLog('DPPU declined | opening shortfall | points='+IntToStr(openingPoints)+
      ' | minimum='+IntToStr(openingMinimum)); Exit; end;
    chosenCount:=0;
    for n:=1 to MAX do if chosen[n] then Inc(chosenCount);
    if getcount(OWNER_PC)+pickupSize-chosenCount-1<2 then
    begin SambaPCLog('DPPU declined | opening leaves insufficient hand'); Exit; end;
  end;

  // Greedy, non-overlapping opportunity allocation. Evaluate complete
  // sequences first, then rank and wild groups; each pile card scores once.
  pickupSize:=getcount(OWNER_DISCARD);
  opportunity:=1;
  // Pile cards are available; the top is committed to the mandatory rank meld.
  for n:=1 to MAX do
  begin
    used[n]:=chosen[n];
    finishUsed[n]:=chosen[n];
  end;
  used[LastPlayerDiscardIndex]:=true;
  finishUsed[LastPlayerDiscardIndex]:=true;
  immediateBonus:=0;
  // Reserve the compulsory rank group, including the top card, for rank scoring.
  // A virtual slot 600 represents that group; other slots are actual melds.
  for pass:=1 to 3 do
  begin
    if pass<=2 then
      for suit:=1 to 4 do
        for slot:=600 to next6slot-1 do
          for st:=4 to 8 do
          begin
            valid:=true; baseCount:=0; pileCount:=0;
            for n:=1 to MAX do candidate[n]:=false;
            for r:=4 to 14 do present[r]:=false;
            if slot<>600 then
            begin
              if sicanasta[slot]<>0 then Continue;
              for n:=1 to MAX do if Cards[n].owner=slot then
              begin
                r:=Cards[n].CardCode div 10;
                if (Cards[n].SequenceFlag<>1) or (Cards[n].CardCode mod 10<>suit) or
                   (r<st) or (r>st+6) then valid:=false
                else begin present[r]:=true; Inc(baseCount); end;
              end;
              if (not valid) or (baseCount=0) then Continue;
            end;
            for r:=st to st+6 do if not present[r] then
            begin
              k:=0;
              for n:=1 to MAX do if (not used[n]) and
                (Cards[n].CardCode=r*10+suit) and (Cards[n].owner=OWNER_PC) then begin k:=n; Break; end;
              if k<>0 then begin candidate[k]:=true; Inc(baseCount); present[r]:=true; end
              else
              begin
                for n:=1 to MAX do if (not used[n]) and
                  (Cards[n].CardCode=r*10+suit) and (Cards[n].owner=OWNER_DISCARD) then begin k:=n; Break; end;
                if k<>0 then begin candidate[k]:=true; Inc(pileCount); present[r]:=true; end;
              end;
            end;
            // Ignore partial windows blocked by cards already committed
            // to public melds or to this pickup's compulsory opening.
            for r:=st to st+6 do
              if not present[r] then
              begin
                target:=0; bestCount:=0;
                for n:=1 to MAX do
                  if (Cards[n].owner<>0) and (Cards[n].OriginalCardCode=r*10+suit) then
                  begin
                    Inc(target);
                    if ((Cards[n].owner>=500) and (Cards[n].owner<700)) or
                       chosen[n] or (n=LastPlayerDiscardIndex) then Inc(bestCount);
                  end;
                if bestCount>=target then valid:=False;
              end;
            gain:=0;
            if valid and (pileCount>0) and (baseCount<7) then
              if baseCount+pileCount=7 then gain:=100
              else if (baseCount>=4) and (baseCount<=5) then gain:=30
              else if (baseCount>=3) and (baseCount+pileCount>=4) then gain:=15;
            // Defer partial sequences until all complete windows are considered.
            if ((pass=1) and (gain=100)) or ((pass=2) and (gain>0) and (gain<100)) then
            begin
              Inc(opportunity,gain);
              if gain=100 then Inc(immediateBonus,1500);
              for n:=1 to MAX do if candidate[n] then begin used[n]:=true;
                if gain=100 then finishUsed[n]:=true;
                if Cards[n].owner=OWNER_DISCARD then
                  if gain=100 then SambaPCLog('DPPU allocation | Samba completion | typ='+IntToStr(Cards[n].CardCode))
                  else SambaPCLog('DPPU allocation | Samba development | typ='+IntToStr(Cards[n].CardCode)); end;
              SambaPCLog('DPPU opportunity | Samba gain='+IntToStr(gain));
            end;
          end;
    // Rank groups: include the compulsory top group and existing unfinished melds.
    if pass=3 then
      for slot:=600 to next6slot-1 do
        for r:=4 to 16 do
        begin
          if (r=15) or ((r=16) and not ActiveWildCanastasAllowed) then Continue;
          baseCount:=0; pileCount:=0; naturals:=0; twos:=0; jokers:=0; valid:=true;
          for n:=1 to MAX do candidate[n]:=false;
          if slot<>600 then
          begin
            if sicanasta[slot]<>0 then Continue;
            for n:=1 to MAX do if Cards[n].owner=slot then
            begin
              Inc(baseCount);
              if Cards[n].SequenceFlag=1 then valid:=false;
              if Cards[n].OriginalCardCode>=400 then begin
                if Cards[n].OriginalCardCode=500 then Inc(jokers) else Inc(twos);
              end else if Cards[n].CardCode div 10=r then Inc(naturals) else valid:=false;
            end;
            if (not valid) or (baseCount=0) then Continue;
            if (r=16) and (naturals<>0) then Continue;
            if (r<>16) and (naturals=0) then Continue;
          end else if r=Cards[LastPlayerDiscardIndex].CardCode div 10 then
          begin baseCount:=matchingCount; naturals:=matchingCount; end;
          for n:=1 to MAX do if (not used[n]) and (Cards[n].owner=OWNER_PC) and
            ((r=16) and (Cards[n].CardCode>=400) or (Cards[n].CardCode div 10=r)) and
            (baseCount<7) and (relaxed or not PCProtectSambaCard(n)) then
          begin
            if (r=16) and not WildMixAllows(twos,jokers,Cards[n].CardCode=500) then Continue;
            candidate[n]:=true; Inc(baseCount);
            if Cards[n].CardCode=500 then Inc(jokers) else if Cards[n].CardCode>=400 then Inc(twos) else Inc(naturals);
          end;
          if (slot=600) and (r=Cards[LastPlayerDiscardIndex].CardCode div 10) and (baseCount<7) then Inc(pileCount);
          for n:=1 to MAX do if (not used[n]) and (Cards[n].owner=OWNER_DISCARD) and
            ((r=16) and (Cards[n].CardCode>=400) or (Cards[n].CardCode div 10=r)) and (baseCount+pileCount<7) then
          begin
            if (r=16) and not WildMixAllows(twos,jokers,Cards[n].CardCode=500) then Continue;
            candidate[n]:=true; Inc(pileCount);
            if Cards[n].CardCode=500 then Inc(jokers) else if Cards[n].CardCode>=400 then Inc(twos);
          end;
          gain:=0;
          if (pileCount>0) and (baseCount<7) then
          begin
            if baseCount+pileCount=7 then begin
              if r=16 then gain:=50 else if twos+jokers>0 then gain:=10 else gain:=20;
            end else if (baseCount>=4) and (baseCount<=5) then begin
              if r=16 then gain:=15 else if twos+jokers>0 then gain:=5 else gain:=10;
            end;
          end;
          if gain>0 then begin
            Inc(opportunity,gain);
            if (r=16) and (gain=50) then Inc(immediateBonus,2000);
            if (slot=600) and (r=Cards[LastPlayerDiscardIndex].CardCode div 10) then Dec(opportunity);
            for n:=1 to MAX do if candidate[n] then begin used[n]:=true;
              if Cards[n].owner=OWNER_DISCARD then SambaPCLog('DPPU allocation | rank='+IntToStr(r)+' | typ='+IntToStr(Cards[n].CardCode)); end;
            SambaPCLog('DPPU opportunity | rank='+IntToStr(r)+' | group gain='+IntToStr(gain));
          end;
        end;
  end;
  for n:=1 to MAX do if (Cards[n].owner=OWNER_DISCARD) and (not used[n]) then
  begin
    if (Cards[n].CardCode<>33) and (Cards[n].CardCode<>34) then
    begin Inc(opportunity); SambaPCLog('DPPU opportunity | other typ='+IntToStr(Cards[n].CardCode)+' +1'); end
    else SambaPCLog('DPPU | unallocated black three; no development credit');
  end;
  // Evaluate all compulsory matches together, including all duplicates.
  // Compare each suit separately so a new candidate in a different suit
  // cannot conceal the destruction of a promising existing prospect.
  EvaluatePCSamba(bs,bt,bc,bv);
  for suit:=1 to 4 do
  begin
    EvaluatePCSambaAfterRank(0,ignoredSuit,beforeStart[suit],
      beforeCount[suit],beforeScore[suit],suit);
    lostCore[suit]:=False; bankedSuit[suit]:=False;
  end;
  for n:=1 to MAX do
    if openingSeq[n] then bankedSuit[Cards[n].CardCode mod 10]:=True;
  for n:=1 to MAX do savedOwner[n]:=Cards[n].owner;
  try
    for n:=1 to MAX do
      if chosen[n] or (n=LastPlayerDiscardIndex) then Cards[n].owner:=600
      else if Cards[n].owner=OWNER_DISCARD then Cards[n].owner:=OWNER_PC;
    EvaluatePCSamba(asuit,astart,acount,av);
    for suit:=1 to 4 do
    begin
      EvaluatePCSambaAfterRank(0,ignoredSuit,st,afterCount[suit],afterScore[suit],suit);
      // Charge only loss of the last natural copy, not expendable duplicates.
      // A replacement elsewhere in the acquired pile cancels this loss.
      for r:=8 to 10 do
        if (r>=beforeStart[suit]) and (r<=beforeStart[suit]+6) then
        begin
          valid:=False;
          for n:=1 to MAX do
            if chosen[n] and not openingSeq[n] and (savedOwner[n]=OWNER_PC) and (Cards[n].OriginalCardCode=r*10+suit) then
              valid:=True;
          if valid then
          begin
            for n:=1 to MAX do
              if ((Cards[n].owner=OWNER_PC) or (Cards[n].owner=8)) and
                 (Cards[n].OriginalCardCode=r*10+suit) then valid:=False;
            if valid then lostCore[suit]:=True;
          end;
        end;
    end;
  finally
    for n:=1 to MAX do Cards[n].owner:=savedOwner[n];
  end;
  // Protect mature sequences against net damage even on a large pile.
  // A completed opening Samba is already banked, and a same-suit
  // replacement window of equal strength is not a strategic loss.
  if RequireSambaToGoOut and not PCFinalScoring then
    for suit:=1 to 4 do
      if not bankedSuit[suit] and (afterCount[suit]<beforeCount[suit]) and
         ((beforeCount[suit]>=6) or ((beforeCount[suit]>=5) and
          (beforeScore[suit]>=10) and (afterScore[suit]<beforeScore[suit]))) then
      begin SambaPCLog('DPPU declined | mature Samba would weaken | suit='+IntToStr(suit)); Exit; end;
  if RequireSambaToGoOut then
    for suit:=1 to 4 do
      if not bankedSuit[suit] and lostCore[suit] and (beforeCount[suit]>0) and
         not ((pickupSize>=12) and (beforeCount[suit]<6) and
              (afterCount[suit]>=beforeCount[suit]) and (afterScore[suit]>=beforeScore[suit]) and
              ((afterCount[suit]>=5) or ((afterCount[suit]>=4) and
               (afterScore[suit]>=beforeScore[suit]+5)))) and
         ((not HasCompletedSamba(OWNER_PC)) or
          ((beforeCount[suit]>=5) and (beforeScore[suit]>=10) and
           not PCFinalScoring and
           ((beforeCount[suit]>=6) or not PCScoringUrgent))) then
      begin
        SambaPCLog('DPPU declined | last core card | suit='+IntToStr(suit));
        Exit;
      end;
  cost:=0;
  if (not relaxed) and (bc>=2) then
  begin
    if (bs>=1) and (bs<=4) and not bankedSuit[bs] and (bv>av) then cost:=(bv-av)*3;
    suitCost:=0;
    for suit:=1 to 4 do
      if (beforeCount[suit]>=3) and not bankedSuit[suit] then
      begin
        suitLoss:=0;
        if beforeScore[suit]>afterScore[suit] then
          suitLoss:=(beforeScore[suit]-afterScore[suit])*3;
        if lostCore[suit] and (afterScore[suit]<=beforeScore[suit]) and (suitLoss<3) then
          suitLoss:=3;
        Inc(suitCost,suitLoss);
        if suitLoss>0 then
          SambaPCLog('DPPU | suit cost | suit='+IntToStr(suit)+
            ' | held='+IntToStr(beforeCount[suit])+' to '+IntToStr(afterCount[suit])+
            ' | score='+IntToStr(beforeScore[suit])+' to '+IntToStr(afterScore[suit])+
            ' | lost core='+BoolToStr(lostCore[suit],True)+' | cost='+IntToStr(suitLoss));
      end;
    // Do not charge the same global loss twice.
    if suitCost>cost then cost:=suitCost;
    if (bc=6) and (Cards[LastPlayerDiscardIndex].CardCode mod 10=bs) and
       (Cards[LastPlayerDiscardIndex].CardCode div 10>=bt) and
       (Cards[LastPlayerDiscardIndex].CardCode div 10<=bt+6) and
       (CountExactCards(Cards[LastPlayerDiscardIndex].CardCode,OWNER_PC)=0) then
      if InTargetRun(Cards[LastPlayerDiscardIndex].CardCode) then
        SambaPCLog('DPPU | top already in PC sequence; no missing-card cost')
      else Inc(cost,30);
    if PCScoringUrgent then cost:=cost div 2;
  end;
  Dec(opportunity,cost);
  // A pile is valuable both for our development and for denying the
  // opponent those cards. Credit grows with pile size, capped at 30.
  denialCredit:=0;
  if pickupSize>=10 then begin denialCredit:=pickupSize; if denialCredit>30 then denialCredit:=30; end;
  Inc(opportunity,denialCredit);
  for suit:=1 to 4 do if bankedSuit[suit] then begin Inc(opportunity,100); Inc(immediateBonus,1500); end;
  if pureKind<>0 then begin
    Inc(opportunity,50);
    if pureKind=1 then Inc(immediateBonus,TWOS_CANASTA_POINTS)
    else Inc(immediateBonus,PURE_JOKER_CANASTA_POINTS);
  end;
  SambaPCLog('DPPU net | Samba cost='+IntToStr(cost)+
    ' | denial credit='+IntToStr(denialCredit));
  // Estimate the post-pickup hand from known cards only. Mandatory
  // matches and complete sequences are counted once; ordinary ranks can
  // be added to existing melds or form new natural groups. Do not assume
  // future draws, partial Samba prospects or unallocated wilds will meld.
  beforeValue:=0; leftValue:=0; lowValue:=MaxInt; wildCredit:=0;
  FillChar(reserved,SizeOf(reserved),0);
  handBefore:=getcount(OWNER_PC);
  projectedLeft:=handBefore+pickupSize;
  for r:=4 to 14 do
  begin rankCount[r]:=0; tableCount[r]:=0; tableWilds[r]:=0; end;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PC) or (Cards[n].owner=OWNER_DISCARD) then
    begin
      if Cards[n].owner=OWNER_PC then begin
        Inc(beforeValue,Cards[n].value);
        if not finishUsed[n] and ((Cards[n].CardCode>=41) and (Cards[n].CardCode<=144)) then
          reserved[n]:=PCReserveRankCard(n);
      end else if not used[n] then begin
        if Cards[n].CardCode=500 then Inc(wildCredit,5)
        else if Cards[n].CardCode>=400 then Inc(wildCredit,3);
      end;
      if finishUsed[n] then Dec(projectedLeft)
      else if (Cards[n].CardCode>=41) and (Cards[n].CardCode<=144) and
              not reserved[n] then
        Inc(rankCount[Cards[n].CardCode div 10]);
    end;
  // The compulsory group is a newly opened rank meld.
  r:=Cards[LastPlayerDiscardIndex].CardCode div 10;
  tableCount[r]:=matchingCount+1;
  if openingWild<>0 then begin Inc(tableCount[r]); tableWilds[r]:=1; end;
  for slot:=601 to next6slot-1 do
  begin
    rankSize:=0; rankWilds:=0; target:=0; valid:=True;
    for n:=1 to MAX do if Cards[n].owner=slot then
    begin
      Inc(rankSize);
      if Cards[n].SequenceFlag<>0 then valid:=False;
      if Cards[n].OriginalCardCode>=400 then Inc(rankWilds)
      else if (Cards[n].CardCode>=41) and (Cards[n].CardCode<=144) then
        target:=Cards[n].CardCode div 10
      else valid:=False;
    end;
    if valid and (target>=4) and (target<=14) then
      if rankSize>tableCount[target] then
      begin tableCount[target]:=rankSize; tableWilds[target]:=rankWilds; end;
  end;
  for r:=4 to 14 do
    if (tableCount[r]>0) or (rankCount[r]>=3) then
    begin
      Dec(projectedLeft,rankCount[r]);
      if (tableCount[r]<7) and (tableCount[r]+rankCount[r]>=7) then
        if tableWilds[r]=0 then Inc(immediateBonus,500)
        else Inc(immediateBonus,300);
    end;
  // Use exactly the same allocation as the count. Assume the least
  // expensive loose card is discarded so relief is not overstated.
  for n:=1 to MAX do
    if ((Cards[n].owner=OWNER_PC) or (Cards[n].owner=OWNER_DISCARD)) and
       not finishUsed[n] then begin
      r:=Cards[n].CardCode div 10;
      if (r in [4..14]) and not reserved[n] then
        if (tableCount[r]>0) or (rankCount[r]>=3) then Continue;
      Inc(leftValue,Cards[n].value);
      if Cards[n].value<lowValue then lowValue:=Cards[n].value;
    end;
  if projectedLeft>0 then begin Dec(projectedLeft); Dec(leftValue,lowValue); end;
  openingCredit:=0;
  if openingMinimum>15 then begin
    if openingMinimum>=150 then openingCredit:=12
    else if openingMinimum>=120 then openingCredit:=9
    else if openingMinimum>=90 then openingCredit:=6
    else openingCredit:=3;
  end;
  shrinkCredit:=handBefore-projectedLeft;
  if shrinkCredit<4 then shrinkCredit:=0;
  if shrinkCredit>10 then shrinkCredit:=10;
  valueDelta:=(beforeValue-leftValue) div 25;
  if (valueDelta>0) and (shrinkCredit=0) then valueDelta:=0;
  if valueDelta>6 then valueDelta:=6;
  if valueDelta< -6 then valueDelta:=-6;
  if wildCredit>10 then wildCredit:=10;
  pressure:=ExposureCredit;
  adjustment:=openingCredit+shrinkCredit+valueDelta+wildCredit+pressure;
  matureLoss:=False;
  for suit:=1 to 4 do
    if not bankedSuit[suit] and (beforeCount[suit]>=5) and
       (afterCount[suit]<beforeCount[suit]) then matureLoss:=True;
  if matureLoss and (adjustment>0) then adjustment:=0;
  SambaPCLog(Format('DPPU strategy | base=%d | opening=%d | reduction=%d | hand points=%d to %d | value=%d | loose wilds=%d | exposure=%d | mature loss=%s | applied=%d',
    [opportunity,openingCredit,shrinkCredit,beforeValue,leftValue,valueDelta,
     wildCredit,pressure,BoolToStr(matureLoss,True),adjustment]));
  Inc(opportunity,adjustment);
  SambaPCLog('DPPU projection | before='+IntToStr(handBefore)+
    ' | after discard='+IntToStr(projectedLeft)+
    ' | immediate bonus='+IntToStr(immediateBonus));
  lateCost:=0;
  if PCFinalScoring and (projectedLeft>handBefore) then
  begin
    lateCost:=(projectedLeft-handBefore)*3;
    Dec(opportunity,lateCost);
    SambaPCLog('DPPU | final scoring hand-growth cost='+IntToStr(lateCost));
  end;
  if HasGoingOutCanastas(OWNER_PC) and (handBefore<=6) and
     (getcount(OWNER_STOCK)>=2) and (projectedLeft>handBefore+1) and
     (projectedLeft>4) and (immediateBonus<1500) then
  begin
    SambaPCLog('DPPU declined | finishing hand would grow'); Exit;
  end;
  // A useful moderate pile builds the hand; a tiny pile still needs a
  // specific benefit. Retain the calculated Samba opportunity cost.
  pickupThreshold:=7;
  if pickupSize<=3 then pickupThreshold:=20;
  if (not relaxed) and (bc>=6) and (acount<bc) then pickupThreshold:=20;
  SambaPCLog('DPPU score='+IntToStr(opportunity)+' | threshold='+IntToStr(pickupThreshold)+
    ' | pile='+IntToStr(pickupSize)+' | relaxed='+BoolToStr(relaxed,True));
  // A threshold tie can be worthwhile in a large, already eligible hand
  // when known melds substantially reduce its size without Samba loss.
  // Still reject marginal small piles and protect mature Samba prospects.
  usefulTie:=(opportunity=pickupThreshold) and (pickupSize>=8) and
    relaxed and PCScoringUrgent and (cost=0) and (handBefore>=12) and
    (projectedLeft<=handBefore-4);
  if usefulTie then SambaPCLog('DPPU | threshold tie accepted for defensive hand reduction');
  if (opportunity<=pickupThreshold) and not usefulTie and
     ((immediateBonus<300) or ((not relaxed) and (cost>0))) and
     not (HasGoingOutCanastas(OWNER_PC) and (projectedLeft<=handBefore) and
          (projectedLeft<=4)) and (getcount(OWNER_STOCK)>=2) then
  begin SambaPCLog('DPPU declined | score threshold'); Exit; end;

  if SAMBA_PC_DIAGNOSTICS then
  begin
    SambaPCLog('DPPU qualifies | pile='+IntToStr(getcount(OWNER_DISCARD))+
      ' | top typ='+IntToStr(Cards[LastPlayerDiscardIndex].CardCode)+
      ' | matching hand='+IntToStr(matchingCount)+
      ' | opening points='+IntToStr(openingPoints)+
      ' | minimum='+IntToStr(openingMinimum));
    for n:=1 to MAX do
      if chosen[n] then
        SambaPCLog('DPPU preselected card | typ='+IntToStr(Cards[n].CardCode)+
          ' | index='+IntToStr(n)+' | protected='+
          BoolToStr(PCProtectSambaCard(n),True));
  end;
  PCTookDiscardPile:=true;
  if PCTookDiscardPile then
  begin
    // Show the exact pre-pickup cards the PC will use. After opening,
    // chosen contains only the matching cards required for the pickup.
    for n:=1 to MAX do pcPickupRevealCard[n]:=chosen[n];
    otherCount:=getcount(OWNER_DISCARD)-1;
    if otherCount<0 then otherCount:=0;
    pickupMessage:='PC is picking up the '+
      CardName(Cards[LastPlayerDiscardIndex].CardCode,False)+
      ' and '+IntToStr(otherCount)+' other cards in the discard pile.';
    pcPickupNotice:=pickupMessage;
    pcPickupRevealActive:=true;
    drawSDLcards(0,0);
    // SDL-native modal pause: never open a separate Lazarus window over
    // the fullscreen game.  The exposed PC cards remain on the same surface.
    pickupAccepted:=false;
    // Keep hit-testing aligned with the centered SDL button.
    pickupPanelWidth:=620;
    if pickupPanelWidth>display^.w-20 then pickupPanelWidth:=display^.w-20;
    pickupButtonX:=(display^.w-pickupPanelWidth) div 2;
    pickupButtonX:=pickupButtonX+((pickupPanelWidth-112) div 2);
    pickupButtonY:=display^.h-320;
    if pickupButtonY<185 then pickupButtonY:=185;
    if pickupButtonY+178>display^.h-8 then pickupButtonY:=display^.h-178-8;
    pickupButtonY:=pickupButtonY+130;
    try
      repeat
        drawSDLcards(0,0);
        while SDL_PollEvent(@pickupEvent)>0 do
        begin
          if HandleScreenshotEvent(pickupEvent) then Continue;
          if pickupEvent.type_=SDL_MOUSEBUTTONDOWN then
            if (pickupEvent.button.button=SDL_BUTTON_LEFT) and
               (pickupEvent.button.x>=pickupButtonX) and
               (pickupEvent.button.x<pickupButtonX+112) and
               (pickupEvent.button.y>=pickupButtonY) and
               (pickupEvent.button.y<pickupButtonY+38) then
              pickupAccepted:=true;
          // Escape is an optional keyboard fallback; the game stays mouse-first.
          if pickupEvent.type_=SDL_KEYDOWN then
            if pickupEvent.key.keysym.sym=SDLK_ESCAPE then pickupAccepted:=true;
        end;
        SDL_Delay(20);
      until pickupAccepted;
    finally
      pcPickupRevealActive:=false;
      for n:=1 to MAX do pcPickupRevealCard[n]:=false;
      drawSDLcards(0,0);
    end;

    PilePickedUp:=true;
    for n:=1 to MAX do PlayerDiscardedCards[n]:=0;
    RequiredPickupMatches:=2;
    TraceRankCommit(Self,LastPlayerDiscardIndex,'DPPU top');
    Cards[LastPlayerDiscardIndex].owner:=next6slot;
    playsound('button2.wav');
    for n:=1 to MAX do
      if Cards[n].owner=OWNER_DISCARD then
      begin
        if Cards[n].IsRotated then RotateCard(n);
        Cards[n].owner:=OWNER_PC;
      end;
    // Refresh the displayed pile counts after the last card has moved.
    UpdatePileCounts;
    playsound('button2.wav');
    // Meld precisely the preselected cards, not cards just picked up.
    for n:=1 to MAX do
      if chosen[n] and not openingSeq[n] and not openingPure[n] and
         (Cards[n].owner=OWNER_PC) and
         (CompareCardCodes(Cards[n].CardCode,Cards[LastPlayerDiscardIndex].CardCode)<9) then
      begin
        TraceRankCommit(Self,n,'DPPU match');
        Cards[n].owner:=next6slot;
        Cards[n].y:=180;
      end;
    if openingWild<>0 then
    begin
      Cards[openingWild].CardCode:=Cards[LastPlayerDiscardIndex].CardCode;
      Cards[openingWild].joker:=1;
      Cards[openingWild].owner:=next6slot; Cards[openingWild].y:=180;
    end;
    RecordPickupHistory('PC',LastPlayerDiscardIndex,next6slot,otherCount+1);
    Inc(next6slot);
    // A selected complete sequence and pure wild canasta are separate
    // melds, not rank groups. Commit the exact pre-pickup physical cards.
    if openingMinimum>15 then
    begin
      valid:=False;
      for n:=1 to MAX do if openingSeq[n] and (Cards[n].owner=OWNER_PC) then
      begin Cards[n].owner:=next6slot; Cards[n].SequenceFlag:=1; Cards[n].y:=80; valid:=True; end;
      if valid then
      begin
        openingSequenceSlot:=next6slot;
        RecordMessageHistory('PC opens with a Samba: '+SambaMeldDescription(next6slot));
        Inc(next6slot);
        SambaPCLog('DPPU opening | complete Samba committed');
      end;
      if pureKind<>0 then
      begin
        if pureKind=1 then PCTwosSlot:=next6slot else pcjokerslot:=next6slot;
        for n:=1 to MAX do if openingPure[n] and (Cards[n].owner=OWNER_PC) then
        begin Cards[n].owner:=next6slot; Cards[n].y:=180; end;
        AnnounceRankMeld('PC',next6slot,True);
        Inc(next6slot); SambaPCLog('DPPU opening | pure wild canasta committed');
      end;
    end;
    // Additional opening groups get their own table slots.
    if openingMinimum>15 then
      for n:=1 to MAX do
        if chosen[n] and (Cards[n].owner=OWNER_PC) then
        begin
          for m:=1 to MAX do
            if chosen[m] and (Cards[m].owner=OWNER_PC) and
               (CompareCardCodes(Cards[m].CardCode,Cards[n].CardCode)<9) then
            begin
              TraceRankCommit(Self,m,'DPPU opening');
              Cards[m].owner:=next6slot;
              Cards[m].y:=180;
            end;
          AnnounceRankMeld('PC',next6slot,True);
          Inc(next6slot);
        end;
    if openingSequenceSlot<>0 then sort(openingSequenceSlot);
    if pureKind=1 then sort(PCTwosSlot) else if pureKind=2 then sort(pcjokerslot);
    RecordOpeningPoints(OWNER_PC);
    PCOpeningMinimum:=15;
    // 2026-11-04: The pickup has assigned PC meld owners, but their
    // rectangles still contain hand/reveal positions. Reposition them now,
    // respecting ShowPCMelds, before the next SDL redraw. Otherwise the
    // former reveal cards can appear over the player's hand until PC is clicked.
    PCMeldRect.y:=display^.h-PCMeldRectY;
    PCMeldRect.x:=display^.w-100;
    ArrangeAndScorePCMelds(0);
    playsound('packen.wav');
  end;
  Result:=PCTookDiscardPile;
end;


// MeldPCRedThree = "lay down a red three".
// Replaces the red three with a new card from the draw pile.
// automatisch rote 3er PC austauschen
procedure TForm1.MeldPCRedThree(i:integer);
var m: integer;
begin
        // Automatically lay down a red three and draw its replacement.
        //PCMeldRect.x:=display^.w-100;
        ShowMessageByNumber(2);
        Cards[i].owner:=600;
        SambaPCLog('RED 3 tabled | card='+IntToStr(Cards[i].CardCode));

        playsound('rote3.wav');
        ArrangeAndScorePCMelds(0);
        if not PrepareStockDraw(1) then Exit;
        m:=TopStockIndex;
        if m=0 then Exit;
        Cards[m].owner:=4;
        SambaPCLog('RED 3 replacement | card='+IntToStr(Cards[m].CardCode));
        sort(4);
// PCRedThreeIndex = "computer has a red three".
// Returns the index of a red three in the computer hand, or zero.
        UpdatePileCounts;
end;

function  TForm1.PCRedThreeIndex:integer;
var RedThreeIndex,n: integer;
begin
  RedThreeIndex:=0;
  for n:=1 to MAX do
  begin
    if (Cards[n].owner=4) and (Cards[n].CardCode=31) then RedThreeIndex:=n;
    if (Cards[n].owner=4) and (Cards[n].CardCode=32) then RedThreeIndex:=n;
  end;
// PCHasOnlyThrees = "computer has only threes".
// Checks card types; review its loop if the result seems surprising.
  Result:=RedThreeIndex;
end;

function TForm1.PCHasOnlyThrees:integer;
var n,i:integer;
begin
  i:=1;
  for n:=1 to MAX do
  begin
    if (Cards[n].CardCode<>33) and (Cards[n].CardCode<>34) then i:=0;
  end;
  Result:=i;
end;

//----------------------------------------------------------------------------------------------
{$I pcDiscard.inc}
// Estimate whether the computer can go out when both players hold many cards.
// This is a preliminary check rather than the final going-out action.
// PCCouldGoOut = "computer might be able to go out".
// Estimates remaining singletons/pairs and checks canasta eligibility.
function TForm1.PCCouldGoOut:boolean;
var n,z,PairCount,SingleCount,CardCodeArg,joker: integer;
    breturn: boolean;
begin
  SingleCount:=0;
  PairCount:=0;
  CardCodeArg:=0;
  joker:=0;
  breturn:=false;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=OWNER_PC then
    begin
      if Cards[n].CardCode>400 then joker:=joker+1
      else
      if CompareCardCodes(Cards[n].CardCode,CardCodeArg)=10 then
      begin
        z:=CountRankCards(Cards[n].CardCode,OWNER_PC)+CountMeldedRank(n,OWNER_PC);
        if z=1 then SingleCount:=SingleCount+1;
        if z=2 then PairCount:=PairCount+1;
      end;
      CardCodeArg:=Cards[n].CardCode;
    end;
  end;

  if HasGoingOutCanastas(OWNER_PC) and (SingleCount<2) and (PairCount=0) then breturn:=TRUE;
  if (DEBUG) then
  begin
    addtext('ec: '+inttostr(PCPureCanastaCount)+'  uec: '+inttostr(PCMixedCanastaCount)+
             '  Einer: '+inttostr(SingleCount)+'  Zweier: '+inttostr(PairCount));
    addtext('Joker: '+inttostr(joker));
    if (breturn) then addtext('PCkönnte ausmachen');
  end;
  // Test-only override (currently commented out).
  if breturn=true then PilePickedUp:=true;
  Result:=breturn;
end;



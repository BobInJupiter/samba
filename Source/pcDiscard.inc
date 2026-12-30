// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
// Discard costs are relative preferences, not predicted points.
// The only private faces used here are the computer's own hand.
type
  TDiscardChoice=record
    idx,code,unseen,held,keep,risk,memory,feed,cost:integer;
    possible,protectedRun:boolean;
  end;

procedure TForm1.RememberPlayerDiscard(code:integer);
var i:integer;
begin
  // Store faces, never mutable indices. Limit history to the current pile.
  for i:=1 to MAX do
    if PlayerDiscardedCards[i]=0 then begin
      PlayerDiscardedCards[i]:=code;
      Exit;
    end;
  for i:=2 to MAX do PlayerDiscardedCards[i-1]:=PlayerDiscardedCards[i];
  PlayerDiscardedCards[MAX]:=code;
end;

function TForm1.ChoosePCDiscard:integer;
var known,held,remembered,ownGroup,oppGroup:array[4..14] of integer;
    ownEnd,oppEnd:array[41..144] of integer;
    sizes,low,high:array[501..699] of integer;
    runs:array[501..699] of boolean;
    i,o,t,r,slot,pile,stock,ours,theirs,needed,pilePoints,
    buried,wilds,baseRisk,weight,exposed:integer;
    urgent,finishing,large,defend:boolean;
    minChance,pressure,chance:integer;
    wildChoice:TDiscardChoice;
    best,second,c,naturalBest,blocker,freeze,chosen:TDiscardChoice;
    why:string;

  function Natural(code:integer):boolean;
  begin
    Result:=(code>=41) and (code<=144) and ((code mod 10) in [1..4]);
  end;

  function PublicFace(index:integer):integer;
  begin
    Result:=Cards[index].OriginalCardCode;
    // Early saves predate originalTyp. Never count a substituted wild as a natural.
    if (Result=0) and (Cards[index].joker=0) then Result:=Cards[index].CardCode;
  end;

  procedure MarkEnd(code:integer);
  begin
    if not Natural(code) then Exit;
    if slot<600 then begin
      if sizes[slot]>oppEnd[code] then oppEnd[code]:=sizes[slot];
    end else if sizes[slot]>ownEnd[code] then ownEnd[code]:=sizes[slot];
  end;

  // Estimate the chance of enough natural matches, not the chance of acceptance.
  // Among the unseen cards, distribute the remaining copies between the stock
  // and the Player hand without replacement. No concealed faces are inspected.
  function MatchPercent(copies:integer):integer;
    function Combinations(total,take:integer):Double;
    var k:integer;
    begin
      if (take<0) or (take>total) then Exit(0);
      Result:=1;
      for k:=1 to take do Result:=Result*(total-k+1)/k;
    end;
  var k:integer; ways:Double;
  begin
    if (copies<needed) or (copies>stock+theirs) then Exit(0);
    ways:=0;
    for k:=needed to copies do
      ways:=ways+Combinations(theirs,k)*Combinations(stock,copies-k);
    Result:=Round(100*ways/Combinations(stock+theirs,copies));
  end;

  function Better(const a,b:TDiscardChoice):boolean;
  begin
    if b.idx=0 then Exit(True);
    if a.cost<>b.cost then Exit(a.cost<b.cost);
    if a.risk<>b.risk then Exit(a.risk<b.risk);
    Result:=a.code<b.code;
  end;

  function Summary(const pick:TDiscardChoice):string;
  begin
    if pick.idx=0 then Exit('none');
    Result:=Format('%s cost=%d keep=%d risk=%d feed=%d memory=%d unseen=%d possible=%s run=%s',
      [CardName(pick.code,False),pick.cost,pick.keep,pick.risk,pick.feed,
       pick.memory,pick.unseen,BoolToStr(pick.possible,True),BoolToStr(pick.protectedRun,True)]);
  end;

begin
  Result:=0;
  ours:=getcount(OWNER_PC);
  if ours=0 then Exit;
  if ours=1 then begin
    for i:=1 to MAX do if Cards[i].owner=OWNER_PC then begin
      SambaPCLog('DISCARD PLAN | only card | '+CardName(Cards[i].CardCode,False));
      Exit(i);
    end;
  end;
  stock:=getcount(OWNER_STOCK);
  pile:=getcount(OWNER_DISCARD);
  theirs:=getcount(OWNER_PLAYER);
  needed:=RequiredPickupMatches;
  urgent:=PCFinalScoring;
  finishing:=HasGoingOutCanastas(OWNER_PC) and (ours<=5);
  large:=(pile>=12) and (needed=2) and (theirs>=2) and not PCGoingOut;
  FillChar(known,SizeOf(known),0);
  FillChar(held,SizeOf(held),0);
  FillChar(remembered,SizeOf(remembered),0);
  FillChar(ownGroup,SizeOf(ownGroup),0);
  FillChar(oppGroup,SizeOf(oppGroup),0);
  FillChar(ownEnd,SizeOf(ownEnd),0);
  FillChar(oppEnd,SizeOf(oppEnd),0);
  FillChar(sizes,SizeOf(sizes),0);
  FillChar(low,SizeOf(low),0);
  FillChar(high,SizeOf(high),0);
  FillChar(runs,SizeOf(runs),0);
  pilePoints:=0; wilds:=0; buried:=0;
  for i:=1 to MAX do begin
    t:=PlayerDiscardedCards[i];
    if Natural(t) then Inc(remembered[t div 10]);
    o:=Cards[i].owner;
    if (o<>OWNER_PC) and (o<>OWNER_DISCARD) and ((o<501) or (o>699)) then Continue;
    t:=PublicFace(i);
    if o=OWNER_DISCARD then Inc(pilePoints,Cards[i].value);
    if Natural(t) then begin
      Inc(known[t div 10]);
      if o=OWNER_PC then Inc(held[t div 10]);
    end else if (o=OWNER_PC) and (t>400) then Inc(wilds);
    if (o<501) or (o=600) then Continue;
    Inc(sizes[o]);
    if Cards[i].SequenceFlag=1 then runs[o]:=True;
    if Natural(t) then begin
      if (low[o]=0) or (t<low[o]) then low[o]:=t;
      if t>high[o] then high[o]:=t;
    end;
  end;
  for slot:=501 to 699 do begin
    if (sizes[slot]<3) or (sizes[slot]>=7) or (low[slot]=0) then Continue;
    if runs[slot] then begin
      MarkEnd(low[slot]-10); MarkEnd(high[slot]+10);
    end else begin
      r:=low[slot] div 10;
      if slot<600 then begin
        if sizes[slot]>oppGroup[r] then oppGroup[r]:=sizes[slot];
      end else if sizes[slot]>ownGroup[r] then ownGroup[r]:=sizes[slot];
    end;
  end;
  // Pickup commits the top to a new rank. Only buried cards are free
  // to go directly onto another meld. Count the strongest immediate threat.
  for i:=1 to MAX do if Cards[i].owner=OWNER_DISCARD then begin
    t:=PublicFace(i);
    if not Natural(t) then Continue;
    if oppEnd[t]=6 then buried:=32
    else if (oppGroup[t div 10]=6) and (buried<20) then buried:=20;
  end;
  best:=Default(TDiscardChoice); second:=best; naturalBest:=best;
  // Only an unavoidable high pickup risk warrants a deliberate late freeze.
  exposed:=MaxInt;
  minChance:=101; pressure:=0; wildChoice:=best;
  // Protect valuable piles even when they are already frozen. A wild prevents
  // this pickup but remains in the pile. Avoid spending a developing wild meld.
  defend:=(theirs>=20) and (pile>=15) and (pilePoints>=150) and
    (PlayerOpeningMinimum=15) and not (PCGoingOut or finishing or urgent) and
    (wilds in [1,2]) and (PCTwosSlot=0) and (PCJokerSlot=0) and (PCMixedWildSlot=0);
  blocker:=best; freeze:=best; why:='lowest cost';
  for i:=1 to MAX do if Cards[i].owner=OWNER_PC then begin
    c:=Default(TDiscardChoice); c.idx:=i; c.code:=Cards[i].CardCode;
    t:=c.code;
    // PlayPCTurn has already replaced red threes. Exclude them in previews too.
    if (t=31) or (t=32) then Continue;
    if (t=33) or (t=34) then begin
      if large or urgent or finishing or ((pile>=3) and (PlayerOpeningMinimum=15)) then
        c.keep:=-8
      else c.keep:=24;
    end else if t>400 then begin
      c.keep:=65;
      if t=500 then Inc(c.keep,15);
      if urgent and not finishing then c.keep:=15;
      if (PCTwosSlot<>0) or (PCJokerSlot<>0) or (PCMixedWildSlot<>0) then Inc(c.keep,40);
    end else if Natural(t) then begin
      r:=t div 10;
      c.held:=held[r];
      c.unseen:=12-known[r];
      // A necessary condition only. Never inspect hidden matches or locked groups.
      c.possible:=(theirs>=needed) and (c.unseen>=needed);
      if (PlayerOpeningMinimum>15) and (theirs=needed) and
         ((needed+1)*Cards[i].value<PlayerOpeningMinimum) then c.possible:=False;
      c.protectedRun:=PCProtectSambaCard(i);
      if c.protectedRun then Inc(c.keep,1000);
      if c.held>=2 then Inc(c.keep,18);
      if c.held>=3 then Inc(c.keep,12);
      if ownGroup[r]>=5 then Inc(c.keep,32);
      if (ownGroup[r]>0) and (ownGroup[r]+c.held>=7) then Inc(c.keep,55);
      if (ownGroup[r]=0) and (c.held>=6) then Inc(c.keep,45);
      if (ownEnd[t]>=5) and (CountExactCards(t,OWNER_PC)=1) then Inc(c.keep,65);
      if urgent and not finishing and not c.protectedRun then c.keep:=c.keep div 2;
      if c.possible then begin
        weight:=c.unseen-needed+1;
        baseRisk:=4+pile div 2+pilePoints div 25+buried;
        if large then Inc(baseRisk,12);
        if theirs>=10 then Inc(baseRisk,5);
        c.risk:=baseRisk*(weight+3) div 7;
        // An exposed target is a secondary risk if the card is buried later.
        if oppGroup[r]>=5 then c.feed:=6;
        if oppGroup[r]=6 then c.feed:=12;
        if oppEnd[t]=5 then Inc(c.feed,6);
        if oppEnd[t]=6 then Inc(c.feed,16);
      end;
      if not c.protectedRun then begin
        if defend then begin
          chance:=0;
          if c.possible then chance:=MatchPercent(c.unseen);
          if chance<minChance then minChance:=chance;
        end;
        if not c.possible then exposed:=0
        else if c.unseen*3+Ord(oppGroup[r]>0)*5<exposed then
          exposed:=c.unseen*3+Ord(oppGroup[r]>0)*5;
      end;
      if remembered[r]>0 then c.memory:=3;
    end;
    c.cost:=c.keep+c.risk+c.feed-c.memory;
    if urgent or finishing then Dec(c.cost,Cards[i].value)
    else Inc(c.cost,Cards[i].value div 5);
    if (t=33) or (t=34) then blocker:=c;
    if (t>400) and Better(c,wildChoice) then wildChoice:=c;
    if (t>400) and (t<500) then freeze:=c;
    if Natural(t) and not c.protectedRun and Better(c,naturalBest) then naturalBest:=c;
    if Better(c,best) then begin second:=best; best:=c; end
    else if Better(c,second) then second:=c;
  end;
  if best.idx=0 then Exit;
  chosen:=best;
  if large and (blocker.idx<>0) then begin chosen:=blocker; why:='black three blocks large pile'; end
  else if large and (naturalBest.idx<>0) then begin
    chosen:=naturalBest; why:='large pile natural';
    if (pile>=18) and urgent and (stock<=12) and
       (wilds<=2) and (freeze.idx<>0) and (PCTwosSlot=0) and (PCJokerSlot=0) and
       (PCMixedWildSlot=0) and (exposed>=18) then begin
      chosen:=freeze; why:='late selective freeze';
    end;
  end;
  // No black three and no low-risk unprotected natural available. Compare the
  // cost of blocking now with keeping the wild. These are strategy weights.
  if defend and (blocker.idx=0) and (naturalBest.idx<>0) and
     (wildChoice.idx<>0) and (minChance>=60) then begin
    pressure:=minChance div 4;
    if buried>0 then Inc(pressure,10);
    if wildChoice.cost<naturalBest.cost+pressure then begin
      chosen:=wildChoice;
      why:='defensive wild block';
    end;
  end;
  // Do not force a natural over a substantially cheaper blocker on a
  // valuable open pile. Estimate matches for the actual proposed discard.
  // Preserve black threes, safe alternatives, finishes and wild development.
  if large and (theirs>=20) and (PlayerOpeningMinimum=15) and not finishing and
     (blocker.idx=0) and (naturalBest.idx<>0) and (chosen.idx=naturalBest.idx) and
     (wildChoice.idx<>0) and (wilds<=4) and (PCTwosSlot=0) and
     (PCJokerSlot=0) and (PCMixedWildSlot=0) and
     (((pile>=20) and (pilePoints>=200)) or
      (urgent and (stock<=12) and (pile>=15) and (pilePoints>=140))) then
  begin
    chance:=MatchPercent(naturalBest.unseen);
    if (exposed>0) and (chance>=60) and (naturalBest.cost-wildChoice.cost>=20) then
    begin
      chosen:=wildChoice;
      why:='valuable pile block';
    end;
    SambaPCLog(Format('DISCARD BLOCK | S%d | Player=%d pile=%d points=%d wilds=%d | %s cost=%d match=%d%% safe option=%s | %s cost=%d | selected=%s',
      [stock,theirs,pile,pilePoints,wilds,CardName(naturalBest.code,False),
       naturalBest.cost,chance,BoolToStr(exposed=0,True),CardName(wildChoice.code,False),
       wildChoice.cost,CardName(chosen.code,False)]));
  end;
  if chosen.idx<>best.idx then second:=best
  else if (wildChoice.idx<>0) and (chosen.idx=wildChoice.idx) and (naturalBest.idx<>0) then
    second:=naturalBest;
  if pressure>0 then begin
    if chosen.idx=wildChoice.idx then second:=naturalBest;
    SambaPCLog(Format('DISCARD DEFENSE | S%d | Player=%d stock=%d pile=%d points=%d need=%d | minimum match estimate=%d%% | natural=%s cost=%d + pressure=%d | wild=%s cost=%d | selected=%s',
      [stock,theirs,stock,pile,pilePoints,needed,minChance,CardName(naturalBest.code,False),
       naturalBest.cost,pressure,CardName(wildChoice.code,False),wildChoice.cost,CardName(chosen.code,False)]));
  end;
  Result:=chosen.idx;
  SambaPCLog(Format('DISCARD PLAN | S%d | pile=%d points=%d need=%d buried=%d urgent=%s finish=%s | %s | selected=%s | alternative=%s',
    [stock,pile,pilePoints,needed,buried,BoolToStr(urgent,True),BoolToStr(finishing,True),
     why,Summary(chosen),Summary(second)]));
end;

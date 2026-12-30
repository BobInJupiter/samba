// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
// One more two-card draw for an established six-card meld.
// Only exposed cards and the PC hand reduce the known deck inventory.
type
  TCompletion = record
    description:string;
    bonus,outs,wildOuts,onTable,inPile,inHand,estimate:integer;
  end;

function CompletionAt(game:TForm1; slot:integer; out c:TCompletion):boolean;
var i,o,t,r,s,lo,hi,suit,rank,seq,naturals,twos,jokers,unseen:integer;
    lowCode,highCode,stock,players,primary,extra,kind:integer;
    wantTwos,wantJokers,allowRankWild:boolean;
    ranks:set of 4..14;

  // Numerator of the chance of at least one hit in two draws.
  function Hits(n:integer):integer;
  begin
    Result:=unseen*(unseen-1)-(unseen-n)*(unseen-n-1);
  end;

  procedure Endpoint(code:integer);
  begin
    if c.description<>'' then c.description:=c.description+' or ';
    c.description:=c.description+game.PCCardDescription(code);
    Inc(primary,3);
  end;

begin
  Result:=False;
  c:=Default(TCompletion);
  if (slot<=600) or (slot>=game.next6slot) or (game.getcount(slot)<>6) then Exit;
  lo:=15; hi:=0; seq:=0; suit:=0; rank:=0; naturals:=0;
  twos:=0; jokers:=0; ranks:=[];
  for i:=1 to MAX do
    if game.Cards[i].owner=slot then
    begin
      // A two played as a Queen still consumes a two, never a Queen.
      t:=game.Cards[i].OriginalCardCode;
      if t=500 then Inc(jokers)
      else if (t>=496) and (t<=499) then Inc(twos)
      else begin
        r:=t div 10; s:=t mod 10;
        if (r<4) or (r>14) or (s<1) or (s>4) then Exit;
        Inc(naturals);
        if game.Cards[i].SequenceFlag=1 then
        begin
          if (suit<>0) and (suit<>s) then Exit;
          suit:=s; Inc(seq); Include(ranks,r);
          if r<lo then lo:=r;
          if r>hi then hi:=r;
        end
        else begin
          if (rank<>0) and (rank<>r) then Exit;
          rank:=r;
        end;
      end;
    end;
  primary:=0; extra:=0; lowCode:=-1; highCode:=-1;
  wantTwos:=False; wantJokers:=False; allowRankWild:=False;
  if seq>0 then
  begin
    if (seq<>6) or (hi-lo<>5) then Exit;
    for r:=lo to hi do if not (r in ranks) then Exit;
    if lo>4 then begin lowCode:=(lo-1)*10+suit; Endpoint(lowCode); end;
    if hi<14 then begin highCode:=(hi+1)*10+suit; Endpoint(highCode); end;
    c.description:='Samba needs '+c.description;
    c.bonus:=SAMBA_POINTS;
  end
  else if naturals>0 then
  begin
    if not game.RankWildsLegal(naturals+1,twos+jokers) then Exit;
    primary:=12;
    c.description:='rank '+game.CardName(rank*10+1,True);
    if twos+jokers>0 then c.bonus:=MIXED_CANASTA_POINTS
    else if rank=14 then c.bonus:=ACE_CANASTA_POINTS
    else c.bonus:=PURE_CANASTA_POINTS;
    allowRankWild:=game.RankWildsLegal(naturals,twos+jokers+1);
    if allowRankWild then extra:=12+game.ActiveJokerCount;
  end
  else begin
    if not game.ActiveWildCanastasAllowed then Exit;
    if (twos=6) and (slot=game.PCTwosSlot) then
    begin
      wantTwos:=True; c.description:='pure twos'; c.bonus:=TWOS_CANASTA_POINTS;
    end
    else if (jokers=6) and (slot=game.pcJokerSlot) then
    begin
      wantJokers:=True; c.description:='pure Jokers'; c.bonus:=PURE_JOKER_CANASTA_POINTS;
    end
    else if (slot=game.PCMixedWildSlot) and (twos>0) and (jokers>0) then
    begin
      wantTwos:=WildMixAllows(twos,jokers,False);
      wantJokers:=WildMixAllows(twos,jokers,True);
      c.description:='mixed wild'; c.bonus:=MIXED_WILD_CANASTA_POINTS;
    end
    else Exit;
    if wantTwos then Inc(primary,12);
    if wantJokers then Inc(primary,game.ActiveJokerCount);
  end;

  for i:=1 to MAX do
  begin
    o:=game.Cards[i].owner;
    if not ((o=OWNER_PC) or (o=OWNER_DISCARD) or ((o>=500) and (o<700))) then Continue;
    t:=game.Cards[i].OriginalCardCode;
    kind:=0;
    if (t=lowCode) or (t=highCode) or ((rank>0) and (t div 10=rank)) or
       (wantTwos and (t>=496) and (t<=499)) or (wantJokers and (t=500)) then kind:=1
    else if allowRankWild and (t>=496) and (t<=500) then kind:=2;
    if kind=0 then Continue;
    if kind=1 then Dec(primary) else Dec(extra);
    if o=OWNER_PC then Inc(c.inHand)
    else if o=OWNER_DISCARD then Inc(c.inPile)
    else Inc(c.onTable);
  end;
  stock:=game.getcount(OWNER_STOCK); players:=game.getcount(OWNER_PLAYER);
  unseen:=stock+players;
  if (primary<0) or (extra<0) or (primary+extra>unseen) then Exit;
  c.outs:=primary; c.wildOuts:=extra;
  // Prefer a natural if both draws hit. A wild added to a rank earns only 300.
  // Buried cards need a future legal pickup, so give them no draw credit.
  if (unseen>=2) and (stock>=2) then
    c.estimate:=(Hits(primary)*c.bonus+
      (Hits(primary+extra)-Hits(primary))*MIXED_CANASTA_POINTS) div (unseen*(unseen-1));
  Result:=True;
end;

function WaitForCompletion(game:TForm1; const phase:string; target,ceiling,visible:integer):boolean;
const MinimumExpectedBonus=120; // Conservative tuning threshold, not a rule of play.
var c:TCompletion; slot,best,bestSlot,stock,players:integer;
    reason,prefix:string;
begin
  Result:=False;
  stock:=game.getcount(OWNER_STOCK); players:=game.getcount(OWNER_PLAYER);
  prefix:='COMPLETION | S'+IntToStr(stock)+' | '+phase;
  best:=0; bestSlot:=0; reason:='';
  if game.PCCompletionWaitUsed and not game.PCCompletionHolding then reason:='wait already used'
  else if ceiling>=target then reason:='possible game win'
  else if visible>=target-NearTargetPoints then reason:='opponent near target'
  else if game.HasGoingOutCanastas(OWNER_PLAYER) then reason:='opponent eligible'
  else if players<=6 then reason:='small opponent hand'
  else if (stock<4) or game.PCFinalScoring then reason:='short stock';
  for slot:=601 to game.next6slot-1 do
    if CompletionAt(game,slot,c) then
    begin
      SambaPCLog(prefix+' | slot='+IntToStr(slot)+' '+c.description+
        ' | bonus='+IntToStr(c.bonus)+' | table='+IntToStr(c.onTable)+
        ' pile='+IntToStr(c.inPile)+' held='+IntToStr(c.inHand)+
        ' | unseen='+IntToStr(c.outs)+' extra wilds='+IntToStr(c.wildOuts)+
        ' | two-draw estimate='+IntToStr(c.estimate));
      if c.inHand>0 then reason:='completion already held';
      if (bestSlot=0) or (c.estimate>best) then
      begin best:=c.estimate; bestSlot:=slot; end;
    end;
  if bestSlot=0 then Exit;
  if reason='' then
    if best<MinimumExpectedBonus then reason:='insufficient draw value'
    else begin
      Result:=True;
      game.PCCompletionHolding:=True;
      game.PCCompletionWaitUsed:=True;
      reason:='hold one turn';
    end;
  SambaPCLog(prefix+' | best slot='+IntToStr(bestSlot)+' | Player cards='+IntToStr(players)+
    ' | '+reason);
end;


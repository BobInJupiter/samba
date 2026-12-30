// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
// Observer only. A window can be possible even with no cards held.
// Each distinct suit/start counts once, including extensions of a single PC run.
type
  TDiagRanks = set of 4..14;
  TDiagWindows = record
    total:integer;
    counts:array[1..4] of integer;
    blocked:array[1..4] of TDiagRanks;
    missing:TDiagRanks;
  end;

function DiagRankList(const ranks:TDiagRanks):string;
const names:array[4..14] of string=('4','5','6','7','8','9','10','J','Q','K','A');
var r:integer;
begin
  Result:='';
  for r:=4 to 14 do if r in ranks then
  begin
    if Result<>'' then Result:=Result+',';
    Result:=Result+names[r];
  end;
end;

function DiagWindows(game:TForm1; proposed,bestSuit,bestStart,bestHeld:integer):TDiagWindows;
var committed:array[1..4,4..14] of integer;
    held:array[1..4] of TDiagRanks;
    runs:array[601..MAX+650] of TDiagRanks;
    suits:array[601..MAX+650] of integer;
    i,o,t,r,s,st,slot,k:integer;
    window,extension,need:TDiagRanks;
    possible,found:boolean;
begin
  FillChar(Result,SizeOf(Result),0);
  FillChar(committed,SizeOf(committed),0);
  FillChar(held,SizeOf(held),0);
  FillChar(runs,SizeOf(runs),0);
  FillChar(suits,SizeOf(suits),0);
  for i:=1 to MAX do
  begin
    o:=game.Cards[i].owner;
    if not ((o=OWNER_PC) or (o=8) or ((o>=500) and (o<700)) or (i=proposed)) then Continue;
    t:=game.Cards[i].OriginalCardCode;
    r:=t div 10; s:=t mod 10;
    if (r<4) or (r>14) or (s<1) or (s>4) then Continue;
    if (i<>proposed) and ((o=OWNER_PC) or (o=8)) then Include(held[s],r)
    else
    begin
      Inc(committed[s,r]);
      if (o>=601) and (o<game.next6slot) and (game.Cards[i].SequenceFlag=1)
         and (game.sicanasta[o]=0) then
      begin
        Include(runs[o],r);
        suits[o]:=s;
      end;
    end;
  end;
  found:=False;
  for s:=1 to 4 do
  begin
    // Three physical copies of each natural. Substituted wilds never count.
    for r:=4 to 14 do if committed[s,r]>=3 then Include(Result.blocked[s],r);
    for st:=4 to 8 do
    begin
      window:=[st..st+6]; possible:=False;
      for slot:=600 to game.next6slot-1 do
      begin
        extension:=[];
        if slot<>600 then
        begin
          if (suits[slot]<>s) or not (runs[slot]<=window) or (runs[slot]=window) then Continue;
          extension:=runs[slot];
        end;
        need:=window-extension-held[s];
        if (need*Result.blocked[s])<>[] then Continue;
        possible:=True;
        if not found and (s=bestSuit) and (st=bestStart) then
        begin
          k:=7;
          for r:=st to st+6 do if r in need then Dec(k);
          if k=bestHeld then begin Result.missing:=need; found:=True; end;
        end;
      end;
      if possible then begin Inc(Result.counts[s]); Inc(Result.total); end;
    end;
  end;
end;

// Inspect the selected transfer just before its owner changes. Never veto a move.
procedure TraceRankCommit(game:TForm1; idx:integer; const action:string);
var prior,projected:TDiagWindows; t,s,r:integer; detail:string;
begin
  if not SAMBA_PC_DIAGNOSTICS then Exit;
  t:=game.Cards[idx].OriginalCardCode; r:=t div 10; s:=t mod 10;
  if (r<4) or (r>14) or (s<1) or (s>4) then Exit;
  prior:=DiagWindows(game,0,0,0,0);
  projected:=DiagWindows(game,idx,0,0,0);
  if prior.total=projected.total then Exit;
  detail:='SAMBA IMPACT | '+action+' | '+DiagRankList([r])+Copy('DHSC',s,1)+
    ' | viable='+IntToStr(prior.total)+' -> '+IntToStr(projected.total);
  if projected.total=0 then detail:=detail+' | last window lost';
  SambaPCLog(detail);
end;

function TraceSambaState(game:TForm1; const phase:string; stock,playerCount:integer;
  out required,completed,eligible:boolean):integer;
var w:TDiagWindows; s,bs,st,c,v:integer; detail,reason:string;
begin
  required:=RequireSambaToGoOut;
  completed:=game.HasCompletedSamba(OWNER_PC);
  eligible:=game.HasGoingOutCanastas(OWNER_PC);
  game.EvaluatePCSamba(bs,st,c,v);
  w:=DiagWindows(game,0,bs,st,c);
  Result:=w.total;
  detail:='SAMBA STATE | '+phase+' | S'+IntToStr(stock)+' | viable='+IntToStr(w.total);
  for s:=1 to 4 do detail:=detail+' '+Copy('DHSC',s,1)+'='+IntToStr(w.counts[s])+
    ' blocked['+DiagRankList(w.blocked[s])+']';
  if bs=0 then detail:=detail+' | best=none'
  else detail:=detail+' | best='+Copy('DHSC',bs,1)+IntToStr(st)+'-'+IntToStr(st+6)+
    ' held='+IntToStr(c)+' missing['+DiagRankList(w.missing)+']';
  reason:='';
  if stock<=20 then
  begin
    if (game.StockRefillLimit>=0) and (game.StockRefillsUsed>=game.StockRefillLimit) then
      reason:='refills exhausted ';
    if stock+game.getcount(OWNER_DISCARD)<=21 then reason:=reason+'short stock+pile ';
  end;
  if game.HasGoingOutCanastas(OWNER_PLAYER) then
  begin
    reason:=reason+'Player eligible';
    if playerCount<=3 then reason:=reason+' (3 or fewer)';
  end;
  if reason='' then reason:='none';
  SambaPCLog(detail+' | required='+BoolToStr(required,True)+' completed='+BoolToStr(completed,True)+
    ' canastasEligible='+BoolToStr(eligible,True)+' | urgency='+Trim(reason)+
    ' | reserve='+IntToStr(game.PCMeldReserve));
end;


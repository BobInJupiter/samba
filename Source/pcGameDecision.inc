// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
// A preference only. Eligibility and the final discard remain game rules.
type
  TFinishPreference = (fpNormal, fpClose, fpWait, fpWaitNearTarget, fpWaitCompletion);

const NearTargetPoints=100;

function FinishPreference(target,pcFloor,pcCeiling,playerVisible,playerCards:integer;
  urgent:boolean):TFinishPreference;
const
  HighPenaltyPerCard=15; // Stress the usual ten-point estimate before delaying.
begin
  Result:=fpNormal;
  if (pcFloor>=target) and (pcFloor>playerVisible) then Exit(fpClose);
  // Score urgently, but avoid an elective finish that projects a game loss.
  Dec(playerVisible,HighPenaltyPerCard*playerCards);
  if playerVisible<=pcCeiling then Exit;
  if playerVisible>=target then Result:=fpWait
  else if (not urgent) and (target-playerVisible<=NearTargetPoints) then Result:=fpWaitNearTarget;
end;

{$I pcCompletion.inc}

// Mirror countPoints for a completed slot, including a bonus still
// awaiting the next screen refresh. No temporary ownership changes.
function FinishBonus(game:TForm1; slot,rankCode:integer; withWild:boolean):integer;
var i:integer;
begin
  if slot>600 then begin
    if slot=game.PCTwosSlot then Exit(TWOS_CANASTA_POINTS);
    if slot=game.pcJokerSlot then Exit(PURE_JOKER_CANASTA_POINTS);
    if slot=game.PCMixedWildSlot then Exit(MIXED_WILD_CANASTA_POINTS);
    for i:=1 to MAX do if game.Cards[i].owner=slot then begin
      if game.Cards[i].SequenceFlag=1 then Exit(SAMBA_POINTS);
      if game.Cards[i].OriginalCardCode<400 then rankCode:=game.Cards[i].OriginalCardCode;
    end;
    withWild:=withWild or (game.CountSlotWilds(slot)>0);
  end;
  if withWild then Exit(MIXED_CANASTA_POINTS);
  if rankCode div 10=14 then Exit(ACE_CANASTA_POINTS);
  Result:=PURE_CANASTA_POINTS;
end;

function PCGamePreference(game:TForm1; const phase:string;
  considerCompletion:boolean=False; bonus:integer=0; added:integer=0):TFinishPreference;
var i,o,target,playerVisible,playerCards,pcFloor,pcHeld,red:integer;
    playerMelded:boolean;
    sizes:array[600..700] of integer;
    decision:string;
begin
  Result:=fpNormal;
  if game.b10000 then target:=10000 else target:=15000;
  playerVisible:=game.PlayerGamePoints;
  playerCards:=0; playerMelded:=False;
  pcFloor:=game.PCGamePoints+GOING_OUT_BONUS;
  pcHeld:=0; red:=0;
  FillChar(sizes,SizeOf(sizes),0);
  // Score live table cards because several adds can precede a score refresh.
  // Count concealed Player cards without reading their ranks or values.
  for i:=1 to MAX do
  begin
    o:=game.Cards[i].owner;
    if o=OWNER_PLAYER then Inc(playerCards)
    else if (o>=500) and (o<600) then playerMelded:=True
    else if o=OWNER_PC then Inc(pcHeld,game.Cards[i].value)
    else if (o=OWNER_PC_BUFFER) or (o=OWNER_PLAYER_BUFFER) then Exit
    else if (o>=600) and (o<700) then
    begin
      Inc(sizes[o]);
      if game.Cards[i].CardCode>32 then Inc(pcFloor,game.Cards[i].value)
      else if game.Cards[i].CardCode in [31,32] then Inc(red,100);
    end;
  end;
  if red=600 then red:=1000;
  Inc(pcFloor,red+game.pcCanastaBonus);
  if playerMelded then Inc(playerVisible,game.playerMeldCards+game.playerBlackThrees+
    game.playerCanastaBonus+game.PlayerRedThreeScore);
  if (bonus=0) and not considerCompletion and (pcFloor<target) and (playerVisible<target-NearTargetPoints) then Exit;
  // Ordinary decisions retain the original fallback for unscored bonuses.
  for o:=601 to game.next6slot-1 do
    if (sizes[o]>=7) and (game.pcMeldBonusBySlot[o]=0) then begin
      if bonus=0 then Exit;
      Inc(pcFloor,FinishBonus(game,o,0,False));
    end;
  if not game.HasGoingOutCanastas(OWNER_PC) then Exit;
  if bonus>0 then begin
    // Only an elective finish is being priced. The final discard scores zero.
    Inc(pcFloor,added+bonus);
    pcHeld:=0;
  end;
  Result:=FinishPreference(target,pcFloor,pcFloor+pcHeld,playerVisible,playerCards,
    game.PCFinalScoring);
  // Risk an extra turn only if the opponent still needs a qualifying meld.
  if (Result=fpWaitNearTarget) and game.HasGoingOutCanastas(OWNER_PLAYER) then
    Result:=fpNormal;
  if considerCompletion and (Result=fpNormal) then
  begin
    if WaitForCompletion(game,phase,target,pcFloor+pcHeld,playerVisible) then
      Result:=fpWaitCompletion
    else if (pcFloor<target) and (playerVisible<target-NearTargetPoints) then Exit;
  end;
  case Result of
    fpWaitCompletion:decision:='hold for completion';
    fpWait:decision:='hold';
    fpWaitNearTarget:decision:='hold near target';
    fpClose:decision:='favor finish';
    else decision:='normal';
  end;
  if bonus>0 then
    SambaPCLog(Format('FINISH BONUS | %s | S%d | added=%d bonus=%d | PC if out=%d | Player visible=%d cards=%d | %s',
      [phase,game.getcount(OWNER_STOCK),added,bonus,pcFloor,playerVisible,playerCards,decision]));
  SambaPCLog('GAME DECISION | '+phase+' | S'+IntToStr(game.getcount(OWNER_STOCK))+
    ' | target='+IntToStr(target)+' | PC if out='+IntToStr(pcFloor)+'..'+IntToStr(pcFloor+pcHeld)+
    ' | Player visible='+IntToStr(playerVisible)+' cards='+IntToStr(playerCards)+
    ' | '+decision);
end;

// Hold only a voluntary finish projecting a game loss. A new bonus is
// worth banking when play can continue or the result is still uncertain.
function HoldBonusFinish(game:TForm1; used,added,bonus:integer; const phase:string):boolean;
var held:integer;
begin
  held:=game.getcount(OWNER_PC);
  if (held<2) or (used<held-1) or (used>held) then Exit(False);
  Result:=PCGamePreference(game,phase,False,bonus,added)=fpWait;
end;

function HoldFinishingMeld(game:TForm1; used,slot:integer; const phase:string;
  cardIndex:integer=0; twos:integer=0; jokers:integer=0):boolean;
var held,added,bonus,code:integer;
begin
  Result:=False;
  held:=game.getcount(OWNER_PC);
  if (held<2) or (used<=0) or (used>held) or (held-used>1) then Exit;
  if ((slot=0) and (used>=7)) or
     ((slot>0) and (game.getcount(slot)<7) and (game.getcount(slot)+used>=7)) then
  begin
    if cardIndex>0 then begin
      code:=game.Cards[cardIndex].CardCode;
      added:=(used-twos-jokers)*game.Cards[cardIndex].value+20*twos+50*jokers;
      bonus:=FinishBonus(game,slot,code,twos+jokers>0);
    end else if slot>0 then begin
      // Wild allocation spends twos first, then Jokers.
      twos:=game.CountOwnerTwos(OWNER_PC);
      if twos>used then twos:=used;
      added:=20*twos+50*(used-twos);
      bonus:=MIXED_CANASTA_POINTS;
    end else begin
      if game.CountPCWilds<>used then Exit;
      twos:=game.CountOwnerTwos(OWNER_PC);
      added:=20*twos+50*(used-twos);
      if twos=0 then bonus:=PURE_JOKER_CANASTA_POINTS
      else if twos=used then bonus:=TWOS_CANASTA_POINTS
      else bonus:=MIXED_WILD_CANASTA_POINTS;
    end;
    Exit(HoldBonusFinish(game,used,added,bonus,phase));
  end;
  Result:=PCGamePreference(game,phase,True) in [fpWait,fpWaitNearTarget,fpWaitCompletion];
end;

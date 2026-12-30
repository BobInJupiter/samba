// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — GENERAL GAME FUNCTIONS
  File: functions.pas
  Purpose: Utility routines for card arrangement, text drawing, going out, card comparisons, sequences, sorting, counting, and stock/discard management.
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

// 31.25: Shared state declared before the functions that reference it.
// Test 31.11: The most recently moved hand card must remain in front after
// mouse release. This is presentation state only; no card ownership or
// arrangement coordinates are changed.
var lastHandCardInFront:integer = 0;
// 31.14: stable hand paint priority; later drops must not reorder earlier drops.
var handPaintSerial:integer = 0;
// 31.23 diagnostics: one snapshot at drag start and one after release.
// No changes to card sorting or gameplay in this build.
var layerDiagStage:string = '';
var layerDiagCount:integer = 0;
var layerDiagPaint:string = '';
// The card rotation uses MAX+1 as a temporary physical-card slot.
var handPaintOrder:array[1..MAX+1] of integer;
var stockReplenishedNotice:boolean = FALSE;


// Shift the player's hand up if the melds need more space.
// Move the player hand upward if melds crowd its display area.
procedure  TForm1.ShiftPlayerHandUp;
var n,y:integer;
begin
  y:=1000;
  for n:=1 to MAX  do
  begin
    if (Cards[n].owner>=500) and (Cards[n].owner<600) and  (Cards[n].rect.y<y) then y:=Cards[n].rect.y;
  end;
  for n:=1 to MAX do
  begin
    if (Cards[n].owner=3) and (Cards[n].rect.y>y-80) then
    begin
        Cards[n].y:=y-100;

    end;
  end;
end;

const
  FontAdvances: array[32..255] of Byte = (
    {$I sambafontadvances.inc}
  );

function TableGlyph(const Value: UnicodeString; var Index: Integer): Integer;
begin
  Result:=Ord(Value[Index]);
  Inc(Index);
  // Consume a supplementary character as one fallback glyph.
  if (Result>=$D800) and (Result<=$DBFF) and (Index<=Length(Value)) and
     (Ord(Value[Index])>=$DC00) and (Ord(Value[Index])<=$DFFF) then Inc(Index);
  if (Result<32) or ((Result>=127) and (Result<160)) or (Result>255) then
    Result:=Ord('?');
end;

function StatusWidth(const Value: string): Integer;
var letters: UnicodeString;
    index, glyph: Integer;
begin
  letters:=UTF8Decode(Value);
  index:=1;
  Result:=0;
  while index<=Length(letters) do
  begin
    glyph:=TableGlyph(letters,index);
    Inc(Result,FontAdvances[glyph]);
  end;
end;

procedure TForm1.drawtext(s:string;x,y:integer;small:boolean;black:boolean;letterSpacing:integer);
var letters: UnicodeString;
    index, glyph, offset, spacing, cellWidth, cellHeight: Integer;
    sourceRect,destRect: TSDL_Rect;
    glyphSurface: PSDL_Surface;
begin
  letters:=UTF8Decode(s);
  index:=1;
  offset:=0;
  spacing:=0;
  cellWidth:=24;
  cellHeight:=25;
  glyphSurface:=Font1;
  if small then
  begin
    cellWidth:=18;
    cellHeight:=18;
    glyphSurface:=FontSmall;
    if black then glyphSurface:=FontBlackSmall;
  end;
  while index<=Length(letters) do
  begin
    glyph:=TableGlyph(letters,index);
    sourceRect.x:=((glyph-32) mod 16)*cellWidth;
    sourceRect.y:=((glyph-32) div 16)*cellHeight;
    sourceRect.w:=cellWidth;
    sourceRect.h:=cellHeight;
    destRect.x:=x+offset+spacing;
    if small then destRect.x:=x+Round(offset*0.72)+spacing;
    destRect.y:=y;
    SDL_BlitSurface(glyphSurface,@sourceRect,Display,@destRect);
    Inc(offset,FontAdvances[glyph]);
    Inc(spacing,letterSpacing);
  end;
end;


// ---------------------- floating text-------------------------
// Animate floating text and remove messages when they leave the screen.
procedure TForm1.drawftext;
var n:integer;
begin
  for n:= 1 to 20 do
  begin
    if (ftext[n].x>0) then
    begin
      inc(fText[n].y,2);
      if ftext[n].y>display^.h-500 then inc(fText[n].y,5);
      if ftext[n].y>display^.h-400 then inc(fText[n].y,5);
      if ftext[n].y>display^.h-300 then inc(fText[n].y,5);
      if ftext[n].y>display^.h-30 then ftext[n].x:=0
      else drawtext(ftext[n].s,ftext[n].x,ftext[n].y);
    end;
  end;
end;



// Animate turning a card over (legacy implementation commented out)
// Card-turn animation stub; original animation is commented out.
procedure tform1.FlipCard(CardIdx:integer);
// var i,z: integer;
begin
  {if linux then z:=10 else z:=2;
  Cards[CardIdx].front.Stretch:=true;
  Cards[CardIdx].back.Stretch:=true;
  if (Cards[CardIdx].front.IsVisible) then  // Front to back
  begin
    i:=78;
    Cards[CardIdx].back.Top:=Cards[CardIdx].rect.y;
    while i>20 do
    begin
      Cards[CardIdx].front.Width:=i;
      Cards[CardIdx].rect.x:=Cards[CardIdx].rect.x+(i div 10);
      Cards[CardIdx].back.left:=Cards[CardIdx].rect.x;
      form1.Update;
      i:=i-z;
    end;
    Cards[CardIdx].front.hide;
    Cards[CardIdx].front.Width:=78;
    Cards[CardIdx].back.Width:=1;
    Cards[CardIdx].back.BringToFront;
    Cards[CardIdx].back.show;
    i:=18;
    while i<80 do
    begin
      Cards[CardIdx].back.Width:=i;
      Cards[CardIdx].back.left:=Cards[CardIdx].back.left-(i div 10);
      Cards[CardIdx].rect.x:=Cards[CardIdx].back.left;
      form1.Update;
      i:=i+z;
    end;
  end
  else
  begin                 // Back to front
    i:=78;
    Cards[CardIdx].rect.y:=Cards[CardIdx].back.top;
    while i>20 do
    begin
      Cards[CardIdx].back.Width:=i;
      Cards[CardIdx].back.left:=Cards[CardIdx].back.left+(i div 20);
      Cards[CardIdx].rect.x:=Cards[CardIdx].back.left;
      form1.Update;
      i:=i-z;
    end;
    Cards[CardIdx].back.hide;
    Cards[CardIdx].back.Width:=78;
    Cards[CardIdx].front.Width:=1;
    Cards[CardIdx].front.BringToFront;
    Cards[CardIdx].front.show;
    i:=18;
    while i<80 do
    begin
      Cards[CardIdx].front.Width:=i;
      Cards[CardIdx].rect.x:=Cards[CardIdx].back.left-(i div 20);
      Cards[CardIdx].back.left:=Cards[CardIdx].rect.x;
      form1.Update;
      i:=i+z;
    end;
  end;

  Cards[CardIdx].front.Stretch:=false;
  Cards[CardIdx].back.Stretch:=false;}
  // drawSDLcards(0,0);
end;

{$I  win1.pas }

// TRUE if the owner holds only black threes
// Test whether a hand contains only black threes.
function TForm1.OnlyBlackThreesLeft(iOwner:integer):BOOLEAN;
var breturn:boolean;
begin
  breturn:=FALSE;
  if (getcount(iOwner)>=3) and       // Owner holds only black threes
       (CountExactCards(33,iOwner)+CountExactCards(34,iOwner)=getcount(iOwner)) then
  breturn:=true;
  Result:=bReturn;
end;


procedure TForm1.PositionDiscard(n:integer);
const
  PileLeft=120; PileTop=10;
  // The 120 x 77 sideways face extends 21 and 22 pixels past a 77 x 120 card.
  Inset=(120-77) div 2;
begin
  Cards[n].x:=PileLeft;
  Cards[n].y:=PileTop;
  // Older hands and their undo entries may mark a blocking black three sideways.
  if Cards[n].IsRotated and (Cards[n].CardCode in [33,34]) then
  begin
    Cards[n].IsRotated:=False;
    Cards[n].Rect.w:=77;
    Cards[n].Rect.h:=120;
  end;
  if Cards[n].IsRotated then
  begin
    Dec(Cards[n].x,Inset);
    Inc(Cards[n].y,Inset);
  end;
  Cards[n].Rect.x:=Cards[n].x;
  Cards[n].Rect.y:=Cards[n].y;
end;

// Turn wild cards to indicate that the discard pile is frozen
// Visually turn a card to indicate discard-pile restrictions.
procedure TForm1.RotateCard(n:integer);
var ImagePathPtr:pchar;
begin
  if Cards[n].IsRotated=false then
  begin
      if (Cards[n].CardCode<496) or (Cards[n].CardCode>500) then Exit;
      if Cards[n].CardCode=499 then ImagePathPtr:=pchar(carddir+'/pics/49a.png');
      if Cards[n].CardCode=498 then ImagePathPtr:=pchar(carddir+'/pics/50a.png');
      if Cards[n].CardCode=497 then ImagePathPtr:=pchar(carddir+'/pics/51a.png');
      if Cards[n].CardCode=496 then ImagePathPtr:=pchar(carddir+'/pics/52a.png');
      if Cards[n].CardCode=500 then ImagePathPtr:=pchar(carddir+'/pics/53a.png');
      Cards[n].iFront:=IMG_LOAD(ImagePathPtr);
    Cards[n].IsRotated:=true;
  end
  else
  begin
      if Cards[n].CardCode=33 then ImagePathPtr:=pchar(carddir+'/pics/46.png');
      if Cards[n].CardCode=34 then ImagePathPtr:=pchar(carddir+'/pics/45.png');
      if Cards[n].CardCode=499 then ImagePathPtr:=pchar(carddir+'/pics/49.png');
      if Cards[n].CardCode=498 then ImagePathPtr:=pchar(carddir+'/pics/50.png');
      if Cards[n].CardCode=497 then ImagePathPtr:=pchar(carddir+'/pics/51.png');
      if Cards[n].CardCode=496 then ImagePathPtr:=pchar(carddir+'/pics/52.png');
      if Cards[n].CardCode=500 then ImagePathPtr:=pchar(carddir+'/pics/53.png');
      Cards[n].iFront:=IMG_LOAD(ImagePathPtr);
    Cards[n].IsRotated:=false;
  end;
end;


// Player goes out.
// Handle the human player going out and update round state.
// IMPORTANT: Review going-out eligibility and final-card handling before
// changing the rules; this routine changes both cards and score state.
// Shared eligibility gate for voluntary going out. The scoring routines
// maintain these flags from the completed canastas on each player's table.
// A forced end caused by exhausted stock is not a voluntary go-out.
function TForm1.HasGoingOutCanastas(iOwner:integer):boolean;
var
  slot, lastSlot, n, cardCount, SampleCardCode:integer;
  hasPure, hasMixed, hasJoker, hasTwo, hasSamba, hasOtherCanasta, isSequence:boolean;
begin
  // Verify going-out eligibility from the current completed melds, not
  // from scoring counters or flags that might be stale after state changes.
  Result:=False;
  if iOwner=OWNER_PLAYER then begin
    slot:=500; lastSlot:=next5slot;
  end else if iOwner=OWNER_PC then begin
    slot:=600; lastSlot:=next6slot;
  end else Exit;
  hasPure:=False;
  hasMixed:=False;
  hasSamba:=False;
  hasOtherCanasta:=False;
  while slot<=lastSlot do begin
    cardCount:=0;
    SampleCardCode:=0;
    hasJoker:=False;
    hasTwo:=False;
    for n:=1 to MAX do
      if Cards[n].owner=slot then begin
        Inc(cardCount);
        if SampleCardCode=0 then SampleCardCode:=Cards[n].CardCode;
        if Cards[n].CardCode=500 then hasJoker:=True;
        if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) then hasTwo:=True;
      end;
    if cardCount>=7 then begin
      // A Samba is a seven-card sequence, not a ranked or wild canasta.
      // Count another completed canasta in a different meld slot.
      isSequence:=False;
      if (SampleCardCode>40) and (SampleCardCode<400) then
        for n:=1 to MAX do
          if (Cards[n].owner=slot) and (Cards[n].SequenceFlag=1) then
          begin
            isSequence:=True;
            Break;
          end;
      if isSequence and (cardCount<>7) then begin Inc(slot); Continue; end;
      if isSequence then hasSamba:=True else hasOtherCanasta:=True;
      // Match countPoints: ordinary melds with wilds are mixed;
      // all-wild melds containing both twos and jokers are also mixed.
      if (CountSlotWilds(slot)>0) or
         ((SampleCardCode>400) and hasJoker and hasTwo) then
        hasMixed:=True
      else
        hasPure:=True;
    end;
    if RequireSambaToGoOut then
    begin
      if hasSamba and hasOtherCanasta then begin Result:=True; Exit; end;
    end
    else if hasPure and hasMixed then begin Result:=True; Exit; end;
    Inc(slot);
  end;
end;

// A completed Samba is exactly seven cards in a sequence meld.
function TForm1.HasCompletedSamba(iOwner:integer):boolean;
var slot, firstSlot, lastSlot, n, cardCount:integer; isSequence:Boolean;
begin
  Result:=False;
  if iOwner=OWNER_PLAYER then begin firstSlot:=500; lastSlot:=next5slot; end
  else if iOwner=OWNER_PC then begin firstSlot:=600; lastSlot:=next6slot; end
  else Exit;
  for slot:=firstSlot to lastSlot do
  begin
    cardCount:=0; isSequence:=False;
    for n:=1 to MAX do
      if Cards[n].owner=slot then
      begin
        Inc(cardCount);
        if Cards[n].SequenceFlag=1 then isSequence:=True;
      end;
    if (cardCount=7) and isSequence then begin Result:=True; Exit; end;
  end;
end;

// Score a PC card as part of a possible seven-rank Samba, even when
// the ranks are not consecutive. Every legal seven-card run includes 8,9,10.
// Return 2 or more for protected candidates, retaining the existing callers'
// threshold; return 1 for an unprotected natural card.
function TForm1.PCSequencePotential(CardIndex:integer):integer;
var BaseCardCode, Suit, Rank, StartRank, r, n, Distinct, Core, BestScore,
    WindowScore, BestDistinct, BestCore:integer;
    Present:array[4..14] of Boolean;
begin
  Result:=0;
  if (CardIndex<1) or (CardIndex>MAX) then Exit;
  if (Cards[CardIndex].owner<>OWNER_PC) or (Cards[CardIndex].CardCode<=40) or
     (Cards[CardIndex].CardCode>=400) then Exit;
  BaseCardCode:=Cards[CardIndex].CardCode;
  Suit:=BaseCardCode mod 10;
  Rank:=BaseCardCode div 10;
  Result:=1;
  for r:=4 to 14 do Present[r]:=False;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PC) and (Cards[n].CardCode>40) and
       (Cards[n].CardCode<400) and ((Cards[n].CardCode mod 10)=Suit) and
       ((Cards[n].CardCode div 10)>=4) and ((Cards[n].CardCode div 10)<=14) then
      Present[Cards[n].CardCode div 10]:=True;
  BestScore:=0; BestDistinct:=0; BestCore:=0;
  // A Samba may run 4..10 through 8..14. Only windows containing
  // this card are relevant; duplicates never increase distinct coverage.
  for StartRank:=4 to 8 do
    if (Rank>=StartRank) and (Rank<=StartRank+6) then
    begin
      Distinct:=0;
      for r:=StartRank to StartRank+6 do
        if Present[r] then Inc(Distinct);
      Core:=0;
      for r:=8 to 10 do if Present[r] then Inc(Core);
      WindowScore:=Distinct*2+Core*2;
      if WindowScore>BestScore then
      begin
        BestScore:=WindowScore;
        BestDistinct:=Distinct;
        BestCore:=Core;
      end;
    end;
  // Protect four distinct ranks with at least two essential 8/9/10
  // cards, or five distinct ranks with at least one essential card.
  // Do not freeze weaker collections in the PC hand.
  if ((BestDistinct>=4) and (BestCore>=2)) or
     ((BestDistinct>=5) and (BestCore>=1)) then
    Result:=2+BestDistinct+BestCore;
end;

// Evaluate each seven-rank window using the hand and at most one unfinished
// PC sequence. A hypothetical rank meld removes hand copies, not table cards.
// Physical natural ranks are counted without treating substituted wilds as naturals.
procedure TForm1.EvaluatePCSambaAfterRank(RemoveRank:integer; out BestSuit,BestStart,BestCount,BestScore:integer; OnlySuit:integer);
var suit,st,r,n,slot,CardCode,lo,hi,tableCount,uniqueCount,coreCount,longest,runLen,
    score,committed,totalCopies,scarcity:integer;
    present,tablePresent:array[4..14] of boolean;
    totals,committedCounts,handCounts:array[1..4,4..14] of integer;
    available:boolean;
begin
  BestSuit:=0; BestStart:=0; BestCount:=0; BestScore:=0;
  // Count each natural once; evaluate windows using only own cards and public melds.
  FillChar(totals,SizeOf(totals),0);
  FillChar(committedCounts,SizeOf(committedCounts),0);
  FillChar(handCounts,SizeOf(handCounts),0);
  for n:=1 to MAX do
  begin
    CardCode:=Cards[n].OriginalCardCode; r:=CardCode div 10; suit:=CardCode mod 10;
    if (r<4) or (r>14) or (suit<1) or (suit>4) or (Cards[n].owner=0) then Continue;
    Inc(totals[suit,r]);
    if ((Cards[n].owner>=500) and (Cards[n].owner<700)) or
       ((Cards[n].owner=OWNER_PC) and (r=RemoveRank)) then Inc(committedCounts[suit,r]);
    if ((Cards[n].owner=OWNER_PC) and (r<>RemoveRank)) or (Cards[n].owner=8) then
      Inc(handCounts[suit,r]);
  end;
  for suit:=1 to 4 do
    if (OnlySuit=0) or (OnlySuit=suit) then
    for slot:=600 to next6slot-1 do
    begin
      // Slot 600 is the hand-only candidate (actual PC slots start at 601).
      lo:=15; hi:=0; tableCount:=0;
      for r:=4 to 14 do tablePresent[r]:=False;
      if slot<>600 then
      begin
        if sicanasta[slot]<>0 then Continue;
        for n:=1 to MAX do
          if (Cards[n].owner=slot) and (Cards[n].SequenceFlag=1) and
             (Cards[n].joker=0) and (Cards[n].CardCode mod 10=suit) and
             (Cards[n].CardCode div 10>=4) and (Cards[n].CardCode div 10<=14) then
          begin
            r:=Cards[n].CardCode div 10;
            tablePresent[r]:=True; Inc(tableCount);
            if r<lo then lo:=r;
            if r>hi then hi:=r;
          end;
        if (tableCount=0) or (tableCount>=7) or (tableCount<>getcount(slot)) then Continue;
      end;
      for st:=4 to 8 do
      begin
        if (slot<>600) and ((lo<st) or (hi>st+6)) then Continue;
        scarcity:=0; uniqueCount:=0; coreCount:=0; longest:=0; runLen:=0; available:=True;
        for r:=st to st+6 do
        begin
          present[r]:=tablePresent[r] or (handCounts[suit,r]>0);
          committed:=committedCounts[suit,r]; totalCopies:=totals[suit,r];
          if not present[r] then
          begin
            if committed>=totalCopies then available:=False;
            Inc(scarcity,committed);
          end;
          if present[r] then
          begin
            Inc(uniqueCount); Inc(runLen);
            if (r>=8) and (r<=10) then Inc(coreCount);
            if runLen>longest then longest:=runLen;
          end else runLen:=0;
        end;
        if (not available) or (uniqueCount=0) then Continue;
        score:=uniqueCount;
        case longest of
          3:Inc(score,3); 4:Inc(score,5); 5:Inc(score,8);
          6:Inc(score,12); 7:Inc(score,16);
        end;
        case coreCount of
          1:Inc(score,3); 2:Inc(score,5); 3:Inc(score,10);
        end;
        if uniqueCount<7 then score:=score-scarcity;
        if score<0 then score:=0;
        if (score>BestScore) or ((score=BestScore) and (uniqueCount>BestCount)) then
        begin
          BestScore:=score; BestSuit:=suit; BestStart:=st; BestCount:=uniqueCount;
        end;
      end;
    end;
end;

procedure TForm1.EvaluatePCSamba(out BestSuit,BestStart,BestCount,BestScore:integer);
begin
  EvaluatePCSambaAfterRank(0,BestSuit,BestStart,BestCount,BestScore);
end;

// A near-complete sequence takes priority over ordinary canasta formation.
function TForm1.PCNearSambaRank(RankCardCode:integer):boolean;
var s,st,c,v,r:integer;
begin
  Result:=False;
  if not RequireSambaToGoOut or
     (RankCardCode<=40) or (RankCardCode>=400) then Exit;
  EvaluatePCSamba(s,st,c,v);
  r:=RankCardCode div 10;
  Result:=(not PCFinalScoring) and (c>=6) and (s<>0) and (r>=st) and (r<=st+6) and
    (CountExactCards(r*10+s,OWNER_PC)>0);
end;

// Bank available points when the opponent can go out, or the stock is nearly exhausted.
function TForm1.PCScoringUrgent:boolean;
begin
  Result:=PCFinalScoring or HasGoingOutCanastas(OWNER_PLAYER);
end;

// Final scoring is urgent only when the remaining stock cannot be extended
// substantially, or the opponent is already able to go out with a small hand.
function TForm1.PCFinalScoring:boolean;
begin
  Result:=((getcount(OWNER_STOCK)<=20) and
    (((StockRefillLimit>=0) and (StockRefillsUsed>=StockRefillLimit)) or
     (getcount(OWNER_STOCK)+getcount(OWNER_DISCARD)<=21))) or
    ((getcount(OWNER_PLAYER)<=3) and HasGoingOutCanastas(OWNER_PLAYER));
end;

function TForm1.PCMeldReserve:integer;
begin
  Result:=0;
  if RequireSambaToGoOut and not HasCompletedSamba(OWNER_PC) then
    if PCScoringUrgent then Result:=2
    else if getcount(OWNER_STOCK)>60 then Result:=8
    else Result:=6;
end;

function TForm1.PCWouldHarmSambaRank(RankCardCode:integer):boolean;
var n:integer;
begin
  Result:=False;
  if (RankCardCode<41) or (RankCardCode>144) then Exit;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PC) and (Cards[n].CardCode div 10=RankCardCode div 10) and
       PCReserveRankCard(n) then Exit(True);
end;

function TForm1.PCIsSambaTargetCard(CardIndex:integer):boolean;
var Suit,StartRank,Count,Score,Rank:integer;
begin
  Result:=False;
  if not RequireSambaToGoOut then Exit;
  if (CardIndex<1) or (CardIndex>MAX) or
     (Cards[CardIndex].owner<>OWNER_PC) or
     (Cards[CardIndex].CardCode<=40) or (Cards[CardIndex].CardCode>=400) then Exit;
  EvaluatePCSamba(Suit,StartRank,Count,Score);
  if (Suit=0) or (Score<10) then Exit;
  Rank:=Cards[CardIndex].CardCode div 10;
  Result:=(Cards[CardIndex].CardCode mod 10=Suit) and
          (Rank>=StartRank) and (Rank<=StartRank+6);
end;

// Stage 5: avoid opening a second unfinished natural-rank meld.
// Cards matching the first meld are handled by the add-to-meld pass.
function TForm1.PCAlreadyHasRankMeld(RankCardCode:integer):boolean;
var slot,n:integer;
begin
  Result:=False;
  if (RankCardCode<=40) or (RankCardCode>=400) then Exit;
  for slot:=600 to next6slot-1 do
    if sicanasta[slot]=0 then
      for n:=1 to MAX do
        if (Cards[n].owner=slot) and (Cards[n].SequenceFlag=0) and
           (Cards[n].joker=0) and (Cards[n].CardCode div 10=RankCardCode div 10) then
        begin
          Result:=True;
          Exit;
        end;
end;

// Stage 4: recognize a card that can extend a PC sequence already on the
// table. The reservation callers retain one matching copy.
// Consider any viable seven-rank extension, including cards beyond a gap.
function TForm1.PCExistingSequenceNeed(CardIndex:integer):boolean;
var slot,n,RankCardCode,LowCardCode,HighCardCode,slotCount,rank,suit,
    lowRank,highRank,windowStart,windowEnd,r,k,totalCopies,committed:integer;
    isSequence,viable:boolean;
begin
  Result:=False;
  if (CardIndex<1) or (CardIndex>MAX) or
     (Cards[CardIndex].owner<>OWNER_PC) or
     (Cards[CardIndex].CardCode<=40) or (Cards[CardIndex].CardCode>=400) then Exit;
  RankCardCode:=Cards[CardIndex].CardCode;
  rank:=RankCardCode div 10;
  suit:=RankCardCode mod 10;
  for slot:=600 to next6slot-1 do
  begin
    LowCardCode:=999; HighCardCode:=0; slotCount:=0; isSequence:=False;
    for n:=1 to MAX do
      if (Cards[n].owner=slot) and (Cards[n].SequenceFlag=1) then
      begin
        Inc(slotCount);
        isSequence:=True;
        if Cards[n].CardCode<LowCardCode then LowCardCode:=Cards[n].CardCode;
        if Cards[n].CardCode>HighCardCode then HighCardCode:=Cards[n].CardCode;
      end;
    if isSequence and (slotCount>=4) and (slotCount<7) and
       (sicanasta[slot]=0) and (LowCardCode mod 10=suit) and
       (HighCardCode mod 10=suit) then
    begin
      lowRank:=LowCardCode div 10;
      highRank:=HighCardCode div 10;
      // A seven-card Samba window must contain all existing sequence ranks.
      // Protect last-copy cards in any such window, including a King held
      // beyond a missing Queen in a 7-J Diamond table sequence.
      for windowStart:=4 to 8 do
      begin
        windowEnd:=windowStart+6;
        if (lowRank>=windowStart) and (highRank<=windowEnd) and
           (rank>=windowStart) and (rank<=windowEnd) and
           ((rank<lowRank) or (rank>highRank)) then
        begin
          // Do not reserve cards for a window permanently blocked by public melds.
          viable:=True;
          for r:=windowStart to windowEnd do
            if (r<lowRank) or (r>highRank) then
            begin
              totalCopies:=0; committed:=0;
              for k:=1 to MAX do
                if (Cards[k].OriginalCardCode=r*10+suit) and (Cards[k].owner<>0) then
                begin
                  Inc(totalCopies);
                  if (Cards[k].owner>=500) and (Cards[k].owner<700) then Inc(committed);
                end;
              if committed>=totalCopies then begin viable:=False; Break; end;
            end;
          if viable then begin Result:=True; Exit; end;
        end;
      end;
    end;
  end;
end;

// Reserve the essential 8/9/10 in every viable suit, even before a
// developed target exists. Independently retain promising non-core ranks.
// All decisions use only our hand and publicly committed cards.
function TForm1.PCSambaReservationNeeded(CardIndex:integer):boolean;
var suit,st,c,v,r,CardCode:integer;
begin
  Result:=False;
  if (CardIndex<1) or (CardIndex>MAX) then Exit;
  if Cards[CardIndex].owner<>OWNER_PC then Exit;
  CardCode:=Cards[CardIndex].OriginalCardCode;
  r:=CardCode div 10; suit:=CardCode mod 10;
  if (r<4) or (r>14) or (suit<1) or (suit>4) then Exit;
  // Optional runs compete on points. Keep only mature, viable windows
  // after opening and release them for small hands or urgent scoring.
  if not RequireSambaToGoOut then
  begin
    if (PCOpeningMinimum>15) or (getcount(OWNER_PC)+getcount(8)<=10) or PCScoringUrgent then Exit;
    EvaluatePCSambaAfterRank(0,suit,st,c,v,CardCode mod 10);
    Result:=(suit<>0) and (c>=6) and (r>=st) and (r<=st+6);
    Exit;
  end;
  if PCExistingSequenceNeed(CardIndex) then Exit(True);
  EvaluatePCSambaAfterRank(0,suit,st,c,v,CardCode mod 10);
  if (suit=0) or (c=0) then Exit;
  // Once the mandatory Samba is banked, retain only mature prospects.
  // Six-rank prospects survive defensive scoring until the final phase;
  // weak extra sequences no longer prevent ordinary canasta development.
  if HasCompletedSamba(OWNER_PC) then
  begin
    if (r<st) or (r>st+6) then Exit;
    if c=7 then Exit(True);
    if PCFinalScoring then Exit;
    Result:=(v>=10) and ((c>=6) or ((c>=5) and not PCScoringUrgent));
    Exit;
  end;
  if (r>=8) and (r<=10) then Exit(True);
  if (r<st) or (r>st+6) then Exit;
  Result:=(c>=5) or ((c>=3) and (v>=5) and not PCScoringUrgent);
end;

// Single-card actions can use any surplus copy. For a whole rank meld,
// nominate exactly one physical copy in advance, so the planner and the
// transfer routine agree on how many naturals can actually be melded.
function TForm1.PCProtectSambaCard(CardIndex:integer):boolean;
begin
  Result:=False;
  if (CardIndex<1) or (CardIndex>MAX) then Exit;
  if Cards[CardIndex].owner<>OWNER_PC then Exit;
  if CountExactCards(Cards[CardIndex].CardCode,OWNER_PC)>1 then Exit;
  Result:=PCSambaReservationNeeded(CardIndex);
end;

function TForm1.PCReserveRankCard(CardIndex:integer):boolean;
var n:integer;
begin
  Result:=False;
  if (CardIndex<1) or (CardIndex>MAX) then Exit;
  if Cards[CardIndex].owner<>OWNER_PC then Exit;
  for n:=CardIndex+1 to MAX do
    if (Cards[n].owner=OWNER_PC) and (Cards[n].CardCode=Cards[CardIndex].CardCode) then Exit;
  Result:=PCSambaReservationNeeded(CardIndex);
end;

function TForm1.PCAvailableRankCount(RankCardCode:integer):integer;
var n:integer;
begin
  Result:=0;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PC) and (CompareCardCodes(Cards[n].CardCode,RankCardCode)<9) and
       (not PCReserveRankCard(n)) then Inc(Result);
end;

// Stage 5: one-time physical Joker inventory at hand end, including excluded cards.
procedure TForm1.LogJokerEndInventory;
var report,line:string; n,pid,found,activeCount,excluded:integer;
begin
  try









      WriteStr(report,'=== ',FormatDateTime('yyyy-mm-dd hh:nn:ss',Now),
        ' | activeJokers=',ActiveJokerCount,' | stockExhausted=',
        BoolToStr(StockExhausted,True),' ===');
      activeCount:=0; excluded:=0;
      for pid:=156 to 164 do
      begin
        found:=0;
        for n:=1 to MAX do
          if Cards[n].physicalId=pid then
          begin
            Inc(found);
            WriteStr(line,'physicalId=',pid,' index=',n,' typ=',Cards[n].CardCode,
              ' originalTyp=',Cards[n].OriginalCardCode,' owner=',Cards[n].owner,
              ' excluded=',BoolToStr(Cards[n].owner=0,True));
            report:=report+LineEnding+line;
            if Cards[n].owner=0 then Inc(excluded) else Inc(activeCount);
          end;
        if found<>1 then begin
          WriteStr(line,'WARNING: physicalId=',pid,' matches=',found);
          report:=report+LineEnding+line;
        end;
      end;
      WriteStr(line,'TOTAL activeCount=',activeCount,' excluded=',excluded);
    SambaWriteDiagnostic('Samba_Joker_End_Inventory.log','LogJokerEndInventory',report+LineEnding+line);
  except
    // Logging must never interrupt gameplay or scoring.
  end;
end;

// Winner flags and crown animation are transient, never saved gameplay state.
procedure TForm1.ResetGameWinner;
const CrownOffsets:array[4..7] of integer=(310,245,155,100);
var n,j:integer;
begin
  PlayerWinsGame:=False;
  PCWinsGame:=False;
  for n:=4 to 7 do
  begin
    sprite[n].r:=False;
    sprite[n].z:=1;
    sprite[n].speed:=20;
    sprite[n].Rect.x:=display^.w-CrownOffsets[n];
    sprite[n].Rect.y:=1;
    for j:=1 to 4 do
    begin
      sprite[n].x[j]:=sprite[n].Rect.x;
      sprite[n].y[j]:=sprite[n].Rect.y;
    end;
  end;
end;

procedure TForm1.PlayerGoesOut();
var n,maxp,ScoredPoints:integer;

  procedure TraceGoOut(const stage:string);
  var detail:string;
  begin








    WriteStr(detail,FormatDateTime('yyyy-mm-dd hh:nn:ss',Now),
      ' | ',stage,' | hand=',getcount(OWNER_PLAYER),
      ' | pending=',getcount(7),
      ' | eligible=',BoolToStr(HasGoingOutCanastas(OWNER_PLAYER),True),
      ' | playerOut=',BoolToStr(PlayerGoingOut,True),
      ' | started=',BoolToStr(GameInProgress,True),
      ' | stockEmpty=',BoolToStr(StockExhausted,True));
    SambaWriteDiagnostic('Samba_GoOut_Trace.log','TraceGoOut',detail);


  end;
begin
  // A final card can trigger this routine from both the meld and mouse-release
  // paths. Score and acknowledge each completed hand only once.
  if (not GameInProgress) and PlayerGoingOut then Exit;
  TraceGoOut('ENTER spieler_macht_aus');
  // Never award a voluntary going-out result without the required canastas.
  if (not StockExhausted) and (not HasGoingOutCanastas(OWNER_PLAYER)) then
  begin
    PlayerGoingOut:=FALSE;
    TraceGoOut('REJECT eligibility');
    Exit;
  end;
  PickupArrowX:=-1;
  TraceGoOut('ACCEPT eligibility');
  stockEndAwaitingConfirm:=FALSE;
  LogJokerEndInventory;
  if (b10000) then maxp:=10000 else maxp:=15000;

  // Arrange completed melds before the review overlay so the player sees
  // the finished canasta representative immediately after the final card.
  ArrangeAndScorePlayerMelds();
  if not StockExhausted then ReviewEndHandPenalty(OWNER_PC);
  GameInProgress:=false;
  TraceGoOut('STATE game stopped');
  if StockExhausted then sInfo:='Hand ended - Stock exhausted'
  else RecordMessageHistory('Player goes out'); // Review OK already acknowledged the result.
  playsound('ausmachen.wav');
  if (StockExhausted=FALSE) then
  begin
    if (UseGerman) then sInfo:='Spieler hat ausgemacht'
                           else sInfo:=CurrentOptions.PlayerName+' ends game';
  end;

  if StockExhausted then
  begin
    // Preserve both original hands for read-only inspection after scoring.
    for n:=1 to MAX do
    begin
      endHandReviewCardOwner[n]:=Cards[n].owner;
      endHandReviewCardValue[n]:=Cards[n].value;
    end;
    endHandReviewOwner:=OWNER_PC;
    endHandReviewPoints:=0;
    for n:=1 to MAX do
      if Cards[n].owner=OWNER_PC then Inc(endHandReviewPoints,Cards[n].value);
    endHandViewActive:=false;
    stockViewActive:=false;
  end;

  if not StockExhausted then for n:=1 to MAX do
  begin
    if Cards[n].owner=3 then
    begin                                   // Meld remaining black threes
      if (Cards[n].CardCode=33) or (Cards[n].CardCode=34) then Cards[n].owner:=next5slot
      else
      begin
        Cards[n].owner:=2;             // Or discard the last card
        PositionDiscard(n);

      end;
    end;
  end;
  PlayerGamePoints:=PlayerGamePoints+ArrangeAndScorePlayerMelds();
  PCGamePoints:=PCGamePoints+ArrangeAndScorePCMelds(0);
  if not StockExhausted then LogEndHandPenaltyDifference;
  TraceGoOut('SCORES calculated');
  if StockExhausted then RecordFinalHand('Stock',maxp)
  else RecordFinalHand('Player',maxp);

  // Classify only this hand's cumulative result, not an earlier game.
  ResetGameWinner;
  if (PlayerGamePoints<maxp) and (PCGamePoints<maxp) then
  begin
    btnContinue.enabled:=true;
    CheckpointRecovery;
    unitSaveLoad.save('');
  end
  else
  begin
    btnContinue.enabled:=false;
    // ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    if PlayerGamePoints>PCGamePoints then
    begin
      PlayerWinsGame:=TRUE;
      for n:=4 to 7 do
      begin
         sprite[n].x[1]:=display^.w-260;
         sprite[n].y[1]:=76;
         sprite[n].x[2]:=display^.w-85;
         sprite[n].y[2]:=76;
         sprite[n].x[3]:=display^.w-85;
         sprite[n].y[3]:=260;
         sprite[n].x[4]:=display^.w-260;
         sprite[n].y[4]:=260;
         sprite[n].speed:=(n-3)*5+10;
         sprite[n].r:=TRUE;
         sprite[n].z:=n-3;
      end;
    end;
    if PCGamePoints>PlayerGamePoints then
    begin
      PCWinsGame:=TRUE;
      for n:=4 to 7 do
      begin
        sprite[n].x[1]:=display^.w-260;
        sprite[n].y[1]:=76;
        sprite[n].x[2]:=display^.w-85;
        sprite[n].y[2]:=76;
        sprite[n].x[3]:=display^.w-85;
        sprite[n].y[3]:=260;
        sprite[n].x[4]:=display^.w-260;
        sprite[n].y[4]:=260;
        sprite[n].speed:=(n-3)*5+10;
        sprite[n].r:=TRUE;
        sprite[n].z:=n-3;
      end;
    end;
    // The game winner can differ from the player who went out.
    if PlayerWinsGame then playsound('playerwin.wav')
    else playsound('fanfare.wav');
    // ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    CheckpointRecovery;
    unitSaveLoad.clearScores;
  end;
  SambaRefreshScoreLabels;
  TraceGoOut('COMPLETE spieler_macht_aus');

end;


// PC goes out.
// Handle the computer player going out and update round state.
// IMPORTANT: The computer going-out path should be checked against the
// agreed two-completed-canasta rule in the gameplay-fix phase.
procedure TForm1.PCGoesOut;
var n,maxp,ScoredPoints: integer;

begin
  if not HasGoingOutCanastas(OWNER_PC) then
  begin
    PCGoingOut:=FALSE;
    Exit;
  end;
  PickupArrowX:=-1;
  // Test 22: render the completed PC discard/meld state before the
  // synchronous penalty-review notice takes over the display.
  ArrangeHands(1);
  drawSDLcards(0,0);
  ReviewEndHandPenalty(OWNER_PLAYER);
  for n:=1 to max do
  begin
    if Cards[n].owner=OWNER_PLAYER then Cards[n].x:=10;
  end;

  if (b10000) then maxp:=10000 else maxp:=15000;
  GameInProgress:=false;
  ShowMessageByNumber(4);
  playsound('ausmachen.wav');
  if (UseGerman) then sInfo:='PC hat ausgemacht'
                else sInfo:='PC ends game';
  for n:=1 to MAX do
  begin
    if Cards[n].owner=OWNER_PC then
    begin
      Cards[n].owner:=OWNER_DISCARD;
      Cards[n].x:=120;
      Cards[n].y:=30;
    end;
  end;
  ScoredPoints:=ArrangeAndScorePlayerMelds();
  LogEndHandPenaltyDifference;

  PlayerGamePoints:=PlayerGamePoints+ScoredPoints;

  if (UseGerman) then addtext('Spielpunkte: '+inttostr(ScoredPoints)+' Gesamtpunkte: '+inttostr(PlayerGamePoints))
                           else addtext('points (this game): '+inttostr(ScoredPoints)+' points now: '+inttostr(PlayerGamePoints));
  addtext('');
  ScoredPoints:=ArrangeAndScorePCMelds(0);

  PCGamePoints:=PCGamePoints+ScoredPoints;
  RecordFinalHand('PC',maxp);

  if (UseGerman) then addtext('Spielpunkte: '+inttostr(ScoredPoints)+' Gesamtpunkte: '+inttostr(PCGamePoints))
                           else addtext('points (this game): '+inttostr(ScoredPoints)+' points now: '+inttostr(PCGamePoints));
  addtext('');



  // Classify only this hand's cumulative result, not an earlier game.
  ResetGameWinner;
  if (PlayerGamePoints<maxp) and (PCGamePoints<maxp) then
  begin
    btnContinue.enabled:=true;
    CheckpointRecovery;
    unitSaveLoad.save('');
  end
  else
  begin
    btnContinue.enabled:=false;
    // ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    if PlayerGamePoints>PCGamePoints then
    begin
      PlayerWinsGame:=TRUE;
      for n:=4 to 7 do
      begin
         sprite[n].x[1]:=display^.w-260;
         sprite[n].y[1]:=76;
         sprite[n].x[2]:=display^.w-85;
         sprite[n].y[2]:=76;
         sprite[n].x[3]:=display^.w-85;
         sprite[n].y[3]:=260;
         sprite[n].x[4]:=display^.w-260;
         sprite[n].y[4]:=260;
         sprite[n].speed:=(n-3)*5+10;
         sprite[n].r:=TRUE;
         sprite[n].z:=n-3;
      end;
    end;
    if PCGamePoints>PlayerGamePoints then
    begin
      PCWinsGame:=TRUE;
      for n:=4 to 7 do
      begin
         sprite[n].x[1]:=display^.w-260;
         sprite[n].y[1]:=76;
         sprite[n].x[2]:=display^.w-85;
         sprite[n].y[2]:=76;
         sprite[n].x[3]:=display^.w-85;
         sprite[n].y[3]:=260;
         sprite[n].x[4]:=display^.w-260;
         sprite[n].y[4]:=260;
        sprite[n].speed:=(n-3)*5+10;
        sprite[n].r:=TRUE;
        sprite[n].z:=n-3;
      end;
    end;
    // The game winner can differ from the player who went out.
    if PlayerWinsGame then playsound('playerwin.wav')
    else playsound('fanfare.wav');
    // ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    CheckpointRecovery;
    unitSaveLoad.clearScores;
  end;
  SambaRefreshScoreLabels;
end;

// Record audio failures without interrupting gameplay.
procedure TForm1.TraceSoundFailure(const Detail:string; IsError:boolean);
begin
  if IsError or TraceAudioDetails then
    SambaWriteDiagnostic('Samba_Audio_Diagnostics.log','TraceSoundFailure',
      FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz',Now)+' '+Detail);
end;













// Own one chunk per mixer channel; release it only after stopping that channel.
procedure TForm1.playsound(ssound:string);
var soundchannel:integer; s:string;
begin
  if not SoundEnabled then
  begin
    TraceSoundFailure('Skipped (sound disabled): '+ssound,False);
    Exit;
  end;
  if not AudioReady then
  begin
    TraceSoundFailure('Skipped (mixer not ready): '+ssound);
    Exit;
  end;
  s:=carddir+'/sounds/'+ssound;
  soundchannel:=isoundchannel;
  if SoundChunks[soundchannel]<>nil then
  begin
    MIX_HALTCHANNEL(soundchannel);
    MIX_FREECHUNK(SoundChunks[soundchannel]);
    SoundChunks[soundchannel]:=nil;
  end;
  SoundChunks[soundchannel]:=MIX_LOADWAV(PChar(s));
  if SoundChunks[soundchannel]=nil then
  begin
    TraceSoundFailure('Load failed: '+ssound);
    Exit;
  end;
  MIX_VOLUMECHUNK(SoundChunks[soundchannel],volume);
  if MIX_PLAYCHANNEL(soundchannel,SoundChunks[soundchannel],0)<0 then
    TraceSoundFailure('Playback failed: '+ssound+' channel='+IntToStr(soundchannel))
  else TraceSoundFailure('Playback accepted: '+ssound+' channel='+IntToStr(soundchannel)+' volume='+IntToStr(volume),False);
  isoundchannel:=(soundchannel+1) mod 8;
end;

// Return the card name for this code.
// Translate a numeric card type into its displayed name.
function  TForm1.CardName(CardCodeArg:integer;RankOnly:boolean):string;
var s: string;
begin
  if (RankOnly) then
  begin
    if (CardCodeArg>400) and (CardCodeArg<500) then s:='2';
    if (CardCodeArg=500) then s:='JOKER';
    if (CardCodeArg>30) and (CardCodeArg<40) then s:='3';
    if (CardCodeArg>40) and (CardCodeArg<50) then s:='4';
    if (CardCodeArg>50) and (CardCodeArg<60) then s:='5';
    if (CardCodeArg>60) and (CardCodeArg<70) then s:='6';
    if (CardCodeArg>70) and (CardCodeArg<80) then s:='7';
    if (CardCodeArg>80) and (CardCodeArg<90) then s:='8';
    if (CardCodeArg>90) and (CardCodeArg<100) then s:='9';
    if (CardCodeArg>100) and (CardCodeArg<110) then s:='10';
    if (UseGerman) then
    begin
      if (CardCodeArg>110) and (CardCodeArg<120) then s:='Bube';
      if (CardCodeArg>120) and (CardCodeArg<130) then s:='Dame';
      if (CardCodeArg>130) and (CardCodeArg<140) then s:='Koenig';
      if (CardCodeArg>140) and (CardCodeArg<150) then s:='Ass';
    end
    else
    begin
      if (CardCodeArg>110) and (CardCodeArg<120) then s:='Jack';
      if (CardCodeArg>120) and (CardCodeArg<130) then s:='Queen';
      if (CardCodeArg>130) and (CardCodeArg<140) then s:='King';
      if (CardCodeArg>140) and (CardCodeArg<150) then s:='Ace';
    end;
  end
  else
  begin
    if (UseGerman) then
    begin
      if (CardCodeArg=496) then s:='2 Karo';if (CardCodeArg=497) then s:='2 Herz';if (CardCodeArg=498) then s:='2 Pik';if (CardCodeArg=499) then s:='2 Kreuz';
      if (CardCodeArg=500) then s:='JOKER';
      if (CardCodeArg=31) then s:='3 Karo';if (CardCodeArg=32) then s:='3 Herz';if (CardCodeArg=33) then s:='3 Pik';if (CardCodeArg=34) then s:='3 Kreuz';
      if (CardCodeArg=41) then s:='4 Karo';if (CardCodeArg=42) then s:='4 Herz';if (CardCodeArg=43) then s:='4 Pik';if (CardCodeArg=44) then s:='4 Kreuz';
      if (CardCodeArg=51) then s:='5 Karo';if (CardCodeArg=52) then s:='5 Herz';if (CardCodeArg=53) then s:='5 Pik';if (CardCodeArg=54) then s:='5 Kreuz';
      if (CardCodeArg=61) then s:='6 Karo';if (CardCodeArg=62) then s:='6 Herz';if (CardCodeArg=63) then s:='6 Pik';if (CardCodeArg=64) then s:='6 Kreuz';
      if (CardCodeArg=71) then s:='7 Karo';if (CardCodeArg=72) then s:='7 Herz';if (CardCodeArg=73) then s:='7 Pik';if (CardCodeArg=74) then s:='7 Kreuz';
      if (CardCodeArg=81) then s:='8 Karo';if (CardCodeArg=82) then s:='8 Herz';if (CardCodeArg=83) then s:='8 Pik';if (CardCodeArg=84) then s:='8 Kreuz';
      if (CardCodeArg=91) then s:='9 Karo';if (CardCodeArg=92) then s:='9 Herz';if (CardCodeArg=93) then s:='9 Pik';if (CardCodeArg=94) then s:='9 Kreuz';
      if (CardCodeArg=101) then s:='10 Karo';if (CardCodeArg=102) then s:='10 Herz';if (CardCodeArg=103) then s:='10 Pik';if (CardCodeArg=104) then s:='10 Kreuz';
      if (CardCodeArg=111) then s:='Bube Karo';if (CardCodeArg=112) then s:='Bube Herz';if (CardCodeArg=113) then s:='Bube Pik';if (CardCodeArg=114) then s:='Bube Kreuz';
      if (CardCodeArg=121) then s:='Dame Karo';if (CardCodeArg=122) then s:='Dame Herz';if (CardCodeArg=123) then s:='Dame Pik';if (CardCodeArg=124) then s:='Dame Kreuz';
      if (CardCodeArg=131) then s:='Koenig Karo';if (CardCodeArg=132) then s:='Koenig Herz';if (CardCodeArg=133) then s:='Koenig Pik';if (CardCodeArg=134) then s:='Koenig Kreuz';
      if (CardCodeArg=141) then s:='Ass Karo';if (CardCodeArg=142) then s:='Ass Herz';if (CardCodeArg=143) then s:='Ass Pik';if (CardCodeArg=144) then s:='Ass Kreuz';
    end
    else
    begin
      if (CardCodeArg=496) then s:='2 Diamonds';if (CardCodeArg=497) then s:='2 Hearts';if (CardCodeArg=498) then s:='2 Spades';if (CardCodeArg=499) then s:='2 Clubs';
      if (CardCodeArg=500) then s:='JOKER';
      if (CardCodeArg=31) then s:='3 Diamonds';if (CardCodeArg=32) then s:='3 Hearts';if (CardCodeArg=33) then s:='3 Spades';if (CardCodeArg=34) then s:='3 Clubs';
      if (CardCodeArg=41) then s:='4 Diamonds';if (CardCodeArg=42) then s:='4 Hearts';if (CardCodeArg=43) then s:='4 Spades';if (CardCodeArg=44) then s:='4 Clubs';
      if (CardCodeArg=51) then s:='5 Diamonds';if (CardCodeArg=52) then s:='5 Hearts';if (CardCodeArg=53) then s:='5 Spades';if (CardCodeArg=54) then s:='5 Clubs';
      if (CardCodeArg=61) then s:='6 Diamonds';if (CardCodeArg=62) then s:='6 Hearts';if (CardCodeArg=63) then s:='6 Spades';if (CardCodeArg=64) then s:='6 Clubs';
      if (CardCodeArg=71) then s:='7 Diamonds';if (CardCodeArg=72) then s:='7 Hearts';if (CardCodeArg=73) then s:='7 Spades';if (CardCodeArg=74) then s:='7 Clubs';
      if (CardCodeArg=81) then s:='8 Diamonds';if (CardCodeArg=82) then s:='8 Hearts';if (CardCodeArg=83) then s:='8 Spades';if (CardCodeArg=84) then s:='8 Clubs';
      if (CardCodeArg=91) then s:='9 Diamonds';if (CardCodeArg=92) then s:='9 Hearts';if (CardCodeArg=93) then s:='9 Spades';if (CardCodeArg=94) then s:='9 Clubs';
      if (CardCodeArg=101) then s:='10 Diamonds';if (CardCodeArg=102) then s:='10 Hearts';if (CardCodeArg=103) then s:='10 Spades';if (CardCodeArg=104) then s:='10 Clubs';
      if (CardCodeArg=111) then s:='Jack Diamonds';if (CardCodeArg=112) then s:='Jack Hearts';if (CardCodeArg=113) then s:='Jack Spades';if (CardCodeArg=114) then s:='Jack Clubs';
      if (CardCodeArg=121) then s:='Queen Diamonds';if (CardCodeArg=122) then s:='Queen Hearts';if (CardCodeArg=123) then s:='Queen Spades';if (CardCodeArg=124) then s:='Queen Clubs';
      if (CardCodeArg=131) then s:='King Diamonds';if (CardCodeArg=132) then s:='King Hearts';if (CardCodeArg=133) then s:='King Spades';if (CardCodeArg=134) then s:='King Clubs';
      if (CardCodeArg=141) then s:='Ace Diamonds';if (CardCodeArg=142) then s:='Ace Hearts';if (CardCodeArg=143) then s:='Ace Spades';if (CardCodeArg=144) then s:='Ace Clubs';
    end;
  end;
  Result:=s;
end;




// Check a PC sequence.
// Describe the actual completed seven-card sequence, independent of array order.
function SambaMeldDescription(meldOwner:integer):string;
var n,LowCardCode,HighCardCode:integer; suitName:string;
begin
  LowCardCode:=9999; HighCardCode:=0;
  for n:=1 to MAX do
    if Form1.Cards[n].owner=meldOwner then
    begin
      if Form1.Cards[n].CardCode<LowCardCode then LowCardCode:=Form1.Cards[n].CardCode;
      if Form1.Cards[n].CardCode>HighCardCode then HighCardCode:=Form1.Cards[n].CardCode;
    end;
  case LowCardCode mod 10 of
    1:suitName:='Diamonds';
    2:suitName:='Hearts';
    3:suitName:='Spades';
    4:suitName:='Clubs';
    else suitName:='';
  end;
  Result:=Form1.CardName(LowCardCode,true)+'-'+Form1.CardName(HighCardCode,true)+' '+suitName;
end;

// Search for a qualifying computer sequence.
function  TForm1.CheckPCSequence(i,count,minvalue:integer):integer;
var ireturn,n,m,x,MatchFound,ivalue,LowCardCode: integer;
begin
  ireturn:=0;
  x:=10;
  Cards[i].owner:=7;
  while x<100 do // Search downward for sequence cards
  begin
    MatchFound:=0;
    for n:=1 to MAX do
    begin
      if (Cards[n].owner=4) and (Cards[n].CardCode=Cards[i].CardCode-x) and (Cards[n].CardCode>40) then
        begin
          Cards[n].owner:=7;
          MatchFound:=1;
        end;
    end;
    if MatchFound=1 then x:=x+10 else x:=100;
  end;
  x:=10;
  while x<100 do // Search upward for sequence cards
  begin
    MatchFound:=0;
    for n:=1 to MAX do
    begin
      if (Cards[n].owner=4) and (Cards[n].CardCode=Cards[i].CardCode+x)  then
        begin
          Cards[n].owner:=7;
          MatchFound:=1;
        end;
    end;
    if MatchFound=1 then x:=x+10 else x:=100;
  end;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=7 then
    begin
      ireturn:=ireturn+1;
      Cards[n].SequenceFlag:=1;
      for m:=n+1 to MAX do
      begin
        if (Cards[m].owner=7) and (Cards[n].CardCode=Cards[m].CardCode) then
        begin
          // Duplicate was not counted yet; return it to the hand.
          Cards[m].owner:=4;
          Cards[m].SequenceFlag:=0;
        end;
      end;
    end;
  end;
  // Keep the lowest seven consecutive ranks; surplus cards remain in hand.
  if ireturn>7 then
  begin
    LowCardCode:=999;
    for n:=1 to MAX do
      if (Cards[n].owner=7) and (Cards[n].CardCode<LowCardCode) then LowCardCode:=Cards[n].CardCode;
    for n:=1 to MAX do
      if (Cards[n].owner=7) and (Cards[n].CardCode>LowCardCode+60) then
      begin
        Cards[n].owner:=OWNER_PC;
        Cards[n].SequenceFlag:=0;
        Dec(ireturn);
      end;
  end;
  ivalue:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=7 then
    begin
      ivalue:=ivalue+Cards[n].value; // Add card values
    end;
  end;
                 // Reset the selection if there are too few cards or too few opening points.
  if (ireturn<count) or (ivalue<minvalue) then
  begin
    for n:=1 to MAX do
    begin
      if Cards[n].owner=7 then
      begin
        Cards[n].owner:=4;
        Cards[n].SequenceFlag:=0;
      end;
    end;
    ireturn:=0;
  end;
  Result:=ireturn;
end;

// Check a player sequence.
// Search for a qualifying human sequence.
function  TForm1.CheckPlayerSequence(i:integer):integer;
var ireturn,a,b,n,x,CardCodeArg: integer;
    MatchFound: boolean;
begin
  ireturn:=0;
  Cards[i].owner:=7;
  x:=i;
  CardCodeArg:=Cards[x].CardCode-10;
  while CardCodeArg>40 do // Search downward
  begin
    MatchFound:=false;
    for n:=1 to MAX do
    begin
      a:=abs(Cards[x].rect.y-Cards[n].rect.y);
      b:=abs(Cards[x].rect.x-Cards[n].rect.x);
      if (a<120) and (b<78) and (Cards[n].owner=OWNER_PLAYER) and
         (pendingMeldGroup[n]=0) and (Cards[n].CardCode=CardCodeArg) and (MatchFound=false)  then
       begin
         Cards[n].owner:=7;
         x:=n;
         MatchFound:=true;
       end;
    end;
    if (MatchFound) then CardCodeArg:=CardCodeArg-10 else CardCodeArg:=0;
  end;

  x:=i;
  CardCodeArg:=Cards[x].CardCode+10;
  while CardCodeArg<150 do // Search upward
  begin
    MatchFound:=false;
    for n:=1 to MAX do
    begin
      a:=abs(Cards[x].rect.y-Cards[n].rect.y);
      b:=abs(Cards[x].rect.x-Cards[n].rect.x);
      if (a<120) and (b<78) and (Cards[n].owner=OWNER_PLAYER) and
         (pendingMeldGroup[n]=0) and (Cards[n].CardCode=CardCodeArg) and (MatchFound=false) then
         begin
           Cards[n].owner:=7;
           x:=n;
           MatchFound:=true;
         end;
    end;
    if (MatchFound) then CardCodeArg:=CardCodeArg+10 else CardCodeArg:=200;
  end;

  for n:=1 to MAX do
  begin
    if Cards[n].owner=7 then
    begin
      ireturn:=ireturn+1;
      Cards[n].SequenceFlag:=1;
    end;
  end;

  if (ireturn<3) or (ireturn>7) then   // Reset the selection if it is too short.
  begin
    for n:=1 to MAX do
    begin
      if Cards[n].owner=7 then
      begin
        Cards[n].owner:=OWNER_PLAYER;
        Cards[n].SequenceFlag:=0;
      end;
    end;
    if ireturn>7 then ireturn:=-1 else ireturn:=0;
  end;
  Result:=ireturn;
end;

// Return the highest (up=1) or lowest (up=0) code in a sequence.
// Find a sequence endpoint.
function  TForm1.SequenceEndpointCode(n,up:integer):integer;
var m,imin,imax:integer;
begin
  imax:=0;
  imin:=399;
  for m:=1 to MAX do
  begin
    if Cards[m].owner=Cards[n].owner then
    begin
      if imin>Cards[m].CardCode then imin:=Cards[m].CardCode;
      if imax<Cards[m].CardCode then imax:=Cards[m].CardCode;
    end;
  end;
  if up=0 then imax:=imin;
  Result:=imax;
end;

// Compare two cards: exact match=0, same rank=-4..+4, different=10, mixed wilds=9
// Compare card types for rank, suit, or wild-card compatibility.
function  TForm1.CompareCardCodes(OtherCardCode,SecondCardCode:integer):integer;
var ireturn: integer;
begin
  ireturn:=10;
  if OtherCardCode=SecondCardCode then ireturn:=0;
  if OtherCardCode=SecondCardCode+1 then ireturn:=1;
  if OtherCardCode=SecondCardCode+2 then ireturn:=2;
  if OtherCardCode=SecondCardCode+3 then ireturn:=3;
  if OtherCardCode=SecondCardCode+4 then ireturn:=4;
  if OtherCardCode=SecondCardCode-1 then ireturn:=-1;
  if OtherCardCode=SecondCardCode-2 then ireturn:=-2;
  if OtherCardCode=SecondCardCode-3 then ireturn:=-3;
  if OtherCardCode=SecondCardCode-4 then ireturn:=-4;
  if (OtherCardCode=500) and (SecondCardCode=496) then ireturn:=9;
  if (OtherCardCode=500) and (SecondCardCode=497) then ireturn:=9;
  if (OtherCardCode=500) and (SecondCardCode=498) then ireturn:=9;
  if (OtherCardCode=500) and (SecondCardCode=499) then ireturn:=9;
  if (SecondCardCode=500) and (OtherCardCode=496) then ireturn:=9;
  if (SecondCardCode=500) and (OtherCardCode=497) then ireturn:=9;
  if (SecondCardCode=500) and (OtherCardCode=498) then ireturn:=9;
  if (SecondCardCode=500) and (OtherCardCode=499) then ireturn:=9;
  Result:=ireturn;
end;

// Check whether two indexed cards are identical.
function TForm1.CardsMatchByRank(FirstCardIndex,SecondCardIndex:integer):boolean;// Compare the two cards.
var bresult:boolean;
begin
  bResult:=FALSE;
  if CompareCardCodes(Cards[FirstCardIndex].CardCode,Cards[SecondCardIndex].CardCode)<9 then bResult:=TRUE;
  Result:=bResult;
end;

// Check whether the computer has a card it can add to a meld.
function  TForm1.PCCanAddToMeld:boolean;
var bresult:boolean;
begin
  bResult:=FALSE;
  if ((getcount(OWNER_PC)>1) or ((getcount(OWNER_PC)=1) and (HasGoingOutCanastas(OWNER_PC)))) then bResult:=TRUE;
  Result:=bResult;
end;

// Check whether the human has a card that can be added.
function  TForm1.PlayerCanAddToMeld:boolean;
var bresult:boolean;
begin
  bResult:=FALSE;
  if (getcount(OWNER_PLAYER)>=1) then bResult:=TRUE; // Final-card eligibility is checked against the target meld.
  Result:=bResult;
end;

// Evaluate whether a card allows taking the discard pile.
function TForm1.CheckDiscardPickup(CardIdx,iowner:integer):integer;
var n,count:integer;
begin
  // addtext(inttostr(CardIdx),true);
  count:=0;
  for n:=1 to MAX do
  begin
    if (Cards[n].owner=iowner) and
       ((iowner<>OWNER_PLAYER) or (not lockedHandCard[n])) and
       (CompareCardCodes(Cards[n].CardCode,Cards[CardIdx].CardCode)<9) then
    begin
     count:=count+1;
    end;
  end;
  Result:=Count;
end;

// Count jokers and wild twos in the computer hand
// Count computer-held wild cards.
function  TForm1.CountPCWilds: integer;
var n,i: integer;
begin
  i:=0;
  for n:=1 to MAX do
  begin
    if (Cards[n].CardCode>400) and (Cards[n].owner=OWNER_PC) then i:=i+1;
  end;
  result:=i;
end;

// Count cards of the same rank held by this owner.
// Count cards of a rank for an owner.
function  TForm1.CountRankCards(CardCodeArg,iOwner:integer):integer;
var i,z: integer;
begin
  z:=0;
  for i:=1 to MAX do
  begin
    if (Cards[i].owner=iOwner) and (CompareCardCodes(Cards[i].CardCode,CardCodeArg)<9) then z:=z+1;
  end;
  Result:=z;
end;

// Count exact matches for rank and suit held by this owner.
// Count exact card types for an owner.
function  TForm1.CountExactCards(CardCodeArg,iOwner:integer):integer;
var i,z: integer;
begin
  z:=0;
  for i:=1 to MAX do
  begin
    if (Cards[i].owner=iOwner) and (Cards[i].CardCode=CardCodeArg) then z:=z+1;
  end;
  Result:=z;
end;



// v37.1 Stage 3: trace stock selection, card identity and draw-state transitions.
// Diagnostics only: never modify card state or the draw counter.
procedure TForm1.TraceStockDraw(const phase:string; idx:integer);
var detail:string; pid,CardCode,own:integer;
begin
  try
    if not TraceStockDetails then Exit;





    pid:=-1; CardCode:=-1; own:=-1;
    if (idx>=1) and (idx<=MAX) then
    begin
      pid:=Cards[idx].physicalId;
      CardCode:=Cards[idx].CardCode;
      own:=Cards[idx].owner;
    end;



      WriteStr(detail,FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz',Now),
        ' ',phase,' index=',idx,' physicalId=',pid,
        ' typ=',CardCode,' owner=',own,' zug=',TurnDrawCounter,
        ' activeJokers=',ActiveJokerCount,' next=',NextStockIndex);
    SambaWriteDiagnostic('Samba_Stock_Draw_Trace.log','TraceStockDraw',detail);
  except
    // Diagnostics must never interrupt gameplay.
  end;
end;

// Find the top card of the draw stock
// Find the top card of the draw stock.
function TForm1.TopStockIndex:integer;
var
  iTop,n: integer;
begin
    iTop:=MAX;
    while (iTop>0) and (Cards[iTop].owner<>OWNER_STOCK) do
    begin
      iTop:=iTop-1;
    end;
    n:=iTop-1;
    while (n>0) and (Cards[n].owner<>OWNER_STOCK) do
    begin
      n:=n-1;
    end;
  NextStockIndex:=n;
  Result:=iTop;
  // Trace only actual mouse/draw events, not repeated stock queries.
end;

// Return the actual top discard, including a turned wild card.
// A turned wild still freezes the pile; it must not expose an older card
// as the logical top or the final card drawn over the discard pile.
function TForm1.TopDiscardIndex:integer;
var
  iTop: integer;
begin
  iTop:=MAX;
  while (iTop>1) and (Cards[iTop].owner<>OWNER_DISCARD) do
    Dec(iTop);
  Result:=iTop;
end;

// Count cards and replenish the stock from the discard pile.
// Count stock/discard cards and recycle the pile if needed.
// When the draw stock runs low, this routine may recycle the discard pile.
// Count cards without changing either pile; recycling is draw-path only.
procedure TForm1.UpdatePileCounts;
var n:integer;
begin
  StockPileCount:=0;
  DiscardPileCount:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=OWNER_STOCK then Inc(StockPileCount);
    if Cards[n].owner=OWNER_DISCARD then Inc(DiscardPileCount);
  end;
end;

// Prepare an entire stock draw, counting red threes as replacement draws.
// Preserve the discard-pickup choice until the player actually selects stock.
function TForm1.PrepareStockDraw(needed:integer; forceExhaustion:boolean):boolean;
var n,ordinary,discardTop,available,first,idx:integer;
    recycled:boolean;
begin
  Result:=FALSE;
  if StockExhausted or PlayerGoingOut or PCGoingOut then Exit;
  UpdatePileCounts;
  ordinary:=0;
  for n:=MAX downto 1 do
    if Cards[n].owner=OWNER_STOCK then
      if (Cards[n].CardCode<>31) and (Cards[n].CardCode<>32) then Inc(ordinary);
  if (not forceExhaustion) and (ordinary>=needed) then begin Result:=TRUE; Exit; end;

  // Keep the current top discard; recycle only the other discard cards.
  discardTop:=TopDiscardIndex;
  available:=0;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_DISCARD) and (n<>discardTop) then Inc(available);
  if (available>0) and ((StockRefillLimit<0) or
     (StockRefillsUsed<StockRefillLimit)) then
  begin
    recycled:=FALSE;
    for n:=1 to MAX do
      if (Cards[n].owner=OWNER_DISCARD) and (n<>discardTop) then
      begin
        if Cards[n].IsRotated then RotateCard(n);
        Cards[n].owner:=OWNER_STOCK;
        Cards[n].x:=10;
        Cards[n].y:=10;
        Cards[n].Rect.x:=10;
        Cards[n].Rect.y:=10;
        recycled:=TRUE;
      end;
    UpdatePileCounts;
    if recycled then
    begin
      FillChar(PlayerDiscardedCards,SizeOf(PlayerDiscardedCards),0);
      Inc(StockRefillsUsed);
      stockReplenishedNotice:=TRUE;
      sInfo:='Stock replenished';
      RecordMessageHistory(sInfo+' '+IntToStr(StockRefillsUsed)+' ('+IntToStr(getcount(OWNER_STOCK))+' stock cards)');
      playsound('replenish.wav');
    end;
    ordinary:=0;
    for n:=MAX downto 1 do
      if (Cards[n].owner=OWNER_STOCK) and (Cards[n].CardCode<>31) and
         (Cards[n].CardCode<>32) then Inc(ordinary);
    if ordinary>=needed then begin Result:=TRUE; Exit; end;
  end;

  // No complete draw is possible, even after recycling the eligible discards.
  StockExhausted:=TRUE;
  sInfo:='Hand ended - Stock exhausted';
  if (StockRefillLimit>=0) and (StockRefillsUsed>=StockRefillLimit) then
    RecordMessageHistory(sInfo+' - replenishment limit reached')
  else RecordMessageHistory(sInfo);
  stockEndAwaitingConfirm:=TRUE;
  for n:=1 to MAX do
  begin
    endHandReviewCardOwner[n]:=Cards[n].owner;
    endHandReviewCardValue[n]:=Cards[n].value;
  end;
  endHandReviewOwner:=OWNER_PC;
  endHandViewActive:=FALSE;
  stockViewActive:=FALSE;
  GameInProgress:=FALSE;
  // Keep both hands intact until End Hand is clicked.
end;

// Arrange the computer and human hands
// Arrange hand cards on the table.
procedure TForm1.ArrangeHands(pconly: integer);
var n,m,l,pcCount,pcIndex,pcStep,pcLeft,pcRight:integer;
begin
  m:=0;
  l:=0;
  // 11/05 Test 2: reserve a dedicated right-hand score column.
  // Show enough of each card to read a two-character rank and suit.
  // When a hand exceeds the available slots, extra cards are represented
  // by a +N counter; the card records and ownership remain unchanged.
  pcCount:=0;
  for n:=1 to MAX do
    if Cards[n].owner=4 then Inc(pcCount);
  pcLeft:=240;
  pcRight:=display^.w-330;
  if pcRight<pcLeft+78 then pcRight:=pcLeft+78;
  pcStep:=30;
  pcIndex:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=4 then
    begin
      if pcLeft+pcIndex*pcStep+78<=pcRight then
        Cards[n].x:=pcLeft+pcIndex*pcStep
      else
        Cards[n].x:=display^.w+100; // Hidden visually, never removed
      Cards[n].y:=10;
      Inc(pcIndex);
    end;
    if (Cards[n].owner=3) and (pconly=0) then
    begin
      l:=l+30;

      Cards[n].y:=190;
      Cards[n].x:=10+l;

    end;
  end;
end;

// Swap two card positions or records.
procedure TForm1.swapcards(ix,iy: integer);// Swap two cards
var savedLock:boolean; savedGroup,savedPending,savedPaint:integer;
begin
  // Changed 11/02/2026 - Keep lock status attached to the physical card
  // whenever the original game swaps two card records.
  savedLock:=lockedHandCard[ix];
  lockedHandCard[ix]:=lockedHandCard[iy];
  lockedHandCard[iy]:=savedLock;
  savedGroup:=lockedGroupId[ix];
  lockedGroupId[ix]:=lockedGroupId[iy];
  lockedGroupId[iy]:=savedGroup;
  // 31.24: Paint priority is card identity, not an array slot.
  savedPaint:=handPaintOrder[ix];
  handPaintOrder[ix]:=handPaintOrder[iy];
  handPaintOrder[iy]:=savedPaint;
  if lastHandCardInFront=ix then lastHandCardInFront:=iy
  else if lastHandCardInFront=iy then lastHandCardInFront:=ix;
  // Test 21: Pending selection belongs to the card, not its array slot.
  savedPending:=pendingMeldGroup[ix];
  pendingMeldGroup[ix]:=pendingMeldGroup[iy];
  pendingMeldGroup[iy]:=savedPending;
  Cards[166]:=Cards[ix];
  Cards[ix]:=Cards[iy];
  Cards[iy]:=Cards[166];
end;

// Bring a card forward in display order.
function TForm1.MoveCardToTop(CardIdx:integer):integer;
var n,i:integer;
begin
  i:=CardIdx;
  swapcards(166,CardIdx);
  for n:=i to MAX do
  begin
    Cards[n]:=Cards[n+1];
    // Changed 11/02/2026 - Mirror the record shift for lock identity.
    lockedHandCard[n]:=lockedHandCard[n+1];
    lockedGroupId[n]:=lockedGroupId[n+1];
    pendingMeldGroup[n]:=pendingMeldGroup[n+1];
    handPaintOrder[n]:=handPaintOrder[n+1];
  end;
  // 31.24: remap the foreground card after the index rotation.
  if lastHandCardInFront=166 then lastHandCardInFront:=MAX
  else if (lastHandCardInFront>=i) and (lastHandCardInFront<=MAX) then
    Dec(lastHandCardInFront);
  // The selected card moved to the last slot.
  lockedHandCard[MAX]:=lockedHandCard[166];
  lockedGroupId[MAX]:=lockedGroupId[166];
  pendingMeldGroup[MAX]:=pendingMeldGroup[166];
  handPaintOrder[MAX]:=handPaintOrder[166];
  handPaintOrder[166]:=0;
  pendingMeldGroup[166]:=0;
  lockedGroupId[166]:=0;
  lockedHandCard[166]:=false;
  result:=MAX;
end;

// Test 20: choose a visible representative from cards ALREADY in the meld.
// Highest card-array index is drawn last. Never synthesize or recolor cards.
// Mixed natural-rank canasta -> black natural card; pure -> red natural.
// Wild canasta (twos + jokers) -> black two; pure twos -> red two.
// Pure joker canasta keeps its joker representative.
// Test 26: choose a visible card already in the completed meld.
// Mixed canastas use a black marker when available.
// Pure canastas use a red marker.
procedure TForm1.ArrangeMixedCanastaTop(iOwner:integer);
var n,iTop,iCandidate,iRedTwo,iRedNatural,iJokers:integer;
    phase5SavedX,phase5SavedY,phase5SavedRectX,phase5SavedRectY:integer;
    phase6CandidateX,phase6CandidateY,phase6CandidateRectX,phase6CandidateRectY:integer;
begin
  iTop:=0; iCandidate:=0; iRedTwo:=0; iRedNatural:=0; iJokers:=0;
  for n:=1 to MAX do
    if Cards[n].owner=iOwner then begin
      // Test 30.3: arrangement has just updated x/y, but the SDL Rect may
      // still describe the previous frame. Synchronize before selecting
      // the visible representative, including during normal play.
      Cards[n].Rect.x:=Cards[n].x;
      Cards[n].Rect.y:=Cards[n].y;
      // Test 30.2: the visible top is determined by screen draw order,
      // not by the highest physical card-array index. The renderer draws
      // meld cards from upper rows to lower, and left to right within rows.
      if (iTop=0) or (Cards[n].Rect.y>Cards[iTop].Rect.y) or
         ((Cards[n].Rect.y=Cards[iTop].Rect.y) and
          (Cards[n].Rect.x>Cards[iTop].Rect.x)) or
         ((Cards[n].Rect.y=Cards[iTop].Rect.y) and
          (Cards[n].Rect.x=Cards[iTop].Rect.x) and (n>iTop)) then iTop:=n;
      if (Cards[n].CardCode>=490) and (Cards[n].CardCode<500) then Inc(iJokers);
      if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) then begin
        if IsRedCard(Cards[n].CardCode) then iRedTwo:=n;
        if not IsRedCard(Cards[n].CardCode) then iCandidate:=n;
      end else if (Cards[n].joker=0) and (Cards[n].CardCode>32) and
                  (Cards[n].CardCode<400) then
      begin
        if not IsRedCard(Cards[n].CardCode) then iCandidate:=n
        else iRedNatural:=n;
      end;
    end;
  // A mixed wild canasta without a black two uses a red two as its
  // representative; the renderer adds a black slash without altering it.
  if (iCandidate=0) and (iRedNatural>0) then
    iCandidate:=iRedNatural; // Mixed rank canasta with only red naturals.
  if (iCandidate=0) and (iJokers>0) and (iRedTwo>0) then
    iCandidate:=iRedTwo;
  if (iTop>0) and (iCandidate>0) and (iTop<>iCandidate) then
  begin
    // Keep each visual slot fixed when swapping the physical cards.
    phase5SavedX:=Cards[iTop].x; phase5SavedY:=Cards[iTop].y;
    phase5SavedRectX:=Cards[iTop].rect.x; phase5SavedRectY:=Cards[iTop].rect.y;
    phase6CandidateX:=Cards[iCandidate].x; phase6CandidateY:=Cards[iCandidate].y;
    phase6CandidateRectX:=Cards[iCandidate].rect.x; phase6CandidateRectY:=Cards[iCandidate].rect.y;
    swapcards(iTop,iCandidate);
    Cards[iTop].x:=phase5SavedX; Cards[iTop].y:=phase5SavedY;
    Cards[iTop].rect.x:=phase5SavedRectX; Cards[iTop].rect.y:=phase5SavedRectY;
    Cards[iCandidate].x:=phase6CandidateX; Cards[iCandidate].y:=phase6CandidateY;
    Cards[iCandidate].rect.x:=phase6CandidateRectX; Cards[iCandidate].rect.y:=phase6CandidateRectY;
  end;
end;

procedure TForm1.ArrangePureCanastaTop(iOwner:integer);
var n,iTop,iCandidate:integer;
    phase5SavedX,phase5SavedY,phase5SavedRectX,phase5SavedRectY:integer;
    phase6CandidateX,phase6CandidateY,phase6CandidateRectX,phase6CandidateRectY:integer;
begin
  iTop:=0; iCandidate:=0;
  for n:=1 to MAX do
    if Cards[n].owner=iOwner then begin
      // Test 30.3: arrangement has just updated x/y, but the SDL Rect may
      // still describe the previous frame. Synchronize before selecting
      // the visible representative, including during normal play.
      Cards[n].Rect.x:=Cards[n].x;
      Cards[n].Rect.y:=Cards[n].y;
      // Test 30.2: the visible top is determined by screen draw order,
      // not by the highest physical card-array index. The renderer draws
      // meld cards from upper rows to lower, and left to right within rows.
      if (iTop=0) or (Cards[n].Rect.y>Cards[iTop].Rect.y) or
         ((Cards[n].Rect.y=Cards[iTop].Rect.y) and
          (Cards[n].Rect.x>Cards[iTop].Rect.x)) or
         ((Cards[n].Rect.y=Cards[iTop].Rect.y) and
          (Cards[n].Rect.x=Cards[iTop].Rect.x) and (n>iTop)) then iTop:=n;
      if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) then begin
        if IsRedCard(Cards[n].CardCode) then iCandidate:=n;
      end else if (Cards[n].joker=0) and (Cards[n].CardCode>32) and
                  (Cards[n].CardCode<400) and IsRedCard(Cards[n].CardCode) then
        iCandidate:=n;
    end;
  if (iTop>0) and (iCandidate>0) and (iTop<>iCandidate) then
  begin
    // Keep each visual slot fixed when swapping the physical cards.
    phase5SavedX:=Cards[iTop].x; phase5SavedY:=Cards[iTop].y;
    phase5SavedRectX:=Cards[iTop].rect.x; phase5SavedRectY:=Cards[iTop].rect.y;
    phase6CandidateX:=Cards[iCandidate].x; phase6CandidateY:=Cards[iCandidate].y;
    phase6CandidateRectX:=Cards[iCandidate].rect.x; phase6CandidateRectY:=Cards[iCandidate].rect.y;
    swapcards(iTop,iCandidate);
    Cards[iTop].x:=phase5SavedX; Cards[iTop].y:=phase5SavedY;
    Cards[iTop].rect.x:=phase5SavedRectX; Cards[iTop].rect.y:=phase5SavedRectY;
    Cards[iCandidate].x:=phase6CandidateX; Cards[iCandidate].y:=phase6CandidateY;
    Cards[iCandidate].rect.x:=phase6CandidateRectX; Cards[iCandidate].rect.y:=phase6CandidateRectY;
  end;
end;

// Compatibility entry point: the mixed-wild representative is handled above.
procedure TForm1.ArrangeMixedWildTop(iOwner:integer);
begin
  ArrangeMixedCanastaTop(iOwner);
end;


// Sort this owner's cards by value.
// Sort cards by type for an owner.
procedure TForm1.sort(iowner:integer);
var n,m: integer;
begin
  for n:=MAX downto 2  do
  begin
    for m:=1 to n-1 do
    begin
      if (Cards[n].owner=iowner) and (Cards[m].owner=iowner)then
      begin
         if Cards[m].CardCode>Cards[n].CardCode then swapcards(n,m);
      end;
    end;
  end;
end;

// Count cards belonging to the owner
// Count cards belonging to an owner.
function TForm1.getcount(iowner:integer):integer;
var n,count: integer;
begin
  count:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=iowner then count:=count+1;
  end;
  Result:=count;
end;

// Count twos for an owner.
function  TForm1.CountOwnerTwos(i:integer):integer;
begin
  Result:=CountMixedWildTwos(i);
end;
// Count printed jokers for an owner.
function  TForm1.CountOwnerJokers(i:integer):integer;
begin
  Result:=CountMixedWildJokers(i);
end;

// Count twos in a mixed wild canasta.
// Count twos in a mixed wild-card canasta.
function  TForm1.CountMixedWildTwos(i:integer):integer;
var n,ireturn:integer;
begin
  ireturn:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=i then
    begin
      if (Cards[n].CardCode<500) and (Cards[n].CardCode>400) then ireturn:=ireturn+1;
    end;
  end;
  Result:=ireturn;
end;

// Count printed jokers in a mixed wild canasta.
// Count jokers in a mixed wild-card canasta.
function  TForm1.CountMixedWildJokers(i:integer):integer;
var n,ireturn:integer;
begin
  ireturn:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=i then
    begin
      if Cards[n].CardCode=500 then ireturn:=ireturn+1;
    end;
  end;
  Result:=ireturn;
end;

// Classify the meld as ordinary (0), twos (1), jokers (2) or mixed wilds (3).
// Classify a wild-card meld by its component types.
function  TForm1.WildMeldKind(i:integer):integer;
var n,inorm,HasTwoFlag,ijoker,CardCodeArg:integer;
begin
  inorm:=0;HasTwoFlag:=0;ijoker:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=i then
    begin
      if Cards[n].CardCode<400 then inorm:=1;
      if (Cards[n].CardCode>400) and (Cards[n].CardCode<500) then HasTwoFlag:=1;
      if Cards[n].CardCode=500 then ijoker:=1;
    end;
  end;
  if HasTwoFlag=1 then CardCodeArg:=1;
  if ijoker=1 then CardCodeArg:=2;
  if (ijoker=1) and (HasTwoFlag=1) then CardCodeArg:=3;
  if inorm=1 then CardCodeArg:=0;
  Result:=CardCodeArg;
end;

// Both sides validate the resulting ordinary meld. Wild-only groups are separate.
function TForm1.RankWildsLegal(Naturals,Wilds:integer):boolean;
begin
  Result:=(Wilds>=0) and (Wilds<=2) and (Naturals>=2*Wilds);
end;

function TForm1.CanAddRankWild(slot:integer):boolean;
var w:integer;
begin
  w:=CountSlotWilds(slot);
  Result:=RankWildsLegal(getcount(slot)-w,w+1);
end;

// DPPU can transfer a pending group without going through CommitPlayerMeld.
// Preserve physical identity and points while assigning the represented rank.
procedure TForm1.NormalizeRankWilds(slot:integer);
var k,RankCode:integer;
begin
  RankCode:=0;
  for k:=1 to MAX do if Cards[k].owner=slot then
  begin
    if Cards[k].SequenceFlag<>0 then Exit;
    if (Cards[k].CardCode>=41) and (Cards[k].CardCode<=144) and
       (Cards[k].OriginalCardCode<=400) and (Cards[k].joker=0) then RankCode:=Cards[k].CardCode;
  end;
  if RankCode=0 then Exit;
  for k:=1 to MAX do if (Cards[k].owner=slot) and
    ((Cards[k].CardCode>400) or (Cards[k].OriginalCardCode>400)) then
  begin
    if Cards[k].CardCode>400 then Cards[k].CardCode:=RankCode;
    Cards[k].joker:=1;
  end;
end;

function TForm1.CountSlotWilds(islot:integer):integer;
var n,marked,physical:integer;
    ordinary:boolean;
begin
  marked:=0; physical:=0; ordinary:=False;
  for n:=1 to MAX do if Cards[n].owner=islot then
  begin
    if (Cards[n].joker=1) and (islot<>PCMixedWildSlot) and
       (islot<>PCTwosSlot) then Inc(marked);
    if (Cards[n].joker=1) or (Cards[n].OriginalCardCode>400) or (Cards[n].CardCode>400) then
      Inc(physical)
    else if (Cards[n].CardCode>=41) and (Cards[n].CardCode<=144) and
            (Cards[n].SequenceFlag=0) then ordinary:=True;
  end;
  if ordinary then Result:=physical else Result:=marked;
end;
                 // Return True for a red card.
// Test whether a card is red.
function TForm1.IsRedCard(CardCodeArg:integer):boolean;
var b:boolean;
begin
  b:=false;
  if (CardCodeArg=41) then b:=TRUE;
  if (CardCodeArg=42) then b:=TRUE;
  if (CardCodeArg=51) then b:=TRUE;
  if (CardCodeArg=52) then b:=TRUE;
  if (CardCodeArg=61) then b:=TRUE;
  if (CardCodeArg=62) then b:=TRUE;
  if (CardCodeArg=71) then b:=TRUE;
  if (CardCodeArg=72) then b:=TRUE;
  if (CardCodeArg=81) then b:=TRUE;
  if (CardCodeArg=82) then b:=TRUE;
  if (CardCodeArg=91) then b:=TRUE;
  if (CardCodeArg=92) then b:=TRUE;
  if (CardCodeArg=101) then b:=TRUE;
  if (CardCodeArg=102) then b:=TRUE;
  if (CardCodeArg=111) then b:=TRUE;
  if (CardCodeArg=112) then b:=TRUE;
  if (CardCodeArg=121) then b:=TRUE;
  if (CardCodeArg=122) then b:=TRUE;
  if (CardCodeArg=131) then b:=TRUE;
  if (CardCodeArg=132) then b:=TRUE;
  if (CardCodeArg=141) then b:=TRUE;
  if (CardCodeArg=142) then b:=TRUE;
  if (CardCodeArg=496) then b:=TRUE;
  if (CardCodeArg=497) then b:=TRUE;
  Result:=b;
end;

// Display a message from text.pas in the selected language.
procedure  TForm1.ShowMessageByNumber(i:integer);
begin
  if (UseGerman) then addtext(stext[i].g)
  else  addtext(stext[i].e);
end;

// Display floating text.
procedure TForm1.addtext(stext:string; showStock:boolean);
var n,x:integer;
begin
    RecordMessageHistory(stext,showStock);
    n:=1;
    while (n<21) and (ftext[n].x<>0) do n:=n+1;

    if n<21 then
    begin
      if Copy(stext,1,7)='Player ' then stext:=CurrentOptions.PlayerName+Copy(stext,7,MaxInt);
      fText[n].s:=stext;
      fText[n].x:=display^.w-500;
      fText[n].y:=120;
    end;
    for x:=1 to 20 do // Shift previous lines down to make room.
    begin
      if x<>n then inc(fText[x].y,25);
    end;
end;

     // Animate sprites.
procedure TForm1.AnimateSprites;
var n,z,s:integer;
   bstopped:boolean;
begin

  for n:=1 to 7 do
  begin
    z:=sprite[n].z;
    bstopped:=TRUE;
    s:=sprite[n].speed;
    if abs(sprite[n].Rect.x-sprite[n].x[z])<=s then s:=1;
    if sprite[n].Rect.x<sprite[n].x[z]-s then
    begin
      inc(sprite[n].Rect.x,s);bstopped:=FALSE;
    end;
    if sprite[n].Rect.x>sprite[n].x[z]+s then
    begin
      dec(sprite[n].Rect.x,s);bstopped:=FALSE;
    end;
    s:=sprite[n].speed;
    if abs(sprite[n].Rect.y-sprite[n].y[z])<=s then s:=1;
    if sprite[n].Rect.y<sprite[n].y[z]-s then
    begin
      inc(sprite[n].Rect.y,s);bstopped:=FALSE;
    end;
    if sprite[n].Rect.y>sprite[n].y[z]+s then
    begin
      dec(sprite[n].Rect.y,s);bstopped:=FALSE;
    end;
    if bstopped then
    begin
      if (sprite[n].z<4)or(sprite[n].r) then inc(sprite[n].z,1);
      if (sprite[n].r) and (sprite[n].z=5) then sprite[n].z:=1;
    end;
  end;
end;

// Move cards toward the target coordinates.
function TForm1.movecards:boolean;
var n,ix,iy,stepx,stepy:integer;
   bresult,IsMoving:boolean;
begin
  bresult:=true;
  IsMoving:=FALSE;
  for n:= 1 to max do
  begin
    if n<>DraggedCardIndex then
    begin
      ix:=abs(Cards[n].x-Cards[n].rect.x)+1;
      iy:=abs(Cards[n].y-Cards[n].rect.y)+1;
      stepx:=ix div 10;
      stepy:=iy div 10;

      if ix<250 then stepx:=24;
      if iy<250 then stepy:=24;
      if ix<25 then stepx:=1;
      if iy<25 then stepy:=1;

      if (ix>iy) then stepy:=stepy div round(ix/iy);
      if (iy>ix) then stepx:=stepx div round(iy/ix);

      if Cards[n].x>Cards[n].rect.x then
      begin
        inc(Cards[n].rect.x,stepx);
        IsMoving:=TRUE;
      end;
      if Cards[n].x<Cards[n].rect.x then
      begin
        dec(Cards[n].rect.x,stepx);
        IsMoving:=TRUE;
      end;
      if Cards[n].y>Cards[n].rect.y then
      begin
        inc(Cards[n].rect.y,stepy);
        IsMoving:=TRUE;
      end;
      if Cards[n].y<Cards[n].rect.y then
      begin
        dec(Cards[n].rect.y,stepy);
        IsMoving:=TRUE;
      end;
    end;
  end;
  drawSDLcards(0,0);
  Result:=bResult;
end;

// Count matching cards already melded.
function TForm1.CountMeldedRank(CardIdx,iOwner:integer):integer;
var n,o:integer;
    ireturn: integer;
begin
  if iOwner=3 then o:=500;
  if iOwner=4 then o:=600;
  ireturn:=0;
  for n:=1 to MAX do
  begin
    if (CompareCardCodes(Cards[CardIdx].CardCode,Cards[n].CardCode)<9) and (Cards[n].owner>o) and
       (Cards[n].owner<o+99) and (Cards[n].SequenceFlag=0) then
    begin
      iReturn:=getcount(Cards[n].owner);
    end;
  end;
  Result:=iReturn;
end;



// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — SDL INPUT AND DISPLAY
  File: sdlFunctions.pas

  Purpose: Initialize SDL audio/video and game artwork; process mouse
  clicks, dragging, and keyboard input; render cards, buttons, scores,
  and canasta indicators. This file is included into TForm1, rather
  than being a standalone Pascal unit.
*)


// Preserve the SDL play window's location independently of the Start form.
// SDL 1.2 creates a native Windows window with class SDL_app.
{$IFDEF WINDOWS}
function SambaPlayWindow: HWND;
begin
  Result:=Windows.FindWindow('SDL_app',nil);
end;

// SDL 1.2 supplies a fixed bitmap. Let Windows choose the user's arrow
// over the playing surface, retaining SDL handling outside the client area.
function SambaSubclass(w:HWND; callback:Pointer; id,data:PtrUInt):BOOL; stdcall;
  external 'comctl32.dll' name 'SetWindowSubclass';
function SambaNext(w:HWND; msg:UINT; wp:WPARAM; lp:LPARAM):LRESULT; stdcall;
  external 'comctl32.dll' name 'DefSubclassProc';
function SambaDetach(w:HWND; callback:Pointer; id:PtrUInt):BOOL; stdcall;
  external 'comctl32.dll' name 'RemoveWindowSubclass';

function SambaPointerProc(w:HWND; msg:UINT; wp:WPARAM; lp:LPARAM;
  id,data:PtrUInt):LRESULT; stdcall;
var arrow:HCURSOR;
begin
  if (msg=WM_SETCURSOR) and (wp=WPARAM(w)) and (LoWord(lp)=HTCLIENT) then begin
    arrow:=Windows.LoadCursor(0,IDC_ARROW);
    if arrow<>0 then begin
      Windows.SetCursor(arrow);
      Exit(1);
    end;
  end;
  if msg=WM_NCDESTROY then SambaDetach(w,@SambaPointerProc,id);
  Result:=SambaNext(w,msg,wp,lp);
end;

procedure SambaUseSystemPointer;
var w:HWND; pt:TPoint;
begin
  w:=SambaPlayWindow;
  if (w=0) or (Windows.GetWindowThreadProcessId(w,nil)<>Windows.GetCurrentThreadId) then Exit;
  if SambaSubclass(w,@SambaPointerProc,1,0) and Windows.GetCursorPos(pt) and
     (Windows.WindowFromPoint(pt)=w) then
    Windows.SendMessage(w,WM_SETCURSOR,WPARAM(w),HTCLIENT);
end;

// SDL 1.2 interprets SDL_VIDEO_WINDOW_POS as the client area's origin,
// whereas Samba.ini stores the native outer-window rectangle. Convert using
// Windows nonclient metrics so each restart restores the same outer position.
procedure SambaPreparePlayWindowPosition;
var ini:TIniFile; x,y:Integer; frameX,frameY:Integer;
begin
  ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
  try
    if not ini.ValueExists('PlayWindow','Left') or
       not ini.ValueExists('PlayWindow','Top') then Exit;
    x:=ini.ReadInteger('PlayWindow','Left',0);
    y:=ini.ReadInteger('PlayWindow','Top',0);
  finally
    ini.Free;
  end;
  frameX:=Windows.GetSystemMetrics(SM_CXFRAME);
  frameY:=Windows.GetSystemMetrics(SM_CYFRAME)+
          Windows.GetSystemMetrics(SM_CYCAPTION);
  Windows.SetEnvironmentVariable(PChar('SDL_VIDEO_CENTERED'),nil);
  Windows.SetEnvironmentVariable(PChar('SDL_VIDEO_WINDOW_POS'),
    PChar(IntToStr(x+frameX)+','+IntToStr(y+frameY)));
end;

procedure SambaRestorePlayWindowPosition(wnd:HWND);
var ini:TIniFile; x,y:Integer; r:Windows.TRect;
begin
  if wnd=0 then Exit;
  ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
  try
    if not ini.ValueExists('PlayWindow','Left') or
       not ini.ValueExists('PlayWindow','Top') then Exit;
    x:=ini.ReadInteger('PlayWindow','Left',0);
    y:=ini.ReadInteger('PlayWindow','Top',0);
  finally
    ini.Free;
  end;
  // Keep at least part of the play window visible if monitor layout changes.
  if Windows.GetWindowRect(wnd,r) and
     (x > - (r.Right-r.Left)+80) and (y > - (r.Bottom-r.Top)+80) and
     (x < Windows.GetSystemMetrics(SM_CXVIRTUALSCREEN)+
       Windows.GetSystemMetrics(SM_XVIRTUALSCREEN)-80) and
     (y < Windows.GetSystemMetrics(SM_CYVIRTUALSCREEN)+
       Windows.GetSystemMetrics(SM_YVIRTUALSCREEN)-80) then
    Windows.SetWindowPos(wnd,0,x,y,0,0,SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE);
end;

procedure SambaSavePlayWindowPosition(wnd:HWND; fullScreen:Boolean);
var ini:TIniFile; r:Windows.TRect;
    savedX,savedY:Integer;
begin
  if fullScreen or (wnd=0) or Windows.IsIconic(wnd) or not Windows.GetWindowRect(wnd,r) then Exit;
  ForceDirectories(GetAppConfigDir(False));
  ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
  try
    savedX:=ini.ReadInteger('PlayWindow','Left',r.Left);
    savedY:=ini.ReadInteger('PlayWindow','Top',r.Top);
    // SDL 1.2 can shift its decorated window by five pixels during startup.
    // Keep the last requested coordinates when the apparent movement is only
    // this small frame offset; preserve genuine user moves beyond that range.
    // A fresh or incomplete profile has no position to compare against.
    if not ini.ValueExists('PlayWindow','Left') or
       not ini.ValueExists('PlayWindow','Top') or
       (Abs(r.Left-savedX)>5) or (Abs(r.Top-savedY)>5) then
    begin
      ini.WriteInteger('PlayWindow','Left',r.Left);
      ini.WriteInteger('PlayWindow','Top',r.Top);
      ini.UpdateFile;
    end;
  finally
    ini.Free;
  end;
end;
{$ENDIF}

// Initialize SDL and load image assets and visual indicators.
procedure TForm1.initSDL;
var ImagePathPtr:pchar;
    sfolder:string;
    n:integer;
begin
  // Capture desktop coordinates before SDL can change the display mode.
  // New Hand inside the existing play window does not call initSDL.
  // A quick Resume can precede the previous return timer.
  if HistoryReturnPending then FinishHistoryReturn;
  if Assigned(SetupReturnTimer) then SetupReturnTimer.Enabled:=False;
  if bFullScreen then begin
    SaveMessageHistoryGeometry;
    HistoryReturnPending:=True;
    HistoryTrace('PLAY_ENTRY');
  end;
  Inc(SetupRestoreToken);
  SetupReturnLeft:=Left;
  SetupReturnTop:=Top;
  SetupEntryFullScreen:=bFullScreen;
  SetupPositionCaptured:=True;
  SambaSetupTrace('PLAY_ENTRY',Self);
  // Keep the mixer alive across hands; only the video window is recreated.
  TraceSoundFailure('Play entry: ready='+IntToStr(Ord(AudioReady))+
    ' enabled='+IntToStr(Ord(SoundEnabled))+' volume='+IntToStr(volume),False);
  isoundchannel:=0;
  if not AudioReady then
  begin
    for n:=0 to 7 do SoundChunks[n]:=nil;
    if SDL_INIT(SDL_INIT_AUDIO)<0 then
      TraceSoundFailure('SDL audio initialization failed')
    else begin
      AudioReady:=MIX_OPENAUDIO(AUDIO_FREQUENCY, AUDIO_FORMAT,AUDIO_CHANNELS, AUDIO_CHUNKSIZE)=0;
      TraceSoundFailure('Mixer open: ready='+IntToStr(Ord(AudioReady)),not AudioReady);
    end;
  end
  else TraceSoundFailure('Reusing open mixer',False);


  if (Linux) then sfolder:='/pics/' else sfolder:='\pics\';

  // All play entry paths share this window. Resume belongs to Start only.
  btnResume.Enabled:=False;
  // Initialize the SDL video subsystem
  SDL_Init(SDL_INIT_VIDEO);


  {$IFDEF WINDOWS}if not bFullScreen then SambaPreparePlayWindowPosition;{$ENDIF}
  if bFullScreen then Display := SDL_SetVideoMode(resX,resY, 32, SDL_HWSURFACE OR SDL_DOUBLEBUF or SDL_FULLSCREEN)
                 else Display := SDL_SetVideoMode(resX,resY, 32, SDL_HWSURFACE OR SDL_DOUBLEBUF);

  {$IFDEF WINDOWS}SambaUseSystemPointer;{$ENDIF}
  pressedHandCard:=0; previewCard:=0; MeldButtonRect.x:=0; MeldPopupShown:=False;
  // SDL has now created the native window; restore outer-window coordinates.
  {$IFDEF WINDOWS}if not bFullScreen then SambaRestorePlayWindowPosition(SambaPlayWindow);{$ENDIF}

  ImagePathPtr:=pchar(carddir+sfolder+'heart.png');
  sprite[1].pic:=IMG_LOAD(ImagePathPtr);
  sprite[1].Rect.w:=sprite[1].pic^.w;
  sprite[1].Rect.h:=sprite[1].pic^.h;
  ImagePathPtr:=pchar(carddir+sfolder+'three.png');
  sprite[2].pic:=IMG_LOAD(ImagePathPtr);
  sprite[2].Rect.w:=sprite[2].pic^.w;
  sprite[2].Rect.h:=sprite[2].pic^.h;
  ImagePathPtr:=pchar(carddir+sfolder+'diamond.png');
  sprite[3].pic:=IMG_LOAD(ImagePathPtr);
  sprite[3].Rect.w:=sprite[3].pic^.w;
  sprite[3].Rect.h:=sprite[3].pic^.h;
  for n:=1 to 3 do sprite[n].r:=TRUE;

  // Canasta crowns
  ImagePathPtr:=pchar(carddir+sfolder+'Ce.png');
  sprite[4].pic:=IMG_LOAD(ImagePathPtr);
  sprite[4].Rect.w:=sprite[4].pic^.w;
  sprite[4].Rect.h:=sprite[4].pic^.h;
  sprite[4].Rect.x:=1;
  sprite[4].Rect.y:=1;
  sprite[4].speed:=20;
  sprite[4].r:=FALSE;
  sprite[4].z:=1;
  for n:=1 to 4 do sprite[4].x[n]:=display^.w-310;
  for n:=1 to 4 do sprite[4].y[n]:=1;
  ImagePathPtr:=pchar(carddir+sfolder+'Cu.png');
  sprite[5].pic:=IMG_LOAD(ImagePathPtr);
  sprite[5].Rect.w:=sprite[5].pic^.w;
  sprite[5].Rect.h:=sprite[5].pic^.h;
  sprite[5].speed:=20;
  sprite[5].r:=FALSE;
  sprite[5].z:=1;
  for n:=1 to 4 do sprite[5].x[n]:=display^.w-245;
  for n:=1 to 4 do sprite[5].y[n]:=1;
  ImagePathPtr:=pchar(carddir+sfolder+'Ce.png');
  sprite[6].pic:=IMG_LOAD(ImagePathPtr);
  sprite[6].Rect.w:=sprite[6].pic^.w;
  sprite[6].Rect.h:=sprite[6].pic^.h;
  sprite[6].Rect.x:=1;
  sprite[6].Rect.y:=1;
  sprite[6].speed:=20;
  sprite[6].r:=FALSE;
  sprite[6].z:=1;
  for n:=1 to 4 do sprite[6].x[n]:=display^.w-155;
  for n:=1 to 4 do sprite[6].y[n]:=1;
  ImagePathPtr:=pchar(carddir+sfolder+'Cu.png');
  sprite[7].pic:=IMG_LOAD(ImagePathPtr);
  sprite[7].Rect.w:=sprite[7].pic^.w;
  sprite[7].Rect.h:=sprite[7].pic^.h;
  sprite[7].speed:=20;
  sprite[7].r:=FALSE;
  sprite[7].z:=1;
  for n:=1 to 4 do sprite[7].x[n]:=display^.w-100;
  for n:=1 to 4 do sprite[7].y[n]:=1;



  PlacementImage:=IMG_LOAD(PChar(carddir+sfolder+'placement.png'));
  if PlacementImage=nil then raise Exception.Create('Cannot load placement.png');
  RectRed3.w:=144; RectRed3.h:=153;
  RectRed3.x:=1; RectRed3.y:=display^.h-210;
  AddToMeldRect.w:=144; AddToMeldRect.h:=153;
  StockPileRect.w:=95; StockPileRect.h:=135;
  StockPileRect.x:=2; StockPileRect.y:=0;
  DiscardPileRect:=StockPileRect; DiscardPileRect.x:=112;
  ImagePathPtr:=pchar(carddir+sfolder+'samba-font.png');
  Font1 := IMG_LOAD(ImagePathPtr);
  ImagePathPtr:=pchar(carddir+sfolder+'samba-font-small.png');
  FontSmall := IMG_LOAD(ImagePathPtr);
  ImagePathPtr:=pchar(carddir+sfolder+'samba-font-small-dark.png');
  FontBlackSmall:=IMG_LOAD(ImagePathPtr);
  if (Font1=nil) or (FontSmall=nil) or (FontBlackSmall=nil) then
    raise Exception.Create('Cannot load Samba bitmap fonts');

  // Preserve initial hit areas without loading legacy button bitmaps.
  MeldButtonRect.w:=100; MeldButtonRect.h:=50;
  GoOutRect.w:=100; GoOutRect.h:=50;
  PCMeldRect.w:=100; PCMeldRect.h:=50;
  ImagePathPtr:=pchar(carddir+sfolder+'53.png');
  TempImage := IMG_LOAD(ImagePathPtr);
  ImagePathPtr:=pchar(carddir+sfolder+'cloth.jpg');
  background := IMG_LOAD(ImagePathPtr);
  ImagePathPtr:=pchar(carddir+sfolder+'cloth.jpg');
  TempDisplay := IMG_LOAD(ImagePathPtr);
  // SDL initialization loads the temporary image without changing the
  // first physical card's saved rectangle. Card geometry belongs to game state.


  // Changed 10/30/2026 - Set the SDL window caption to Samba.
  SDL_WM_SetCaption('Samba', nil);
  {$IFDEF WINDOWS}if not bFullScreen then SambaRestorePlayWindowPosition(SambaPlayWindow);{$ENDIF}

  // Changed 11/02/2026 - Do not color-key the FIRST CARD ARRAY ENTRY.
  // SDL_SetColorKey made white pixels transparent on only that loaded
  // surface, explaining why otherwise identical cards looked different.
  // Card PNGs contain their own intended alpha information.


end;

// Added 10/30/2026 - Lock all overlapping cards connected to the clicked card.
procedure TForm1.ToggleLockedHandGroup(cardIndex:integer);
var selected:array[1..MAX] of boolean;
    n,m:integer;
    groupChanged,newState,isHorizontal:boolean; groupId,cardTop,cardLeft,minY,maxY,minX,maxX:integer; // Changed 11/02/2026 - Avoid Lazarus identifier conflict
begin
  if (cardIndex<1) or (cardIndex>MAX) then exit;
  if Cards[cardIndex].owner<>OWNER_PLAYER then exit;
  for n:=1 to MAX do selected[n]:=false;
  // An existing locked group has explicit membership. Unlock exactly those
  // cards, rather than following overlaps into adjacent hand columns.
  if lockedHandCard[cardIndex] and (lockedGroupId[cardIndex]<>0) then begin
    for n:=1 to MAX do
      selected[n]:=(Cards[n].owner=OWNER_PLAYER) and
                   (lockedGroupId[n]=lockedGroupId[cardIndex]);
  end else begin
    selected[cardIndex]:=true;
    repeat
      groupChanged:=false;
      for n:=1 to MAX do if selected[n] then
        for m:=1 to MAX do
          if (not selected[m]) and (Cards[m].owner=OWNER_PLAYER) and
             (Cards[n].Rect.x < Cards[m].Rect.x+68) and
             (Cards[m].Rect.x < Cards[n].Rect.x+68) and
             (Cards[n].Rect.y < Cards[m].Rect.y+108) and
             (Cards[m].Rect.y < Cards[n].Rect.y+108) then
          begin
            selected[m]:=true;
            groupChanged:=true;
          end;
    until not groupChanged;
  end;
  newState:=not lockedHandCard[cardIndex];
  if newState then begin
    inc(nextLockedGroupId);
    groupId:=nextLockedGroupId;
  end else groupId:=0;
  for n:=1 to MAX do
    if selected[n] then begin
      // Explicit grouping ends temporary pickup-fan treatment for the selected cards.
      if IsPickupFanCard(n) then PickupCardIDs[Cards[n].physicalId]:=false;
      lockedHandCard[n]:=newState;
      lockedGroupId[n]:=groupId;
      // Preserve the existing layout on unlock. All former members get
      // equal foreground priority; their positions then determine overlap.
      if not newState then handPaintOrder[n]:=handPaintSerial+1;
    end;
  // Confirm the actual group state change using the shared volume-controlled mixer.
  if newState then playsound('group_locked.wav')
  else playsound('group_unlocked.wav');
  if not newState then begin
    Inc(handPaintSerial);
    lastHandCardInFront:=0;
  end;
  // Fixed 11/02/2026 - Anchor initial sorting at the TOP of the
  // existing overlapping stack, not at the clicked card. The clicked
  // card may be the lowest/last card (e.g. K dropped under Q,10,8).
  // Keep the group's horizontal location until Arrange Hand is used.
  if newState then begin
    m:=Cards[cardIndex].Rect.x;
    cardTop:=Cards[cardIndex].Rect.y;
    cardLeft:=m;
    for n:=1 to MAX do
      if selected[n] then begin
        if Cards[n].Rect.y<cardTop then cardTop:=Cards[n].Rect.y;
        if Cards[n].Rect.x<cardLeft then cardLeft:=Cards[n].Rect.x;
      end;
    // Test 31.8: Preserve the manually positioned horizontal group at lock
    // time. Only assign membership here; ArrangePlayerHand will convert it
    // to a descending vertical stack. Vertical groups retain their proven
    // immediate sorting/alignment behavior.
    minX:=MaxInt; maxX:=-MaxInt; minY:=MaxInt; maxY:=-MaxInt;
    for n:=1 to MAX do
      if selected[n] then begin
        if Cards[n].Rect.x<minX then minX:=Cards[n].Rect.x;
        if Cards[n].Rect.x>maxX then maxX:=Cards[n].Rect.x;
        if Cards[n].Rect.y<minY then minY:=Cards[n].Rect.y;
        if Cards[n].Rect.y>maxY then maxY:=Cards[n].Rect.y;
      end;
    isHorizontal:=(maxX-minX)>(maxY-minY);
    if not isHorizontal then SortLockedGroup(groupId,cardLeft,cardTop);
  end;
end;

// Added 11/02/2026 - Sort a locked group descending (A,K,Q,J,...,3,2).
// Group membership, not its original screen location, is preserved.
procedure TForm1.SortLockedGroup(groupId:integer; xPos,yPos:integer);
var indices:array[1..MAX] of integer;
    n,m,k,count,tmp,minX,maxX,minY,maxY:integer;
    horizontal:boolean;
begin
  if groupId=0 then exit;
  count:=0;
  minX:=MaxInt; minY:=MaxInt; maxX:=-MaxInt; maxY:=-MaxInt;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PLAYER) and (lockedGroupId[n]=groupId) then begin
      inc(count); indices[count]:=n;
      if Cards[n].Rect.x<minX then minX:=Cards[n].Rect.x;
      if Cards[n].Rect.x>maxX then maxX:=Cards[n].Rect.x;
      if Cards[n].Rect.y<minY then minY:=Cards[n].Rect.y;
      if Cards[n].Rect.y>maxY then maxY:=Cards[n].Rect.y;
    end;
  // Keep the orientation the player chose before locking the group.
  horizontal:=(count>1) and ((maxX-minX)>(maxY-minY));
  // Stable rank sort; a Joker (CardCode>=400) is placed last.
  for n:=1 to count do
    for m:=n+1 to count do
      if ((Cards[indices[m]].CardCode<400) and
          ((Cards[indices[n]].CardCode>=400) or
           (Cards[indices[m]].CardCode div 10>Cards[indices[n]].CardCode div 10))) then begin
        tmp:=indices[n]; indices[n]:=indices[m]; indices[m]:=tmp;
      end;
  for k:=1 to count do begin
    n:=indices[k];
    if horizontal then begin
      Cards[n].x:=xPos+(k-1)*30;
      Cards[n].y:=yPos;
    end else begin
      // A locked vertical group has four cards per column. Use the same
      // half-card horizontal overflow spacing as Arrange Hand immediately.
      Cards[n].x:=xPos+((k-1) div 4)*39;
      Cards[n].y:=yPos+((k-1) mod 4)*32;
    end;
    Cards[n].Rect.x:=Cards[n].x;
    Cards[n].Rect.y:=Cards[n].y;
  end;
end;

// Added 11/02/2026 - Dropping an unlocked card on a locked group joins it.
procedure TForm1.AttachDroppedCardToLockedGroup(cardIndex:integer);
var n,groupId,xPos,yPos,hit,dx,dy,bestDistance,distance:integer;
    releaseX,releaseY:integer;
    overlaps,mouseOnGroup:boolean;
begin
  // Test 31.2: require an intentional drop well INSIDE the target card.
  // Rectangle overlap alone was capturing Jokers dragged onto a nearby
  // wild-card column and silently adding them to a locked club group.
  // The dragged card's CENTER and the release point must both be inside
  // the same target card; neighboring stacks cannot capture by proximity.
  if (cardIndex<1) or (cardIndex>MAX) then exit;
  if (Cards[cardIndex].owner<>OWNER_PLAYER) or lockedHandCard[cardIndex] then exit;
  releaseX:=MyEvent.button.x;
  releaseY:=MyEvent.button.y;
  hit:=0; bestDistance:=MaxInt;
  for n:=1 to MAX do
    if (n<>cardIndex) and (Cards[n].owner=OWNER_PLAYER) and
       lockedHandCard[n] and (lockedGroupId[n]<>0) then begin
      // Small inset guards against accidental capture at group edges.
      mouseOnGroup:=(releaseX>=Cards[n].Rect.x+12) and
                    (releaseX<Cards[n].Rect.x+66) and
                    (releaseY>=Cards[n].Rect.y+12) and
                    (releaseY<Cards[n].Rect.y+108);
      overlaps:=(Cards[cardIndex].Rect.x+39>=Cards[n].Rect.x+12) and
                (Cards[cardIndex].Rect.x+39<Cards[n].Rect.x+66) and
                (Cards[cardIndex].Rect.y+60>=Cards[n].Rect.y+12) and
                (Cards[cardIndex].Rect.y+60<Cards[n].Rect.y+108);
      if mouseOnGroup then begin
        distance:=abs(Cards[cardIndex].Rect.x-Cards[n].Rect.x)+
                  abs(Cards[cardIndex].Rect.y-Cards[n].Rect.y);
        if distance<bestDistance then begin
          bestDistance:=distance;
          hit:=n;
        end;
      end;
    end;
  if hit=0 then exit;
  groupId:=lockedGroupId[hit];
  xPos:=Cards[hit].Rect.x;
  yPos:=Cards[hit].Rect.y;
  for n:=1 to MAX do
    if (lockedGroupId[n]=groupId) and (Cards[n].owner=OWNER_PLAYER) then begin
      if Cards[n].Rect.y<yPos then yPos:=Cards[n].Rect.y;
      if Cards[n].Rect.x<xPos then xPos:=Cards[n].Rect.x;
    end;
  lockedHandCard[cardIndex]:=true;
  lockedGroupId[cardIndex]:=groupId;
  // 31.32: The dropped card still has its drag coordinates.  Including
  // those in SortLockedGroup's orientation test can turn a vertical stack
  // into a horizontal one.  First place it at the existing group's anchor;
  // then sort and space all members as one group.
  Cards[cardIndex].x:=xPos;
  Cards[cardIndex].y:=yPos;
  Cards[cardIndex].Rect.x:=xPos;
  Cards[cardIndex].Rect.y:=yPos;
  SortLockedGroup(groupId,xPos,yPos);

end;

// Added 10/30/2026 - Arrange only the player's unmelded cards on request.
// Each rank forms its own overlapping stack, ordered 3 through Ace;
// all twos and printed Jokers share the rightmost wild-card stack.
// This changes card positions only, not ownership, order, or meld rules.
// Test 31.0: capacity-aware, single-band hand layout.  Unlike the old
// two-row placement, this cannot put the second row beneath player melds.
// The 6-card vertical cap also bounds the height of an ordinary hand stack.
// Rank 2 and printed Jokers have independent columns.
// v32.7: Place ordinary ranks before locked groups; adapt horizontal gaps
// and prefer open right-side space for any second-row hand columns.
procedure TForm1.ArrangePlayerHand;
const
  CardW=78; CardH=120; StepY=32; CompactStep=39; WideStep=50;
  LeftMargin=8; PreferredGap=22; MinGap=12;
  FirstY=190; SecondY=190+3*StepY+CardH div 2; FirstDepth=4; SecondDepth=3;
  MaxItems=MAX;
var
  counts:array[2..15] of integer;
  placed:array[2..15] of integer;
  itemRank:array[1..MaxItems] of integer;
  itemGroup:array[1..MaxItems] of integer;
  itemCount,item,rank,n,g,k,a,b,t,gc,depth,slot,ix,iy,
  itemWidth,tryX,tryY,row,rowX,groupCardsCount:integer;
  groupCards:array[1..MAX] of integer;
  blocked,found,placedOK:boolean;
  rowUsed:array[1..2] of integer;
  rowY:array[1..2] of integer;
  rowDepth:array[1..2] of integer;
  chosenX:array[1..MaxItems] of integer;
  chosenY:array[1..MaxItems] of integer;
  chosenDepth:array[1..MaxItems] of integer;
  widthNeeded,spacingGap,totalWidth,pass,startX:integer;
  groupID,attempt,searchDepth,searchY,searchX,stepHeight:integer;
  ignoreMelds,completePlan:boolean;
  itemSizes,itemStep:array[1..MaxItems] of integer;
  function ColumnStep(cardRank:integer):integer;
  begin
    // These suit marks extend beyond a 39-pixel overlap.
    if cardRank in [10,12,13,14] then Result:=WideStep else Result:=CompactStep;
  end;
  function ItemWidthAt(const idx,d:integer):integer;
  var c:integer;
  begin
    c:=itemSizes[idx];
    if c=0 then Result:=0
    else Result:=CardW+((c-1) div d)*itemStep[idx];
  end;
  function ItemHeightAt(idx,d:integer):integer;
  var c:integer;
  begin
    c:=itemSizes[idx];
    if c>d then c:=d;
    Result:=CardH+(c-1)*stepHeight;
  end;
  function ItemFits(const xx,yy,ww,dd,idx:integer):boolean;
  var m,h,otherW,otherH:integer;
  begin
    Result:=false;
    h:=ItemHeightAt(idx,dd);
    if (xx<LeftMargin) or (xx+ww>display^.w-LeftMargin) or
       (yy<FirstY) or (yy+h>display^.h-62) then exit;
    if not ignoreMelds then
      for m:=1 to MAX do
        if ((Cards[m].owner>=500) and (Cards[m].owner<700)) or
           (Cards[m].owner=5) or (Cards[m].owner=6) then
          if (xx<Cards[m].Rect.x+CardW+4) and
             (xx+ww+4>Cards[m].Rect.x) and
             (yy<Cards[m].Rect.y+CardH+4) and
             (yy+h+4>Cards[m].Rect.y) then exit;
    for m:=1 to itemCount do
      if chosenDepth[m]>0 then begin
        otherW:=ItemWidthAt(m,chosenDepth[m]);
        otherH:=ItemHeightAt(m,chosenDepth[m]);
        if (xx<chosenX[m]+otherW+4) and (xx+ww+4>chosenX[m]) and
           (yy<chosenY[m]+otherH+4) and (yy+h+4>chosenY[m]) then exit;
      end;
    Result:=true;
  end;
begin
  if pendingMeldCount<>0 then exit;
  if not GameInProgress then exit;
  if PCGoingOut or PlayerGoingOut or bDisplayPoints then exit;
  pressedHandCard:=0; ClearHandPreview;
  // Clear manual foreground only when AH has actually been requested.
  lastHandCardInFront:=0;
  for n:=1 to MAX do if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
  hoverMeldCard:=0; MeldButtonRect.x:=0; MeldPopupShown:=FALSE;
  for rank:=2 to 15 do begin counts[rank]:=0; placed[rank]:=0; end;
  itemCount:=0;
  for n:=1 to MAX do if Cards[n].owner=OWNER_PLAYER then begin
    if lockedHandCard[n] and (lockedGroupId[n]<>0) then begin
      // Locked groups are collected after ordinary ranks, below.
    end else begin
      if Cards[n].CardCode>=400 then rank:=15 else rank:=Cards[n].CardCode div 10;
      if (rank>=2) and (rank<=15) then inc(counts[rank]);
    end;
  end;
  // Normal ranks, followed by twos and jokers; locked groups remain intact.
  for rank:=3 to 16 do begin
    if rank=15 then g:=2 else if rank=16 then g:=15 else g:=rank;
    if counts[g]>0 then begin
      inc(itemCount); itemRank[itemCount]:=g; itemGroup[itemCount]:=0;
    end;
  end;
  // Append locked groups after ALL ordinary ranks, including wild cards.
  // A group is represented once, regardless of the number of its cards.
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PLAYER) and lockedHandCard[n] and
       (lockedGroupId[n]<>0) then begin
      found:=false;
      for g:=1 to itemCount do
        if itemGroup[g]=lockedGroupId[n] then found:=true;
      if not found then begin
        inc(itemCount);
        itemGroup[itemCount]:=lockedGroupId[n];
        itemRank[itemCount]:=0;
      end;
    end;
  if itemCount=0 then begin PickupArrowX:=-1; HandArrangementOverlay:=false; Exit; end;
  for item:=1 to itemCount do begin
    itemStep[item]:=ColumnStep(itemRank[item]);
    if itemGroup[item]=0 then itemSizes[item]:=counts[itemRank[item]]
    else begin
      itemSizes[item]:=0;
      for n:=1 to MAX do
        if (Cards[n].owner=OWNER_PLAYER) and (lockedGroupId[n]=itemGroup[item]) then
        begin
          Inc(itemSizes[item]);
          if Cards[n].CardCode<400 then
            if ColumnStep(Cards[n].CardCode div 10)=WideStep then itemStep[item]:=WideStep;
        end;
    end;
  end;
  ignoreMelds:=false; stepHeight:=StepY;
  FillChar(chosenDepth,SizeOf(chosenDepth),0);
  // Use generous gaps for small hands, but recover horizontal space
  // before sending an entire rank column to the second row.
  totalWidth:=0;
  for item:=1 to itemCount do
    inc(totalWidth,ItemWidthAt(item,FirstDepth));
  spacingGap:=PreferredGap;
  if itemCount>1 then begin
    spacingGap:=(display^.w-2*LeftMargin-totalWidth) div (itemCount-1);
    if spacingGap>PreferredGap then spacingGap:=PreferredGap;
    if spacingGap<MinGap then spacingGap:=MinGap;
  end;
  rowY[1]:=FirstY; rowY[2]:=SecondY;
  rowDepth[1]:=FirstDepth; rowDepth[2]:=SecondDepth;
  rowUsed[1]:=LeftMargin; rowUsed[2]:=LeftMargin;
  // Search positions without changing cards. Shorter second-row stacks
  // permit readable faces while avoiding the bottom control strip.
  for item:=1 to itemCount do begin
    placedOK:=false;
    for row:=1 to 2 do begin
      depth:=rowDepth[row];
      widthNeeded:=ItemWidthAt(item,depth);
      // On row two, try the open right half first: lower-left melds
      // frequently occupy the area below the player's rank columns.
      for pass:=1 to 2 do begin
        if (row=1) and (pass=2) then break;
        if (row=2) and (pass=1) then begin
          startX:=display^.w div 2;
          if startX<rowUsed[row] then startX:=rowUsed[row];
        end else startX:=rowUsed[row];
        tryX:=startX;
        while tryX+widthNeeded<=display^.w-LeftMargin do begin
          if ItemFits(tryX,rowY[row],widthNeeded,depth,item) then begin
            chosenX[item]:=tryX; chosenY[item]:=rowY[row];
            chosenDepth[item]:=depth;
            rowUsed[row]:=tryX+widthNeeded+spacingGap;
            placedOK:=true; break;
          end;
          inc(tryX,8);
        end;
        if placedOK then break;
      end;
      if placedOK then break;
    end;
    if not placedOK then begin
      // Do not change other cards or compress them into unclickable
      // columns when the available table space is genuinely exhausted.
      // Leave this item in its previous position for manual adjustment.
      chosenDepth[item]:=0;
    end;
  end;
  completePlan:=true;
  for item:=1 to itemCount do if chosenDepth[item]=0 then completePlan:=false;
  // A partial layout must not trap the remaining ranks underneath it.
  // Retry the whole hand, allowing variable column depths and vertical positions.
  for attempt:=1 to 3 do begin
    if completePlan then Break;
    FillChar(chosenDepth,SizeOf(chosenDepth),0);
    ignoreMelds:=attempt=3;
    if attempt=1 then stepHeight:=StepY else stepHeight:=24;
    completePlan:=true;
    for item:=1 to itemCount do begin
      placedOK:=false;
      searchY:=FirstY;
      while (searchY+CardH<=Display^.h-62) and (not placedOK) do begin
        searchX:=LeftMargin;
        while (searchX+CardW<=Display^.w-LeftMargin) and (not placedOK) do begin
          for searchDepth:=itemSizes[item] downto 1 do
            if ItemFits(searchX,searchY,ItemWidthAt(item,searchDepth),searchDepth,item) then begin
              chosenX[item]:=searchX; chosenY[item]:=searchY;
              chosenDepth[item]:=searchDepth; placedOK:=true; Break;
            end;
          Inc(searchX,8);
        end;
        Inc(searchY,8);
      end;
      if not placedOK then begin completePlan:=false; Break; end;
    end;
  end;
  // Absolute last resort for an exceptionally large hand: retain rank
  // grouping in compact horizontal fans, with readable headers. Never leave
  // hidden pickup cards offscreen or silently abandon unplaced ranks.
  if not completePlan then begin
    stepHeight:=24;
    ix:=LeftMargin; iy:=FirstY;
    for item:=1 to itemCount do begin
      depth:=itemSizes[item];
      if depth>4 then depth:=4;
      widthNeeded:=ItemWidthAt(item,depth);
      if ix+widthNeeded>Display^.w-LeftMargin then begin
        ix:=LeftMargin; Inc(iy,CardH);
      end;
      if iy+ItemHeightAt(item,depth)>Display^.h-62 then
        iy:=Display^.h-62-ItemHeightAt(item,depth);
      chosenX[item]:=ix; chosenY[item]:=iy; chosenDepth[item]:=depth;
      Inc(ix,widthNeeded+4);
    end;
  end;
  HandArrangementOverlay:=ignoreMelds;
  PickupArrowX:=-1;
  FillChar(PickupCardIDs,SizeOf(PickupCardIDs),0);
  FillChar(PickupCardOrder,SizeOf(PickupCardOrder),0);
  // Apply the measured plan to hand cards only.
  for item:=1 to itemCount do if chosenDepth[item]>0 then begin
    depth:=chosenDepth[item]; ix:=chosenX[item]; iy:=chosenY[item];
    if itemGroup[item]=0 then begin
      rank:=itemRank[item]; slot:=0;
      for n:=1 to MAX do if (Cards[n].owner=OWNER_PLAYER) and
        ((not lockedHandCard[n]) or (lockedGroupId[n]=0)) then begin
        if Cards[n].CardCode>=400 then k:=15 else k:=Cards[n].CardCode div 10;
        if k=rank then begin
          Cards[n].x:=ix+(slot div depth)*itemStep[item];
          Cards[n].y:=iy+(slot mod depth)*stepHeight;
          Cards[n].Rect.x:=Cards[n].x; Cards[n].Rect.y:=Cards[n].y;
          handPaintOrder[n]:=0;
          inc(slot);
        end;
      end;
    end else begin
      groupID:=itemGroup[item]; gc:=0;
      for n:=1 to MAX do if (Cards[n].owner=OWNER_PLAYER) and
        (lockedGroupId[n]=groupID) then begin inc(gc); groupCards[gc]:=n; end;
      for a:=1 to gc do for b:=a+1 to gc do
        if ((Cards[groupCards[a]].CardCode>=400) and
            (Cards[groupCards[b]].CardCode<400)) or
           ((Cards[groupCards[a]].CardCode<400) and
            (Cards[groupCards[b]].CardCode<400) and
            (Cards[groupCards[b]].CardCode div 10>Cards[groupCards[a]].CardCode div 10)) then
        begin t:=groupCards[a]; groupCards[a]:=groupCards[b]; groupCards[b]:=t; end;
      for a:=1 to gc do begin
        n:=groupCards[a];
        Cards[n].x:=ix+((a-1) div depth)*itemStep[item];
        Cards[n].y:=iy+((a-1) mod depth)*stepHeight;
        Cards[n].Rect.x:=Cards[n].x; Cards[n].Rect.y:=Cards[n].y;
        handPaintOrder[n]:=0;
      end;
    end;
  end;
  lastHandCardInFront:=0;
end;

// Handle button clicks and identify which card was selected.
// Button labels for going out, melding and viewing melds.
// Select the visible hand card using the same layer and overlap order as
// drawSDLcards: ordinary unlocked cards, locked groups, then manually moved
// unlocked cards. Locked groups ignore drag recency and use screen order.
function TForm1.TopHandCardAt(const px,py:integer):integer;
var n,best,layer,bestLayer:integer;
begin
  best:=0;
  bestLayer:=-1;
  for n:=1 to MAX do
    if (Cards[n].owner=OWNER_PLAYER) and
       (px>=Cards[n].Rect.x) and (px<Cards[n].Rect.x+78) and
       (py>=Cards[n].Rect.y) and (py<Cards[n].Rect.y+120) and
       ((not IsPickupFanCard(n)) or (py<Cards[n].Rect.y+PickupVisibleHeight)) then
    begin
      if IsPickupFanCard(n) then layer:=3
      else if lockedGroupId[n]<>0 then layer:=1
      else if handPaintOrder[n]>0 then layer:=2
      else layer:=0;
      if best=0 then begin
        best:=n;
        bestLayer:=layer;
      end
      else if (layer>bestLayer) or
        ((layer=bestLayer) and
         (((layer=2) and (handPaintOrder[n]>=handPaintOrder[best])) or
          ((layer<>2) and
           ((Cards[n].Rect.x>Cards[best].Rect.x) or
            ((Cards[n].Rect.x=Cards[best].Rect.x) and
             (Cards[n].Rect.y>=Cards[best].Rect.y)))))) then
      begin
        best:=n;
        bestLayer:=layer;
      end;
    end;
  Result:=best;
end;

// A preview is display state. CheckPlayerMeld uses owner 7 and sequence
// flags as its work area, so keep those changes only on an explicit commit.
procedure TForm1.ClearHandPreview;
begin
  if previewCard=0 then Exit;
  previewCard:=0;
  MeldButtonRect.x:=0;
  MeldPopupShown:=False;
  if (pendingMeldCount>0) and (PendingMeldPoints>=PlayerOpeningMinimum)
     and PlayerHasTakenTurn and (iRound>0) then begin
    MeldButtonRect.x:=pendingMeldButtonX;
    MeldButtonRect.y:=pendingMeldButtonY;
  end;
end;

function TForm1.OfferHandMeld(hit:integer; accept:boolean):boolean;
var owners,flags:array[1..MAX] of integer;
    k,points,anchor:integer;
    previousInfo:string;
begin
  Result:=False;
  if (hit<1) or (hit>MAX) or (Cards[hit].owner<>OWNER_PLAYER) or
     (pendingMeldGroup[hit]<>0) or not PlayerHasTakenTurn or (iRound<=0) or
     not GameInProgress or PlayerGoingOut or PCGoingOut or bDisplayPoints or
     stockEndAwaitingConfirm or lockGroupMode or (DraggedCardIndex<>0) then Exit;
  for k:=1 to MAX do begin
    if Cards[k].owner=OWNER_PLAYER_BUFFER then Exit;
    owners[k]:=Cards[k].owner;
    flags[k]:=Cards[k].SequenceFlag;
  end;
  previousInfo:=sInfo;
  try
    points:=CheckPlayerMeld(hit);
    if (points<=0) or (points+PendingMeldPoints<PlayerOpeningMinimum) then Exit;
    anchor:=0;
    for k:=1 to MAX do
      if (Cards[k].owner=OWNER_PLAYER_BUFFER) and
         ((anchor=0) or (Cards[k].Rect.y<Cards[anchor].Rect.y) or
          ((Cards[k].Rect.y=Cards[anchor].Rect.y) and (Cards[k].Rect.x<Cards[anchor].Rect.x))) then
        anchor:=k;
    if anchor=0 then Exit;
    if not accept then begin
      previewCard:=hit;
      MeldButtonRect.x:=Cards[anchor].Rect.x;
      MeldButtonRect.y:=Cards[anchor].Rect.y-55;
      if MeldButtonRect.x+MeldButtonRect.w>Display^.w then
        MeldButtonRect.x:=Display^.w-MeldButtonRect.w;
      if MeldButtonRect.x<1 then MeldButtonRect.x:=1;
      if MeldButtonRect.y<1 then MeldButtonRect.y:=1;
      MeldPopupShown:=True;
    end;
    Result:=True;
  finally
    sInfo:=previousInfo;
    if not (accept and Result) then
      for k:=1 to MAX do begin
        Cards[k].owner:=owners[k];
        Cards[k].SequenceFlag:=flags[k];
      end;
  end;
end;

function TForm1.OnMeldButton(px,py:integer):boolean;
begin
  Result:=(MeldButtonRect.x>0) and (px>=MeldButtonRect.x) and
    (px<MeldButtonRect.x+MeldButtonRect.w) and (py>=MeldButtonRect.y) and
    (py<MeldButtonRect.y+MeldButtonRect.h);
end;

procedure TForm1.UpdateHandPreview(px,py:integer);
var hit:integer;
begin
  if OnMeldButton(px,py) then Exit;
  // The five-pixel gap above a stack must be traversable to reach Meld.
  if (previewCard<>0) and (px>=MeldButtonRect.x) and
     (px<MeldButtonRect.x+MeldButtonRect.w) and
     (py>=MeldButtonRect.y) and (py<MeldButtonRect.y+55) then Exit;
  hit:=TopHandCardAt(px,py);
  if (previewCard<>0) and (hit=previewCard) then Exit;
  ClearHandPreview;
  if hit>0 then OfferHandMeld(hit,False);
end;

procedure TForm1.ResolveHandPress(px,py:integer; released:boolean);
const DragThreshold=4;
var idx:integer;
begin
  idx:=pressedHandCard;
  if idx=0 then Exit;
  if (Abs(px-pressX)<DragThreshold) and (Abs(py-pressY)<DragThreshold) then begin
    if released then begin
      pressedHandCard:=0;
      ClearHandPreview;
      OfferHandMeld(idx,False);
    end;
    Exit;
  end;
  pressedHandCard:=0;
  if Cards[idx].owner<>OWNER_PLAYER then Exit;
  ClearHandPreview;
  StartCardDrag(idx);
  if DraggedCardIndex>0 then begin
    Cards[DraggedCardIndex].Rect.x:=px-38;
    Cards[DraggedCardIndex].Rect.y:=py-60;
  end;
end;


// Cache each eligible sequence or wild meld separately once per drag.
procedure TForm1.FindMeldTargets;
var seen:array[501..599] of boolean;
    i,j,slot,leftX,rightX,topY,bottomY:integer;
begin
  FillChar(MeldTargets,SizeOf(MeldTargets),0);
  if (DraggedCardIndex<=0) or (Cards[DraggedCardIndex].owner<>OWNER_PLAYER) then Exit;
  FillChar(seen,SizeOf(seen),0);
  for i:=1 to MAX do begin
    slot:=Cards[i].owner;
    if (slot<501) or (slot>599) then Continue;
    if seen[slot] then Continue;
    seen[slot]:=True;
    if not (CanExtendSequence(DraggedCardIndex,i) or
            CanExtendWildMeld(DraggedCardIndex,i)) then Continue;
    if (getcount(OWNER_PLAYER)=1) and not HasGoingOutCanastas(OWNER_PLAYER)
       and not FinalCardCompletesCanastas(DraggedCardIndex,slot) then Continue;
    leftX:=Cards[i].Rect.x; rightX:=leftX;
    topY:=Cards[i].Rect.y; bottomY:=topY;
    for j:=1 to MAX do if Cards[j].owner=slot then begin
      if Cards[j].Rect.x<leftX then leftX:=Cards[j].Rect.x;
      if Cards[j].Rect.x>rightX then rightX:=Cards[j].Rect.x;
      if Cards[j].Rect.y<topY then topY:=Cards[j].Rect.y;
      if Cards[j].Rect.y>bottomY then bottomY:=Cards[j].Rect.y;
    end;
    with MeldTargets[slot] do begin
      x:=leftX-10; if x<1 then x:=1;
      y:=topY-30; if y<1 then y:=1;
      w:=rightX-leftX+96; h:=bottomY-topY+153;
    end;
  end;
end;

procedure TForm1.StartCardDrag(m:integer);
var n,xmin,xmax:integer;
begin
    if IsPickupFanCard(m) then
      PickupCardIDs[Cards[m].physicalId]:=false;
    DraggedCardIndex:=MoveCardToTop(m);
    TraceStockDraw('mouse down after rotation',DraggedCardIndex);
    if (debug) then sInfo:=CardName(Cards[DraggedCardIndex].CardCode,false)+' Owner: '+inttostr(Cards[DraggedCardIndex].owner);
    if (Cards[DraggedCardIndex].owner=3) then
    begin
      if (Cards[DraggedCardIndex].CardCode<33) then ShowRedThree:=TRUE;// Show the red-three placement area
    end;
    if DraggedCardIndex>0 then
    begin
      // 31.36: Recognize a stock draw at drag start, rather than only
      // on mouse release. The same continuous drag can now place a red 3
      // in its reserve or discard the second drawn card legally.
      // PlayerDrawsCard increments TurnDrawCounter and enforces the draw phase.
      if (Cards[DraggedCardIndex].owner=1) and (TurnDrawCounter<3) then
      begin
        // The draw was validated before rotating the selected stock card.
        TraceStockDraw('drag start selected',DraggedCardIndex);
        if Cards[DraggedCardIndex].owner<>OWNER_STOCK then DraggedCardIndex:=TopStockIndex;
        TraceStockDraw('drag start resolved',DraggedCardIndex);
        if DraggedCardIndex=0 then Exit;
        PlayerDrawsCard(DraggedCardIndex);
        if (Cards[DraggedCardIndex].CardCode=31) or (Cards[DraggedCardIndex].CardCode=32) then
          ShowRedThree:=TRUE;
      end;
      FindMeldTargets;
      layerDiagStage:='DRAG_START card='+IntToStr(DraggedCardIndex);
      drawSDLcards(0,DraggedCardIndex);
      // 31.15: the selected card is not part of the stock back layer.
      // Foreground drawing is owned by drawSDLcards, not tempDisplay.
      SDL_BlitSurface(display,nil, tempDisplay, nil); // Copy the screen background
      xmin:=10000;xmax:=1;
      for n:=1 to MAX do
      begin
        if (CompareCardCodes(Cards[DraggedCardIndex].CardCode,Cards[n].CardCode)<9) and (Cards[n].owner>500) and (Cards[n].owner<600) and
           (Cards[n].SequenceFlag=0) and (Cards[DraggedCardIndex].CardCode<400) and (Cards[DraggedCardIndex].CardCode>40) then
        begin
          if xmin>Cards[n].rect.x then xmin:=Cards[n].rect.x;
          if xmax<Cards[n].rect.x then xmax:=Cards[n].rect.x;
          AddToMeldRect.y:=Cards[n].rect.y-30;
          if AddToMeldRect.y<1 then AddToMeldRect.y:=1;
        end;
      end;
      if xmin<10000 then
      begin
        AddToMeldRect.x:=xmin-10;
        if AddToMeldRect.x<1 then AddToMeldRect.x:=1;
        AddToMeldRect.w:=xmax-xmin+96;
     end;
    end;
end;

procedure TForm1.mouse_down;
var n,m,i,x,y:integer;
begin
  x:=MyEvent.motion.x;
  y:=MyEvent.motion.y;

  pressedHandCard:=0;
  if not OnMeldButton(x,y) then ClearHandPreview;
  // Handle the hand button before stock inspection consumes the click.
  if (PCGoingOut or PlayerGoingOut or StockExhausted) and (not endHandReviewActive) and
     (x>=16) and (x<200) and
     (y>=display^.h-55) and (y<display^.h-19) then
  begin
    if StockExhausted and endHandViewActive then
    begin
      // Cycle PC -> Player -> hidden, using the preserved pre-scoring snapshot.
      if endHandReviewOwner=OWNER_PC then
      begin
        endHandReviewOwner:=OWNER_PLAYER;
        endHandReviewPoints:=0;
        for n:=1 to MAX do
          if endHandReviewCardOwner[n]=OWNER_PLAYER then
            Inc(endHandReviewPoints,endHandReviewCardValue[n]);
      end
      else
      begin
        endHandViewActive:=false;
        endHandReviewOwner:=OWNER_PC;
      end;
    end
    else
    begin
      endHandViewActive:=not endHandViewActive;
      if StockExhausted then endHandReviewOwner:=OWNER_PC;
    end;
    stockViewActive:=false;
    if endHandViewActive and ShowPCMelds then
    begin
      // Return to the player-meld view before showing the saved hand.
      ShowPCMelds:=false;
      ArrangeAndScorePlayerMelds;
      ArrangeAndScorePCMelds(0);
    end;
    drawSDLcards(0,0);
    Exit;
  end;

  // Stock inspection is read-only and takes precedence over all gameplay clicks.
  if (PCGoingOut or PlayerGoingOut or StockExhausted) and (not endHandReviewActive) then
  begin
    if (y>=display^.h-55) and (y<display^.h-19) and
       (x>=204) and (x<388) then
    begin
      stockViewActive:=not stockViewActive;
      stockViewPage:=0;
      if stockViewActive then endHandViewActive:=false;
      drawSDLcards(0,0);
      Exit;
    end;
    if stockViewActive then
    begin
      if (y>=display^.h-132) and (y<display^.h-96) then
      begin
        if (x>=20) and (x<175) and (stockViewPage>0) then Dec(stockViewPage)
        else if (x>=display^.w-175) and (x<display^.w-20) then Inc(stockViewPage);
      end;
      drawSDLcards(0,0);
      Exit; // No gameplay actions while viewing the stock.
    end;
  end;

            // Was the Go Out button clicked?
  // Test the Go Out button before attempting card selection.
  // Test the Go Out button before attempting card selection.
  if (TurnDrawCounter=3) and OnlyBlackThreesLeft(OWNER_PLAYER) and
     HasGoingOutCanastas(OWNER_PLAYER) and (not MeldPopupShown) and
     (x>GoOutRect.x) and (x<GoOutRect.x+GoOutRect.w) and
     (y>GoOutRect.y) and (y<GoOutRect.y+GoOutRect.h) then
  begin
    PendingPassCard:=0;
    GoOutMenuVisible:=FALSE;
    ClearPendingMelds;
    ClearMeldUndo;
    PlayerGoingOut:=TRUE;
    PlayerGoesOut; // Meld remaining black threes and score.
    Exit;
  end;
  if (TurnDrawCounter=3) and (GoOutMenuVisible) and (PendingPassCard<>0) and
     (x>GoOutRect.x) and (x<GoOutRect.x+GoOutRect.w) and
     (y>GoOutRect.y) and (y<GoOutRect.y+GoOutRect.h)  then
  begin
    // PASS restores the previewed card before advancing to the PC.
    GoOutMenuVisible:=FALSE;
    if PendingPassCard>0 then Cards[PendingPassCard].y:=210;
    PendingPassCard:=0;
    ArrangeAndScorePlayerMelds;
    ClearPendingMelds;
    ClearMeldUndo;
    RecordMessageHistory('Player passes, PC turn');
    sInfo:=CurrentOptions.PlayerName+' passes, PC turn';
    PlayerHasTakenTurn:=true;
    TurnDrawCounter:=4;
    PlayPCTurn;
    TurnSavePending:=True;
  end
  else       // Was the Meld button clicked?
  if OnMeldButton(x,y) then
  begin
    if previewCard<>0 then begin
      m:=previewCard;
      ClearHandPreview;
      if not OfferHandMeld(m,True) then Exit;
    end;
    MeldPopupShown:=False;
    hoverMeldCard:=0;
    // Never commit a proposed meld that would empty the hand illegally.
    if FinalMeldConsumesHand and (not FinalMeldWouldAllowGoingOut) then
    begin
      MeldButtonRect.x:=0;
      for n:=1 to MAX do
        if Cards[n].owner=7 then Cards[n].owner:=OWNER_PLAYER;
      playsound('error_f.wav');
      Exit;
    end;
    MeldButtonRect.x:=0;
    if not CommitPendingMelds then
    begin
      playsound('error_f.wav');
      Exit;
    end;
    RecordOpeningPoints(OWNER_PLAYER);
    // Changed 10/30/2026 - Reset the stationary button anchor after melding.
    pendingMeldButtonX:=0;
    pendingMeldButtonY:=0;
    // Changed 10/30/2026 - Clear the completed opening-meld status line.
    sInfo:='';
    if (getcount(OWNER_PLAYER)<1) and HasGoingOutCanastas(OWNER_PLAYER) then
    begin
      PlayerGoingOut:=true;
      PlayerGoesOut;
    end;
    if PlayerOpeningMinimum>15 then
    begin
      PlayerOpeningMinimum:=15; // Reduce the minimum opening meld
      playsound('rote3.wav');
    end
    else playsound('kling.wav');
  end
  else // Added 11/02/2026 - Undo last meld(s) during this turn.
  if (meldUndoCount>0) and
     (x>=display^.w-1005) and (x<display^.w-860) and
     (y>=display^.h-55) and (y<display^.h-19) then
  begin
    UndoLastMeld;
    lockClickConsumed:=true;
  end
  else // Added 10/30/2026 - Activate lock-selection mode.
  if (x>=display^.w-675) and (x<display^.w-530) and
     (y>=display^.h-55) and (y<display^.h-19) and
     GameInProgress and (not PCGoingOut) and
     (not PlayerGoingOut) and (not bDisplayPoints) then
  begin
    lockGroupMode:=not lockGroupMode;
    if lockGroupMode then playsound('group_select.wav');
    // Entering lock selection must not change card ownership or layout.
    // Temporarily hovered cards are restored only when a group is chosen.
    lockClickConsumed:=true;
  end
  else // Added 10/30/2026 - Click an overlapping group to lock/unlock it.
  if lockGroupMode then
  begin
    n:=0;
    for i:=1 to MAX do
      if ((Cards[i].owner=OWNER_PLAYER) or (Cards[i].owner=7)) and
         (x>=Cards[i].Rect.x) and (x<Cards[i].Rect.x+78) and
         (y>=Cards[i].Rect.y) and (y<Cards[i].Rect.y+120) then n:=i;
    if n>0 then begin
      for i:=1 to MAX do
        if Cards[i].owner=7 then Cards[i].owner:=OWNER_PLAYER;
      MeldButtonRect.x:=0;
      hoverMeldCard:=0;
      ToggleLockedHandGroup(n);
      lastHandCardInFront:=0;
      lockGroupMode:=false;
    end else playsound('group_miss.wav');
    lockClickConsumed:=true;
  end
  else // Added 10/30/2026 - Manual Arrange Hand button, above PC button.
  if (x>=display^.w-868) and (x<display^.w-687) and
     (y>=display^.h-55) and (y<display^.h-19) and
     (pendingMeldCount=0) and (GameInProgress) and
     (not PCGoingOut) and (not PlayerGoingOut) and (not bDisplayPoints) then
  begin
    ArrangePlayerHand;
    playsound('arrange_hand.wav');
    drawSDLcards(0,0); // 31.15: immediately show AH's normalized layout.
  end
  else          // Was the Show Computer Melds button clicked?
  if (PCMeldRect.y>0) and (next6slot>601) and (x>PCMeldRect.x) and (x<PCMeldRect.x+PCMeldRect.w) and
     (y>PCMeldRect.y) and (y<PCMeldRect.y+PCMeldRect.h)  then
  begin
    // Selecting PC melds automatically closes the remaining-hand view.
    endHandViewActive:=false;
    stockViewActive:=false;
    hoverPCMeldCard:=0;
    if ShowPCMelds then
    begin
      ShowPCMelds:=FALSE;
      playsound('pc_meld_off.wav');
    end
    else
    begin
      ShowPCMelds:=TRUE;
      playsound('pc_meld_on.wav');
    end;
    ArrangeAndScorePlayerMelds;
    ArrangeAndScorePCMelds(0);
  end
  else
  begin
    MeldButtonRect.x:=0;
    // A pending pass is confirmed only by the PASS button.
    if (PendingPassCard>0) then Exit;



  // Only permit card selection while the round is active.
  // Only permit card selection while the round is active.
  if (PCGoingOut=false) and (PlayerGoingOut=false) and (StockExhausted=FALSE) and (GameInProgress) then
  begin
    if (Linux) then i:=12 else i:=0;
    DraggedCardIndex:=0;
    m:=0;

    for n:=1 to MAX do
    begin
       if Cards[n].owner=7 then Cards[n].owner:=3;// Clear the temporary meld buffer as a precaution

       // Excluded cards (owner=0) must never be mouse targets.
       if (Cards[n].owner<>0) and
          (Cards[n].Rect.x<=x) and (Cards[n].Rect.x+78>=x) and
          (Cards[n].Rect.y<=y) and (Cards[n].Rect.y+120>=y) and
          ((not IsPickupFanCard(n)) or (y<Cards[n].Rect.y+PickupVisibleHeight)) then m:=n;
    end;
    // Hand cards must be hit-tested in their actual visual layer order.
    // Keep the existing lookup for stock/discard and other non-hand targets.
    n:=TopHandCardAt(x,y);
    if n>0 then m:=n;
    TraceStockDraw('mouse down hit-test',m);
    // Validate ownership and pile top before rotating card records.
    // A rejected click must never change stock or discard order.
    if (m<1) or (m>MAX) then Exit;
    if Cards[m].owner=OWNER_STOCK then
    begin
      if TurnDrawCounter>2 then Exit;
      m:=TopStockIndex;
      if (m<1) or (m>MAX) then Exit;
      if not PrepareStockDraw(3-TurnDrawCounter) then Exit;
    end
    else if Cards[m].owner=OWNER_DISCARD then
    begin
      if m<>TopDiscardIndex then Exit;
      PlayerPilePickupPermission:=0;
      if not (PlayerHasTakenTurn and (TurnDrawCounter<3) and (Cards[m].CardCode>40) and
        (Cards[m].CardCode<400) and
        (CheckDiscardPickup(m,OWNER_PLAYER)>=RequiredPickupMatches) and
        ((OpeningState=1) or
         ((CheckDiscardPickup(m,OWNER_PLAYER)+1)*Cards[m].value+
           PendingMeldPoints>=PlayerOpeningMinimum))) then Exit;
      PlayerPilePickupPermission:=1;
      pickupDragOriginalX:=Cards[m].x;
      pickupDragOriginalY:=Cards[m].y;
      ShowDiscardPile:=TRUE;
    end
    else if Cards[m].owner<>OWNER_PLAYER then Exit;
    // Do not rotate the deck or detach a locked card on a simple click.
    if Cards[m].owner=OWNER_PLAYER then begin
      pressedHandCard:=m; pressX:=x; pressY:=y;
    end else StartCardDrag(m);
  end;
  end;
end;

// Finish a drag: attempt melding, adding to melds, discarding,
// taking the discard pile, or drawing from the stock.
PROCEDURE TForm1.mouse_up;
var meldValue:integer;
    pickupTarget,nPickup:integer;
    attachedToLockedGroup:boolean; // Avoid meld processing after group attachment.
    oldGroup,groupAnchorX,groupAnchorY,groupMember,groupCount:integer;
    meldTarget:integer;
    releasedOnGroup:boolean;

  procedure TraceMouseRelease(const stage:string);
  var detail:string; cardOwner,cardType,cardX,cardY:integer;
  begin
    if not TraceMouseDetails then Exit;
    cardOwner:=-1; cardType:=-1; cardX:=-1; cardY:=-1;
    if (DraggedCardIndex>=1) and (DraggedCardIndex<=MAX) then begin
      cardOwner:=Cards[DraggedCardIndex].owner;
      cardType:=Cards[DraggedCardIndex].CardCode;
      cardX:=Cards[DraggedCardIndex].rect.x;
      cardY:=Cards[DraggedCardIndex].rect.y;
    end;









    WriteStr(detail,FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz',Now),
      ' | ',stage,' | card=',DraggedCardIndex,
      ' | owner=',cardOwner,
      ' | type=',cardType,
      ' | x=',cardX,
      ' | y=',cardY,
      ' | turn=',TurnDrawCounter,
      ' | hand=',getcount(OWNER_PLAYER),
      ' | pending=',getcount(7),
      ' | eligible=',BoolToStr(HasGoingOutCanastas(OWNER_PLAYER),True),
      ' | out=',BoolToStr(PlayerGoingOut,True),
      ' | lockClick=',BoolToStr(lockClickConsumed,True));
    SambaWriteDiagnostic('Samba_MouseRelease_Trace.log','TraceMouseRelease',detail);


  end;
begin
  TraceMouseRelease('MOUSE_UP enter');
  // Changed 11/02/2026 - Remember whether this release attached a card.
  // A full redraw is required after sorting; the drag path only painted
  // the moving card, leaving stale card images and missing blue borders.
  attachedToLockedGroup:=false;
  // Added 10/30/2026 - Do not process lock clicks as card drags.
  if lockClickConsumed then begin
    TraceMouseRelease('MOUSE_UP consumed by lock click');
    lockClickConsumed:=false;
    exit;
  end;
  if pressedHandCard<>0 then ResolveHandPress(MyEvent.button.x,MyEvent.button.y,True);
  if (DraggedCardIndex<1) or (DraggedCardIndex>MAX) then Exit;
  // Releasing a drawn card over the stock is not a discard. Give it an
  // accessible hand position even if no mouse-motion event was delivered.
  if (Cards[DraggedCardIndex].owner=OWNER_PLAYER) and
     (((MyEvent.button.x<110) and (MyEvent.button.y<155)) or
      ((Cards[DraggedCardIndex].rect.x<100) and (Cards[DraggedCardIndex].rect.y<60))) then
  begin
    if (Cards[DraggedCardIndex].x<100) and (Cards[DraggedCardIndex].y<155) then begin
      Cards[DraggedCardIndex].x:=10;
      Cards[DraggedCardIndex].y:=190;
    end;
    Cards[DraggedCardIndex].Rect.x:=Cards[DraggedCardIndex].x;
    Cards[DraggedCardIndex].Rect.y:=Cards[DraggedCardIndex].y;
    Inc(handPaintSerial);
    handPaintOrder[DraggedCardIndex]:=handPaintSerial;
    lastHandCardInFront:=DraggedCardIndex;
    DraggedCardIndex:=0;
    AddToMeldRect.x:=0;
    drawSDLcards(0,0);
    Exit;
  end;
  // A rejected early discard must not trigger last-card meld/PASS handling.
  // Keep the required draw phase and its instruction unchanged.
  if (DraggedCardIndex>0) and (Cards[DraggedCardIndex].owner=OWNER_PLAYER) and
     (TurnDrawCounter<3) and (Cards[DraggedCardIndex].rect.y<60) and
     (Cards[DraggedCardIndex].rect.x<200) then
  begin
    // Restore the original hand position; a newly drawn card has not yet
    // acquired one, so move it away from the stock instead.
    if (Cards[DraggedCardIndex].x<100) and (Cards[DraggedCardIndex].y<155) then
    begin
      Cards[DraggedCardIndex].x:=10;
      Cards[DraggedCardIndex].y:=190;
    end;
    Cards[DraggedCardIndex].rect.x:=Cards[DraggedCardIndex].x;
    Cards[DraggedCardIndex].rect.y:=Cards[DraggedCardIndex].y;
    PendingPassCard:=0;
    GoOutMenuVisible:=FALSE;
    if UseGerman then sInfo:=IntToStr(3-TurnDrawCounter)+' Karten ziehen'
    else sInfo:='draw '+IntToStr(3-TurnDrawCounter)+' cards';
    playsound('error_f.wav');
    DraggedCardIndex:=0;
    drawSDLcards(0,0);
    Exit;
  end;
  // v32.4: Only a manually moved hand card receives persistent foreground
  // priority. Stock draws keep their original placement and paint behavior.
  if (DraggedCardIndex>0) and (Cards[DraggedCardIndex].owner=OWNER_PLAYER) then
  begin
    lastHandCardInFront:=DraggedCardIndex;
    Inc(handPaintSerial);
    handPaintOrder[DraggedCardIndex]:=handPaintSerial;
  end;
  //drawSDLcards(0,0);
  Cards[DraggedCardIndex].x:=Cards[DraggedCardIndex].rect.x;
  Cards[DraggedCardIndex].y:=Cards[DraggedCardIndex].rect.y;

  ShowRedThree:=FALSE;
  AddToMeldRect.x:=0;

  if Cards[DraggedCardIndex].owner=3 then   // The human player moved a card from their hand
  begin
    //Cards[DraggedCardIndex].front.BringToFront;   // Move or arrange the card

    MeldButtonRect.x:=0;
    hoverMeldCard:=0;
    MeldPopupShown:=FALSE;

    // Changed 11/02/2026 - First resolve whether the released card joins
    // a locked hand group. CheckPlayerMeld can temporarily change hand-card
    // ownership to 7; TryAddPlayerCard can move cards into a table meld.
    // Neither operation should run after a successful locked-group drop.
    attachedToLockedGroup:=false;
    if (Cards[DraggedCardIndex].owner=OWNER_PLAYER) and
       (lockedGroupId[DraggedCardIndex]=0) then
    begin
      AttachDroppedCardToLockedGroup(DraggedCardIndex);
      attachedToLockedGroup:=(lockedGroupId[DraggedCardIndex]<>0);
    end;

    // A locked hand group reflows whenever a card is moved.  Dropping
    // outside its remaining members releases that card from the group;
    // dropping back into the group restores its sorted vertical stack.
    if (Cards[DraggedCardIndex].owner=OWNER_PLAYER) and
       (lockedGroupId[DraggedCardIndex]<>0) and (not attachedToLockedGroup) then
    begin
      oldGroup:=lockedGroupId[DraggedCardIndex];
      groupAnchorX:=MaxInt; groupAnchorY:=MaxInt; groupCount:=0;
      releasedOnGroup:=false;
      for groupMember:=1 to MAX do
        if (groupMember<>DraggedCardIndex) and
           (Cards[groupMember].owner=OWNER_PLAYER) and
           (lockedGroupId[groupMember]=oldGroup) then
        begin
          Inc(groupCount);
          if Cards[groupMember].Rect.x<groupAnchorX then
            groupAnchorX:=Cards[groupMember].Rect.x;
          if Cards[groupMember].Rect.y<groupAnchorY then
            groupAnchorY:=Cards[groupMember].Rect.y;
          if (MyEvent.button.x>=Cards[groupMember].Rect.x) and
             (MyEvent.button.x<Cards[groupMember].Rect.x+78) and
             (MyEvent.button.y>=Cards[groupMember].Rect.y) and
             (MyEvent.button.y<Cards[groupMember].Rect.y+120) then
            releasedOnGroup:=true;
        end;
      if (groupCount>0) and (not releasedOnGroup) then
      begin
        lockedGroupId[DraggedCardIndex]:=0;
        lockedHandCard[DraggedCardIndex]:=false;
        SortLockedGroup(oldGroup,groupAnchorX,groupAnchorY);
      end
      else if groupCount>0 then
      begin
        // Exclude the dragged card's displaced position from the
        // orientation calculation before restoring the group.
        Cards[DraggedCardIndex].x:=groupAnchorX;
        Cards[DraggedCardIndex].y:=groupAnchorY;
        Cards[DraggedCardIndex].Rect.x:=groupAnchorX;
        Cards[DraggedCardIndex].Rect.y:=groupAnchorY;
        SortLockedGroup(oldGroup,groupAnchorX,groupAnchorY);
        attachedToLockedGroup:=true;
      end;
    end;

    if not attachedToLockedGroup then
    begin
      // Resolve the actual meld destination in TryAddPlayerCard before deciding
      // whether a final-card addition is legal. A nearby card from another
      // overlapping meld must not veto a valid Joker addition.
      meldTarget:=0;
      if (TurnDrawCounter=3) and (getcount(OWNER_PLAYER)=1) and
         (not HasGoingOutCanastas(OWNER_PLAYER)) then
        for meldTarget:=1 to MAX do
          if (Cards[meldTarget].owner>500) and (Cards[meldTarget].owner<600) and
             (Abs(Cards[DraggedCardIndex].rect.x-Cards[meldTarget].rect.x)<78) and
             (Abs(Cards[DraggedCardIndex].rect.y-Cards[meldTarget].rect.y)<120) then
            Break;
      // An existing-meld addition with the final wild card must be tested
      // against the destination meld first. CheckPlayerMeld is for forming a
      // new meld and temporarily changes card ownership to 7.
      if (TurnDrawCounter=3) and (getcount(OWNER_PLAYER)=1) and
         (Cards[DraggedCardIndex].CardCode>400) then
        meldValue:=-1
      else
        meldValue:=CheckPlayerMeld(DraggedCardIndex);
      if (meldValue>0) and
         (meldValue+PendingMeldPoints>=PlayerOpeningMinimum) and (iRound>0) and PlayerHasTakenTurn then
      begin
        MeldButtonRect.x:=Cards[DraggedCardIndex].rect.x;
        MeldButtonRect.y:=Cards[DraggedCardIndex].rect.y-55;
        MeldPopupShown:=TRUE;
        hoverMeldCard:=DraggedCardIndex;
      end;
      if not TryAddPlayerCard then
      begin
        if (TurnDrawCounter=3) and (getcount(OWNER_PLAYER)=1) and
           (not HasGoingOutCanastas(OWNER_PLAYER)) and
           (meldTarget>=1) and (meldTarget<=MAX) then
        begin
          Cards[DraggedCardIndex].y:=210;
          ArrangeAndScorePlayerMelds;
          PendingPassCard:=-1;
          GoOutMenuVisible:=TRUE;
          sInfo:='Last card cannot be melded. Click PASS to end your turn.';
          playsound('error_f.wav');
        end;
      end;
    end;
    TraceMouseRelease('AFTER meld checks');

    //-------------------------------------------------------------------------------------------

    if (OnlyBlackThreesLeft(OWNER_PLAYER)) and       // Player now holds only black threes
       (PlayerHasPureAndMixed) and
       (MeldPopupShown=FALSE) then
    begin
        GoOutRect.x:=152;
        GoOutRect.y:=156;       // Show the Go Out button
        PlayerHasOnlyBlackThrees:=TRUE;
    end;

              // After melding, check whether the player's hand is empty (eligibility requires review)
    // TODO (rules): Empty-hand detection here does not explicitly
    // verify the two-completed-canasta requirement.
    // TODO (rules): Empty-hand detection here does not explicitly
    // verify the two-completed-canasta requirement.
    if (getcount(3)=0) and (getcount(7)=0) and
       HasGoingOutCanastas(OWNER_PLAYER) then
    begin
      PlayerGoingOut:=true; // Player goes out
      PlayerGoesOut;
    end;
    //-----------------------------------------------------------------------------------------

                                 // Place a red three
    if (Cards[DraggedCardIndex].owner=OWNER_PLAYER) and (Cards[DraggedCardIndex].rect.y>Form1.height-240) and
       (Cards[DraggedCardIndex].CardCode<33) then
    begin
      Cards[DraggedCardIndex].owner:=500;
      ArrangeAndScorePlayerMelds;
      TurnDrawCounter:=TurnDrawCounter-1;
      if (UseGerman) then sInfo:=inttostr(3-TurnDrawCounter)+' karten ziehen'
                             else sInfo:='draw '+inttostr(3-TurnDrawCounter)+' cards';
      ShowRedThree:=false;
      ShowStockPile:=TRUE;
      ShowDiscardPile:=FALSE;
    end;

                        // Do not drop a card too high before the discard phase
    if (Cards[DraggedCardIndex].owner=OWNER_PLAYER) and (Cards[DraggedCardIndex].rect.y<175) and
       (TurnDrawCounter<>3) then
    begin
      Cards[DraggedCardIndex].y:=210;
      playsound('error_f.wav');
    end;
                                    // Discard a card
    if (Cards[DraggedCardIndex].owner=OWNER_PLAYER) and (Cards[DraggedCardIndex].rect.y<60) and
       (Cards[DraggedCardIndex].rect.x<200) and
       (MyEvent.button.x>=110) and (MyEvent.button.x<240) and
       (MyEvent.button.y<155) and
       (TurnDrawCounter=3) and (PlayerGoingOut=false) then
    begin
      if (Cards[DraggedCardIndex].CardCode=31) or (Cards[DraggedCardIndex].CardCode=32) then
      begin
        Cards[DraggedCardIndex].y:=210;
        playsound('error_f.wav');
      end else begin
        TraceMouseRelease('BEFORE spielerwirftkarteab');
        PlayerDiscardsCard(DraggedCardIndex);
        TraceMouseRelease('AFTER spielerwirftkarteab');
      end;
    end;
  end // The player's own card was moved
  else                                   // Or check whether the discard pile is being taken
    if  (Cards[DraggedCardIndex].owner=2) and (PlayerPilePickupPermission>0) then
    begin
      // A pickup is committed ONLY when released on a matching hand card.
      // Releasing near the discard pile or elsewhere cancels the drag.
      pickupTarget:=0;
      for nPickup:=1 to MAX do
        if (Cards[nPickup].owner=OWNER_PLAYER) and
           (not lockedHandCard[nPickup]) and
           (pendingMeldGroup[nPickup]=0) and
           (CompareCardCodes(Cards[nPickup].CardCode,Cards[DraggedCardIndex].CardCode)<9) and
           (MyEvent.button.x>=Cards[nPickup].rect.x) and
           (MyEvent.button.x<=Cards[nPickup].rect.x+78) and
           (MyEvent.button.y>=Cards[nPickup].rect.y) and
           (MyEvent.button.y<=Cards[nPickup].rect.y+120) then
          pickupTarget:=nPickup;
      if pickupTarget>0 then
        PlayerPicksUpDiscardPile(DraggedCardIndex)
      else
      begin
        Cards[DraggedCardIndex].x:=pickupDragOriginalX;
        Cards[DraggedCardIndex].y:=pickupDragOriginalY;
        Cards[DraggedCardIndex].rect.x:=pickupDragOriginalX;
        Cards[DraggedCardIndex].rect.y:=pickupDragOriginalY;
        PlayerPilePickupPermission:=0;
        ShowDiscardPile:=FALSE;
        sInfo:='Discard pickup canceled';
        drawSDLcards(0,0);
      end;

    end                           // Take the discard pile
  else
  begin                         // The card was taken from the stock
    if (Cards[DraggedCardIndex].rect.y>80) and (Cards[DraggedCardIndex].owner=1) and (TurnDrawCounter<3) then
    begin
      if PrepareStockDraw(3-TurnDrawCounter) then
      begin
        TraceStockDraw('release selected',DraggedCardIndex);
        if Cards[DraggedCardIndex].owner<>OWNER_STOCK then DraggedCardIndex:=TopStockIndex;
        TraceStockDraw('release resolved',DraggedCardIndex);
        if DraggedCardIndex>0 then PlayerDrawsCard(DraggedCardIndex);
      end;
      drawSDLcards(0,0);
    end;
  end;
  // CheckPlayerMeld also stages valid groups below the opening minimum.
  // Always release that temporary selection. OfferHandMeld checks eligibility
  // again without committing cards or disturbing pending group membership.
  if (DraggedCardIndex>0) and (Cards[DraggedCardIndex].owner=OWNER_PLAYER_BUFFER) then begin
    for nPickup:=1 to MAX do
      if Cards[nPickup].owner=OWNER_PLAYER_BUFFER then begin
        Cards[nPickup].owner:=OWNER_PLAYER;
        Cards[nPickup].SequenceFlag:=0;
      end;
    hoverMeldCard:=0;
    MeldPopupShown:=False;
    MeldButtonRect.x:=0;
    nPickup:=DraggedCardIndex;
    DraggedCardIndex:=0;
    OfferHandMeld(nPickup,False);
  end;
  DraggedCardIndex:=0;
  layerDiagStage:='DRAG_RELEASE card='+IntToStr(DraggedCardIndex);
  // 31.22: after stock-to-hand conversion, render with no active drag.
  // The previous redraw excluded the newly drawn card while DraggedCardIndex
  // still held its index, which made the first stock draw appear behind.
  drawSDLcards(0,0);
  // Fixed 11/02/2026 - Repaint the whole table after an attached card
  // changes positions. A single-card drag repaint cannot erase the old
  // card locations or show all locked-group outlines correctly.
  if attachedToLockedGroup then drawSDLcards(0,0);

end;

// Changed 10/30/2026 - Recheck the opening meld as the mouse hovers over a group.
// The pending total includes only right-clicked groups; the hovered group is temporary.
// Move the dragged card or fan out computer melds on hover.

PROCEDURE TForm1.mouse_move;
var x,y,n,k,hit,points,topCard:integer;

// Stage 16 diagnostic only: append to a log outside Messages.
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


BEGIN
  x:=MyEvent.motion.x;
  y:=MyEvent.motion.y;
  // Lock selection must not trigger hover-meld ownership changes.
  if lockGroupMode then Exit;
  if pressedHandCard<>0 then begin
    ResolveHandPress(x,y,False);
    if pressedHandCard<>0 then Exit;
  end;

    if DraggedCardIndex>0 then
    begin
       oldy:=y;
       oldx:=x;
       // 31.14: one complete frame for every motion. The former incremental
       // blit competed with the normal frame redraw, causing face/back flicker.
       Cards[DraggedCardIndex].Rect.x:=x-38;
       Cards[DraggedCardIndex].Rect.y:=y-60;
       drawSDLcards(0,DraggedCardIndex);
    end
    else
    begin
      hit:=previewCard;
      UpdateHandPreview(x,y);
      if hit<>previewCard then drawSDLcards(0,0);
      if (ShowPCMelds) then
      begin
        if hoverPlayerMeldCard<>0 then
        begin
          hoverPlayerMeldCard:=0;
          ArrangeAndScorePlayerMelds;
        end;
        // Hit-test the actual painted Samba rectangle (78 x 175), not
        // only the stored rectangles of the seven overlapping cards.
        // A normal completed canasta continues to use its own card bounds.
        hit:=0;
        for n:=1 to MAX do
          if (Cards[n].owner>=600) and (getcount(Cards[n].owner)>=7) and
             (x>=Cards[n].Rect.x) and (x<Cards[n].Rect.x+Cards[n].Rect.w) and
             (y>=Cards[n].Rect.y) and (y<Cards[n].Rect.y+Cards[n].Rect.h) then
            hit:=n;
        for n:=600 to next6slot do
          if getcount(n)>=7 then
          begin
            topCard:=0; points:=0;
            for k:=1 to MAX do
              if Cards[k].owner=n then
              begin
                if Cards[k].SequenceFlag=1 then points:=1;
                if (topCard=0) or (Cards[k].CardCode>Cards[topCard].CardCode) then
                  topCard:=k;
              end;
            if (points=1) and (topCard>0) and
               ((hoverPCMeldCard=0) or
                (Cards[hoverPCMeldCard].owner<>n)) and
               (x>=Cards[topCard].Rect.x) and
               (x<Cards[topCard].Rect.x+78) and
               (y>=Cards[topCard].Rect.y) and
               (y<Cards[topCard].Rect.y+175) then
              hit:=topCard;
          end;
        // Keep the selected fan stable when it expands leftward, or when
        // the pointer is on the lower endpoint of its collapsed Samba.
        if (hoverPCMeldCard>0) and (hoverPCMeldCard<=MAX) and
           (Cards[hoverPCMeldCard].owner>=600) then
        begin
          if (PCFanAnchorRect.w>0) and
             (x>=PCFanAnchorRect.x) and (x<PCFanAnchorRect.x+PCFanAnchorRect.w) and
             (y>=PCFanAnchorRect.y) and (y<PCFanAnchorRect.y+PCFanAnchorRect.h) then
            hit:=hoverPCMeldCard;
          for n:=1 to MAX do
            if (Cards[n].owner=Cards[hoverPCMeldCard].owner) and
               (x>=Cards[n].Rect.x) and (x<Cards[n].Rect.x+78) and
               (y>=Cards[n].Rect.y) and (y<Cards[n].Rect.y+120) then
              hit:=hoverPCMeldCard;
        end;
        if (hit>0) and (hoverPCMeldCard>0) and
           (Cards[hit].owner=Cards[hoverPCMeldCard].owner) then
          hit:=hoverPCMeldCard;
        if hit<>hoverPCMeldCard then
        begin
          TracePCStack16('HOVER CHANGE before hit='+IntToStr(hit),x,y,hoverPCMeldCard);
          hoverPCMeldCard:=hit;
          ArrangeAndScorePCMelds(hit);
          TracePCStack16('HOVER AFTER LAYOUT',x,y,hoverPCMeldCard);
          drawSDLcards(0,0);
        end;
      end
      else
      begin
        // 31.31: player completed canasta expansion; visual-only.
        // Re-layout only when the hovered meld changes, to avoid repeated
        // sound/scoring paths and preserve normal mouse interactions.
        hit:=0;
        for n:=1 to MAX do
          if (Cards[n].owner>=500) and (Cards[n].owner<600) and
             (getcount(Cards[n].owner)>=7) and
             (x>=Cards[n].x) and (x<Cards[n].x+Cards[n].Rect.w) and
             (y>=Cards[n].y) and (y<Cards[n].y+Cards[n].Rect.h) then
            hit:=n;
        if hit<>hoverPlayerMeldCard then
        begin
          hoverPlayerMeldCard:=hit;
          ArrangeAndScorePlayerMelds(hit);
          ArrangeAndScorePCMelds(0);
          drawSDLcards(0,0);
        end;
      end;
    end;
END;

// Dispatch SDL mouse/keyboard events in the main event loop.
// Small camera control in the otherwise unused footer. Capture the SDL
// game frame itself, not the desktop, and leave the game state untouched.
procedure TForm1.DrawScreenshotButton;
var r:TSDL_Rect; ink,fill,edge:UInt32; y:integer;
  procedure Paint(x,py,w,h:integer; c:UInt32);
  begin
    r.x:=x; r.y:=py; r.w:=w; r.h:=h;
    SDL_FillRect(Display,@r,c);
  end;
begin
  if Display=nil then Exit;
  y:=Display^.h-18;
  ink:=SDL_MapRGB(Display^.format,235,235,235);
  edge:=SDL_MapRGB(Display^.format,255,204,40);
  fill:=SDL_MapRGB(Display^.format,20,55,38);
  if GetTickCount64<ScreenshotStatusUntil then begin
    if ScreenshotStatus=1 then fill:=SDL_MapRGB(Display^.format,25,130,55);
    if ScreenshotStatus=-1 then fill:=SDL_MapRGB(Display^.format,155,25,25);
  end;
  Paint(8,y,42,16,edge);
  Paint(9,y+1,40,14,fill);
  // Pixel-art camera: body, raised viewfinder and contrasting lens.
  Paint(20,y+5,18,9,ink);
  Paint(24,y+2,7,3,ink);
  Paint(25,y+6,8,7,fill);
  Paint(27,y+8,4,3,ink);
end;

function TForm1.HandleScreenshotEvent(const Event:TSDL_Event):boolean;
begin
  Result:=false;
  if Display=nil then Exit;
  if Event.type_=SDL_MOUSEBUTTONDOWN then begin
    if (Event.button.button<>SDL_BUTTON_LEFT) or
       (Event.button.x<8) or (Event.button.x>=50) or
       (Event.button.y<Display^.h-18) or (Event.button.y>=Display^.h-2) then Exit;
    if (DraggedCardIndex>=1) and (DraggedCardIndex<=MAX) then Exit;
  end else if Event.type_=SDL_KEYDOWN then begin
    if Event.key.keysym.sym<>SDLK_F12 then Exit;
  end else Exit;
  Result:=true;
  ScreenshotRequested:=true;
  // Finish drawing all overlays before saving, while the back buffer
  // is valid. Do not wait for a later turn or the next stock draw.
  drawSDLcards(0,0);
end;

procedure TForm1.SaveScreenImage;
var folder,baseName,pngName,bmpName,msg:string;
    suffix:integer; rw:PSDL_RWops; bmp:TBitmap; png:TPortableNetworkGraphic;
begin
  ScreenshotRequested:=false;
  ScreenshotStatus:=-1;
  pngName:=''; bmpName:=''; bmp:=nil; png:=nil;
  try
    try
      folder:=GetEnvironmentVariable('LOCALAPPDATA');
      if folder='' then folder:=GetAppConfigDir(False)
      else folder:=IncludeTrailingPathDelimiter(folder)+'Samba';
      folder:=IncludeTrailingPathDelimiter(folder)+'Screenshots';
      if not ForceDirectories(folder) then
        raise Exception.Create('Cannot create screenshot folder: '+folder);
      baseName:=IncludeTrailingPathDelimiter(folder)+SambaFileStem('screen',Now,StockPileCount);
      pngName:=baseName+'.png'; bmpName:=baseName+'.tmp.bmp';
      suffix:=0;
      while FileExists(pngName) or FileExists(bmpName) do begin
        Inc(suffix);
        pngName:=baseName+'-'+IntToStr(suffix)+'.png';
        bmpName:=baseName+'-'+IntToStr(suffix)+'.tmp.bmp';
      end;
      // SDL 1.2 saves BMP. Lazarus converts it to a lossless PNG.
      // SDL_SaveBMP_RW closes the stream even if the save fails.
      rw:=SDL_RWFromFile(PChar(bmpName),'wb');
      if rw=nil then raise Exception.Create('Cannot open temporary screenshot');
      if SDL_SaveBMP_RW(Display,rw,1)<>0 then
        raise Exception.Create('Cannot capture game image: '+string(SDL_GetError));
      bmp:=TBitmap.Create;
      bmp.LoadFromFile(bmpName);
      png:=TPortableNetworkGraphic.Create;
      png.Assign(bmp);
      png.SaveToFile(pngName);
      ScreenshotStatus:=1;
      msg:='Screenshot saved: '+pngName;
    except
      on E:Exception do begin
        if (pngName<>'') and FileExists(pngName) then DeleteFile(pngName);
        msg:='Screenshot failed: '+E.Message;
      end;
    end;
  finally
    png.Free;
    bmp.Free;
    if (bmpName<>'') and FileExists(bmpName) then DeleteFile(bmpName);
    ScreenshotStatusUntil:=GetTickCount64+2000;
  end;
  // History explains success/failure without an SDL-blocking dialog.
  try
    RecordMessageHistory(msg);
  except
    // Screenshot feedback must never interrupt the hand.
  end;
end;

procedure TForm1.sdlevents;
var
    n,iMeldHit:integer;
    exitPhase:string;
begin
  if PlaySessionActive then Exit;
  PlaySessionActive:=True;
  exitPhase:='event loop';
  try
  try
  MessageHistoryOpenAfterExit:=False;
  pcHandInspectActive:=False;
  pcHandInspectOffset:=0;
  pressedHandCard:=0; ClearHandPreview;
  PlayLoopRunning:=true;
  TurnSavePending:=True;
  {$IFDEF WINDOWS}if not bFullScreen then SambaRestorePlayWindowPosition(SambaPlayWindow);{$ENDIF}
  repeat
    movecards;
    // With no stock card to click, resolve recycling/exhaustion at the draw boundary.
    // PrepareStockDraw keeps the top discard and ends the hand only if needed.
    if GameInProgress and (not StockExhausted) and
       (not PlayerGoingOut) and (not PCGoingOut) and
       (TurnDrawCounter>=1) and (TurnDrawCounter<=2) and (getcount(OWNER_STOCK)=0) then
      PrepareStockDraw(3-TurnDrawCounter);
    if (MessageHistoryForm<>nil) and MessageHistoryForm.Visible then Application.ProcessMessages;
    // Dispatch all pending input events before the next redraw.
    // Dispatch all pending input events before the next redraw.
    while PlayLoopRunning do
    begin
      // The previous input handler has released temporary cards and finished PC play.
      CheckpointPlayerTurn;
      if SDL_PollEvent(@MyEvent)<=0 then Break;
      if HandleScreenshotEvent(MyEvent) then begin
        if MyEvent.type_=SDL_MOUSEBUTTONDOWN then lockClickConsumed:=true;
        Continue;
      end;

      // Added 10/30/2026 - Handle the window close X (SDL 1.2 quit event = 12).
      if MyEvent.type_=12 then begin PlayLoopRunning:=false; Break; end;
      if MyEvent.type_=SDL_MOUSEMOTION then mouse_move;
      if MyEvent.type_=SDL_MOUSEBUTTONDOWN then begin
        pressedHandCard:=0;
        if (MyEvent.button.button<>SDL_BUTTON_LEFT) or
           not OnMeldButton(MyEvent.button.x,MyEvent.button.y) then ClearHandPreview;
        if MyEvent.button.button=SDL_BUTTON_RIGHT then begin
          // Added 10/30/2026 - Right-click selects or cancels a held opening group.
          { Right-click selects a group without starting a drag. }
          for iMeldHit:=1 to MAX do
            if Cards[iMeldHit].owner=7 then Cards[iMeldHit].owner:=OWNER_PLAYER;
            n:=TopHandCardAt(MyEvent.button.x,MyEvent.button.y);
          if n>0 then begin
            // Added 10/30/2026 - Remember a stationary button location
            // from the first selected group, not the changing hover card.
            if pendingMeldCount=0 then begin
              pendingMeldButtonX:=Cards[n].rect.x;
              pendingMeldButtonY:=Cards[n].rect.y-55;
              if pendingMeldButtonX<1 then pendingMeldButtonX:=1;
              if pendingMeldButtonY<1 then pendingMeldButtonY:=1;
            end;
            TogglePendingMeld(n);
            MeldButtonRect.x:=0;
            hoverMeldCard:=0;
            if pendingMeldCount=0 then begin
              pendingMeldButtonX:=0;
              pendingMeldButtonY:=0;
            end;
            if (PendingMeldPoints>=PlayerOpeningMinimum) and (iRound>0) and PlayerHasTakenTurn then begin
              MeldButtonRect.x:=pendingMeldButtonX;
              MeldButtonRect.y:=pendingMeldButtonY;
            end;
          end;
        end else if MyEvent.button.button=SDL_BUTTON_LEFT then begin
          if HandlePickupPageClick(MyEvent.button.x,MyEvent.button.y) then
            lockClickConsumed:=true
          else
          // Final-score Messages control uses the same rectangle as drawing.
          if (PCGoingOut or PlayerGoingOut or StockExhausted or bDisplayPoints) and
             (not endHandReviewActive) and
             HistoryNeedsOpening and
             (MyEvent.button.x>=392) and
             (MyEvent.button.x<576) and
             (MyEvent.button.y>=display^.h-55) and
             (MyEvent.button.y<display^.h-19) then
          begin
            if bFullScreen then begin
              MessageHistoryOpenAfterExit:=True;
              PlayLoopRunning:=False;
            end else OpenMessageHistory;
            lockClickConsumed:=true;
          end
          else
          // Stock exhaustion requires a deliberate End Hand confirmation.
          if stockEndAwaitingConfirm and
             (MyEvent.button.y>=display^.h-55) and
             (MyEvent.button.y<display^.h-19) and
             (MyEvent.button.x>=580) and
             (MyEvent.button.x<764) then
          begin
            stockEndAwaitingConfirm:=FALSE;
            PlayerGoesOut;
          end
          else
          // Added 10/30/2026 - Clickable end-of-round choices.
          // Use the same actions as the existing W and Escape keys.
          if (not stockEndAwaitingConfirm) and
             (PCGoingOut or PlayerGoingOut or StockExhausted or bDisplayPoints) and
             (MyEvent.button.y>=342) and (MyEvent.button.y<378) and
             (MyEvent.button.x>=display^.w div 4+75) and
             (MyEvent.button.x<display^.w div 4+215) and
             (not PlayerWinsGame) and (not PCWinsGame) then
            ContinueGame
          else if (not stockEndAwaitingConfirm) and
             (PCGoingOut or PlayerGoingOut or StockExhausted or bDisplayPoints) and
             (MyEvent.button.y>=342) and (MyEvent.button.y<378) and
             (((PlayerWinsGame or PCWinsGame) and
               (MyEvent.button.x>=display^.w div 4+155) and
               (MyEvent.button.x<display^.w div 4+295)) or
              ((not PlayerWinsGame) and (not PCWinsGame) and
               (MyEvent.button.x>=display^.w div 4+235) and
               (MyEvent.button.x<display^.w div 4+375))) then
            PlayLoopRunning:=false
          // Added 11/03/2026 - Always-visible Exit Game control.
          // Return to the setup screen without destroying the in-memory round;
          // Resume on that screen continues the same round in this session.
          else if GameInProgress and
                  (MyEvent.button.x>=display^.w-170) and
                  (MyEvent.button.x<display^.w-10) and
                  (MyEvent.button.y>=display^.h-55) and
                  (MyEvent.button.y<display^.h-19) then
          begin
            // The shared exit cleanup restores the player meld view once.
            PlayLoopRunning:=false;
            lockClickConsumed:=true;
          end
          // Test 8: bottom toolbar actions. Keep their click zones away from cards.
          else if GameInProgress and (not PCGoingOut) and
                  (not PlayerGoingOut) and (not bDisplayPoints) and
                  (meldUndoCount>0) and
                  (MyEvent.button.x>=display^.w-1005) and
                  (MyEvent.button.x<display^.w-860) and
                  (MyEvent.button.y>=display^.h-55) and
                  (MyEvent.button.y<display^.h-19) then
          begin
            UndoLastMeld;
            lockClickConsumed:=true;
          end
          else if GameInProgress and (not PCGoingOut) and
                  (not PlayerGoingOut) and (not bDisplayPoints) and
                  (meldUndoCount=0) and
                  HistoryNeedsOpening and
                  (MyEvent.button.x>=display^.w-1005) and
                  (MyEvent.button.x<display^.w-860) and
                  (MyEvent.button.y>=display^.h-55) and
                  (MyEvent.button.y<display^.h-19) then
          begin
            if bFullScreen then
            begin
              MessageHistoryOpenAfterExit:=True;
              PlayLoopRunning:=False;
            end
            else OpenMessageHistory;
            lockClickConsumed:=true;
          end
          else if GameInProgress and (not PCGoingOut) and
                  (not PlayerGoingOut) and (not bDisplayPoints) and
                  (pendingMeldCount=0) and
                  (MyEvent.button.x>=display^.w-868) and
                  (MyEvent.button.x<display^.w-687) and
                  (MyEvent.button.y>=display^.h-55) and
                  (MyEvent.button.y<display^.h-19) then
          begin
            ArrangePlayerHand;
            playsound('arrange_hand.wav');
            lockClickConsumed:=true;
          end
          // Changed 11/02/2026 - One authoritative mouse-only lock handler.
          // Use button coordinates from THIS click, not the motion union.
          // Consume both press and release so this cannot become a drag.
          else if GameInProgress and (not PCGoingOut) and
                  (not PlayerGoingOut) and (not bDisplayPoints) and
                  (MyEvent.button.x>=display^.w-675) and
                  (MyEvent.button.x<display^.w-530) and
                  (MyEvent.button.y>=display^.h-55) and
                  (MyEvent.button.y<display^.h-19) then
          begin
            lockGroupMode:=not lockGroupMode;
            if lockGroupMode then playsound('group_select.wav');
            // Do not alter ownership or card positions on entering lock mode.
            // Include temporary hover cards in the subsequent hit test.
            lockClickConsumed:=true;
          end
          else if lockGroupMode then
          begin
            // Select the visually topmost card under the click. A card
            // can be partially covered, so inspect every exposed rectangle.
            n:=TopHandCardAt(MyEvent.button.x,MyEvent.button.y);
            if n>0 then begin
              for iMeldHit:=1 to MAX do
                if Cards[iMeldHit].owner=7 then
                  Cards[iMeldHit].owner:=OWNER_PLAYER;
              MeldButtonRect.x:=0;
              hoverMeldCard:=0;
              ToggleLockedHandGroup(n);
              lockGroupMode:=false;
            end else begin
              // Stay in Click Group mode so the user can try another card.
              // Do not silently exit the mode on a missed click.
              sInfo:='Click a card in the hand to lock its group';
              playsound('group_miss.wav');
            end;
            lockClickConsumed:=true;
          end
          else mouse_down;
        end;
      end;
      if (MyEvent.type_=SDL_MOUSEBUTTONUP) and
         (MyEvent.button.button=SDL_BUTTON_LEFT) then mouse_up;
      if MyEvent.type_=SDL_KeyDown then ClearHandPreview;
      if MyEvent.type_= SDL_KeyDown then // The trailing underscore avoids Pascal's reserved word type
      begin
        if MyEvent.key.keysym.sym = SDLK_ESCAPE then PlayLoopRunning:=false;
        //if MyEvent.key.keysym.sym = SDLK_d then bDisplayPoints:=not bDisplayPoints;
        if MyEvent.key.keysym.sym = SDLK_w then ContinueGame;
        if MyEvent.key.keysym.sym = SDLK_h then OpenPlayerGuide;
        if MyEvent.key.keysym.sym = SDLK_F1 then OpenPlayerGuide;
        // F7 reveals a read-only, suit/rank-sorted PC hand. Paging changes
        // only the inspection offset; never card records or gameplay layout.
        if MyEvent.key.keysym.sym = SDLK_F7 then
        begin
          pcHandInspectActive:=not pcHandInspectActive;
          pcHandInspectOffset:=0;
        end;
        if pcHandInspectActive then
        begin
          if MyEvent.key.keysym.sym = SDLK_LEFT then
          begin
            Dec(pcHandInspectOffset,6);
            if pcHandInspectOffset<0 then pcHandInspectOffset:=0;
          end
          else if MyEvent.key.keysym.sym = SDLK_RIGHT then
            Inc(pcHandInspectOffset,6)
          else if MyEvent.key.keysym.sym = SDLK_HOME then
            pcHandInspectOffset:=0
          else if MyEvent.key.keysym.sym = SDLK_END then
            pcHandInspectOffset:=MAX;
        end;
        // F9 tests the normal refill/limit decision without losing stock cards.
        if (MyEvent.key.keysym.sym = SDLK_F9) and GameInProgress and
           (not StockExhausted) and (not PlayerGoingOut) and
           (not PCGoingOut) then
        begin
          RecordMessageHistory('F9 diagnostic - simulated stock exhaustion');
          PrepareStockDraw(2,TRUE);
        end;

        if MyEvent.key.keysym.sym = SDLK_SPACE then
        begin
         for n:=1 to max do
         begin
           if Cards[n].owner=OWNER_DISCARD then PositionDiscard(n);
           if (Cards[n].owner=600) then
           begin
                Cards[n].Rect.x:=120;
                Cards[n].REct.y:=500;
           end;
         end;
        end;
      end;
    end;
    SDL_Delay(5);
  until PlayLoopRunning=false;


  // Stop input before releasing video/audio resources; record each exit
  // boundary if an intermittent failure needs to be located later.
  DraggedCardIndex:=0;
  lockClickConsumed:=False;
  exitPhase:='save history geometry';
  SambaWriteDiagnostic('Samba_Play_Exit.log','sdlevents',DateTimeToStr(Now)+' '+exitPhase);
  // Full screen keeps the pre-play position until the desktop settles.
  SaveMessageHistoryGeometry;
  exitPhase:='restore player meld view';
  SambaWriteDiagnostic('Samba_Play_Exit.log','sdlevents',DateTimeToStr(Now)+' '+exitPhase);
  // Covers Escape and end-of-round Exit Hand as well as toolbar exit.
  if ShowPCMelds then begin
    ShowPCMelds:=false;
    ArrangeAndScorePlayerMelds;
    ArrangeAndScorePCMelds(0);
  end;
  exitPhase:='save play window position';
  SambaWriteDiagnostic('Samba_Play_Exit.log','sdlevents',DateTimeToStr(Now)+' '+exitPhase);
  {$IFDEF WINDOWS}SambaSavePlayWindowPosition(SambaPlayWindow,bFullScreen);{$ENDIF}
  exitPhase:='release audio chunks';
  SambaWriteDiagnostic('Samba_Play_Exit.log','sdlevents',DateTimeToStr(Now)+' '+exitPhase);
  if AudioReady then
  begin
    for n:=0 to 7 do
      if SoundChunks[n]<>nil then
      begin
        MIX_HALTCHANNEL(n);
        MIX_FREECHUNK(SoundChunks[n]);
        SoundChunks[n]:=nil;
      end;
  end;
  TraceSoundFailure('Play exit: channels cleared; mixer retained; ready='+IntToStr(Ord(AudioReady)),False);
  exitPhase:='close SDL video';
  SambaWriteDiagnostic('Samba_Play_Exit.log','sdlevents',DateTimeToStr(Now)+' '+exitPhase);
  SDL_QuitSubSystem(SDL_INIT_VIDEO);
  Display:=nil;
  exitPhase:='finish diagnostics';
  SambaWriteDiagnostic('Samba_Play_Exit.log','sdlevents',DateTimeToStr(Now)+' '+exitPhase);
  if MessageHistoryOpenAfterExit then
  begin
    MessageHistoryOpenAfterExit:=False;
    OpenMessageHistory;
  end;
  SambaWriteDiagnostic('Samba_Play_Exit.log','sdlevents',DateTimeToStr(Now)+' returned to Start');
  except
    on E:Exception do begin
      SambaWriteDiagnostic('Samba_Play_Exit.log','sdlevents',
        DateTimeToStr(Now)+' '+exitPhase+' FAILED: '+E.ClassName+': '+E.Message);
      raise;
    end;
  end;
  finally
    PlayLoopRunning:=False;
    PlaySessionActive:=False;
    if Display=nil then btnResume.Enabled:=True;
  end;
end;

// Draw the popup in the SDL surface (never create a Windows dialog).
// Text is wrapped by word, keeping each line within the panel.
// Test 13: Review the losing hand before scoring changes card positions.
// This is an acknowledgment, NOT a request for permission to go out.
procedure TForm1.ReviewEndHandPenalty(loserOwner:integer);
var n,m,j,topY,otherY,baselineY,shiftY,panelW,panelX,panelY,buttonX,buttonY:integer;
    stackBottom,stackSpan,compressedSpan,reviewOldY,newY:integer;
    savedY:array[1..MAX] of integer;
    savedRectY:array[1..MAX] of integer;
    accepted:boolean;
    reviewEvent:TSDL_Event;
begin
  endHandReviewOwner:=loserOwner;
  endHandViewActive:=false;
  endHandReviewPoints:=0;
  for n:=1 to MAX do
  begin
    endHandReviewCardOwner[n]:=Cards[n].owner;
    endHandReviewCardValue[n]:=Cards[n].value;
    if Cards[n].owner=loserOwner then
      Inc(endHandReviewPoints,Cards[n].value);
  end;
  // Review-only completed-canasta alignment: preserve the live layout and
  // temporarily align each collapsed stack with the incomplete melds in its
  // visual row. The review must not change saved gameplay card positions.
  for n:=1 to MAX do
  begin
    savedY[n]:=Cards[n].y;
    savedRectY[n]:=Cards[n].Rect.y;
  end;
  for m:=500 to next5slot do
    if getcount(m)>=7 then
    begin
      topY:=MaxInt;
      for n:=1 to MAX do
        if (Cards[n].owner=m) and (Cards[n].Rect.y<topY) then
          topY:=Cards[n].Rect.y;
      if topY<>MaxInt then
      begin
        baselineY:=topY;
        // An incomplete meld's first card is already at its row baseline.
        // Restrict the match to the 45 pixels immediately above this stack,
        // not an earlier meld row (which has a much larger separation).
        for j:=500 to next5slot do
          if (j<>m) and (getcount(j)>0) and (getcount(j)<7) then
            for n:=1 to MAX do
              if Cards[n].owner=j then
              begin
                otherY:=Cards[n].Rect.y;
                if (otherY<baselineY) and (topY-otherY<=45) then
                  baselineY:=otherY;
              end;
        shiftY:=topY-baselineY;
        if shiftY>0 then
          for n:=1 to MAX do
            if Cards[n].owner=m then
            begin
              Dec(Cards[n].y,shiftY);
              Dec(Cards[n].Rect.y,shiftY);
            end;
      end;
    end;
  // Keep tall completed Samba sequences below the top command buttons in
  // the end-hand review. Compress only the vertical fan, preserving its
  // bottom edge and the relative order of cards; live meld positions are
  // restored in the finally block below. Ordinary canastas are unchanged.
  for m:=500 to next5slot do
    if getcount(m)>=7 then
    begin
      topY:=MaxInt;
      stackBottom:=-MaxInt;
      for n:=1 to MAX do
        if Cards[n].owner=m then
        begin
          if Cards[n].Rect.y<topY then topY:=Cards[n].Rect.y;
          if Cards[n].Rect.y>stackBottom then stackBottom:=Cards[n].Rect.y;
        end;
      if topY<>MaxInt then
      begin
        stackSpan:=stackBottom-topY;
        // A tall fan is a completed sequence; ordinary completed rank
        // canastas have a much shorter spread and should not be changed.
        if (stackSpan>145) and (topY<110) then
        begin
          compressedSpan:=stackBottom-110;
          if compressedSpan>110 then compressedSpan:=110;
          if compressedSpan<0 then compressedSpan:=0;
          for n:=1 to MAX do
            if Cards[n].owner=m then
            begin
              reviewOldY:=Cards[n].Rect.y;
              newY:=stackBottom-((stackBottom-reviewOldY)*compressedSpan div stackSpan);
              Inc(Cards[n].y,newY-reviewOldY);
              Cards[n].Rect.y:=newY;
            end;
        end;
      end;
    end;
  endHandReviewActive:=true;
  panelW:=610;
  if panelW>Display^.w-20 then panelW:=Display^.w-20;
  panelX:=(Display^.w-panelW) div 2;
  panelY:=Display^.h-320;
  if panelY<185 then panelY:=185;
  if panelY+174>Display^.h-8 then panelY:=Display^.h-174-8;
  buttonX:=panelX+(panelW-112) div 2;
  buttonY:=panelY+125;
  accepted:=false;
  try
    repeat
      drawSDLcards(0,0);
      while SDL_PollEvent(@reviewEvent)>0 do
      begin
        if HandleScreenshotEvent(reviewEvent) then Continue;
        if reviewEvent.type_=SDL_MOUSEBUTTONDOWN then
          if (reviewEvent.button.button=SDL_BUTTON_LEFT) and
             (reviewEvent.button.x>=buttonX) and
             (reviewEvent.button.x<buttonX+112) and
             (reviewEvent.button.y>=buttonY) and
             (reviewEvent.button.y<buttonY+38) then
            accepted:=true;
        if reviewEvent.type_=SDL_KEYDOWN then
          if reviewEvent.key.keysym.sym=SDLK_ESCAPE then accepted:=true;
      end;
      SDL_Delay(20);
    until accepted;
  finally
    endHandReviewActive:=false;
    for n:=1 to MAX do
    begin
      Cards[n].y:=savedY[n];
      Cards[n].Rect.y:=savedRectY[n];
    end;
    drawSDLcards(0,0);
  end;
end;

// Test 14: Record which cards changed ownership or value between the
// pre-scoring review and the scoring routine. Diagnostic only: do not
// overwrite the scoring result or mask a discrepancy.
procedure TForm1.LogEndHandPenaltyDifference;
var n,actualPoints:integer;
begin
  actualPoints:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=endHandReviewOwner then
      Inc(actualPoints,Cards[n].value);
    if (Cards[n].owner<>endHandReviewCardOwner[n]) or
       (Cards[n].value<>endHandReviewCardValue[n]) then
      addtext('Penalty review card '+IntToStr(n)+': owner '+
        IntToStr(endHandReviewCardOwner[n])+' -> '+IntToStr(Cards[n].owner)+
        ', value '+IntToStr(endHandReviewCardValue[n])+' -> '+
        IntToStr(Cards[n].value));
  end;
  if actualPoints<>endHandReviewPoints then
    addtext('Penalty review mismatch: before '+
      IntToStr(endHandReviewPoints)+', after '+IntToStr(actualPoints));
end;

procedure TForm1.DrawEndHandPenaltyNotice;
var panelW,panelX,panelY:integer;
    rect:TSDL_Rect;
    borderColor,fillColor:Uint32;
    titleLine,penaltyLine:string;
begin
  panelW:=610;
  if panelW>Display^.w-20 then panelW:=Display^.w-20;
  panelX:=(Display^.w-panelW) div 2;
  panelY:=Display^.h-320;
  if panelY<185 then panelY:=185;
  if panelY+174>Display^.h-8 then panelY:=Display^.h-174-8;
  borderColor:=SDL_MapRGB(Display^.format,255,204,40);
  // Match the exact dark-green fill of FINAL SCORE.
  fillColor:=SDL_MapRGB(Display^.format,20,58,39);
  rect.x:=panelX;rect.y:=panelY;rect.w:=panelW;rect.h:=174;
  SDL_FillRect(Display,@rect,borderColor);
  rect.x:=panelX+2;rect.y:=panelY+2;rect.w:=panelW-4;rect.h:=170;
  SDL_FillRect(Display,@rect,fillColor);
  if endHandReviewOwner=OWNER_PLAYER then
  begin
    titleLine:='PC Is Going Out';
    penaltyLine:='Your cards left in hand: -'+IntToStr(endHandReviewPoints)+' points';
  end
  else
  begin
    titleLine:='You Are Going Out';
    penaltyLine:='PC cards left in hand: -'+IntToStr(endHandReviewPoints)+' points';
  end;
  drawtext(titleLine,panelX+16,panelY+14);
  drawtext(penaltyLine,panelX+16,panelY+53);
  drawtext('Review the cards, then click OK.',panelX+16,panelY+85);
  rect.x:=panelX+(panelW-112) div 2;rect.y:=panelY+125;
  rect.w:=112;rect.h:=38;
  SDL_FillRect(Display,@rect,borderColor);
  rect.x:=rect.x+2;rect.y:=rect.y+2;rect.w:=108;rect.h:=34;
  SDL_FillRect(Display,@rect,fillColor);
  drawtext('OK',panelX+(panelW-112) div 2+36,panelY+131);
end;

procedure TForm1.DrawPCPickupNotice;
const APPROX_CHAR_WIDTH=12;
var bx,by,bw,bh,okX,okY:integer;
    messageText,wordText,lineText:string;
    i,drawY,maxChars,splitAt,bestSplit,bestDiff,diff:integer;
    firstLine,secondLine:string;
    dest:TSDL_Rect;
  procedure DrawPickupButton(bx,by,bw,bh:integer; caption:string);
  var r:TSDL_Rect;
      edgeColor, fillColor:Uint32;
  begin
    fillColor:=SDL_MapRGB(Display^.format,30,70,48);
    edgeColor:=SDL_MapRGB(Display^.format,255,204,40);
    r.x:=bx; r.y:=by; r.w:=bw; r.h:=bh;
    SDL_FillRect(Display,@r,edgeColor);
    r.x:=bx+2; r.y:=by+2; r.w:=bw-4; r.h:=bh-4;
    SDL_FillRect(Display,@r,fillColor);
    drawtext(caption,bx+12,by+6);
  end;
begin
  bw:=620;
  if bw>Display^.w-20 then bw:=Display^.w-20;
  if bw<260 then Exit;
  bh:=178;
  bx:=(Display^.w-bw) div 2;
  by:=Display^.h-320;
  if by<185 then by:=185;
  if by+bh>Display^.h-8 then by:=Display^.h-bh-8;
  if by<0 then by:=0;
  DrawPickupButton(bx,by,bw,bh,'PC Discard Pile Pickup');
  messageText:=Trim(pcPickupNotice);
  drawY:=by+36;
  // Prefer two balanced lines. The SDL bitmap font is approximately
  // 12 pixels per character at the current display scale.
  maxChars:=(bw-28) div APPROX_CHAR_WIDTH;
  if maxChars<1 then maxChars:=1;
  bestSplit:=0;
  bestDiff:=MaxInt;
  for i:=1 to Length(messageText) do
    if messageText[i]=' ' then
    begin
      firstLine:=Copy(messageText,1,i-1);
      secondLine:=Copy(messageText,i+1,Length(messageText));
      if (Length(firstLine)<=maxChars) and
         (Length(secondLine)<=maxChars) then
      begin
        diff:=Abs(Length(firstLine)-Length(secondLine));
        if diff<bestDiff then
        begin
          bestDiff:=diff;
          bestSplit:=i;
        end;
      end;
    end;
  if bestSplit>0 then
  begin
    drawtext(Copy(messageText,1,bestSplit-1),bx+14,drawY);
    drawtext(Copy(messageText,bestSplit+1,Length(messageText)),bx+14,drawY+27);
  end
  else
  begin
    // Fallback for very long messages or narrow windows: word-wrap.
    lineText:=''; wordText:='';
    messageText:=messageText+' ';
    for i:=1 to Length(messageText) do
    begin
      if messageText[i]=' ' then
      begin
        if wordText<>'' then
        begin
          if (lineText<>'') and
             (Length(lineText)+1+Length(wordText)>maxChars) then
          begin
            drawtext(lineText,bx+14,drawY);
            Inc(drawY,27);
            lineText:='';
          end;
          if lineText<>'' then lineText:=lineText+' ';
          lineText:=lineText+wordText;
          wordText:='';
        end;
      end
      else wordText:=wordText+messageText[i];
    end;
    if lineText<>'' then drawtext(lineText,bx+14,drawY);
  end;
  okX:=bx+(bw-112) div 2;
  okY:=by+bh-48;
  DrawPickupButton(okX,okY,112,38,'OK');
  if pcPickupFrown=nil then
    pcPickupFrown:=IMG_LOAD(PChar(carddir+PathDelim+'pics'+PathDelim+'frownEmogi.png'));
  if pcPickupFrown<>nil then
  begin
    dest.x:=okX+125; dest.y:=okY-12;
    dest.w:=pcPickupFrown^.w; dest.h:=pcPickupFrown^.h;
    SDL_BlitSurface(pcPickupFrown,nil,Display,@dest);
  end;
end;

// Test 28: compact rank-grouped inspection of the losing hand.
procedure TForm1.DrawSortedEndHand;
var ids:array[1..MAX] of integer;
    count,i,j,tmp,rank,prevRank,groupSize,groupStart,groupWidth:integer;
    x,y,available,step,cardWidth,inspectionWidth,distinctGroups,lastRank:integer;
    r:TSDL_Rect;
    function RankOf(cardID:integer):integer;
    var t:integer;
    begin
      t:=Cards[cardID].CardCode;
      if t>=400 then Result:=15
      else if (t div 10)=2 then Result:=14
      else Result:=t div 10;
    end;
begin
  count:=0;
  for i:=1 to MAX do
    if endHandReviewCardOwner[i]=endHandReviewOwner then
    begin
      Inc(count); ids[count]:=i;
    end;
  for i:=1 to count do
    for j:=i+1 to count do
      if (RankOf(ids[j])<RankOf(ids[i])) or
         ((RankOf(ids[j])=RankOf(ids[i])) and
          (Cards[ids[j]].CardCode<Cards[ids[i]].CardCode)) then
      begin
        tmp:=ids[i]; ids[i]:=ids[j]; ids[j]:=tmp;
      end;
  if count=0 then Exit;
  // First measure the full inspection hand. Small hands stay on one row.
  inspectionWidth:=0; distinctGroups:=0; lastRank:=-1;
  for j:=1 to count do begin
    rank:=RankOf(ids[j]);
    if rank<>lastRank then begin
      if distinctGroups>0 then Inc(inspectionWidth,22);
      Inc(inspectionWidth,Cards[ids[j]].Rect.w);
      Inc(distinctGroups); lastRank:=rank;
    end else Inc(inspectionWidth,24);
  end;
  x:=12; y:=Display^.h-60-Cards[ids[1]].Rect.h; i:=1;
  available:=Display^.w-20;
  while i<=count do
  begin
    groupStart:=i; rank:=RankOf(ids[i]);
    while (i<=count) and (RankOf(ids[i])=rank) do Inc(i);
    groupSize:=i-groupStart;
    cardWidth:=Cards[ids[groupStart]].Rect.w;
    groupWidth:=cardWidth+(groupSize-1)*24;
    // Start the upper row at J, preserving 3..10 on the bottom row.
    if (inspectionWidth>available-12) and (rank>=11) and
       (y=Display^.h-60-Cards[ids[1]].Rect.h) then
    begin
      x:=12; Dec(y,140);
    end;
    if (x>12) and (x+groupWidth>available) then
    begin
      x:=12; Dec(y,140);
    end;
    // Avoid cards disappearing below the bottom toolbar if very full.
    if y<470 then
    begin
      // Keep very large inspection hands below the score panel.
      y:=470;
    end;
    for j:=groupStart to i-1 do
    begin
      r.x:=x+(j-groupStart)*24;
      r.y:=y;
      r.w:=Cards[ids[j]].Rect.w;
      r.h:=Cards[ids[j]].Rect.h;
      SDL_BlitSurface(Cards[ids[j]].iFront,nil,Display,@r);
    end;
    Inc(x,groupWidth+22);
  end;
end;

// Test 28: end-of-hand bonus labels, derived from the same per-slot
// calculation used for the final score (not independently reclassified).
// Test 29 Phase 4: high-contrast bonus tags, drawn after all table overlays.
// The bitmap font has no '+' glyph; draw that symbol explicitly.
procedure TForm1.DrawEndMeldBonuses;
var ownerID,m,n,bonus,minX,minY,FirstCardCode,cardCount,drawnCount:integer;
    labelText:string;
    bonusLog:string;
    labelY,labelX,tagWidth:integer;
    tagRect,plusRect:TSDL_Rect;
    tagBG,tagBorder:Uint32;
    logThisView:boolean;
begin
  // Also annotate the PC table after confirmed stock exhaustion.
  if not (PCGoingOut or PlayerGoingOut or
    (ShowPCMelds and StockExhausted and not stockEndAwaitingConfirm)) then Exit;
  if endHandViewActive or endHandReviewActive then Exit;
  if ShowPCMelds then ownerID:=OWNER_PC else ownerID:=OWNER_PLAYER;
  // Record only the first redraw of each view, not every animation frame.
  logThisView:=(not bonusDiagCaptured) or (bonusDiagLastOwner<>ownerID);
  if logThisView then
  begin
    bonusDiagCaptured:=True;
    bonusDiagLastOwner:=ownerID;
    bonusLog:='Render '+FormatDateTime('yyyy-mm-dd hh:nn:ss',Now)+
      ' owner='+IntToStr(ownerID)+' PC visible='+BoolToStr(ShowPCMelds,True)+
      ' player total='+IntToStr(playerCanastaBonus)+' PC total='+IntToStr(pcCanastaBonus)+
      ' player red3='+IntToStr(PlayerRedThreeScore)+' PC red3='+IntToStr(PCRedThreeScore);
  end;
  drawnCount:=0;
  tagBG:=SDL_MapRGB(Display^.format,12,38,27);
  tagBorder:=SDL_MapRGB(Display^.format,255,215,65);
  if ownerID=OWNER_PC then m:=600 else m:=500;
  while ((ownerID=OWNER_PC) and (m<=next6slot)) or
        ((ownerID=OWNER_PLAYER) and (m<=next5slot)) do
  begin
    minX:=Display^.w; minY:=Display^.h; FirstCardCode:=9999; cardCount:=0;
    for n:=1 to MAX do
      if Cards[n].owner=m then
      begin
        Inc(cardCount);
        if Cards[n].Rect.x<minX then minX:=Cards[n].Rect.x;
        if Cards[n].Rect.y<minY then minY:=Cards[n].Rect.y;
        if Cards[n].CardCode<FirstCardCode then FirstCardCode:=Cards[n].CardCode;
      end;
    if ownerID=OWNER_PC then bonus:=pcMeldBonusBySlot[m]
                  else bonus:=playerMeldBonusBySlot[m];
    if (FirstCardCode=31) or (FirstCardCode=32) then
    begin
      if ownerID=OWNER_PC then bonus:=PCRedThreeScore
                    else bonus:=PlayerRedThreeScore;
    end;
    if bonus<>0 then
    begin
      if (cardCount>0) and (minX>=0) and (minX<Display^.w) and
         (minY>=0) and (minY<Display^.h) then
      begin
        // Draw the '+' separately: drawtext does not support that glyph.
        labelText:=IntToStr(bonus);
        tagWidth:=Length(labelText)*13+12;
        if bonus>0 then Inc(tagWidth,14);
        labelX:=minX;
        if labelX+tagWidth>Display^.w-3 then labelX:=Display^.w-tagWidth-3;
        if labelX<3 then labelX:=3;
        labelY:=minY-31;
        // Keep the bonus above its meld. In the final-hand view the
        // New Hand and Exit Hand buttons occupy x=(w/4+75)..(w/4+375),
        // y=342..378. Move a colliding tag sideways only when necessary;
        // never place the tag over either button.
        if labelY<3 then labelY:=3;
        if (labelY<378) and (labelY+28>342) and
           (labelX<Display^.w div 4+375) and
           (labelX+tagWidth>Display^.w div 4+75) then
        begin
          if Display^.w div 4+381+tagWidth<=Display^.w-3 then
            labelX:=Display^.w div 4+381
          else if Display^.w div 4+69-tagWidth>=3 then
            labelX:=Display^.w div 4+69-tagWidth
          else
          begin
            // If neither side fits, put the label above the buttons.
            // This preserves visibility rather than covering a control.
            labelY:=342-28-4;
          end;
        end;
        tagRect.x:=labelX; tagRect.y:=labelY;
        tagRect.w:=tagWidth; tagRect.h:=28;
        SDL_FillRect(Display,@tagRect,tagBorder);
        Inc(tagRect.x,1); Inc(tagRect.y,1);
        Dec(tagRect.w,2); Dec(tagRect.h,2);
        SDL_FillRect(Display,@tagRect,tagBG);
        if bonus>0 then
        begin
          plusRect.x:=labelX+8; plusRect.y:=labelY+12;
          plusRect.w:=9; plusRect.h:=2;
          SDL_FillRect(Display,@plusRect,tagBorder);
          plusRect.x:=labelX+11; plusRect.y:=labelY+9;
          plusRect.w:=2; plusRect.h:=9;
          SDL_FillRect(Display,@plusRect,tagBorder);
          drawtext(labelText,labelX+19,labelY+2);
        end
        else drawtext(labelText,labelX+6,labelY+2);
        Inc(drawnCount);
        if logThisView then
          bonusLog:=bonusLog+LineEnding+Format('DRAW slot=%d bonus=%d cards=%d x=%d y=%d tagX=%d tagY=%d',[m,bonus,cardCount,minX,minY,labelX,labelY]);
      end
      else if logThisView then
        bonusLog:=bonusLog+LineEnding+Format('SKIP slot=%d bonus=%d cards=%d x=%d y=%d',[m,bonus,cardCount,minX,minY]);
    end;
    Inc(m);
  end;
  if logThisView then
  begin
    SambaWriteDiagnostic('Samba_Bonus_Diagnostics.log','DrawEndMeldBonuses',
      bonusLog+LineEnding+'Drawn labels='+IntToStr(drawnCount));
  end;
end;

// Draw the full table (CardIdx=0) or update one card (CardIdx>0).
// ExcludedCardIndex excludes a card from full redraw during dragging.
// Show the actual stock sequence without modifying cards or turn state.
// Each hypothetical turn draws two non-red-three cards; red threes are replaced.
procedure TForm1.DrawRemainingStock;
const CardsPerRow=8; RowsPerPage=2;
var ids:array[1..MAX] of integer;
    who:array[1..MAX] of integer;
    turnNo:array[1..MAX] of integer;
    groupFirst,groupLast,groupSize:array[1..MAX] of integer;
    groupWho,groupTurn:array[1..MAX] of integer;
    pageFirst,pageLast:array[1..MAX] of integer;
    count,n,i,j,t,player,normalDraws,pages,g,groups,pg,rowIndex,col,used:integer;
    firstGroup,lastGroup,groupX,groupRight,groupY,cellWidth,groupStep,k,partCount,lastCardWidth:integer;
    r,panel:TSDL_Rect;
    bg,outline:Uint32;
    textLine:string;
begin
  if not stockViewActive then Exit;
  count:=0;
  // Read the stock from top to bottom without changing its state.
  for n:=MAX downto 1 do
    if Cards[n].owner=OWNER_STOCK then
    begin
      Inc(count);
      ids[count]:=n;
    end;
  player:=OWNER_PLAYER;
  if PlayerGoingOut then player:=OWNER_PC;
  t:=1; normalDraws:=0;
  for i:=1 to count do
  begin
    who[i]:=player;
    turnNo[i]:=t;
    if not ((Cards[ids[i]].OriginalCardCode=31) or
            (Cards[ids[i]].OriginalCardCode=32) or
            ((Cards[ids[i]].physicalId=0) and
             ((Cards[ids[i]].CardCode=31) or (Cards[ids[i]].CardCode=32)))) then Inc(normalDraws);
    if normalDraws>=2 then
    begin
      normalDraws:=0;
      Inc(t);
      if player=OWNER_PLAYER then player:=OWNER_PC else player:=OWNER_PLAYER;
    end;
  end;
  // Pack whole hypothetical turns into rows, never splitting a turn
  // merely to fill the last cell. Page boundaries also follow turns.
  groups:=0;i:=1;
  while i<=count do
  begin
    Inc(groups);
    groupFirst[groups]:=i;
    groupWho[groups]:=who[i];groupTurn[groups]:=turnNo[i];
    while (i<count) and (who[i+1]=groupWho[groups]) and
          (turnNo[i+1]=groupTurn[groups]) do Inc(i);
    groupLast[groups]:=i;
    groupSize[groups]:=groupLast[groups]-groupFirst[groups]+1;
    Inc(i);
  end;
  pages:=0;g:=1;
  while g<=groups do
  begin
    Inc(pages);pageFirst[pages]:=g;
    rowIndex:=0;used:=0;
    while (g<=groups) and (rowIndex<RowsPerPage) do
    begin
      if (used>0) and (used+groupSize[g]>CardsPerRow) then
      begin
        Inc(rowIndex);used:=0;
      end;
      if rowIndex>=RowsPerPage then Break;
      // An exceptionally long red-three chain occupies its own row.
      // It may extend beyond eight positions; do not split its turn.
      Inc(used,groupSize[g]);
      Inc(g);
    end;
    pageLast[pages]:=g-1;
  end;
  if pages<1 then pages:=1;
  if stockViewPage>=pages then stockViewPage:=pages-1;
  if stockViewPage<0 then stockViewPage:=0;
  bg:=SDL_MapRGB(Display^.format,13,52,38);
  outline:=SDL_MapRGB(Display^.format,255,204,40);
  panel.x:=8;panel.y:=42;panel.w:=Display^.w-16;panel.h:=Display^.h-108;
  SDL_FillRect(Display,@panel,outline);
  Inc(panel.x,3);Inc(panel.y,3);Dec(panel.w,6);Dec(panel.h,6);
  SDL_FillRect(Display,@panel,bg);
  drawtext('STOCK CARDS - hypothetical draws (no discard pickup)',20,52);
  drawtext('Top of stock first | '+IntToStr(count)+' cards | Page '+
    IntToStr(stockViewPage+1)+' of '+IntToStr(pages),20,87);
  if count=0 then drawtext('Stock is empty',20,170);
  cellWidth:=(Display^.w-36) div CardsPerRow;
  rowIndex:=0;used:=0;
  firstGroup:=pageFirst[stockViewPage+1];
  lastGroup:=pageLast[stockViewPage+1];
  for g:=firstGroup to lastGroup do
  begin
    if (used>0) and (used+groupSize[g]>CardsPerRow) then
    begin
      Inc(rowIndex);used:=0;
    end;
    groupX:=18+used*cellWidth;
    partCount:=groupSize[g];
    groupStep:=cellWidth;
    // The SDL source surface owns the displayed card dimensions. Rect.w
    // can be zero or stale after Save/Load and does not limit SDL_BlitSurface.
    lastCardWidth:=Cards[ids[groupLast[g]]].Rect.w;
    if Cards[ids[groupLast[g]]].iFront<>nil then
      lastCardWidth:=Cards[ids[groupLast[g]]].iFront^.w;
    if partCount>CardsPerRow then
      groupStep:=(Display^.w-36-lastCardWidth) div (partCount-1);
    for k:=0 to partCount-1 do
    begin
      j:=groupFirst[g]+k;
      i:=ids[j];
      col:=used+k;
      r.x:=groupX+k*groupStep;
      r.y:=155+rowIndex*220;
      r.w:=Cards[i].Rect.w;r.h:=Cards[i].Rect.h;
      if Cards[i].iFront<>nil then SDL_BlitSurface(Cards[i].iFront,nil,Display,@r);
    end;
    groupRight:=groupX+(partCount-1)*groupStep+lastCardWidth;
    groupY:=155+rowIndex*220+126;
    r.x:=groupX;r.y:=groupY;r.w:=groupRight-groupX;r.h:=2;
    SDL_FillRect(Display,@r,outline);
    if groupWho[g]=OWNER_PLAYER then textLine:=CurrentOptions.PlayerName else textLine:='PC';
    drawtext(textLine+' T'+IntToStr(groupTurn[g]),groupX,groupY+5);
    Inc(used,partCount);
  end;
  if stockViewPage>0 then
  begin
    r.x:=20;r.y:=Display^.h-132;r.w:=155;r.h:=36;
    SDL_FillRect(Display,@r,outline);
    r.x:=22;r.y:=Display^.h-130;r.w:=151;r.h:=32;
    SDL_FillRect(Display,@r,bg);
    drawtext('Previous',32,Display^.h-126);
  end;
  if stockViewPage<pages-1 then
  begin
    r.x:=Display^.w-175;r.y:=Display^.h-132;r.w:=155;r.h:=36;
    SDL_FillRect(Display,@r,outline);
    r.x:=Display^.w-173;r.y:=Display^.h-130;r.w:=151;r.h:=32;
    SDL_FillRect(Display,@r,bg);
    drawtext('Next',Display^.w-162,Display^.h-126);
  end;
end;

// Measure the original bitmap glyph advances for status and pickup text.
function TableName(const Name:string; Limit:integer):string;
begin
  Result:=DisplayName(Name);
  if StatusWidth(Result)<=Limit then Exit;
  while (Length(Result)>1) and (StatusWidth(Result)+15>Limit) do Delete(Result,Length(Result),1);
  Result:=Result+'...';
end;

// Fan membership is independent of the mutable card-array index.
function TForm1.IsPickupFanCard(cardIndex:integer):boolean;
var physical:integer;
begin
  Result:=false;
  if (PickupArrowX<0) or (cardIndex<1) or (cardIndex>MAX) then Exit;
  physical:=Cards[cardIndex].physicalId;
  if (physical<1) or (physical>MAX) then Exit;
  Result:=PickupCardIDs[physical] and (Cards[cardIndex].owner=OWNER_PLAYER);
end;

// Place the fan in clear space. Prefer full cards, then guaranteed visible
// upper halves. Rows continue left-to-right in original discard order.
procedure TForm1.LayoutPickupCards;
const ArrowW=225; CardW=78; CardH=120; StepX=34; PageButtonW=36;
var ids:array[1..MAX] of integer;
    count,n,k,x,y,w,rows,perRow,r,c,layoutPass,topY,visibleH,cardID,
    firstCard,shown,cardX,mode:integer;
    function ClearArea(ax,ay,aw,ah:integer):boolean;
    var i:integer;
    begin
      Result:=false;
      for i:=1 to MAX do
        if (not IsPickupFanCard(i)) and
           ((Cards[i].owner=OWNER_PLAYER) or (Cards[i].owner=7) or
            ((Cards[i].owner>=500) and (Cards[i].owner<700)) or
            (Cards[i].owner=5) or (Cards[i].owner=6)) then
          if (ax<Cards[i].Rect.x+CardW) and (ax+aw>Cards[i].Rect.x) and
             (ay<Cards[i].Rect.y+CardH) and (ay+ah>Cards[i].Rect.y) then Exit;
      Result:=true;
    end;
    procedure PlacePage(paged:boolean);
    var i,j:integer;
    begin
      PickupArrowX:=x; PickupArrowY:=y; PickupVisibleHeight:=visibleH;
      PickupPageSize:=perRow;
      if not paged then begin
        PickupPageStart:=1; PickupPageSize:=count;
      end;
      if PickupPageStart<1 then PickupPageStart:=1;
      if PickupPageStart>count then PickupPageStart:=((count-1) div perRow)*perRow+1;
      firstCard:=PickupPageStart;
      shown:=count-firstCard+1;
      if shown>PickupPageSize then shown:=PickupPageSize;
      PickupFirstOrder:=PickupCardOrder[Cards[ids[firstCard]].physicalId];
      PickupLastOrder:=PickupCardOrder[Cards[ids[firstCard+shown-1]].physicalId];
      PickupPrevX:=-1; PickupNextX:=-1;
      cardX:=x+ArrowW;
      if paged then begin
        if firstCard>1 then PickupPrevX:=cardX;
        Inc(cardX,PageButtonW);
        if firstCard+shown<=count then
          PickupNextX:=cardX+CardW+(shown-1)*StepX+4;
      end;
      for i:=1 to count do begin
        n:=ids[i];
        if (i<firstCard) or (i>=firstCard+shown) then begin
          Cards[n].x:=Display^.w+100; Cards[n].y:=190;
        end else begin
          j:=i-firstCard;
          r:=j div perRow; c:=j mod perRow;
          Cards[n].x:=cardX+c*StepX;
          Cards[n].y:=y+r*visibleH;
        end;
        Cards[n].Rect.x:=Cards[n].x; Cards[n].Rect.y:=Cards[n].y;
      end;
    end;
begin
  PickupArrowX:=0;
  PickupOverlay:=false;
  PickupPrevX:=-1; PickupNextX:=-1;
  count:=0;
  for k:=1 to MAX do
    for n:=1 to MAX do
      if IsPickupFanCard(n) then begin
        cardID:=Cards[n].physicalId;
        if PickupCardOrder[cardID]=k then begin
          Inc(count); ids[count]:=n; Break;
        end;
      end;
  PickupActiveCount:=count;
  if count=0 then begin PickupArrowX:=-1; Exit; end;
  // First retain the successful Stage 3 full/half-card layout.
  for mode:=1 to 2 do begin
    for layoutPass:=1 to 2 do begin
      if (mode=1) and (layoutPass=1) then visibleH:=CardH else visibleH:=60;
      if (mode=2) and (layoutPass=2) then Break;
      if mode=1 then
        perRow:=(Display^.w-20-ArrowW-CardW) div StepX+1
      else
        perRow:=(Display^.w-20-ArrowW-CardW-2*PageButtonW) div StepX+1;
      if perRow>count then perRow:=count;
      while perRow>=1 do begin
        if mode=1 then begin
          rows:=(count+perRow-1) div perRow;
          w:=ArrowW+CardW+(perRow-1)*StepX;
        end else begin
          rows:=1;
          w:=ArrowW+CardW+(perRow-1)*StepX+2*PageButtonW;
        end;
        topY:=Display^.h-60-rows*visibleH;
        y:=topY;
        while y>=190 do begin
          x:=8;
          while x+w<=Display^.w-8 do begin
            if ClearArea(x,y,w,rows*visibleH) then begin
              PlacePage(mode=2); Exit;
            end;
            Inc(x,8);
          end;
          Dec(y,4);
        end;
        Dec(perRow);
      end;
    end;
  end;
  // Extremely crowded table: a temporary, clearly separated half-card
  // strip overlays the table, never relocates the pre-pickup hand or melds.
  // AH or the next discard restores access to the entire hand.
  PickupOverlay:=true;
  visibleH:=60; x:=8; y:=190;
  perRow:=(Display^.w-20-ArrowW-CardW-2*PageButtonW) div StepX+1;
  if perRow<1 then perRow:=1;
  if perRow>count then perRow:=count;
  PlacePage(true);
end;

function TForm1.HandlePickupPageClick(x,y:integer):boolean;
var n,beforePage,throughPage,order:integer;
begin
  Result:=false;
  if (PickupArrowX<0) or (TurnDrawCounter<1) or (TurnDrawCounter>3) or
     PCGoingOut or PlayerGoingOut or bDisplayPoints or lockGroupMode or
     (pendingMeldCount<>0) then Exit;
  if (y<PickupArrowY) or (y>=PickupArrowY+60) then Exit;
  beforePage:=0; throughPage:=0;
  for n:=1 to MAX do if IsPickupFanCard(n) then begin
    order:=PickupCardOrder[Cards[n].physicalId];
    if order<PickupFirstOrder then Inc(beforePage);
    if order<=PickupLastOrder then Inc(throughPage);
  end;
  if (PickupPrevX>=0) and (x>=PickupPrevX) and (x<PickupPrevX+32) then begin
    PickupPageStart:=beforePage-PickupPageSize+1;
    if PickupPageStart<1 then PickupPageStart:=1;
    LayoutPickupCards; Result:=true;
  end else if (PickupNextX>=0) and (x>=PickupNextX) and (x<PickupNextX+32) then begin
    PickupPageStart:=throughPage+1;
    LayoutPickupCards; Result:=true;
  end else if (x>=PickupArrowX) and (x<PickupArrowX+225) then
    Result:=true
  else if PickupOverlay then begin
    Result:=true;
    for n:=1 to MAX do if IsPickupFanCard(n) and
      (x>=Cards[n].Rect.x) and (x<Cards[n].Rect.x+78) and
      (y>=Cards[n].Rect.y) and (y<Cards[n].Rect.y+PickupVisibleHeight) then
      Result:=false;
  end;
end;

// Paint the actual hand cards in pile order after the meld overlays.
// A local destination rectangle prevents SDL clipping from changing card geometry.
procedure TForm1.DrawPickupFan(excludedCard:integer);
var pilePosition,n:integer; src,dst:TSDL_Rect;
    orderedCards:array[1..MAX] of integer;
begin
  if PickupArrowX<0 then Exit;
  if PickupOverlay then begin
    dst.x:=0; dst.y:=PickupArrowY; dst.w:=Display^.w; dst.h:=60;
    SDL_FillRect(Display,@dst,SDL_MapRGB(Display^.format,15,60,38));
  end;
  FillChar(orderedCards,SizeOf(orderedCards),0);
  for n:=1 to MAX do
    if IsPickupFanCard(n) and (n<>excludedCard) and (n<>DraggedCardIndex) then
    begin
      pilePosition:=PickupCardOrder[Cards[n].physicalId];
      if (pilePosition>=1) and (pilePosition<=MAX) then
        orderedCards[pilePosition]:=n;
    end;
  for pilePosition:=1 to MAX do
  begin
    n:=orderedCards[pilePosition];
    if n=0 then Continue;
    if Cards[n].Rect.x>=Display^.w then Continue;
    if Cards[n].iFront<>nil then
    begin
      src.x:=0; src.y:=0; src.w:=Cards[n].iFront^.w;
      src.h:=PickupVisibleHeight;
      if src.h>Cards[n].iFront^.h then src.h:=Cards[n].iFront^.h;
      dst:=Cards[n].Rect;
      SDL_BlitSurface(Cards[n].iFront,@src,Display,@dst);
    end;
  end;
end;

procedure TForm1.DrawPickupArrow;
const BodyW=185;
var rr:TSDL_Rect; j,halfWidth,labelX:integer; red:Uint32; s:string;
  procedure PageButton(bx:integer; plusSign:boolean);
  begin
    if bx<0 then Exit;
    rr.x:=bx; rr.y:=PickupArrowY+12; rr.w:=32; rr.h:=36;
    SDL_FillRect(Display,@rr,SDL_MapRGB(Display^.format,255,210,50));
    rr.x:=bx+2; rr.y:=PickupArrowY+14; rr.w:=28; rr.h:=32;
    SDL_FillRect(Display,@rr,SDL_MapRGB(Display^.format,20,65,45));
    // Both paging symbols are geometry, independent of the bitmap font.
    rr.x:=bx+8; rr.y:=PickupArrowY+29; rr.w:=16; rr.h:=3;
    SDL_FillRect(Display,@rr,SDL_MapRGB(Display^.format,255,255,255));
    if plusSign then
    begin
      rr.x:=bx+14; rr.y:=PickupArrowY+23; rr.w:=3; rr.h:=15;
      SDL_FillRect(Display,@rr,SDL_MapRGB(Display^.format,255,255,255));
    end;
  end;
begin
  if (PickupArrowX<0) or (PickupCount=0) then Exit;
  red:=SDL_MapRGB(Display^.format,255,48,48);
  rr.x:=PickupArrowX; rr.y:=PickupArrowY+10; rr.w:=BodyW; rr.h:=40;
  SDL_FillRect(Display,@rr,red);
  for j:=0 to 59 do
  begin
    halfWidth:=30-Abs(j-30);
    rr.x:=PickupArrowX+BodyW-10; rr.y:=PickupArrowY+j;
    rr.w:=10+halfWidth; rr.h:=1;
    SDL_FillRect(Display,@rr,red);
  end;
  s:='Discard pile';
  labelX:=PickupArrowX+(BodyW-Round(StatusWidth(s)*0.72)-2*(Length(s)-1)-1) div 2;
  drawtext(s,labelX,PickupArrowY+12,true,true,2);
  drawtext(s,labelX+1,PickupArrowY+12,true,true,2);
  s:=IntToStr(PickupCount)+' cards ('+IntToStr(PickupPoints)+' points)';
  labelX:=PickupArrowX+(BodyW-Round(StatusWidth(s)*0.72)-(Length(s)-1)) div 2;
  drawtext(s,labelX,PickupArrowY+30,true,true,1);
  PageButton(PickupPrevX,False);
  PageButton(PickupNextX,True);
end;

procedure TForm1.DrawFrozenLabel(x,y:integer);
var rr:TSDL_Rect; frozenBorderColor:Uint32;
begin
  frozenBorderColor:=SDL_MapRGB(Display^.format,255,255,255);
  rr.x:=x; rr.y:=y; rr.w:=62; rr.h:=1; SDL_FillRect(Display,@rr,frozenBorderColor);
  rr.y:=y+19; SDL_FillRect(Display,@rr,frozenBorderColor);
  rr.y:=y; rr.w:=1; rr.h:=20; SDL_FillRect(Display,@rr,frozenBorderColor);
  rr.x:=x+61; SDL_FillRect(Display,@rr,frozenBorderColor);
  drawtext('Frozen',x+5,y+1,true);
end;

// Tile the middle of the frame, keeping its corner marks intact.
procedure DrawPlacement(target,frame:PSDL_Surface;const bounds:TSDL_Rect);
var src,dst:TSDL_Rect; dx,dy:integer;
  procedure Segment(offset,total,extent:integer;out origin:SmallInt;out count:Word);
  const edge=24;
  begin
    if offset=0 then begin origin:=0; count:=edge end
    else if offset=total-edge then begin origin:=extent-edge; count:=edge end
    else begin
      origin:=edge; count:=total-edge-offset;
      if count>extent-2*edge then count:=extent-2*edge;
    end;
  end;
begin
  if (bounds.w<48) or (bounds.h<48) or (frame=nil) then exit;
  if (frame^.w<=48) or (frame^.h<=48) then exit;
  dy:=0;
  while dy<bounds.h do begin
    Segment(dy,bounds.h,frame^.h,src.y,src.h);
    dx:=0;
    while dx<bounds.w do begin
      Segment(dx,bounds.w,frame^.w,src.x,src.w);
      dst.x:=bounds.x+dx; dst.y:=bounds.y+dy;
      SDL_BlitSurface(frame,@src,target,@dst);
      Inc(dx,src.w);
    end;
    Inc(dy,src.h);
  end;
end;

procedure TForm1.drawSDLcards(CardIdx,ExcludedCardIndex:integer);
var n,i,k,lockedCount,unlockedCount,tmp,meldDrawCount: integer;
    movingCrowns,captureOnly:boolean;
    wildOwner,scan,wildCount,jokerCount,blackTwoCount,redTwoCount,topIndex,naturalCount,step,slashX,slashY,slashSteps:integer;
    slashRect,representativeRect:TSDL_Rect;
    scanCard:integer;
    discardBlitResult:integer;
    revealCount,concealCount,shownConceal,pcDrawX,pcDrawRight,pcDrawY,pcCardW:integer;
    pcDrawOrder:array[1..MAX] of integer;
    inspectOrder:array[1..MAX] of integer;
    inspectCount,inspectI,inspectJ,inspectTemp,inspectMaxOffset,inspectLast:integer;
    sambaSuit,sambaStart,sambaCount,sambaScore:integer;
    sambaLegend:string;
    varLine:TSDL_Rect;
    statusLine,openingLine,refillLine:string;
    pendingPoints,statusX,statusRight:integer;
    lockedOrder:array[1..MAX] of integer;
    unlockedOrder:array[1..MAX] of integer;
    meldDrawOrder:array[1..MAX] of integer;
    pcFanOrder:array[1..MAX] of integer;
    pcFanCount:integer;
    meldBaseline:array[1..MAX] of integer;
    meldLeft:array[1..MAX] of integer;
    runSuit,runLow,runHigh,runTop,runBottom:integer;
    runValid:boolean;
    endpointSource,endpointDest:TSDL_Rect;
    sambaCards:array[1..MAX] of integer;
    sambaIndex,sortIndex,swapCard,stackTopY:integer;
    sambaAlreadyDrawn:array[500..699] of boolean;



// Both differences use the displayed scores, even before the hand is posted.
procedure DrawPoints;
var panelLeft,handRight,gameRight:integer;
    blink:boolean;

  procedure RightAligned(const value:string; edge,y:integer);
  var w:integer;
  begin
    w:=StatusWidth(value);
    if w>76 then drawtext(value,edge-Round(w*0.72),y+3,true)
    else drawtext(value,edge-w,y);
  end;

  procedure ScoreRow(const caption:string; handScore,gameScore:Int64;
    y:integer; winner:boolean);
  var handText:string;
      winsX,handWidth,lastX:integer;
  begin
    handText:=IntToStr(handScore);
    drawtext(caption,panelLeft,y);
    if winner and blink then
    begin
      // Align both winners with the Player row and leave room for five digits.
      winsX:=panelLeft+StatusWidth(PlayerLabelText+'  ');
      handWidth:=StatusWidth(handText);
      if handWidth>76 then handWidth:=Round(handWidth*0.72);
      lastX:=handRight-handWidth-StatusWidth('Wins!!')-12;
      if winsX>lastX then winsX:=lastX;
      drawtext('Wins!!',winsX,y);
    end;
    RightAligned(handText,handRight,y);
    RightAligned(IntToStr(gameScore),gameRight,y);
  end;

begin
  // Leave eight pixels after the PC cards for the full-size winner label.
  panelLeft:=Display^.w-322;
  handRight:=Display^.w-106;
  gameRight:=Display^.w-22;
  blink:=((SDL_GetTicks div 500) mod 2)=0;
  drawtext('Points',panelLeft+(gameRight-panelLeft-StatusWidth('Points')) div 2,32);
  varLine.x:=panelLeft;
  varLine.y:=57;
  varLine.w:=gameRight-panelLeft;
  varLine.h:=2;
  SDL_FillRect(Display,@varLine,SDL_MapRGB(Display^.format,235,235,235));
  drawtext('Hand',handRight-Round(StatusWidth('Hand')*0.72),60,true);
  drawtext('Game',gameRight-Round(StatusWidth('Game')*0.72),60,true);
  PlayerLabelText:=TableName(CurrentOptions.PlayerName,130);
  if PlayerWinsGame then PlayerLabelText:=TableName(CurrentOptions.PlayerName,68);
  ScoreRow(PlayerLabelText,PlayerHandScore,PlayerGamePoints,79,PlayerWinsGame);
  ScoreRow('PC',PCHandScore,PCGamePoints,105,PCWinsGame);
  ScoreRow('Margin',Int64(PlayerHandScore)-PCHandScore,
    Int64(PlayerGamePoints)-PCGamePoints,132,False);
end;

// Diagnostic-only: log changes in the Queen meld draw state, not every frame.
// File: %LOCALAPPDATA%\Samba\canasta_draw_trace.txt (overwritten on startup of a new process).
// Obsolete card-rendering trace disabled after resolution of the overlay issue.
procedure TraceQueenDraw(const tag, detail:string);
begin
end;

// Paint the wild-canasta slash immediately after its card, so later cards
// naturally cover any part of the slash outside the visible card area.
procedure DrawWildCanastaSlash(cardIndex:integer);
var n,i,scan,step,slashSteps,slashX,slashY:integer;
    wildOwner,wildCount,jokerCount,blackTwoCount,redTwoCount,topIndex,naturalCount,blackNaturalCount:integer;
    slashRect:TSDL_Rect;
    hasRealJoker:boolean;
begin
  hasRealJoker:=False;
  n:=cardIndex;
  wildOwner:=Cards[n].owner;
      wildCount:=0; jokerCount:=0; blackTwoCount:=0; redTwoCount:=0;
      naturalCount:=0; blackNaturalCount:=0;
      topIndex:=0;
      for scan:=1 to MAX do
      begin
        i:=scan;
        if Cards[i].owner=wildOwner then
        begin
          Inc(wildCount);
          if Cards[i].CardCode=500 then hasRealJoker:=True;
          if (Cards[i].CardCode=500) or (Cards[i].joker=1) then Inc(jokerCount);
          if (Cards[i].CardCode>400) and (Cards[i].CardCode<500) then
          begin
            if IsRedCard(Cards[i].CardCode) then Inc(redTwoCount)
            else Inc(blackTwoCount);
          end;
          if (Cards[i].joker=0) and (Cards[i].CardCode>32) and (Cards[i].CardCode<400) then
          begin
            Inc(naturalCount);
            if not IsRedCard(Cards[i].CardCode) then Inc(blackNaturalCount);
          end;
          // The visible representative is determined by the actual paint
          // order; this scan only gathers complete meld composition.
        end;
      end;
      // A mixed rank canasta with no black natural also needs the slash.
      // This includes the final-Joker direct-add path used to go out.
      if (Cards[n].CardCode>=120) and (Cards[n].CardCode<130) then
        TraceQueenDraw('SLASH-CHECK',
          'card='+IntToStr(n)+' slot='+IntToStr(wildOwner)+
          ' count='+IntToStr(wildCount)+' jokers='+IntToStr(jokerCount)+
          ' twos='+IntToStr(blackTwoCount+redTwoCount)+
          ' naturals='+IntToStr(naturalCount)+
          ' blackNaturals='+IntToStr(blackNaturalCount)+
          ' hover='+IntToStr(hoverPlayerMeldCard)+
          ' rect='+IntToStr(Cards[n].Rect.w)+'x'+IntToStr(Cards[n].Rect.h));
      if (wildCount>=7) and (IsRedCard(Cards[n].CardCode)) and
         ((hoverPlayerMeldCard=0) or
          (Cards[hoverPlayerMeldCard].owner<>wildOwner)) and
         (((naturalCount>0) and (blackNaturalCount=0) and
           ((jokerCount>0) or (blackTwoCount+redTwoCount>0)) and
           (Cards[n].CardCode>32) and (Cards[n].CardCode<400)) or
          ((naturalCount=0) and hasRealJoker and
           (blackTwoCount=0) and (redTwoCount>0) and
           (Cards[n].CardCode>400) and (Cards[n].CardCode<500))) then
      begin
        if (Cards[n].CardCode>=120) and (Cards[n].CardCode<130) then
          TraceQueenDraw('SLASH-DRAW', 'card='+IntToStr(n)+
            ' slot='+IntToStr(wildOwner)+' x='+IntToStr(Cards[n].Rect.x)+
            ' y='+IntToStr(Cards[n].Rect.y));
        // Slash from near the bottom-left corner to near the top-right,
        // leaving a small inset so it stays inside the visible card.
        slashSteps:=Cards[n].Rect.h-20;
        if Cards[n].Rect.w-20>slashSteps then
          slashSteps:=Cards[n].Rect.w-20;
        if slashSteps<1 then slashSteps:=1;
        for step:=0 to slashSteps do
        begin
          slashX:=Cards[n].Rect.x+10+(Cards[n].Rect.w-24)*step div slashSteps;
          slashY:=Cards[n].Rect.y+Cards[n].Rect.h-14-
                  (Cards[n].Rect.h-24)*step div slashSteps;
          slashRect.x:=slashX; slashRect.y:=slashY;
          slashRect.w:=4; slashRect.h:=4;
          SDL_FillRect(Display,@slashRect,SDL_MapRGB(Display^.format,0,0,0));
        end;
      end;
end;

// Only the last card of a collapsed stack represents the canasta.
// Both views use the same draw order, including foreground repaints.
procedure MarkMixedTop(position:integer);
var idx,slot:integer;
begin
  idx:=meldDrawOrder[position];
  // Red natural PC tops need the same composition check as red twos.
  // Player rank stacks receive their marker in the final overlay.
  if not IsRedCard(Cards[idx].CardCode) then Exit;
  if (Cards[idx].CardCode<400) and (Cards[idx].owner<=600) then Exit;
  slot:=Cards[idx].owner;
  if (position<meldDrawCount) and
     (Cards[meldDrawOrder[position+1]].owner=slot) then Exit;
  if ShowPCMelds and (PCFanAnchorRect.w>0) and not endHandViewActive and
     (hoverPCMeldCard>0) and (hoverPCMeldCard<=MAX) and
     (Cards[hoverPCMeldCard].owner=slot) then Exit;
  DrawWildCanastaSlash(idx);
end;

// Obsolete layer snapshot trace disabled; gameplay rendering is unchanged.
procedure WriteLayerSnapshot;
begin
end;

// Added 11/02/2026 - Cover melds behind round-end score text.
procedure DrawScoreBackingPanel;
var panel:TSDL_Rect;
    bg,border:Uint32;
begin
  // Compact end-of-round panel in the open upper-center area.
  panel.x:=Display^.w div 4-12;
  panel.y:=46;
  panel.w:=448;
  if panel.x+panel.w>Display^.w-12 then panel.x:=Display^.w-panel.w-12;
  if panel.x<8 then panel.x:=8;
  panel.h:=283;
  bg:=SDL_MapRGB(Display^.format,20,58,39);
  border:=SDL_MapRGB(Display^.format,255,204,40);
  SDL_FillRect(Display,@panel,border);
  Inc(panel.x,3); Inc(panel.y,3);
  Dec(panel.w,6); Dec(panel.h,6);
  SDL_FillRect(Display,@panel,bg);
end;



// Test 9: distinctive round-ending action, without distracting flashing.
// Separate GO OUT action for hands containing only black threes.
procedure DrawBlackThreeGoOutButton(bx,by,bw,bh:integer);
var r:TSDL_Rect;
begin
  r.x:=bx; r.y:=by; r.w:=bw; r.h:=bh;
  SDL_FillRect(Display,@r,SDL_MapRGB(Display^.format,255,204,40));
  r.x:=bx+2; r.y:=by+2; r.w:=bw-4; r.h:=bh-4;
  SDL_FillRect(Display,@r,SDL_MapRGB(Display^.format,35,85,40));
  drawtext('GO OUT',bx+12,by+6);
end;

procedure DrawGoOutButton(bx,by,bw,bh:integer);
var r:TSDL_Rect;
begin
  r.x:=bx; r.y:=by; r.w:=bw; r.h:=bh;
  SDL_FillRect(Display,@r,SDL_MapRGB(Display^.format,255,204,40));
  r.x:=bx+2; r.y:=by+2; r.w:=bw-4; r.h:=bh-4;
  SDL_FillRect(Display,@r,SDL_MapRGB(Display^.format,125,30,30));
  drawtext('PASS',bx+12,by+6);
end;

// Added 10/30/2026 - Gold border identifies cards held for an opening meld.
// Draw after each card so overlapping cards retain their normal layering.
// Added 10/30/2026 - Simple SDL button with a bitmap-font label.
// 31.18: larger, centered version label beneath Exit Hand.
// 3x5 pixel glyphs scaled 2x; unobtrusive light gray.
procedure DrawSmallVersion;
const Scale=2;
var i,j,k,px,py:integer; bits:string; r:TSDL_Rect;
    ink:UInt32;
begin
  ink:=SDL_MapRGB(Display^.format,235,235,235);
  px:=Display^.w-170+(160-(Length(SambaVersionText)*4*Scale-Scale)) div 2;
  py:=Display^.h-15;
  for i:=1 to Length(SambaVersionText) do begin
    case SambaVersionText[i] of
      'v': bits:='000000101101010';
      '3': bits:='111001111001111';
      '1': bits:='010110010010111';
      '8': bits:='111101111101111';
      '2': bits:='111001111100111';
      '4': bits:='101101111001001';
      '5': bits:='111100111001111';
      '6': bits:='111100111101111';
      '7': bits:='111001001001001';
      '9': bits:='111101111001111';
      '0': bits:='111101101101111';
      'S','s': bits:='111100111001111';
      't': bits:='010111010010011';
      'a': bits:='000111101111101';
      'g': bits:='000111101111001';
      'e': bits:='000111110100111';
      '.': bits:='000000000000010';
    else bits:='000000000000000';
    end;
    for j:=0 to 4 do
      for k:=0 to 2 do
        if bits[j*3+k+1]='1' then begin
          r.x:=px+k*Scale; r.y:=py+j*Scale; r.w:=Scale; r.h:=Scale;
          SDL_FillRect(Display,@r,ink);
        end;
    Inc(px,4*Scale);
  end;
end;

procedure DrawEndButton(bx,by,bw,bh:integer; caption:string; centeredWidth:integer=0);
var r:TSDL_Rect;
    edgeColor, fillColor:Uint32;
begin
  fillColor:=SDL_MapRGB(Display^.format,30,70,48);
  edgeColor:=SDL_MapRGB(Display^.format,255,204,40);
  r.x:=bx; r.y:=by; r.w:=bw; r.h:=bh;
  SDL_FillRect(Display,@r,edgeColor);
  r.x:=bx+2; r.y:=by+2; r.w:=bw-4; r.h:=bh-4;
  SDL_FillRect(Display,@r,fillColor);
  if centeredWidth>0 then
    drawtext(caption,bx+(bw-centeredWidth) div 2,by+(bh-25) div 2)
  else drawtext(caption,bx+12,by+6);
end;

// Test 31.9: unmistakable PC-meld viewing state; preserve existing button geometry.
procedure DrawActivePCButton(bx,by,bw,bh:integer; caption:string);
var r:TSDL_Rect;
    edgeColor, fillColor:Uint32;
begin
  fillColor:=SDL_MapRGB(Display^.format,150,25,25);
  edgeColor:=SDL_MapRGB(Display^.format,255,204,40);
  r.x:=bx; r.y:=by; r.w:=bw; r.h:=bh;
  SDL_FillRect(Display,@r,edgeColor);
  r.x:=bx+2; r.y:=by+2; r.w:=bw-4; r.h:=bh-4;
  SDL_FillRect(Display,@r,fillColor);
  drawtext(caption,bx+12,by+6);
end;

procedure DrawPendingOutline(const cardRect:TSDL_Rect);
var edge:TSDL_Rect;
    gold:Uint32;
begin
  gold:=SDL_MapRGB(Display^.format,255,204,40);
  edge.x:=cardRect.x; edge.y:=cardRect.y;
  edge.w:=cardRect.w; edge.h:=2;
  SDL_FillRect(Display,@edge,gold);
  edge.y:=cardRect.y+cardRect.h-2;
  SDL_FillRect(Display,@edge,gold);
  edge.x:=cardRect.x; edge.y:=cardRect.y;
  edge.w:=2; edge.h:=cardRect.h;
  SDL_FillRect(Display,@edge,gold);
  edge.x:=cardRect.x+cardRect.w-2;
  SDL_FillRect(Display,@edge,gold);
end;

// Added 10/30/2026 - Blue border indicates locked hand cards.
procedure DrawLockedOutline(const cardRect:TSDL_Rect);
var edge:TSDL_Rect;
    blue:Uint32;
begin
  blue:=SDL_MapRGB(Display^.format,65,180,255);
  edge.x:=cardRect.x; edge.y:=cardRect.y;
  edge.w:=cardRect.w; edge.h:=2;
  SDL_FillRect(Display,@edge,blue);
  edge.y:=cardRect.y+cardRect.h-2;
  SDL_FillRect(Display,@edge,blue);
  edge.x:=cardRect.x; edge.y:=cardRect.y;
  edge.w:=2; edge.h:=cardRect.h;
  SDL_FillRect(Display,@edge,blue);
  edge.x:=cardRect.x+cardRect.w-2;
  SDL_FillRect(Display,@edge,blue);
end;

// Select a representative in the temporary draw list only. The actual
// cards, their positions and the expanded fan keep their original order.
procedure PreparePCWildTops;
var first,last,p,idx,slot,red,black,jokers,chosen,tmpIndex:integer;
    collapsed:boolean;
begin
  first:=1;
  while first<=meldDrawCount do
  begin
    slot:=Cards[meldDrawOrder[first]].owner;
    last:=first;
    while (last<meldDrawCount) and (Cards[meldDrawOrder[last+1]].owner=slot) do Inc(last);
    if (slot>600) and (last-first>=6) then
    begin
      red:=0; black:=0; jokers:=0; collapsed:=True;
      for p:=first to last do
      begin
        idx:=meldDrawOrder[p];
        if (Cards[idx].Rect.x<>Cards[meldDrawOrder[first]].Rect.x) or
           (Cards[idx].Rect.y<>Cards[meldDrawOrder[first]].Rect.y) then
        begin collapsed:=False; Break; end;
        case Cards[idx].CardCode of
          496,497: red:=p;
          498,499: black:=p;
          500: Inc(jokers);
          else begin collapsed:=False; Break; end;
        end;
      end;
      if collapsed then
      begin
        chosen:=red;
        if (jokers>0) and (black>0) then chosen:=black;
        if chosen>0 then
        begin
          tmpIndex:=meldDrawOrder[last];
          meldDrawOrder[last]:=meldDrawOrder[chosen];
          meldDrawOrder[chosen]:=tmpIndex;
        end;
      end;
    end;
    first:=last+1;
  end;
end;

// Report the first hand intersection per PC slot only when the set changes.
procedure TracePCHandOverlap;
var p,h,j,idx,slot,handCount:integer;
    hand:array[1..MAX] of integer;
    hits:string;
    leftRect,rightRect:TSDL_Rect;
begin
  handCount:=0; hits:='';
  for h:=1 to MAX do
    if (Cards[h].owner=OWNER_PLAYER) and (h<>ExcludedCardIndex) and
       (h<>DraggedCardIndex) then
    begin Inc(handCount); hand[handCount]:=h; end;
  slot:=-1;
  for p:=1 to meldDrawCount do
  begin
    idx:=meldDrawOrder[p];
    if Cards[idx].owner=slot then Continue;
    leftRect:=Cards[idx].Rect;
    for j:=1 to handCount do
    begin
      rightRect:=Cards[hand[j]].Rect;
      if (leftRect.x<rightRect.x+rightRect.w) and (rightRect.x<leftRect.x+leftRect.w) and
         (leftRect.y<rightRect.y+rightRect.h) and (rightRect.y<leftRect.y+leftRect.h) then
      begin
        slot:=Cards[idx].owner;
        hits:=hits+' '+IntToStr(slot);
        Break;
      end;
    end;
  end;
  if hits=lastPCHandOverlap then Exit;
  lastPCHandOverlap:=hits;
  if hits<>'' then
    SambaWriteDiagnostic('Samba_PC_Visibility.log','TracePCHandOverlap',
      FormatDateTime('yyyy-mm-dd hh:nn:ss',Now)+' | S'+IntToStr(StockPileCount)+
      ' | PC foreground over hand | slots:'+hits);
end;

procedure DrawMeldLayer;
var n,k,sortIndex,sambaIndex:integer;
begin
    // Stage 20: Render each collapsed Samba at its place in the established
    // meld stack order. The lower row is drawn later and therefore covers
    // any overlap from an upper-row Samba, just like ordinary canastas.
    FillChar(sambaAlreadyDrawn,SizeOf(sambaAlreadyDrawn),0);
    for k:=1 to meldDrawCount do
    begin
      n:=meldDrawOrder[k];
      scan:=Cards[n].owner;
      runValid:=True;
       sambaCount:=0;
       if (scan>=500) and (scan<=699) and (getcount(scan)>=7) then
         for sortIndex:=1 to MAX do
          if Cards[sortIndex].owner=scan then
          begin
            if Cards[sortIndex].SequenceFlag<>1 then runValid:=False;
             if sambaCount<MAX then
            begin
              Inc(sambaCount);
              sambaCards[sambaCount]:=sortIndex;
            end;
          end;
      if runValid and (sambaCount>=7) then
       begin
         for sambaIndex:=1 to sambaCount-1 do
           for sortIndex:=sambaIndex+1 to sambaCount do
            if Cards[sambaCards[sortIndex]].CardCode>Cards[sambaCards[sambaIndex]].CardCode then
            begin
              swapCard:=sambaCards[sambaIndex];
              sambaCards[sambaIndex]:=sambaCards[sortIndex];
              sambaCards[sortIndex]:=swapCard;
            end;
        runTop:=sambaCards[1]; runBottom:=sambaCards[sambaCount];
        if abs(Cards[runTop].Rect.x-Cards[runBottom].Rect.x)<20 then
        begin
          if not sambaAlreadyDrawn[scan] then
          begin
            sambaAlreadyDrawn[scan]:=True;
            stackTopY:=Cards[runTop].Rect.y;
            endpointSource.x:=0; endpointSource.y:=0;
            endpointSource.w:=Cards[runTop].iFront^.w;
            endpointSource.h:=30;
            endpointDest:=Cards[runTop].Rect;
            endpointDest.y:=stackTopY;
            SDL_BlitSurface(Cards[runTop].iFront,@endpointSource,Display,@endpointDest);
            for sambaIndex:=2 to sambaCount-1 do
             begin
               endpointSource.x:=0; endpointSource.y:=0;
              endpointSource.w:=Cards[sambaCards[sambaIndex]].iFront^.w;
              endpointSource.h:=5;
              endpointDest:=Cards[sambaCards[sambaIndex]].Rect;
              endpointDest.x:=Cards[runTop].Rect.x;
              endpointDest.y:=stackTopY+30+(sambaIndex-2)*5;
              SDL_BlitSurface(Cards[sambaCards[sambaIndex]].iFront,
                              @endpointSource,Display,@endpointDest);
            end;
            endpointDest:=Cards[runBottom].Rect;
            endpointDest.x:=Cards[runTop].Rect.x;
            endpointDest.y:=stackTopY+30+(sambaCount-2)*5;
            SDL_BlitSurface(Cards[runBottom].iFront,nil,Display,@endpointDest);
          end;
          Continue; // Do not repaint individual collapsed cards over the stack.
        end;
      end;
      varLine:=Cards[n].Rect;
      SDL_BlitSurface(Cards[n].iFront,nil,Display,@varLine);
      MarkMixedTop(k);
    end;

    // The intentional hover fan is painted above other PC melds.
    // Its collapsed layout and all neighbouring anchors remain unchanged.
    if ShowPCMelds and (PCFanAnchorRect.w>0) and
       (hoverPCMeldCard>0) and (hoverPCMeldCard<=MAX) and
       (Cards[hoverPCMeldCard].owner>=600) and not endHandViewActive then
    begin
      pcFanCount:=0;
      for n:=1 to MAX do
        if (n<>ExcludedCardIndex) and (Cards[n].owner=Cards[hoverPCMeldCard].owner) then
        begin Inc(pcFanCount); pcFanOrder[pcFanCount]:=n; end;
      for n:=2 to pcFanCount do
      begin
        tmp:=pcFanOrder[n]; k:=n-1;
        while (k>=1) and (Cards[pcFanOrder[k]].Rect.x>Cards[tmp].Rect.x) do
        begin pcFanOrder[k+1]:=pcFanOrder[k]; Dec(k); end;
        pcFanOrder[k+1]:=tmp;
      end;
      for k:=1 to pcFanCount do
      begin
        n:=pcFanOrder[k];
        varLine:=Cards[n].Rect;
        SDL_BlitSurface(Cards[n].iFront,nil,Display,@varLine);
      end;
    end;

end;

begin

  if CardIdx=0 then
  begin
   SDL_BlitSurface(background, nil, Display, nil);

   // Draw stock, discard pile, and meld-placement highlights.
   if (ShowStockPile) then  DrawPlacement(Display,PlacementImage,StockPileRect);
   if (ShowDiscardPile) then  DrawPlacement(Display,PlacementImage,DiscardPileRect);
   if DraggedCardIndex>0 then
     for n:=501 to 599 do
       if MeldTargets[n].w>0 then DrawPlacement(Display,PlacementImage,MeldTargets[n]);
   if AddToMeldRect.x>0 then
   begin
     DrawPlacement(Display,PlacementImage,AddToMeldRect);
   end;
        // Render all visible cards
    i:=TopStockIndex;
    for n:=1 to max do
    begin
      if (n<>ExcludedCardIndex) and ((DraggedCardIndex=0) or (n<>DraggedCardIndex)) and
       (not ((PCGoingOut or PlayerGoingOut or
         (ShowPCMelds and StockExhausted and not stockEndAwaitingConfirm)) and
         (not endHandReviewActive) and
         (((endHandViewActive) and
           ((Cards[n].owner=OWNER_PLAYER) or (Cards[n].owner=OWNER_PC) or
            (Cards[n].owner>6) or
            (endHandReviewCardOwner[n]=endHandReviewOwner))) or
          ((not endHandViewActive) and
           ((Cards[n].owner=OWNER_PLAYER) or (Cards[n].owner=OWNER_PC)))))) then
      begin
        if (Cards[n].owner=OWNER_STOCK) and ((n=i) or (n=NextStockIndex)) then
        begin
          if n=DraggedCardIndex then
            SDL_BlitSurface(Cards[n].iFront, nil, Display, @Cards[n].Rect)
          else
            SDL_BlitSurface(Cards[n].iBack, nil, Display, @Cards[n].Rect);
        end
        else
        if (Cards[n].owner=OWNER_DISCARD) and Cards[n].IsRotated then
        begin
          SDL_BlitSurface(Cards[n].iFront, nil, Display, @Cards[n].Rect);
        end
        else
        if (Cards[n].owner=OWNER_PC) and (Cards[n].rect.x<display^.w) and
           (not pcPickupRevealActive) then
        begin
          if (endHandReviewActive and (endHandReviewOwner=OWNER_PC)) or
             (pcPickupRevealActive and pcPickupRevealCard[n]) then
            SDL_BlitSurface(Cards[n].iFront, nil, Display, @Cards[n].Rect)
          else
            SDL_BlitSurface(Cards[n].iBack, nil, Display, @Cards[n].Rect);
        end
        else if (((Cards[n].owner>6) and (Cards[n].owner<500) and
                  (not (ShowPCMelds and (Cards[n].owner>=500) and
                        (Cards[n].owner<600))))) then
          begin
            SDL_BlitSurface(Cards[n].iFront, nil, Display, @Cards[n].Rect);
          end;
        // Locked hand cards are drawn in a separate top-to-bottom pass below.
        // This prevents a later array entry from covering an earlier rank.
        if (pendingMeldGroup[n]>0) and (Cards[n].owner=OWNER_PLAYER) then
          DrawPendingOutline(Cards[n].Rect);
      end;

    end;
    // A sideways top card exposes the last upright discard above and below.
    // Skip intervening sideways cards and never expose a hidden hand card.
    n:=TopDiscardIndex;
    if (Cards[n].owner=OWNER_DISCARD) and Cards[n].IsRotated and
       (n<>ExcludedCardIndex) and (n<>DraggedCardIndex) then
    begin
      Dec(n);
      while n>0 do begin
        if (Cards[n].owner=OWNER_DISCARD) and not Cards[n].IsRotated and
           (n<>ExcludedCardIndex) and (n<>DraggedCardIndex) then begin
          SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
          Break;
        end;
        Dec(n);
      end;
    end;
    // The uncovered discard is always painted AFTER rotated covered wilds,
    // regardless of shuffled card-array indices. Otherwise a covered wild
    // with a higher index can incorrectly obscure the actual top discard.
    n:=TopDiscardIndex;
    if (n>=1) and (n<=MAX) and (Cards[n].owner=OWNER_DISCARD) and
       (n<>ExcludedCardIndex) and ((DraggedCardIndex=0) or (n<>DraggedCardIndex)) then
    begin
      discardBlitResult:=SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
      if pcDiscardRenderPending then
      begin
        pcDiscardRenderPending:=false;
      end;
    end;
    if pcDiscardRenderPending then
    begin
      pcDiscardRenderPending:=false;
    end;

    // Test 31.10: Draw unlocked hand cards in screen order. Unlocking must
    // change membership only, not make card headers disappear due to paint order.
    if layerDiagStage<>'' then layerDiagPaint:='';
    unlockedCount:=0;
    for n:=1 to MAX do
      if (n<>ExcludedCardIndex) and ((DraggedCardIndex=0) or (n<>DraggedCardIndex)) and (Cards[n].owner=OWNER_PLAYER) and
         (lockedGroupId[n]=0) and (not IsPickupFanCard(n)) and
         ((not (PCGoingOut or PlayerGoingOut or (ShowPCMelds and StockExhausted and not stockEndAwaitingConfirm))) or endHandReviewActive) then
      begin
        Inc(unlockedCount);
        unlockedOrder[unlockedCount]:=n;
      end;
    for n:=2 to unlockedCount do begin
      tmp:=unlockedOrder[n];
      k:=n-1;
      // 31.42 paint-order fix: horizontal fans sort by X first, even when
      // hand-placed cards differ slightly in Y; vertical stacks tie-break by Y.
      // Drag recency must not put a left card over its right-hand neighbor.
      while (k>=1) and
            ((Cards[unlockedOrder[k]].Rect.x>Cards[tmp].Rect.x) or
             ((Cards[unlockedOrder[k]].Rect.x=Cards[tmp].Rect.x) and
              (Cards[unlockedOrder[k]].Rect.y>Cards[tmp].Rect.y))) do begin
        unlockedOrder[k+1]:=unlockedOrder[k];
        Dec(k);
      end;
      unlockedOrder[k+1]:=tmp;
    end;
    for k:=1 to unlockedCount do begin
      n:=unlockedOrder[k];
      if layerDiagStage<>'' then
        layerDiagPaint:=layerDiagPaint+' U'+IntToStr(n);
      SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
      if pendingMeldGroup[n]>0 then DrawPendingOutline(Cards[n].Rect);
    end;

    // Keep the late draw-time repair consistent with countPoints.pas.
    // The former unconditional physical-ID fan reset was overwriting the
    // descending rank order of incomplete Sambas on EVERY redraw.
    for scan:=500 to next5slot do
      if (getcount(scan)>=3) and (getcount(scan)<7) then
      begin
        topIndex:=0;
        for n:=1 to MAX do
          if (Cards[n].owner=scan) and
             ((topIndex=0) or (Cards[n].Rect.x<Cards[topIndex].Rect.x)) then
            topIndex:=n;
        if topIndex>0 then
        begin
          slashX:=Cards[topIndex].Rect.x;
          // A suit run has distinct consecutive ranks and one suit.
          // Do not mistake a normal same-rank meld for a Samba.
          runSuit:=-1; runLow:=99; runHigh:=0; runValid:=True;
          for n:=1 to MAX do
            if Cards[n].owner=scan then
            begin
              if (Cards[n].CardCode<41) or (Cards[n].CardCode>144) then
                runValid:=False
              else
              begin
                if runSuit=-1 then runSuit:=Cards[n].CardCode mod 10
                else if runSuit<>Cards[n].CardCode mod 10 then runValid:=False;
                if (Cards[n].CardCode div 10)<runLow then runLow:=Cards[n].CardCode div 10;
                if (Cards[n].CardCode div 10)>runHigh then runHigh:=Cards[n].CardCode div 10;
                for i:=1 to MAX do
                  if (i<>n) and (Cards[i].owner=scan) and
                     (Cards[i].CardCode div 10=Cards[n].CardCode div 10) then
                    runValid:=False;
              end;
            end;
          if runHigh-runLow+1<>getcount(scan) then runValid:=False;
          wildCount:=0;
          for n:=1 to MAX do
            if Cards[n].owner=scan then
            begin
              if runValid then
                Cards[n].x:=slashX+34*(runHigh-Cards[n].CardCode div 10)
              else
              begin
                Cards[n].x:=slashX+34*wildCount;
                Inc(wildCount);
              end;
              Cards[n].Rect.x:=Cards[n].x;
            end;
        end;
      end;

    // Player horizontal melds paint left-to-right within each owner so every
    // rank corner remains visible. Row/owner order still controls stack overlap.
    // Paint melds by complete stack, not by individual card position.
    // Row 1 (lower on screen) must cover row 2 when they overlap.
    // A stack's bottommost Y identifies its row even when its upper cards
    // extend into the preceding row. Within a stack paint top to bottom,
    // preserving the visible rank/suit corners of the vertical fan.
    meldDrawCount:=0;
    for n:=1 to MAX do
      // Draw only the selected owner's melds; PC melds must never leak into player view.
      if (n<>ExcludedCardIndex) and (Cards[n].owner>=500) and
         (((not ShowPCMelds) and (Cards[n].owner<600)) or
          (ShowPCMelds and (Cards[n].owner>=600))) and
         ((not (PCGoingOut or PlayerGoingOut or StockExhausted)) or
          endHandReviewActive or (not endHandViewActive)) then
      begin
        Inc(meldDrawCount);
        meldDrawOrder[meldDrawCount]:=n;
      end;
    for n:=1 to meldDrawCount do
    begin
      meldBaseline[meldDrawOrder[n]]:=Cards[meldDrawOrder[n]].Rect.y;
      meldLeft[meldDrawOrder[n]]:=Cards[meldDrawOrder[n]].Rect.x;
      for k:=1 to meldDrawCount do
        if Cards[meldDrawOrder[k]].owner=Cards[meldDrawOrder[n]].owner then
        begin
          if Cards[meldDrawOrder[k]].Rect.y>meldBaseline[meldDrawOrder[n]] then
            meldBaseline[meldDrawOrder[n]]:=Cards[meldDrawOrder[k]].Rect.y;
          if Cards[meldDrawOrder[k]].Rect.x<meldLeft[meldDrawOrder[n]] then
            meldLeft[meldDrawOrder[n]]:=Cards[meldDrawOrder[k]].Rect.x;
        end;
    end;
    for n:=2 to meldDrawCount do
    begin
      tmp:=meldDrawOrder[n];
      k:=n-1;
      while (k>=1) and
            ((meldBaseline[meldDrawOrder[k]]>meldBaseline[tmp]) or
             ((meldBaseline[meldDrawOrder[k]]=meldBaseline[tmp]) and
              ((meldLeft[meldDrawOrder[k]]>meldLeft[tmp]) or
               ((meldLeft[meldDrawOrder[k]]=meldLeft[tmp]) and
                ((Cards[meldDrawOrder[k]].owner>Cards[tmp].owner) or
                 ((Cards[meldDrawOrder[k]].owner=Cards[tmp].owner) and
                  ((Cards[meldDrawOrder[k]].Rect.x>Cards[tmp].Rect.x) or
                   ((Cards[meldDrawOrder[k]].Rect.x=Cards[tmp].Rect.x) and
                    (Cards[meldDrawOrder[k]].Rect.y>Cards[tmp].Rect.y))))))))) do
      begin
        meldDrawOrder[k+1]:=meldDrawOrder[k];
        Dec(k);
      end;
      meldDrawOrder[k+1]:=tmp;
    end;
    if not ShowPCMelds then DrawMeldLayer;
    // 31.34: The player canasta fan is horizontal, but its original cards
    // have different Y coordinates from the collapsed vertical stack.
    // The general meld paint pass above sorts by Y first, which puts the
    // leftmost fan card ON TOP and conceals the following rank corners.
    // Repaint ONLY the currently expanded player's meld in ascending X:
    // each successive card covers the right portion of its predecessor,
    // leaving every next card's top-left rank/suit exposed.  This is a
    // visual-only overlay; the PC meld, hand and scoring paths are untouched.
    if (not ShowPCMelds) and (hoverPlayerMeldCard>0) and
       (hoverPlayerMeldCard<=MAX) and
       (Cards[hoverPlayerMeldCard].owner>=500) and
       (Cards[hoverPlayerMeldCard].owner<600) then
    begin
      meldDrawCount:=0;
      for n:=1 to MAX do
        if (n<>ExcludedCardIndex) and
           (Cards[n].owner=Cards[hoverPlayerMeldCard].owner) then
        begin
          Inc(meldDrawCount);
          meldDrawOrder[meldDrawCount]:=n;
        end;
      for n:=2 to meldDrawCount do
      begin
        tmp:=meldDrawOrder[n];
        k:=n-1;
        while (k>=1) and
              (Cards[meldDrawOrder[k]].Rect.x>Cards[tmp].Rect.x) do
        begin
          meldDrawOrder[k+1]:=meldDrawOrder[k];
          Dec(k);
        end;
        meldDrawOrder[k+1]:=tmp;
      end;
      for k:=1 to meldDrawCount do
      begin
        n:=meldDrawOrder[k];
        SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
        DrawWildCanastaSlash(n);
      end;
    end;

    // Changed 11/02/2026 - Render locked groups in screen order, not
    // internal card-array order. Higher cards must be drawn first so
    // each following card leaves its own 32-pixel rank header visible.
    lockedCount:=0;
    for n:=1 to MAX do
      if ((not (PCGoingOut or PlayerGoingOut or (ShowPCMelds and StockExhausted and not stockEndAwaitingConfirm))) or endHandReviewActive) and
         (n<>ExcludedCardIndex) and ((DraggedCardIndex=0) or (n<>DraggedCardIndex)) and (Cards[n].owner=OWNER_PLAYER) and
         (lockedGroupId[n]<>0) and (not IsPickupFanCard(n)) then begin
        inc(lockedCount); lockedOrder[lockedCount]:=n;
      end;
    // 31.15: horizontal fans paint left to right; vertical stacks top to bottom.
    // Equal Y previously used shuffled card-array order, concealing rank headers.
    for n:=2 to lockedCount do begin
      tmp:=lockedOrder[n];
      k:=n-1;
      // 31.18: use the same stable placement priority as unlocked cards.
      // Locking changes membership, never the order in which cards overlap.
      // Within a locked group, the physical stack order wins over
      // recent drag priority. Otherwise the newly attached card can be
      // painted last and cover the rank headers of cards below it.
      while (k>=1) and
            ((Cards[lockedOrder[k]].Rect.x>Cards[tmp].Rect.x) or
             ((Cards[lockedOrder[k]].Rect.x=Cards[tmp].Rect.x) and
              (Cards[lockedOrder[k]].Rect.y>Cards[tmp].Rect.y))) do begin
        lockedOrder[k+1]:=lockedOrder[k];
        dec(k);
      end;
      lockedOrder[k+1]:=tmp;
    end;
    for k:=1 to lockedCount do begin
      n:=lockedOrder[k];
      if layerDiagStage<>'' then
        layerDiagPaint:=layerDiagPaint+' L'+IntToStr(n);
      SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
      DrawLockedOutline(Cards[n].Rect);
      if pendingMeldGroup[n]>0 then DrawPendingOutline(Cards[n].Rect);
    end;

    // Final mixed-canasta representative: paint AFTER all card layers.
    // The review paints other card layers after the meld fan, so do
    // not rely on swapcards or a previous paint order to expose the right card.
    // The visible representative is always an actual natural card in the meld.
    for scan:=500 to next5slot do
    begin
      wildCount:=0; jokerCount:=0; blackTwoCount:=0;
      topIndex:=0; redTwoCount:=0; naturalCount:=0;
      for k:=1 to meldDrawCount do
      begin
        n:=meldDrawOrder[k];
        if Cards[n].owner=scan then
        begin
          Inc(wildCount);
          topIndex:=n; // Last drawn card is the visible collapsed top.
           // Include Joker type 500 and wild-marked natural cards.
           // This is the final overlay scan, separate from the slash routine.
           if (Cards[n].CardCode=500) or (Cards[n].joker=1) or
             ((Cards[n].CardCode>400) and (Cards[n].CardCode<500)) then
            Inc(jokerCount);
          if (Cards[n].joker=0) and (Cards[n].CardCode>32) and (Cards[n].CardCode<400) then
          begin
            if not IsRedCard(Cards[n].CardCode) then
              blackTwoCount:=n // Prefer a black natural representative.
            else if redTwoCount=0 then redTwoCount:=n;
          end;
        end;
      end;
      if (wildCount>=6) and (redTwoCount>0) and
         (Cards[redTwoCount].CardCode>=120) and (Cards[redTwoCount].CardCode<130) then
        TraceQueenDraw('OVERLAY',
          'slot='+IntToStr(scan)+' count='+IntToStr(wildCount)+
          ' wild='+IntToStr(jokerCount)+' red='+IntToStr(redTwoCount)+
          ' black='+IntToStr(blackTwoCount)+' top='+IntToStr(topIndex)+
          ' topType='+IntToStr(Cards[topIndex].CardCode)+
          ' review='+BoolToStr(endHandReviewActive,True)+
          ' out='+BoolToStr(PlayerGoingOut,True));
      if (wildCount>=7) and (jokerCount>0) and (topIndex>0) and
         ((hoverPlayerMeldCard=0) or
          (Cards[hoverPlayerMeldCard].owner<>scan)) then
      begin
        if blackTwoCount>0 then naturalCount:=blackTwoCount
        else naturalCount:=redTwoCount;
        if naturalCount>0 then
        begin
          // Paint the complete representative and full diagonal slash.
          // Cards in lower meld rows are repainted afterward so they
          // naturally obscure only the covered portion of this card.
          // During the going-out review, the collapsed fan's last-painted
          // card may be lower than the row baseline. The FIRST (highest Y)
          // card of the stack is at the shared meld-row baseline. Draw the
          // representative there without changing any stored card position.
          representativeRect:=Cards[topIndex].Rect;
          if endHandReviewActive then
            for scanCard:=1 to meldDrawCount do
            begin
              n:=meldDrawOrder[scanCard];
              if (Cards[n].owner=scan) and
                 (Cards[n].Rect.y>representativeRect.y) then
                representativeRect.y:=Cards[n].Rect.y;
            end;
          slashRect:=Cards[naturalCount].Rect;
          SDL_BlitSurface(Cards[naturalCount].iFront,nil,Display,@representativeRect);
          Cards[naturalCount].Rect:=representativeRect;
          if (Cards[naturalCount].CardCode>=120) and (Cards[naturalCount].CardCode<130) then
            TraceQueenDraw('REPRESENTATIVE',
              'slot='+IntToStr(scan)+' card='+IntToStr(naturalCount)+
              ' type='+IntToStr(Cards[naturalCount].CardCode)+
               ' wildFlag='+IntToStr(Cards[naturalCount].joker)+
              ' blackAvailable='+BoolToStr(blackTwoCount>0,True)+
              ' rect='+IntToStr(Cards[naturalCount].Rect.x)+','+
                IntToStr(Cards[naturalCount].Rect.y)+
              ' target='+IntToStr(Cards[topIndex].Rect.x)+','+
                IntToStr(Cards[topIndex].Rect.y));
          if blackTwoCount=0 then DrawWildCanastaSlash(naturalCount);
          Cards[naturalCount].Rect:=slashRect;
          // Restore the foreground row without clipping the slash geometry.
          // Repaint complete foreground melds in established order, not only
          // cards whose individual rectangles intersect the representative.
          // Otherwise skipped cards can be covered by later neighbors.
          for scanCard:=1 to meldDrawCount do
          begin
            n:=meldDrawOrder[scanCard];
            if (Cards[n].owner<>scan) and
               (meldBaseline[n]>representativeRect.y+35) and
               (meldLeft[n]<representativeRect.x+representativeRect.w) and
               (meldLeft[n]+Cards[n].Rect.w>representativeRect.x) then
              begin
                SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
                MarkMixedTop(scanCard);
              end;
          end;
        end;
      end
      else if endHandReviewActive and (wildCount>=7) and
              (jokerCount=0) and (topIndex>0) and
              ((hoverPlayerMeldCard=0) or
               (Cards[hoverPlayerMeldCard].owner<>scan)) then
      begin
        // Pure completed canastas need the same review-only baseline as
        // mixed canastas. Their collapsed fan's last-painted card is not
        // necessarily at the top of the meld row.
        representativeRect:=Cards[topIndex].Rect;
        for scanCard:=1 to meldDrawCount do
        begin
          n:=meldDrawOrder[scanCard];
          if (Cards[n].owner=scan) and
             (Cards[n].Rect.y>representativeRect.y) then
            representativeRect.y:=Cards[n].Rect.y;
        end;
        SDL_BlitSurface(Cards[topIndex].iFront,nil,Display,@representativeRect);
        // Restore complete foreground melds, including cards outside the
        // representative intersection, to preserve their fan order.
        for scanCard:=1 to meldDrawCount do
        begin
          n:=meldDrawOrder[scanCard];
          if (Cards[n].owner<>scan) and
               (meldBaseline[n]>representativeRect.y+35) and
               (meldLeft[n]<representativeRect.x+representativeRect.w) and
               (meldLeft[n]+Cards[n].Rect.w>representativeRect.x) then
            begin
              SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
              MarkMixedTop(scanCard);
            end;
        end;
      end;
    end;

    // Stage 4: Restore every incomplete human meld as a complete horizontal
    // fan after the completed-canasta representative overlays.  The overlay
    // restoration above may repaint individual cards from another meld and
    // cover their right-hand neighbors.  Repainting each complete fan in
    // row order (upper before lower) makes the final visible corners stable.
    // Coordinates, ownership, scoring and completed-canasta tops are unchanged.
    // Remaining-hand inspection must show only the saved hand, not melds.
    if (not ShowPCMelds) and (not endHandViewActive) then
      for k:=1 to meldDrawCount do
      begin
        n:=meldDrawOrder[k];
        if (Cards[n].owner>=500) and (Cards[n].owner<600) and
           (getcount(Cards[n].owner)<7) then
        begin
          SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
        end;
      end;

    // On a completely crowded table the arranged hand takes foreground
    // priority. The normal non-overlapping plan never needs this repair.
    if HandArrangementOverlay and (not endHandViewActive) and
       (not bDisplayPoints) and (not PCGoingOut) and (not PlayerGoingOut) then
    begin
      unlockedCount:=0;
      for n:=1 to MAX do
        if (Cards[n].owner=OWNER_PLAYER) and (n<>DraggedCardIndex) and
           (n<>ExcludedCardIndex) and (not IsPickupFanCard(n)) and
           ((lockedGroupId[n]<>0) or (handPaintOrder[n]=0)) then begin
          Inc(unlockedCount); unlockedOrder[unlockedCount]:=n;
        end;
      for n:=2 to unlockedCount do begin
        tmp:=unlockedOrder[n]; k:=n-1;
        while (k>=1) and
          ((Cards[unlockedOrder[k]].Rect.x>Cards[tmp].Rect.x) or
           ((Cards[unlockedOrder[k]].Rect.x=Cards[tmp].Rect.x) and
            (Cards[unlockedOrder[k]].Rect.y>Cards[tmp].Rect.y))) do begin
          unlockedOrder[k+1]:=unlockedOrder[k]; Dec(k);
        end;
        unlockedOrder[k+1]:=tmp;
      end;
      for k:=1 to unlockedCount do begin
        n:=unlockedOrder[k];
        SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
        if lockedGroupId[n]<>0 then DrawLockedOutline(Cards[n].Rect);
        if pendingMeldGroup[n]>0 then DrawPendingOutline(Cards[n].Rect);
      end;
    end;
    // v32.5: Keep every manually released hand card above the normal
    // hand/meld layers, in release order. Moving another card must not
    // send previously moved cards behind the dealt hand. AH resets this.
    unlockedCount:=0;
    for n:=1 to MAX do
      if (n<>ExcludedCardIndex) and ((DraggedCardIndex=0) or (n<>DraggedCardIndex)) and
         (Cards[n].owner=OWNER_PLAYER) and (lockedGroupId[n]=0) and
         (handPaintOrder[n]>0) and (not IsPickupFanCard(n)) and
         ((not (PCGoingOut or PlayerGoingOut or (ShowPCMelds and StockExhausted and not stockEndAwaitingConfirm))) or endHandReviewActive) then
      begin
        Inc(unlockedCount);
        unlockedOrder[unlockedCount]:=n;
      end;
    for n:=2 to unlockedCount do
    begin
      tmp:=unlockedOrder[n];
      k:=n-1;
      // v32.10: Stable ascending release order: older moved cards are
      // painted first, and the newest released card is painted last.
      // v32.9 reversed this comparison and put the first card on top.
      // Tie-break by card index for deterministic rendering.
      while (k>=1) and
            ((handPaintOrder[unlockedOrder[k]]>handPaintOrder[tmp]) or
             ((handPaintOrder[unlockedOrder[k]]=handPaintOrder[tmp]) and
              (unlockedOrder[k]>tmp))) do
      begin
        unlockedOrder[k+1]:=unlockedOrder[k];
        Dec(k);
      end;
      unlockedOrder[k+1]:=tmp;
    end;
    for k:=1 to unlockedCount do
    begin
      n:=unlockedOrder[k];
      SDL_BlitSurface(Cards[n].iFront,nil,Display,@Cards[n].Rect);
      if pendingMeldGroup[n]>0 then DrawPendingOutline(Cards[n].Rect);
    end;
    WriteLayerSnapshot;

    if (TurnDrawCounter>=1) and (TurnDrawCounter<=3) and (not endHandViewActive) and (not bDisplayPoints) and
       (not PCGoingOut) and (not PlayerGoingOut) then
    begin
      DrawPickupFan(ExcludedCardIndex);
      DrawPickupArrow;
    end;

    // Paint the PC once, after locked groups, manual placements and pickup cards.
    if ShowPCMelds then
    begin
      PreparePCWildTops;
      if not (endHandViewActive or bDisplayPoints or PCGoingOut or PlayerGoingOut) then
        TracePCHandOverlap
      else lastPCHandOverlap:='';
      DrawMeldLayer;
    end
    else lastPCHandOverlap:='';

    // Test 22: The PC pickup notice shows all revealed cards together,
    // followed by tightly overlapped backs. This is presentation only:
    // no card ownership, identity, or actual hand position is modified.
    if pcPickupRevealActive then
    begin
      revealCount:=0;
      concealCount:=0;
      pcCardW:=78;
      pcDrawY:=10;
      pcDrawX:=240;
      pcDrawRight:=display^.w-330;
      if pcDrawRight<pcDrawX+pcCardW then pcDrawRight:=pcDrawX+pcCardW;
      for n:=1 to MAX do
        if Cards[n].owner=OWNER_PC then
        begin
          if pcPickupRevealCard[n] then
          begin
            Inc(revealCount);
            pcDrawOrder[revealCount]:=n;
          end
          else Inc(concealCount);
        end;
      // Keep the existing 30-pixel spacing for visible ranks, including 10s.
      for k:=1 to revealCount do
      begin
        n:=pcDrawOrder[k];
        if pcDrawX+pcCardW<=pcDrawRight then
        begin
          varLine:=Cards[n].Rect;
          varLine.x:=pcDrawX;
          varLine.y:=pcDrawY;
          SDL_BlitSurface(Cards[n].iFront,nil,Display,@varLine);
        end;
        Inc(pcDrawX,30);
      end;
      if revealCount>0 then Inc(pcDrawX,8);
      shownConceal:=0;
      for n:=1 to MAX do
        if (Cards[n].owner=OWNER_PC) and (not pcPickupRevealCard[n]) then
        begin
          if pcDrawX+pcCardW<=pcDrawRight then
          begin
            varLine:=Cards[n].Rect;
            varLine.x:=pcDrawX;
            varLine.y:=pcDrawY;
            SDL_BlitSurface(Cards[n].iBack,nil,Display,@varLine);
            Inc(shownConceal);
            Inc(pcDrawX,9);
          end;
        end;
      // The count includes ALL concealed cards, even if space is limited.
      drawtext('Hidden: '+IntToStr(concealCount),240,145);
    end;

    // Test 28: Arrange the remaining cards by rank into compact, fanned
    // groups, as with the melds. Only draw; never alter card ownership.
    if (PCGoingOut or PlayerGoingOut or StockExhausted) and endHandViewActive then
    begin
      begin
        // Group by actual rank (not suit) and sort within each group.
        // Use local block variables declared in the draw routine below.
        DrawSortedEndHand;
      end;
      if endHandReviewOwner=OWNER_PLAYER then
        drawtext(TableName(CurrentOptions.PlayerName,125)+' cards left in hand: -'+IntToStr(endHandReviewPoints),16,420)
      else
        drawtext('PC cards left in hand: -'+IntToStr(endHandReviewPoints),16,420);
    end;

      drawtext(inttostr(StockPileCount)+'      '+inttostr(DiscardPileCount)+' ('+inttostr(RequiredPickupMatches)+')',10,136);
      if (RequiredPickupMatches=3) and (not pcHandInspectActive) then
        DrawFrozenLabel(205,136);
      // Test 31.6: Compose ONE status line. Drawing two independent strings
      // at fixed x positions caused the pending-points and opening-meld
      // reminder to overwrite each other as the instruction grew.
      statusLine:='';
      openingLine:='';
      if GameInProgress and (not PlayerGoingOut) and
         (not PCGoingOut) and (not bDisplayPoints) then
      begin
        // A pending PASS is the only available turn action. Never append
        // ordinary draw/discard prompts to its instruction.
        if (TurnDrawCounter=3) and (PendingPassCard<>0) and GoOutMenuVisible then
        begin
          if (Trim(sInfo)='') or (Trim(sInfo)='0') then
            statusLine:='Click PASS to end your turn.'
          else statusLine:=sInfo;
        end
        else if (TurnDrawCounter=3) and OnlyBlackThreesLeft(OWNER_PLAYER) and
                HasGoingOutCanastas(OWNER_PLAYER) and (not MeldPopupShown) then
          statusLine:='Only black threes remain. Click GO OUT to finish.'
        else if TurnDrawCounter=3 then
        begin
          if UseGerman then
          begin
            if (Pos('Karte ablegen',sInfo)>0) or
               (Pos('Karte abwerfen',sInfo)>0) then statusLine:=sInfo
            else if Trim(sInfo)='' then statusLine:='Karte ablegen'
            else statusLine:=sInfo+'  Karte ablegen';
          end
          else if (PendingPassCard<>0) or (Pos('discard a card',sInfo)>0) then statusLine:=sInfo
          else if Trim(sInfo)='' then statusLine:='discard a card'
          else statusLine:=sInfo+'  discard a card';
        end
        else if TurnDrawCounter<3 then
        begin
          if UseGerman then
          begin
            if Pos('Karten ziehen',sInfo)>0 then statusLine:=sInfo
            else if Trim(sInfo)='' then statusLine:=IntToStr(3-TurnDrawCounter)+' Karten ziehen'
            else statusLine:=sInfo+'  '+IntToStr(3-TurnDrawCounter)+' Karten ziehen';
          end
          else statusLine:='draw '+IntToStr(3-TurnDrawCounter)+' cards';
        end
        else statusLine:=sInfo;
        if (PendingPassCard=0) and
           ((PlayerOpeningMinimum>15) or (PCOpeningMinimum>15)) then
        begin
          if UseGerman then openingLine:='Eroeffnung:'
          else openingLine:='Opening meld:';
          if PlayerOpeningMinimum>15 then
          begin
            if UseGerman then openingLine:=openingLine+' Spieler '
            else openingLine:=openingLine+' You ';
            pendingPoints:=PendingMeldPoints;
            openingLine:=openingLine+IntToStr(pendingPoints)+' of '+IntToStr(PlayerOpeningMinimum);
            if pendingPoints>=PlayerOpeningMinimum then openingLine:=openingLine+' Ready'
            else openingLine:=openingLine+' Need '+IntToStr(PlayerOpeningMinimum-pendingPoints);
          end;
          if PCOpeningMinimum>15 then
            openingLine:=openingLine+' PC '+IntToStr(PCOpeningMinimum);
        end;
        if openingLine<>'' then
        begin
          if statusLine<>'' then statusLine:=statusLine+'   '+openingLine
          else statusLine:=openingLine;
        end;
      end
      else if stockEndAwaitingConfirm then
        statusLine:='Hand ended - Stock exhausted. Neither player went out. Inspect cards, then End Hand.'
      else if not (PCGoingOut or PlayerGoingOut or StockExhausted or bDisplayPoints) then
        statusLine:=sInfo;
      // The opening announcement temporarily REPLACES the regular instruction.
      // Do not draw a second line: the player's cards occupy the space below.
      // Once the player begins drawing, restore the usual draw/status instruction.
      if (OpeningInstruction<>'') and (TurnDrawCounter>1) and (TurnDrawCounter<>4) then
        OpeningInstruction:='';
      if (OpeningInstruction<>'') and (TurnDrawCounter=1) then
        statusLine:=OpeningInstruction;
      if not (PCGoingOut or PlayerGoingOut or StockExhausted or bDisplayPoints) then
      begin
        // Optional indicators are painted separately in the smaller font.
        if StockRefillLimit<0 then
          refillLine:='Refills '+IntToStr(StockRefillsUsed)+' of Unlimited'
        else refillLine:='Refills '+IntToStr(StockRefillsUsed)+' of '+IntToStr(StockRefillLimit);
      end;
      if statusLine<>'' then drawtext(statusLine,10,158);
      if not (PCGoingOut or PlayerGoingOut or StockExhausted or bDisplayPoints) then
      begin
        statusX:=10+StatusWidth(statusLine)+18;
        statusRight:=Display^.w-20;
        if pcHandInspectActive and (RequiredPickupMatches=3) and (statusX+70<statusRight) then
        begin
          DrawFrozenLabel(statusX,160);
          Inc(statusX,76);
        end;
        if statusX+Round(StatusWidth(refillLine)*0.72)<statusRight then
          drawtext(refillLine,statusX,161,true);
      end;
      DrawPoints;
      // F7 diagnostic overlay: 13 real PC cards, at the existing 30px
      // spacing, sorted for observation without changing actual hand order.
      // This is painted last so normal PC backs cannot conceal the reveal.
      if pcHandInspectActive then
      begin
        inspectCount:=0;
        for n:=1 to MAX do
          if Cards[n].owner=OWNER_PC then
          begin
            Inc(inspectCount);
            inspectOrder[inspectCount]:=n;
          end;
        // Sort by encoded card type, then physical identity for duplicates.
        for inspectI:=2 to inspectCount do
        begin
          inspectTemp:=inspectOrder[inspectI];
          inspectJ:=inspectI-1;
          while (inspectJ>=1) and
                ((Cards[inspectOrder[inspectJ]].CardCode>Cards[inspectTemp].CardCode) or
                 ((Cards[inspectOrder[inspectJ]].CardCode=Cards[inspectTemp].CardCode) and
                  (Cards[inspectOrder[inspectJ]].physicalId>Cards[inspectTemp].physicalId))) do
          begin
            inspectOrder[inspectJ+1]:=inspectOrder[inspectJ];
            Dec(inspectJ);
          end;
          inspectOrder[inspectJ+1]:=inspectTemp;
        end;
        inspectMaxOffset:=inspectCount-13;
        if inspectMaxOffset<0 then inspectMaxOffset:=0;
        if pcHandInspectOffset>inspectMaxOffset then
          pcHandInspectOffset:=inspectMaxOffset;
        if pcHandInspectOffset<0 then pcHandInspectOffset:=0;
        inspectLast:=pcHandInspectOffset+13;
        if inspectLast>inspectCount then inspectLast:=inspectCount;
        for inspectI:=pcHandInspectOffset+1 to inspectLast do
        begin
          n:=inspectOrder[inspectI];
          varLine:=Cards[n].Rect;
          varLine.x:=240+(inspectI-pcHandInspectOffset-1)*30;
          varLine.y:=10;
          SDL_BlitSurface(Cards[n].iFront,nil,Display,@varLine);
        end;
        // Small 18px inspection legend sits below cards (bottom y=130),
        // clear of the ordinary gameplay instruction line.
        EvaluatePCSamba(sambaSuit,sambaStart,sambaCount,sambaScore);
        if inspectCount>0 then
        begin
          sambaLegend:='F7 PC '+IntToStr(pcHandInspectOffset+1)+'-'+
            IntToStr(inspectLast)+' of '+IntToStr(inspectCount)+'   Samba: ';
          if sambaSuit>0 then
          begin
            case sambaSuit of
              1:sambaLegend:=sambaLegend+'D';
              2:sambaLegend:=sambaLegend+'H';
              3:sambaLegend:=sambaLegend+'S';
              4:sambaLegend:=sambaLegend+'C';
            end;
            // Rank 11-14 are J, Q, K, A. This is display-only.
            if sambaStart<=10 then
              sambaLegend:=sambaLegend+' '+IntToStr(sambaStart)
            else
              case sambaStart of
                11:sambaLegend:=sambaLegend+' J';
                12:sambaLegend:=sambaLegend+' Q';
                13:sambaLegend:=sambaLegend+' K';
                14:sambaLegend:=sambaLegend+' A';
              end;
            case sambaStart+6 of
              11:sambaLegend:=sambaLegend+'-J';
              12:sambaLegend:=sambaLegend+'-Q';
              13:sambaLegend:=sambaLegend+'-K';
              14:sambaLegend:=sambaLegend+'-A';
              else sambaLegend:=sambaLegend+'-'+IntToStr(sambaStart+6);
            end;
            sambaLegend:=sambaLegend+'  '+IntToStr(sambaCount)+
              ' of 7 Score:'+IntToStr(sambaScore);
          end
          else sambaLegend:=sambaLegend+'None';
          drawtext(sambaLegend,240,135,true);
        end
        else drawtext('F7 PC Hand  Empty',240,135,true);
      end;
      // Count PC cards placed outside the visible hand region.
      k:=0;
      for n:=1 to MAX do
        if (Cards[n].owner=OWNER_PC) and (Cards[n].rect.x>=display^.w) then Inc(k);
      // Test 17: Removed stray overflow-card text. PC card positioning unchanged.
      drawftext();


      // Overlay round-end scoring when the game finishes or scores are requested.
      // Overlay round-end scoring when the game finishes or scores are requested.
      // Display final scores
      if ((PCGoingOut) or (PlayerGoingOut) or (StockExhausted) or (bDisplayPoints)) and
         (not endHandReviewActive) and (not stockEndAwaitingConfirm) then
      begin
        // Added 11/02/2026 - Opaque backing panel keeps final scores
        // legible when melded cards extend into the score area.
        // Panel coordinates follow the existing score-text layout.
        DrawScoreBackingPanel;
        // Report early-meld fines in the hand score. Game already includes
        // these immediate deductions, so do not subtract them from Game again.
        if UseGerman then drawtext('HANDERGEBNIS',display^.w div 4+102,57)
                    else drawtext('FINAL HAND SCORE',display^.w div 4+92,57);
        drawtext(TableName(CurrentOptions.PlayerName,124),display^.w div 4+188,85);
        drawtext('PC',display^.w div 4+322,85);
        drawtext('Card values:',display^.w div 4+4,111);
        drawtext('Canasta bonus:',display^.w div 4+4,135);
        drawtext('Black 3s:',display^.w div 4+4,159);
        drawtext('Red 3s:',display^.w div 4+4,183);
        drawtext('Going out:',display^.w div 4+4,207);
        drawtext('Cards left:',display^.w div 4+4,231);
        drawtext('Penalties:',display^.w div 4+4,279);
        drawtext('HAND TOTAL:',display^.w div 4+4,303);
        drawtext(IntToStr(playerMeldCards),display^.w div 4+188,111);
        drawtext(IntToStr(pcMeldCards),display^.w div 4+322,111);
        drawtext(IntToStr(playerCanastaBonus),display^.w div 4+188,135);
        drawtext(IntToStr(pcCanastaBonus),display^.w div 4+322,135);
        drawtext(IntToStr(playerBlackThrees),display^.w div 4+188,159);
        drawtext(IntToStr(pcBlackThrees),display^.w div 4+322,159);
        drawtext(IntToStr(PlayerRedThreeScore),display^.w div 4+188,183);
        drawtext(IntToStr(PCRedThreeScore),display^.w div 4+322,183);
        if PlayerGoingOut then drawtext('300',display^.w div 4+188,207)
                           else drawtext('0',display^.w div 4+188,207);
        if PCGoingOut then drawtext('300',display^.w div 4+322,207)
                      else drawtext('0',display^.w div 4+322,207);
        drawtext(IntToStr(-PlayerRemainingHandPoints),display^.w div 4+188,231);
        drawtext(IntToStr(-PCRemainingHandPoints),display^.w div 4+322,231);
        drawtext(IntToStr(-playerEarlyMeldPenalties),display^.w div 4+188,279);
        drawtext('0',display^.w div 4+322,279);
        // Explicit reconciliation reveals any future discrepancy instead of
        // silently concealing it in the displayed total.
        drawtext('Adjustment:',display^.w div 4+4,255);
        drawtext(IntToStr(PlayerHandScore+playerEarlyMeldPenalties-playerMeldCards-playerCanastaBonus-
          playerBlackThrees-PlayerRedThreeScore+PlayerRemainingHandPoints-
          300*Ord(PlayerGoingOut)),display^.w div 4+188,255);
        drawtext(IntToStr(PCHandScore-pcMeldCards-pcCanastaBonus-
          pcBlackThrees-PCRedThreeScore+PCRemainingHandPoints-
          300*Ord(PCGoingOut)),display^.w div 4+322,255);
        drawtext(IntToStr(PlayerHandScore),display^.w div 4+188,303);
        drawtext(IntToStr(PCHandScore),display^.w div 4+322,303);
        if PCGoingOut then drawtext('PC Went Out',display^.w-273,205)
        else if PlayerGoingOut then drawtext(TableName(CurrentOptions.PlayerName,128)+' Went Out',display^.w-273,205);

      end;

      // Added 10/30/2026 - Draw mouse-clickable end-of-round buttons.
      // The original keyboard W/Escape shortcuts remain available.
      if ((PCGoingOut) or (PlayerGoingOut) or (StockExhausted) or (bDisplayPoints)) and
         (not endHandReviewActive) and (not stockEndAwaitingConfirm) then
      begin
        if (not PlayerWinsGame) and (not PCWinsGame) then
        begin
          // Changed 10/30/2026 - Move game-over buttons lower to avoid overlap.
          // New Game button (same operation as the existing W key).
          DrawEndButton(display^.w div 4+75,342,140,36,'New Hand');
        end;
        if (PlayerWinsGame) or (PCWinsGame) then
          DrawEndButton(display^.w div 4+155,342,140,36,'Exit Game')
        else DrawEndButton(display^.w div 4+235,342,140,36,'Exit Hand');
      end;

      if (UseGerman) then
      begin
        if (PlayerOpeningMinimum>50) and (FirstDrawCompleted=FALSE)
             then drawtext('SPIELER muss mit '+inttostr(PlayerOpeningMinimum)+' Punkten eroeffnen',display^.w div 4,450);

        if (PCOpeningMinimum>15) and (FirstDrawCompleted=FALSE)
             then drawtext('PC muss mit '+inttostr(PCOpeningMinimum)+' Punkten eroeffnen',display^.w div 4,475);
      end
      else
      begin
        if (PlayerOpeningMinimum>50) and (FirstDrawCompleted=FALSE)
             then drawtext(TableName(CurrentOptions.PlayerName,125)+' first meld is '+inttostr(PlayerOpeningMinimum)+' points',display^.w div 4,450);
        if (PCOpeningMinimum>15) and (FirstDrawCompleted=FALSE)
             then drawtext('PC first meld is '+inttostr(PCOpeningMinimum)+' points',display^.w div 4,475);
      end;


      // Show the Meld button
    if (MeldButtonRect.x>0) then
    begin
      // Widths follow the proportional glyph advances in drawtext.
      with MeldButtonRect do
        if UseGerman then DrawEndButton(x,y,w,h,'Melden',75)
        else DrawEndButton(x,y,w,h,'Meld',49);
    end;
    // Test 8: horizontal toolbar at the bottom; no controls over right-hand cards.
    if GameInProgress and (not PCGoingOut) and (not PlayerGoingOut)
       and (not bDisplayPoints) then
    begin
      if (meldUndoCount>0) then
        DrawEndButton(display^.w-1005,display^.h-55,145,36,'Undo Meld')
      else if HistoryNeedsOpening then
        DrawEndButton(display^.w-1005,display^.h-55,145,36,'Messages');
      DrawEndButton(display^.w-868,display^.h-55,181,36,'Arrange Hand');
      if lockGroupMode then
        DrawEndButton(display^.w-675,display^.h-55,145,36,'Click Group')
      else
        DrawEndButton(display^.w-675,display^.h-55,145,36,'Lock Group');
    end;
    // Added 11/03/2026 - Mouse-only Exit Game below the PC button.
    // Visible during all active rounds, including fullscreen play.
    if GameInProgress and (not PCGoingOut) and
       (not PlayerGoingOut) and (not bDisplayPoints) then
      DrawEndButton(display^.w-170,display^.h-55,160,36,'Exit Hand');
    // 31.31: version is independent of Exit Hand and visible at final score.
    DrawSmallVersion;
     // Show the Computer Melds button
    if (PCMeldRect.y>0) and ((next6slot>601) or PCGoingOut or PlayerGoingOut) then begin
      // Test 8: replace the white PC button with the common toolbar style.
      // Keep PC Meld separate from the active-hand Exit Hand control.
      // After a hand ends, Exit Hand is absent and the right-side slot is free.
      if GameInProgress and (not PCGoingOut) and
         (not PlayerGoingOut) and (not bDisplayPoints) then
        PCMeldRect.x:=display^.w-370
      else
        PCMeldRect.x:=display^.w-210;
      PCMeldRect.y:=display^.h-55;
      PCMeldRect.w:=193;
      PCMeldRect.h:=36;
      if ShowPCMelds then
        DrawActivePCButton(PCMeldRect.x,PCMeldRect.y,193,36,'PC Meld')
      else
        DrawEndButton(PCMeldRect.x,PCMeldRect.y,193,36,'PC Meld');
    end;
     // Show the Go Out button
    if (TurnDrawCounter=3) and
       (((GoOutMenuVisible) and (PendingPassCard<>0)) or
        (OnlyBlackThreesLeft(OWNER_PLAYER) and
         HasGoingOutCanastas(OWNER_PLAYER) and (not MeldPopupShown))) then
    begin
      GoOutRect.x:=display^.w-525;
      GoOutRect.y:=display^.h-55;
      GoOutRect.w:=155;
      GoOutRect.h:=36;
      if OnlyBlackThreesLeft(OWNER_PLAYER) and
         HasGoingOutCanastas(OWNER_PLAYER) and (not MeldPopupShown) then
        DrawBlackThreeGoOutButton(GoOutRect.x,GoOutRect.y,155,36)
      else
        DrawGoOutButton(GoOutRect.x,GoOutRect.y,155,36);
    end;

    // Test 16: The hand-view button is only available after final review.
    if (PCGoingOut or PlayerGoingOut or StockExhausted) and (not endHandReviewActive) then
    begin
      if endHandViewActive then
        DrawActivePCButton(16,display^.h-55,184,36,'Hand Cards')
      else
        DrawEndButton(16,display^.h-55,184,36,'Hand Cards');
      if stockViewActive then
        DrawActivePCButton(204,display^.h-55,184,36,'Stock Cards')
      else
        DrawEndButton(204,display^.h-55,184,36,'Stock Cards');
    end;

    // Confirm stock exhaustion from the bottom toolbar without covering cards.
    if stockEndAwaitingConfirm then
      DrawEndButton(580,display^.h-55,184,36,'End Hand');

    // Keep Message History accessible during final score without colliding
    // with the hand-review button at left or PC Meld at center.
    if (PCGoingOut or PlayerGoingOut or StockExhausted or bDisplayPoints) and
       (not endHandReviewActive) and
       HistoryNeedsOpening then
      DrawEndButton(392,display^.h-55,184,36,'Messages');

    // An all-in pending meld may only display MELD when it would
    // complete the canastas required for a legal going out.
    if (MeldButtonRect.x>0) and FinalMeldConsumesHand and
       (not FinalMeldWouldAllowGoingOut) then MeldButtonRect.x:=0;

    // -------------diverse Sprites
    //ShowRedThree:=TRUE;// test
    movingCrowns:=(PCWinsGame or PlayerWinsGame or bDisplayPoints) and
                  not endHandReviewActive;
    // SaveScreenImage clears ScreenshotRequested, so remember this frame locally.
    captureOnly:=ScreenshotRequested and movingCrowns;
    if not captureOnly then AnimateSprites;
    if (ShowRedThree) then // Red-three placement marker
    begin
      DrawPlacement(Display,PlacementImage,rectRed3);
      for n:=1 to 3 do
      begin
        SDL_BlitSurface(sprite[n].pic,nil, Display,@sprite[n].Rect);
      end;
    end;
    // The fixed scoreboard below is part of every capture.
    if movingCrowns and not captureOnly then
      for n:=4 to 7 do
        SDL_BlitSurface(sprite[n].pic,nil,Display,@sprite[n].Rect);

    // Test 9: fixed crown scoreboard; moving sprites draw only during endgame.
    // Two crown types per player, with the number immediately beside each.
    if PlayerPureCanastaCount>0 then begin
      varLine.x:=display^.w-280; varLine.y:=2;
      SDL_BlitSurface(sprite[4].pic,nil,Display,@varLine);
      drawtext(inttostr(PlayerPureCanastaCount),display^.w-252,2);
    end;
    if PlayerMixedCanastaCount>0 then begin
      varLine.x:=display^.w-212; varLine.y:=2;
      SDL_BlitSurface(sprite[5].pic,nil,Display,@varLine);
      drawtext(inttostr(PlayerMixedCanastaCount),display^.w-184,2);
    end;
    if PCPureCanastaCount>0 then begin
      varLine.x:=display^.w-125; varLine.y:=2;
      SDL_BlitSurface(sprite[6].pic,nil,Display,@varLine);
      drawtext(inttostr(PCPureCanastaCount),display^.w-97,2);
    end;
    if PCMixedCanastaCount>0 then begin
      varLine.x:=display^.w-57; varLine.y:=2;
      SDL_BlitSurface(sprite[7].pic,nil,Display,@varLine);
      drawtext(inttostr(PCMixedCanastaCount),display^.w-29,2);
    end;

    // 2026-11-04: SDL-only pickup notice; wrap at word boundaries.
    // The compact panel stays below the PC hand and within the screen.
    if pcPickupRevealActive then
      DrawPCPickupNotice;
    if endHandReviewActive then
      DrawEndHandPenaltyNotice;


    // Test 29: render score annotations LAST, above cards and overlays.
    DrawEndMeldBonuses;
    DrawRemainingStock; // Overlay last so bonus tags never obscure stock cards.
    DrawSmallVersion;
    // A live drag is the final foreground card, independent of the
    // hand arrangement, pickup page, or meld overlays.
    if (DraggedCardIndex>=1) and (DraggedCardIndex<=MAX) and GameInProgress and
       (not endHandViewActive) and (not endHandReviewActive) and
       (not bDisplayPoints) then begin
      varLine:=Cards[DraggedCardIndex].Rect;
      SDL_BlitSurface(Cards[DraggedCardIndex].iFront,nil,Display,@varLine);
    end;
    DrawScreenshotButton;
    if ScreenshotRequested then SaveScreenImage;
    // Keep the last animated frame visible until the next normal redraw.
    if not captureOnly then SDL_Flip(Display);

  end
  else
  begin       // Update a single card
    if (Cards[CardIdx].owner=OWNER_STOCK) or (Cards[CardIdx].owner=OWNER_PC)
       then SDL_BlitSurface(Cards[CardIdx].iBack, nil, Display, @Cards[CardIdx].Rect)
       else SDL_BlitSurface(Cards[CardIdx].iFront, nil, Display, @Cards[CardIdx].Rect);

       SDL_UpdateRect (Display, Cards[CardIdx].Rect.x, Cards[CardIdx].Rect.y,Cards[CardIdx].Rect.w, Cards[CardIdx].Rect.h);

  end;
end;



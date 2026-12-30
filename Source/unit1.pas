// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — MAIN GAME FORM AND SHARED STATE
  File: unit1.pas
  Purpose: Defines game constants, card records, shared state,
           form methods, new-game setup, and menu handlers.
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

unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  {$I  uses.pas }


// Shared limits, card counts, and scoring constants.
const
  MAX=165;
  MAXTXT=99;
  RED_THREE_MELD_X=10;
  RED_THREE_MELD_Y=600;
  MIXED_CANASTA_POINTS=300;
  PURE_CANASTA_POINTS=500;
  ACE_CANASTA_POINTS=1000;
  TWOS_CANASTA_POINTS=3000;
  MIXED_WILD_CANASTA_POINTS=2000;
  PURE_JOKER_CANASTA_POINTS=4000;
  SAMBA_POINTS=1500;
  GOING_OUT_BONUS=300;
  PAGECONTROLLMAX=460;
  OWNER_STOCK=1;
  OWNER_DISCARD=2;
  OWNER_PLAYER=3;
  OWNER_PC=4;
  OWNER_PLAYER_BUFFER=7;
  OWNER_PC_BUFFER=8;
  PCMeldRectY=125;
  MAXSPRITES=10;

  //+++++++++++++++++++++++++SDL
  AUDIO_FREQUENCY:INTEGER=22050;
  AUDIO_FORMAT:WORD=AUDIO_S16;
  AUDIO_CHANNELS:INTEGER=2;
  AUDIO_CHUNKSIZE:INTEGER=4096;
  //-----------------------------

  ANIM=TRUE;
  //ANIM=FALSE;
  DEBUG=FALSE;
  //DEBUG=TRUE;

type

   TCard=RECORD
          iFront:PSDL_Surface;
          iBack:PSDL_Surface;
          Rect:TSDL_Rect;
          value: integer;
          // Owners: 1=stock, 2=discard, 3=player hand, 4=PC hand,
          // 5xx=player meld, 6xx=PC meld, 7=temporary buffer
          owner: integer;
          CardCode: integer;
          physicalId: integer; // 1..165; zero means legacy/unverified
          OriginalCardCode: integer; // Deck identity, independent of meld-assigned CardCode
          joker: integer;// 0=ordinary card, 1=wild card
          SequenceFlag: integer;// 1=card belongs to a sequence
          IsRotated: boolean;
          x:integer;
          y:integer;
          //IsMoving:boolean;
   end;

   sprites=RECORD
          pic:PSDL_Surface;
          Rect:TSDL_Rect;
          x:array[1..4] of integer;// Movement destination
          y:array[1..4] of integer;
          speed:integer;    // Movement speed
          z:integer;       // Index of movement destinations (1..4)
          r:boolean;      // Repeat movements
   end;

 type
    atext=RECORD
           g:string;
           e:string;
    end;

  Type
    floatingtext=RECORD
           s:string;
           x:integer;
           y:integer;
    end;

  // Added 11/02/2026 - A complete pre-meld snapshot, for turn-local Undo.
  TMeldUndoState = record
    cards:array[1..MAX+1] of TCard;
    locks:array[1..MAX+1] of boolean;
    groupIds:array[1..MAX+1] of integer;
    nextGroupId:integer;
    nextSlot, openingMinimum, laidDown:integer;
    canasta:array[1..700] of integer;
    naturalCanastas, mixedCanastas:integer;
    enoughCanastas, collectsJokers, collectsTwos:boolean;
    totalPoints, handPoints, earlyMeldPenalties:integer;
  end;

  // Message History is a separate modeless, resizable LCL window.
// The read-only memo wraps long messages and provides a vertical scrollbar.
var
  MessageHistoryForm: TForm = nil;
  MessageHistoryMemo: TMemo = nil;
  MessageHistoryLines: TStringList = nil;
  MessageHistoryOpenAfterExit: Boolean = False;

type
  { TForm1 }
  TForm1 = class(TForm)


    btnHelp: TButton;
    btnAbout: TButton;
    btnOptions: TButton;
    btnDefaultOptions: TButton;
    btnLanguage: TButton;
    btnNewGame: TButton;
    btnResume: TButton;
    btnSaveGame: TButton;
    btnLoadGame: TButton;
    btnExit: TButton;
    btnpoints: TButton;
    btnContinue: TButton;
    chFullScreen: TCheckBox;
    ComboBox1: TComboBox;
    Image1: TImage;
    StockImage: TImage;
    Label1: TLabel;
    seVolume: TSpinEdit;
    procedure btnAboutClick(Sender: TObject);
    procedure btnDefaultOptionsClick(Sender:TObject);
    procedure ShowStatistics(Sender:TObject);
    procedure btnOptionsClick(Sender: TObject);
    procedure btnExitClick(Sender: TObject);
    procedure btnHelpClick(Sender: TObject);
    procedure btnLanguageClick(Sender: TObject);
    procedure btnpointsClick(Sender: TObject);
    procedure btnResumeClick(Sender: TObject);
    procedure btnSaveGameClick(Sender: TObject);
    procedure btnLoadGameClick(Sender: TObject);
    procedure btnNewGameClick(Sender: TObject);
    procedure btnContinueClick(Sender: TObject);
    procedure ComboBox1Change(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    // Restore the setup position after startup or a return from SDL.
    procedure FinishFullScreenReturn(Sender:TObject);
    procedure HistoryStateChanged(Sender:TObject);
    procedure RestoreHistoryAfterMinimize(Sender:TObject);
    procedure RestoreSetupWindowPosition(Data: PtrInt);
    procedure FormClose(Sender:TObject; var CloseAction:TCloseAction);
    procedure meSoundOffClick(Sender: TObject);
    procedure meSoundonClick(Sender: TObject);
    procedure miAboutClick(Sender: TObject);
    procedure miExitClick(Sender: TObject);
    procedure seVolumeChange(Sender: TObject);
    procedure TraceStockDraw(const phase:string; idx:integer);
    procedure LogJokerEndInventory;
    function  TopStockIndex:integer;
    function  TopDiscardIndex:integer;
    procedure RememberPlayerDiscard(code:integer);
    function  ChoosePCDiscard:integer;
    function  CompareCardCodes(OtherCardCode,SecondCardCode:integer):integer;
    function  CardsMatchByRank(FirstCardIndex,SecondCardIndex:integer):boolean;// True when the cards match by rank.
    function  PCCanAddToMeld:boolean;// PC may add to meld; includes special empty-hand case
    function  PlayerCanAddToMeld:boolean;// Player may add to an existing meld
    function  CountRankCards(CardCodeArg,iOwner:integer):integer; // Count this card type held by the owner
    function  CountExactCards(CardCodeArg,iOwner:integer):integer;
    function  CardName(CardCodeArg:integer;RankOnly:boolean):string;
    function  PCRedThreeIndex:integer;
    function  CheckPlayerMeld(i:integer):integer;
    // Added 10/30/2026 - Mouse-only multiple-group opening meld methods.
    procedure TogglePendingMeld(i:integer);
    function CommitPendingMelds:boolean;
    procedure RefreshAutomaticPass;
    function FinalCardCompletesCanastas(iCard,iSlot:integer):boolean;
    function FinalMeldWouldAllowGoingOut:boolean;
    function FinalMeldConsumesHand:boolean;
    function PendingMeldPoints:integer;
    procedure ClearPendingMelds;
    function  getcount(iowner:integer):integer;    // Number of cards belonging to this owner
    function  IsRedCard(CardCodeArg:integer):boolean;
    function  CountSlotWilds(islot:integer):integer;
    function RankWildsLegal(Naturals,Wilds:integer):boolean;
    function CanAddRankWild(slot:integer):boolean;
    procedure NormalizeRankWilds(slot:integer);
    function  CheckDiscardPickup(CardIdx,iowner:integer):integer;
    function  PCHasOnlyThrees:integer;// Black threes in computer hand
    function  CountPCWilds: integer; // Jokers and twos in computer hand
    function  CheckPlayerSequence(i:integer):integer;// Check for a sequence
    function  CheckPCSequence(i,count,minvalue:integer):integer;// Check computer sequence
    function  SequenceEndpointCode(n,up:integer):integer;
    function  WildMeldKind(i:integer):integer;// 0=normal, 1=twos, 2=jokers, 3=mixed
    function  CountMixedWildTwos(i:integer):integer;
    function  CountOwnerTwos(i:integer):integer;
    function  CountMixedWildJokers(i:integer):integer;
    function  CountOwnerJokers(i:integer):integer;
    function  GetMyDocuments: string;
    function TryAddPlayerCard: boolean;
    function TryPCDiscardPilePickup: boolean;
    function TryPCAddToMelds(aa:boolean): boolean;
    function TryPCMelds(aa:boolean): boolean;
    function ArrangeAndScorePlayerMelds(FanSlot:integer=0):integer;
    function ArrangeAndScorePCMelds(FanSlot:integer):integer;
    function CountMeldedRank(CardIdx,iOwner:integer):integer;
    function  HasGoingOutCanastas(iOwner:integer):boolean;
    function PCSequencePotential(CardIndex:integer):integer;
    function PCIsSambaTargetCard(CardIndex:integer):boolean;
    function PCProtectSambaCard(CardIndex:integer):boolean;
    function PCSambaReservationNeeded(CardIndex:integer):boolean;
    function PCReserveRankCard(CardIndex:integer):boolean;
    function PCAvailableRankCount(RankCardCode:integer):integer;
    function PCNearSambaRank(RankCardCode:integer):boolean;
    function PCMeldReserve:integer;
    function PCScoringUrgent:boolean;
    function PCFinalScoring:boolean;
    function PCWouldHarmSambaRank(RankCardCode:integer):boolean;
    function PCExistingSequenceNeed(CardIndex:integer):boolean;
    function PCAlreadyHasRankMeld(RankCardCode:integer):boolean;
    procedure EvaluatePCSambaAfterRank(RemoveRank:integer; out BestSuit,BestStart,BestCount,BestScore:integer; OnlySuit:integer=0);
    procedure EvaluatePCSamba(out BestSuit,BestStart,BestCount,BestScore:integer);
    function HasCompletedSamba(iOwner:integer):boolean;
    function PCCouldGoOut:boolean;
    function OnlyBlackThreesLeft(iOwner:integer):BOOLEAN; // True if owner holds only black threes
    function MoveCardToTop(CardIdx:integer):integer;
    function movecards:boolean;

    procedure ArrangeMixedCanastaTop(iOwner:integer);
    procedure ArrangePureCanastaTop(iOwner:integer);
    procedure ArrangeMixedWildTop(iOwner:integer);
    procedure AddPlayerCardToMeld(i,PlayerMeldSlot: integer);
    procedure ShiftPlayerHandUp;// Move hand upward if meld area grows too large
    procedure UpdatePileCounts;
    function PrepareStockDraw(needed:integer; forceExhaustion:boolean=FALSE):boolean;
    procedure ArrangeHands(pconly:integer);
    procedure PlayPCTurn;
    procedure CommitPlayerMeld;
    procedure English;
    procedure SetGermanLanguage;
                          // Meld cards and wilds; add specified jokers and twos
    procedure CommitPCRankMeld(ink,MixedWildMode,j,z:integer; KeepSamba:boolean=True);
    procedure sort(iowner:integer);
    procedure ShowMessageByNumber(i:integer);
    procedure swapcards(ix,iy: integer);// Swap two cards
    procedure playsound(ssound:string);
    procedure ResetGameWinner;
    procedure PlayerGoesOut();
    procedure PCGoesOut;
    procedure MeldPCRedThree(i:integer);// Automatically replace PC red threes
    procedure ShuffleDeck;
    procedure setcards;
    procedure loadcards(restoreDiscardFaces:boolean=False);
    procedure PositionDiscard(n:integer);
    procedure RotateCard(n:integer);
    procedure PlayerDiscardsCard(CardIdx:integer);
    procedure PlayerDrawsCard(CardIdx:integer);
    procedure PlayerPicksUpDiscardPile(CardIdx:integer);
    procedure addtext(stext:string; showStock:boolean=True);
    procedure RecordOpeningPoints(side:integer);
    procedure AnnounceRankMeld(const actor:string; slot:integer; opening:boolean);
    function PCCardDescription(cardType:integer):string;
    procedure OpenMessageHistory;
    procedure MessageHistoryClosing(Sender:TObject; var CloseAction:TCloseAction);
    procedure RecordMessageHistory(const msg:string; showStock:boolean=True);
    procedure RecordPickupHistory(const actor:string; topIndex,meldSlot,taken:integer);
    procedure ClearMessageHistory;
    procedure FlipCard(CardIdx:integer);
    procedure DrawRemainingStock;
    procedure drawSDLcards(CardIdx,ExcludedCardIndex:integer);
    procedure DrawScreenshotButton;
    function HandleScreenshotEvent(const Event:TSDL_Event):boolean;
    procedure SaveScreenImage;
    procedure initSDL;
    procedure sdlevents;
    // Added 10/30/2026 - Manual rank-stacking for the human player.
    procedure ArrangePlayerHand;
    procedure ToggleLockedHandGroup(cardIndex:integer);
    // Added 11/02/2026 - Reversible melds, cleared at the end of the turn.
    procedure SaveMeldUndo;
    procedure UndoLastMeld;
    procedure ClearMeldUndo;

    function TopHandCardAt(const px,py:integer):integer;
    function OnMeldButton(px,py:integer):boolean;
    function OfferHandMeld(hit:integer; accept:boolean):boolean;
    procedure ClearHandPreview;
    procedure UpdateHandPreview(px,py:integer);
    function CanExtendSequence(cardIndex,member:integer):boolean;
    function CanExtendWildMeld(cardIndex,member:integer):boolean;
    procedure FindMeldTargets;
    procedure StartCardDrag(m:integer);
    procedure ResolveHandPress(px,py:integer; released:boolean);
    procedure mouse_down;
    procedure mouse_up;
    procedure mouse_move;
    procedure drawtext(s:string;x,y:integer;small:boolean=false;black:boolean=false;letterSpacing:integer=0);
    procedure DrawFrozenLabel(x,y:integer);
    procedure DrawPickupArrow;
    procedure DrawPickupFan(excludedCard:integer);
    function IsPickupFanCard(cardIndex:integer):boolean;
    procedure LayoutPickupCards;
    function HandlePickupPageClick(x,y:integer):boolean;
    procedure DrawPCPickupNotice;
    procedure ReviewEndHandPenalty(loserOwner:integer);
    procedure DrawEndHandPenaltyNotice;
    procedure LogEndHandPenaltyDifference;
    procedure DrawSortedEndHand;
    procedure DrawEndMeldBonuses;
    procedure drawftext;
    procedure AnimateSprites;
    procedure ContinueGame;
    procedure OpenPlayerGuide;


  private
    procedure LoadStartupPreferences(const DocumentsRoot:string);
    procedure RestoreStartState;
    function HandSaveIssue:string;
    function CapturePlayableHand:TJSONObject;
    procedure OpenSavedHand(const ChosenFile:string; Automatic:Boolean);
    { private declarations }
  public
    { public declarations }
    StatsGameID:string;
    Cards: ARRAY[1..MAX+1] of TCard;//
    pcPickupRevealActive:boolean;
    pcHandInspectActive:boolean; // F7: read-only PC hand reveal
    pcHandInspectOffset:integer; // First displayed card in sorted inspection list
    endHandReviewActive:boolean;
    hoverPlayerMeldCard:integer; // 31.31: visual-only expansion target
    lastPCHandOverlap:string;
    hoverPCMeldCard:integer; // Stage 13: PC Samba hover target
    PCFanAnchorRect:TSDL_Rect; // Collapsed hover target during visual expansion.
    stockViewActive:boolean; // Read-only hypothetical end-hand stock viewer
    stockViewPage:integer;
    stockEndAwaitingConfirm:boolean; // Stock exhaustion awaits explicit End Hand click
    endHandViewActive:boolean; // Test 16: end-of-round remaining-hand inspection
    endHandReviewOwner:integer;
    endHandReviewPoints:integer;
    endHandReviewCardOwner:array[1..MAX] of integer;
    endHandReviewCardValue:array[1..MAX] of integer;
    pcDiagInitialized:boolean;
    pcDiscardRenderPending:boolean; // One-shot post-PC-discard render trace
    bonusDiagCaptured:boolean;
    bonusDiagLastOwner:integer;
    playerMeldBonusBySlot:array[0..MAX+650] of integer;
    pcMeldBonusBySlot:array[0..MAX+650] of integer;
    pcPickupNotice:string;
    pcPickupFrown:PSDL_Surface;
    pcPickupRevealCard:array[1..MAX] of boolean;
    stext:  ARRAY[1..MAXTXT] of atext;
    sprite:  ARRAY[1..MAXSPRITES] of sprites;
    StockPileCount,DiscardPileCount: integer;
    DraggedCardIndex: integer;// Card currently drawn or dragged
    TurnDrawCounter: integer;// 1=player turn, 2=PC turn
    PlayerOpeningMinimum,PCOpeningMinimum: integer;
    OpeningState: integer;
    LastAddResult: integer;
    shapestartdrag: integer;
    sInfo:string;
    next5slot: integer;
    { 0=not selected; 1..MAX identifies an independently validated group. }
    // Added 10/30/2026 - Track held group membership and point totals.
    // Added 10/30/2026 - Protect manually arranged cards from sorting.
    lockedHandCard: array[1..MAX+1] of boolean; // Changed 11/02/2026 - Include temporary swap slot 166
    // Added 11/02/2026 - Stable group membership travels with card swaps.
    lockedGroupId: array[1..MAX+1] of integer;
    nextLockedGroupId: integer;
    lockGroupMode,lockClickConsumed:boolean;
    ScreenshotRequested:boolean;
    ScreenshotStatus:integer;
    ScreenshotStatusUntil:QWord;
    pendingMeldGroup: array[1..MAX+1] of integer;
    pendingMeldValue: array[1..MAX] of integer;
    pendingMeldCount: integer;
    // Added 11/02/2026 - Up to 20 meld steps, last-in first-out.
    meldUndo:array[1..20] of TMeldUndoState;
    meldUndoCount:integer;
    undoRoundTripChecked: Boolean;

    hoverMeldCard: integer;
    previewCard, pressedHandCard, pressX, pressY: integer;
    // Added 10/30/2026 - Fixed Meld button position for a pending opening meld.
    pendingMeldButtonX, pendingMeldButtonY: integer;
    next6slot: integer;
    DiscardPileBlocked: integer; // Nonzero means discard pile is blocked
    pickupDragOriginalX,pickupDragOriginalY:integer;
    PlayerPilePickupPermission:integer; // 1 means player may take discard pile
    LastPlayerDiscardIndex: integer;
    iRound: integer;
    DealHandNumber: integer; // 1-based hand count; dealer alternates each hand
    OpeningInstruction: string; // Initial dealer announcement in the existing instruction area
    PlayerHasTakenTurn: boolean; // Guard initial red-three penalties
    sicanasta: array [1..700] of integer;
    PlayerDiscardedCards: array [1..MAX] of integer;
    PCPureCanastaCount,PCMixedCanastaCount: integer;
    PlayerPureCanastaCount,PlayerMixedCanastaCount: integer;
    PlayerHasPureAndMixed,PCHasPureAndMixed:boolean;
    PlayerGoingOut: boolean;
    PCGoingOut: boolean;
    PCTwosSlot,pcjokerslot,PCMixedWildSlot: integer;
    PlayerGamePoints,PCGamePoints: integer;
    PlayerHandScore,PCHandScore: integer;
    playerEarlyMeldPenalties: integer; // Current-hand early meld fines; positive magnitude.
    // Test 18: score audit components, refreshed by the existing scoring routines.
    playerMeldCards,pcMeldCards,playerCanastaBonus,pcCanastaBonus: integer;
    playerBlackThrees,pcBlackThrees: integer;
    PlayerRemainingHandPoints,PCRemainingHandPoints: integer;
    PlayerRedThreeScore,PCRedThreeScore: integer;
    RequiredPickupMatches: integer;
    StockRefillsUsed: integer;
    PCCompletionWaitUsed, PCCompletionHolding:boolean;
    GameInProgress: boolean;
    PlayerCollectingJokers: boolean;
    PlayerCollectingTwos: boolean;
    dir,carddir:string;
    PlayerLabelText:string;
    PointsLabelText: String;
    Linux: boolean;
    StockExhausted: boolean;
    GoOutMenuVisible:boolean;
    PendingPassCard:integer; // Last card previewed on discard, still owned by player
    MeldPopupShown: boolean;
    form1isready:boolean;
    foInfoileft,foInfoitop,foInfoiWidth,foInfoiheight:integer;
    SoundEnabled: boolean;
    DiscardPileHeight:integer;
    speed:integer;
    PileToStock:boolean;
    PilePickedUp:boolean;
    PickupCardIDs:array[1..MAX] of boolean;
    PickupCardOrder:array[1..MAX] of integer; // Physical ID -> newest-first pile position
    PickupVisibleHeight:integer;
    PickupPageStart,PickupPageSize,PickupActiveCount:integer;
    PickupPrevX,PickupNextX,PickupFirstOrder,PickupLastOrder:integer;
    PickupOverlay,HandArrangementOverlay:boolean;
    PickupArrowX,PickupArrowY,PickupCount,PickupPoints:integer;
    ShowPCMelds:boolean;
    ShowStockPile,ShowDiscardPile:boolean;
    UseGerman:boolean;
    CurrentOptions,DefaultOptions:TSambaOptions;
    PreferredPlayerName:string[16];
    ShowRedThree:boolean;
    bFullScreen:boolean;
    PlayerWinsGame:boolean;
    bDisplayPoints:boolean;
    PCWinsGame:boolean;
    PlayerHasOnlyBlackThrees:boolean;
    ftext: array [1..20] of floatingtext;
    resX,resY:integer;
    isoundchannel:integer;// 0 - 7 channels for sounds
    SoundChunks:array[0..7] of pMIX_CHUNK;
    AudioReady:boolean;
    // Existing game routines read the same record as the editor and save code.
    property b10000:boolean read CurrentOptions.Target10000 write CurrentOptions.Target10000;
    property ActiveWildCanastasAllowed:boolean read CurrentOptions.WildAllowed write CurrentOptions.WildAllowed;
    property ActiveJokerCount:integer read CurrentOptions.JokerCount write CurrentOptions.JokerCount;
    property StockRefillLimit:integer read CurrentOptions.RefillLimit write CurrentOptions.RefillLimit;
    procedure RefreshOptionButtons;
    procedure ApplyOptions(const Requested:TSambaOptions; SaveDefault:boolean);
    procedure TraceSoundFailure(const Detail:string; IsError:boolean=True);
    public
    NextStockIndex: integer;
    FirstDrawCompleted:BOOLEAN;

    volume: integer;//0..100%





    // PC strategy variables
    iSC:integer;            // Minimum PC hand size for collecting a sequence
    PCPickupMinimum:integer;// Discard-pile size that interests PC
    PCMeldPauseThreshold:integer;// Pause PC melding when discard pile is attractive
    PCAddPauseThreshold:integer;// Pause adding cards when discard pile is attractive


    // SDL
    TempDisplay,Display, Image, TempImage, background,Font1,FontSmall,FontBlackSmall : PSDL_Surface;
    PlacementImage: PSDL_Surface;
    MeldButtonRect,RectRed3,StockPileRect,DiscardPileRect:TSDL_Rect;
    AddToMeldRect,GoOutRect:TSDL_Rect;
    MeldTargets:array[501..599] of TSDL_Rect;
    PCMeldRect:TSDL_Rect;
    FontRect,TextRect:TSDL_Rect;
    Fmt : PSDL_PixelFormat;
    WhiteKey : UInt32;
    MyEvent : TSDL_Event;
    colour_font, colour_font2:pSDL_COLOR;
    oldx,oldy:integer;
    testlabel:TLabel;
    ResumeStarting:boolean;
    PlayLoopRunning:boolean;
    PlaySessionActive:boolean; // One owner of the SDL video event loop.
    HistoryRestoreTimer:TTimer;
    SetupReturnTimer:TTimer;
    SetupReturnLeft,SetupReturnTop:integer;
    SetupPositionCaptured,SetupEntryFullScreen:boolean;
    SetupRestoreToken:PtrInt; // Ignore callbacks from an earlier play session.
    // v33.1 Stage 8: read-only capture of the live card layout.
    // Does not shuffle, redraw, or change turn state.
    procedure CaptureVisualSnapshot(out Snapshot: TSambaVisualState);
    procedure CaptureUndoSnapshot(out Snapshot: TSambaUndoHistory);
    procedure VerifyUndoSnapshotRoundTrip;
    procedure LogUndoRoundTripDiagnostic;
    procedure LogUndoRestoreDiagnostic;
    procedure LogUndoEnvelopeDiagnostic;
    procedure LogVisualEnvelopeDiagnostic;
    procedure LogGameplayEnvelopeDiagnostic;
    procedure LogUnifiedGameplayDiagnostic;
    // Reusable mapped snapshot assignment; not a complete SDL/game restoration.
    procedure CaptureMappedGameplaySnapshot(out Snapshot:TSambaGameplayState);
    procedure ApplyMappedGameplayScalars(const S:TSambaGameplayState);
    procedure ApplyMappedVisual(const S:TSambaVisualState);
    procedure ApplyMappedUndo(const H:TSambaUndoHistory);
    procedure ApplyMappedStateWithRollback(const NewGame:TSambaGameplayState;
      const NewVisual:TSambaVisualState; const NewUndo:TSambaUndoHistory;
      const OldGame:TSambaGameplayState; const InjectFailure:Boolean;
      const FailBeforeUndo:Boolean=False);
    procedure LogStage37InventoryDiagnostic;
    // Changed 11/02/2026 - Methods follow all TForm1 data fields.
    procedure SortLockedGroup(groupId:integer; xPos,yPos:integer);
    procedure AttachDroppedCardToLockedGroup(cardIndex:integer);
  end; 



var
  Form1: TForm1;
  //TYPE



implementation

uses LCLIntf, SambaDiagnostics, SambaSavedGames, SambaStatistics, SambaStatsWindow, SambaVersion;

{$R *.lfm}























































var HistoryReturnPending:Boolean=False;
    HistoryRestorePending:Boolean=False;

procedure HistoryTrace(const phase:string);
var r:TRect; detail:string;
begin
  try
    detail:='not open';
    if Assigned(MessageHistoryForm) and MessageHistoryForm.Visible then begin
      r:=MessageHistoryForm.BoundsRect;
      {$IFDEF WINDOWS}
      Windows.GetWindowRect(MessageHistoryForm.Handle,r);
      {$ENDIF}
      detail:=Format('L=%d T=%d W=%d H=%d state=%d',
        [r.Left,r.Top,r.Right-r.Left,r.Bottom-r.Top,Ord(MessageHistoryForm.WindowState)]);
    end;
    SambaWriteDiagnostic('Samba_Window_Geometry.log','History',
      FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz',Now)+' HISTORY '+phase+' '+detail+
      Format(' desktop=%dx%d',[Screen.Width,Screen.Height]));
  except end;
end;

function HistoryNeedsOpening:Boolean;
begin
  Result:=(MessageHistoryForm=nil) or not MessageHistoryForm.Visible or
    (MessageHistoryForm.WindowState=wsMinimized);
  {$IFDEF WINDOWS}
  if not Result then Result:=Windows.IsIconic(MessageHistoryForm.Handle);
  {$ENDIF}
end;

procedure StoreHistoryBounds(const r:TRect);
var ini:TIniFile; folder:string;
begin
  if (r.Right-r.Left<260) or (r.Bottom-r.Top<160) then exit;
  folder:=GetAppConfigDir(False);
  ForceDirectories(folder);
  ini:=OpenSambaIni(folder+'Samba.ini');
  try
    HistoryTrace(Format('SAVE bounds=%d,%d %dx%d',[r.Left,r.Top,r.Right-r.Left,r.Bottom-r.Top]));
    ini.WriteInteger('MessageHistory','Left',r.Left);
    ini.WriteInteger('MessageHistory','Top',r.Top);
    ini.WriteInteger('MessageHistory','Width',r.Right-r.Left);
    ini.WriteInteger('MessageHistory','Height',r.Bottom-r.Top);
  finally
    ini.Free;
  end;
end;

procedure SaveMessageHistoryGeometry;
var r:TRect;
begin
  if HistoryReturnPending or HistoryRestorePending then begin
    HistoryTrace('SAVE_SKIPPED_TRANSITION');
    Exit;
  end;
  if HistoryNeedsOpening or (MessageHistoryForm.WindowState<>wsNormal) then exit;
  r:=MessageHistoryForm.BoundsRect;
  {$IFDEF WINDOWS}
  // Use the outer screen rectangle, including negative monitor coordinates.
  if not Windows.GetWindowRect(MessageHistoryForm.Handle,r) then exit;
  {$ENDIF}
  StoreHistoryBounds(r);
end;
procedure TForm1.MessageHistoryClosing(Sender:TObject; var CloseAction:TCloseAction);
begin
  SaveMessageHistoryGeometry;
  CloseAction:=caHide;
end;

procedure PositionMessageHistory(opening:Boolean);
var ini:TIniFile; folder:string;
    leftPos,topPos,winWidth,winHeight:integer;
    bounds:TRect;
    j,monIndex:integer;
    foundMonitor:boolean;
begin
  // Read the last committed geometry on EVERY opening, not just creation.
  // Apply it after Show so the Windows/LCL first-show sizing cannot override it.
  folder:=GetAppConfigDir(False);
  ini:=OpenSambaIni(folder+'Samba.ini');
  try
    leftPos:=ini.ReadInteger('MessageHistory','Left',Form1.Left);
    topPos:=ini.ReadInteger('MessageHistory','Top',Form1.Top+Form1.Height+12);
    winWidth:=ini.ReadInteger('MessageHistory','Width',460);
    winHeight:=ini.ReadInteger('MessageHistory','Height',340);
  finally
    ini.Free;
  end;
  monIndex:=0;
  for j:=0 to Screen.MonitorCount-1 do
    if PtInRect(Screen.Monitors[j].BoundsRect,
      Point(Form1.Left+Form1.Width div 2,Form1.Top+Form1.Height div 2)) then
      monIndex:=j;
  bounds:=Screen.Monitors[monIndex].WorkareaRect;
  foundMonitor:=False;
  for j:=0 to Screen.MonitorCount-1 do
    if PtInRect(Screen.Monitors[j].BoundsRect,
      Point(leftPos+winWidth div 2,topPos+winHeight div 2)) then
    begin
      bounds:=Screen.Monitors[j].WorkareaRect;
      foundMonitor:=True;
      Break;
    end;
  if not foundMonitor then
  begin
    leftPos:=Form1.Left;
    topPos:=Form1.Top+Form1.Height+12;
    bounds:=Screen.Monitors[monIndex].WorkareaRect;
  end;
  if winWidth<260 then winWidth:=460;
  if winHeight<160 then winHeight:=340;
  if winWidth>bounds.Right-bounds.Left then winWidth:=bounds.Right-bounds.Left;
  if winHeight>bounds.Bottom-bounds.Top then winHeight:=bounds.Bottom-bounds.Top;
  if leftPos<bounds.Left then leftPos:=bounds.Left;
  if topPos<bounds.Top then topPos:=bounds.Top;
  if leftPos+winWidth>bounds.Right then leftPos:=bounds.Right-winWidth;
  if topPos+winHeight>bounds.Bottom then topPos:=bounds.Bottom-winHeight;
  HistoryTrace(Format('TARGET %d,%d %dx%d',[leftPos,topPos,winWidth,winHeight]));
  if opening then begin
    MessageHistoryForm.WindowState:=wsNormal;
    MessageHistoryForm.SetBounds(leftPos,topPos,winWidth,winHeight);
    MessageHistoryForm.Show;
    {$IFDEF WINDOWS}
    Windows.SetWindowLong(MessageHistoryForm.Handle,GWL_HWNDPARENT,0);
    {$ENDIF}
  end;
  {$IFDEF WINDOWS}
  Windows.SetWindowPos(MessageHistoryForm.Handle,0,leftPos,topPos,winWidth,winHeight,
    SWP_NOZORDER or SWP_NOACTIVATE);
  {$ELSE}
  MessageHistoryForm.SetBounds(leftPos,topPos,winWidth,winHeight);
  {$ENDIF}
  HistoryTrace('APPLIED');
end;

procedure TForm1.HistoryStateChanged(Sender:TObject);
{$IFDEF WINDOWS}
var placement:TWindowPlacement; r,work,desktop:TRect; mon:TMonitor;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  // At minimize the visible rectangle is already offscreen. Windows retains
  // the last normal bounds in workspace coordinates, including recent moves.
  if (MessageHistoryForm.WindowState=wsMinimized) and
     not (HistoryReturnPending or HistoryRestorePending) then begin
    FillChar(placement,SizeOf(placement),0);
    placement.length:=SizeOf(placement);
    if Windows.GetWindowPlacement(MessageHistoryForm.Handle,@placement) then begin
      r:=placement.rcNormalPosition;
      mon:=Screen.MonitorFromRect(r);
      if mon<>nil then begin
        work:=mon.WorkareaRect;
        desktop:=mon.BoundsRect;
        Windows.OffsetRect(r,work.Left-desktop.Left,work.Top-desktop.Top);
      end;
      HistoryTrace('MINIMIZE_CAPTURE');
      StoreHistoryBounds(r);
    end;
  end;
  {$ENDIF}
  if not HistoryRestorePending then Exit;
  HistoryRestoreTimer.Enabled:=False;
  // Allow the Windows restore animation to finish before applying desktop bounds.
  if MessageHistoryForm.WindowState=wsNormal then
    HistoryRestoreTimer.Enabled:=True;
end;

procedure TForm1.RestoreHistoryAfterMinimize(Sender:TObject);
begin
  HistoryRestoreTimer.Enabled:=False;
  if not HistoryRestorePending or HistoryReturnPending then Exit;
  if HistoryNeedsOpening or (MessageHistoryForm.WindowState<>wsNormal) then Exit;
  HistoryRestorePending:=False;
  HistoryTrace('RESTORED_FROM_MINIMIZE');
  PositionMessageHistory(False);
end;

procedure FinishHistoryReturn;
begin
  if not HistoryReturnPending then Exit;
  HistoryReturnPending:=False;
  HistoryTrace('FULLSCREEN_SETTLED');
  HistoryRestorePending:=False;
  if Assigned(MessageHistoryForm) and MessageHistoryForm.Visible and
     (HistoryNeedsOpening or (MessageHistoryForm.WindowState<>wsNormal)) then begin
    HistoryRestorePending:=True;
    HistoryTrace('DEFER_UNTIL_NORMAL');
    Exit;
  end;
  if HistoryNeedsOpening or (MessageHistoryForm.WindowState<>wsNormal) then Exit;
  {$IFDEF WINDOWS}
  if GetKeyState(VK_LBUTTON)<0 then begin
    HistoryTrace('SKIP_DRAG');
    Exit;
  end;
  {$ENDIF}
  PositionMessageHistory(False);
end;

procedure TForm1.OpenMessageHistory;
begin
  if MessageHistoryLines=nil then MessageHistoryLines:=TStringList.Create;
  if (MessageHistoryForm<>nil) and MessageHistoryForm.Visible then
  begin
    if HistoryNeedsOpening then
    begin
      {$IFDEF WINDOWS}
      Windows.ShowWindow(MessageHistoryForm.Handle,SW_RESTORE);
      {$ELSE}
      MessageHistoryForm.WindowState:=wsNormal;
      {$ENDIF}
    end;
    MessageHistoryForm.BringToFront;
    Exit;
  end;
  if MessageHistoryForm=nil then
  begin
    MessageHistoryForm:=TForm.CreateNew(Application);
    MessageHistoryForm.ShowInTaskBar:=stAlways;
    MessageHistoryForm.Caption:='Samba - Message History';
    MessageHistoryForm.BorderStyle:=bsSizeable;
    MessageHistoryForm.Position:=poDesigned;
    MessageHistoryForm.Constraints.MinWidth:=260;
    MessageHistoryForm.Constraints.MinHeight:=160;
    MessageHistoryForm.OnClose:=@Self.MessageHistoryClosing;
    HistoryRestoreTimer:=TTimer.Create(MessageHistoryForm);
    HistoryRestoreTimer.Enabled:=False;
    HistoryRestoreTimer.Interval:=200;
    HistoryRestoreTimer.OnTimer:=@Self.RestoreHistoryAfterMinimize;
    MessageHistoryForm.OnWindowStateChange:=@Self.HistoryStateChanged;
    MessageHistoryMemo:=TMemo.Create(MessageHistoryForm);
    MessageHistoryMemo.Parent:=MessageHistoryForm;
    MessageHistoryMemo.Align:=alClient;
    MessageHistoryMemo.ReadOnly:=true;
    MessageHistoryMemo.WordWrap:=true;
    MessageHistoryMemo.ScrollBars:=ssVertical;
    MessageHistoryMemo.Lines.Assign(MessageHistoryLines);
  end;

  HistoryRestorePending:=False;
  PositionMessageHistory(True);
  MessageHistoryForm.BringToFront;
  // Show the most recent entry whenever history is opened.
  if MessageHistoryMemo<>nil then
    MessageHistoryMemo.SelStart:=Length(MessageHistoryMemo.Text);
end;

procedure TForm1.RecordMessageHistory(const msg:string; showStock:boolean);
var atEnd:boolean; personal:string;
begin
  if Trim(msg)='' then exit;
  personal:=msg;
  if Copy(msg,1,7)='Player ' then personal:=DisplayName(CurrentOptions.PlayerName)+Copy(msg,7,MaxInt);
  if MessageHistoryLines=nil then MessageHistoryLines:=TStringList.Create;
  if showStock then MessageHistoryLines.Add('S'+IntToStr(getcount(OWNER_STOCK))+'  '+personal)
  else MessageHistoryLines.Add(personal);
  if MessageHistoryMemo<>nil then
  begin
    // Do not force the viewer back to the bottom while reading older entries.
    atEnd:=MessageHistoryMemo.SelStart>=Length(MessageHistoryMemo.Text)-1;
    MessageHistoryMemo.Lines.Add(MessageHistoryLines[MessageHistoryLines.Count-1]);
    if atEnd then MessageHistoryMemo.SelStart:=Length(MessageHistoryMemo.Text);
    // SDL owns the main loop: repaint this LCL control immediately, without focus.
    if (MessageHistoryForm<>nil) and MessageHistoryForm.Visible then
    begin
      MessageHistoryMemo.Invalidate;
      MessageHistoryMemo.Update;
      MessageHistoryForm.Update;
    end;
  end;
end;


// Read face values before the opening minimum drops to 15.
// Owners 500 and 600 hold red threes, outside the opening meld slots.
procedure TForm1.RecordOpeningPoints(side:integer);
var firstSlot,limit,required,total,n:integer;
    actor:string;
begin
  if side=OWNER_PC then
  begin
    firstSlot:=601; limit:=next6slot;
    required:=PCOpeningMinimum; actor:='PC';
  end
  else
  begin
    firstSlot:=501; limit:=next5slot;
    required:=PlayerOpeningMinimum; actor:='Player';
  end;
  if required<=15 then Exit;
  total:=0;
  for n:=1 to MAX do
    if (Cards[n].owner>=firstSlot) and (Cards[n].owner<limit) then
      Inc(total,Cards[n].value);
  if total=0 then Exit;
  RecordMessageHistory(actor+' opening: '+IntToStr(total)+' points ('+
    IntToStr(required)+' required).');
end;

// Count only the cards committed to this rank or wild meld.
procedure TForm1.AnnounceRankMeld(const actor:string; slot:integer; opening:boolean);
const
  words:array[1..12] of string=('one','two','three','four','five','six',
    'seven','eight','nine','ten','eleven','twelve');
var n,t,naturalCount,twoCount,jokerCount:integer;
    rank,description:string;

  procedure IncludeGroup(count:integer; const name:string);
  var quantity:string;
  begin
    if count=0 then Exit;
    if count<=High(words) then quantity:=words[count] else quantity:=IntToStr(count);
    if description<>'' then description:=description+' and ';
    description:=description+quantity+' '+name;
    if count>1 then description:=description+'s';
  end;

begin
  naturalCount:=0; twoCount:=0; jokerCount:=0;
  rank:=''; description:='';
  for n:=1 to MAX do
    if Cards[n].owner=slot then
    begin
      t:=Cards[n].OriginalCardCode;
      if t=0 then t:=Cards[n].CardCode;
      case t of
        496..499: Inc(twoCount);
        500: Inc(jokerCount);
        41..144: begin
          Inc(naturalCount);
          if rank='' then rank:=CardName(t,True);
        end;
      end;
    end;
  IncludeGroup(naturalCount,rank);
  IncludeGroup(twoCount,'2');
  IncludeGroup(jokerCount,'Joker');
  if description='' then Exit;
  if opening then addtext(actor+' opens with '+description)
  else addtext(actor+' melds '+description);
end;

function TForm1.PCCardDescription(cardType:integer):string;
begin
  if cardType=500 then Result:='Joker'
  else Result:=StringReplace(CardName(cardType,False),' ',' of ',[]);
end;

// Read the committed pickup meld before sorting can move the top card.
procedure TForm1.RecordPickupHistory(const actor:string; topIndex,meldSlot,taken:integer);
const
  suits:array[1..4] of string=('Diamond','Heart','Spade','Club');
  numbers:array[1..3] of string=('a','two','three');
var
  counts:array[1..4] of integer;
  n,t,suit,topType:integer;
  matches,part,wild,quantity:string;
begin
  topType:=Cards[topIndex].CardCode;
  if not (topType mod 10 in [1..4]) then Exit;
  FillChar(counts,SizeOf(counts),0);
  wild:='';
  for n:=1 to MAX do
    if (n<>topIndex) and (Cards[n].owner=meldSlot) then
    begin
      // A substitute's current type already matches the discard.
      t:=Cards[n].OriginalCardCode;
      if t=0 then t:=Cards[n].CardCode;
      if t=500 then wild:='a Joker'
      else if (t>=496) and (t<=499) then wild:='the 2 of '+suits[t-495]+'s'
      else if (t div 10=topType div 10) and (t mod 10 in [1..4]) then
        Inc(counts[t mod 10]);
    end;
  matches:='';
  for suit:=1 to 4 do
    if counts[suit]>0 then
    begin
      if counts[suit]<=3 then part:=numbers[counts[suit]]
      else part:=IntToStr(counts[suit]);
      part:=part+' '+suits[suit];
      if counts[suit]>1 then part:=part+'s';
      if matches<>'' then
      begin
        if Pos(' and ',matches)>0 then
          matches:=StringReplace(matches,' and ',', ',[]);
        matches:=matches+' and ';
      end;
      matches:=matches+part;
    end;
  if wild<>'' then matches:=matches+' plus '+wild;
  quantity:=IntToStr(taken)+' card';
  if taken<>1 then quantity:=quantity+'s';
  RecordMessageHistory(actor+' picked up the '+CardName(topType,True)+' of '+
    suits[topType mod 10]+'s using '+matches+'. '+quantity+' taken.');
end;

procedure TForm1.ClearMessageHistory;
begin
  if MessageHistoryLines=nil then MessageHistoryLines:=TStringList.Create;
  MessageHistoryLines.Clear;
  if MessageHistoryMemo<>nil then MessageHistoryMemo.Clear;
end;

// Single source for release version, build date and diagnostic stage identity.
// Advance the build date with every new version or stage.
const
  SambaMajorVersion = 39;
  SambaPointVersion = 0;
  SambaStage = 2;

  SambaBuildDate = '12/30/2026';
var SambaVersionText,SambaDatedVersionText,SambaRecordedVersionText:string;

procedure SambaRefreshScoreLabels; forward;
procedure SambaSetupTrace(const EventName:string; AForm:TForm); forward;
procedure CheckpointRecovery; forward;
var TurnSavePending,RecoveryFromBackup,RecoveryWarningShown:Boolean;
    PendingHand:string;

{ TForm1 }




  // Shared by the planner and the player, including non-method helpers.
  var RuleReads:QWord=0;
  function SambaRuleReadCount:QWord;
  begin Result:=RuleReads; end;

  function RequireSambaToGoOut:Boolean;
  begin
    Inc(RuleReads);
    Result:=Form1.CurrentOptions.SambaRequired;
  end;

  function WildMixAllows(TwoCount,JokerCount:integer; AddingJoker:boolean):boolean;
  var limit:integer;
  begin
    limit:=Form1.CurrentOptions.WildMixLimit;
    if AddingJoker then Inc(JokerCount) else Inc(TwoCount);
    Result:=(TwoCount+JokerCount<=7) and ((TwoCount<=limit) or (JokerCount<=limit));
  end;

  procedure TForm1.ShowStatistics(Sender:TObject);
begin
  try
    OpenStatistics(Self);
  except on E:Exception do ShowMessage('Statistics unavailable. '+E.Message); end;
end;

// Only final scoring paths call this. Redraws also calculate bonuses.
procedure RecordFinalHand(const Ending:string; Target:integer);
var R:THandResult;
  procedure CountMelds(const Bonuses:array of Integer;var Counts:TCounts);
  var j:integer;
  begin
    for j:=0 to High(Bonuses) do case Bonuses[j] of
      PURE_CANASTA_POINTS,ACE_CANASTA_POINTS: Inc(Counts[0]);
      MIXED_CANASTA_POINTS: Inc(Counts[1]);
      SAMBA_POINTS: Inc(Counts[2]);
      TWOS_CANASTA_POINTS,PURE_JOKER_CANASTA_POINTS: Inc(Counts[3]);
      MIXED_WILD_CANASTA_POINTS: Inc(Counts[4]);
    end;
  end;
begin
  with Form1 do begin
    if StatsGameID='' then Exit;
    R:=Default(THandResult);
    R.GameID:=StatsGameID;
    R.Number:=DealHandNumber;
    R.Stamp:=FormatDateTime('yyyy-mm-dd hh:nn:ss',Now);
    R.Version:=SambaVersionText;
    R.Rules:=CurrentOptions;
    R.Ending:=Ending;
    R.PlayerHand:=PlayerHandScore; R.PCHand:=PCHandScore;
    R.PlayerTotal:=PlayerGamePoints; R.PCTotal:=PCGamePoints;
    R.Finished:=(PlayerGamePoints>=Target) or (PCGamePoints>=Target);
    CountMelds(playerMeldBonusBySlot,R.Human);
    CountMelds(pcMeldBonusBySlot,R.Computer);
    try
      if not AppendResult(StatisticsPath,R) then begin
        // A duplicate starts an unranked replay, including future deals.
        StatsGameID:='';
        RecordMessageHistory('Replay or incomplete history. Statistics excluded.',False);
      end;
    except on E:Exception do begin
      StatsGameID:='';
      RecordMessageHistory('Statistics save failed. '+E.Message,False);
      SambaWriteDiagnostic('Samba_Recovery.log','Statistics',E.Message);
    end; end;
  end;
end;

{$I  functions.pas }
  {$I  sambasnapshotcapture.inc }
  {$I  sambasnapshotundocapture.inc }
  {$I  pc.pas }
  {$I  player.pas }
  {$I  opengl.pas }



function SambaFileStem(const kind:string; stamp:TDateTime; stock:integer):string;
begin
  Result:='Samba '+kind+' '+FormatDateTime('yyyymmdd_hhnn',stamp)+
    Format('_v%.2dp%.2ds%.2d_S%.3d',[SambaMajorVersion,SambaPointVersion,SambaStage,stock]);
end;

function HandOptionsText(jokers,mix,refills:integer; wildAllowed,needSamba,tenThousand:boolean):string;
begin
  Result:='Options: Jokers='+IntToStr(jokers)+', Wild canastas=';
  if wildAllowed then
  begin
    Result:=Result+'Allowed, Wild mix=';
    if mix=3 then Result:=Result+'4+3' else Result:=Result+'5+2';
  end
  else Result:=Result+'Not allowed, Wild mix=N/A';
  Result:=Result+', Going out=';
  if needSamba then Result:=Result+'Samba+another canasta' else Result:=Result+'Pure+Mixed';
  Result:=Result+', Winning score=';
  if tenThousand then Result:=Result+'10,000' else Result:=Result+'15,000';
  Result:=Result+', Stock replenishments=';
  if refills<0 then Result:=Result+'Unlimited' else Result:=Result+IntToStr(refills);
end;

// New game: shuffle the cards
procedure TForm1.ShuffleDeck;
var
  m,n,i,shuffleCount,activeCards,activeJokers,excludedCards,firstOwner,secondOwner,coveredRed,coveredWild: integer;
  initialMessage,discardDetail: string;

begin
  OpeningInstruction:='';
  bonusDiagCaptured:=False;
  Inc(DealHandNumber);
  // Early-meld fines belong to the hand in which they were incurred.
  playerEarlyMeldPenalties:=0;
  if (DealHandNumber mod 2)=1 then begin
    firstOwner:=OWNER_PLAYER; secondOwner:=OWNER_PC;
    initialMessage:='PC has dealt. ';
  end else begin
    firstOwner:=OWNER_PC; secondOwner:=OWNER_PLAYER;
    initialMessage:='You have dealt. ';
  end;
  // New hand: discard drag-layer paint priorities from the previous hand.
  // Otherwise old manually moved cards repaint over the freshly dealt fan.
  handPaintSerial:=0;
  for n:=1 to MAX+1 do handPaintOrder[n]:=0;
  ClearPendingMelds;
  hoverMeldCard:=0;
  pendingMeldButtonX:=0;
  pendingMeldButtonY:=0;
  for n:=1 to 20 do
  begin
    ftext[n].s:='';
    ftext[n].x:=0;

  end;
  for n:=1 to 3 do
  begin
    sprite[n].x[1]:=1;
    sprite[n].y[1]:=display^.h-10;
    sprite[n].x[2]:=144;
    sprite[n].y[2]:=display^.h-10;
    sprite[n].x[3]:=144;
    sprite[n].y[3]:=display^.h-193;
    sprite[n].x[4]:=1;
    sprite[n].y[4]:=display^.h-193;
    sprite[n].z:=n;
    sprite[n].speed:=5+n*5;
    sprite[n].rect.x:=1;
    sprite[n].rect.y:=display^.h-10;
  end;



  FirstDrawCompleted:=FALSE;
  bDisplayPoints:=FALSE;
  ResetGameWinner;
  isoundchannel:=0;
  ShowRedThree:=FALSE;
  AddToMeldRect.x:=0;
  ShowStockPile:=TRUE;
  ShowDiscardPile:=FALSE;
  MeldButtonRect.x:=0;
  PCMeldRect.y:=0;
  ShowPCMelds:=false; // Test 22: every new hand begins with player melds
  PendingPassCard:=0;
  GoOutMenuVisible:=FALSE;
  GameInProgress:=true;
  endHandViewActive:=false;
  stockViewActive:=false;
  stockViewPage:=0;
  endHandReviewOwner:=0;
  // Changed 11/02/2026 - A new game starts with no undo history.
  ClearMeldUndo;
  // Added 10/30/2026 - Clear locks when a new game starts.
  lockGroupMode:=false;
  lockClickConsumed:=false;
  nextLockedGroupId:=0;
  for n:=1 to MAX do begin
    lockedHandCard[n]:=false;
    lockedGroupId[n]:=0;
  end;
  btnContinue.enabled:=false;
  SambaRefreshScoreLabels;
  for n:=1 to 700 do siCanasta[n]:=0;
  PlayerOpeningMinimum:=50;
  PCOpeningMinimum:=50;
  stockReplenishedNotice:=FALSE;
  StockExhausted:=FALSE;
  stockEndAwaitingConfirm:=FALSE;
  PileToStock:=false;
  PilePickedUp:=false;
  PickupCount:=0; PickupArrowX:=-1; HandArrangementOverlay:=false;
  FillChar(PickupCardIDs,SizeOf(PickupCardIDs),0);
  FillChar(PickupCardOrder,SizeOf(PickupCardOrder),0);
  DiscardPileHeight:=display^.h-160;
  PlayerHandScore:=0;
  PCHandScore:=0;
  if PlayerGamePoints>=1500 then PlayerOpeningMinimum:=90;
  if PlayerGamePoints>=3000 then PlayerOpeningMinimum:=120;
  if PlayerGamePoints>=7000 then PlayerOpeningMinimum:=150;
  if PCGamePoints>=1500 then PCOpeningMinimum:=90;
  if PCGamePoints>=3000 then PCOpeningMinimum:=120;
  if PCGamePoints>=7000 then PCOpeningMinimum:=150;

  if (UseGerman) then addtext('ESC - Hauptmenue',False)
                else addtext('ESC - main menu',False);
  addtext(' ');

  RecordMessageHistory(HandOptionsText(ActiveJokerCount,CurrentOptions.WildMixLimit,
    StockRefillLimit,ActiveWildCanastasAllowed,RequireSambaToGoOut,b10000),False);

  // Record each side's opening requirement in Messages at every new hand.
  // The values are calculated from cumulative scores before any meld occurs.
  if UseGerman then
  begin
    addtext('Spieler: Erstes Auslegen mindestens '+IntToStr(PlayerOpeningMinimum)+' Punkte',False);
    addtext('PC: Erstes Auslegen mindestens '+IntToStr(PCOpeningMinimum)+' Punkte',False);
  end
  else
  begin
    addtext('Player opening meld: '+IntToStr(PlayerOpeningMinimum)+' points required',False);
    addtext('PC opening meld: '+IntToStr(PCOpeningMinimum)+' points required',False);
  end;
  addtext(' ');
  for n:=1 to MAX do PlayerDiscardedCards[n]:=0;
  OpeningState:=0;
  next5slot:=501;
  next6slot:=601;
  DiscardPileBlocked:=0;
  PlayerPilePickupPermission:=0;
  PlayerHasPureAndMixed:=FALSE;
  PCHasPureAndMixed:=FALSE;
  PCPureCanastaCount:=0;
  PCMixedCanastaCount:=0;
  PlayerPureCanastaCount:=0;
  PlayerMixedCanastaCount:=0;
  PlayerCollectingTwos:=FALSE;
  PlayerCollectingJokers:=FALSE;
  PlayerHasOnlyBlackThrees:=FALSE;
  PCGoingOut:=false;
  PlayerGoingOut:=false;
  PCTwosSlot:=0;
  pcjokerslot:=0;
  PCMixedWildSlot:=0;
  iRound:=0;
  PlayerHasTakenTurn:=false;
  RequiredPickupMatches:=2;
  StockRefillsUsed:=0;
  PCCompletionWaitUsed:=False;
  PCCompletionHolding:=False;
  TurnDrawCounter:=1;// Player turn count

  // PC strategy variables
  iSC:=5;           // Sequence threshold (PC hand size)
  PCPickupMinimum:=3;
  PCMeldPauseThreshold:=5;// Pause PC melding when discard pile is attractive
  PCAddPauseThreshold:=6;// Pause adding cards when discard pile is attractive
  //---------------------------------------------------------------------

  playsound('packen.wav');
  if (UseGerman) then sInfo:='Karten mischen'
                            else sInfo:='shuffling cards';

  // Construct the selected deck before shuffling. Keep 165 physical card
  // records for save compatibility, but place excluded printed Jokers in the
  // final three slots so they cannot participate in the active shuffle.
  for n:=1 to MAX do
  begin
    Cards[n].owner:=OWNER_STOCK;
    Cards[n].joker:=0;
    Cards[n].SequenceFlag:=0;
    Cards[n].IsRotated:=False;
    Cards[n].x:=10;
    Cards[n].y:=10;
    Cards[n].Rect.x:=10;
    Cards[n].Rect.y:=10;
  end;
  shuffleCount:=MAX;
  if ActiveJokerCount=6 then
  begin
    shuffleCount:=MAX-3;
    // Physical IDs 162..164 are the three extra printed Jokers.
    // Their initial positions are not contiguous because card 165 is a 9.
    m:=MAX;
    for n:=1 to shuffleCount do
      if (Cards[n].physicalId>=162) and (Cards[n].physicalId<=164) then
      begin
        while (m>shuffleCount) and
          (Cards[m].physicalId>=162) and (Cards[m].physicalId<=164) do Dec(m);
        if m<=shuffleCount then
          raise Exception.Create('Cannot partition excluded Jokers');
        swapcards(n,m);
        Dec(m);
      end;
    for n:=shuffleCount+1 to MAX do
      Cards[n].owner:=0;
  end;
  // Fisher-Yates only shuffles playable cards. No excluded card is ever
  // included in a stock shuffle, deal, or draw.
  for n:=shuffleCount downto 2 do
  begin
    m:=Random(n)+1;
    if m<>n then swapcards(n,m);
  end;
  activeCards:=0; activeJokers:=0; excludedCards:=0;
  for n:=1 to MAX do
  begin
    if Cards[n].owner=OWNER_STOCK then
    begin
      Inc(activeCards);
      if Cards[n].CardCode=500 then Inc(activeJokers);
      if (ActiveJokerCount=6) and
         (Cards[n].physicalId>=162) and (Cards[n].physicalId<=164) then
        raise Exception.Create('Excluded Joker remained in active stock');
    end
    else if Cards[n].owner=0 then Inc(excludedCards);
  end;
  if (activeCards<>156+ActiveJokerCount) or
     (activeJokers<>ActiveJokerCount) or
     (excludedCards<>9-ActiveJokerCount) then
    raise Exception.CreateFmt('Deck validation failed: %d cards, %d Jokers, %d excluded',
      [activeCards,activeJokers,excludedCards]);

  // Deal 15 alternating face-down cards to each hand, starting with
  // the nondealer. Initial red threes remain in hand until that turn.
  for n:=1 to 15 do
  begin
    i:=TopStockIndex;
    if i=0 then Break;
    Cards[i].owner:=firstOwner;
    i:=TopStockIndex;
    if i=0 then Break;
    Cards[i].owner:=secondOwner;
  end;

  // Start the discard pile. Covered red threes remain face up; covered
  // wild cards are rotated to indicate a frozen discard pile.
  coveredRed:=0;
  coveredWild:=0;
  repeat
    i:=TopStockIndex;
    if i=0 then Break;
    Cards[i].owner:=OWNER_DISCARD;
    // Keep the newest initial discard at the end of the card array,
    // just as normal player/PC discards do. The final ordinary card
    // must cover any rotated wild card regardless of shuffle order.
    i:=MoveCardToTop(i);
    if (Cards[i].CardCode=31) or (Cards[i].CardCode=32) then
      Inc(coveredRed)
    else if (Cards[i].CardCode>400) then
    begin
      Inc(coveredWild);
      RequiredPickupMatches:=3;
      RotateCard(i);
    end;
  until (Cards[i].CardCode>32) and (Cards[i].CardCode<400);

  discardDetail:='';
  if coveredRed>0 then
    discardDetail:=IntToStr(coveredRed)+' red 3';
  if coveredRed>1 then discardDetail:=discardDetail+'s';
  if coveredWild>0 then
  begin
    if discardDetail<>'' then discardDetail:=discardDetail+' and ';
    discardDetail:=discardDetail+IntToStr(coveredWild)+' wild card';
    if coveredWild>1 then discardDetail:=discardDetail+'s';
  end;
  if discardDetail<>'' then
    initialMessage:=initialMessage+'Initial discards included '+discardDetail+'. ';
  if firstOwner=OWNER_PLAYER then
    initialMessage:=initialMessage+'You have the first turn.'
  else
    initialMessage:=initialMessage+'PC takes the first turn.';
  // For a PC-first hand, do not leave a future-tense announcement on screen
  // after the PC has already played. Finalize it following PlayPCTurn below.
  if firstOwner=OWNER_PLAYER then
  begin
    OpeningInstruction:=initialMessage;
    RecordMessageHistory(initialMessage);
  end;
  for n:=1 to max do
  begin
    if Cards[n].owner=OWNER_DISCARD then PositionDiscard(n);
  end;

  // Stock is dealt from the highest array index down. Reverse only the
  // player's dealt records so the fan reads first-to-last, left-to-right.
  // Leave stock and PC order intact; Arrange Hand is the player's choice.
  n:=1; m:=MAX;
  while n<m do
  begin
    while (n<m) and (Cards[n].owner<>OWNER_PLAYER) do Inc(n);
    while (m>n) and (Cards[m].owner<>OWNER_PLAYER) do Dec(m);
    if n<m then
    begin
      swapcards(n,m);
      Inc(n); Dec(m);
    end;
  end;
  sort(OWNER_PC);
  ArrangeHands(0);
  UpdatePileCounts;
  DraggedCardIndex:=0;
  sInfo:=inttostr(3-TurnDrawCounter)+' karten ziehen';
  if (UseGerman) then sInfo:=inttostr(3-TurnDrawCounter)+' karten ziehen'
                            else sInfo:='draw '+inttostr(3-TurnDrawCounter)+' cards';

  //----------------------------SDL
      drawSDLcards(0,0);
  //---------------------------------------
  if firstOwner=OWNER_PC then
  begin
    iRound:=0; // The first PC turn must not meld or pick up the discard pile.
    TurnDrawCounter:=4;
    PlayPCTurn;
    if not (PCGoingOut or PlayerGoingOut or bDisplayPoints) then
    begin
      // PlayPCTurn has completed synchronously and returned control to the player.
      // Keep the dealer/discard details visible until the player's first draw.
      RecordMessageHistory(initialMessage+' PC has finished. Your turn: draw 2 cards.');
      // Use a concise instruction that fits the 1024x768 play window.
      OpeningInstruction:='PC finished its first turn. Your turn: draw 2 cards.';
    end
    else
    begin
      OpeningInstruction:='';
      RecordMessageHistory(initialMessage);
    end;
    drawSDLcards(0,0);
  end;
end;







procedure TForm1.English;
begin
  PointsLabelText:='points:';
  PlayerLabelText:='Player';
  btnNewGame.Caption:='New Game';
  btnContinue.Caption:='Continue';
  btnResume.Caption:='Resume';
  btnLanguage.Caption:='Deutsch';
  btnHelp.Caption:='Help';
end;





procedure TForm1.SetGermanLanguage;
begin
  PlayerLabelText:='Spieler';
  PointsLabelText:='Punkte:';
  PlayerLabelText:='Spieler';
  btnNewGame.caption:='neues Spiel';
  btnContinue.Caption:='fortsetzen';
  btnResume.Caption:='zurück';
  btnLanguage.Caption:='English';
  btnHelp.caption:='Hilfe';
end;





{$I  cardSetup.pas }

// Added 11/02/2026 - Remember the setup form location between launches.
// Temporary diagnostic for setup-window placement, including Exit Hand transitions.
procedure SambaSetupTrace(const EventName:string; AForm:TForm);
var detail:string;
begin
  try







      WriteStr(detail,FormatDateTime('yyyy-mm-dd hh:nn:ss',Now),' START ',EventName,
        ' L=',AForm.Left,' T=',AForm.Top,' W=',AForm.Width,' H=',AForm.Height,
        ' visible=',AForm.Visible,' ini=',GetAppConfigDir(False)+'Samba.ini');
    SambaWriteDiagnostic('Samba_Window_Geometry.log','Start',detail);
  except end;
end;

procedure TForm1.FormClose(Sender:TObject; var CloseAction:TCloseAction);
var ini:TIniFile;
    folder:string;
begin
  // Let the SDL event loop finish before destroying the Start form.
  if PlaySessionActive or ResumeStarting then begin
    PlayLoopRunning:=False;
    CloseAction:=caNone;
    Exit;
  end;
  // Never silently discard an unfinished action that cannot be serialized.
  if (PendingHand='') and ((GameInProgress and (HandSaveIssue<>'')) or stockEndAwaitingConfirm) then
  begin
    if MessageDlg('This action is unfinished. Exit using the last playable checkpoint?'+
       LineEnding+'Choose No to return and finish the action.',mtConfirmation,[mbYes,mbNo],0)<>mrYes then
    begin
      CloseAction:=caNone;
      Exit;
    end;
  end else
  try
    SambaSaveRecovery;
  except
    on E:Exception do
    begin
      ShowMessage('Automatic game save failed: '+E.Message);
      CloseAction:=caNone;
      Exit;
    end;
  end;
  // The mixer belongs to the application, not an individual hand.
  if AudioReady then
  begin
    MIX_CLOSEAUDIO;
    AudioReady:=False;
    TraceSoundFailure('Application exit: mixer closed',False);
  end;
  SDL_QUIT;
  SambaSetupTrace('FORM_CLOSE',Self);
  // Preserve the visible history window's last geometry on application exit.
  SaveMessageHistoryGeometry;
  if Assigned(Form2) then Form2.SaveWindowPosition;
  folder:=GetAppConfigDir(False);
  ForceDirectories(folder);
  ini:=OpenSambaIni(folder+'Samba.ini');
  try
    ini.WriteInteger('SetupWindow','Left',Left);
    ini.WriteInteger('SetupWindow','Top',Top);
  finally
    ini.Free;
  end;
end;

procedure TForm1.FormActivate(Sender: TObject);
begin
  form1isready:=TRUE;
  //foInfo.show;
  //sdlevents;
end;






procedure TForm1.meSoundOffClick(Sender: TObject);
begin
  SoundEnabled:=FALSE;
end;

procedure TForm1.meSoundonClick(Sender: TObject);
begin
  SoundEnabled:=TRUE;
end;

procedure TForm1.miAboutClick(Sender: TObject);
begin
  btnAboutClick(Sender);
end;



{procedure TForm1.miSaveClick(Sender: TObject);
var saveDialog : TSaveDialog;    // Save dialog variable
    filename:string;
begin
  saveDialog := TSaveDialog.Create(self);
  saveDialog.Title := 'Save file as';
  saveDialog.InitialDir := GetCurrentDir;// Set up the starting directory to be the current one
  saveDialog.Filter := 'SambaCanasta File|*.scf';// Allow only .txt and .doc file types to be saved
  saveDialog.DefaultExt := 'scf';// Set the default extension
  if saveDialog.Execute// Display the open file dialog
  then
  begin
    FileName:=saveDialog.FileName;
    unitSaveLoad.savegame(FileName);
    ShowMessage('game saved as : '+FileName);

  end;
  saveDialog.Free;// Free up the dialog
end;}

// Load a saved game
{procedure TForm1.miLoadClick(Sender: TObject);
var
  openDialog : TOpenDialog;    // Open dialog variable
  filename:string;
  n: integer;
begin
  openDialog := TOpenDialog.Create(self);
  openDialog.Title := 'Open file';
  openDialog.InitialDir := GetCurrentDir;
  openDialog.Filter := 'SambaCanasta File|*.scf';
  openDialog.DefaultExt := 'scf';
  if openDialog.Execute
  then
  begin
    FileName:=OpenDialog.FileName;
    unitSaveLoad.loadgame(FileName);
  end;
  openDialog.free;
  loadcards;
  if (miGerman.checked) then SetGermanLanguage else English;
  ArrangeAndScorePlayerMelds;
  ArrangeAndScorePCMelds(0);
  sorthand(1);
  for n:=1 to MAX do
  begin
    if Cards[n].IsRotated then
    begin
      Cards[n].IsRotated:=FALSE;
      RotateCard(n);
    end;
  end;
  if TurnDrawCounter <3 then
  begin
    if (miGerman.checked) then sInfo:=inttostr(3-TurnDrawCounter)+' Karten ziehen'
                           else sInfo:='draw '+inttostr(3-TurnDrawCounter)+' cards';
  end
  else
  begin
    if (miGerman.checked) then  sInfo:=' Karte abwerfen'
                           else sInfo:=' discard a card';
  end;
end;
 }


procedure TForm1.btnExitClick(Sender: TObject);
begin
  close;
end;

procedure TForm1.RefreshOptionButtons;
var changes:string;
begin
  changes:=OptionChanges(CurrentOptions,DefaultOptions,False);
  btnDefaultOptions.Enabled:=changes<>'';
  btnDefaultOptions.Hint:='Restore '+changes;
  btnDefaultOptions.ShowHint:=True;
  if b10000 then btnPoints.Caption:='10000' else btnPoints.Caption:='15000';
end;

procedure TForm1.ApplyOptions(const Requested:TSambaOptions; SaveDefault:boolean);
var newRules:TSambaOptions; changes:string; inGame:boolean;
begin
  inGame:=GameInProgress or btnContinue.Enabled or stockEndAwaitingConfirm or (PendingHand<>'');
  newRules:=Requested;
  if Trim(newRules.PlayerName)='' then newRules.PlayerName:='Player';
  if inGame and (newRules.JokerCount<>ActiveJokerCount) then
  begin
    newRules.JokerCount:=ActiveJokerCount;
    ShowMessage('The current deck keeps its Joker count. The default deck applies to the next new game.');
  end;
  if SaveDefault then
  begin
    if WriteDefaults(SambaOptionsIniPath,Requested) then begin
      DefaultOptions:=Requested;
      DefaultOptions.PlayerName:='Player'; // Rule templates never supply an identity.
    end
    else ShowMessage('Could not save default options to Samba.ini. Please try again.');
  end;
  changes:=OptionChanges(CurrentOptions,newRules);
  CurrentOptions:=newRules;
  SambaRefreshScoreLabels;
  if inGame and (changes<>'') then
    RecordMessageHistory('Options changed: '+changes,GameInProgress);
  RefreshOptionButtons;
end;

procedure TForm1.btnOptionsClick(Sender:TObject);
var draft:TSambaOptions; saveDefault:boolean;
begin
  if PlaySessionActive or ResumeStarting then Exit;
  draft:=CurrentOptions;
  saveDefault:=EditSambaOptions(Self,draft,DefaultOptions,
    GameInProgress or btnContinue.Enabled or stockEndAwaitingConfirm);
  // Only an explicit edit can change this Windows account's preference.
  // Opening Options for a replay must not adopt the recorded player.
  if draft.PlayerName<>CurrentOptions.PlayerName then begin
    if not WritePreferredName(SambaOptionsIniPath,draft.PlayerName) then begin
      ShowMessage('Could not save the player name. No changes applied. Please try again.');
      Exit;
    end;
    PreferredPlayerName:=draft.PlayerName;
  end;
  ApplyOptions(draft,saveDefault);
end;

procedure TForm1.btnDefaultOptionsClick(Sender:TObject);
var rules:TSambaOptions;
begin
  if PlaySessionActive or ResumeStarting then Exit;
  rules:=DefaultOptions;
  rules.PlayerName:=CurrentOptions.PlayerName;
  ApplyOptions(rules,False);
end;

procedure TForm1.btnAboutClick(Sender: TObject);
begin
  Form2.ShowAbout(Self,SambaDatedVersionText);
end;

// Display instructions
procedure TForm1.btnHelpClick(Sender: TObject);
begin
  OpenPlayerGuide;
end;

// Open local player help using the operating system's default viewer.
// Resolve relative to the executable, not the current working directory.
procedure TForm1.OpenPlayerGuide;
var basePath,playerPath,helpPath,detail:string;
    foundFile:boolean;

  function TryOpenHelp(const filePath:string):boolean;
  begin
    Result:=False;
    if not FileExists(filePath) then Exit;
    foundFile:=True;
    try
      Result:=LCLIntf.OpenDocument(filePath);
      if not Result then detail:='No viewer could open '+filePath;
    except
      on E:Exception do detail:=E.Message;
    end;
  end;

begin
  basePath:=IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName));
  helpPath:=basePath+'Documentation'+PathDelim;
  foundFile:=False;
  detail:='';
  if TryOpenHelp(helpPath+'Samba.html') then Exit;
  // Retain compatibility with older installations.
  playerPath:=helpPath+'Player'+PathDelim;
  if TryOpenHelp(playerPath+'Samba.html') then Exit;
  {$IFDEF UNIX}
  if TryOpenHelp('/usr/share/sambacanasta/Documentation/Player/Samba.html') then Exit;
  {$ENDIF}
  if foundFile then
    detail:='Cannot open Samba Help. '+detail
  else
    detail:='Samba Help files were not found. Expected:'+LineEnding+
      helpPath+'Samba.html'+LineEnding+
      'Copy the Documentation folder next to samba.exe.';
  SambaWriteDiagnostic('Samba_Help.log','Help',detail);
  if PlaySessionActive then RecordMessageHistory(detail)
  else ShowMessage(detail);
end;

// Change the language displayed by the interface.
procedure TForm1.btnLanguageClick(Sender: TObject);
begin
  if (UseGerman) then
  begin
    UseGerman:=false;
    English;
  end
  else
  begin
    UseGerman:=true;
    SetGermanLanguage;
  end;
  if (linux) then unitSaveLoad.savepre(dir+'/.sambacanasta/save/pre.sav') else
                  unitSaveLoad.savepre(dir+'\sambacanasta\save\pre.sav');
end;

procedure TForm1.btnpointsClick(Sender:TObject);
begin
  btnOptionsClick(Sender);
end;

procedure TForm1.ComboBox1Change(Sender: TObject);
var x:integer;
begin
  x:=combobox1.ItemIndex;
  if x=0 then
  begin
    resX:=1024;
    resy:=768;
  end;
  if x=1 then
  begin
    resX:=1280;
    resy:=720;
  end;
  if x=2 then
  begin
    resX:=1152;
    resy:=864;
  end;
  if x=3 then
  begin
    resX:=1200;
    resy:=900;
  end;
  if x=4 then
  begin
    resX:=1280;
    resy:=960;
  end;
  if x=5 then
  begin
    resX:=1600;
    resy:=900;
  end;
  if x=6 then
  begin
    resX:=1400;
    resy:=1050;
  end;
  if x=7 then
  begin
    resX:=1600;
    resy:=1200;
  end;
  if x=8 then
  begin
    resX:=1920;
    resy:=1080;
  end;
  if (form1isready) then
  begin
    if (chFullScreen.Checked) then bFullScreen:=TRUE else bFullScreen:=FALSE;
    if (linux) then unitSaveLoad.savepre(dir+'/.sambacanasta/save/pre.sav') else
                    unitSaveLoad.savepre(dir+'\sambacanasta\save\pre.sav');
  end;
end;


procedure TForm1.miExitClick(Sender: TObject);
begin
  Close;
end;

procedure TForm1.seVolumeChange(Sender: TObject);
begin
  volume:=seVolume.Value;
  if (form1isready) then
  begin
    if (linux) then unitSaveLoad.savepre(dir+'/.sambacanasta/save/pre.sav') else
                    unitSaveLoad.savepre(dir+'\sambacanasta\save\pre.sav');
  end;
end;

initialization
  // The caption, About box and both filename formats share the same numbers.
  SambaVersionText:='v'+SambaVersionNumber(SambaMajorVersion,SambaPointVersion);
  // Saved hands keep the build revision for sorting and compatibility.
  SambaRecordedVersionText:=Format('%s Stage %d',[SambaVersionText,SambaStage]);
  if SambaShowsStage(SambaMajorVersion,SambaPointVersion) then
    SambaVersionText:=SambaRecordedVersionText;
  SambaDatedVersionText:=SambaVersionText+' ('+SambaBuildDate+')';
  StartDiagnosticSession(SambaVersionText);
end.


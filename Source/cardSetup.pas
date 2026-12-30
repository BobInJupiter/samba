// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(* Initialize the deck and load the card artwork. *)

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

// Assign the card types and values for the full deck.
procedure TForm1.setcards;
var varCardId: Integer;
begin
    // Ace of clubs
        Cards[1].value:=20;Cards[1].CardCode:=144;
        Cards[2].value:=20;Cards[2].CardCode:=144;
        Cards[3].value:=20;Cards[3].CardCode:=144;
        // Ace of spades
        Cards[4].value:=20;Cards[4].CardCode:=143;
        Cards[5].value:=20;Cards[5].CardCode:=143;
        Cards[6].value:=20;Cards[6].CardCode:=143;
        // Ace of hearts
        Cards[7].value:=20;Cards[7].CardCode:=142;
        Cards[8].value:=20;Cards[8].CardCode:=142;
        Cards[9].value:=20;Cards[9].CardCode:=142;
        // Ace of diamonds (card-art code C)
        Cards[10].value:=20;Cards[10].CardCode:=141;
        Cards[11].value:=20;Cards[11].CardCode:=141;
        Cards[12].value:=20;Cards[12].CardCode:=141;
        // King of clubs
        Cards[13].value:=10;Cards[13].CardCode:=134;
        Cards[14].value:=10;Cards[14].CardCode:=134;
        Cards[15].value:=10;Cards[15].CardCode:=134;
        // King of spades
        Cards[16].value:=10;Cards[16].CardCode:=133;
        Cards[17].value:=10;Cards[17].CardCode:=133;
        Cards[18].value:=10;Cards[18].CardCode:=133;
        // King of hearts
        Cards[19].value:=10;Cards[19].CardCode:=132;
        Cards[20].value:=10;Cards[20].CardCode:=132;
        Cards[21].value:=10;Cards[21].CardCode:=132;
        // King of diamonds (card-art code C)
        Cards[22].value:=10;Cards[22].CardCode:=131;
        Cards[23].value:=10;Cards[23].CardCode:=131;
        Cards[24].value:=10;Cards[24].CardCode:=131;
        // Queen of clubs
        Cards[25].value:=10;Cards[25].CardCode:=124;
        Cards[26].value:=10;Cards[26].CardCode:=124;
        Cards[27].value:=10;Cards[27].CardCode:=124;
        // Queen of spades
        Cards[28].value:=10;Cards[28].CardCode:=123;
        Cards[29].value:=10;Cards[29].CardCode:=123;
        Cards[30].value:=10;Cards[30].CardCode:=123;
        // Queen of hearts
        Cards[31].value:=10;Cards[31].CardCode:=122;
        Cards[32].value:=10;Cards[32].CardCode:=122;
        Cards[33].value:=10;Cards[33].CardCode:=122;
        // Queen of diamonds (card-art code C)
        Cards[34].value:=10;Cards[34].CardCode:=121;
        Cards[35].value:=10;Cards[35].CardCode:=121;
        Cards[36].value:=10;Cards[36].CardCode:=121;
        // Jack of clubs
        Cards[37].value:=10;Cards[37].CardCode:=114;
        Cards[38].value:=10;Cards[38].CardCode:=114;
        Cards[39].value:=10;Cards[39].CardCode:=114;
        // Jack of spades
        Cards[40].value:=10;Cards[40].CardCode:=113;
        Cards[41].value:=10;Cards[41].CardCode:=113;
        Cards[42].value:=10;Cards[42].CardCode:=113;
        // Jack of hearts
        Cards[43].value:=10;Cards[43].CardCode:=112;
        Cards[44].value:=10;Cards[44].CardCode:=112;
        Cards[45].value:=10;Cards[45].CardCode:=112;
        // Jack of diamonds (card-art code C)
        Cards[46].value:=10;Cards[46].CardCode:=111;
        Cards[47].value:=10;Cards[47].CardCode:=111;
        Cards[48].value:=10;Cards[48].CardCode:=111;
        // 10 of clubs
        Cards[49].value:=10;Cards[49].CardCode:=104;
        Cards[50].value:=10;Cards[50].CardCode:=104;
        Cards[51].value:=10;Cards[51].CardCode:=104;
        // 10 of spades
        Cards[52].value:=10;Cards[52].CardCode:=103;
        Cards[53].value:=10;Cards[53].CardCode:=103;
        Cards[54].value:=10;Cards[54].CardCode:=103;
        // 10 of hearts
        Cards[55].value:=10;Cards[55].CardCode:=102;
        Cards[56].value:=10;Cards[56].CardCode:=102;
        Cards[57].value:=10;Cards[57].CardCode:=102;
        // 10 of diamonds (card-art code C)
        Cards[58].value:=10;Cards[58].CardCode:=101;
        Cards[59].value:=10;Cards[59].CardCode:=101;
        Cards[60].value:=10;Cards[60].CardCode:=101;
        // 9 of clubs
        Cards[61].value:=10;Cards[61].CardCode:=94;
        Cards[62].value:=10;Cards[62].CardCode:=94;
        Cards[63].value:=10;Cards[63].CardCode:=94;
        // 9 of spades
        Cards[64].value:=10;Cards[64].CardCode:=93;
        Cards[65].value:=10;Cards[65].CardCode:=93;
        Cards[66].value:=10;Cards[66].CardCode:=93;
        // 9 of hearts
        Cards[67].value:=10;Cards[67].CardCode:=92;
        Cards[68].value:=10;Cards[68].CardCode:=92;
        Cards[69].value:=10;Cards[69].CardCode:=92;
        // 9 of diamonds (card-art code C)
        Cards[70].value:=10;Cards[70].CardCode:=91;
        Cards[165].value:=10;Cards[165].CardCode:=91;
        Cards[71].value:=10;Cards[71].CardCode:=91;
         // 8 of clubs
        Cards[72].value:=10;Cards[72].CardCode:=84;
        Cards[73].value:=10;Cards[73].CardCode:=84;
        Cards[74].value:=10;Cards[74].CardCode:=84;
        // 8 of spades
        Cards[75].value:=10;Cards[75].CardCode:=83;
        Cards[76].value:=10;Cards[76].CardCode:=83;
        Cards[77].value:=10;Cards[77].CardCode:=83;
        // 8 of hearts
        Cards[78].value:=10;Cards[78].CardCode:=82;
        Cards[79].value:=10;Cards[79].CardCode:=82;
        Cards[80].value:=10;Cards[80].CardCode:=82;
        // 8 of diamonds (card-art code C)
        Cards[81].value:=10;Cards[81].CardCode:=81;
        Cards[82].value:=10;Cards[82].CardCode:=81;
        Cards[83].value:=10;Cards[83].CardCode:=81;
         // 7 of clubs
        Cards[84].value:=5;Cards[84].CardCode:=74;
        Cards[85].value:=5;Cards[85].CardCode:=74;
        Cards[86].value:=5;Cards[86].CardCode:=74;
        // 7 of spades
        Cards[87].value:=5;Cards[87].CardCode:=73;
        Cards[88].value:=5;Cards[88].CardCode:=73;
        Cards[89].value:=5;Cards[89].CardCode:=73;
        // 7 of hearts
        Cards[90].value:=5;Cards[90].CardCode:=72;
        Cards[91].value:=5;Cards[91].CardCode:=72;
        Cards[92].value:=5;Cards[92].CardCode:=72;
        // 7 of diamonds (card-art code C)
        Cards[93].value:=5;Cards[93].CardCode:=71;
        Cards[94].value:=5;Cards[94].CardCode:=71;
        Cards[95].value:=5;Cards[95].CardCode:=71;
         // 6 of clubs
        Cards[96].value:=5;Cards[96].CardCode:=64;
        Cards[97].value:=5;Cards[97].CardCode:=64;
        Cards[98].value:=5;Cards[98].CardCode:=64;
        // 6 of spades
        Cards[99].value:=5;Cards[99].CardCode:=63;
        Cards[100].value:=5;Cards[100].CardCode:=63;
        Cards[101].value:=5;Cards[101].CardCode:=63;
        // 6 of hearts
        Cards[102].value:=5;Cards[102].CardCode:=62;
        Cards[103].value:=5;Cards[103].CardCode:=62;
        Cards[104].value:=5;Cards[104].CardCode:=62;
        // 6 of diamonds (card-art code C)
        Cards[105].value:=5;Cards[105].CardCode:=61;
        Cards[106].value:=5;Cards[106].CardCode:=61;
        Cards[107].value:=5;Cards[107].CardCode:=61;
         // 5 of clubs
        Cards[108].value:=5;Cards[108].CardCode:=54;
        Cards[109].value:=5;Cards[109].CardCode:=54;
        Cards[110].value:=5;Cards[110].CardCode:=54;
        // 5 of spades
        Cards[111].value:=5;Cards[111].CardCode:=53;
        Cards[112].value:=5;Cards[112].CardCode:=53;
        Cards[113].value:=5;Cards[113].CardCode:=53;
        // 5 of hearts
        Cards[114].value:=5;Cards[114].CardCode:=52;
        Cards[115].value:=5;Cards[115].CardCode:=52;
        Cards[116].value:=5;Cards[116].CardCode:=52;
        // 5 of diamonds (card-art code C)
        Cards[117].value:=5;Cards[117].CardCode:=51;
        Cards[118].value:=5;Cards[118].CardCode:=51;
        Cards[119].value:=5;Cards[119].CardCode:=51;
         // 4 of clubs
        Cards[120].value:=5;Cards[120].CardCode:=44;
        Cards[121].value:=5;Cards[121].CardCode:=44;
        Cards[122].value:=5;Cards[122].CardCode:=44;
        // 4 of spades
        Cards[123].value:=5;Cards[123].CardCode:=43;
        Cards[124].value:=5;Cards[124].CardCode:=43;
        Cards[125].value:=5;Cards[125].CardCode:=43;
        // 4 of hearts
        Cards[126].value:=5;Cards[126].CardCode:=42;
        Cards[127].value:=5;Cards[127].CardCode:=42;
        Cards[128].value:=5;Cards[128].CardCode:=42;
        // 4 of diamonds (card-art code C)
        Cards[129].value:=5;Cards[129].CardCode:=41;
        Cards[130].value:=5;Cards[130].CardCode:=41;
        Cards[131].value:=5;Cards[131].CardCode:=41;
         // 3 of clubs
        Cards[132].value:=5;Cards[132].CardCode:=34;
        Cards[133].value:=5;Cards[133].CardCode:=34;
        Cards[134].value:=5;Cards[134].CardCode:=34;
        // 3 of spades
        Cards[135].value:=5;Cards[135].CardCode:=33;
        Cards[136].value:=5;Cards[136].CardCode:=33;
        Cards[137].value:=5;Cards[137].CardCode:=33;
        // 3 of hearts
        Cards[138].value:=100;Cards[138].CardCode:=32;
        Cards[139].value:=100;Cards[139].CardCode:=32;
        Cards[140].value:=100;Cards[140].CardCode:=32;
        // 3 of diamonds (card-art code C)
        Cards[141].value:=100;Cards[141].CardCode:=31;
        Cards[142].value:=100;Cards[142].CardCode:=31;
        Cards[143].value:=100;Cards[143].CardCode:=31;
         // 2 of clubs
        Cards[144].value:=20;Cards[144].CardCode:=499;
        Cards[145].value:=20;Cards[145].CardCode:=499;
        Cards[146].value:=20;Cards[146].CardCode:=499;
        // 2 of spades
        Cards[147].value:=20;Cards[147].CardCode:=498;
        Cards[148].value:=20;Cards[148].CardCode:=498;
        Cards[149].value:=20;Cards[149].CardCode:=498;
        // 2 of hearts
        Cards[150].value:=20;Cards[150].CardCode:=497;
        Cards[151].value:=20;Cards[151].CardCode:=497;
        Cards[152].value:=20;Cards[152].CardCode:=497;
        // 2 of diamonds (card-art code C)
        Cards[153].value:=20;Cards[153].CardCode:=496;
        Cards[154].value:=20;Cards[154].CardCode:=496;
        Cards[155].value:=20;Cards[155].CardCode:=496;
        // Printed joker
        Cards[156].value:=50;Cards[156].CardCode:=500;
        Cards[157].value:=50;Cards[157].CardCode:=500;
        Cards[158].value:=50;Cards[158].CardCode:=500;
        // Printed joker
        Cards[159].value:=50;Cards[159].CardCode:=500;
        Cards[160].value:=50;Cards[160].CardCode:=500;
        Cards[161].value:=50;Cards[161].CardCode:=500;
        // Printed joker
        Cards[162].value:=50;Cards[162].CardCode:=500;
        Cards[163].value:=50;Cards[163].CardCode:=500;
        Cards[164].value:=50;Cards[164].CardCode:=500;

    // Permanent identity is assigned before shuffling; whole-record swaps
    // carry these fields with the physical card.
    for varCardId:=1 to MAX do begin
      Cards[varCardId].physicalId:=varCardId;
      Cards[varCardId].OriginalCardCode:=Cards[varCardId].CardCode;
    end;
end;

// Load card face/back graphics and initialize card display surfaces.
// Each numeric type maps to an image filename; changing German B/D
// artwork to English J/Q may require updated graphics, not new logic.
procedure TForm1.loadcards(restoreDiscardFaces:boolean);
var sfolder: string;
    n,FaceCode:integer;
    backId:integer;
    backFile:string;
    ImagePathPtr:pchar;
begin

        if (Linux) then sfolder:='/pics/' else sfolder:='\pics\';

        for n:=1 to MAX do
        begin
          // Legacy saves may have no physical ID. Keep the fallback local.
          backId:=Cards[n].physicalId;
          if (backId<1) or (backId>MAX) then backId:=n;
          case (backId-1) mod 3 of
            0: backFile:='b1fv.png';
            1: backFile:='b2fv.png';
            2: backFile:='b3fv.png';
          end;
          Cards[n].iBack:=IMG_LOAD(PChar(carddir+sfolder+backFile));
          if Cards[n].iBack=nil then raise Exception.Create('Cannot load '+backFile);

          // JSON restores IsRotated before loading artwork. Select the matching
          // face once, without toggling the saved flag or changing pile order.
          if restoreDiscardFaces and (Cards[n].owner=OWNER_DISCARD) and Cards[n].IsRotated then
          begin
            case Cards[n].CardCode of
              496: ImagePathPtr:=pchar(carddir+sfolder+'52a.png');
              497: ImagePathPtr:=pchar(carddir+sfolder+'51a.png');
              498: ImagePathPtr:=pchar(carddir+sfolder+'50a.png');
              499: ImagePathPtr:=pchar(carddir+sfolder+'49a.png');
              500: ImagePathPtr:=pchar(carddir+sfolder+'53a.png');
              else ImagePathPtr:=nil;
            end;
            if ImagePathPtr<>nil then
            begin
              Cards[n].iFront:=IMG_LOAD(ImagePathPtr);
              Continue;
            end;
          end;

          // A melded wild carries the rank it represents in CardCode.
          // Use its printed face for both tables without changing the meld.
          FaceCode:=Cards[n].CardCode;
          if restoreDiscardFaces and (Cards[n].owner>=500) and (Cards[n].owner<700) and
             (Cards[n].OriginalCardCode>=496) and (Cards[n].OriginalCardCode<=500) then
            FaceCode:=Cards[n].OriginalCardCode;
          if FaceCode=144 then ImagePathPtr:=pchar(carddir+sfolder+'1.png');// Ace of clubs
          if FaceCode=143 then ImagePathPtr:=pchar(carddir+sfolder+'2.png');// Ace of spades
          if FaceCode=142 then ImagePathPtr:=pchar(carddir+sfolder+'3.png');// Ace of hearts
          if FaceCode=141 then ImagePathPtr:=pchar(carddir+sfolder+'4.png');// Ace of diamonds (card-art code C)

          if FaceCode=134 then ImagePathPtr:=pchar(carddir+sfolder+'5.png');// King of clubs
          if FaceCode=133 then ImagePathPtr:=pchar(carddir+sfolder+'6.png');// King of spades
          if FaceCode=132 then ImagePathPtr:=pchar(carddir+sfolder+'7.png');// King of hearts
          if FaceCode=131 then ImagePathPtr:=pchar(carddir+sfolder+'8.png');// King of diamonds (card-art code C)

          if FaceCode=124 then ImagePathPtr:=pchar(carddir+sfolder+'9.png');// Queen of clubs
          if FaceCode=123 then ImagePathPtr:=pchar(carddir+sfolder+'10.png');// Queen of spades
          if FaceCode=122 then ImagePathPtr:=pchar(carddir+sfolder+'11.png');// Queen of hearts
          if FaceCode=121 then ImagePathPtr:=pchar(carddir+sfolder+'12.png');// Queen of diamonds (card-art code C)

          if FaceCode=114 then ImagePathPtr:=pchar(carddir+sfolder+'13.png');// Jack of clubs
          if FaceCode=113 then ImagePathPtr:=pchar(carddir+sfolder+'14.png');// Jack of spades
          if FaceCode=112 then ImagePathPtr:=pchar(carddir+sfolder+'15.png');// Jack of hearts
          if FaceCode=111 then ImagePathPtr:=pchar(carddir+sfolder+'16.png');// Jack of diamonds (card-art code C)

          if FaceCode=104 then ImagePathPtr:=pchar(carddir+sfolder+'17.png');// 10 of clubs
          if FaceCode=103 then ImagePathPtr:=pchar(carddir+sfolder+'18.png');// 10 of spades
          if FaceCode=102 then ImagePathPtr:=pchar(carddir+sfolder+'19.png');// 10 of hearts
          if FaceCode=101 then ImagePathPtr:=pchar(carddir+sfolder+'20.png');// 10 of diamonds (card-art code C)

          if FaceCode=94 then ImagePathPtr:=pchar(carddir+sfolder+'21.png');// 9 of clubs
          if FaceCode=93 then ImagePathPtr:=pchar(carddir+sfolder+'22.png');// 9 of spades
          if FaceCode=92 then ImagePathPtr:=pchar(carddir+sfolder+'23.png');// 9 of hearts
          if FaceCode=91 then ImagePathPtr:=pchar(carddir+sfolder+'24.png');// 9 of diamonds (card-art code C)

          if FaceCode=84 then ImagePathPtr:=pchar(carddir+sfolder+'25.png');// 8 of clubs
          if FaceCode=83 then ImagePathPtr:=pchar(carddir+sfolder+'26.png');// 8 of spades
          if FaceCode=82 then ImagePathPtr:=pchar(carddir+sfolder+'27.png');// 8 of hearts
          if FaceCode=81 then ImagePathPtr:=pchar(carddir+sfolder+'28.png');// 8 of diamonds (card-art code C)

          if FaceCode=74 then ImagePathPtr:=pchar(carddir+sfolder+'29.png');// 7 of clubs
          if FaceCode=73 then ImagePathPtr:=pchar(carddir+sfolder+'30.png');// 7 of spades
          if FaceCode=72 then ImagePathPtr:=pchar(carddir+sfolder+'31.png');// 7 of hearts
          if FaceCode=71 then ImagePathPtr:=pchar(carddir+sfolder+'32.png');// 7 of diamonds (card-art code C)

          if FaceCode=64 then ImagePathPtr:=pchar(carddir+sfolder+'33.png');// 6 of clubs
          if FaceCode=63 then ImagePathPtr:=pchar(carddir+sfolder+'34.png');// 6 of spades
          if FaceCode=62 then ImagePathPtr:=pchar(carddir+sfolder+'35.png');// 6 of hearts
          if FaceCode=61 then ImagePathPtr:=pchar(carddir+sfolder+'36.png');// 6 of diamonds (card-art code C)

          if FaceCode=54 then ImagePathPtr:=pchar(carddir+sfolder+'37.png');// 5 of clubs
          if FaceCode=53 then ImagePathPtr:=pchar(carddir+sfolder+'38.png');// 5 of spades
          if FaceCode=52 then ImagePathPtr:=pchar(carddir+sfolder+'39.png');// 5 of hearts
          if FaceCode=51 then ImagePathPtr:=pchar(carddir+sfolder+'40.png');// 5 of diamonds (card-art code C)

          if FaceCode=44 then ImagePathPtr:=pchar(carddir+sfolder+'41.png');// 4 of clubs
          if FaceCode=43 then ImagePathPtr:=pchar(carddir+sfolder+'42.png');// 4 of spades
          if FaceCode=42 then ImagePathPtr:=pchar(carddir+sfolder+'43.png');// 4 of hearts
          if FaceCode=41 then ImagePathPtr:=pchar(carddir+sfolder+'44.png');// 4 of diamonds (card-art code C)

          if FaceCode=34 then ImagePathPtr:=pchar(carddir+sfolder+'45.png');// 3 of clubs
          if FaceCode=33 then ImagePathPtr:=pchar(carddir+sfolder+'46.png');// 3 of spades
          if FaceCode=32 then ImagePathPtr:=pchar(carddir+sfolder+'47.png');// 3 of hearts
          if FaceCode=31 then ImagePathPtr:=pchar(carddir+sfolder+'48.png');// 3 of diamonds (card-art code C)

          if FaceCode=499 then ImagePathPtr:=pchar(carddir+sfolder+'49.png');// 2 of clubs
          if FaceCode=498 then ImagePathPtr:=pchar(carddir+sfolder+'50.png');// 2 of spades
          if FaceCode=497 then ImagePathPtr:=pchar(carddir+sfolder+'51.png');// 2 of hearts
          if FaceCode=496 then ImagePathPtr:=pchar(carddir+sfolder+'52.png');// 2 of diamonds (card-art code C)

          if FaceCode=500 then ImagePathPtr:=pchar(carddir+sfolder+'53.png');// Joker

          Cards[n].iFront:=IMG_LOAD(ImagePathPtr);
      end;
end;

// Restore the saved setup position after startup, or the live desktop
// position captured before entering SDL. Defer a second restoration until
// LCL has processed the display-mode change and restored the desktop.
procedure TForm1.FinishFullScreenReturn(Sender:TObject);
begin
  SetupReturnTimer.Enabled:=False;
  if PlaySessionActive or SetupPositionCaptured then Exit;
  FinishHistoryReturn;
  if not Visible then Exit;
  SambaSetupTrace('FULLSCREEN_SETTLED target='+IntToStr(SetupReturnLeft)+
    ','+IntToStr(SetupReturnTop)+' desktop='+IntToStr(Screen.Width)+
    'x'+IntToStr(Screen.Height),Self);
  {$IFDEF WINDOWS}
  // Leave an active title-bar drag alone.
  if GetKeyState(VK_LBUTTON)<0 then Exit;
  {$ENDIF}
  RestoreSetupWindowPosition(SetupRestoreToken);
end;

procedure TForm1.RestoreSetupWindowPosition(Data: PtrInt);
var ini:TIniFile;
    savedLeft,savedTop,monitorIndex:integer;
begin
  if not HandleAllocated or PlaySessionActive then Exit;
  if Data=0 then
  begin
    // A startup callback must not interfere with a game already entered.
    if SetupRestoreToken<>0 then Exit;
    ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
    try
      savedLeft:=ini.ReadInteger('SetupWindow','Left',Left);
      savedTop:=ini.ReadInteger('SetupWindow','Top',Top);
    finally
      ini.Free;
    end;
  end
  else
  begin
    if (Data<>SetupRestoreToken) or SetupPositionCaptured then Exit;
    savedLeft:=SetupReturnLeft;
    savedTop:=SetupReturnTop;
  end;
  for monitorIndex:=0 to Screen.MonitorCount-1 do
    if (savedLeft+Width>Screen.Monitors[monitorIndex].BoundsRect.Left) and
       (savedLeft<Screen.Monitors[monitorIndex].BoundsRect.Right) and
       (savedTop+Height>Screen.Monitors[monitorIndex].BoundsRect.Top) and
       (savedTop<Screen.Monitors[monitorIndex].BoundsRect.Bottom) then
    begin
      Position:=poDesigned;
      if (Left<>savedLeft) or (Top<>savedTop) then
        SetBounds(savedLeft,savedTop,Width,Height);
      if Data<>0 then SambaSetupTrace('PLAY_RETURN_RESTORE',Self);
      Exit;
    end;
  if Data<>0 then SambaSetupTrace('PLAY_RETURN_POSITION_OFFSCREEN',Self);
end;

// Remember the most recently selected game file between Samba sessions.
function SambaLastGamePath: string;
var Settings:TIniFile;
begin
  Settings:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
  try
    Result:=Settings.ReadString('SavedGames','LastFile','');
  finally
    Settings.Free;
  end;
  if Result='' then
    Result:=IncludeTrailingPathDelimiter(DefaultSavedGamesDirectory)+'SambaSave.json';
end;

procedure SambaRememberGamePath(const FileName:string);
var Settings:TIniFile;
begin
  ForceDirectories(GetAppConfigDir(False));
  Settings:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
  try
    Settings.WriteString('SavedGames','LastFile',ExpandFileName(FileName));
    Settings.UpdateFile;
  finally
    Settings.Free;
  end;
end;

// One recovery slot holds either a playable hand or completed scores.

var
  SambaScoreHeading, SambaScoreHandCount, SambaPlayerScore, SambaPCScore, SambaStartVersion: TLabel;
  SambaRecoveryReady: Boolean = False;

function SambaRecoveryPath: string;
begin
  Result:=IncludeTrailingPathDelimiter(DefaultSavedGamesDirectory)+
    '$$SambaGameInProgress.json';
end;

procedure SambaRefreshScoreLabels;
var completedHands:integer; showScores:boolean; shortName:string;
begin
  if SambaScoreHeading=nil then Exit;
  // DealHandNumber is one-based during a live hand, and is the completed
  // count at the existing inter-hand recovery boundary.
  completedHands:=Form1.DealHandNumber;
  if Form1.GameInProgress or (PendingHand<>'') then Dec(completedHands);
  showScores:=(completedHands>0) and
    (Form1.btnContinue.Enabled or Form1.GameInProgress or (PendingHand<>'')) and
    (not Form1.PlayerWinsGame) and (not Form1.PCWinsGame);
  SambaScoreHeading.Visible:=showScores;
  SambaScoreHandCount.Visible:=showScores;
  SambaPlayerScore.Visible:=showScores;
  SambaPCScore.Visible:=showScores;
  if completedHands=1 then SambaScoreHandCount.Caption:='(after 1 hand)'
  else SambaScoreHandCount.Caption:='(after '+IntToStr(completedHands)+' hands)';
  SambaScoreHandCount.Left:=SambaScoreHeading.Left+SambaScoreHeading.Width+6;
  SambaPlayerScore.Caption:=DisplayName(Form1.CurrentOptions.PlayerName)+': '+FormatFloat('#,##0',Form1.PlayerGamePoints);
  SambaPlayerScore.Hint:=SambaPlayerScore.Caption;
  SambaPlayerScore.ShowHint:=True;
  SambaPlayerScore.Font.Height:=SambaScoreHeading.Font.Height;
  Form1.Canvas.Font.Assign(SambaPlayerScore.Font);
  while (Form1.Canvas.TextWidth(SambaPlayerScore.Caption)>SambaPlayerScore.Width-2) and
    (SambaPlayerScore.Font.Height< -10) do begin
    SambaPlayerScore.Font.Height:=SambaPlayerScore.Font.Height+1;
    Form1.Canvas.Font.Assign(SambaPlayerScore.Font);
  end;
  shortName:=DisplayName(Form1.CurrentOptions.PlayerName);
  while (Length(shortName)>1) and
    (Form1.Canvas.TextWidth(SambaPlayerScore.Caption)>SambaPlayerScore.Width-2) do begin
    Delete(shortName,Length(shortName),1);
    SambaPlayerScore.Caption:=shortName+'...: '+FormatFloat('#,##0',Form1.PlayerGamePoints);
  end;
  SambaPCScore.Caption:='PC: '+FormatFloat('#,##0',Form1.PCGamePoints);
end;

// Use the selected game target; maxp is local to the scoring routines.
function SambaRecoveryTargetScore: Integer;
begin
  if Form1.b10000 then Result:=10000 else Result:=15000;
end;

// Both Save Game and recovery serialize only a stable Player position.
function TForm1.HandSaveIssue:string;
var I:Integer; Reason:string;
begin
  Reason:='';
  if not GameInProgress then Reason:='No game is in progress';
  if (TurnDrawCounter<1) or (TurnDrawCounter>3) then Reason:='The hand is not at a playable turn';
  if DraggedCardIndex<>0 then Reason:='A card is still being dragged';
  if pendingMeldCount<>0 then Reason:='A meld selection is unfinished';
  if PendingPassCard<>0 then Reason:='Click PASS before saving the game';
  if lockGroupMode then Reason:='Finish lock-group selection first';
  if StockExhausted or PlayerGoingOut or PCGoingOut or
     bDisplayPoints or endHandViewActive or endHandReviewActive then
    Reason:='The hand is in an end-of-hand or review state';
  for I:=1 to MAX do
    if (Cards[I].owner=7) or (Cards[I].owner=8) then
      Reason:='A card is in a temporary selection buffer';
  Result:=Reason;
end;

function TForm1.CapturePlayableHand:TJSONObject;
var
  G:TSambaGameplayState;
  V:TSambaVisualState;
  U:TSambaUndoHistory;
  Root,State,Pickup:TJSONObject;
  History,PickupOrder:TJSONArray;
  I:Integer;
begin
  Root:=nil;
  try
    CaptureMappedGameplaySnapshot(G);
    CaptureVisualSnapshot(V);
    CaptureUndoSnapshot(U);
    Root:=NewSnapshotEnvelope;
    Root.Add('diagnosticOnly',False);
    Root.Add('restorable',True);
    Root.Add('comment','Samba playable saved game');
    Root.Add('programVersion',SambaRecordedVersionText);
    State:=TJSONObject.Create;
    Root.Add('state',State);
    State.Add('gameplay',EncodeGameplayState(G));
    State.Add('gameID',StatsGameID);
    State.Add('options',EncodeOptions(CurrentOptions));
    State.Add('discardHistoryFormat','cardCodes');
    State.Add('pcCompletionWaitUsed',PCCompletionWaitUsed);
    State.Add('visual',EncodeVisualState(V));
    State.Add('undoHistory',EncodeUndoHistory(U));
    State.Add('compactHandOverlay',HandArrangementOverlay);
    if PickupArrowX>=0 then begin
      Pickup:=TJSONObject.Create;
      State.Add('pickup',Pickup);
      Pickup.Add('count',PickupCount);
      Pickup.Add('points',PickupPoints);
      Pickup.Add('pageStart',PickupPageStart);
      PickupOrder:=TJSONArray.Create;
      Pickup.Add('order',PickupOrder);
      for I:=1 to MAX do
        if PickupCardIDs[I] then PickupOrder.Add(PickupCardOrder[I])
        else PickupOrder.Add(0);
    end;
    History:=TJSONArray.Create;
    if MessageHistoryLines<>nil then
      for I:=0 to MessageHistoryLines.Count-1 do History.Add(MessageHistoryLines[I]);
    State.Add('messageHistory',History);
    if not ValidateCardSnapshot(TJSONObject(State.Find('visual')),MAX) then
      raise Exception.Create('Incomplete card capture');
    Result:=Root;
  except
    Root.Free;
    raise;
  end;
end;

procedure DecodePlayableHand(Root:TJSONObject; out G:TSambaGameplayState;
  out V:TSambaVisualState; out U:TSambaUndoHistory; out savedRules:TSambaOptions);
var State:TJSONObject; I:Integer;
begin
    State:=TJSONObject(Root.Find('state'));
    if not (State.Find('gameplay') is TJSONObject) or
       not (State.Find('undoHistory') is TJSONObject) then
      raise Exception.Create('Incomplete gameplay or Undo state');
    DecodeGameplayState(TJSONObject(State.Find('gameplay')),G);
    DecodeVisualState(TJSONObject(State.Find('visual')),V);
    DecodeUndoHistory(TJSONObject(State.Find('undoHistory')),U);
    if (not G.GameStarted) or (G.Turn<1) or (G.Turn>3) then
      raise Exception.Create('Saved hand has an invalid playable turn');
    for I:=1 to MAX do begin
      if V.Cards[I].Index<>I then
        raise Exception.CreateFmt('Card index mismatch at %d',[I]);
      if (V.Cards[I].Owner=7) or (V.Cards[I].Owner=8) then
        raise Exception.Create('Saved hand contains a temporary card buffer');
    end;
    // Infer the physical deck for old saves and validate new saves before applying.
    savedRules:=Form1.DefaultOptions;
    // A save predating player names belongs to the historical Player.
    savedRules.PlayerName:='Player';
    savedRules.JokerCount:=9;
    for I:=1 to MAX do
      if (V.Cards[I].PhysicalId=162) and (V.Cards[I].Owner=0) then
        savedRules.JokerCount:=6;
    savedRules.Target10000:=G.GameTarget10000;
    savedRules.WildAllowed:=G.AllowWildCanastas;
    savedRules.RefillLimit:=G.StockRefillLimit;
    savedRules:=DecodeOptions(State,savedRules);
    if (savedRules.Target10000<>G.GameTarget10000) or
       (savedRules.WildAllowed<>G.AllowWildCanastas) or
       (savedRules.RefillLimit<>G.StockRefillLimit) then
      raise Exception.Create('Saved rules conflict with gameplay state');
end;

procedure RemoveRecoveryFile(const Path:string);
begin
  if FileExists(Path) and not DeleteFile(Path) then
    raise EInOutError.Create('Cannot remove '+Path);
end;

procedure ClearRecovery;
var P:string;
begin
  P:=SambaRecoveryPath;
  RemoveRecoveryFile(P+'.new');
  RemoveRecoveryFile(P+'.prior');
  RemoveRecoveryFile(P+'.bak');
  RemoveRecoveryFile(P);
  PendingHand:='';
  RecoveryFromBackup:=False;
  TurnSavePending:=False;
end;

// Stage beside the destination so a failed replacement leaves the old file intact.
procedure PublishRecovery(Root:TJSONObject);
var P,Temp,Prior,Payload:string; F:TFileStream;
  procedure Commit(const Src,Dst:string);
  const
    MOVEFILE_WRITE_THROUGH = $00000008;
    RetryDelay:array[1..3] of DWORD = (100,250,500);
  var Attempt:Integer; Code:DWORD;
    procedure Trace(const Outcome:string);
    begin
      SambaWriteDiagnostic('Samba_Recovery.log','PublishRecovery',
        FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz',Now)+' | replace '+ExtractFileName(Dst)+
        ' | attempt='+IntToStr(Attempt)+' | '+Outcome);
    end;
  begin
    // Retry only the failed rename. Never rewrite the staged data or rotate
    // the backup again while another process might have the file open.
    Attempt:=1;
    repeat
      if Windows.MoveFileExW(PWideChar(UnicodeString(Src)),PWideChar(UnicodeString(Dst)),
        MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then begin
        if Attempt>1 then Trace('succeeded');
        Exit;
      end;
      Code:=Windows.GetLastError;
      if ((Code<>ERROR_ACCESS_DENIED) and (Code<>ERROR_SHARING_VIOLATION)) or
         (Attempt>High(RetryDelay)) then begin
        Trace('error='+IntToStr(Code)+' | failed');
        RaiseLastOSError(Code);
      end;
      Trace('error='+IntToStr(Code)+' | retry_ms='+IntToStr(RetryDelay[Attempt]));
      // Do not dispatch UI events during a partially committed checkpoint.
      Windows.Sleep(RetryDelay[Attempt]);
      Inc(Attempt);
    until False;
  end;
begin
  P:=SambaRecoveryPath;
  Temp:=P+'.new';
  Prior:=P+'.prior';
  ForceDirectories(ExtractFileDir(P));
  Payload:=Root.AsJSON;
  F:=TFileStream.Create(Temp,fmCreate);
  try
    F.WriteBuffer(Payload[1],Length(Payload));
    if not Windows.FlushFileBuffers(F.Handle) then RaiseLastOSError;
  finally
    F.Free;
  end;
  // Never rotate a rejected primary over the validated fallback.
  if FileExists(P) and not RecoveryFromBackup then begin
    if not Windows.CopyFileW(PWideChar(UnicodeString(P)),PWideChar(UnicodeString(Prior)),False)
      then RaiseLastOSError;
    Commit(Prior,P+'.bak');
  end;
  Commit(Temp,P);
  RecoveryFromBackup:=False;
  RecoveryWarningShown:=False;
end;

procedure SambaSaveRecovery;
var Root:TJSONObject; CompletedHands:integer; Issue:string;
begin
  // Closing Start before clicking Resume must not replace a playable hand with scores.
  if (PendingHand<>'') or Form1.stockEndAwaitingConfirm then Exit;
  if Form1.GameInProgress then begin
    Issue:=Form1.HandSaveIssue;
    if Issue<>'' then raise Exception.Create(Issue);
    Root:=Form1.CapturePlayableHand;
    try PublishRecovery(Root); finally Root.Free; end;
    Exit;
  end;
  // A tied final score can end play without setting either winner flag.
  if Form1.PlayerWinsGame or Form1.PCWinsGame or
     ((not Form1.btnContinue.Enabled) and (Form1.DealHandNumber>0) and
      ((Form1.PlayerGamePoints>=SambaRecoveryTargetScore) or
       (Form1.PCGamePoints>=SambaRecoveryTargetScore))) then begin
    ClearRecovery;
    Exit;
  end;
  CompletedHands:=Form1.DealHandNumber;
  if not Form1.btnContinue.Enabled or (CompletedHands<1) then Exit;
  if (Form1.PlayerGamePoints>=SambaRecoveryTargetScore) or
     (Form1.PCGamePoints>=SambaRecoveryTargetScore) then Exit;
  Root:=TJSONObject.Create;
  try

    Root.Add('format','SambaInterHandRecovery');
    Root.Add('schema',1);
    Root.Add('player',Form1.PlayerGamePoints);
    Root.Add('pc',Form1.PCGamePoints);
    Root.Add('dealHandNumber',CompletedHands);
    Root.Add('target',SambaRecoveryTargetScore);
    Root.Add('jokerCount',Form1.ActiveJokerCount);
    Root.Add('gameID',Form1.StatsGameID);
    Root.Add('options',EncodeOptions(Form1.CurrentOptions));
    Root.Add('allowWildCanastas',Form1.ActiveWildCanastasAllowed);
    PublishRecovery(Root);
  finally
    Root.Free;
  end;
end;

procedure CheckpointRecovery;
begin
  TurnSavePending:=False;
  try
    SambaSaveRecovery;
  except
    on E:Exception do begin
      SambaWriteDiagnostic('Samba_Recovery.log','CheckpointRecovery',DateTimeToStr(Now)+' '+E.Message);
      if not RecoveryWarningShown then begin
        RecoveryWarningShown:=True;
        ShowMessage('Automatic recovery could not be updated. Use Save Game to keep this hand.'+
          LineEnding+E.Message);
      end;
    end;
  end;
end;

procedure CheckpointPlayerTurn;
begin
  if TurnSavePending and Form1.GameInProgress and (Form1.HandSaveIssue='') then
    CheckpointRecovery;
end;

function RestoreCheckpoint(const Path:string): Boolean;

var Data:TJSONData; Root:TJSONObject; Stream:TFileStream;
    PlayerScore,PCScore,HandNumber,Target,Jokers:Integer;
    recovered:TSambaOptions; Hand:TJSONObject;
    G:TSambaGameplayState; V:TSambaVisualState; U:TSambaUndoHistory;
    function ReadRecoveryScore(const Key:string):Integer;
    var V:TJSONData;
    begin
      V:=Root.Find(Key);
      if V=nil then raise Exception.Create('Missing recovery score: '+Key);
      if V.JSONType<>jtNumber then raise Exception.Create('Invalid recovery score: '+Key);
      if not TryStrToInt(V.AsString,Result) then
        raise Exception.Create('Invalid recovery score: '+Key);
    end;
begin
  Result:=False;
  Stream:=TFileStream.Create(Path,fmOpenRead or fmShareDenyWrite);

  try
    Data:=GetJSON(Stream);
  finally
    Stream.Free;
  end;
  try
    if not (Data is TJSONObject) then raise Exception.Create('Invalid recovery structure');
    Root:=TJSONObject(Data);
    if Root.Get('format','')<>'SambaInterHandRecovery' then begin
      // Validate now. Create the SDL window and restore the cards only on Resume.
      Hand:=ReadPlayableGameSave(Path);
      try
        DecodePlayableHand(Hand,G,V,U,recovered);
        if G.PlayerOut or G.PCOut or G.NoCardsLeft or
           not (TJSONObject(Hand.Find('state')).Find('messageHistory') is TJSONArray) then
          raise Exception.Create('Invalid hand checkpoint');
      finally
        Hand.Free;
      end;
      PendingHand:=Path;
      Form1.CurrentOptions:=recovered;
      Form1.PlayerGamePoints:=G.PlayerTotal;
      Form1.PCGamePoints:=G.PCTotal;
      Form1.DealHandNumber:=G.DealHandNumber;
      Exit(False);
    end;
    if Root.Get('schema',0)<>1 then raise Exception.Create('Unsupported recovery format');

    // Negative cumulative scores are legal; require actual integer fields.
    PlayerScore:=ReadRecoveryScore('player');
    PCScore:=ReadRecoveryScore('pc');
    HandNumber:=Root.Get('dealHandNumber',-1);
    Target:=Root.Get('target',-1);
    Jokers:=Root.Get('jokerCount',-1);
    if (HandNumber<1) or
       (Target<=0) or (PlayerScore>=Target) or (PCScore>=Target) or
       ((Jokers<>6) and (Jokers<>9)) then
      raise Exception.Create('Invalid recovery game values');
    if (Root.Find('allowWildCanastas')<>nil) and
       (Root.Find('allowWildCanastas').JSONType<>jtBoolean) then
      raise Exception.Create('Invalid wild canasta rule');
    recovered:=Form1.DefaultOptions;
    recovered.PlayerName:='Player';
    recovered.JokerCount:=Jokers;
    recovered.Target10000:=Target=10000;
    recovered.WildAllowed:=Root.Get('allowWildCanastas',True);
    recovered:=DecodeOptions(Root,recovered);
    if recovered.Target10000<>(Target=10000) then raise Exception.Create('Conflicting recovery target');
    Form1.CurrentOptions:=recovered;
    Form1.PlayerGamePoints:=PlayerScore;
    Form1.PCGamePoints:=PCScore;
    Form1.StatsGameID:=Root.Get('gameID','');
    Form1.DealHandNumber:=HandNumber;

    Result:=True;
  finally
    Data.Free;
  end;
end;

function SambaRestoreRecovery:Boolean;
var P,Problem:string;
begin
  Result:=False;
  PendingHand:='';
  RecoveryFromBackup:=False;
  P:=SambaRecoveryPath;
  Problem:='';
  if FileExists(P) then
    try
      Result:=RestoreCheckpoint(P);
      Exit;
    except
      on E:Exception do begin
        Problem:=E.Message;
        RecoveryFromBackup:=True;
      end;
    end;
  if FileExists(P+'.bak') then begin
    RecoveryFromBackup:=True;
    Result:=RestoreCheckpoint(P+'.bak');
    SambaWriteDiagnostic('Samba_Recovery.log','Restore',DateTimeToStr(Now)+' Previous checkpoint used. '+Problem);
    ShowMessage('The latest recovery was unavailable. Samba recovered the previous checkpoint.');
  end else if Problem<>'' then raise Exception.Create(Problem);
end;

procedure SambaCreateScoreLabels;
var StatsButton:TButton;
begin
  if SambaScoreHeading<>nil then Exit;
  StatsButton:=TButton.Create(Form1);
  StatsButton.Parent:=Form1;
  StatsButton.SetBounds(Form1.btnHelp.Left,Form1.btnSaveGame.Top,Form1.btnHelp.Width,Form1.btnSaveGame.Height);
  StatsButton.Caption:='Statistics';
  StatsButton.Font.Assign(Form1.btnHelp.Font);
  StatsButton.OnClick:=@Form1.ShowStatistics;
  SambaScoreHeading:=TLabel.Create(Form1);
  SambaScoreHeading.Parent:=Form1;
  SambaScoreHeading.SetBounds(Form1.btnOptions.Left,Form1.btnResume.Top+Form1.btnResume.Height+3,190,20);
  SambaScoreHeading.Caption:='Scores';
  SambaScoreHeading.Font.Height:=-Form1.btnOptions.Height div 2;
  SambaScoreHeading.Font.Style:=[fsUnderline,fsBold];
  SambaScoreHeading.AutoSize:=True;
  SambaScoreHandCount:=TLabel.Create(Form1);
  SambaScoreHandCount.Parent:=Form1;
  SambaScoreHandCount.Font.Assign(SambaScoreHeading.Font);
  SambaScoreHandCount.Font.Style:=[];
  SambaScoreHandCount.Top:=SambaScoreHeading.Top;
  SambaScoreHandCount.AutoSize:=True;
  // Center the version immediately below the logo, above the score heading.
  SambaStartVersion:=TLabel.Create(Form1);
  SambaStartVersion.Parent:=Form1;
  SambaStartVersion.Font.Assign(Form1.btnResume.Font);
  SambaStartVersion.Font.Color:=Form1.Font.Color;
  SambaStartVersion.Caption:=SambaVersionText;
  SambaStartVersion.AutoSize:=False;
  SambaStartVersion.Alignment:=taCenter;
  SambaStartVersion.Layout:=tlCenter;
  SambaStartVersion.SetBounds(Form1.btnHelp.Left,
    Form1.Image1.Top+Form1.Image1.Height+2,Form1.btnHelp.Width,
    Form1.btnResume.Height div 2);
  SambaStartVersion.BringToFront;
  SambaPlayerScore:=TLabel.Create(Form1);
  // Disable automatic sizing before a visible parent can shrink the empty label.
  SambaPlayerScore.AutoSize:=False;
  SambaPlayerScore.Parent:=Form1;
  SambaPlayerScore.SetBounds(Form1.btnOptions.Left,Form1.btnOptions.Top-Form1.btnOptions.Height*2 div 3,
    Form1.btnOptions.Width,Form1.btnOptions.Height*2 div 3);
  SambaPlayerScore.Layout:=tlCenter;
  SambaPlayerScore.Font.Height:=SambaScoreHeading.Font.Height;
  SambaPCScore:=TLabel.Create(Form1);
  SambaPCScore.Parent:=Form1;
  SambaPCScore.SetBounds(Form1.btnHelp.Left,SambaPlayerScore.Top,Form1.btnHelp.Width,SambaPlayerScore.Height);
  SambaPCScore.Font.Height:=SambaScoreHeading.Font.Height;
end;

// SDL returns to the existing Start window without firing FormShow again.
// Re-enable New Game and refresh the inter-hand score display for every entry path.
procedure SambaAfterPlayReturns;
begin
  Form1.bonusDiagCaptured:=False;
  if (Form1.PlayerWinsGame or Form1.PCWinsGame) and not Form1.GameInProgress and
     not Form1.btnContinue.Enabled then begin
    Form1.CurrentOptions:=Form1.DefaultOptions;
    Form1.CurrentOptions.PlayerName:=Form1.PreferredPlayerName;
  end;
  Form1.RefreshOptionButtons;
  Form1.btnNewGame.Enabled:=True;
  SambaRefreshScoreLabels;
  // Full-screen SDL may temporarily change the desktop resolution.
  // A completed game can also return with shifted setup coordinates.
  // Restore the pre-play position now, then once more after LCL messages.
  // Ordinary windowed Exit Hand preserves any intentional window moves.
  if Form1.SetupPositionCaptured then
  begin
    Form1.SetupPositionCaptured:=False;
    if Form1.SetupEntryFullScreen or Form1.PlayerWinsGame or Form1.PCWinsGame then
    begin
      SambaSetupTrace('PLAY_RETURN_BEFORE_RESTORE',Form1);
      Form1.RestoreSetupWindowPosition(Form1.SetupRestoreToken);
      Application.QueueAsyncCall(@Form1.RestoreSetupWindowPosition,Form1.SetupRestoreToken);
      // A queued call can still precede the final desktop mode change.
      if Form1.SetupEntryFullScreen then
      begin
        if not Assigned(Form1.SetupReturnTimer) then
        begin
          Form1.SetupReturnTimer:=TTimer.Create(Form1);
          Form1.SetupReturnTimer.Enabled:=False;
          Form1.SetupReturnTimer.Interval:=750;
          Form1.SetupReturnTimer.OnTimer:=@Form1.FinishFullScreenReturn;
        end;
        Form1.SetupReturnTimer.Enabled:=True;
      end;
    end;
  end;
end;

procedure TForm1.RestoreStartState;
begin
    // Validate the checkpoint before enabling Resume or Continue.
    unitSaveLoad.load('');
    SambaRecoveryReady:=False;
    try
      SambaRecoveryReady:=SambaRestoreRecovery;
    except
      on E:Exception do ShowMessage('Game recovery unavailable: '+E.Message+
        LineEnding+'The recovery file has been preserved for inspection.');
    end;
    SambaCreateScoreLabels;
    btnResume.Enabled:=PendingHand<>'';
    if SambaRecoveryReady then
    begin
      if (UseGerman) then btnContinue.Hint:='Spieler: '+inttostr(PlayerGamePoints)+' PC: '+inttostr(PCGamePoints)
                    else btnContinue.Hint:=CurrentOptions.PlayerName+': '+inttostr(PlayerGamePoints)+' PC: '+inttostr(PCGamePoints);
      btnContinue.Enabled:=true;
    end
    else
    begin
      Form1.Caption:='Samba';
      btnContinue.Enabled:=false;
    end;
    SambaRefreshScoreLabels;
    RefreshOptionButtons;
end;

procedure TForm1.LoadStartupPreferences(const DocumentsRoot:string);
var legacyPath:string;
begin
  // Older installations may supply missing settings. Never create their directories.
  legacyPath:='';
  if DocumentsRoot<>'' then begin
    if Linux then legacyPath:=DocumentsRoot+'/.sambacanasta/save/pre.sav'
    else legacyPath:=DocumentsRoot+'\sambacanasta\save\pre.sav';
  end;
  unitSaveLoad.loadpre(legacyPath);
  DefaultOptions:=ReadDefaults(SambaOptionsIniPath,b10000);
  PreferredPlayerName:=ReadPreferredName(SambaOptionsIniPath);
  CurrentOptions:=DefaultOptions;
  CurrentOptions.PlayerName:=PreferredPlayerName;
  if UseGerman then SetGermanLanguage else English;
end;

procedure TForm1.FormShow(Sender: TObject);
var logoPath:string;
    logoSize,logoTop:integer;
begin
    // Load the custom artwork at runtime, keeping the known-good form
    // resource unchanged for Lazarus design-time loading and DPI handling.
    Image1.Stretch:=True;
    Image1.Proportional:=True;
    Image1.Center:=True;
    // Align the square artwork with the right-hand button column.
    // Leave a separate version line above the inter-hand scores.
    logoTop:=btnNewGame.Top div 2;
    logoSize:=btnResume.Top+btnResume.Height-logoTop-(btnResume.Height div 2)+3;
    Image1.SetBounds(btnHelp.Left+(btnHelp.Width-logoSize) div 2,
      logoTop,logoSize,logoSize);
    logoPath:=IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName))+'Samba.png';
    if not FileExists(logoPath) then
      logoPath:=IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName))+'sambacanasta.png';
    if not FileExists(logoPath) then
      logoPath:=IncludeTrailingPathDelimiter(GetCurrentDir)+'Samba.png';
    {$IFDEF UNIX}
    if not FileExists(logoPath) then
      logoPath:='/usr/share/sambacanasta/sambacanasta.png';
    {$ENDIF}
    try
      if FileExists(logoPath) then Image1.Picture.LoadFromFile(logoPath)
      else SambaWriteDiagnostic('Samba_Window_Geometry.log','Start logo','Custom logo file not found; using embedded fallback.');
    except
      on E:Exception do
        SambaWriteDiagnostic('Samba_Window_Geometry.log','Start logo',E.Message);
    end;
    if Assigned(Application.Icon) and not Application.Icon.Empty then
      Icon.Assign(Application.Icon);
    form1isready:=FALSE;
    Position:=poDesigned;
    // Changed 11/02/2026 - Queue after FormShow, not during initial show.
    Application.QueueAsyncCall(@RestoreSetupWindowPosition,0);

    {$I  text.pas }

    SoundEnabled:=TRUE;

    if fileexists('/etc/fstab') then linux:=TRUE;

    // On Windows, assets travel with samba.exe, independent of the IDE or shortcut working directory.
    if Linux then carddir:=GetCurrentDir
    else carddir:=ExtractFileDir(Application.ExeName);

    if (Linux) and (DirectoryExists('/usr/share/sambacanasta')) then carddir:='/usr/share/sambacanasta';

    if not DirectoryExists(IncludeTrailingPathDelimiter(carddir)+'pics') then
      ShowMessage('No card graphics folder found: '+IncludeTrailingPathDelimiter(carddir)+'pics');

    if (Linux) then dir:=expandfilename('~') else dir:=GetMyDocuments;

    LoadStartupPreferences(dir);
    btnSaveGame.Enabled:=GameInProgress;
    btnLoadGame.Enabled:=True; // The Open dialog also allows browsing for another saved game.
    if (UseGerman) then btnPoints.Hint:='spielen bis Punktzahl'
                      else btnPoints.hint:='play until x points';

    if (UseGerman) then ComboBox1.Hint:='Fenster-Auflösung ändern'
                      else ComboBox1.hint:='change screen resolution';

    RestoreStartState;
end;

// Start another hand with the current game scores.
procedure TForm1.btnContinueClick(Sender: TObject);
begin
  if PlaySessionActive or ResumeStarting then Exit;
  ContinueGame;
end;

procedure TForm1.ContinueGame;
var n:integer;
begin
  // Do not enter the shuffle/deal path without a legitimate Continue state.
  if not btnContinue.Enabled then Exit;
  if GameInProgress=FALSE then
  begin
    for n := 1 to  max  do
    begin
      Cards[n].owner:=1;// Stock
      Cards[n].Joker:=0;
      Cards[n].SequenceFlag:=0;
      Cards[n].IsRotated:=false;
    end;
    ShowRedThree:=false;
    ShowStockPile:=FALSE;
    ShowDiscardPile:=FALSE;
    setcards;
    loadcards;

    btnNewGame.Enabled:=FALSE;
    btnSaveGame.Enabled:=TRUE;
    // New Hand within the play window reuses its existing event loop and
    // video surface. A nested loop would close video while its caller
    // still owns pending events and would run exit cleanup twice.
    if PlaySessionActive then begin
      DraggedCardIndex:=0;
      pcHandInspectActive:=False;
      pcHandInspectOffset:=0;
      hoverPlayerMeldCard:=0;
      hoverPCMeldCard:=0;
      SDL_WM_SetCaption('Samba', nil);
      ShuffleDeck;
      Exit;
    end;
    initSDL;
    ShuffleDeck;
    try
      sdlevents;
    finally
      SambaAfterPlayReturns;
    end;
  end;
end;

// Start a new game and clear previous scores.
procedure TForm1.btnNewGameClick(Sender: TObject);
var n:integer;
    sfile:string; hadPendingHand:Boolean;

begin
  // Prevent a second New Game from entering a nested SDL gameplay loop.
  if PlaySessionActive or ResumeStarting or (not btnNewGame.Enabled) then Exit;
  btnNewGame.Enabled:=False;
  try
  hadPendingHand:=PendingHand<>'';
  try
    ClearRecovery;
  except
    on E:Exception do begin ShowMessage(E.Message); Exit; end;
  end;

  // A replay must not silently supply the rules for an unrelated game.
  if GameInProgress or btnContinue.Enabled or stockEndAwaitingConfirm or hadPendingHand then
    CurrentOptions:=DefaultOptions;
  CurrentOptions.PlayerName:=PreferredPlayerName;
  SambaRecoveryReady:=False;
  btnContinue.Enabled:=False;
  StatsGameID:=NewGameID;
  DealHandNumber:=0; // A new game always begins with the PC dealing.
  SambaRefreshScoreLabels;
  RefreshOptionButtons;
  SDL_WM_SetCaption('Samba', nil); // A new game is not associated with a loaded file.
  ClearMessageHistory;
  GameInProgress:=FALSE;
    for n := 1 to  max  do
    begin
        Cards[n].owner:=1;// Stock
        Cards[n].Joker:=0;
        Cards[n].SequenceFlag:=0;
        Cards[n].IsRotated:=false;
     end;
  PlayerGamePoints:=0;
  playerEarlyMeldPenalties:=0;
  PCGamePoints:=0;
  unitSaveLoad.clearScores; // A new game starts with no persisted scores.

  ShowRedThree:=false;
  ShowStockPile:=FALSE;
  ShowDiscardPile:=FALSE;
  setcards;
  loadcards;
  btnSaveGame.Enabled:=TRUE;
  initSDL;
  ShuffleDeck;
  sdlevents;
  finally
    // Only after Exit Hand returns may the Start window launch a new game.
    SambaAfterPlayReturns;
  end;
end;

procedure TForm1.btnSaveGameClick(Sender: TObject);
var Root:TJSONObject;

  Reason,ChosenFile,LastFile,BaseName,CandidateName,SaveDir:string;
  Suffix:Integer;
  SaveDialog:TSaveDialog;
begin
  if PlaySessionActive or ResumeStarting then Exit;
  Reason:=HandSaveIssue;

  if Reason<>'' then begin ShowMessage('Cannot save this hand: '+Reason); Exit; end;
  LastFile:=SambaLastGamePath;
  SaveDialog:=TSaveDialog.Create(Self);
  try
    SaveDialog.Title:='Save Samba Game';
    SaveDialog.Filter:='Samba saved games (*.json)|*.json|All files (*.*)|*.*';
    SaveDialog.DefaultExt:='json';
    SaveDialog.Options:=SaveDialog.Options+[ofOverwritePrompt,ofPathMustExist,ofEnableSizing];
    SaveDialog.InitialDir:=ExtractFileDir(LastFile);
    if not DirectoryExists(SaveDialog.InitialDir) then
    begin
      ForceDirectories(DefaultSavedGamesDirectory);
      SaveDialog.InitialDir:=DefaultSavedGamesDirectory;
    end;
    // Each Save Game starts with a timestamped, mouse-ready filename.
    // If a save already exists in this minute, use a numeric suffix.
    SaveDir:=SaveDialog.InitialDir;
    BaseName:=SambaFileStem('game',Now,getcount(OWNER_STOCK));
    CandidateName:=BaseName+'.json';
    Suffix:=2;
    while FileExists(IncludeTrailingPathDelimiter(SaveDir)+CandidateName) do
    begin
      CandidateName:=BaseName+'_'+IntToStr(Suffix)+'.json';
      Inc(Suffix);
    end;
    SaveDialog.FileName:=CandidateName;
    if not SaveDialog.Execute then Exit;
    ChosenFile:=SaveDialog.FileName;
  finally
    SaveDialog.Free;
  end;
  Root:=nil;
  try
    if Pos(UpperCase(ExpandFileName(SambaRecoveryPath)),UpperCase(ExpandFileName(ChosenFile)))=1 then
      raise Exception.Create('Choose a different name. This file is reserved for recovery.');
    Root:=CapturePlayableHand;

    ReplaceFixedGameSave(ChosenFile,Root);
    SambaRememberGamePath(ChosenFile);
    btnLoadGame.Enabled:=True;
    ShowMessage('Game saved to:'+LineEnding+ChosenFile);
  except
    on E:Exception do ShowMessage('Save Game failed: '+E.Message);
  end;
  Root.Free;
end;

// Reuse the load checks without creating SDL resources or applying any state.
procedure ReadSavePreview(const Path:string; var Preview:TSavePreview);
var Root,State:TJSONObject; G:TSambaGameplayState; V:TSambaVisualState;
    U:TSambaUndoHistory; Rules:TSambaOptions; A:TJSONArray; I:Integer;
    Action,Legacy:string;
begin
  Root:=ReadPlayableGameSave(Path);
  try
    DecodePlayableHand(Root,G,V,U,Rules);
    State:=TJSONObject(Root.Find('state'));
    SetSaveVersion(Preview,Root.Get('programVersion',''));
    Preview.Stamp:=Root.Get('createdLocal','');
    if TJSONObject(State.Find('gameplay')).Find('DealHandNumber')<>nil then
      Preview.Hand:=G.DealHandNumber;
    Preview.Stock:=G.StockCount;
    Preview.Player:=G.PlayerTotal;
    Preview.PC:=G.PCTotal;
    case G.Turn of
      1: Action:='Draw 2 cards';
      2: Action:='Draw 1 card';
      3: Action:='Discard a card';
    end;
    Legacy:='';
    if State.Find('options')=nil then
      Legacy:='   |   Legacy save - missing rules use defaults';
    Preview.Details:='Player: '+Rules.PlayerName+'   |   '+Action+'   |   Discard pile: '+IntToStr(G.PacketCount)+Legacy+LineEnding+
      HandOptionsText(Rules.JokerCount,Rules.WildMixLimit,Rules.RefillLimit,
        Rules.WildAllowed,Rules.SambaRequired,Rules.Target10000)+LineEnding+
      LineEnding+'Recent messages';
    if State.Find('messageHistory') is TJSONArray then begin
      A:=TJSONArray(State.Find('messageHistory'));
      for I:=0 to A.Count-1 do
        if (I>=A.Count-5) and (A.Items[I].JSONType=jtString) then
          Preview.Details:=Preview.Details+LineEnding+A.Strings[I];
    end;
  finally Root.Free; end;
end;

procedure TForm1.btnLoadGameClick(Sender:TObject);
var Browser:TSavedGamesWindow; ChosenFile:string;
begin
  if PlaySessionActive or ResumeStarting then Exit;
  Browser:=TSavedGamesWindow.CreateBrowser(Self,DefaultSavedGamesDirectory,
    SambaLastGamePath,SambaOptionsIniPath,@ReadSavePreview);
  try
    if Browser.ShowModal<>mrOK then Exit;
    ChosenFile:=Browser.Chosen;
  finally Browser.Free; end;
  if ChosenFile<>'' then OpenSavedHand(ChosenFile,False);
end;

procedure TForm1.OpenSavedHand(const ChosenFile:string; Automatic:Boolean);
var
  Root,State,Pickup:TJSONObject;
  History,PickupOrder:TJSONArray;
  G,OldG:TSambaGameplayState;
  V:TSambaVisualState;
  U:TSambaUndoHistory;
  I,OrderValue:Integer;
  LoadSucceeded,NeedsArrange:Boolean;
  savedRules:TSambaOptions;
  Requested:TSambaOptions;
begin
  Requested:=CurrentOptions;
  ResumeStarting:=True;
  Root:=nil;
  LoadSucceeded:=False;
  try
    try
      Root:=ReadPlayableGameSave(ChosenFile);
      DecodePlayableHand(Root,G,V,U,savedRules);

      State:=TJSONObject(Root.Find('state'));

      // SDL resources are process-local. Restore saved physical card identities
      // before loading card-face images, so images match the saved deck rather
      // than the initial unshuffled setcards order.
      setcards;
      initSDL;
      CaptureMappedGameplaySnapshot(OldG);
      ApplyMappedStateWithRollback(G,V,U,OldG,False);
      // Normalize legacy rotation before selecting the face for load or recovery.
      for I:=1 to MAX do
        if (Cards[I].owner=OWNER_DISCARD) and Cards[I].IsRotated then PositionDiscard(I);
      loadcards(True);
      CurrentOptions:=savedRules;
      // Older files stored moving array positions. They cannot identify faces.
      if State.Get('discardHistoryFormat','')<>'cardCodes' then
        FillChar(PlayerDiscardedCards,SizeOf(PlayerDiscardedCards),0);
      PCCompletionWaitUsed:=State.Get('pcCompletionWaitUsed',False);
      PCCompletionHolding:=False;
      RefreshOptionButtons;
      // Rebuild derived pile counters and display controls after a cold load.
      // These are calculated during ordinary play but are not snapshot fields.
      UpdatePileCounts;
      // Restore logical meld geometry rather than trusting coordinates saved
      // by older versions. The normal arranger also synchronizes SDL Rects.
      // Only player melds are rebuilt; hand and PC layout remain untouched.
      for I:=501 to next5slot-1 do NormalizeRankWilds(I);
      ArrangeAndScorePlayerMelds;
      ShowStockPile:=StockPileCount>0;
      ShowDiscardPile:=DiscardPileCount>0;
      ShowPCMelds:=False;
      if (next6slot>601) or PCGoingOut or PlayerGoingOut then
      begin
        PCMeldRect.x:=display^.w-528;
        PCMeldRect.y:=display^.h-55;
        PCMeldRect.w:=193;
        PCMeldRect.h:=36;
      end
      else
        PCMeldRect.y:=0;
      // Rebuild the turn instruction from the loaded hand, never the prior game.
      OpeningInstruction:='';
      stockReplenishedNotice:=False;
      // Pending PASS is an unsaved UI action and must not survive a load.
      PendingPassCard:=0;
      GoOutMenuVisible:=False;
      if TurnDrawCounter<3 then
      begin
        if UseGerman then sInfo:=IntToStr(3-TurnDrawCounter)+' Karten ziehen'
        else sInfo:='draw '+IntToStr(3-TurnDrawCounter)+' cards';
      end
      else if TurnDrawCounter=3 then
      begin
        if UseGerman then sInfo:='Karte abwerfen'
        else sInfo:='discard a card';
      end
      else
        sInfo:='';
      // Clear input transients; they are not part of a stable saved hand.
      DraggedCardIndex:=0;
      lastHandCardInFront:=0; handPaintSerial:=0;
      FillChar(handPaintOrder,SizeOf(handPaintOrder),0);
      hoverPlayerMeldCard:=0; hoverPCMeldCard:=0;
      // Older saves omit pickup presentation; new saves preserve all pages.
      PickupArrowX:=-1;
      FillChar(PickupCardIDs,SizeOf(PickupCardIDs),0);
      FillChar(PickupCardOrder,SizeOf(PickupCardOrder),0);
      lockClickConsumed:=False;
      pendingMeldCount:=0;
      lockGroupMode:=False;
      // A valid saved hand is live, even if the previous game ended in a win.
      // Clear unsaved game-over controls and animations independently of scores.
      ResetGameWinner;
      btnContinue.Enabled:=False;
      bDisplayPoints:=False;
      stockEndAwaitingConfirm:=False;
      endHandViewActive:=False;
      endHandReviewActive:=False;
      stockViewActive:=False;
      stockViewPage:=0;
      endHandReviewOwner:=0;
      endHandReviewPoints:=0;
      HandArrangementOverlay:=State.Get('compactHandOverlay',False);
      PickupPageStart:=1; PickupPageSize:=0; PickupCount:=0;
      PickupPoints:=0; PickupOverlay:=False;
      if State.Find('pickup') is TJSONObject then begin
        Pickup:=TJSONObject(State.Find('pickup'));
        if Pickup.Find('order') is TJSONArray then begin
          PickupOrder:=TJSONArray(Pickup.Find('order'));
          if PickupOrder.Count=MAX then begin
            for I:=1 to MAX do begin
              OrderValue:=0;
              if PickupOrder.Items[I-1].JSONType=jtNumber then
                OrderValue:=PickupOrder.Items[I-1].AsInteger;
              if (OrderValue>=1) and (OrderValue<=MAX) then begin
                PickupCardIDs[I]:=True; PickupCardOrder[I]:=OrderValue;
              end;
            end;
            PickupCount:=Pickup.Get('count',0);
            PickupPoints:=Pickup.Get('points',0);
            PickupPageStart:=Pickup.Get('pageStart',1);
            LayoutPickupCards;
          end;
        end;
      end;
      // A legacy crowded save may contain misplaced cards. Make any hidden
      // orphan accessible even when no pickup metadata was available.
      NeedsArrange:=False;
      for I:=1 to MAX do
        if (Cards[I].owner=OWNER_PLAYER) and
           ((Cards[I].x>=Display^.w) or (Cards[I].y<0)) and
           (not IsPickupFanCard(I)) then NeedsArrange:=True;
      if NeedsArrange then ArrangePlayerHand;
      ShowDiscardPile:=False;
      btnNewGame.Enabled:=False;
      // A loaded hand is also a live game and may be saved again after Exit Hand.
      btnSaveGame.Enabled:=True;
      ClearMessageHistory;
      if State.Find('messageHistory') is TJSONArray then
      begin
        History:=TJSONArray(State.Find('messageHistory'));
        for I:=0 to History.Count-1 do
          if History.Items[I].JSONType=jtString then
            MessageHistoryLines.Add(History.Strings[I]);
      end;
      if State.Find('options')=nil then
        RecordMessageHistory('Legacy save loaded. '+HandOptionsText(ActiveJokerCount,
          CurrentOptions.WildMixLimit,StockRefillLimit,ActiveWildCanastasAllowed,
          CurrentOptions.SambaRequired,b10000),False);
      if MessageHistoryMemo<>nil then MessageHistoryMemo.Lines.Assign(MessageHistoryLines);
      if Automatic then begin
        ApplyOptions(Requested,False);
        SDL_WM_SetCaption('Samba - recovered hand',nil);
      end else begin
        SambaRememberGamePath(ChosenFile);
        SDL_WM_SetCaption(PChar('Samba - '+ExpandFileName(ChosenFile)),nil);
      end;
      PendingHand:='';

      SambaRefreshScoreLabels;
      StatsGameID:=State.Get('gameID','');
      LoadSucceeded:=True;
    except
      on E:Exception do ShowMessage('Load Game failed: '+E.Message);
    end;
  finally
    Root.Free;
    ResumeStarting:=False;
    if not LoadSucceeded and Automatic then btnResume.Enabled:=True;
  end;
  if LoadSucceeded then
  begin
    // Returning from a loaded hand must allow starting a different game.
    // Keep Resume and the saved game available until the user chooses otherwise.
    try
      sdlevents;
    finally
      SambaAfterPlayReturns;
    end;
  end;
end;

procedure TForm1.btnResumeClick(Sender: TObject);
var
  CandidatePath, LogPath, BasePath: string;
  Snapshot, State: TJSONObject;
  CandidateGame: TSambaGameplayState;
  CandidateVisual: TSambaVisualState;
  CandidateUndo: TSambaUndoHistory;
  BaselineGame: TSambaGameplayState;
  BaselineVisual: TSambaVisualState;
  BaselineUndo: TSambaUndoHistory;
  DiskExerciseResult: string;
  SDLBoundaryResult: string;
  BeforeSDLGame, AfterSDLGame: TSambaGameplayState;
  BeforeSDLVisual, AfterSDLVisual: TSambaVisualState;
  BeforeSDLUndo, AfterSDLUndo: TSambaUndoHistory;
  BeforeSDLJson, AfterSDLJson: TJSONObject;
  LogFile: TextFile;
  I, LockedCount, GroupCount, StockCount, PlayerCount, PCCount, MeldCount: Integer;
  Seen: array[1..SAMBA_CARD_COUNT] of Boolean;
  PreflightResult: string;
  DiffFile: TextFile;
  DiffCount: Integer;
  DiffOpen: Boolean;
  PreviousLockClickConsumed: Boolean;
  PreviousDraggedCard: Integer;
  BoundaryIssues: string;
  BoundarySafe: Boolean;
  CandidateValidated: Boolean;
  PostSDLResult: string;
  PostGame: TSambaGameplayState;
  PostVisual: TSambaVisualState;
  PostUndo: TSambaUndoHistory;
  VerifyGame: TSambaGameplayState;
  VerifyVisual: TSambaVisualState;
  VerifyUndo: TSambaUndoHistory;
  PostBefore, PostAfter: TJSONObject;
  AppliedJSON, DiskJSON: TJSONObject;
  AppliedMatchResult: string;

  // Compare encoded snapshot trees and record exact paths and before/after values.
  procedure DiffJSON(const Path: string; const A,B: TJSONData);
  var
    J: Integer;
    ChildPath, FieldName: string;
    LeftNode, RightNode: TJSONData;
  begin
    if DiffCount>=100 then Exit;
    if (A=nil) or (B=nil) then
    begin
      if A<>B then
      begin
        Inc(DiffCount);
        WriteLn(DiffFile,Path,': missing on one side');
      end;
      Exit;
    end;
    if A.JSONType<>B.JSONType then
    begin
      Inc(DiffCount);
      WriteLn(DiffFile,Path,': TYPE ',Ord(A.JSONType),' -> ',Ord(B.JSONType));
      Exit;
    end;
    if A is TJSONObject then
    begin
      for J:=0 to TJSONObject(A).Count-1 do
      begin
        FieldName:=TJSONObject(A).Names[J];
        LeftNode:=TJSONObject(A).Find(FieldName);
        RightNode:=TJSONObject(B).Find(FieldName);
        DiffJSON(Path+'.'+FieldName,LeftNode,RightNode);
      end;
      for J:=0 to TJSONObject(B).Count-1 do
      begin
        FieldName:=TJSONObject(B).Names[J];
        if TJSONObject(A).Find(FieldName)=nil then
          DiffJSON(Path+'.'+FieldName,nil,TJSONObject(B).Find(FieldName));
      end;
    end
    else if A is TJSONArray then
    begin
      if TJSONArray(A).Count<>TJSONArray(B).Count then
      begin
        Inc(DiffCount);
        WriteLn(DiffFile,Path,'.count: ',TJSONArray(A).Count,' -> ',TJSONArray(B).Count);
      end;
      for J:=0 to TJSONArray(A).Count-1 do
      begin
        if J>=TJSONArray(B).Count then Break;
        Str(J,ChildPath);
        DiffJSON(Path+'['+ChildPath+']',TJSONArray(A).Items[J],TJSONArray(B).Items[J]);
      end;
    end
    else if A.AsJSON<>B.AsJSON then
    begin
      Inc(DiffCount);
      WriteLn(DiffFile,Path,': ',A.AsJSON,' -> ',B.AsJSON);
    end;
  end;
begin
  // SDL window creation can dispatch another Start click before sdlevents
  // owns the session. Claim startup before any work that might dispatch it.
  if PlaySessionActive or ResumeStarting or not btnResume.Enabled then Exit;
  if PendingHand<>'' then begin
    OpenSavedHand(PendingHand,True);
    Exit;
  end;
  ResumeStarting:=True;
  try
    btnResume.Enabled:=False;
  // Stage 86: test whether SDL initialization changes the mapped gameplay snapshot.
  // The existing Resume action still continues only the in-memory game.
  BasePath:=GetEnvironmentVariable('LOCALAPPDATA');
  if BasePath='' then BasePath:=GetAppConfigDir(False);
  BasePath:=IncludeTrailingPathDelimiter(BasePath)+'Samba'+PathDelim+'Diagnostics';
  CandidatePath:=IncludeTrailingPathDelimiter(BasePath)+'snapshot_stage77_resume_candidate.json';
  LogPath:=IncludeTrailingPathDelimiter(BasePath)+'snapshot_stage92_resume_click.txt';
  CandidateValidated:=False;
  PostSDLResult:='SKIP (no validated disk candidate)';
  AppliedMatchResult:='SKIP (no validated disk candidate)';
  PreflightResult:='SKIP (no disk candidate)';
  DiskExerciseResult:='SKIP (no validated candidate)';
  SDLBoundaryResult:='NOT TESTED';
  DiffCount:=0;
  DiffOpen:=False;
  if FileExists(CandidatePath) then
  begin
    Snapshot:=nil;
    try
      Snapshot:=ReadValidatedEnvelope(CandidatePath);
      State:=TJSONObject(Snapshot.Find('state'));
      if not (State.Find('gameplay') is TJSONObject) or
         not (State.Find('visual') is TJSONObject) or
         not (State.Find('undoHistory') is TJSONObject) then
        raise Exception.Create('Missing gameplay, visual, or Undo section');
      DecodeGameplayState(TJSONObject(State.Find('gameplay')),CandidateGame);
      DecodeVisualState(TJSONObject(State.Find('visual')),CandidateVisual);
      DecodeUndoHistory(TJSONObject(State.Find('undoHistory')),CandidateUndo);
      LockedCount:=0;
      GroupCount:=0;
      StockCount:=0;
      PlayerCount:=0;
      PCCount:=0;
      MeldCount:=0;
      FillChar(Seen,SizeOf(Seen),0);
      for I:=1 to SAMBA_CARD_COUNT do
      begin
        if CandidateVisual.Cards[I].Index<>I then
          raise Exception.CreateFmt('Invalid card index at %d',[I]);
        if Seen[CandidateVisual.Cards[I].Index] then
          raise Exception.CreateFmt('Duplicate card index %d',[I]);
        Seen[CandidateVisual.Cards[I].Index]:=True;
        if CandidateVisual.Cards[I].Locked then
        begin
          Inc(LockedCount);
          if CandidateVisual.Cards[I].LockedGroupId<=0 then
            raise Exception.CreateFmt('Locked card %d lacks group ID',[I]);
        end
        else if CandidateVisual.Cards[I].LockedGroupId<>0 then
          raise Exception.CreateFmt('Unlocked card %d has group ID',[I]);
        if CandidateVisual.Cards[I].LockedGroupId>GroupCount then
          GroupCount:=CandidateVisual.Cards[I].LockedGroupId;
        case CandidateVisual.Cards[I].Owner of
          1: Inc(StockCount);
          3: Inc(PlayerCount);
          4: Inc(PCCount);
          500..699: Inc(MeldCount);
        end;
      end;
      if (CandidateGame.Turn<1) or (CandidateGame.Turn>4) then
        raise Exception.CreateFmt('Invalid saved turn %d',[CandidateGame.Turn]);
      PreflightResult:=Format(
        'PASS (disk validated; %d cards; %d locked; %d lock group IDs; %d Undo entries; turn %d)',
        [SAMBA_CARD_COUNT,LockedCount,GroupCount,CandidateUndo.Count,CandidateGame.Turn]);
      CandidateValidated:=True;
      // Stage 85: exercise the decoded DISK image through the reusable
      // mapped-state transaction, then restore the in-memory baseline.
      // This is intentionally not a disk Resume: SDL and unmapped state
      // cannot yet be committed safely after an application restart.
      try
        CaptureMappedGameplaySnapshot(BaselineGame);
        CaptureVisualSnapshot(BaselineVisual);
        CaptureUndoSnapshot(BaselineUndo);
        ApplyMappedStateWithRollback(CandidateGame,CandidateVisual,CandidateUndo,
          BaselineGame,False);
        try
          ApplyMappedStateWithRollback(BaselineGame,BaselineVisual,BaselineUndo,
            CandidateGame,False);
          DiskExerciseResult:='PASS (disk DTO mapped apply and baseline restore; not committed)';
        except
          on E:Exception do
          begin
            DiskExerciseResult:='FAIL restoring baseline: '+E.Message;
            raise;
          end;
        end;
      except
        on E:Exception do
        begin
          if Pos('FAIL',DiskExerciseResult)<>1 then
            DiskExerciseResult:='FAIL disk mapped transaction: '+E.Message;
          // The mapped transaction rolls back its own failed assignments.
          // Never let an experimental restore prevent normal Resume.
        end;
      end;
    except
      on E:Exception do PreflightResult:='FAIL ('+E.Message+'; disk NOT APPLIED)';
    end;
    Snapshot.Free;
  end;
  try
    ForceDirectories(BasePath);
    AssignFile(LogFile,LogPath);
    Rewrite(LogFile);
    try
      WriteLn(LogFile,'Samba Stage 92 Resume-button live disk-image verification');
      WriteLn(LogFile,'Candidate: ',CandidatePath);
      WriteLn(LogFile,'Result: ',PreflightResult);
      WriteLn(LogFile,'Validated owner counts (stock/player/PC/meld): ',
        StockCount,'/',PlayerCount,'/',PCCount,'/',MeldCount);
      WriteLn(LogFile,'Disk transaction exercise: ',DiskExerciseResult);
      WriteLn(LogFile,'Disk restoration: NOT IMPLEMENTED; mapped state returned to baseline');
      WriteLn(LogFile,'Existing Resume action: in-memory continuation only');
    finally CloseFile(LogFile); end;
  except
    // A diagnostic logging failure must not disrupt in-memory Resume.
  end;
  // Stage 87: identify individual mapped fields changed across
  // SDL initialization. This does not apply the saved disk state.
  CaptureMappedGameplaySnapshot(BeforeSDLGame);
  CaptureVisualSnapshot(BeforeSDLVisual);
  CaptureUndoSnapshot(BeforeSDLUndo);
  initSDL;
  try
    CaptureMappedGameplaySnapshot(AfterSDLGame);
    CaptureVisualSnapshot(AfterSDLVisual);
    CaptureUndoSnapshot(AfterSDLUndo);
    BeforeSDLJson:=TJSONObject.Create;
    try
      BeforeSDLJson.Add('gameplay',EncodeGameplayState(BeforeSDLGame));
      BeforeSDLJson.Add('visual',EncodeVisualState(BeforeSDLVisual));
      BeforeSDLJson.Add('undoHistory',EncodeUndoHistory(BeforeSDLUndo));
      AfterSDLJson:=TJSONObject.Create;
      try
        AfterSDLJson.Add('gameplay',EncodeGameplayState(AfterSDLGame));
        AfterSDLJson.Add('visual',EncodeVisualState(AfterSDLVisual));
        AfterSDLJson.Add('undoHistory',EncodeUndoHistory(AfterSDLUndo));
        if BeforeSDLJson.AsJSON=AfterSDLJson.AsJSON then
          SDLBoundaryResult:='PASS (all mapped fields unchanged by initSDL)'
        else
        begin
          SDLBoundaryResult:='FAIL (mapped state changed during initSDL)';
          try
            AssignFile(DiffFile,IncludeTrailingPathDelimiter(BasePath)+
              'snapshot_stage92_sdl_field_diff.txt');
            Rewrite(DiffFile);
            DiffOpen:=True;
            try
              WriteLn(DiffFile,'Samba Stage 91 SDL initialization field differences');
              WriteLn(DiffFile,'Compared: mapped gameplay, visual cards, Undo');
              DiffJSON('snapshot',BeforeSDLJson,AfterSDLJson);
              WriteLn(DiffFile,'Differences reported: ',DiffCount,
                ' (maximum 100; remaining differences may be omitted)');
            finally
              CloseFile(DiffFile);
              DiffOpen:=False;
            end;
          except
            on E:Exception do SDLBoundaryResult:=SDLBoundaryResult+
              '; difference log ERROR: '+E.Message;
          end;
        end;
      finally AfterSDLJson.Free; end;
    finally BeforeSDLJson.Free; end;
  except
    on E:Exception do SDLBoundaryResult:='ERROR ('+E.Message+')';
  end;
  try
    AssignFile(LogFile,LogPath);
    Append(LogFile);
    try WriteLn(LogFile,'SDL initialization boundary: ',SDLBoundaryResult);
    finally CloseFile(LogFile); end;
  except
    // Diagnostic failure must not block normal in-memory Resume.
  end;
  // Stage 91: exercise the actual cold-start order (initSDL, then disk
  // mapped apply, then baseline restore). Do not commit the disk state yet.
  if CandidateValidated and (Pos('PASS',SDLBoundaryResult)=1) then
  begin
    PostBefore:=nil;
    PostAfter:=nil;
    AppliedJSON:=nil;
    DiskJSON:=nil;
    try
      CaptureMappedGameplaySnapshot(PostGame);
      CaptureVisualSnapshot(PostVisual);
      CaptureUndoSnapshot(PostUndo);
      PostBefore:=TJSONObject.Create;
      PostBefore.Add('gameplay',EncodeGameplayState(PostGame));
      PostBefore.Add('visual',EncodeVisualState(PostVisual));
      PostBefore.Add('undoHistory',EncodeUndoHistory(PostUndo));
      ApplyMappedStateWithRollback(CandidateGame,CandidateVisual,CandidateUndo,
        PostGame,False);
      try
        // Stage 92: verify the actual live mapped values WHILE the disk
        // snapshot is applied, before restoring the baseline.
        try
          CaptureMappedGameplaySnapshot(VerifyGame);
          CaptureVisualSnapshot(VerifyVisual);
          CaptureUndoSnapshot(VerifyUndo);
          AppliedJSON:=TJSONObject.Create;
          AppliedJSON.Add('gameplay',EncodeGameplayState(VerifyGame));
          AppliedJSON.Add('visual',EncodeVisualState(VerifyVisual));
          AppliedJSON.Add('undoHistory',EncodeUndoHistory(VerifyUndo));
          DiskJSON:=TJSONObject.Create;
          DiskJSON.Add('gameplay',EncodeGameplayState(CandidateGame));
          DiskJSON.Add('visual',EncodeVisualState(CandidateVisual));
          DiskJSON.Add('undoHistory',EncodeUndoHistory(CandidateUndo));
          if AppliedJSON.AsJSON=DiskJSON.AsJSON then
            AppliedMatchResult:='PASS (all mapped live fields match decoded disk snapshot)'
          else
            AppliedMatchResult:='FAIL (mapped live values differ from disk snapshot)';
        except
          on E:Exception do
            AppliedMatchResult:='ERROR (comparison: '+E.Message+')';
        end;
        // Always attempt baseline restoration, even if comparison failed.
        ApplyMappedStateWithRollback(PostGame,PostVisual,PostUndo,
          CandidateGame,False);
        CaptureMappedGameplaySnapshot(VerifyGame);
        CaptureVisualSnapshot(VerifyVisual);
        CaptureUndoSnapshot(VerifyUndo);
        PostAfter:=TJSONObject.Create;
        PostAfter.Add('gameplay',EncodeGameplayState(VerifyGame));
        PostAfter.Add('visual',EncodeVisualState(VerifyVisual));
        PostAfter.Add('undoHistory',EncodeUndoHistory(VerifyUndo));
        if PostBefore.AsJSON=PostAfter.AsJSON then
          PostSDLResult:='PASS (post-initSDL disk apply and exact mapped baseline restore)'
        else
          PostSDLResult:='FAIL (post-initSDL baseline mismatch; disk not committed)';
      except
        on E:Exception do
        begin
          PostSDLResult:='FAIL (baseline restore exception: '+E.Message+')';
          // No further mutation; report failure for investigation.
        end;
      end;
    except
      on E:Exception do
        PostSDLResult:='FAIL (post-initSDL transaction: '+E.Message+')';
    end;
    DiskJSON.Free;
    AppliedJSON.Free;
    PostAfter.Free;
    PostBefore.Free;
  end
  else if CandidateValidated then
    PostSDLResult:='SKIP (SDL initialization boundary not clean)';
  try
    AssignFile(LogFile,LogPath);
    Append(LogFile);
    try
      WriteLn(LogFile,'Stage 91 post-SDL disk transaction: ',PostSDLResult);
      WriteLn(LogFile,'Stage 92 applied disk-image match: ',AppliedMatchResult);
      WriteLn(LogFile,'  Disk state committed: NO; in-memory Resume only');
    finally CloseFile(LogFile); end;
  except
    // Diagnostics must not interrupt normal in-memory Resume.
  end;
  // Resume enters a new SDL event loop. The Exit Hand toolbar click can
  // leave lockClickConsumed true when its button-up event is not delivered.
  // That stale flag consumes the first real card release after Resume.
  PreviousLockClickConsumed:=lockClickConsumed;
  PreviousDraggedCard:=DraggedCardIndex;
  lockClickConsumed:=false;
  DraggedCardIndex:=0;
  try
    AssignFile(LogFile,LogPath);
    Append(LogFile);
    try
      WriteLn(LogFile,'Stage 89 input reset: previous lockClickConsumed=',
        BoolToStr(PreviousLockClickConsumed,True),
        '; previous dragged card=',PreviousDraggedCard,
        '; cleared before SDL event loop');
    finally CloseFile(LogFile); end;
  except
    // Input safety must not depend on successful diagnostic output.
  end;
  // Stage 90: report live transient state that is not wholly represented
  // by the persisted DTOs. This audit does not authorize disk commit.
  BoundaryIssues:='';
  if not GameInProgress then BoundaryIssues:=BoundaryIssues+'game not started; ';
  if (TurnDrawCounter<1) or (TurnDrawCounter>3) then BoundaryIssues:=BoundaryIssues+'not a human turn; ';
  if DraggedCardIndex<>0 then BoundaryIssues:=BoundaryIssues+'dragged card; ';
  if pendingMeldCount<>0 then BoundaryIssues:=BoundaryIssues+'pending meld; ';
  if lockGroupMode then BoundaryIssues:=BoundaryIssues+'lock selection; ';
  if StockExhausted or PlayerGoingOut or PCGoingOut then
    BoundaryIssues:=BoundaryIssues+'hand ending; ';
  if bDisplayPoints or endHandViewActive or endHandReviewActive then
    BoundaryIssues:=BoundaryIssues+'score/review screen; ';
  BoundarySafe:=BoundaryIssues='';
  try
    AssignFile(LogFile,LogPath);
    Append(LogFile);
    try
      WriteLn(LogFile,'Stage 90 live transient-state inventory (after initSDL and input reset):');
      WriteLn(LogFile,'  started=',BoolToStr(GameInProgress,True),
        '; turn=',TurnDrawCounter,'; drag=',DraggedCardIndex);
      WriteLn(LogFile,'  pending melds=',pendingMeldCount,
        '; lock selection=',BoolToStr(lockGroupMode,True),
        '; click consumed=',BoolToStr(lockClickConsumed,True));
      WriteLn(LogFile,'  first drawn=',BoolToStr(FirstDrawCompleted,True),
        '; packet taken=',BoolToStr(PilePickedUp,True),
        '; packet visible=',BoolToStr(ShowDiscardPile,True));
      WriteLn(LogFile,'  add-to-meld result=',LastAddResult,
        '; discard pickup permission=',PlayerPilePickupPermission);
      WriteLn(LogFile,'  no cards=',BoolToStr(StockExhausted,True),
        '; player out=',BoolToStr(PlayerGoingOut,True),
        '; PC out=',BoolToStr(PCGoingOut,True));
      WriteLn(LogFile,'  score overlay=',BoolToStr(bDisplayPoints,True),
        '; end-hand view=',BoolToStr(endHandViewActive,True),
        '; review=',BoolToStr(endHandReviewActive,True));
      if BoundarySafe then
        WriteLn(LogFile,'  Live boundary: PASS (selected transient guards clear)')
      else
        WriteLn(LogFile,'  Live boundary: BLOCKED (',BoundaryIssues,')');
      WriteLn(LogFile,'  Full restoration eligibility: NO (unmapped state and SDL reconstruction remain)');
    finally CloseFile(LogFile); end;
  except
    // The read-only inventory must never prevent normal in-memory Resume.
  end;
  finally
    try
      btnResume.Enabled:=(Display=nil);
    finally
      ResumeStarting:=False;
    end;
  end;
  try
    sdlevents;
  finally
    SambaAfterPlayReturns;
  end;
end;

{$I  sdlFunctions.pas }


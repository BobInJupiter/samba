// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — SAVE AND LOAD GAME DATA
  File: unitsaveload.pas
  Purpose: Reads and writes scores, preferences, and saved
           game state.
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

unit UnitSaveLoad;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils,Forms;

  // Save accumulated scores to the named file.
  procedure save(fname:string);
  // Load accumulated scores from the named file.
  procedure load(fname:string);
  // Load saved preferences and configuration.
  procedure loadpre(fname:string);
  // Save preferences and configuration.
  procedure savepre(fname:string);
  // Clear completed-game scores in Samba.ini.
  procedure clearScores;
  //procedure savegame(fname:string);
  //procedure loadgame(fname:string);

 var
   i:       integer;

implementation
  uses unit1, IniFiles, SambaIni;

     // Scores are intentionally not migrated from game.sav. The filename
   // argument remains only for compatibility with existing callers.
   procedure save(fname:string);
   var Ini:TIniFile;
   begin
     ForceDirectories(GetAppConfigDir(False));
     Ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
     try
       Ini.WriteInteger('GameScores','Player',Form1.PlayerGamePoints);
       Ini.WriteInteger('GameScores','PC',Form1.PCGamePoints);
       Ini.WriteBool('GameScores','Active',True);
       Ini.UpdateFile;
     finally Ini.Free; end;
   end;

   procedure load(fname:string);
   var Ini:TIniFile;
   begin
     Ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
     try
       if Ini.ReadBool('GameScores','Active',False) then
       begin
         Form1.PlayerGamePoints:=Ini.ReadInteger('GameScores','Player',0);
         Form1.PCGamePoints:=Ini.ReadInteger('GameScores','PC',0);
       end
       else
       begin
         Form1.PlayerGamePoints:=0;
         Form1.PCGamePoints:=0;
       end;
     finally Ini.Free; end;
   end;

   procedure clearScores;
   var Ini:TIniFile;
   begin
     ForceDirectories(GetAppConfigDir(False));
     Ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
     try
       Ini.WriteInteger('GameScores','Player',0);
       Ini.WriteInteger('GameScores','PC',0);
       Ini.WriteBool('GameScores','Active',False);
       Ini.UpdateFile;
     finally Ini.Free; end;
   end;

// Preferences are stored in Samba.ini; the legacy pre.sav is read only
  // when an individual setting has not yet been migrated.
  procedure loadpre(fname:string);
  const
    SectionName='Preferences';
    Keys:array[0..9] of string=('Target10000','German','StartWidth',
      'StartHeight','StartLeft','StartTop','ResolutionX','ResolutionY',
      'FullScreen','Volume');
    Defaults:array[0..9] of integer=(1,0,800,600,200,100,1024,768,0,50);
  var
    Ini:TIniFile;
    Legacy:TStringList;
    Values:array[0..9] of integer;
    j,LegacyValue:integer;
    Changed:boolean;
    IniPath:string;
  begin
    Legacy:=TStringList.Create;
    try
      if FileExists(fname) then
        try Legacy.LoadFromFile(fname); except Legacy.Clear; end;
      IniPath:=GetAppConfigDir(False)+'Samba.ini';
      ForceDirectories(GetAppConfigDir(False));
      Ini:=OpenSambaIni(IniPath);
      try
        Changed:=False;
        for j:=0 to 9 do
        begin
          LegacyValue:=Defaults[j];
          if j<Legacy.Count then
            LegacyValue:=StrToIntDef(Trim(Legacy[j]),Defaults[j]);
          if Ini.ValueExists(SectionName,Keys[j]) then
            Values[j]:=Ini.ReadInteger(SectionName,Keys[j],Defaults[j])
          else
          begin
            Values[j]:=LegacyValue;
            Ini.WriteInteger(SectionName,Keys[j],Values[j]);
            Changed:=True;
          end;
        end;
        // SetupWindow is the authoritative position store in modern Samba.
        // Migrate the old position only when those keys do not yet exist.
        if not Ini.ValueExists('SetupWindow','Left') then
        begin Ini.WriteInteger('SetupWindow','Left',Values[4]); Changed:=True; end;
        if not Ini.ValueExists('SetupWindow','Top') then
        begin Ini.WriteInteger('SetupWindow','Top',Values[5]); Changed:=True; end;
        if Changed then Ini.UpdateFile;
      finally Ini.Free; end;
    finally Legacy.Free; end;

    Form1.b10000:=Values[0]<>0;
    if Form1.b10000 then Form1.btnpoints.Caption:='10000'
    else Form1.btnpoints.Caption:='15000';
    Form1.UseGerman:=Values[1]<>0;
    // Legacy StartWidth/StartHeight were deliberately not restored.
    // StartLeft/StartTop are managed by SetupWindow and its restore callback.
    Form1.resX:=Values[6];
    Form1.resY:=Values[7];
    Form1.bFullScreen:=Values[8]<>0;
    Form1.chFullScreen.Checked:=Form1.bFullScreen;
    Form1.volume:=Values[9];
    if Form1.volume<0 then Form1.volume:=0;
    if Form1.volume>100 then Form1.volume:=100;
    Form1.seVolume.Value:=Form1.volume;
  end;

  procedure savepre(fname:string);
  var
    Ini:TIniFile;
    W,H:integer;
  begin
    // fname is retained for compatibility with existing callers, but is
    // never opened or written. Each update uses a fresh Samba.ini object.
    ForceDirectories(GetAppConfigDir(False));
    Ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini');
    try
      Ini.WriteInteger('Preferences','Target10000',Ord(Form1.b10000));
      Ini.WriteInteger('Preferences','German',Ord(Form1.UseGerman));
      W:=Form1.Width; if W<800 then W:=800;
      H:=Form1.Height; if H<600 then H:=600;
      Ini.WriteInteger('Preferences','StartWidth',W);
      Ini.WriteInteger('Preferences','StartHeight',H);
      Ini.WriteInteger('Preferences','StartLeft',Form1.Left);
      Ini.WriteInteger('Preferences','StartTop',Form1.Top);
      Ini.WriteInteger('Preferences','ResolutionX',Form1.resX);
      Ini.WriteInteger('Preferences','ResolutionY',Form1.resY);
      Ini.WriteInteger('Preferences','FullScreen',Ord(Form1.bFullScreen));
      Ini.WriteInteger('Preferences','Volume',Form1.volume);
      Ini.UpdateFile;
    finally Ini.Free; end;
  end;

  // Save the current game
{procedure savegame(fname:string);
var
    myFile : TextFile;
         n: integer;
begin
    AssignFile(myFile, fName);
    ReWrite(myFile);

    for n:=1 to 165 do
    begin
      WriteLN(myFile,inttostr(form1.Cards[n].owner));
      WriteLN(myFile,inttostr(form1.Cards[n].value));
      WriteLN(myFile,inttostr(form1.Cards[n].CardCode));
      WriteLN(myFile,inttostr(form1.Cards[n].joker));
      WriteLN(myFile,inttostr(form1.Cards[n].SequenceFlag));
      WriteLN(myFile,inttostr(form1.Cards[n].rect.x));
      WriteLN(myFile,inttostr(form1.Cards[n].rect.y));
      WriteLN(myFile,inttostr(1));
      WriteLN(myFile,inttostr(1));
      WriteLN(myFile,'1');
      WriteLN(myFile,'0');
      if (form1.Cards[n].IsRotated) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
      WriteLN(myFile,inttostr(form1.PlayerDiscardedCards[n]));
    end;

    WriteLN(myFile,'');
    WriteLN(myFile,'');
    WriteLN(myFile,inttostr(form1.PlayerOpeningMinimum));
    WriteLN(myFile,inttostr(form1.PCOpeningMinimum));
    WriteLN(myFile,inttostr(form1.DiscardPileHeight));
    WriteLN(myFile,inttostr(form1.OpeningState));
    WriteLN(myFile,inttostr(form1.next5slot));
    WriteLN(myFile,inttostr(form1.next6slot));
    WriteLN(myFile,inttostr(form1.DiscardPileBlocked));
    WriteLN(myFile,inttostr(form1.PlayerPilePickupPermission));
    WriteLN(myFile,inttostr(form1.PCPureCanastaCount));
    WriteLN(myFile,inttostr(form1.PCMixedCanastaCount));
    WriteLN(myFile,inttostr(form1.PlayerPureCanastaCount));
    WriteLN(myFile,inttostr(form1.PlayerMixedCanastaCount));
    WriteLN(myFile,inttostr(form1.PCTwosSlot));
    WriteLN(myFile,inttostr(form1.pcjokerslot));
    WriteLN(myFile,inttostr(form1.PCMixedWildSlot));
    WriteLN(myFile,inttostr(form1.iRound));
    WriteLN(myFile,inttostr(form1.RequiredPickupMatches));
    WriteLN(myFile,inttostr(form1.TurnDrawCounter));
    WriteLN(myFile,inttostr(form1.iSC));
    WriteLN(myFile,inttostr(form1.PCPickupMinimum));
    WriteLN(myFile,inttostr(form1.PCMeldPauseThreshold));
    WriteLN(myFile,inttostr(form1.PCAddPauseThreshold));
    WriteLN(myFile,inttostr(form1.LastPlayerDiscardIndex));
    WriteLN(myFile,inttostr(form1.iRound));
    WriteLN(myFile,inttostr(form1.PlayerGamePoints));
    WriteLN(myFile,inttostr(form1.PCGamePoints));
    WriteLN(myFile,Form1.Caption);
    if (form1.PlayerCollectingTwos) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.PlayerCollectingJokers) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.PlayerHasOnlyBlackThrees) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.PCGoingOut) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.PlayerGoingOut) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (Form1.ShowDiscardPile) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    WriteLN(myFile,'0');
    WriteLN(myFile,'0');
    if (form1.GameInProgress) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.btnContinue.enabled) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.StockExhausted) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.PileToStock) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.PilePickedUp) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.Linux) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.miGerman.Checked) then WriteLN(myFile,'1') else WriteLN(myFile,'0');
    if (form1.SoundEnabled) then WriteLN(myFile,'1') else WriteLN(myFile,'0');




    CloseFile(myFile);// Close the file
end;   }

// Load a saved game
{procedure loadgame(fname:string);
var
    myFile : TextFile;
    txt   : string;
    i,n: integer;
begin
    AssignFile(myFile,fname);
    Reset(myFile); // Reopen the file

    for n:=1 to 165 do
    begin
      ReadLn(myFile, txt);
      Form1.Cards[n].owner:=strtoint(txt);
      ReadLn(myFile, txt);
      Form1.Cards[n].value:=strtoint(txt);
      ReadLn(myFile, txt);
      Form1.Cards[n].CardCode:=strtoint(txt);
      ReadLn(myFile, txt);
      Form1.Cards[n].joker:=strtoint(txt);
      ReadLn(myFile, txt);
      Form1.Cards[n].SequenceFlag:=strtoint(txt);
      ReadLn(myFile, txt);
      Form1.Cards[n].rect.x:=strtoint(txt);
      ReadLn(myFile, txt);
      Form1.Cards[n].rect.y:=strtoint(txt);
      ReadLn(myFile, txt);
      //Form1.Cards[n].back.Left:=strtoint(txt);
      ReadLn(myFile, txt);
      //Form1.Cards[n].back.Top:=strtoint(txt);
      ReadLn(myFile, txt);
      i:=strtoint(txt);
      //if i=1 then form1.Cards[n].back.Visible:=TRUE else form1.Cards[n].back.Visible:=FALSE;
      ReadLn(myFile, txt);
      i:=strtoint(txt);
      //if i=1 then form1.Cards[n].front.Visible:=TRUE else form1.Cards[n].front.Visible:=FALSE;
      ReadLn(myFile, txt);
      i:=strtoint(txt);
      if i=1 then form1.Cards[n].IsRotated:=TRUE else form1.Cards[n].IsRotated:=FALSE;
      ReadLn(myFile, txt);
      i:=strtoint(txt);
      form1.PlayerDiscardedCards[n]:=i;
    end;

    ReadLn(myFile, txt);
    //Form1.sPSP:=txt;
    ReadLn(myFile, txt);
    //Form1.PCPointsLabel.Caption:=txt;
    ReadLn(myFile, txt);
    form1.PlayerOpeningMinimum:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCOpeningMinimum:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.DiscardPileHeight:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.OpeningState:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.next5slot:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.next6slot:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.DiscardPileBlocked:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PlayerPilePickupPermission:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCPureCanastaCount:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCMixedCanastaCount:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PlayerPureCanastaCount:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PlayerMixedCanastaCount:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCTwosSlot:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.pcjokerslot:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCMixedWildSlot:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.iRound:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.RequiredPickupMatches:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.TurnDrawCounter:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.iSC:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCPickupMinimum:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCMeldPauseThreshold:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCAddPauseThreshold:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.LastPlayerDiscardIndex:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.iRound:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PlayerGamePoints:=strtoint(txt);
    ReadLn(myFile, txt);
    form1.PCGamePoints:=strtoint(txt);
    ReadLn(myFile, txt);
    Form1.Caption:=txt;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.PlayerCollectingTwos:=TRUE else form1.PlayerCollectingTwos:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.PlayerCollectingJokers:=TRUE else form1.PlayerCollectingJokers:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.PlayerHasOnlyBlackThrees:=TRUE else form1.PlayerHasOnlyBlackThrees:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.PCGoingOut:=TRUE else form1.PCGoingOut:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.PlayerGoingOut:=TRUE else form1.PlayerGoingOut:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.ShowDiscardPile:=TRUE else form1.ShowDiscardPile:=FALSE;
    ReadLn(myFile, txt);
    ReadLn(myFile, txt);
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.GameInProgress:=TRUE else form1.GameInProgress:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.btnContinue.enabled:=TRUE else form1.btnContinue.enabled:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.StockExhausted:=TRUE else form1.StockExhausted:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.PileToStock:=TRUE else form1.PileToStock:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.PilePickedUp:=TRUE else form1.PilePickedUp:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.Linux:=TRUE else form1.Linux:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.miGerman.Checked:=TRUE else form1.miGerman.Checked:=FALSE;
    ReadLn(myFile, txt);
    i:=strtoint(txt);
    if i=1 then form1.SoundEnabled:=TRUE else form1.SoundEnabled:=FALSE;

    for n:= 1 to 700 do
    begin
      ReadLn(myFile, txt);
      form1.sicanasta[n]:=strtoint(txt);
    end;




    CloseFile(myFile);


end;}

end.


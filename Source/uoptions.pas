// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — OPTIONS AND RULE COMPARISONS
  File: uoptions.pas
  Purpose: Show rule alternatives and published-reference comparisons.
  v37.1 introduces the selectable 6/9 Joker deck option.
*)
unit uoptions;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Graphics, IniFiles, SambaIni, Math, SambaOptionsState;
function SambaOptionsIniPath:string;
function EditSambaOptions(AOwner:TComponent; var Draft:TSambaOptions;
  const Defaults:TSambaOptions; DeckLocked:boolean):boolean;
implementation

uses SambaDiagnostics;

type
  TScoreHandler = class(TComponent)
  public
    Score10000: Boolean;
    JokerCount: Integer;
    WildMixMax: Integer;
    WildAllowed:Boolean;
    PermissionMarks:array[0..1] of TPaintBox;
    MixRows:array[0..1] of TPanel;
    RuleLabels:array[2..7,0..3] of TLabel;

    WildStandardMark, WildAlternateMark: TPaintBox;
    GoOutCurrentMark, GoOutSambaMark: TPaintBox;
    SambaRequired: Boolean;
    Joker6Mark, Joker9Mark: TPaintBox;
    JokerSourceLabels: array[0..1,0..3] of TLabel;
    DeckLocked:boolean;
    Mark10, Mark15: TPaintBox;
    SavedLeft: Integer;
    SavedTop: Integer;
    SavedWidth: Integer;
    SavedHeight: Integer;
    procedure ScoreMarkPaint(Sender: TObject);
    procedure ScoreMarkClick(Sender: TObject);
    procedure JokerMarkPaint(Sender: TObject);
    procedure JokerMarkClick(Sender: TObject);
    procedure PermissionClick(Sender:TObject);
    procedure PermissionPaint(Sender:TObject);
    procedure RefreshMix;
    procedure WildMarkPaint(Sender:TObject);
    procedure WildMarkClick(Sender:TObject);
    procedure GoOutMarkPaint(Sender:TObject);
    procedure GoOutMarkClick(Sender:TObject);
    procedure RefreshJokerSources;
    procedure OptionsFirstShow(Sender:TObject);
  end;
  TRuleChoice = record
    RuleName, ChoiceName, DefaultMark, PagatMark, BoliviaMark, HouseMark: string;
    IsDefault: Boolean;
  end;
const
  // Indicators describe candidate rules for design discussion, not verified game behavior.
  Choices: array[0..7] of TRuleChoice = (
    (RuleName:'Jokers in deck'; ChoiceName:'9 (3 per deck)'; DefaultMark:'●'; PagatMark:'—'; BoliviaMark:'—'; HouseMark:'—'; IsDefault:True),
    (RuleName:''; ChoiceName:'6 (2 per deck)'; DefaultMark:'—'; PagatMark:'●'; BoliviaMark:'●'; HouseMark:'●'; IsDefault:False),
    (RuleName:'Wild canastas'; ChoiceName:'Allowed'; DefaultMark:'●'; PagatMark:'—'; BoliviaMark:'●'; HouseMark:'●'; IsDefault:True),
    (RuleName:''; ChoiceName:'Not allowed'; DefaultMark:'—'; PagatMark:'●'; BoliviaMark:'—'; HouseMark:'—'; IsDefault:False),
    (RuleName:'Wild canasta mix'; ChoiceName:'Standard Max Mix (5 + 2)'; DefaultMark:'●'; PagatMark:'N/A'; BoliviaMark:'—'; HouseMark:'—'; IsDefault:True),
    (RuleName:''; ChoiceName:'Alternate Max Mix (4 + 3)'; DefaultMark:'—'; PagatMark:'N/A'; BoliviaMark:'●'; HouseMark:'●'; IsDefault:False),
    (RuleName:'Going out'; ChoiceName:'Pure + mixed canasta'; DefaultMark:'●'; PagatMark:'?'; BoliviaMark:'—'; HouseMark:'—'; IsDefault:True),
    (RuleName:''; ChoiceName:'Samba + another completed canasta'; DefaultMark:'—'; PagatMark:'—'; BoliviaMark:'●'; HouseMark:'●'; IsDefault:False)
  );

// Use exactly the same configuration directory as Samba's other windows.
function SambaOptionsIniPath:string;
var Folder:string;
begin
  Folder:=GetAppConfigDir(False);
  ForceDirectories(Folder);
  Result:=Folder+'Samba.ini';
end;

// Temporary window-geometry diagnostic. Never changes gameplay or saved values.
procedure SambaWindowTrace(const EventName, Details:string);
begin
  try
    SambaWriteDiagnostic('Samba_Window_Geometry.log','Options',
      FormatDateTime('yyyy-mm-dd hh:nn:ss',Now)+' OPTIONS '+EventName+' '+Details);











  except
    // Diagnostics must never prevent opening or closing Options.
  end;
end;

// LCL may center/resize a new modal form during its first Show.
// Apply the loaded rectangle after that first-show initialization.
procedure TScoreHandler.OptionsFirstShow(Sender:TObject);
var F:TForm;
begin
  F:=TForm(Sender);
  F.SetBounds(SavedLeft,SavedTop,SavedWidth,SavedHeight);
  SambaWindowTrace('ON_SHOW_APPLIED',Format('L=%d T=%d W=%d H=%d',
    [F.Left,F.Top,F.Width,F.Height]));
end;

// One independent read/close per operation. Do not retain an INI instance
// while the modal Options form is displayed.
procedure SaveOptionsGeometry(const ALeft,ATop,AWidth,AHeight:Integer);
var Ini:TMemIniFile; VerifyIni:TMemIniFile; FileName:string;
begin
  FileName:=SambaOptionsIniPath;
  Ini:=OpenSambaIni(FileName,False);
  try
    Ini.WriteInteger('OptionsWindow','Left',ALeft);
    Ini.WriteInteger('OptionsWindow','Top',ATop);
    Ini.WriteInteger('OptionsWindow','Width',AWidth);
    Ini.WriteInteger('OptionsWindow','Height',AHeight);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
  // Independent disk read, after the writer has been destroyed.
  VerifyIni:=OpenSambaIni(FileName,False);
  try
    SambaWindowTrace('DISK_VERIFY',Format('file=%s exists=%s section=%s L=%d T=%d W=%d H=%d',
      [FileName,BoolToStr(FileExists(FileName),True),
       BoolToStr(VerifyIni.SectionExists('OptionsWindow'),True),
       VerifyIni.ReadInteger('OptionsWindow','Left',-999),
       VerifyIni.ReadInteger('OptionsWindow','Top',-999),
       VerifyIni.ReadInteger('OptionsWindow','Width',-999),
       VerifyIni.ReadInteger('OptionsWindow','Height',-999)]));
  finally
    VerifyIni.Free;
  end;
end;

// Draw a large radio indicator independent of Windows theme radio sizing.
procedure DrawChoiceMark(Canvas:TCanvas; Active:Boolean; Size:Integer);
var cx,cy,r:Integer;
begin
  cx:=Size div 2; cy:=Size div 2; r:=10;
  Canvas.Brush.Color:=clWhite; Canvas.Pen.Color:=clGray; Canvas.Pen.Width:=2;
  Canvas.Ellipse(cx-r,cy-r,cx+r+1,cy+r+1);
  if Active then begin
    Canvas.Brush.Color:=clRed; Canvas.Pen.Color:=clRed;
    Canvas.Ellipse(cx-6,cy-6,cx+7,cy+7);
  end;
end;

procedure TScoreHandler.ScoreMarkPaint(Sender:TObject);
var P:TPaintBox;
begin
  P:=TPaintBox(Sender);
  DrawChoiceMark(P.Canvas,(P=Mark10) = Score10000, P.Width);
end;

procedure TScoreHandler.ScoreMarkClick(Sender:TObject);
var Wants10000:Boolean;
begin
  Wants10000:=(Sender=Mark10) or ((Sender is TComponent) and (TComponent(Sender).Tag=10000));
  if Wants10000<>Score10000 then begin
    Score10000:=Wants10000;

  end;
  Mark10.Invalidate; Mark15.Invalidate;
end;

procedure TScoreHandler.JokerMarkPaint(Sender:TObject);
var P:TPaintBox;
begin
  P:=TPaintBox(Sender);
  DrawChoiceMark(P.Canvas,((P=Joker9Mark) and (JokerCount=9)) or
    ((P=Joker6Mark) and (JokerCount=6)),P.Width);
end;

procedure TScoreHandler.RefreshJokerSources;
var Row,Col:Integer;
begin
  for Row:=0 to 1 do
    for Col:=0 to 3 do
      if JokerSourceLabels[Row,Col]<>nil then
      begin
        if (JokerSourceLabels[Row,Col].Caption='●') and
           (((Row=0) and (JokerCount=9)) or
            ((Row=1) and (JokerCount=6))) then
          JokerSourceLabels[Row,Col].Font.Color:=clRed
        else
          JokerSourceLabels[Row,Col].Font.Color:=clBlack;
      end;
end;

procedure TScoreHandler.JokerMarkClick(Sender:TObject);
begin
  if DeckLocked then Exit;
  if Sender=Joker9Mark then JokerCount:=9 else JokerCount:=6;
  Joker9Mark.Invalidate;
  Joker6Mark.Invalidate;
  RefreshJokerSources;
end;

procedure TScoreHandler.RefreshMix;
var i,j:Integer; selected:Boolean;
begin
  for i:=0 to 1 do
  begin
    MixRows[i].Enabled:=WildAllowed;
    MixRows[i].Invalidate;
    PermissionMarks[i].Invalidate;
  end;
  WildStandardMark.Invalidate;
  WildAlternateMark.Invalidate;
  for i:=2 to 7 do
  begin
    case i of
      2,3:selected:=(i=2)=WildAllowed;
      4,5:selected:=WildAllowed and (WildMixMax=i-2);
      else selected:=(i=7)=SambaRequired;
    end;
    for j:=0 to 3 do
      if selected and (RuleLabels[i,j].Caption='●') then RuleLabels[i,j].Font.Color:=clRed
      else RuleLabels[i,j].Font.Color:=clBlack;
  end;
end;

procedure TScoreHandler.PermissionPaint(Sender:TObject);
var P:TPaintBox;
begin
  P:=TPaintBox(Sender);
  DrawChoiceMark(P.Canvas,(P.Tag=2)=WildAllowed,P.Width);
end;

procedure TScoreHandler.PermissionClick(Sender:TObject);
begin
  WildAllowed:=TComponent(Sender).Tag=2;
  RefreshMix;
end;

procedure TScoreHandler.WildMarkPaint(Sender:TObject);
var P:TPaintBox;
begin
  P:=TPaintBox(Sender);
  DrawChoiceMark(P.Canvas,WildAllowed and (((P=WildStandardMark) and (WildMixMax=2)) or
    ((P=WildAlternateMark) and (WildMixMax=3))),P.Width);
end;

procedure TScoreHandler.WildMarkClick(Sender:TObject);
begin
  if not WildAllowed then Exit;
  if (Sender=WildAlternateMark) or
     ((Sender is TComponent) and (TComponent(Sender).Tag=3)) then
    WildMixMax:=3
  else WildMixMax:=2;
  RefreshMix;
end;

procedure TScoreHandler.GoOutMarkPaint(Sender:TObject);
var P:TPaintBox;
begin
  P:=TPaintBox(Sender);
  DrawChoiceMark(P.Canvas,((P=GoOutCurrentMark) and (not SambaRequired)) or
    ((P=GoOutSambaMark) and SambaRequired),P.Width);
end;

procedure TScoreHandler.GoOutMarkClick(Sender:TObject);
begin
  SambaRequired:=(Sender=GoOutSambaMark) or
    ((Sender is TComponent) and (TComponent(Sender).Tag=1));
  GoOutCurrentMark.Invalidate;
  GoOutSambaMark.Invalidate;
  RefreshMix;
end;

procedure AddText(AParent:TWinControl; const AText:string; X,Y,W,H:Integer; Bold:Boolean=False; AColor:TColor=clWindowText);
var L:TLabel;
begin
  L:=TLabel.Create(AParent); L.Parent:=AParent;
  L.SetBounds(X,Y,W,H); L.AutoSize:=False; L.Caption:=AText;
  L.Font.Size:=13; L.Font.Color:=AColor; if Bold then L.Font.Style:=[fsBold];
end;

function EditSambaOptions(AOwner:TComponent; var Draft:TSambaOptions;
  const Defaults:TSambaOptions; DeckLocked:boolean):boolean;
var F:TForm; Sc:TScrollBox; Header:TPanel; Row:TPanel; Mark:TPaintBox;
    NameEdit:TEdit; Footer:TPanel; SaveButton,CloseButton:TButton; DefaultText:string; RefillChoice:TComboBox; i,y,j:Integer; currentGroup:string; Handler:TScoreHandler; L:TLabel;
    Ini:TMemIniFile; WorkArea, CandidateArea:TRect; WinLeft,WinTop,WinWidth,WinHeight:Integer; MonitorIndex:Integer; FoundMonitor:Boolean;
begin
  F:=TForm.CreateNew(AOwner);
  try
    F.Caption:='Samba Rules & Options';
    F.Font.Size:=13;
    // Restore geometry and keep the Close button inside the usable desktop.
    F.Position:=poDesigned;
    WorkArea:=Screen.WorkAreaRect;
    F.Constraints.MinWidth:=Min(720,WorkArea.Right-WorkArea.Left);
    F.Constraints.MinHeight:=Min(360,WorkArea.Bottom-WorkArea.Top);
    SambaWindowTrace('OPEN','ini='+SambaOptionsIniPath);
    Ini:=OpenSambaIni(SambaOptionsIniPath,False);
    try
      WinWidth:=Ini.ReadInteger('OptionsWindow','Width',1190);
      WinHeight:=Ini.ReadInteger('OptionsWindow','Height',600);
      WinLeft:=Ini.ReadInteger('OptionsWindow','Left',WorkArea.Left+(WorkArea.Right-WorkArea.Left-WinWidth) div 2);
      WinTop:=Ini.ReadInteger('OptionsWindow','Top',WorkArea.Top+(WorkArea.Bottom-WorkArea.Top-WinHeight) div 2);
    finally
      Ini.Free;
    end;
    // Keep a saved window on its actual monitor, including negative X coordinates.
    // Only recover to the primary work area if the saved window is inaccessible
    // on every currently connected monitor.
    FoundMonitor:=False;
    for MonitorIndex:=0 to Screen.MonitorCount-1 do
    begin
      CandidateArea:=Screen.Monitors[MonitorIndex].WorkareaRect;
      if (WinLeft<CandidateArea.Right-80) and (WinLeft+WinWidth>CandidateArea.Left+80) and
         (WinTop<CandidateArea.Bottom-40) and (WinTop+WinHeight>CandidateArea.Top+40) then
      begin
        WorkArea:=CandidateArea;
        FoundMonitor:=True;
        Break;
      end;
    end;
    WinWidth:=EnsureRange(WinWidth,F.Constraints.MinWidth,WorkArea.Right-WorkArea.Left);
    WinHeight:=EnsureRange(WinHeight,F.Constraints.MinHeight,WorkArea.Bottom-WorkArea.Top);
    if not FoundMonitor then
    begin
      WinLeft:=WorkArea.Left+(WorkArea.Right-WorkArea.Left-WinWidth) div 2;
      WinTop:=WorkArea.Top+(WorkArea.Bottom-WorkArea.Top-WinHeight) div 2;
    end
    else
    begin
      WinLeft:=EnsureRange(WinLeft,WorkArea.Left,WorkArea.Right-WinWidth);
      WinTop:=EnsureRange(WinTop,WorkArea.Top,WorkArea.Bottom-WinHeight);
    end;
    F.SetBounds(WinLeft,WinTop,WinWidth,WinHeight);
    SambaWindowTrace('RESTORED',Format('L=%d T=%d W=%d H=%d',[F.Left,F.Top,F.Width,F.Height]));

    Header:=TPanel.Create(F); Header.Parent:=F; Header.Align:=alTop; Header.Height:=156;
    AddText(Header,'Samba Rules & Options',20,8,1100,38,True);
    with TLabel(Header.Controls[0]).Font do begin Size:=20; Style:=[fsBold]; end;
    if DeckLocked then
      AddText(Header,'Jokers are fixed for this game. Other changes apply on Close. Save as Default also sets future games.',20,53,1100,26)
    else AddText(Header,'Close applies these choices. Save as Default also sets future games.',20,53,1100,26);
    AddText(Header,'● = source supports choice     — = not selected     N/A = not applicable     ? = not yet verified',20,89,1100,26);
    // Header content is placed above the scrollable choice rows.
    AddText(Header,'Rule',12,124,190,28,True);
    AddText(Header,'Choice',235,124,350,28,True);
    AddText(Header,'Select',600,124,85,28,True);
    AddText(Header,'Default',710,124,90,28,True);
    AddText(Header,'Pagat',815,124,75,28,True);
    AddText(Header,'Bolivia',915,124,90,28,True);
    AddText(Header,'House',1030,124,85,28,True);
    Sc:=TScrollBox.Create(F); Sc.Parent:=F; Sc.Align:=alClient;
    Sc.VertScrollBar.Tracking:=True;
    Handler:=TScoreHandler.Create(F);
    Handler.Score10000:=Draft.Target10000;
    Handler.JokerCount:=Draft.JokerCount;
    Handler.DeckLocked:=DeckLocked;
    Handler.WildAllowed:=Draft.WildAllowed;
    Handler.WildMixMax:=Draft.WildMixLimit;
    Handler.SambaRequired:=Draft.SambaRequired;
    Handler.SavedLeft:=WinLeft;
    Handler.SavedTop:=WinTop;
    Handler.SavedWidth:=WinWidth;
    Handler.SavedHeight:=WinHeight;
    F.OnShow:=@Handler.OptionsFirstShow;
    currentGroup:=''; y:=6;
    for i:=Low(Choices) to High(Choices) do
    begin
      Row:=TPanel.Create(Sc); Row.Parent:=Sc;
      Row.SetBounds(4,y,1130,55); Row.BevelOuter:=bvNone;
      if (i mod 2)=0 then Row.Color:=$00F4F4F4 else Row.Color:=clWhite;
      if Choices[i].RuleName<>'' then currentGroup:=Choices[i].RuleName;
      if Choices[i].RuleName<>'' then AddText(Row,currentGroup,8,14,220,30,True);
      AddText(Row,Choices[i].ChoiceName,231,14,355,30);
      L:=TLabel(Row.Controls[Row.ControlCount-1]);
      if i<2 then begin
        Mark:=TPaintBox.Create(Row); Mark.Parent:=Row;
        Mark.SetBounds(610,12,30,30);
        Mark.OnPaint:=@Handler.JokerMarkPaint;
        Mark.Enabled:=not DeckLocked;
        L.Enabled:=not DeckLocked;
        Mark.OnClick:=@Handler.JokerMarkClick;
        if i=0 then Handler.Joker9Mark:=Mark else Handler.Joker6Mark:=Mark;
      end else if (i=2) or (i=3) then begin
        Mark:=TPaintBox.Create(Row); Mark.Parent:=Row;
        Mark.SetBounds(610,12,30,30);
        Handler.PermissionMarks[i-2]:=Mark;
        Mark.Tag:=i; L.Tag:=i;
        Mark.OnPaint:=@Handler.PermissionPaint;
        Mark.OnClick:=@Handler.PermissionClick;
        L.OnClick:=@Handler.PermissionClick;
      end else if (i=4) or (i=5) then begin
         Handler.MixRows[i-4]:=Row;
         Mark:=TPaintBox.Create(Row); Mark.Parent:=Row;
         Mark.SetBounds(610,12,30,30);
         Mark.OnPaint:=@Handler.WildMarkPaint;
         Mark.OnClick:=@Handler.WildMarkClick;
         if i=4 then Handler.WildStandardMark:=Mark else Handler.WildAlternateMark:=Mark;
         L.OnClick:=@Handler.WildMarkClick;
         if i=4 then L.Tag:=2 else L.Tag:=3;
       end else if (i=6) or (i=7) then begin
         Mark:=TPaintBox.Create(Row); Mark.Parent:=Row;
         Mark.SetBounds(610,12,30,30);
         Mark.OnPaint:=@Handler.GoOutMarkPaint;
         Mark.OnClick:=@Handler.GoOutMarkClick;
         if i=6 then Handler.GoOutCurrentMark:=Mark
         else Handler.GoOutSambaMark:=Mark;
         L.OnClick:=@Handler.GoOutMarkClick;
         if i=6 then L.Tag:=0 else L.Tag:=1;
       end;
      // A red source dot means that source agrees with the selected choice.
      if DefaultChoice(i,Defaults) then DefaultText:=Choices[0].DefaultMark
      else DefaultText:=Choices[1].DefaultMark;
      AddText(Row,DefaultText,728,13,60,32,True,
        clBlack);
      if i<2 then Handler.JokerSourceLabels[i,0]:=TLabel(Row.Controls[Row.ControlCount-1]);
      AddText(Row,Choices[i].PagatMark,834,13,60,32,True,
        clBlack);
      if i<2 then Handler.JokerSourceLabels[i,1]:=TLabel(Row.Controls[Row.ControlCount-1]);
      AddText(Row,Choices[i].BoliviaMark,935,13,60,32,True,
        clBlack);
      if i<2 then Handler.JokerSourceLabels[i,2]:=TLabel(Row.Controls[Row.ControlCount-1]);
      AddText(Row,Choices[i].HouseMark,1050,13,60,32,True,
        clBlack);
      if i<2 then Handler.JokerSourceLabels[i,3]:=TLabel(Row.Controls[Row.ControlCount-1]);
      if i>=2 then
        for j:=0 to 3 do Handler.RuleLabels[i,j]:=TLabel(Row.Controls[Row.ControlCount-4+j]);
      // Source labels were added last; enlarge only the four indicator labels.
      for j:=Row.ControlCount-4 to Row.ControlCount-1 do
        if Row.Controls[j] is TLabel then
          TLabel(Row.Controls[j]).Font.Size:=19;
      Inc(y,56);
    end;
    Handler.RefreshMix;
    Handler.RefreshJokerSources;
    // Winning target is the existing functional setting, relocated from Start.

    Row:=TPanel.Create(Sc); Row.Parent:=Sc;
    Row.SetBounds(4,y+10,1130,58); Row.BevelOuter:=bvNone; Row.Color:=$00E8E8E8;
    AddText(Row,'Winning score',8,15,220,30,True);
    Handler.Mark10:=TPaintBox.Create(Row); Handler.Mark10.Parent:=Row;
    Handler.Mark10.SetBounds(236,15,30,30);
    Handler.Mark15:=TPaintBox.Create(Row); Handler.Mark15.Parent:=Row;
    Handler.Mark15.SetBounds(466,15,30,30);
    Handler.Mark10.OnPaint:=@Handler.ScoreMarkPaint;
    Handler.Mark15.OnPaint:=@Handler.ScoreMarkPaint;
    Handler.Mark10.OnClick:=@Handler.ScoreMarkClick;
    Handler.Mark15.OnClick:=@Handler.ScoreMarkClick;
    AddText(Row,'10,000',275,15,165,30);
    AddText(Row,'15,000',505,15,165,30);
    // Clicking the text also selects its corresponding winning target.
    L:=TLabel(Row.Controls[Row.ControlCount-2]);
    L.OnClick:=@Handler.ScoreMarkClick;
    L.Tag:=10000;
    L:=TLabel(Row.Controls[Row.ControlCount-1]);
    L.OnClick:=@Handler.ScoreMarkClick;
    L.Tag:=15000;
    Row:=TPanel.Create(Sc); Row.Parent:=Sc;
    Row.SetBounds(4,y+78,1130,58); Row.BevelOuter:=bvNone;
    AddText(Row,'Stock replenishments',8,15,220,30,True);
    RefillChoice:=TComboBox.Create(Row); RefillChoice.Parent:=Row;
    RefillChoice.SetBounds(235,12,350,34); RefillChoice.Style:=csDropDownList;
    RefillChoice.Items.Add('Unlimited');
    RefillChoice.Items.Add('0 - No replenishment');
    RefillChoice.Items.Add('1'); RefillChoice.Items.Add('2'); RefillChoice.Items.Add('3');
    RefillChoice.ItemIndex:=Draft.RefillLimit+1;
    Footer:=TPanel.Create(F); Footer.Parent:=F; Footer.Align:=alBottom;
    Footer.Height:=58;
    AddText(Footer,'Player name',384,15,128,30);
    NameEdit:=TEdit.Create(F);
    NameEdit.Parent:=Footer;
    NameEdit.SetBounds(506,10,180,36);
    NameEdit.MaxLength:=16;
    NameEdit.Text:=DisplayName(Draft.PlayerName);
    if NameEdit.Text='' then NameEdit.Text:='Player';
    NameEdit.ShowHint:=True;
    NameEdit.Hint:='Up to 16 letters A-Z, digits, spaces, dots or hyphens. Close saves your name for future games. Blank restores Player.';
    Footer.BevelOuter:=bvNone;
    SaveButton:=TButton.Create(F); SaveButton.Parent:=Footer;
    SaveButton.SetBounds(14,8,205,41); SaveButton.Caption:='Save as Default';
    SaveButton.Hint:='Save these six rules as defaults. Both buttons remember an edited name.';
    SaveButton.ShowHint:=True;
    SaveButton.ModalResult:=mrYes;
    CloseButton:=TButton.Create(F); CloseButton.Parent:=Footer;
    CloseButton.SetBounds(235,8,130,41); CloseButton.Caption:='Close';
    CloseButton.ModalResult:=mrClose; CloseButton.Default:=True;
    SambaWindowTrace('BEFORE_SHOW','');
    repeat
      Result:=F.ShowModal=mrYes;
      Draft.PlayerName:=DisplayName(NameEdit.Text);
      if Draft.PlayerName='' then begin
        NameEdit.SelectAll;
        F.ActiveControl:=NameEdit;
        Application.MessageBox('Use A-Z, digits, spaces, dots or hyphens. PC is reserved.','Player name',0);
      end;
    until Draft.PlayerName<>'';
    SambaWindowTrace('AFTER_CLOSE',Format('L=%d T=%d W=%d H=%d ini=%s',[F.Left,F.Top,F.Width,F.Height,SambaOptionsIniPath]));
    Draft.JokerCount:=Handler.JokerCount;
    Draft.WildAllowed:=Handler.WildAllowed;
    Draft.WildMixLimit:=Handler.WildMixMax;
    Draft.SambaRequired:=Handler.SambaRequired;
    Draft.Target10000:=Handler.Score10000;
    Draft.RefillLimit:=RefillChoice.ItemIndex-1;
    SaveOptionsGeometry(F.Left,F.Top,F.Width,F.Height);
  finally
    F.Free;
  end;
end;
end.

// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — ABOUT DIALOG
  File: uabout.pas
  Purpose: Display the original and current development credits, open the
  original project link, and preserve the About window's desktop position.
*)

unit uabout;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls;

type
  TForm2 = class(TForm)
    Button1: TButton;
    Label1: TLabel;
    procedure Button1Click(Sender: TObject);
  private
    LicensesButton: TButton;
    VersionLabel, OriginalLabel, ProjectLabel, LinkLabel,
    CurrentLabel, CreditLabel, DetailsLabel: TLabel;
    procedure LicensesClick(Sender:TObject);
    procedure CreateAboutContent(const VersionText:string);
    procedure LayoutAboutContent;
    procedure AboutClosing(Sender:TObject; var CloseAction:TCloseAction);
    procedure OriginalProjectClick(Sender:TObject);
    procedure RestoreWindowPosition(SetupForm:TForm; SavedLeft,SavedTop:Integer;
      HasSavedPosition:Boolean);
  public
    procedure ShowAbout(SetupForm:TForm; const VersionText:string);
    procedure SaveWindowPosition;
  end;

var
  Form2: TForm2;

implementation

uses
  IniFiles, SambaIni, Types, Math, LCLIntf;

{$R *.lfm}

const
  OriginalProjectURL = 'https://sourceforge.net/projects/sambacanasta/';

procedure TForm2.CreateAboutContent(const VersionText:string);
  function MakeLabel(const S:string; Bold:Boolean):TLabel;
  begin
    Result:=TLabel.Create(Self);
    Result.Parent:=Self;
    Result.ParentFont:=False;
    Result.Font.Assign(Self.Font);
    Result.Font.Color:=clCream;
    if Bold then Result.Font.Style:=[fsBold];
    Result.Transparent:=True;
    Result.AutoSize:=True;
    Result.Caption:=S;
  end;
begin
  Caption:='About Samba';
  BorderStyle:=bsDialog;
  Position:=poDesigned;
  OnClose:=@AboutClosing;
  Label1.ParentFont:=False;
  Label1.Font.Assign(Self.Font);
  Label1.Font.Size:=Max(18,Self.Font.Size+7);
  Label1.Font.Color:=clCream;
  Label1.Font.Style:=[fsBold];
  Label1.Transparent:=True;
  Label1.AutoSize:=True;
  Label1.Caption:='Samba';

  VersionLabel:=MakeLabel(VersionText,False);
  OriginalLabel:=MakeLabel('Original development',True);
  ProjectLabel:=MakeLabel('Samba Canasta 0.9x, Copyright (C) 2012 Fritz Dahlke.'+LineEnding+
    'Original program licensed under GNU GPL v3.',False);
  LinkLabel:=MakeLabel(OriginalProjectURL,False);
  LinkLabel.Font.Color:=$0086E5FF;
  LinkLabel.Font.Style:=[fsUnderline];
  LinkLabel.Cursor:=crHandPoint;
  LinkLabel.Hint:='Open the original project on SourceForge';
  LinkLabel.ShowHint:=True;
  LinkLabel.OnClick:=@OriginalProjectClick;
  CurrentLabel:=MakeLabel('Current development',True);
  CreditLabel:=MakeLabel('Original human contributions to this edition'+LineEnding+
    'Copyright (C) 2026 BobInJupiter'+LineEnding+
    'Developed with ChatGPT (OpenAI).',False);
  DetailsLabel:=MakeLabel('You may copy, modify and redistribute Samba'+LineEnding+
    'under GNU GPL v3. Samba comes without warranty.',False);
  LicensesButton:=TButton.Create(Self);
  LicensesButton.Parent:=Self;
  LicensesButton.Caption:='Licenses';
  LicensesButton.OnClick:=@LicensesClick;
  Button1.Cancel:=True;
  Button1.Caption:='Close';
end;

// Adapt the dialog to the actual font metrics rather than scaling the old
// designer resource. Reflow after Show to accommodate the monitor's DPI.
procedure TForm2.LayoutAboutContent;
var Margin,Gap,Y,W:Integer;
  procedure PlaceLabel(L:TLabel; SpaceAfter:Integer);
  begin
    L.Left:=Margin;
    L.Top:=Y;
    W:=Max(W,L.Width);
    Inc(Y,L.Height+SpaceAfter);
  end;
begin
  Gap:=Max(7,Button1.Height div 3);
  Margin:=2*Gap;
  Y:=Margin;
  W:=0;
  PlaceLabel(Label1,Gap);
  PlaceLabel(VersionLabel,2*Gap);
  PlaceLabel(OriginalLabel,Gap);
  PlaceLabel(ProjectLabel,Gap);
  PlaceLabel(LinkLabel,2*Gap);
  PlaceLabel(CurrentLabel,Gap);
  PlaceLabel(CreditLabel,Gap);
  PlaceLabel(DetailsLabel,2*Gap);
  Button1.Width:=Max(Button1.Width,11*Gap);
  LicensesButton.SetBounds(Margin,Y,Max(14*Gap,Canvas.TextWidth('Licenses')+4*Gap),Button1.Height);
  ClientWidth:=Max(W,LicensesButton.Width+Gap+Button1.Width)+2*Margin;
  Button1.Left:=ClientWidth-Margin-Button1.Width;
  Button1.Top:=Y;
  ClientHeight:=Y+Button1.Height+Margin;
end;

// Restore desktop coordinates on their monitor, including negative
// coordinates. If the saved monitor disappeared, use Start's monitor.
procedure TForm2.RestoreWindowPosition(SetupForm:TForm;
  SavedLeft,SavedTop:Integer; HasSavedPosition:Boolean);
var Area,Candidate,OwnerArea:TRect;
    I,X,Y,OverlapW,OverlapH:Integer;
    Overlap,BestOverlap:Int64;
begin
  OwnerArea:=Screen.WorkAreaRect;
  for I:=0 to Screen.MonitorCount-1 do
    if PtInRect(Screen.Monitors[I].BoundsRect,
      Point(SetupForm.Left+SetupForm.Width div 2,
            SetupForm.Top+SetupForm.Height div 2)) then
    begin
      OwnerArea:=Screen.Monitors[I].WorkareaRect;
      Break;
    end;
  Area:=OwnerArea;
  BestOverlap:=0;
  if HasSavedPosition then
    for I:=0 to Screen.MonitorCount-1 do
    begin
      Candidate:=Screen.Monitors[I].WorkareaRect;
      // Reject a saved position whose window is essentially inaccessible.
      if (SavedLeft>=Candidate.Right) or (SavedTop>=Candidate.Bottom) or
         (Int64(SavedLeft)+Width<=Candidate.Left) or
         (Int64(SavedTop)+Height<=Candidate.Top) then Continue;
      OverlapW:=Min(Int64(Candidate.Right),Int64(SavedLeft)+Width)-
        Max(Candidate.Left,SavedLeft);
      OverlapH:=Min(Int64(Candidate.Bottom),Int64(SavedTop)+Height)-
        Max(Candidate.Top,SavedTop);
      if (OverlapW<Min(80,Width)) or (OverlapH<Min(40,Height)) then Continue;
      Overlap:=Int64(OverlapW)*OverlapH;
      if Overlap>BestOverlap then
      begin
        BestOverlap:=Overlap;
        Area:=Candidate;
      end;
    end;
  if BestOverlap>0 then
  begin
    X:=SavedLeft;
    Y:=SavedTop;
  end
  else
  begin
    X:=SetupForm.Left+(SetupForm.Width-Width) div 2;
    Y:=SetupForm.Top+(SetupForm.Height-Height) div 2;
  end;
  X:=Max(Area.Left,Min(X,Area.Right-Width));
  Y:=Max(Area.Top,Min(Y,Area.Bottom-Height));
  SetBounds(X,Y,Width,Height);
end;

procedure TForm2.ShowAbout(SetupForm:TForm; const VersionText:string);
var Ini:TMemIniFile;
    SavedLeft,SavedTop:Integer;
    HasSavedPosition:Boolean;
begin
  if Visible then
  begin
    BringToFront;
    Exit;
  end;
  if VersionLabel=nil then CreateAboutContent(VersionText)
  else VersionLabel.Caption:=VersionText;

  SavedLeft:=0;
  SavedTop:=0;
  HasSavedPosition:=False;
  try
    Ini:=OpenSambaIni(GetAppConfigDir(False)+'Samba.ini',False);
    try
      HasSavedPosition:=Ini.ValueExists('AboutWindow','Left') and
        Ini.ValueExists('AboutWindow','Top');
      if HasSavedPosition then
      begin
        SavedLeft:=Ini.ReadInteger('AboutWindow','Left',0);
        SavedTop:=Ini.ReadInteger('AboutWindow','Top',0);
      end;
    finally
      Ini.Free;
    end;
  except
    // Missing or unreadable preferences must not prevent showing About.
    HasSavedPosition:=False;
  end;
  LayoutAboutContent;
  RestoreWindowPosition(SetupForm,SavedLeft,SavedTop,HasSavedPosition);
  Show;
  LayoutAboutContent;
  RestoreWindowPosition(SetupForm,SavedLeft,SavedTop,HasSavedPosition);
  BringToFront;
end;

// Use an independent INI transaction so closing About cannot overwrite
// newer settings from the Start or Options window.
procedure TForm2.SaveWindowPosition;
var Ini:TMemIniFile;
    Folder:string;
begin
  if (not Visible) or (WindowState<>wsNormal) then Exit;
  try
    Folder:=GetAppConfigDir(False);
    ForceDirectories(Folder);
    Ini:=OpenSambaIni(Folder+'Samba.ini',False);
    try
      Ini.WriteInteger('AboutWindow','Left',Left);
      Ini.WriteInteger('AboutWindow','Top',Top);
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
  except
    // An unavailable settings file should not prevent closing the dialog.
  end;
end;

procedure TForm2.AboutClosing(Sender:TObject; var CloseAction:TCloseAction);
begin
  SaveWindowPosition;
  CloseAction:=caHide;
end;

procedure TForm2.OriginalProjectClick(Sender:TObject);
begin
  try
    if not LCLIntf.OpenURL(OriginalProjectURL) then
      ShowMessage('Cannot open the original project. Visit '+OriginalProjectURL);
  except
    on E:Exception do ShowMessage('Cannot open the original project: '+E.Message);
  end;
end;

procedure TForm2.LicensesClick(Sender:TObject);
var Page:string;
begin
  Page:=ExtractFilePath(Application.ExeName)+'Licenses'+PathDelim+'index.html';
  try
    if FileExists(Page) and LCLIntf.OpenDocument(Page) then Exit;
  except
    on E:Exception do begin
      ShowMessage('Could not open '+Page+LineEnding+E.Message);
      Exit;
    end;
  end;
  ShowMessage('Could not open '+Page+LineEnding+
    'Check the Licenses folder beside samba.exe.');
end;

procedure TForm2.Button1Click(Sender:TObject);
begin
  Close;
end;

end.

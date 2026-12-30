// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
unit SambaSavedGames;
{$mode objfpc}{$H+}

interface

uses Classes, SysUtils, Forms, Controls, ComCtrls, StdCtrls, Dialogs, IniFiles, SambaIni,
  Math, Graphics, RegExpr;

type
  TSavePreview = record
    Path, Folder, Stamp, VersionText, VersionKey, Description, Details, Problem:string;
    Hand, Stock, Player, PC:Integer;
  end;
  TPreviewReader = procedure(const Path:string; var Preview:TSavePreview);

  TSavedGamesWindow = class(TForm)
  private
    Entries:array of TSavePreview;
    Order:array of Integer;
    FolderBox:TComboBox;
    List:TListView;
    FileBox:TEdit;
    Details:TMemo;
    CountLabel:TLabel;
    BrowseButton,LoadButton,CancelButton:TButton;
    Base,LastPath,Settings:string;
    Reader:TPreviewReader;
    SortColumn,LineSize:Integer;
    Descending,FRefreshing:Boolean;
    function Px(N:Integer):Integer;
    procedure LayoutControls(Sender:TObject);
    procedure Scan(const Dir,Relative:string);
    procedure AddFile(const Path,Folder:string);
    function Compare(A,B:Integer):Integer;
    procedure RefreshRows(const Preferred:string);
    procedure ChangeFolder(Sender:TObject);
    procedure SortBy(Sender:TObject; Column:TListColumn);
    procedure Selected(Sender:TObject; Item:TListItem; IsSelected:Boolean);
    procedure ShowDetails(Index:Integer);
    procedure AcceptSelection(Sender:TObject);
    procedure Browse(Sender:TObject);
    procedure RestoreBounds;
    procedure SaveBounds(Sender:TObject; var CloseMode:TCloseAction);
  public
    Chosen:string;
    constructor CreateBrowser(Host:TForm; const Directory,LastFile,IniPath:string;
      ReadPreview:TPreviewReader);
  end;

function SaveDescription(const Path:string):string;

procedure SetSaveVersion(var Preview:TSavePreview; const Recorded:string);

implementation

uses SambaVersion;

const
  Titles:array[0..8] of string=('Saved','Version','Description','Hand','Stock','Player','PC','Margin','Folder');
  Widths:array[0..8] of Integer=(150,102,200,62,64,78,78,84,104);
  Section='SavedGamesWindow';

function SaveDescription(const Path:string):string;
var S:string; R:TRegExpr;
begin
  S:=ChangeFileExt(ExtractFileName(Path),'');
  R:=TRegExpr.Create;
  try
    R.ModifierI:=True;
    R.Expression:='^Samba game +[0-9]{8}_[0-9]{4}(_v[0-9]+p[0-9]+s[0-9]+)?(_S[0-9]{3})?';
    if R.Exec(S) then begin
      Delete(S,1,R.MatchLen[0]);
      // The Save dialog adds _2, _3, ... for collisions within a minute.
      if (R.Match[2]<>'') and (Copy(S,1,1)='_') then begin
        R.Expression:='^_[0-9]+($|[ _-])';
        if R.Exec(S) then Delete(S,1,R.MatchLen[0]);
      end;
      while (S<>'') and (S[1] in [' ','-','_']) do Delete(S,1,1);
    end else if SameText(Copy(S,1,11),'Samba game ') then Delete(S,1,11);
    Result:=Trim(S);
  finally R.Free; end;
end;

procedure SetSaveVersion(var Preview:TSavePreview; const Recorded:string);
var R:TRegExpr; Major,Minor,Stage:Integer;
begin
  Preview.VersionText:='Unknown';
  Preview.VersionKey:='';
  R:=TRegExpr.Create;
  try
    R.ModifierI:=True;
    R.Expression:='^v([0-9]{1,6})\.([0-9]{1,6}) Stage ([0-9]{1,6})$';
    if not R.Exec(Recorded) then begin
      // Older names include both _v38p34s01_ and -v38p6s5- conventions.
      R.Expression:='\bv([0-9]{1,6})p([0-9]{1,6})s([0-9]{1,6})\b';
      if not R.Exec(StringReplace(ChangeFileExt(ExtractFileName(Preview.Path),''),'_',' ',[rfReplaceAll])) then Exit;
    end;
    Major:=StrToInt(R.Match[1]);
    Minor:=StrToInt(R.Match[2]);
    Stage:=StrToInt(R.Match[3]);
    Preview.VersionText:='v'+SambaVersionNumber(Major,Minor);
    if SambaShowsStage(Major,Minor) then
      Preview.VersionText:=Preview.VersionText+Format(' S%d',[Stage]);
    Preview.VersionKey:=Format('%.6d%.6d%.6d',[Major,Minor,Stage]);
  finally R.Free; end;
end;

function TSavedGamesWindow.Px(N:Integer):Integer;
begin
  Result:=Round(N*LineSize/16);
end;

constructor TSavedGamesWindow.CreateBrowser(Host:TForm; const Directory,LastFile,IniPath:string;
  ReadPreview:TPreviewReader);
var I:Integer;
  function Button(const Title:string):TButton;
  begin
    Result:=TButton.Create(Self);
    Result.Parent:=Self;
    Result.Caption:=Title;
  end;
begin
  inherited CreateNew(Host);
  Caption:='Saved Games';
  Position:=poDesigned;
  BorderIcons:=[biSystemMenu,biMaximize];
  Font.Assign(Host.Font);
  // Start uses white text on green. The browser uses Windows control colors.
  Font.Color:=clWindowText;
  Canvas.Font.Assign(Font);
  LineSize:=Max(14,Canvas.TextHeight('Ag'));
  Base:=ExcludeTrailingPathDelimiter(Directory);
  LastPath:=LastFile;
  Settings:=IniPath;
  Reader:=ReadPreview;
  Descending:=True;
  FolderBox:=TComboBox.Create(Self);
  FolderBox.Parent:=Self;
  FolderBox.Style:=csDropDownList;
  FolderBox.Items.Add('All folders');
  FolderBox.Items.Add('SavedGames');
  FolderBox.ItemIndex:=0;
  CountLabel:=TLabel.Create(Self);
  CountLabel.Parent:=Self;
  List:=TListView.Create(Self);
  List.Parent:=Self;
  List.ViewStyle:=vsReport;
  List.ReadOnly:=True;
  List.RowSelect:=True;
  List.HideSelection:=False;
  List.GridLines:=True;
  for I:=0 to High(Titles) do begin
    List.Columns.Add.Caption:=Titles[I];
    if I in [3..7] then List.Columns[I].Alignment:=taRightJustify;
  end;
  FileBox:=TEdit.Create(Self);
  FileBox.Parent:=Self;
  FileBox.ReadOnly:=True;
  FileBox.ShowHint:=True;
  Details:=TMemo.Create(Self);
  Details.Parent:=Self;
  Details.ReadOnly:=True;
  Details.ScrollBars:=ssVertical;
  Details.WordWrap:=True;
  BrowseButton:=Button('Browse...');
  LoadButton:=Button('Load Game');
  CancelButton:=Button('Cancel');
  CancelButton.Cancel:=True;
  CancelButton.ModalResult:=mrCancel;
  LoadButton.Default:=True;
  LoadButton.OnClick:=@AcceptSelection;
  BrowseButton.OnClick:=@Browse;
  List.OnDblClick:=@AcceptSelection;
  List.OnSelectItem:=@Selected;
  List.OnColumnClick:=@SortBy;
  Scan(Base,'');
  FolderBox.OnChange:=@ChangeFolder;
  RestoreBounds;
  OnClose:=@SaveBounds;
  OnResize:=@LayoutControls;
  LayoutControls(nil);
  RefreshRows(LastFile);
  ActiveControl:=List;
end;

procedure TSavedGamesWindow.LayoutControls(Sender:TObject);
var Pad,W,Y,I,FreeWidth:Integer;
begin
  Pad:=Px(12);
  W:=ClientWidth-2*Pad;
  FolderBox.SetBounds(Pad,Pad,Min(W div 2,Px(330)),Px(28));
  CountLabel.SetBounds(FolderBox.Left+FolderBox.Width+Pad,Pad+Px(4),Px(160),Px(24));
  Y:=ClientHeight-Pad-Px(34);
  BrowseButton.SetBounds(Pad,Y,Px(118),Px(34));
  CancelButton.SetBounds(ClientWidth-Pad-Px(105),Y,Px(105),Px(34));
  LoadButton.SetBounds(CancelButton.Left-Pad-Px(130),Y,Px(130),Px(34));
  Y:=Y-Pad-Min(Px(188),ClientHeight div 3);
  Details.SetBounds(Pad,Y,W,LoadButton.Top-Pad-Y);
  FileBox.SetBounds(Pad,Y-Px(34),W,Px(27));
  List.SetBounds(Pad,FolderBox.Top+FolderBox.Height+Pad,W,
    Max(Px(65),FileBox.Top-FolderBox.Top-FolderBox.Height-2*Pad));
  FreeWidth:=W-Px(26);
  for I:=0 to High(Widths) do if I<>2 then begin
    List.Columns[I].Width:=Px(Widths[I]);
    Dec(FreeWidth,Px(Widths[I]));
  end;
  List.Columns[2].Width:=Max(Px(152),FreeWidth);
end;

procedure TSavedGamesWindow.RestoreBounds;
var Area,R:TRect; X,Y,W,H,I:Integer; Ini:TIniFile;
begin
  Area:=TForm(Owner).Monitor.WorkareaRect;
  Ini:=OpenSambaIni(Settings);
  try
    W:=Ini.ReadInteger(Section,'Width',Px(1162));
    H:=Ini.ReadInteger(Section,'Height',Px(680));
    X:=Ini.ReadInteger(Section,'Left',Area.Left+(Area.Right-Area.Left-W) div 2);
    Y:=Ini.ReadInteger(Section,'Top',Area.Top+(Area.Bottom-Area.Top-H) div 2);
  finally Ini.Free; end;
  for I:=0 to Screen.MonitorCount-1 do begin
    R:=Screen.Monitors[I].WorkareaRect;
    if (X>=R.Left) and (X<R.Right) and (Y>=R.Top) and (Y<R.Bottom) then begin
      Area:=R; Break;
    end;
  end;
  Constraints.MinWidth:=Min(Px(720),Area.Right-Area.Left);
  Constraints.MinHeight:=Min(Px(480),Area.Bottom-Area.Top);
  W:=EnsureRange(W,Constraints.MinWidth,Area.Right-Area.Left);
  H:=EnsureRange(H,Constraints.MinHeight,Area.Bottom-Area.Top);
  SetBounds(EnsureRange(X,Area.Left,Area.Right-W),EnsureRange(Y,Area.Top,Area.Bottom-H),W,H);
end;

procedure TSavedGamesWindow.SaveBounds(Sender:TObject; var CloseMode:TCloseAction);
var Ini:TIniFile;
begin
  if WindowState<>wsNormal then Exit;
  try
  Ini:=OpenSambaIni(Settings);
  try
    Ini.WriteInteger(Section,'Left',Left);
    Ini.WriteInteger(Section,'Top',Top);
    Ini.WriteInteger(Section,'Width',Width);
    Ini.WriteInteger(Section,'Height',Height);
    Ini.UpdateFile;
  finally Ini.Free; end;
  except on E:Exception do ShowMessage('Window position was not saved. '+E.Message); end;
end;

procedure TSavedGamesWindow.AddFile(const Path,Folder:string);
var I:Integer;
begin
  I:=Length(Entries);
  SetLength(Entries,I+1);
  Entries[I].Path:=Path;
  Entries[I].Folder:=Folder;
  Entries[I].Description:=SaveDescription(Path);
  try
    Reader(Path,Entries[I]);
  except
    on E:Exception do Entries[I].Problem:=E.Message;
  end;
end;

procedure TSavedGamesWindow.Scan(const Dir,Relative:string);
var SR:TSearchRec; Path,Sub,Group:string;
begin
  Group:=Relative;
  if Group='' then Group:='SavedGames' else FolderBox.Items.Add(Group);
  if FindFirst(IncludeTrailingPathDelimiter(Dir)+'*',faAnyFile,SR)<>0 then Exit;
  try
    repeat
      // Skip Windows reparse points to avoid junction loops and linked folders.
      if (SR.Name='.') or (SR.Name='..') or ((SR.Attr and $400)<>0) then Continue;
      Path:=IncludeTrailingPathDelimiter(Dir)+SR.Name;
      if (SR.Attr and faDirectory)<>0 then begin
        Sub:=SR.Name;
        if Relative<>'' then Sub:=Relative+PathDelim+Sub;
        Scan(Path,Sub);
      end else if SameText(ExtractFileExt(SR.Name),'.json') and
        not SameText(SR.Name,'$$SambaGameInProgress.json') then AddFile(Path,Group);
    until FindNext(SR)<>0;
  finally FindClose(SR); end;
end;

function TSavedGamesWindow.Compare(A,B:Integer):Integer;
var L,R:^TSavePreview; Delta:Int64;
begin
  L:=@Entries[A]; R:=@Entries[B];
  Delta:=0;
  Result:=0;
  case SortColumn of
    0: Result:=CompareText(L^.Stamp,R^.Stamp);
    1: Result:=CompareText(L^.VersionKey,R^.VersionKey);
    2: Result:=CompareText(L^.Description,R^.Description);
    3: Delta:=Int64(L^.Hand)-R^.Hand;
    4: Delta:=Int64(L^.Stock)-R^.Stock;
    5: Delta:=Int64(L^.Player)-R^.Player;
    6: Delta:=Int64(L^.PC)-R^.PC;
    7: Delta:=(Int64(L^.Player)-L^.PC)-(Int64(R^.Player)-R^.PC);
    8: Result:=CompareText(L^.Folder,R^.Folder);
  end;
  if Delta<>0 then Result:=Sign(Delta);
  if Result=0 then Result:=CompareText(L^.Path,R^.Path);
  if Descending then Result:=-Result;
end;

procedure TSavedGamesWindow.RefreshRows(const Preferred:string);
var I,J,N,Pick:Integer; Item:TListItem; Margin:Int64; Arrow:string;
begin
  FRefreshing:=True;
  List.Items.BeginUpdate;
  Pick:=-1;
  try
    List.Items.Clear;
    SetLength(Order,Length(Entries));
    N:=0;
    for I:=0 to High(Entries) do begin
      if (FolderBox.ItemIndex>0) and (Entries[I].Folder<>FolderBox.Text) then Continue;
      J:=N;
      while (J>0) and (Compare(I,Order[J-1])<0) do begin
        Order[J]:=Order[J-1]; Dec(J);
      end;
      Order[J]:=I; Inc(N);
    end;
    SetLength(Order,N);
    for J:=0 to N-1 do begin
      I:=Order[J];
      if SameFileName(Entries[I].Path,Preferred) then Pick:=J;
      Item:=List.Items.Add;
      with Entries[I] do begin
        if Problem<>'' then begin
          Item.Caption:='Unavailable';
          Item.SubItems.Add('');
          Item.SubItems.Add(ExtractFileName(Path));
          while Item.SubItems.Count<7 do Item.SubItems.Add('');
        end else begin
          Item.Caption:=Copy(Stamp,1,10)+' '+Copy(Stamp,12,5);
          Item.SubItems.Add(VersionText);
          Item.SubItems.Add(Description);
          if Hand>0 then Item.SubItems.Add(IntToStr(Hand)) else Item.SubItems.Add('?');
          Item.SubItems.Add(IntToStr(Stock));
          Item.SubItems.Add(FormatFloat('#,##0',Player));
          Item.SubItems.Add(FormatFloat('#,##0',PC));
          Margin:=Int64(Player)-PC;
          Item.SubItems.Add(FormatFloat('+#,##0;-#,##0;0',Margin));
        end;
        Item.SubItems.Add(Folder);
      end;
    end;
    for I:=0 to High(Titles) do List.Columns[I].Caption:=Titles[I];
    if Descending then Arrow:=' v' else Arrow:=' ^';
    List.Columns[SortColumn].Caption:=Titles[SortColumn]+Arrow;
    if N=1 then CountLabel.Caption:='1 saved game'
    else CountLabel.Caption:=IntToStr(N)+' saved games';
  finally
    List.Items.EndUpdate;
    FRefreshing:=False;
  end;
  if N=0 then begin ShowDetails(-1); Exit; end;
  if Pick<0 then Pick:=0;
  List.HandleNeeded;
  List.Selected:=List.Items[Pick];
  List.Items[Pick].Focused:=True;
  List.Items[Pick].MakeVisible(False);
  ShowDetails(Pick);
end;

procedure TSavedGamesWindow.ChangeFolder(Sender:TObject);
begin
  RefreshRows(Chosen);
end;

procedure TSavedGamesWindow.SortBy(Sender:TObject; Column:TListColumn);
begin
  if SortColumn=Column.Index then Descending:=not Descending
  else begin SortColumn:=Column.Index; Descending:=False; end;
  RefreshRows(Chosen);
end;

procedure TSavedGamesWindow.ShowDetails(Index:Integer);
var I:Integer;
begin
  LoadButton.Enabled:=False;
  Chosen:='';
  FileBox.Text:='';
  FileBox.Hint:='';
  if (Index<0) or (Index>High(Order)) then begin
    Details.Text:='Select a saved game or use Browse to locate a JSON file.';
    Exit;
  end;
  I:=Order[Index];
  FileBox.Text:=ExtractFileName(Entries[I].Path);
  FileBox.Hint:=Entries[I].Path;
  if Entries[I].Problem<>'' then begin
    Details.Text:='Cannot load this file. '+Entries[I].Problem;
    Exit;
  end;
  Chosen:=Entries[I].Path;
  Details.Text:=Entries[I].Details;
  Details.SelStart:=0;
  LoadButton.Enabled:=True;
end;

procedure TSavedGamesWindow.Selected(Sender:TObject; Item:TListItem; IsSelected:Boolean);
begin
  if FRefreshing or (csDestroying in ComponentState) then Exit;
  if IsSelected then ShowDetails(Item.Index) else if List.Selected=nil then ShowDetails(-1);
end;

procedure TSavedGamesWindow.AcceptSelection(Sender:TObject);
begin
  if (List.Selected=nil) or (Chosen='') then Exit;
  if (List.Selected.Index<0) or (List.Selected.Index>High(Order)) then Exit;
  if not SameFileName(Chosen,Entries[Order[List.Selected.Index]].Path) then Exit;
  ModalResult:=mrOK;
end;

procedure TSavedGamesWindow.Browse(Sender:TObject);
var D:TOpenDialog; I:Integer; P:string;
begin
  D:=TOpenDialog.Create(Self);
  try
    D.Title:='Browse for a saved game';
    D.Filter:='Samba saved games (*.json)|*.json';
    D.Options:=[ofFileMustExist,ofPathMustExist,ofEnableSizing];
    D.InitialDir:=ExtractFileDir(LastPath);
    if not DirectoryExists(D.InitialDir) then D.InitialDir:=Base;
    if not D.Execute then Exit;
    P:=ExpandFileName(D.FileName);
    if SameText(ExtractFileName(P),'$$SambaGameInProgress.json') then begin
      ShowMessage('Use Resume or Continue for automatic recovery.'); Exit;
    end;
    LastPath:=P;
    FolderBox.ItemIndex:=0;
    for I:=0 to High(Entries) do if SameFileName(P,Entries[I].Path) then begin
      RefreshRows(P); Exit;
    end;
    AddFile(P,ExtractFileDir(P));
    RefreshRows(P);
  finally D.Free; end;
end;

end.

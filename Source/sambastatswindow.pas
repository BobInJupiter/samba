// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
unit SambaStatsWindow;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Forms,Controls,StdCtrls,ComCtrls,ExtCtrls,Grids,Graphics,Math,SambaStatistics;
type
  TStatsWindow=class(TForm)
  public
    Rows:TResults;
    Choices:array[0..7] of TComboBox;
    Labels:array[0..7] of TLabel;
    Tabs:TPageControl;
    Summary,Melds,Games,Hands:TStringGrid;
    Heading,Detail:TLabel;
    Order:TStringList;
    SortColumn:integer;
    Descending,FRefreshing:Boolean;
    constructor CreateStats(AOwner:TComponent);
    destructor Destroy; override;
    procedure Rebuild(Sender:TObject);
    procedure LayoutFilters(Sender:TObject);
    procedure SortGames(Sender:TObject;IsColumn:Boolean;Index:Integer);
    procedure SelectGame(Sender:TObject; aCol,aRow:Integer);
  end;
procedure OpenStatistics(Owner:TComponent);
implementation
const
  Titles:array[0..7] of string=('Player','Version','Jokers','Wild canastas','Wild mix','Going out','Winning score','Stock refills');
  Types:array[0..4] of string=('Pure canastas','Mixed canastas','Sambas','Pure wild canastas','Mixed wild canastas');

procedure OpenStatistics(Owner:TComponent);
var W:TStatsWindow;
begin
  W:=TStatsWindow.CreateStats(Owner);
  try W.ShowModal; finally W.Free; end;
end;

function Number(v:Int64):string;
begin Result:=FormatFloat('#,##0',v); end;

function Winner(const R:THandResult):string;
begin
  if R.PlayerTotal=R.PCTotal then Result:='Tie'
  else if R.PlayerTotal>R.PCTotal then Result:=R.Rules.PlayerName else Result:='PC';
end;

function RulesText(const R:THandResult):string;
begin
  Result:=FieldValue(R,2)+' jokers, wilds '+FieldValue(R,3)+' '+FieldValue(R,4)+
    ', '+FieldValue(R,5)+', target '+FieldValue(R,6)+', refills '+FieldValue(R,7);
end;

constructor TStatsWindow.CreateStats(AOwner:TComponent);
var topPanel,bottomPanel:TPanel; i,j:integer; s:string; hist:TTabSheet; closeBtn:TButton;
  function Page(const CaptionText:string):TTabSheet;
  begin
    Result:=TTabSheet.Create(Self);
    Result.PageControl:=Tabs; Result.Caption:=CaptionText;
  end;
  function Grid(parentPage:TTabSheet;const headers:array of string;const widths:array of integer):TStringGrid;
  var k:integer;
  begin
    Result:=TStringGrid.Create(Self);
    with Result do begin
      Parent:=parentPage; Align:=alClient;
      FixedCols:=0; ColCount:=Length(headers); RowCount:=2; FixedRows:=1;
      Options:=[goFixedHorzLine,goHorzLine,goRowSelect,goColSizing,goThumbTracking];
      DefaultRowHeight:=31;
      FixedColor:=$00DBEBE1; AlternateColor:=$00F4F8F6;
      for k:=0 to High(headers) do begin Cells[k,0]:=headers[k]; ColWidths[k]:=widths[k]; end;
    end;
  end;
begin
  inherited CreateNew(AOwner);
  Caption:='Samba   |   Statistics and performance history';
  Position:=poScreenCenter;
  Font.Name:='Segoe UI'; Font.Height:=-16;
  Width:=Min(1040,Screen.WorkAreaWidth-16); Height:=Min(735,Screen.WorkAreaHeight-16);
  Constraints.MinWidth:=Min(760,Width); Constraints.MinHeight:=Min(560,Height);
  Rows:=ReadResults(StatisticsPath);
  Order:=TStringList.Create;
  Descending:=True;
  topPanel:=TPanel.Create(Self); topPanel.Parent:=Self; topPanel.Align:=alTop;
  topPanel.Height:=158; topPanel.BevelOuter:=bvNone;
  for i:=0 to 7 do begin
    Labels[i]:=TLabel.Create(Self); Labels[i].Parent:=topPanel;
    Labels[i].Caption:=Titles[i]; Labels[i].Font.Style:=[fsBold];
    Choices[i]:=TComboBox.Create(Self);
    with Choices[i] do begin
      Parent:=topPanel; Style:=csDropDownList;
      if i=0 then Items.Add('All players') else Items.Add('All');
      for j:=0 to High(Rows) do begin
        s:=FieldValue(Rows[j],i);
        if Items.IndexOf(s)<0 then Items.Add(s);
      end;
      ItemIndex:=0; Enabled:=(i<>0) or (Items.Count>2);
      OnChange:=@Rebuild;
    end;
  end;
  Heading:=TLabel.Create(Self); Heading.Parent:=topPanel; Heading.SetBounds(14,126,700,26);
  Heading.Font.Color:=$003F5922; Heading.Font.Style:=[fsBold];
  bottomPanel:=TPanel.Create(Self); bottomPanel.Parent:=Self; bottomPanel.Align:=alBottom;
  bottomPanel.Height:=48; bottomPanel.BevelOuter:=bvNone;
  closeBtn:=TButton.Create(Self); closeBtn.Parent:=bottomPanel; closeBtn.Align:=alRight;
  closeBtn.BorderSpacing.Around:=6; closeBtn.Width:=116; closeBtn.Caption:='Close';
  closeBtn.ModalResult:=mrClose; closeBtn.Cancel:=True;
  with TLabel.Create(Self) do begin
    Parent:=bottomPanel; SetBounds(12,12,590,22);
    Caption:='Hand filters use the scoring options. Games use the final hand.';
  end;
  Tabs:=TPageControl.Create(Self); Tabs.Parent:=Self; Tabs.Align:=alClient;
  Tabs.BorderSpacing.Left:=10; Tabs.BorderSpacing.Right:=10;
  Summary:=Grid(Page('Performance'),['Performance','Player','PC'],[300,200,165]);
  Melds:=Grid(Page('Completed melds'),['Completed melds','Player','PC'],[300,200,165]);
  hist:=Page('History');
  Hands:=Grid(hist,['Hand','Player','Points','PC','Margin','Ended by','Version','Options'],[62,133,85,85,85,125,146,560]);
  Hands.Align:=alBottom; Hands.Height:=150;
  Detail:=TLabel.Create(Self); Detail.Parent:=hist; Detail.AutoSize:=False;
  Detail.Align:=alBottom; Detail.Height:=34; Detail.Layout:=tlCenter; Detail.Font.Style:=[fsBold];
  Games:=Grid(hist,['Date','Version','Player','Hands','Points','PC','Margin','Winner','Options'],[172,146,155,66,80,80,86,155,580]);
  Games.OnHeaderClick:=@SortGames;
  Games.OnSelection:=@SelectGame;
  Tabs.ActivePageIndex:=0;
  OnResize:=@LayoutFilters; LayoutFilters(nil);
  Rebuild(nil);
end;

destructor TStatsWindow.Destroy;
begin
  FRefreshing:=True;
  Order.Free;
  inherited Destroy;
end;

procedure TStatsWindow.LayoutFilters(Sender:TObject);
var i,w,x,y:integer;
begin
  w:=(ClientWidth-20) div 4;
  for i:=0 to 7 do begin
    x:=12+(i mod 4)*w; y:=4+(i div 4)*60;
    Labels[i].SetBounds(x,y,w-10,21);
    Choices[i].SetBounds(x,y+22,w-10,30);
  end;
  Hands.Height:=Max(95,(ClientHeight-270) div 2);
  Summary.DefaultRowHeight:=Max(24,Min(38,(ClientHeight-255) div 11));
end;

procedure TStatsWindow.SortGames(Sender:TObject;IsColumn:Boolean;Index:Integer);
begin
  if not IsColumn then Exit;
  if Index=SortColumn then Descending:=not Descending else Descending:=False;
  SortColumn:=Index; Rebuild(nil);
end;

procedure TStatsWindow.Rebuild(Sender:TObject);
var p:TPerformance; f:TFilters; i,j,k:integer; R:THandResult; key,playerTitle:string;
  procedure Side(const S:TSide; sideColumn:integer);
  var a:integer;
  begin
    with Summary do begin
      Cells[sideColumn,1]:=Number(S.Wins);
      Cells[sideColumn,2]:='-';
      if p.Games>0 then Cells[sideColumn,2]:=FormatFloat('0.0',100.0*S.Wins/p.Games)+'%';
      Cells[sideColumn,3]:=Number(S.HandWins);
      for a:=4 to 8 do Cells[sideColumn,a]:='-';
      if p.Games>0 then Cells[sideColumn,4]:=Number(S.HighestGame);
      if p.Hands>0 then begin
        Cells[sideColumn,5]:=Number(S.HighestHand);
        Cells[sideColumn,6]:=FormatFloat('#,##0.0',S.Sum/p.Hands);
      end;
      if S.Wins>0 then begin
        Cells[sideColumn,7]:=Number(S.Biggest);
        Cells[sideColumn,8]:=Number(S.Closest);
      end;
      Cells[sideColumn,9]:=Number(S.Outs);
    end;
    for a:=0 to 4 do Melds.Cells[sideColumn,a+1]:=Number(S.Melds[a]);
  end;
  function NumericKey(v:Int64):string;
  begin Result:=Format('%.12d',[v+Int64(5000000000)]); end;
begin
  FRefreshing:=True;
  try
    p:=Default(TPerformance);
    for i:=0 to 7 do if Choices[i].ItemIndex>0 then f[i]:=Choices[i].Items[Choices[i].ItemIndex] else f[i]:='';
    playerTitle:=f[0];
    if playerTitle='' then begin
      if Choices[0].Items.Count=2 then playerTitle:=Choices[0].Items[1] else playerTitle:='All players';
    end;
    Order.Clear;
    for i:=0 to High(Rows) do begin
      R:=Rows[i];
      if not MatchesFilters(R,f) then Continue;
      Summarize(p,R);
      if not R.Finished then Continue;
      case SortColumn of
        1:key:=R.Version;
        2:key:=R.Rules.PlayerName;
        3:key:=NumericKey(R.Number);
        4:key:=NumericKey(R.PlayerTotal);
        5:key:=NumericKey(R.PCTotal);
        6:key:=NumericKey(R.PlayerTotal-R.PCTotal);
        7:key:=Winner(R);
        8:key:=RulesText(R);
        else key:=R.Stamp;
      end;
      Order.AddObject(key,TObject(PtrInt(i+1)));
    end;
    Order.Sort;
    Heading.Caption:=Format('%d games  (%d tied)     %d hands  (%d tied)     %d stock endings',
      [p.Games,p.GameTies,p.Hands,p.HandTies,p.Exhausted]);
    if Length(Rows)=0 then Heading.Caption:='Start a new game and complete a hand to begin tracking.';
    Summary.RowCount:=10; Melds.RowCount:=6;
    Summary.Cells[1,0]:=playerTitle; Melds.Cells[1,0]:=playerTitle;
    Summary.Cells[0,1]:='Games won'; Summary.Cells[0,2]:='Games won (%)';
    Summary.Cells[0,3]:='Hands won'; Summary.Cells[0,4]:='Highest game score';
    Summary.Cells[0,5]:='Highest hand score'; Summary.Cells[0,6]:='Average hand score';
    Summary.Cells[0,7]:='Largest game victory'; Summary.Cells[0,8]:='Closest game victory';
    Summary.Cells[0,9]:='Times went out';
    for i:=0 to 4 do Melds.Cells[0,i+1]:=Types[i];
    Side(p.Human,1); Side(p.Computer,2);
    Games.RowCount:=Max(2,Order.Count+1);
    for j:=0 to Games.ColCount-1 do Games.Cells[j,1]:='';
    for i:=1 to Order.Count do begin
      if Descending then k:=Order.Count-i else k:=i-1;
      R:=Rows[PtrInt(Order.Objects[k])-1];
      Games.Cells[0,i]:=R.Stamp; Games.Cells[1,i]:=R.Version;
      Games.Cells[2,i]:=R.Rules.PlayerName; Games.Cells[3,i]:=Number(R.Number);
      Games.Cells[4,i]:=Number(R.PlayerTotal); Games.Cells[5,i]:=Number(R.PCTotal);
      Games.Cells[6,i]:=Number(R.PlayerTotal-R.PCTotal);
      Games.Cells[7,i]:=Winner(R); Games.Cells[8,i]:=RulesText(R);
    end;
    Games.Row:=1;
  finally FRefreshing:=False; end;
  SelectGame(nil,0,1);
end;

procedure TStatsWindow.SelectGame(Sender:TObject; aCol,aRow:Integer);
var i,k,j:integer; id,ending:string; R:THandResult;
begin
  if FRefreshing then Exit;
  Hands.RowCount:=2;
  for j:=0 to Hands.ColCount-1 do Hands.Cells[j,1]:='';
  Detail.Caption:='No completed games match the filters.';
  if (aRow<1) or (aRow>Order.Count) then Exit;
  if Descending then k:=Order.Count-aRow else k:=aRow-1;
  id:=Rows[PtrInt(Order.Objects[k])-1].GameID;
  Detail.Caption:='All hands in selected game   |   '+Games.Cells[0,aRow];
  k:=0;
  for i:=0 to High(Rows) do if Rows[i].GameID=id then begin
    R:=Rows[i]; Inc(k); Hands.RowCount:=Max(2,k+1);
    Hands.Cells[0,k]:=IntToStr(R.Number); Hands.Cells[1,k]:=R.Rules.PlayerName;
    Hands.Cells[2,k]:=Number(R.PlayerHand); Hands.Cells[3,k]:=Number(R.PCHand);
    Hands.Cells[4,k]:=Number(R.PlayerHand-R.PCHand);
    ending:=R.Ending;
    if ending='Player' then ending:=R.Rules.PlayerName;
    Hands.Cells[5,k]:=ending;
    Hands.Cells[6,k]:=R.Version; Hands.Cells[7,k]:=RulesText(R);
  end;
end;
end.

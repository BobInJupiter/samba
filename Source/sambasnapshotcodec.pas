// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  Samba v33.1 — JSON snapshot codec foundation.
  This unit is intentionally not wired to the UI yet. It never changes live
  game state. SDL surface pointers must be reconstructed after loading.
*)
unit SambaSnapshotCodec;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, fpjson, jsonparser;
const
  SAMBA_SAVE_FORMAT = 'SambaSavedGame';
  SAMBA_SAVE_SCHEMA = 1;
type
  ESambaSnapshot = class(Exception);
function NewSnapshotEnvelope: TJSONObject;
function ReadValidatedEnvelope(const FileName: string): TJSONObject;
function ReadPlayableGameSave(const FileName: string): TJSONObject;
procedure WriteSnapshotAtomic(const FileName: string; Root: TJSONObject);
procedure ReplaceDiagnosticSnapshot(const FileName: string; Root: TJSONObject);
procedure ReplaceFixedGameSave(const FileName: string; Root: TJSONObject);
function DefaultSavedGamesDirectory: string;
function ValidateCardSnapshot(State: TJSONObject; ExpectedCards: Integer): Boolean;
implementation
function RequireInteger(Obj: TJSONObject; const Key: string): Integer;
var D: TJSONData;
begin
  D := Obj.Find(Key);
  if (D = nil) or (D.JSONType <> jtNumber) then
    raise ESambaSnapshot.Create('Missing or invalid integer: ' + Key);
  Result := D.AsInteger;
end;

// Structural validation only. Full gameplay consistency validation must be
// performed before a snapshot is applied to a running game.
function ValidateCardSnapshot(State: TJSONObject; ExpectedCards: Integer): Boolean;
var CardsData, Item: TJSONData; Cards: TJSONArray; I, Index: Integer;
    Seen: array of Boolean; C: TJSONObject;
    PhysicalSeen: array of Boolean; PhysicalId, IdentifiedCount: Integer;
begin
  Result := False;
  if (State = nil) or (ExpectedCards < 1) then
    raise ESambaSnapshot.Create('Invalid card snapshot parameters');
  CardsData := State.Find('cards');
  if not (CardsData is TJSONArray) then
    raise ESambaSnapshot.Create('Missing cards array');
  Cards := TJSONArray(CardsData);
  if Cards.Count <> ExpectedCards then
    raise ESambaSnapshot.Create('Incorrect physical card count');
  SetLength(Seen, ExpectedCards + 1);
  SetLength(PhysicalSeen, ExpectedCards + 1);
  IdentifiedCount:=0;
  for I := 0 to Cards.Count - 1 do
  begin
    Item := Cards.Items[I];
    if not (Item is TJSONObject) then
      raise ESambaSnapshot.Create('Card entry is not an object');
    C := TJSONObject(Item);
    Index := RequireInteger(C, 'index');
    if (Index < 1) or (Index > ExpectedCards) or Seen[Index] then
      raise ESambaSnapshot.Create('Duplicate or out-of-range card index');
    Seen[Index] := True;
    // A legacy save has no physicalId. In identified saves, each ID
    // must be unique; partial identity sets are rejected.
    if C.Find('physicalId')<>nil then begin
      PhysicalId:=RequireInteger(C,'physicalId');
      if (PhysicalId<0) or (PhysicalId>ExpectedCards) then
        raise ESambaSnapshot.Create('Invalid physical card ID');
      if PhysicalId>0 then begin
        if PhysicalSeen[PhysicalId] then
          raise ESambaSnapshot.Create('Duplicate physical card ID');
        PhysicalSeen[PhysicalId]:=True;
        Inc(IdentifiedCount);
        if (C.Find('originalTyp')=nil) or
           (RequireInteger(C,'originalTyp')<=0) then
          raise ESambaSnapshot.Create('Missing original card type');
      end;
    end;
    RequireInteger(C, 'owner');
    RequireInteger(C, 'value');
    RequireInteger(C, 'typ');
    RequireInteger(C, 'joker');
    RequireInteger(C, 'sequenz');
    RequireInteger(C, 'x');
    RequireInteger(C, 'y');
    RequireInteger(C, 'rectX');
    RequireInteger(C, 'rectY');
    RequireInteger(C, 'paintOrder');
    RequireInteger(C, 'lockedGroupId');
    if not (C.Find('locked') is TJSONBoolean) then
      raise ESambaSnapshot.Create('Missing or invalid locked flag');
    if not (C.Find('gedreht') is TJSONBoolean) then
      raise ESambaSnapshot.Create('Missing or invalid gedreht flag');
  end;
  if (IdentifiedCount<>0) and (IdentifiedCount<>ExpectedCards) then
    raise ESambaSnapshot.Create('Incomplete physical card identities');
  Result := True;
end;

function NewSnapshotEnvelope: TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('format', SAMBA_SAVE_FORMAT);
  Result.Add('schema', SAMBA_SAVE_SCHEMA);
  Result.Add('createdLocal', FormatDateTime('yyyy"-"mm"-"dd"T"hh":"nn":"ss', Now));
  // 'state' must be filled by the complete game-state serializer.
end;
function DefaultSavedGamesDirectory: string;
var Base: string;
begin
  Base := GetEnvironmentVariable('LOCALAPPDATA');
  if Base = '' then Base := GetAppConfigDir(False);
  Result := IncludeTrailingPathDelimiter(Base) + 'Samba' + PathDelim + 'SavedGames';
end;
function ReadValidatedEnvelope(const FileName: string): TJSONObject;
var Stream: TFileStream; Data: TJSONData;
begin
  Result := nil;
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    Data := GetJSON(Stream);
  finally
    Stream.Free;
  end;
  if not (Data is TJSONObject) then
  begin
    Data.Free;
    raise ESambaSnapshot.Create('Save file root must be a JSON object');
  end;
  Result := TJSONObject(Data);
  try
    if Result.Get('format', '') <> SAMBA_SAVE_FORMAT then
      raise ESambaSnapshot.Create('Not a Samba saved game');
    if Result.Get('schema', -1) <> SAMBA_SAVE_SCHEMA then
      raise ESambaSnapshot.Create('Unsupported Samba saved-game version');
    if not (Result.Find('state') is TJSONObject) then
      raise ESambaSnapshot.Create('Incomplete save file: missing game state');
    if TJSONObject(Result.Find('state')).Count = 0 then
      raise ESambaSnapshot.Create('Empty game state is not loadable');
  except
    FreeAndNil(Result);
    raise;
  end;
end;
// Load is read-only until the caller has established a safe restoration
// boundary. Never accept an older diagnostic image as a playable save.
function ReadPlayableGameSave(const FileName: string): TJSONObject;
var StateData, VisualData: TJSONData;
begin
  Result := ReadValidatedEnvelope(FileName);
  try
    if Result.Get('diagnosticOnly', True) or
       (not Result.Get('restorable', False)) then
      raise ESambaSnapshot.Create('This file is not a playable saved game');
    StateData := Result.Find('state');
    if not (StateData is TJSONObject) then
      raise ESambaSnapshot.Create('Missing saved gameplay state');
    VisualData := TJSONObject(StateData).Find('visual');
    if not (VisualData is TJSONObject) then
      raise ESambaSnapshot.Create('Missing saved card display state');
    ValidateCardSnapshot(TJSONObject(VisualData), 165);
  except
    FreeAndNil(Result);
    raise;
  end;
end;

procedure WriteSnapshotAtomic(const FileName: string; Root: TJSONObject);
var TempName, TextData: string; Stream: TFileStream;
begin
  if (Root = nil) or not (Root.Find('state') is TJSONObject) then
    raise ESambaSnapshot.Create('Cannot save an incomplete game snapshot');
  ForceDirectories(ExtractFileDir(FileName));
  TempName := FileName + '.tmp';
  if FileExists(TempName) then
    raise ESambaSnapshot.Create('An unfinished temporary save exists; preserve it before retrying');
  TextData := Root.FormatJSON;
  Stream := TFileStream.Create(TempName, fmCreate);
  try
    if Length(TextData) > 0 then
      Stream.WriteBuffer(TextData[1], Length(TextData));
  finally
    Stream.Free;
  end;
  // Never remove an existing valid save until its replacement is complete.
  // A caller must handle overwrite confirmation and platform-specific atomic
  // replacement; refuse overwrite here rather than risk losing the old save.
  if FileExists(FileName) then
  begin
    DeleteFile(TempName);
    raise ESambaSnapshot.Create('Save exists: choose a different filename');
  end;
  if not RenameFile(TempName, FileName) then
    raise ESambaSnapshot.Create('Unable to finalize saved game');
end;
// Replace the single user-save slot while retaining the previous complete file
// until the new JSON has been written. A failed rename restores the old save.
procedure ReplaceFixedGameSave(const FileName: string; Root: TJSONObject);
var
  TempName, BackupName: string;
begin
  TempName := FileName + '.new';
  BackupName := FileName + '.bak';
  if FileExists(TempName) or FileExists(BackupName) then
    raise ESambaSnapshot.Create(
      'An unfinished save or backup exists; preserve it before saving again');
  // User saves must explicitly declare that the captured state is playable.
  // Diagnostic snapshots are intentionally not eligible for the fixed save slot.
  if (Root = nil) or (Root.Get('diagnosticOnly', True)) or
     (not Root.Get('restorable', False)) then
    raise ESambaSnapshot.Create('Snapshot is not marked as a playable game');
  WriteSnapshotAtomic(TempName, Root);
  try
    // Reopen the on-disk file and check its playable metadata before
    // replacing the previous valid user save.
    with ReadValidatedEnvelope(TempName) do
    try
      if Get('diagnosticOnly', True) or (not Get('restorable', False)) then
        raise ESambaSnapshot.Create('Written snapshot is not playable');
      // A successful parse alone does not prove the new file contains the
      // exact state we intended to save. Check its complete JSON payload.
      if AsJSON <> Root.AsJSON then
        raise ESambaSnapshot.Create('Saved-game read-back differs from captured state');
      // A playable file must contain all physical cards, not just metadata.
      if not (TJSONObject(Find('state')).Find('visual') is TJSONObject) then
        raise ESambaSnapshot.Create('Playable save is missing visual card state');
      ValidateCardSnapshot(TJSONObject(TJSONObject(Find('state')).Find('visual')), 165);
    finally
      Free;
    end;
    if FileExists(FileName) then
      if not RenameFile(FileName, BackupName) then
        raise ESambaSnapshot.Create('Cannot back up the existing saved game');
    if not RenameFile(TempName, FileName) then
    begin
      if FileExists(BackupName) then
        if not RenameFile(BackupName, FileName) then
          raise ESambaSnapshot.Create(
            'Save failed; previous game is preserved in the .bak file');
      raise ESambaSnapshot.Create('Unable to install new saved game');
    end;
    if FileExists(BackupName) then
      DeleteFile(BackupName);
  except
    if FileExists(TempName) then DeleteFile(TempName);
    raise;
  end;
end;

// Replace only application-owned diagnostic snapshots, keeping a rollback copy.
// User-selected saved games continue to use WriteSnapshotAtomic (no overwrite).
procedure ReplaceDiagnosticSnapshot(const FileName: string; Root: TJSONObject);
var TempName, BackupName: string;
begin
  TempName := FileName + '.replacement';
  BackupName := FileName + '.previous';
  if FileExists(BackupName) then
    raise ESambaSnapshot.Create('Diagnostic backup exists; refusing unsafe replacement');
  // The codec writes the replacement completely before the original is moved.
  WriteSnapshotAtomic(TempName, Root);
  try
    if FileExists(FileName) then begin
      if not RenameFile(FileName, BackupName) then
        raise ESambaSnapshot.Create('Cannot preserve previous diagnostic');
    end;
    if not RenameFile(TempName, FileName) then begin
      if FileExists(BackupName) then
        if not RenameFile(BackupName, FileName) then
          raise ESambaSnapshot.Create('Diagnostic replacement failed; original preserved as .previous');
      raise ESambaSnapshot.Create('Cannot finalize diagnostic replacement');
    end;
    if FileExists(BackupName) then DeleteFile(BackupName);
  except
    if FileExists(TempName) then DeleteFile(TempName);
    raise;
  end;
end;

end.

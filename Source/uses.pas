// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — SHARED UNIT DEPENDENCIES
  File: uses.pas
  Purpose: Lists imported units for Unit1 via {$I uses.pas}.
*)

  {$IFDEF WINDOWS}Windows,{$ENDIF}
  SambaSnapshotGameplay, SambaSnapshotState, SambaSnapshotUndo, SambaSnapshotCodec, fpjson, jsonparser, Classes, SysUtils, IniFiles, SambaIni, FileUtil, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  StdCtrls, Menus, ComCtrls, Spin, Process, UnitSaveLoad, uabout, SambaOptionsState, uoptions, SDL,
  CRT, SDL_IMAGE, SDL_MIXER;

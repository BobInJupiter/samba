// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
(*
  SAMBA — APPLICATION ENTRY POINT
  File: samba.lpr
  Purpose: Initializes Lazarus, creates the main form, and
           starts the application event loop.
*)

program samba;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms, Unit1, uabout;

{$R *.res}
{$R MainIcon.res}

// Create the main form and enter the application event loop.
begin
  // Changed 10/30/2026 - Display the shorter game name.
  Application.Title:='Samba';
  Randomize; // Seed the shuffle generator once per application launch.
  Application.Initialize;
  Application.CreateForm(TForm1, Form1);
  Application.CreateForm(TForm2, Form2);
  Application.Run;
end.


SAMBA  |  v39.0  |  Windows source build

Copyright (C) 2026 BobInJupiter for original human contributions only. Earlier rights remain with their owners.

Open About > Licenses or $Samba/Licenses/index.html for the terms, credits and source instructions.

=================================================

Clean development setup for 64-bit Windows 10 or 11

Goal: build Samba 39.0.2.0 from the supplied Pascal sources and run it.
The IDE is 64-bit. Samba and its six runtime DLLs are 32-bit (i386-win32).
Install BOTH Lazarus packages below. No earlier Samba installation is needed.

Steps 1-6 build and test the game. Step 7 opens the project in the IDE.
Step 8 is optional and rebuilds the two distribution ZIPs and Setup.exe.
See README.md for developer notes and LICENSE for the GPL version 3 terms.

1. Prepare a clean workspace
----------------------------
a. In Windows Settings > System > About, check System type. These steps
   assume a 64-bit operating system on an x64 processor.
b. For an independent test use a Windows account with no prior Samba data.
   All Samba copies running under one account share %LOCALAPPDATA%\Samba.
   If using your regular account, close Samba and back up that folder first.
c. Copy Samba-v39.0-Source.zip to the PC. If the distributor supplied
   the matching SHA256.txt, open PowerShell in the ZIP's folder and run:

   Get-FileHash -Algorithm SHA256 .\Samba-v39.0-Source.zip

   Compare the full hash with the Source.zip line. Stop on a mismatch.
d. In File Explorer enter %USERPROFILE% in the address bar. Create a
   folder named SambaDev. Right-click the ZIP > Extract All. Browse to
   that empty SambaDev folder as the destination. The ZIP already contains
   a top-level folder. Check that this file is now at:

   %USERPROFILE%\SambaDev\Samba-v39.0-Source\ReadMe.txt

   This is the project root. It also contains Source, Scripts, $Samba
   and README.md. If you have an extra nested folder, use the folder that
   contains those items in step 4. Do not build inside the ZIP, under
   Program Files or on the USB drive. Prefer a local, unsynced folder.

2. Install Lazarus 4.8 and Free Pascal 3.2.2
-------------------------------------------
a. Open this official Lazarus release folder. Select the exact filenames
   below even if a newer release is advertised.

   https://sourceforge.net/projects/lazarus/files/Lazarus%20Windows%2064%20bits/Lazarus%204.8/

b. Download these two installers from that folder:

   FIRST   lazarus-4.8-fpc-3.2.2-win64.exe
   SECOND  lazarus-4.8-fpc-3.2.2-cross-i386-win32-win64.exe

c. Run the FIRST installer. Use C:\lazarus as the destination. Keep the
   standard installation including the IDE, Free Pascal compiler and
   sources. Let setup finish. Close Lazarus if it opens.
d. Run the SECOND installer. Select the SAME C:\lazarus installation.
   This adds the compiler and units for building 32-bit Windows programs.
   Do not install the separate 32-bit IDE in the same folder.
e. Start Lazarus from Start. If the first-run configuration appears,
   check that the Lazarus directory is C:\lazarus, the compiler is
   C:\lazarus\fpc\3.2.2\bin\x86_64-win64\fpc.exe and the FPC source
   directory is C:\lazarus\fpc\3.2.2\source. Accept the detected debugger
   if valid. Resolve missing-path warnings before continuing. Select Modern IDE and Modern Form Editor when prompted. Close the IDE.

   LCL comes with Lazarus. The FPC Win32 units include SDL,
   SDL_image and SDL_mixer. The six matching runtime DLLs, artwork,
   sounds and offline guide are already in $Samba. Leave them together.
   No separate SDL download, global DLL installation or installation of
   the Windows player ZIP is needed.

3. Install PowerShell 7 for the supplied scripts
------------------------------------------------
a. If PowerShell 7 (x64) is already installed, skip to step 4. Otherwise
   use Microsoft's instructions at:

   https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-windows

   Under MSI package choose the stable PowerShell 7 x64 MSI, for example
   PowerShell-7.6.6-win-x64.msi. Run it with the standard options.
b. From Start open PowerShell 7 (x64) as your normal user. Windows
   PowerShell 5.1 is a different program. Check the major version:

   $PSVersionTable.PSVersion.Major

   Expect 7. Use this same window for the remaining commands. Copy only
   the command lines. Keep the single quotes around paths containing $.

4. Confirm the tools and project location
-----------------------------------------
   Set-Location -LiteralPath "$HOME\SambaDev\Samba-v39.0-Source"
   Get-ChildItem -Name
   Test-Path -LiteralPath '.\Source\samba.lpi'
   Test-Path -LiteralPath '.\Scripts\Build-Both.ps1'
   Test-Path -LiteralPath '.\$Samba\SDL.dll'
   Test-Path -LiteralPath 'C:\lazarus\lazbuild.exe'
   Test-Path -LiteralPath 'C:\lazarus\fpc\3.2.2\bin\x86_64-win64\ppc386.exe'
   Test-Path -LiteralPath 'C:\lazarus\fpc\3.2.2\units\i386-win32\sdl\sdl.ppu'
   Test-Path -LiteralPath 'C:\lazarus\fpc\3.2.2\units\i386-win32\sdl\sdl_image.ppu'
   Test-Path -LiteralPath 'C:\lazarus\fpc\3.2.2\units\i386-win32\sdl\sdl_mixer.ppu'

   All eight Test-Path results should be True. If the project is elsewhere,
   type Set-Location -LiteralPath followed by its actual path in single
   quotes. If compiler or SDL checks fail, revisit step 2.

5. Compile Debug and Release
----------------------------
   Close all running copies of Samba from this folder. In PowerShell 7 run:

   & .\Scripts\Build-Both.ps1

   Allow the initial compilation of Lazarus packages to finish. The script
   performs a clean build for each mode and copies assets to Debug.
   The script generates MainIcon.res with the bundled Windows resource
   compiler and verifies all ten MAINICON images in both programs.
   The IDE uses the supplied MainIcon.res directly. Leave the Lazarus
   project icon unset. After editing samba.ico, run Build-Both.ps1 again.
   If the icon remains locked, close its editor and repeat the build.
   Look for these two lines, each followed by a file size in bytes:

   Debug 39.0.2.0
   Release 39.0.2.0

   Verify the release version:

   (Get-Item -LiteralPath '.\$Samba\samba.exe').VersionInfo.FileVersion

   Expected: 39.0.2.0. The other executable is Build\Debug\samba.exe.
   Keep both executables in their respective folders.

6. Run the newly compiled program
----------------------------------
   In the same PowerShell window run:

   Start-Process -FilePath '.\$Samba\samba.exe' -WorkingDirectory '.\$Samba'

   Check the Start window for v39.0. Open Help and verify the
   illustrated guide. Start a new game, confirm images and sound, play a
   turn, Exit Hand, save a game and exit. Relaunch and load that save.
   Close Samba. Repeat the launch with Debug and check its Start window:

   Start-Process -FilePath '.\Build\Debug\samba.exe' -WorkingDirectory '.\Build\Debug'

   Close Debug. This is sufficient for a basic source-build PASS.
   Setup.exe is unnecessary for playing a development build.

7. Work in Lazarus (optional)
------------------------------
   Start Lazarus. Use Project > Open Project and select Source\samba.lpi.
   Keep the project target i386 / Win32. Use Project Options > Compiler
   Options to check the build mode. Release writes $Samba\samba.exe.
   Debug writes Build\Debug\samba.exe. Use Run > Build to compile.
   For the first test, launch from the matching output folder as in step 6.
   If a script policy blocks step 5, use the IDE to build Release and run
   it from $Samba. Debug needs the same runtime files copied by step 5.

8. Rebuild the distribution packages (optional)
-----------------------------------------------
a. Close Samba and Lazarus. Complete step 5 first. Install a stable Python
   3 Windows installer (64-bit, for example Python 3.13) from:

   https://www.python.org/downloads/windows/

   Select the option to add python.exe to PATH if offered. No pip packages
   are required. Reopen PowerShell 7 and repeat the Set-Location in step 4.
b. Check Python and the Windows .NET Framework C# compiler used for Setup:

   python --version
   Test-Path -LiteralPath "$env:SystemRoot\Microsoft.NET\Framework\v4.0.30319\csc.exe"

   Expect Python 3.x and True. If python opens the Microsoft Store, repair
   the Python installation or its PATH entry. If csc.exe is absent, repair
   Windows .NET Framework 4.x before packaging. The game itself is Pascal.
c. Run:

   & .\Scripts\Test-Package.ps1

   This tests media, simulates installer choices in a disposable folder,
   builds both ZIPs, checks their contents and rebuilds the extracted source.
   It does not install Samba or register it in Windows. Wait for PASS both
   packages. Check the Releases folder for:

   Samba-v39.0-Windows-x86.zip
   Samba-v39.0-Source.zip
   Samba-v39.0-SHA256.txt

   Use the new checksum list for the new ZIPs. Rebuilding can change ZIP
   timestamps and installer metadata. Keep the original downloads separate.

Troubleshooting
---------------
* Script blocked: verify the download and inspect the scripts. For a trusted
  download marked as coming from the Internet, use the ZIP's Properties >
  Unblock if available and extract to a fresh folder. Respect organizational
  policies. You can also use step 7 for Release.
* Can't find unit SDL or wrong target: check step 4 and the matching Win32
  add-on. Never substitute 64-bit DLLs. For missing LCL, verify
  the full Lazarus installation and first-run configuration.
* Access denied or locked file: close Samba and the IDE, wait briefly and
  rerun the build from a local folder. Do not overwrite the accepted ZIP.
* Build failed: keep Build\Debug.log and Build\Release.log if present.
  Record the first error, failed step and installer filenames. To see the
  end of the Release log, run:

   Get-Content -LiteralPath '.\Build\Release.log' -Tail 25


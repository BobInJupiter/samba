# Samba Windows source distribution

Copyright (C) 2026 BobInJupiter for original human contributions only. Earlier rights remain with their owners.

Open About > Licenses or $Samba/Licenses/index.html for the terms, credits and source instructions.


Original program by Fritz Dahlke (2012). Modified by BobInJupiter through December 30, 2026. Distributed under GNU GPL version 3 without warranty. See LICENSE and $Samba/Licenses/README.md.

Publish the Windows and matching Source ZIPs side by side, with the SHA-256 list and equivalent access at no additional charge. For offline distribution include both ZIPs.

Setup.cs is built by Package.py with the .NET Framework 4.x C# compiler. Package.py supplies the release version and hashes of the extracted files. Setup is optional. The test build redirects registration into a text file in a disposable profile and uses a local shortcut. Check Windows Settings manually on a clean account.

Run Scripts/RotatedTwos.ps1 to check the horizontal twos against the upright originals. Use -Generate to rebuild them after changing the upright faces, then refresh their media hashes.

Edit the runtime PNG, JPG, ICO, WAV and HTML assets directly. The guide screenshots are illustrative. Use your own saved positions when refreshing them and exclude personal information. See the license inventory for origins and exceptions.

Use Windows, PowerShell 7, Lazarus 4.8 with the Win32 i386 Free Pascal 3.2.2 toolchain, LCL and the SDL 1.2 Pascal units. Install the matching compiler and units before building. The scripts assume C:\lazarus. Python 3 is used for packaging.

Run `& .\Scripts\Build-Both.ps1` at the extracted project root. Debug includes DWARF symbols in Build\Debug\samba.exe. Release is the default Lazarus mode and writes $Samba\samba.exe. Run the script before launching Debug from the IDE to populate its assets.

Run `& .\Scripts\Test-Package.ps1` after building. It verifies library imports, decodes graphics and WAV effects without playback, checks the extracted archives and rebuilds both modes in an isolated copy. The ZIPs and digest list appear in Releases. No installation of system DLLs is performed. MP3 support is outside this kit.

This software is based in part on the work of the Independent JPEG Group.
Samba uses SDL 1.2.15 under LGPL 2.1. Keep all six DLLs with the program. See Licenses/README.md in the game folder for credits, terms and bundled SDL source.

Setup defaults to per-user installation (HKCU). Shared installation uses the 32-bit Program Files location, Common Programs and HKLM. Its uninstaller never enumerates account data. The running shared uninstaller is renamed under Program Files and scheduled for deletion on reboot. Verify UAC, shortcut visibility and removal on a second account before release.

## Icon checks

The project links Source/MainIcon.res directly. Build-Both.ps1 compiles MainIcon.rc using the bundled i386-win32-windres.exe and checks all ten images against samba.ico in both executables. Leave the Lazarus project icon unset. From the project root, run .\Scripts\Test-IconBuild.ps1 in PowerShell 7 to test fresh builds with shared, temporary and persistent file locks in isolated Build subfolders.

Run pwsh -File Scripts/TableArt.ps1 on Windows to regenerate the three backs, two crowns, three red-three symbols, placement frame and felt in Build and compare their SHA-256 hashes with the runtime artwork.

To regenerate the Samba bitmap sheets from the included Liberation Sans Regular input, run `pwsh -NoProfile -File Scripts/BitmapFonts.ps1` from the project root. Refresh the atlas hashes in the license inventory if the pixels change.

The card faces use original suit geometry and the bundled Liberation Sans font input. Run `./Scripts/CardFaces.ps1 -Generate` to rebuild all upright faces and rotated wilds from the included court and Joker portrait panels. Run the script without switches to compare generated pixels with the packaged assets.

Run `python Scripts/Generate-Interface-Cues.py` to verify the five synthesized interface cues and the two PC Meld aliases byte for byte. Pass `--generate` to regenerate just those seven WAVs. The generator uses no input samples.

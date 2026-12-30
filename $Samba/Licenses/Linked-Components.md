# SDL and linked Pascal components

Samba v38.71 Stage 1 · Windows x86 · December 30, 2026

## Native SDL runtime

The six shipped DLLs matched entries in the official Win32 ZIPs byte for byte. The SDL_image Visual C headers in the official source release identify the retained codec versions.

| DLL | Version and license | DLL SHA-256 |
| --- | --- | --- |
| SDL.dll | SDL 1.2.15 · GNU LGPL 2.1 | `af5f2716f1669e09e362d6ce8d4878a162a521d2aafe1660199be574242d151b` |
| SDL_image.dll | SDL_image 1.2.12 · zlib license | `2751864babb62fb8d82dbce09438da461c786b1b7d2915a6f6d0c0a53a8bc776` |
| SDL_mixer.dll | SDL_mixer 1.2.12 · zlib license | `04997292dfb89be611f074699224992d4618f258b49e31d91dfbc76a9fd0e714` |
| libjpeg-8.dll | IJG JPEG 8d · IJG terms | `12bef061a59a554386d043b60fa1fab3279c218670d5898f3f33d586b42455df` |
| libpng15-15.dll | libpng 1.5.7 · libpng license | `44549afb8e6b71e1214e2d1ec2633165665ed3aa9c34592ce2245727c0f1f57f` |
| zlib1.dll | zlib 1.2.5 · zlib license | `6dc3f1c359a8940c3679e332becf51b1e795bbb886a31906ea95be1dfc4ee8b4` |

### Official Windows archives

- [SDL-1.2.15-win32.zip](https://www.libsdl.org/release/SDL-1.2.15-win32.zip) · `a28bbe38714ef7817b1c1e8082a48f391f15e4043402444b783952fca939edc1`
- [SDL_image-1.2.12-win32.zip](https://www.libsdl.org/projects/SDL_image/release/SDL_image-1.2.12-win32.zip) · `521ea5d7f26624b39d6fe50e91f3817ee5e366d8a49ed9653f3084b964c26af4`
- [SDL_mixer-1.2.12-win32.zip](https://www.libsdl.org/projects/SDL_mixer/release/SDL_mixer-1.2.12-win32.zip) · `33c55da5b875557e897c91109092c5650865ac52665ee887fe6fae0ae7482047`

### Source references

- [SDL-1.2.15.tar.gz](https://www.libsdl.org/release/SDL-1.2.15.tar.gz) · `d6d316a793e5e348155f0dd93b979798933fb98aa1edebcc108829d6474aad00`
- [SDL_image-1.2.12.tar.gz](https://www.libsdl.org/projects/SDL_image/release/SDL_image-1.2.12.tar.gz) · `0b90722984561004de84847744d566809dbb9daf732a9e503b91a1b5a84e5699`
- [SDL_mixer-1.2.12.tar.gz](https://www.libsdl.org/projects/SDL_mixer/release/SDL_mixer-1.2.12.tar.gz) · `1644308279a975799049e4826af2cfc787cad2abb11aa14562e402521f86992a`

The included [SDL 1.2.15 archive](ThirdParty/SDL-1.2.15.tar.gz) matches the official download. See VisualC.html inside it for the Windows build instructions. The SDL_image source release contains the Visual C build project and its codec integration. The codec upstream references are [IJG JPEG 8d](https://www.ijg.org/files/jpegsrc.v8d.tar.gz), [libpng 1.5.7](https://download.sourceforge.net/libpng/libpng-1.5.7.tar.gz) and [zlib 1.2.5](https://zlib.net/fossils/zlib-1.2.5.tar.gz). These are upstream release references. The Windows binaries were compared with upstream packages, and a rebuild of those binaries from these sources remains unverified.

This software is based in part on the work of the Independent JPEG Group.

## Pascal libraries

The compiler identified itself as FPC 3.2.2 [2026/06/06] for i386. The Lazarus source constants give 4.8.0, and the installed revision file identifies tag lazarus_4_8. Source references are [FPC 3.2.2 release_3_2_2](https://gitlab.com/freepascal.org/fpc/source/-/tree/release_3_2_2) and [Lazarus 4.8 lazarus_4_8](https://gitlab.com/freepascal.org/lazarus/lazarus/-/tree/lazarus_4_8). The source version labels identify the installed toolchain. They do not establish that every installed precompiled unit matches a fresh upstream build.

| Component group | License and source location |
| --- | --- |
| FPC RTL and FCL units with COPYING.FPC headers | FPC 3.2.2, `rtl/` and `packages/`. [LGPL 2.1](ThirdParty/FPC-LGPL-2.1.txt) with the [FPC linking exception](ThirdParty/FPC-linking-exception.txt). Includes the loaded RTL, FCL-Base, FCL-Image, FCL-JSON, FCL-Process and FCL-XML code covered by those headers. |
| Lazarus LCL and LazUtils units with the modified LGPL notice | Lazarus 4.8, `lcl/` and `components/lazutils/`. [Library GPL version 2](ThirdParty/Lazarus-LGPL-2.0.txt) with the [Lazarus linking exception](ThirdParty/Lazarus-linking-exception.txt). |
| Pascal SDL, SDL_image, SDL_mixer and SMPEG bindings | FPC 3.2.2, `packages/sdl/`. The [package README](ThirdParty/Pascal-SDL-README.txt) offers the [bundled LGPL text](ThirdParty/Pascal-SDL-LGPL-2.1.txt) with its [linking exception](ThirdParty/Pascal-SDL-linking-exception.txt), or [MPL 1.1](ThirdParty/Pascal-SDL-MPL-1.1.txt). The README calls the offer LGPLv2 with exception, while the bundled LGPL text is version 2.1. Both are preserved as supplied. The SMPEG Pascal declarations are separate from the native SMPEG library, which is absent from the package. |
| PasJPEG | FPC 3.2.2 `packages/pasjpeg/`, based on PasJPEG 1.1 and IJG 6b. [PasJPEG legal notice](ThirdParty/PasJPEG-README.txt). This differs from the separately shipped native IJG JPEG 8d DLL. |
| PasZLib | FPC 3.2.2 `packages/paszlib/`. See [PasZLib legal terms](ThirdParty/PasZLib-README.txt). These Pascal units are separate from the native zlib 1.2.5 DLL. |
| RegExpr | FPC 3.2.2 `packages/regexpr/`. The source header offers the FPC modified LGPL with static linking exception as one option. |
| FastHTMLParser, CRC and Windows declarations | FPC 3.2.2 `packages/chm/`, `packages/hash/` and `packages/winunits-base/`. Component-specific source notices include the FastHTMLParser header retention terms, CRC32 and CRC64 credits, and Microsoft Windows header translation credit. See [the preserved source notices](ThirdParty/Pascal-Additional-Notices.txt) together with the individual upstream headers. |

[The Pascal unit trace](ThirdParty/Pascal-Unit-Trace.txt) lists the third-party precompiled units the compiler read in the Release-equivalent link audit. Unit search paths and dependency loads do not imply that every function survives linking. The compiler trace and internal linker map contain no SynEdit objects or symbols. The Debug executable also lacks the TSynEdit symbols present in v38.70. The regular Debug and Release builds also compile from an empty output directory with only LCL listed as a required Lazarus package.

# Samba for Windows

Copyright (C) 2026 BobInJupiter for original human contributions only. Earlier rights remain with their owners.

Open index.html for the license texts and redistribution instructions.


Fritz Dahlke created Samba Canasta in 2012. BobInJupiter, in collaboration with ChatGPT (OpenAI), modified the Windows version through December 30, 2026. The program is distributed under GNU GPL version 3 without warranty. See GPL-3.0.txt. Keep the matching Samba source package available alongside the Windows package. The corresponding source includes the installer code and build scripts. See the top-level instructions in each ZIP.

For exact shipped DLL fingerprints and linked Pascal source versions, see [SDL and linked Pascal components](Linked-Components.md).

## Included libraries

All six Win32 DLLs are unmodified. The paths below are relative to Licenses/ThirdParty. Preserve this directory when copying Samba.

* SDL.dll comes from SDL 1.2.15. See README-SDL.txt and LGPL-2.1.txt. The complete upstream source archive SDL-1.2.15.tar.gz is included here. Extract it separately and see VisualC.html for Windows build instructions. Samba loads this library dynamically. With Samba closed, the user may replace SDL.dll beside samba.exe with a compatible 32-bit build. Modification for personal use and reverse engineering for debugging those modifications are permitted.
* SDL_image.dll comes from SDL_image 1.2.12. See SDL_image-README.txt for its zlib license.
* libjpeg-8.dll, libpng15-15.dll and zlib1.dll come from the same SDL_image release. See LICENSE.jpeg.txt, LICENSE.png.txt and LICENSE.zlib.txt respectively.
* SDL_mixer.dll comes from SDL_mixer 1.2.12. See SDL_mixer-README.txt for its zlib license.

This software is based in part on the work of the Independent JPEG Group.

## Upstream files

- https://www.libsdl.org/release/SDL-1.2.15-win32.zip
- https://www.libsdl.org/release/SDL-1.2.15.tar.gz
- https://www.libsdl.org/projects/SDL_image/release/SDL_image-1.2.12-win32.zip
- https://www.libsdl.org/projects/SDL_mixer/release/SDL_mixer-1.2.12-win32.zip

Artwork update, December 24, 2026. The King, Queen and Jack portrait panels (pics/5.png through 16.png) and frownEmogi.png use new illustrations generated with OpenAI image generation for Samba. The court portrait panels are retained as exact crops in v38.72. The surrounding card faces, corner ranks and suit markings were redrawn for this edition. The application icon and logo use new artwork generated with OpenAI image generation on December 27, 2026. The four guide screenshots were rendered from saved hands using v39.0.

The upright and rotated Joker (pics/53.png and pics/53a.png) retain the court jester illustration generated with OpenAI image generation for Samba on December 27, 2026. The vertical Joker legends were redrawn in v38.72.
December 27, 2026. The fifteen replacement game effects and the player victory variation use original audio generated with OpenAI Sound for Samba. The five short interface cues were replaced with reproducible synthesized cues in v38.73, along with the two PC Meld aliases.

## Artwork and sound inventory

The original project is https://sourceforge.net/projects/sambacanasta/ by Fritz Dahlke. The comparison below uses sambacanasta-source-0.9-8.tar.bz2. The project lists GPL version 3. The three backs, crowns, red three symbols and placement frame were drawn for this edition. The green felt uses OpenAI image generation.

Since v38.61 Stage 2, pics/49a.png through pics/52a.png are exact 90-degree clockwise rotations of the upright twos in this edition. The source package includes Scripts/RotatedTwos.ps1 to reproduce and verify them.

Since v38.62 Stage 1, the Meld button is drawn in code and both black threes use their upright faces, including in older saves.

The Samba bitmap sheets are generated from unmodified Liberation Sans Regular 2.1.5. See [SIL Open Font License 1.1](ThirdParty/OFL-Liberation.txt) and the [upstream release](https://github.com/liberationfonts/liberation-fonts/releases/tag/2.1.5). The Source ZIP includes the original TTF and atlas generator. Samba does not need an installed font. The standard deck uses original pip shapes and layout with Liberation Sans rank glyphs. Stage 2 distinguishes the pointed spade from the round-topped club and lengthens their narrow stems. Stage 3 gives the small black corner marks their own shapes, using an open three-lobed club and a solid pointed spade. The Source ZIP includes CardFaces.ps1 and the cropped court and Joker portrait inputs used to reproduce the deck.

The five synthesized interface cues are arrange_hand.wav, group_locked.wav, group_miss.wav, group_select.wav and group_unlocked.wav. PC Meld on and off are byte-identical copies of group lock and unlock respectively. The matching Source ZIP includes Scripts/Generate-Interface-Cues.py, the deterministic synthesis inputs for these seven WAVs. The replacement generator does not load or copy sound samples.

The Source ZIP contains the editable runtime bitmap and audio files, icon, HTML and Pascal form resources. The following SHA-256 list identifies the distributed media and their upstream matches.

- Documentation/images/finish.png  7472cadc5fdad785cb3c7f88f8b85f7044f5102f4eca90e3751ed8e83f02207e
- Documentation/images/frozen.png  ad61ab0956cead3747e33f740b996781b5b87d2827d26b1aa796e52bdc1b269b
- Documentation/images/opening.png  3ff8a27997eac05c1362916af3adc3d334864fde457337987ae24a72142b75fe
- Documentation/images/score.png  e55708dc34b1dff2ae62f2737bdb9db68de6b7f513ae95ed7a06ae05f1024775
- pics/1.png  ec5373b18688c1a3d59b1b3cf95dcc7a2fc2f5477b8c4dfe396ebc54d49630c9
- pics/10.png  0cc83a0f4092ced3248685c3fbcc4eb8716f137ece065642d8fabbef0b1cb046
- pics/11.png  1f1e1d25b7b8888d44beb8d75a0c66aa5ff051370f172f852dd0bc30ff90e0bd
- pics/12.png  54f76cf2d4ce4af675f64628a97b1faff103258f588051883a0fa165f0b83d0f
- pics/13.png  01a747aa59dba03c4f6b6f441118c39351c14220d7493b6d732f0c432451633a
- pics/14.png  d3625b224563b440648ee9b271ff075d8bfe6d6ef250312ddcea2b4188274053
- pics/15.png  6d5e16bb374d5ab4c8dce8484918b30eb225ec8f9f0550ebfb4ac76015344885
- pics/16.png  96011bf853fa1c3902a7314a514b213d00532d53f7939524063aa0ec64438fd0
- pics/17.png  accc6690291c9be5c6a855afce67405c29aaca7217bf1ebdcdfb7b6f991608c4
- pics/18.png  a2d6b2b2568846cfe2937de30719668f4db346e50a4c7675a2b5c9489d26a4be
- pics/19.png  bf24a59b01c531f849fc3c50c7a46e0a6a82106e5b44e9bf16d318f2a5263207
- pics/2.png  93bfbce73dc8fe67e668dbf0caae3e081b2a7dc6c7de4823e98c95c4d181400a
- pics/20.png  f5817416fd60360bdb20b26a27646c010f482a478706b46174b48eadd1819c99
- pics/21.png  cd69decb81005dcd120e0e8b858989e196d86585c006f14cdd23dc96f7738e13
- pics/22.png  f2534d2f4e97773a6d9afebb1a0b2042c8cb943641778a5d00f57b6f7df3f4fc
- pics/23.png  e8fbae1e512636a18d0abe32c429184baaae303d168523afc3bc2148249e2aa7
- pics/24.png  cc9a18b2773ac7650aadd04e08267799085fb812eb3e7922bf5886d37e06d5a3
- pics/25.png  e159daec74d4ee9617045fa154a5801ad7e68ec178e187e0efe63c264fc91ee7
- pics/26.png  0a821c3b146e3a9d8549c850fbc69246f99d03a5a5369e23153ab8411b71de84
- pics/27.png  cbe1992ef7c9c9f67f68a736ef7484a2fbd0ae7ced387ec0690d9f57b9b9e68e
- pics/28.png  9079145e7aac4a72e14db2a37c7db24655d8388d9bc524337fed9d8fae5c177f
- pics/29.png  21643245eb6cb67866f2fe38e8a0f6f1d7d7a29cbfea0e7ab7511d22dc220def
- pics/3.png  3f160821eb8994fbab152db6b5a9af5253b0039e1e899bed242482f544858e2f
- pics/30.png  0a9182176ed08a3d9917d7b2e9f9b05b3b294db2ec955500b10074315d573bbe
- pics/31.png  96ddcb1900e1cc26cc05a97e5bacb6d3ea7f2f0196da1c697447d9213e73f00c
- pics/32.png  69c806d6afc48143e8df44754849e9f2ade65795924fff22fb25102e21cf5808
- pics/33.png  1ecbb98d295075e9b7ae5fa7c3df9a9c6106fdd1349fc6c363c2d9df4c8933fb
- pics/34.png  76892ca808b85688e9cbb0ce939144ddf53698b6181e2f5f37c4ffd3f1cccae2
- pics/35.png  cc2183721c5e31a4d08caac9c17b1253122bef924d78d71939d27b44c32689c8
- pics/36.png  91d94e11c87d4e09e56a27755d93f62c4c648940635a11cdc49cd9f236fc20fb
- pics/37.png  b9da701c8ef3c7859ddddabbe1ff1b4df3a058dd1ca3681863001af35a299f1b
- pics/38.png  a9576413bd0ae8ac0a86ff30e8e5ed375d51e1146e049651940198aab942067c
- pics/39.png  d8d8f316d631dd9112813bc7d3602b8a7cdfb83bc9053d0f1c09244020bd34a6
- pics/4.png  02914fe54576c8ef54f929df84f941b1ee5b7476d6ea67acc8400d3dc64af5d5
- pics/40.png  555f9af16d0c8ef60b35cf81073c60fe7180032643c00360e761c79c76ca5b2d
- pics/41.png  ea353a6380ed77ffc0dc5f9cf7e3279ab3f29156f78b64c1487afe7db947fee3
- pics/42.png  91c688b3e82cb342824b0979d9e1a6937952d76e943364136ee5a6209f9214e6
- pics/43.png  0e061bef935231c5e33011b0043a477fe2b24a125836b3636301d1d2bb882a10
- pics/44.png  60b5fcb501809fab14139db90664ab65af4fcc7a72e8263ee2ccd74c16d03c9b
- pics/45.png  aa141bbf8add34ec6220180f196dafbc1ba245c6ca6cca673b1b29c690c341d8
- pics/46.png  3812b34a1e963ff71f35fc7d1fd5090b3b30fdd7e881e9922e5f1c5982b150ff
- pics/47.png  cd074a26c692060f38cee0e3331342a09e5b11dfd0e2e5218b8530301d300d55
- pics/48.png  0adff25b8e189562ca14e96748e08eeec0eeb066b2a0bd272eb033788677d7c0
- pics/49.png  2051c0542ac223a9ec176bd558ce6834e898c28c20a326c267c77d42d976d0d4
- pics/49a.png  0e1e846e0770c248dc3a94d84efe0357a5574086513dbd3ee4546383830b944f
- pics/5.png  f7a6a0307c6414731424d7d0d46ed9e1e61029b595c1ab15d9d5c042398f84cf
- pics/50.png  fcba515342ecad429a66b463130c1f7fccae00ac0784fdf41d890dc2b6896963
- pics/50a.png  47b50659b0e6e1027545dd954cfa030bd6ee294c38f6b5b1193dcdd9586194e9
- pics/51.png  4faf4ba434d462cf30e767b09c0299b16f481a512bb8df28c1ee659154565ff9
- pics/51a.png  ed6e7d10845249b7f4b5fa0f3dfdb39f908e429d6f4b15abbc7cbde6981fefb3
- pics/52.png  e6edd1a8ab72391b538a76292dde344ad241740b1da01ac414747d5246b3ed2f
- pics/52a.png  19622c0a1bcc16ad4e7ebc1bb7d061f943219ae754bd54b69dd3423e34935e52
- pics/53.png  e96b8cc7a163a152f761713e86fc3f08488ac02e026cb9d5f126f7a4f4dd464b
- pics/53a.png  30398ea1c06abc00d482e0eaf205b60ba4fc8e86a355aaccb00726f739d970d5
- pics/6.png  a4d277492f37d3af5695a7623a7f041aebc3e4edad43613ee0585c76c0f967e1
- pics/7.png  9f1aa9e9c70acb61e9ec4547133407917255c3570ea01245730101b7a8fcd476
- pics/8.png  5ca6dfaac7a9e5ca4a1184eae7ac6237db157bf32de45719308b6c74e7f4401a
- pics/9.png  0f8c5d3f4af2c3bdab4ab5fad72121e3fe18368fb52e5d8aa7385d27831b7246
- pics/b3fv.png  c5267f4ac2bf04cd4890a56baa2aa9bf3a2f774ae5082e2649b7e96bc4998762
- pics/placement.png  68b1166c873445784b46b193577ed8097a3144f07ae44b561d802c66fc0cc3d6
- pics/b1fv.png  3af05a04e55c32833194506085b95fdb5e19e52ff59f845aa22d009383a0c0ee
- pics/b2fv.png  6fd9d157377219929ea4c13ceb45a56fd369236cef359a0c375fe2bef836df8a
- pics/Ce.png  8e6b29728a4432107b4b057e042a18baf8c1dff34069ea702ef3be47069af5fc
- pics/cloth.jpg  1b1c2415575c96fb25b007bacfc6d455925de10030b3a49c496c1a23bd86916c
- pics/Cu.png  ed04534b4c0d49ee11bb57fe08d7db45085bf4a45992760f1e392acf8ae00d48
- pics/diamond.png  594260b42a33a6a5638f6f922565578400955be6b3cf5fe627ec9b3a5d459eae
- pics/frownEmogi.png  5a0a9af3215052daa0985e0c62350bae8301b23da40cb9ef1923439ef5d716e3
- pics/heart.png  d4d29545fc5dc2de5e637bac8d206d67b29cc6f7d8c16c18f2fcec7cc7fd6a9a
- pics/three.png  aa82bc3250831a89eac996a6d736db17b6ef8fea8e2945eba9652c6d54cad505
- Samba.png  51b245bdf273db57e14bb71abd658bc76ffb221228ac125ce7b8f5d588dd4175  
- sounds/arrange_hand.wav  123c5a3e5c7e01c07c1f7735be2e05a28636368cba47896b018a542861e92335  
- sounds/asscanasta.wav  77d2f5abf07f940d98fe1e582cbd5f8bda9aa470a05fa77c2f4a2192005e775a  
- sounds/ausmachen.wav  8fbb74b6532e9146cc01bb37c0bc83fb5be2a6fbaad0550a779bce324bac4b5d  
- sounds/button2.wav  2ed1cc578447454202823d1a7c77462ba74f1dffc5f3734e8c348a0d8560579b  
- sounds/canasta-echt.wav  553e344dba2acaaa13802ea00b6908905641d8b3119913acf9621a11254c2cea  
- sounds/canasta-unecht.wav  38c34b53d745356b421e6f1a3d46384140038cf1f71325ea84d65a276b258712  
- sounds/click1.wav  fba476a642b24658277a414b8c445e4ae5c92d6390f3f23e79d8e6ba4d03042a  
- sounds/error_f.wav  127d5f2ce8d522b79abd471b9bf1fb250062317cbd6873304e4109385834b688  
- sounds/fanfare.wav  82985500283a1041ad3cbb2449458911e777b9f2897ed3f8bf99352997c352c7  
- sounds/group_locked.wav  3690ba651c5d49640441f128773e6181a6ce7344952dcb0a7c558d499a901aba  
- sounds/group_miss.wav  9384ff766d60d707fe1250245aa2702a9b5df057fef276124973b36a6db6abb2  
- sounds/group_select.wav  5c9d9e83b8145e03dcc8d7879e9c7cee1ed27188e48e36b263ec99b8bc8e790e  
- sounds/group_unlocked.wav  25c9efac4ea0917bbc05ebe2def0fcf87c8a4e55e6808f0711507be350acc500  
- sounds/jokercanasta.wav  2e9fbe9ce0ee12a2ddeaf25938b137ce44bb070e35db8f47046c9cd94c8c7310  
- sounds/kling.wav  899625a4ef158e3791c6804ca21d20a56b0ce738cea465c5e8f6e42d4d021de0  
- sounds/packen.wav  de0b583d9070e19b42e98a8f3ba853786e9127d29bcf0c61b06b3b4e51f819e3  
- sounds/pc_meld_off.wav  25c9efac4ea0917bbc05ebe2def0fcf87c8a4e55e6808f0711507be350acc500  
- sounds/pc_meld_on.wav  3690ba651c5d49640441f128773e6181a6ce7344952dcb0a7c558d499a901aba  
- sounds/playerwin.wav  f0655b10c067e63446286139a0e843584edb31f4815d4dce837c7e9e8774bb3a  
- sounds/replenish.wav  02625448a2ac32d0842f586f8ac0783efa6c742ba99df881833d375910bda87f  
- sounds/rote3.wav  d1140d4b9e80aebde153317b3b4df3833c48b70d31be6f4dae48634a6cfbfc31  
- sounds/sambacanasta.wav  3444c07f0ab9a93c441901c8748f4a8b46fb0169d8bb62a4e8909072d668793d  
- sounds/zweiercanasta.wav  00b6c1e809928224d950efa39e947f694dd3966107a04ba4d945ceb27487fdc3  
- pics/samba-font-small-dark.png  89a4ca731d5836e2a8d41752b0b364d983ad721cd6f65bfa29b65a0bc2f067c9
- pics/samba-font-small.png  c06c96f0c31445ee91c6f30a2fd7e45788efdd335baa690c2d610e21ec5f03a5
- pics/samba-font.png  3cd146147c108264bfc583b1f640d6c2f8b1923ec3b07fadbf449349c2866525

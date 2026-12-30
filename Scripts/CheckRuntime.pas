program CheckRuntime;
{$mode objfpc}{$H+}
uses Windows,SysUtils;
type
  TLoadImage=function(fileName:PChar):Pointer;cdecl;
  TFree=procedure(p:Pointer);cdecl;
  TInit=function(flags:Cardinal):Integer;cdecl;
  TOpen=function(freq:Integer;fmt:Word;channels,chunk:Integer):Integer;cdecl;
  TClose=procedure;cdecl;
  TRW=function(fileName,mode:PChar):Pointer;cdecl;
  TWav=function(src:Pointer;release:Integer):Pointer;cdecl;
var core,image,mixer:THandle; loadImage:TLoadImage; freeImage,freeChunk:TFree;
    init:TInit; openAudio:TOpen; closeAudio,quit:TClose; rw:TRW; wav:TWav;
    art,sounds:Integer;
function LibraryInPackage(const fileName:string):THandle;
var actual:array[0..2047] of char;
begin
  Result:=LoadLibrary(PChar(ExpandFileName(fileName)));
  if Result=0 then RaiseLastOSError;
  GetModuleFileName(Result,actual,Length(actual));
  if not SameText(StrPas(actual),ExpandFileName(fileName)) then raise Exception.Create(fileName);
end;
function Entry(h:THandle;const sym:string):Pointer;
begin
  Result:=GetProcAddress(h,PChar(sym));
  if Result=nil then raise Exception.Create('Missing '+sym);
end;
procedure CheckImage(const fileName:string);
var p:Pointer;
begin
  p:=loadImage(PChar(fileName));
  if p=nil then raise Exception.Create('Image decode failed '+fileName);
  freeImage(p); Inc(art);
end;

procedure CheckFiles(const folder:string; audio:Boolean);
var sr:TSearchRec; p:Pointer; fileName:string;
begin
  if FindFirst(folder+'*',faAnyFile,sr)<>0 then raise Exception.Create(folder);
  try
    repeat
      if (sr.Attr and faDirectory)<>0 then Continue;
      fileName:=folder+sr.Name;
      if audio then begin
        p:=wav(rw(PChar(fileName),'rb'),1);
        if p=nil then raise Exception.Create('WAV decode failed '+fileName);
        freeChunk(p); Inc(sounds);
      end else CheckImage(fileName);
    until FindNext(sr)<>0;
  finally FindClose(sr); end;
end;
begin
  core:=LibraryInPackage('SDL.dll');
  image:=LibraryInPackage('SDL_image.dll');
  mixer:=LibraryInPackage('SDL_mixer.dll');
  init:=TInit(Entry(core,'SDL_Init'));
  quit:=TClose(Entry(core,'SDL_Quit'));
  rw:=TRW(Entry(core,'SDL_RWFromFile'));
  freeImage:=TFree(Entry(core,'SDL_FreeSurface'));
  loadImage:=TLoadImage(Entry(image,'IMG_Load'));
  openAudio:=TOpen(Entry(mixer,'Mix_OpenAudio'));
  closeAudio:=TClose(Entry(mixer,'Mix_CloseAudio'));
  wav:=TWav(Entry(mixer,'Mix_LoadWAV_RW'));
  freeChunk:=TFree(Entry(mixer,'Mix_FreeChunk'));
  if init($10)<>0 then raise Exception.Create('SDL dummy audio init');
  try
    CheckFiles('pics\',False);
    if art<>72 then raise Exception.Create('Game image count');
    CheckImage('Samba.png');
    CheckFiles('Documentation\images\',False);
    if LibraryInPackage('libjpeg-8.dll')=0 then RaiseLastOSError;
    if LibraryInPackage('libpng15-15.dll')=0 then RaiseLastOSError;
    if LibraryInPackage('zlib1.dll')=0 then RaiseLastOSError;
    if openAudio(22050,$8010,2,1024)<>0 then raise Exception.Create('Mixer open');
    try CheckFiles('sounds\',True); finally closeAudio; end;
    if (art<>77) or (sounds<>23) or (GetModuleHandle('smpeg.dll')<>0)
       or (GetModuleHandle('libtiff-5.dll')<>0) or (GetModuleHandle('libwebp-2.dll')<>0)
       or (GetModuleHandle('libmikmod-2.dll')<>0) or (GetModuleHandle('libFLAC-8.dll')<>0)
       or (GetModuleHandle('libogg-0.dll')<>0) or (GetModuleHandle('libvorbis-0.dll')<>0)
       or (GetModuleHandle('libvorbisfile-3.dll')<>0) then
      raise Exception.Create('Unexpected resource count or optional codec dependency');
    WriteLn('PASS local SDL libraries, ',art,' images and ',sounds,' WAV files decoded without playback');
  finally quit; end;
end.
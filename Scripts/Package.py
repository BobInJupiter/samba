"""Build Samba distribution kits from explicit file lists. Python 3 standard library."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from xml.etree import ElementTree as ET
from hashlib import sha256
import re, struct, tempfile, sys, subprocess, os, shutil
project=Path(__file__).resolve().parents[1]
scripts=project/'Scripts'
runtime=project/'$Samba'
out=project/'Releases'
out.mkdir(exist_ok=True)
work=Path(tempfile.mkdtemp(prefix='Package-',dir=project/'Build'))
def check(condition, message):
    if not condition: raise RuntimeError(message)
def files(name):
    lines=(scripts/name).read_text(encoding='utf-8-sig').splitlines()
    check(len(set(s.lower() for s in lines))==len(lines),'Duplicate file name')
    for s in lines:
        check(re.fullmatch(r'[\w./-]+',s) and not Path(s).is_absolute() and '..' not in Path(s).parts,s)
    return lines
tree=ET.parse(project/'Source/samba.lpi')
opts=tree.find('ProjectOptions')
major,minor,stage=[int(opts.find('VersionInfo/'+key).get('Value')) for key in ('MajorVersionNr','MinorVersionNr','RevisionNr')]
minor_text=f'{minor:02d}' if minor else '0'
show_stage=(major,minor)!=(39,0)
number=f'{major}.{minor_text}'
tag=f'v{number}-S{stage}' if show_stage else f'v{number}'
label=f'Version {number} Stage {stage}' if show_stage else f'Version {number}'
assets={s:(runtime/s).read_bytes() for s in files('runtime-files.txt')}
check(assets['Licenses/GPL-3.0.txt']==(project/'LICENSE').read_bytes(),'License mismatch')
required={'sdl.dll','sdl_image.dll','sdl_mixer.dll','libjpeg-8.dll','libpng15-15.dll','zlib1.dll'}
def check_runtime(folder):
    check({p.name.lower() for p in folder.rglob('*') if p.suffix.lower()=='.dll'}==required,'DLL inventory '+str(folder))
    check(len(list(folder.rglob('*.dll')))==6,'Unexpected duplicate DLL')
for folder in [runtime,project/'Build/Debug']:
    check_runtime(folder)
retired={'53.bmp','b1fh.png','b2fh.png','button.png','font1.png','frame.png','melden.png'}
images={s.split('/')[-1] for s in assets if s.startswith('pics/')}
retired.update(['45a.png', '46a.png', 'btnausmd.png', 'btnausme.png', 'btnmeldend.png', 'btnmeldene.png', 'buttonPC.png'])
retired.update(['font2.png', 'font2small.png', 'font2blacksmall.png'])
retired.update(['red3.png', 'shAusl2.png', 'stapelpaket.png'])
check(len(images)==72 and not images.intersection(retired),'Incorrect graphics inventory')
for name,size in [('53.png',(77,120)),('53a.png',(120,77))]:
    check(struct.unpack_from('>II',assets['pics/'+name],16)==size,'Joker size '+name)
source_text='\n'.join(f.read_text('latin1') for f in (project/'Source').iterdir() if f.suffix.lower() in ('.pas','.inc','.lfm','.lpr'))
check(b'SynEdit' not in (project/'Source/samba.lpi').read_bytes() and
      not re.search(r'\bSynEdit\b',source_text,re.I),'Unexpected SynEdit source or package dependency')
for name in retired:
    check(name.lower() not in source_text.lower(),'Removed graphic referenced '+name)
for name in images:
    check(re.search(r"['/]"+re.escape(name)+r"'",source_text,re.I),'Unexpected asset '+name)
print('PASS 72 active graphics, upright and rotated Joker, twenty retired files excluded')
tp='Licenses/ThirdParty/'
for n in ['OFL-Liberation.txt','README-SDL.txt','LGPL-2.1.txt','SDL_image-README.txt','SDL_mixer-README.txt','LICENSE.jpeg.txt','LICENSE.png.txt','LICENSE.zlib.txt']:
    check(len(assets[tp+n])>300,'Missing license '+n)
sdl=assets[tp+'SDL-1.2.15.tar.gz']
check(sha256(sdl).hexdigest()=='d6d316a793e5e348155f0dd93b979798933fb98aa1edebcc108829d6474aad00','SDL source digest')
import io,tarfile
with tarfile.open(fileobj=io.BytesIO(sdl),mode='r:gz') as t:
    check(t.extractfile('SDL-1.2.15/COPYING').read()==assets[tp+'LGPL-2.1.txt'],'SDL license mismatch')
    check(t.getmember('SDL-1.2.15/src/SDL.c').size>0,'SDL source missing')
for doc in [assets['Licenses/README.md'],assets['Documentation/Samba.html'],(scripts/'Player.txt').read_bytes(),(scripts/'Developer.md').read_bytes()]:
    check(b'This software is based in part on the work of the Independent JPEG Group.' in doc,'JPEG acknowledgement')
print('PASS six runtime DLLs, library notices, JPEG acknowledgement and SDL 1.2.15 source')
guide=assets['Documentation/Samba.html'].decode('utf-8-sig')
check(label in guide,'Guide version')
check(not any(n.lower().endswith('.pdf') for n in assets),'Archived manual in runtime')
check('Fritz Dahlke' in guide and 'pdf' not in guide.lower(),'Guide credit or retired link')
check('samba.pdf' not in (project/'Source/unit1.pas').read_text('latin1').lower(),'Retired Help fallback')
for url in re.findall(r'(?:src|href)="([^"]+)"',guide):
    check(('id="'+url[1:]+'"' in guide) if url.startswith('#') else ('Documentation/'+url in assets),url)
def inspect(data):
    def word(p):return struct.unpack_from('<H',data,p)[0]
    def dword(p):return struct.unpack_from('<I',data,p)[0]
    pe=dword(60)
    check(data[pe:pe+4]==b'PE\0\0' and word(pe+4)==332 and word(pe+24)==267,'Expected Win32 x86')
    table=pe+24+word(pe+20)
    sections=list(range(table,table+40*word(pe+6),40))
    def offset(rva):
        for p in sections:
            delta=rva-dword(p+12)
            if 0<=delta<dword(p+16):return dword(p+20)+delta
        raise RuntimeError('Invalid PE address')
    imports=[]
    if dword(pe+128):
        off=offset(dword(pe+128))
        while dword(off+12):
            i=offset(dword(off+12))
            imports.append(data[i:data.index(b'\0',i)].decode().lower())
            off+=20
    return set(imports),[data[p:p+8].rstrip(b'\0') for p in sections],dword(pe+12)
system=set('kernel32 oleaut32 user32 advapi32 gdi32 version shell32 ole32 comctl32 shlwapi imm32 comdlg32 msvcrt wsock32 winmm'.split())
system={s+'.dll' for s in system}
def audit(folder):
    check_runtime(folder)
    paths=[folder/'samba.exe',*sorted(folder.glob('*.dll'))]
    present={p.name.lower() for p in paths}
    report=[]
    for p in paths:
        data=p.read_bytes()
        imports,sections,symbols=inspect(data)
        if p.suffix.lower()=='.exe':
            check(not symbols and not any(s.startswith(b'.debug') for s in sections),'Release symbols')
        missing=imports-system-present
        check(not missing,f'{p.name} missing {missing}')
        report.append(p.name+' -> '+', '.join(sorted(imports)))
    (work/'imports.txt').write_text('\n'.join(report))
    print('PASS Win32 imports',len(paths),'binaries')
def verify_content(name,data):
    for encoding in ['ascii','utf-16le']:
        for token in ['C:'+'/Users/','C:'+'\\Users\\',os.environ['COMPUTERNAME'],'/ho'+'me/','$Samba'+'_Dev_']:
            check(token.lower().encode(encoding) not in data.lower(),'Personal path or host in '+name)
    check(not name.lower().endswith(('.ini','.lps','.log','.bak','.json','.ppu','.o')),name)
def pack(kind,entries):
    top=f'Samba-{tag}-{kind}'
    archive=work/(top+'.zip')
    with ZipFile(archive,'w',compression=ZIP_DEFLATED,compresslevel=9) as z:
        for n,data in sorted(entries.items()):
            verify_content(n,data)
            z.writestr(top+'/'+n,data)
    with ZipFile(archive) as z:
        check(z.testzip() is None and len(z.namelist())==len(entries),'Archive integrity')
        z.extractall(work)
    extracted=work/top
    for n,data in entries.items():check((extracted/n).read_bytes()==data,n)
    print('PASS verified extraction',top,len(entries),'files')
    return extracted,archive
release=(runtime/'samba.exe').read_bytes()
debug=(project/'Build/Debug/samba.exe').read_bytes()
check(len(debug)>len(release) and b'.debug_info' in debug,'Debug symbols absent')
check(b'synedit.pas' not in debug.lower() and b'tsynedit' not in debug.lower(),
      'Unexpected SynEdit debug symbols')
component_notice=assets['Licenses/Linked-Components.md'].decode('utf-8')
for name in sorted(n for n in assets if n.endswith('.dll')):
    check(sha256(assets[name]).hexdigest() in component_notice,'Component record differs for '+name)
check(b'SynEdit' not in assets[tp+'Pascal-Unit-Trace.txt'],'Unexpected SynEdit unit in trace')
player={**assets,'samba.exe':release,'START-HERE.txt':(scripts/'Player.txt').read_bytes()}
source={'$Samba/'+k:v for k,v in assets.items()}
for name in files('source-files.txt'):
    source['Source/'+name]=(project/'Source'/name).read_bytes()
# Omit historical editor navigation and references to files outside the project.
units=opts.find('Units')
for item in list(units):
    if item.find('IsPartOfProject') is None: units.remove(item)
for i,item in enumerate(units):
    item.tag='Unit'+str(i)
    for child in list(item):
        if child.tag not in ('Filename','IsPartOfProject','ComponentName','HasResources','ResourceBaseClass','UnitName'):item.remove(child)
units.set('Count',str(len(units)))
for item in list(opts):
    if item.tag in ('JumpHistory','Bookmarks'):opts.remove(item)
source['Source/samba.lpi']=ET.tostring(tree.getroot(),encoding='utf-8',xml_declaration=True)
source['LICENSE']=(project/'LICENSE').read_bytes()
source['ReadMe.txt']=(project/'ReadMe.txt').read_bytes()
source['README.md']=(scripts/'Developer.md').read_bytes()
for s in ['Test-About.ps1','Test-IconBuild.ps1','Icon.ps1','Build-Both.ps1','Package.py','CheckRuntime.pas','runtime-files.txt','source-files.txt','Player.txt','Developer.md','Test-Package.ps1','Setup.cs','RotatedTwos.ps1','CardFaces.ps1','BitmapFonts.ps1','Generate-Interface-Cues.py','LiberationSans-Regular.ttf','TableArt.ps1','Felt.png']:
    source['Scripts/'+s]=(scripts/s).read_bytes()
for i in (*range(5,17),53):
    name=f'Scripts/Portraits/{i}.png'
    source[name]=(project/name).read_bytes()
def installer():
    build=work/'SetupBuild'
    build.mkdir()
    shutil.copyfile(project/'Source/samba.ico',build/'setup.ico')
    template=(scripts/'Setup.cs').read_text('utf-8-sig')
    entries=',\n'.join('"'+sha256(v).hexdigest().upper()+' '+k+'"' for k,v in player.items())
    (build/'Setup.generated.cs').write_text(template.replace('@VERSION@',f'{major}.{minor}.{stage}.0').replace('@FILES@',entries),encoding='utf8')
    compiler=Path(os.environ['SystemRoot'])/'Microsoft.NET/Framework/v4.0.30319/csc.exe'
    for target in ['Setup','Verify']:
        flags=['/target:winexe'] if target=='Setup' else ['/target:exe','/define:TEST']
        subprocess.run([str(compiler),'/nologo','/optimize+','/platform:x86','/win32icon:setup.ico','/out:'+target+'.exe',*flags,'Setup.generated.cs'],cwd=build,check=True)
    return (build/'Setup.exe').read_bytes()
player['Setup.exe']=installer()

run,zip1=pack('Windows-x86',player)
dev,zip2=pack('Source',source)
# Check the offline notices in each extracted package.
for folder in [run,dev/'$Samba']:
    base=folder/'Licenses'
    page=(base/'index.html').read_text(encoding='utf-8-sig')
    for text in ['2012 Fritz Dahlke','2026 BobInJupiter','without warranty','GPL-3.0.txt','LGPL-2.1.txt','Independent JPEG Group']:
        check(text in page,'Missing notice '+text)
    links=set(re.findall(r'href="([^"]+)"',page))
    check({k[9:] for k in assets if k.startswith('Licenses/') and k!='Licenses/index.html'}<=links,'Unlinked license')
    for link in links:
        if not link.startswith('https://'):check((base/link).is_file(),link)
for path in [run/'START-HERE.txt',dev/'README.md',dev/'ReadMe.txt',dev/'Scripts/Setup.cs',dev/'Source/unit1.pas',dev/'Source/samba.lpr']:
    check(b'Copyright (C) 2026 BobInJupiter' in path.read_bytes(),str(path))
print('PASS credits, license coverage and offline links in both packages')
subprocess.run([sys.executable,str(dev/'Scripts/Generate-Interface-Cues.py')],cwd=dev,check=True,timeout=30)
audit(run)
subprocess.run([str(run/'Setup.exe'),'/verify'],cwd=run,timeout=30,check=True)
for path,data in assets.items():
    if path.lower().endswith(('.png','.jpg','.wav')):
        check((path+'  '+sha256(data).hexdigest()).encode() in assets['Licenses/README.md'],'Update media inventory '+path)
test=work/'Installer test' 
shutil.copytree(run,test)
shutil.copyfile(work/'SetupBuild/Verify.exe',test/'Verify.exe')
subprocess.run([str(test/'Verify.exe')],cwd=test,check=True,timeout=150)
for doc in [player['START-HERE.txt'],source['README.md'],assets['Licenses/README.md']]:
    check(b'GPL' in doc and b'testing only' not in doc.lower() and b'test builds' not in doc.lower(),'Release notice')
check(zip2.name.encode() in player['START-HERE.txt'],'Missing matching source')
# Test the actual extracted runtime with no Lazarus or machine codec directories on PATH.
probe=run/'CheckRuntime.exe'
shutil.copyfile(project/'Build/CheckRuntime.exe',probe)
env=dict(os.environ,PATH=os.environ['SystemRoot']+r'\System32',SDL_AUDIODRIVER='dummy')
try:
    subprocess.run([str(probe)],cwd=run,env=env,check=True,timeout=60)
finally:
    probe.unlink()
(test/'START-HERE.txt').write_bytes(b'changed')
check(subprocess.run([str(test/'Setup.exe'),'/verify'],cwd=test,timeout=30).returncode==2,'Setup accepted altered data')
print('PASS actual Setup.exe intact and altered distributions, media inventory')
print('PASS reduced runtime with no optional codecs')
print('Rebuilding from extracted source')
subprocess.run([sys.argv[1],'-NoProfile','-File',str(dev/'Scripts/Build-Both.ps1')],cwd=dev,check=True,timeout=240)
print('PASS all ten icons in both rebuilt files')
audit(dev/'$Samba')
verify_content('rebuilt release',(dev/'$Samba/samba.exe').read_bytes())
manifest=[]
for archive in [zip1,zip2]:
    digest=sha256(archive.read_bytes()).hexdigest()
    shutil.copyfile(archive,out/archive.name)
    check(sha256((out/archive.name).read_bytes()).hexdigest()==digest,'Final digest')
    manifest.append(digest.upper()+'  '+archive.name)
(out/f'Samba-{tag}-SHA256.txt').write_text('\n'.join(manifest)+'\n',encoding='ascii')
print('PASS both packages',work)

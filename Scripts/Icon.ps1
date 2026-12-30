# Read the actual MAINICON group and follow each resource ID to its image.
if (-not ('SambaIconAudit' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class SambaIconAudit {
 [DllImport("kernel32.dll",CharSet=CharSet.Unicode)] static extern IntPtr LoadLibraryEx(string file,IntPtr zero,uint flags);
 [DllImport("kernel32.dll")] static extern bool FreeLibrary(IntPtr h);
 [DllImport("kernel32.dll",EntryPoint="FindResourceW",CharSet=CharSet.Unicode,ExactSpelling=true)] static extern IntPtr Group(IntPtr h,string name,IntPtr type);
 [DllImport("kernel32.dll",EntryPoint="FindResourceW",ExactSpelling=true)] static extern IntPtr Image(IntPtr h,IntPtr name,IntPtr type);
 [DllImport("kernel32.dll")] static extern int SizeofResource(IntPtr h,IntPtr r);
 [DllImport("kernel32.dll")] static extern IntPtr LoadResource(IntPtr h,IntPtr r);
 [DllImport("kernel32.dll")] static extern IntPtr LockResource(IntPtr r);
 static byte[] Read(IntPtr h,IntPtr r){
   if(r==IntPtr.Zero) throw new Exception("Missing Windows icon resource");
   byte[] b=new byte[SizeofResource(h,r)];
   IntPtr p=LockResource(LoadResource(h,r));
   if(p==IntPtr.Zero) throw new Exception("Cannot read Windows icon resource");
   Marshal.Copy(p,b,0,b.Length);return b;
 }
 public static void Verify(string file,byte[] ico){
   var h=LoadLibraryEx(file,IntPtr.Zero,2);
   if(h==IntPtr.Zero) throw new Exception("Cannot inspect "+file);
   try{
     var g=Read(h,Group(h,"MAINICON",(IntPtr)14));
     if(g.Length!=146 || BitConverter.ToUInt16(g,4)!=10 || BitConverter.ToUInt16(ico,4)!=10) throw new Exception("Expected ten icon sizes");
     int[] sizes={256,128,96,64,48,40,32,24,20,16};
     for(int i=0;i<10;i++){
       int a=6+i*16,b=6+i*14;
       if(ico[a]!=sizes[i]%256 || ico[a+1]!=ico[a]) throw new Exception("Unexpected icon dimensions");
       for(int j=0;j<12;j++) if(ico[a+j]!=g[b+j]) throw new Exception("Incorrect MAINICON entry "+i);
       var pixels=Read(h,Image(h,(IntPtr)BitConverter.ToUInt16(g,b+12),(IntPtr)3));
       int start=BitConverter.ToInt32(ico,a+12);
       if(pixels.Length!=BitConverter.ToInt32(ico,a+8)) throw new Exception("Incorrect icon length");
       for(int j=0;j<pixels.Length;j++) if(pixels[j]!=ico[start+j]) throw new Exception("Incorrect icon image "+i);
     }
   }finally{FreeLibrary(h);}
 }
}
'@
}
function Update-SambaIconResource([string]$ProjectRoot,[string]$Lazarus){
    $bin=Join-Path (Split-Path $Lazarus) 'fpc\3.2.2\bin\x86_64-win64'
    $tmp=Join-Path "$ProjectRoot\Build" ('icon-'+[guid]::NewGuid())
    [IO.Directory]::CreateDirectory($tmp)|Out-Null
    $src="$ProjectRoot\Source"
    # Allow concurrent readers. Retry exclusive locks before starting either build.
    for($i=0;;$i++){
        try{
            $stream=[IO.File]::Open("$src\samba.ico",'Open','Read','ReadWrite, Delete')
            try{
                $buf=[IO.MemoryStream]::new()
                $stream.CopyTo($buf)
                $bytes=$buf.ToArray()
            }finally{$stream.Dispose()}
            break
        }catch [IO.IOException]{
            if($i -ge 8){throw 'Cannot read samba.ico after retries. Close the file and rebuild.'}
            Write-Warning 'samba.ico busy. Retrying read.'
            Start-Sleep -Milliseconds 250
        }
    }
    if($bytes.Length -lt 166 -or [BitConverter]::ToUInt16($bytes,4) -ne 10){throw 'Invalid samba.ico'}
    [IO.File]::WriteAllBytes("$tmp\samba.ico",$bytes)
    Copy-Item -LiteralPath "$src\MainIcon.rc" -Destination $tmp
    Push-Location -LiteralPath $tmp
    try{
        & "$bin\i386-win32-windres.exe" "--preprocessor=$bin\cpp.exe" -J rc -O res -i MainIcon.rc -o MainIcon.res | Out-Host
        if($LASTEXITCODE){throw 'Icon resource compilation failed'}
        $dest="$src\MainIcon.res"
        if(!(Test-Path -LiteralPath $dest) -or (Get-FileHash -LiteralPath $dest).Hash -ne (Get-FileHash MainIcon.res).Hash){
            [IO.File]::Move("$tmp\MainIcon.res",$dest,$true)
        }
    }finally{Pop-Location}
    return ,$bytes
}

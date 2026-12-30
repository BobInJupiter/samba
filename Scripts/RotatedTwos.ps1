param([switch]$Generate)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$pics=Join-Path (Split-Path $PSScriptRoot) '$Samba\pics'
foreach($n in 49..52){
    $src=[Drawing.Bitmap]::new("$pics\$n.png")
    $file="$pics\$($n)a.png"
    try{
        if($src.Width -ne 77 -or $src.Height -ne 120){throw "Unexpected upright dimensions $n"}
        if($Generate){
            $copy=$src.Clone()
            try{
                $copy.RotateFlip([Drawing.RotateFlipType]::Rotate90FlipNone)
                $copy.Save($file,[Drawing.Imaging.ImageFormat]::Png)
            }finally{$copy.Dispose()}
        }
        $dst=[Drawing.Bitmap]::new($file)
        try{
            if($dst.Width -ne 120 -or $dst.Height -ne 77){throw "Unexpected rotated dimensions $n"}
            for($y=0;$y -lt 120;$y++){
                for($x=0;$x -lt 77;$x++){
                    if($src.GetPixel($x,$y).ToArgb() -ne $dst.GetPixel((119-$y),$x).ToArgb()){
                        throw "Rotation mismatch $n at $x,$y"
                    }
                }
            }
            "PASS $n clockwise 90 degrees, all 9240 pixels"
        }finally{$dst.Dispose()}
    }finally{$src.Dispose()}
}

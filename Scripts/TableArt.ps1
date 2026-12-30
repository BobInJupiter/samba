$ErrorActionPreference='Stop'
$dir=Join-Path (Split-Path $PSScriptRoot) ('Build\art-'+[guid]::NewGuid())
[IO.Directory]::CreateDirectory($dir)|Out-Null
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies 'System.Drawing.Common','System.Drawing.Primitives','System.Private.Windows.Core','System.Private.Windows.GdiPlus','System.Collections' -TypeDefinition @'
using System;
using System.IO;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Collections.Generic;
public class Preview67 {
 static string dir;
 static Bitmap b; static Graphics g;
 static Color C(string c){return ColorTranslator.FromHtml("#"+c);}
 static Brush B(string c){return new SolidBrush(C(c));}
 static Pen P(string c,float w=1){return new Pen(C(c),w);}
 static void start(int w,int h,int scale=1){
 b=new Bitmap(w*scale,h*scale);g=Graphics.FromImage(b);
 g.SmoothingMode=SmoothingMode.AntiAlias;g.InterpolationMode=InterpolationMode.HighQualityBicubic;g.TextRenderingHint=TextRenderingHint.AntiAliasGridFit;g.ScaleTransform(scale,scale);
 }
 static void save(string name){g.Dispose();b.Save(dir+name+".png",ImageFormat.Png);b.Dispose();}
 static GraphicsPath rr(float x,float y,float w,float h,float r){
 var p=new GraphicsPath();r*=2;p.AddArc(x,y,r,r,180,90);p.AddArc(x+w-r,y,r,r,270,90);p.AddArc(x+w-r,y+h-r,r,r,0,90);p.AddArc(x,y+h-r,r,r,90,90);p.CloseFigure();return p;}
 static PointF[] pts(params float[] a){var p=new PointF[a.Length/2];for(int i=0;i<p.Length;i++)p[i]=new PointF(a[2*i],a[2*i+1]);return p;}
 static void diamond(float x,float y,float r,string c){g.FillPolygon(B(c),pts(x,y-r*1.25f,x+r,y,x,y+r*1.25f,x-r,y));}
 static void heart(string c){var h=new GraphicsPath();h.AddBezier(0,6,-2,4,-9,-1,-5,-5);h.AddBezier(-5,-5,-2,-7,0,-4,0,-3);h.AddBezier(0,-3,0,-4,2,-7,5,-5);h.AddBezier(5,-5,9,-1,2,4,0,6);g.FillPath(B(c),h);}
 static void suit(int i,float x,float y,float size,string c){
 var q=g.Save();g.TranslateTransform(x,y);g.ScaleTransform(size,size);
 if(i==1)diamond(0,0,5,c);else if(i==2)heart(c);else{
 g.FillPolygon(B(c),pts(0,-1,3,6,-3,6));
 if(i==3){g.RotateTransform(180);g.TranslateTransform(0,1);g.ScaleTransform(.94f,.87f);heart(c);}
 else{g.FillEllipse(B(c),-3.3f,-6,6.6f,6.6f);foreach(float k in new[]{-3f,3f})g.FillEllipse(B(c),k-3,-2,6,6);}
 }g.Restore(q);}
 static void back(int idx,string baseC,string dark,string light){
 start(77,120,4);var cream="fff5d3";
 g.FillPath(B("fffdf4"),rr(.3f,.3f,76.4f,119.4f,5));g.DrawPath(P("b1b2ab",.55f),rr(.4f,.4f,76.2f,119.2f,5));
 g.FillPath(B(dark),rr(3,3,71,114,3));g.FillPath(B(baseC),rr(5,5,67,110,2));
 var clip=g.Save();g.SetClip(new RectangleF(6,6,65,108));
 for(int a=-12;a<13;a++){
  float x=38.5f+a*14;
  g.DrawLine(P(light,.52f),x-49,0,x+49,120);g.DrawLine(P(light,.52f),x+49,0,x-49,120);
  for(int m=-3;m<=3;m++){diamond(x,60+m*17.14f,1.1f,light);diamond(x+7,68.57f+m*17.14f,1,cream);}
 }g.Restore(clip);
 g.DrawPath(P(cream,.85f),rr(5,5,67,110,2));g.DrawPath(P(cream,.6f),rr(8,8,61,104,1));
 for(int i=0;i<2;i++){
 var q=g.Save();if(i==1){g.TranslateTransform(77,120);g.RotateTransform(180);}
 g.FillPolygon(B(dark),pts(6,6,28,6,6,28));g.DrawLine(P(cream,1),7,28,28,7);diamond(13,13,2.4f,cream);
 g.FillPolygon(B(dark),pts(71,6,49,6,71,28));g.DrawLine(P(cream,1),70,28,49,7);diamond(64,13,2.4f,cream);
 diamond(38.5f,22,4,dark);diamond(38.5f,22,2.2f,cream);g.Restore(q);}
 var med=pts(38.5f,28,66,60,38.5f,92,11,60);
 g.FillPolygon(B(dark),med);g.DrawPolygon(P(cream,1.3f),med);
 g.DrawPolygon(P(light,1),pts(38.5f,32,62,60,38.5f,88,15,60));
 g.FillEllipse(B(baseC),20,41.5f,37,37);g.DrawEllipse(P(cream,.8f),20,41.5f,37,37);
 suit(3,38.5f,49.2f,.88f,cream);suit(4,38.5f,70.4f,.87f,cream);suit(2,28,60,.82f,cream);suit(1,49,60,.91f,cream);diamond(38.5f,60,2,"ffdc87");save("back"+idx);}
 static void crown(int n,string hi,string mid,string dark){
 start(28,23,8);
 var path=pts(1.5f,6,7,11,7,4,11,9,14,2,17,9,21,4,21,11,26.5f,6,24,18,4,18);
 var br=new LinearGradientBrush(new Point(1,2),new Point(3,19),C(hi),C(mid));
 g.FillPolygon(br,path);g.DrawPolygon(P(dark,.85f),path);g.DrawLines(P(hi,.8f),pts(4,13,5,16,23,16,24,13));
 foreach(var v in pts(1.5f,6,7,4,14,2,21,4,26.5f,6)){g.FillEllipse(B(hi),v.X-1.35f,v.Y-1.35f,2.7f,2.7f);g.DrawEllipse(P(dark,.4f),v.X-1.35f,v.Y-1.35f,2.7f,2.7f);}
 g.FillPath(B(mid),rr(3.5f,17,21,4.7f,1.3f));g.DrawPath(P(dark,.7f),rr(3.5f,17,21,4.7f,1.3f));g.DrawLine(P(hi,1),4.5f,18,23.5f,18);
 diamond(14,12,3,hi);diamond(14,12,1.85f,n==1?"9f220d":"124c84");
 foreach(int i in new[]{8,20})diamond(i,13,1.15f,dark);save("crown"+n);}
 static void frame(int w,int h,string name){
 start(w,h,2);g.FillPath(new SolidBrush(Color.FromArgb(44,146,254,167)),rr(3,3,w-6,h-6,9));
 g.DrawPath(P("074731",5),rr(3,3,w-6,h-6,9));g.DrawPath(P("8ff0a3",2),rr(3,3,w-6,h-6,9));
 for(int i=0;i<4;i++){var t=g.Save();g.TranslateTransform(i%2==0?0:w,i<2?0:h);g.ScaleTransform(i%2==0?1:-1,i<2?1:-1);
 g.DrawLines(P("eaffe0",3),pts(3,21,3,11,5,6,11,3,21,3));g.Restore(t);}save(name);}
 static void symbol(int i,int w,int h,string name){
 start(w,h,8);if(i==0){
 var p=new GraphicsPath();p.AddBezier(1.9f,3.2f,2.8f,.8f,7.2f,1.3f,7.1f,3.9f);p.AddBezier(7.1f,3.9f,7,5.6f,5.8f,6,3.7f,6);p.AddBezier(3.7f,6,8.3f,5.8f,8.1f,10.6f,5.3f,11);p.AddBezier(5.3f,11,3.2f,11.4f,2.3f,10.7f,1.7f,9.4f);
 foreach(var pen in new[]{P("fff3de",3.2f),P("df0828",1.85f)}){pen.StartCap=LineCap.Round;pen.EndCap=LineCap.Round;pen.LineJoin=LineJoin.Round;g.DrawPath(pen,p);}
 }else{suit(i,w*.5f,h*.5f,i==1?1.42f:1.13f,"fff5d9");suit(i,w*.5f,h*.5f,i==1?1.2f:.96f,"df0828");}save(name);}
 public static void Run(string p){dir=p+@"\";
 back(1,"16499f","08245f","7094dc");back(2,"bd1832","7e0f25","fa7b79");back(3,"b5650b","73350b","f7b745");
 crown(1,"fff5a1","ffc22f","935003");crown(2,"ffffff","c4dae9","365370");
 frame(222,186,"wide");
 symbol(1,18,19,"diamond");symbol(2,17,14,"heart");symbol(0,9,13,"three");
}
}
'@
[IO.Directory]::CreateDirectory("$dir\original")|Out-Null
[Preview67]::Run("$dir\original")
$pic=(Split-Path $PSScriptRoot)+'\$Samba\pics'
foreach($line in 'back1 b1fv.png 77 120','back2 b2fv.png 77 120','back3 b3fv.png 77 120','wide placement.png 222 186','heart heart.png 17 14','diamond diamond.png 18 19','three three.png 9 13','crown1 Ce.png 28 23','crown2 Cu.png 28 23','Felt cloth.jpg 1920 1080'){
$a,$b,$x,$y=$line.Split(' ')
$from=if($a -eq 'Felt'){"$PSScriptRoot\Felt.png"}else{"$dir\original\$a.png"}
$im=[Drawing.Image]::FromFile($from)
$o=[Drawing.Bitmap]::new([int]$x,[int]$y);$g=[Drawing.Graphics]::FromImage($o);$g.InterpolationMode='HighQualityBicubic';$g.PixelOffsetMode='Half'
if($a -eq 'Felt'){$g.DrawImage($im,0,-100,1920,1280);$o.Save("$dir\$b",[Drawing.Imaging.ImageFormat]::Jpeg)}else{$g.DrawImage($im,0,0,[int]$x,[int]$y);$o.Save("$dir\$b",[Drawing.Imaging.ImageFormat]::Png)}
$g.Dispose();$im.Dispose();$o.Dispose()
if((Get-FileHash -LiteralPath "$dir\$b").Hash -ne (Get-FileHash -LiteralPath "$pic\$b").Hash){throw $b}
"PASS $b"
}
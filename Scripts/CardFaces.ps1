param([switch]$Generate)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies 'System.Drawing.Common','System.Drawing.Primitives','System.Private.Windows.Core','System.Private.Windows.GdiPlus','System.Collections' -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.IO;

public static class SambaDeck
{
    const int Width = 77;
    const int Height = 120;
    static readonly string[] Ranks = { "A","K","Q","J","10","9","8","7","6","5","4","3","2" };
    static readonly Color Ink = Color.FromArgb(24,31,35);
    static readonly Color Red = Color.FromArgb(172,18,49);
    static readonly Color Edge = Color.FromArgb(150,157,150);

    static GraphicsPath Heart()
    {
        var p = new GraphicsPath();
        p.AddBezier(0,6,-2,4,-9,-1,-5,-5);
        p.AddBezier(-5,-5,-2,-7,0,-4,0,-3);
        p.AddBezier(0,-3,0,-4,2,-7,5,-5);
        p.AddBezier(5,-5,9,-1,2,4,0,6);
        p.CloseFigure();
        return p;
    }

    static void Pip(Graphics g, int suit, float x, float y, float size, Brush ink)
    {
        GraphicsState state = g.Save();
        g.TranslateTransform(x,y);
        g.ScaleTransform(size,size);
        if (suit == 3)
        {
            g.FillPolygon(ink,new[] {new PointF(0,-7),new PointF(5,0),new PointF(0,7),new PointF(-5,0)});
        }
        else if (suit == 2)
        {
            using (GraphicsPath heart = Heart()) g.FillPath(ink,heart);
        }
        else
        {
            // A narrow stem extends below the lobes or blade.
            g.FillPolygon(ink,new[] {
                new PointF(-0.95f,1),new PointF(0.95f,1),
                new PointF(1.0f,6.4f),new PointF(1.65f,8.1f),
                new PointF(-1.65f,8.1f),new PointF(-1.0f,6.4f)
            });
            if (suit == 1)
            {
                using (var blade = new GraphicsPath())
                {
                    blade.AddBezier(0,-8.6f,-1.2f,-5.6f,-5.65f,-2.5f,-5.65f,0.95f);
                    blade.AddBezier(-5.65f,0.95f,-5.65f,4.3f,-1.5f,5.35f,0,2.75f);
                    blade.AddBezier(0,2.75f,1.5f,5.35f,5.65f,4.3f,5.65f,0.95f);
                    blade.AddBezier(5.65f,0.95f,5.65f,-2.5f,1.2f,-5.6f,0,-8.6f);
                    blade.CloseFigure();
                    g.FillPath(ink,blade);
                }
            }
            else
            {
                g.FillEllipse(ink,-2.85f,-7.7f,5.7f,5.7f);
                g.FillEllipse(ink,-5.7f,-2.1f,5.8f,5.8f);
                g.FillEllipse(ink,-0.1f,-2.1f,5.8f,5.8f);
                g.FillEllipse(ink,-1.8f,-3.5f,3.6f,6.2f);
            }
        }
        g.Restore(state);
    }

    // Small indices use optical shapes with more open negative space than the large pips.
    static void IndexPip(Graphics g,int suit,float x,float y,float size,Brush ink)
    {
        if (suit >= 2)
        {
            Pip(g,suit,x,y,size,ink);
            return;
        }
        GraphicsState state = g.Save();
        g.TranslateTransform(x,y);
        g.ScaleTransform(size,size);
        if (suit == 0)
        {
            // Keep clear gaps between the three round lobes, even at native card size.
            g.FillEllipse(ink,-2.9f,-8.0f,5.8f,5.8f);
            g.FillEllipse(ink,-7.0f,-1.8f,5.7f,5.7f);
            g.FillEllipse(ink,1.3f,-1.8f,5.7f,5.7f);
            g.FillRectangle(ink,-0.9f,-3.1f,1.8f,10.3f);
            g.FillRectangle(ink,-2.2f,0.5f,4.4f,1.6f);
            g.FillRectangle(ink,-1.5f,6.9f,3,1.1f);
        }
        else
        {
            // A wide, solid blade gives a flat silhouette alongside the open club.
            using (var blade = new GraphicsPath())
            {
                blade.AddLine(0,-8.8f,-6.4f,0.6f);
                blade.AddBezier(-6.4f,0.6f,-7,4.7f,-2.8f,5.1f,0,2.5f);
                blade.AddBezier(0,2.5f,2.8f,5.1f,7,4.7f,6.4f,0.6f);
                blade.AddLine(6.4f,0.6f,0,-8.8f);
                blade.CloseFigure();
                g.FillPath(ink,blade);
            }
            g.FillRectangle(ink,-0.95f,2.1f,1.9f,5.9f);
        }
        g.Restore(state);
    }

    static void Pair(Graphics g,int suit,float y,float size,Brush ink)
    {
        Pip(g,suit,25,y,size,ink);
        Pip(g,suit,52,y,size,ink);
    }

    static void Pips(Graphics g,int suit,int count,Brush ink)
    {
        if (count <= 3)
        {
            if (count != 2) Pip(g,suit,38.5f,75,count == 1 ? 2.4f : 1.22f,ink);
            if (count > 1)
            {
                Pip(g,suit,38.5f,46,1.22f,ink);
                Pip(g,suit,38.5f,104,1.22f,ink);
            }
            return;
        }

        Pair(g,suit,44,1,ink);
        Pair(g,suit,106,1,ink);
        if (count == 5) Pip(g,suit,38.5f,75,1,ink);
        if (count >= 6 && count <= 8) Pair(g,suit,75,1,ink);
        if (count == 7 || count == 8) Pip(g,suit,38.5f,59.5f,1,ink);
        if (count == 8) Pip(g,suit,38.5f,90.5f,1,ink);
        if (count >= 9)
        {
            Pair(g,suit,65,1,ink);
            Pair(g,suit,85,1,ink);
            if (count == 9) Pip(g,suit,38.5f,75,1,ink);
            else
            {
                Pip(g,suit,38.5f,54.5f,1,ink);
                Pip(g,suit,38.5f,95.5f,1,ink);
            }
        }
    }

    static void Portrait(Bitmap face,string input,int x,int y,int width,int height)
    {
        using (var image = new Bitmap(input))
        {
            if (image.Width != width || image.Height != height) throw new InvalidDataException(input);
            for (int row=0; row<height; row++)
                for (int col=0; col<width; col++)
                    face.SetPixel(x+col,y+row,image.GetPixel(col,row));
        }
    }

    static Bitmap Face(int index,string portraits,Font rankFont,Font jokerFont,StringFormat format)
    {
        var face = new Bitmap(Width,Height,PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(face))
        using (var border = new Pen(Edge))
        {
            g.Clear(Color.White);
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.DrawRectangle(border,0,0,Width-1,Height-1);
            if (index == 53)
            {
                using (var badge = new SolidBrush(Red))
                {
                    const string letters = "JOKER";
                    GraphicsState state = g.Save();
                    for (int corner=0; corner<2; corner++)
                    {
                        if (corner == 1)
                        {
                            g.TranslateTransform(Width,Height);
                            g.RotateTransform(180);
                        }
                        for (int i=0;i<letters.Length;i++)
                            g.DrawString(letters[i].ToString(),jokerFont,badge,2,4+9*i,format);
                    }
                    g.Restore(state);
                }
            }
            else
            {
                int suit = (index-1)%4;
                int rank = (index-1)/4;
                using (var ink = new SolidBrush(suit < 2 ? Ink : Red))
                {
                    string label = Ranks[rank];
                    g.DrawString(label,rankFont,ink,3,-1,format);
                    IndexPip(g,suit,label == "10" ? 38 : 29,12,suit < 2 ? 1.0f : 0.88f,ink);
                    // Keep the repeated suit visible down the left edge of fanned melds.
                    IndexPip(g,suit,11,33,suit < 2 ? 0.94f : 0.75f,ink);
                    if (rank == 0 || rank >= 4)
                        Pips(g,suit,rank == 0 ? 1 : 14-rank,ink);
                }
            }
        }
        if (index >= 5 && index <= 16)
            Portrait(face,Path.Combine(portraits,index+".png"),21,33,55,86);
        if (index == 53)
            Portrait(face,Path.Combine(portraits,"53.png"),11,2,55,116);
        return face;
    }

    static void CheckOrSave(Bitmap face,string file,bool generate)
    {
        if (generate)
        {
            face.Save(file,ImageFormat.Png);
            return;
        }
        using (var existing = new Bitmap(file))
        {
            if (existing.Width != face.Width || existing.Height != face.Height) throw new InvalidDataException(file);
            for (int y=0;y<face.Height;y++)
                for (int x=0;x<face.Width;x++)
                    if (existing.GetPixel(x,y).ToArgb() != face.GetPixel(x,y).ToArgb())
                        throw new InvalidDataException("Deck pixel mismatch: "+file);
        }
    }

    public static void Run(string scripts,string pictures,bool generate)
    {
        using (var fonts = new PrivateFontCollection())
        {
            fonts.AddFontFile(Path.Combine(scripts,"LiberationSans-Regular.ttf"));
            using (FontFamily family = fonts.Families[0])
            using (var rankFont = new Font(family,22,FontStyle.Regular,GraphicsUnit.Pixel))
            using (var jokerFont = new Font(family,8,FontStyle.Regular,GraphicsUnit.Pixel))
            using (StringFormat format = StringFormat.GenericTypographic)
            {
                if (family.Name != "Liberation Sans") throw new InvalidDataException("Unexpected rank font");
                for (int i=1;i<=53;i++)
                using (Bitmap image = Face(i,Path.Combine(scripts,"Portraits"),rankFont,jokerFont,format))
                {
                    CheckOrSave(image,Path.Combine(pictures,i+".png"),generate);
                    if (i==53)
                    {
                        image.RotateFlip(RotateFlipType.Rotate90FlipNone);
                        CheckOrSave(image,Path.Combine(pictures,"53a.png"),generate);
                    }
                }
            }
        }
    }
}
"@
$pics=Join-Path (Split-Path $PSScriptRoot) '$Samba/pics'
[SambaDeck]::Run($PSScriptRoot,$pics,$Generate.IsPresent)
if($Generate){& "$PSScriptRoot/RotatedTwos.ps1" -Generate}
else{& "$PSScriptRoot/RotatedTwos.ps1"}
'PASS 53 upright faces, Joker rotation and four rotated Twos'

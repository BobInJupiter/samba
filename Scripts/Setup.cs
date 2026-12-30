// Samba modifications through December 29, 2026. GNU GPL v3, without warranty.
// Copyright (C) 2026 BobInJupiter for original human contributions only. See LICENSE.
using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Windows.Forms;
using System.Security.Cryptography;
using Microsoft.Win32;
using System.Reflection;
[assembly: AssemblyTitle("Samba Setup")]
[assembly: AssemblyVersion("@VERSION@")]
class Setup {
    const string Title="Samba", Version="@VERSION@";
    const string Key=@"Software\Microsoft\Windows\CurrentVersion\Uninstall\Samba.BobInJupiter";
    static readonly string Exe=Application.ExecutablePath, Source=Path.GetDirectoryName(Exe);
    static string Local, Menu, Dest, Data, Uninstaller, Link;
    static readonly string[] Entries={@FILES@};
    static string Name(string line){ return line.Substring(65); }
    static void Require(bool ok,string message){if(!ok) throw new IOException(message);}
    static void Safe(string path){
        for(string q=Path.GetFullPath(path); q!=null; q=Path.GetDirectoryName(q)){
            try { Require((File.GetAttributes(q)&FileAttributes.ReparsePoint)==0,"Linked path refused: "+q); }
            catch(FileNotFoundException){} catch(DirectoryNotFoundException){}
        }
    }
    static void Check(string dir){
        using(var sha=SHA256.Create())
        foreach(string e in Entries){
            string file=Path.Combine(dir,Name(e));
            using(var stream=File.OpenRead(file))
                Require(BitConverter.ToString(sha.ComputeHash(stream)).Replace("-","")==e.Substring(0,64),"Missing or changed file. Extract the entire ZIP again.\n"+file);
        }
    }
    static Dictionary<string,string> Values(){
        return new Dictionary<string,string>{{"DisplayName",Title},{"DisplayVersion",Version},
          {"Publisher","BobInJupiter"},{"InstallLocation",Dest},{"DisplayIcon","\""+Path.Combine(Dest,"samba.exe")+"\",0"},
          {"UninstallString","\""+Uninstaller+"\" /remove"}};
    }
    static bool Machine;
    static string MachineRoot, SharedMenu, UserMenu;
    static string Registration {get{return Path.Combine(Local,Machine?"HKLM.txt":"HKCU.txt");}}
    static string UserDest {get{return Path.Combine(Local,@"Programs\Samba");}}
    static string SharedDest {get{return Path.Combine(MachineRoot,"Samba");}}
    static void Scope(bool machine){
        Machine=machine;
        Menu=machine?SharedMenu:UserMenu;
        Dest=machine?SharedDest:UserDest;
        Require(Path.IsPathRooted(Menu)&&Path.IsPathRooted(Dest),"Installation folder unavailable.");
        Data=machine?null:Path.Combine(Local,"Samba");
        Link=Path.Combine(Menu,"Samba.lnk");
        Uninstaller=Path.Combine(Dest,"Uninstall.exe");
    }
    static void CheckConflict(){
        string other=Machine?UserDest:SharedDest;
        if(File.Exists(Path.Combine(other,"Uninstall.exe")) && File.Exists(Path.Combine(other,"samba.exe")))
            throw new IOException("Samba is already installed at\n"+other+"\n\nUninstall that copy first and keep your data.");
    }
#if !TEST
    static bool IsAdmin(){
        using(var identity=System.Security.Principal.WindowsIdentity.GetCurrent())
            return new System.Security.Principal.WindowsPrincipal(identity).IsInRole(System.Security.Principal.WindowsBuiltInRole.Administrator);
    }
    static int Elevate(string action){
        try{
            var info=new System.Diagnostics.ProcessStartInfo(Exe,action){Verb="runas",UseShellExecute=true,WorkingDirectory=MachineRoot};
            using(var child=System.Diagnostics.Process.Start(info)){if(action=="/removeall")return 0;child.WaitForExit();return child.ExitCode;}
        }catch(System.ComponentModel.Win32Exception ex){
            if(ex.NativeErrorCode==1223)return 0;
            throw;
        }
    }
    [System.Runtime.InteropServices.DllImport("kernel32.dll",CharSet=System.Runtime.InteropServices.CharSet.Unicode,SetLastError=true)]
    static extern bool MoveFileEx(string from,string to,int flags);
    // Keep the elevated helper in protected Program Files until Windows removes it.
    static void RetireMachineUninstaller(){
        string retired=Path.Combine(MachineRoot,"Samba-removed-"+Guid.NewGuid()+".exe");
        Retry(()=>File.Move(Uninstaller,retired));
        if(!MoveFileEx(retired,null,4))
            MessageBox.Show("After closing Setup, remove this leftover file manually:\n"+retired,Title);
    }
#endif
    static Form Options(){
        var form=new Form{Text="Install Samba",FormBorderStyle=FormBorderStyle.FixedDialog,
            MaximizeBox=false,MinimizeBox=false,StartPosition=FormStartPosition.CenterScreen,
            AutoSize=true,AutoSizeMode=AutoSizeMode.GrowAndShrink,Font=System.Drawing.SystemFonts.MessageBoxFont};
        var panel=new FlowLayoutPanel{FlowDirection=FlowDirection.TopDown,WrapContents=false,
            AutoSize=true,AutoSizeMode=AutoSizeMode.GrowAndShrink,Padding=new Padding(16)};
        var me=new RadioButton{Text="Install for &me only (recommended)",AutoSize=true,Checked=true,Name="me"};
        var all=new RadioButton{Text="Install for &all users (administrator approval required)",AutoSize=true,Name="all"};
        var path=new Label{AutoSize=true,MaximumSize=new System.Drawing.Size(520,0),UseMnemonic=false};
        var buttons=new FlowLayoutPanel{AutoSize=true,WrapContents=false,Margin=new Padding(0,12,0,0)};
        var install=new Button{Text="Install",AutoSize=true,DialogResult=DialogResult.OK};
        var cancel=new Button{Text="Cancel",AutoSize=true,DialogResult=DialogResult.Cancel};
        buttons.Controls.AddRange(new Control[]{install,cancel});
        panel.Controls.AddRange(new Control[]{new Label{Text="Samba  "+Version+"    |    Who will use this installation?",AutoSize=true,Margin=new Padding(3,0,3,12)},me,all,path,
            new Label{Text="Adds Samba to Start. Each account keeps its own game data.",AutoSize=true},buttons});
        form.Controls.Add(panel);form.AcceptButton=install;form.CancelButton=cancel;
        Action refresh=delegate{Scope(all.Checked);path.Text="\n"+Dest+"\n";};
        all.CheckedChanged+=delegate{refresh();};refresh();
        return form;
    }


    static void Register(bool add){
#if TEST
        var test=Registration;
        if(add)File.WriteAllLines(test,Values().Select(p=>p.Key+"="+p.Value));else File.Delete(test);
#else
        var hive=Machine?Registry.LocalMachine:Registry.CurrentUser;
        if(!add){hive.DeleteSubKey(Key,false);return;}
        using(var k=hive.CreateSubKey(Key)){
            foreach(var p in Values()) k.SetValue(p.Key,p.Value);
            k.SetValue("NoModify",1); k.SetValue("NoRepair",1);
        }
#endif
    }
    static void Shortcut(){
        Directory.CreateDirectory(Menu);
        dynamic shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
        dynamic link=shell.CreateShortcut(Link);
        link.TargetPath=Path.Combine(Dest,"samba.exe");
        link.WorkingDirectory=Dest;
        link.Description=Title;
        link.Save();
        Require(File.Exists(Link),"Could not create Start menu shortcut.");
    }
    static void Empty(string dir){
        if(Directory.Exists(dir)&&!Directory.EnumerateFileSystemEntries(dir).Any())Directory.Delete(dir);
    }
    static void Retry(Action action){
        for(int i=0;;i++){
            try{action();return;}
            catch(IOException){if(i>=10)throw;System.Threading.Thread.Sleep(120);}
            catch(UnauthorizedAccessException){if(i>=10)throw;System.Threading.Thread.Sleep(120);}
        }
    }
    static void ClearFiles(){
        foreach(string e in Entries){
            string f=Path.Combine(Dest,Name(e));
            Safe(f);
            if(File.Exists(f))Retry(()=>File.Delete(f));
        }
        foreach(var dir in Entries.Select(e=>Path.GetDirectoryName(Path.Combine(Dest,Name(e)))).Distinct()){
            for(string q=dir;q!=Dest;q=Path.GetDirectoryName(q))Empty(q);
        }
    }
    static void Install(){
        if(!Machine)CheckConflict();
        Safe(Dest);Safe(Link);
        Require(!Directory.Exists(Dest)&&!File.Exists(Link),"Samba already exists. Uninstall it first, keeping your data.\n"+Dest);
        Check(Source);
        Directory.CreateDirectory(Dest);
        try{
            foreach(string e in Entries){
                string f=Path.Combine(Dest,Name(e));
                Directory.CreateDirectory(Path.GetDirectoryName(f));
                File.Copy(Path.Combine(Source,Name(e)),f);
            }
            Check(Dest);
            File.Copy(Exe,Uninstaller);
            Shortcut();
            Register(true);
        }catch{
            File.Delete(Link);ClearFiles();File.Delete(Uninstaller);Empty(Dest);throw;
        }
    }
    // Never enter a junction or symlink, including links inside SavedGames.
    static void Collect(string dir,List<string> paths){
        Safe(dir);
        foreach(var f in Directory.EnumerateFileSystemEntries(dir)){
            Safe(f);
            if(Directory.Exists(f))Collect(f,paths);else paths.Add(f);
        }
        paths.Add(dir);
    }
    static void Remove(bool erase){
        Require(!Machine||!erase,"Shared uninstall cannot erase user data.");
        Safe(Dest);Safe(Link);
        Require(File.Exists(Uninstaller),"Installed uninstaller missing.");
        var paths=new List<string>();
        if(erase && Directory.Exists(Data))Collect(Data,paths);
        foreach(var e in Entries){
            var file=Path.Combine(Dest,Name(e));Safe(file);
            if(File.Exists(file))Retry(()=>{using(File.Open(file,FileMode.Open,FileAccess.Read,FileShare.None)){}});
        }
        ClearFiles();
        foreach(var f in paths){
            Safe(f);
            Retry(()=>{if(Directory.Exists(f))Directory.Delete(f);else File.Delete(f);});
        }
        Retry(()=>File.Delete(Link));
#if !TEST
        if(Machine)RetireMachineUninstaller();else
#endif
        Retry(()=>File.Delete(Uninstaller));
        Register(false);
        Empty(Dest);
    }
    [STAThread] static int Main(string[] args){
        try{
#if TEST
            Local=Path.Combine(Source,"Test profile");
            UserMenu=Path.Combine(Local,"Menu");
            MachineRoot=Path.Combine(Source,"Program Files (x86)");
            SharedMenu=Path.Combine(Source,"Common Programs");
#else
            Local=Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            UserMenu=Environment.GetFolderPath(Environment.SpecialFolder.Programs);
            MachineRoot=Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86);
            if(String.IsNullOrEmpty(MachineRoot))MachineRoot=Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles);
            SharedMenu=Environment.GetFolderPath(Environment.SpecialFolder.CommonPrograms);
#endif
            Require(Path.IsPathRooted(Local)&&Path.IsPathRooted(MachineRoot),"Windows folders unavailable.");
            Scope(false);
#if TEST
            using(var form=Options()){
                Require(!Machine&&Dest==UserDest&&Menu==UserMenu&&Registration.EndsWith("HKCU.txt"),"Default scope");
                ((RadioButton)form.Controls.Find("all",true)[0]).Checked=true;
                Require(Machine&&Dest==SharedDest&&Menu==SharedMenu&&Registration.EndsWith("HKLM.txt")&&Data==null,"Shared scope");
                ((RadioButton)form.Controls.Find("me",true)[0]).Checked=true;
                Require(!Machine,"Back to current user");
            }
            Require(!Directory.Exists(Local),"Test folder exists.");
            Directory.CreateDirectory(Data);
            string save=Path.Combine(Data,"Saved hand.json");
            File.WriteAllText(save,"test");
            Install();Check(Dest);
            Require(Values()["DisplayName"]=="Samba" && Path.GetFileName(Link)=="Samba.lnk" && Path.GetFileName(Dest)=="Samba","Product name");
            Require(File.ReadAllLines(Registration).Contains("UninstallString=\""+Uninstaller+"\" /remove"),"Registration");
            bool blocked=false;
            try{Install();}catch(IOException){blocked=true;}
            Require(blocked,"Overwrite");
            using(File.OpenRead(Path.Combine(Dest,"samba.exe"))){
                blocked=false;try{Remove(true);}catch(IOException){blocked=true;}
                Require(blocked&&File.Exists(save),"In-use protection");
            }
            Scope(true);
            blocked=false;try{CheckConflict();}catch(IOException){blocked=true;}
            Require(blocked,"Scope conflict");Scope(false);
            Remove(false);
            Require(!Directory.Exists(Dest)&&!File.Exists(Link)&&File.ReadAllText(save)=="test","Keep data");
            string save2=Path.Combine(Source,"Other account","Samba","Saved hand.json");
            Directory.CreateDirectory(Path.GetDirectoryName(save2));File.WriteAllText(save2,"another");
            Scope(true);
            Install();Check(Dest);
            Require(File.Exists(Link)&&File.ReadAllLines(Registration).Contains("InstallLocation="+SharedDest),"Machine registration");
            Scope(false);blocked=false;try{Install();}catch(IOException){blocked=true;}
            Require(blocked,"Existing shared install");Scope(true);
            blocked=false;try{Remove(true);}catch(IOException){blocked=true;}
            Require(blocked&&File.Exists(Uninstaller),"Prevent machine data deletion");
            Remove(false);
            Require(!Directory.Exists(Dest)&&!File.Exists(Link)&&!File.Exists(Registration)&&File.ReadAllText(save)=="test"&&File.ReadAllText(save2)=="another","Machine cleanup");
            Console.WriteLine("PASS scope dialog, simulated HKCU/HKLM, shared shortcut, scope conflicts, shared removal preserves both profiles");
            Scope(false);
            Install();
            var other=Path.Combine(Dest,"unrelated.txt");File.WriteAllText(other,"keep");
            Remove(true);
            Require(!Directory.Exists(Data)&&File.Exists(other)&&!File.Exists(Link)&&!File.Exists(Registration),"Delete data");
            Console.WriteLine("PASS install, shortcut, registration values, collision, file lock, preserve, reinstall, erase and unrelated file");
#else
            if(args.Length==1 && args[0]=="/verify"){
                try{Check(Source);return 0;}catch{return 2;}
            }
            Application.EnableVisualStyles();
            bool sharedExe=String.Equals(Exe,Path.Combine(SharedDest,"Uninstall.exe"),StringComparison.OrdinalIgnoreCase);
            if(sharedExe){
                Scope(true);
                if(!IsAdmin())return Elevate("/removeall");
                if(MessageBox.Show("Uninstall Samba for all users?\n\nAll accounts will keep their saved games, settings and history.",Title,MessageBoxButtons.OKCancel,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.OK)return 0;
                Environment.CurrentDirectory=MachineRoot;
                Remove(false);
                MessageBox.Show("Samba was removed for all users. All game data was kept.",Title);
            }else if((args.Length==0|| (args.Length==1&&args[0]=="/all"))&&!String.Equals(Exe,Uninstaller,StringComparison.OrdinalIgnoreCase)){
                if(args.Length==0){
                    using(var dialog=Options())if(dialog.ShowDialog()!=DialogResult.OK)return 0;
                    CheckConflict();
                    if(Machine&&!IsAdmin())return Elevate("/all");
                }else{
                    Require(IsAdmin(),"Administrator approval required.");
                    Scope(true);
                }
                Install();
                MessageBox.Show("Samba installed "+(Machine?"for all users.":"for this account.")+"\nOpen Samba from Start.",Title);
            }else if(String.Equals(Exe,Uninstaller,StringComparison.OrdinalIgnoreCase)){
                // Run a temporary copy so that the installed executable can be removed.
                string tmp=Path.Combine(Path.GetTempPath(),"SambaRemove-"+Guid.NewGuid()+".exe");
                File.Copy(Exe,tmp);
                System.Diagnostics.Process.Start(tmp,"/finish "+System.Diagnostics.Process.GetCurrentProcess().Id);
            }else if(args.Length==2&&args[0]=="/finish"&&Path.GetFileName(Exe).StartsWith("SambaRemove-")){
                try{Require(System.Diagnostics.Process.GetProcessById(int.Parse(args[1])).WaitForExit(5000),"Close setup and retry.");}catch(ArgumentException){}
                Require(File.ReadAllBytes(Exe).SequenceEqual(File.ReadAllBytes(Uninstaller)),"Use the current installed uninstaller.");
                var choice=MessageBox.Show("Uninstall Samba and KEEP your saved games, settings, statistics, screenshots and recovery files?\n\nYes = keep all data (recommended)\nNo = review permanent deletion\nCancel = leave Samba installed",Title,MessageBoxButtons.YesNoCancel,MessageBoxIcon.Question,MessageBoxDefaultButton.Button1);
                if(choice==DialogResult.Cancel)return 0;
                bool erase=choice==DialogResult.No;
                if(erase&&MessageBox.Show("Permanently delete EVERYTHING in\n"+Data+"\n\nAll copies of Samba under this account share these files. Cloud sync may propagate deletion. This cannot be undone.\n\nDelete data and uninstall?",Title,MessageBoxButtons.YesNo,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)!=DialogResult.Yes)return 0;
                Remove(erase);
                MessageBox.Show(erase?"Samba and its data were removed.":"Samba was removed. Your data was kept.",Title);
            }else throw new IOException("Use Installed apps to remove Samba.");
#endif
            return 0;
        }catch(Exception ex){
#if TEST
            Console.Error.WriteLine(ex);
#else
            MessageBox.Show(ex.Message+"\n\nClose Samba and retry if a file is in use.",Title,MessageBoxButtons.OK,MessageBoxIcon.Error);
#endif
            return 1;
        }
    }
}


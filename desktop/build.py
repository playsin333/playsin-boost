"""Build the standalone x64 Windows application with the pinned Microsoft WebView2 SDK."""
import argparse
import json
import re
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import urllib.request
import zipfile


HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
VERSION = "1.0.2903.40"
DIGEST = "ef128016dd1e51c59178c827ed5b8aa3322c57afa8675d930f8109505542ad74"
DLLS = ["Microsoft.Web.WebView2.Core.dll", "Microsoft.Web.WebView2.WinForms.dll"]
SOURCES = ("App.cs", "Tray.cs", "InstalledGameMode.cs", "AutomaticMode.cs", "Library.cs", "Diagnostics.cs", "Pulse.cs",
           "TuneItem.cs", "TuneJournal.cs", "UserSettings.cs", "Tuning33.cs", "Graphics33.cs", "Power33.cs", "GameSettings.cs", "ModuleReadiness.cs",
           "GameDiscovery.cs", "SupportReport.cs", "DesktopActions.cs", "Updates.cs", "UpdateWindow.cs")
MANIFEST = """<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
<assemblyIdentity name="PlaysinBoost" version="3.4.3.0" processorArchitecture="amd64" type="win32"/>
<trustInfo xmlns="urn:schemas-microsoft-com:asm.v3"><security><requestedPrivileges><requestedExecutionLevel level="asInvoker" uiAccess="false"/></requestedPrivileges></security></trustInfo>
<compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1"><application><supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"/></application></compatibility>
<application xmlns="urn:schemas-microsoft-com:asm.v3"><windowsSettings><dpiAware xmlns="http://schemas.microsoft.com/SMI/2005/WindowsSettings">true</dpiAware></windowsSettings></application>
</assembly>"""

def source_stamp():
    """Include the native sources and icon, which are not covered by the HTML or worker."""
    digest = hashlib.sha256()
    for name in (*SOURCES, "build.py", "playsin-boost.png"):
        data = (HERE / name).read_bytes()
        if not name.endswith(".png"):
            data = data.replace(b"\r\n", b"\n")
        digest.update(name.encode() + b"\0" + hashlib.sha256(data).digest())
    return digest.digest()


def make_icon(folder):
    from PIL import Image, ImageOps
    sizes = [(n,n) for n in (16,20,24,32,40,48,64,128,256)]
    with Image.open(HERE/"playsin-boost.png") as image:
        inverse = ImageOps.invert(image.convert("RGB"))
        inverse.putalpha(image.getchannel("A"))
        for filename, artwork in [("logo.ico", image), ("tray-on.ico", inverse)]:
            tile = artwork.convert("RGBA")
            frames = [tile.resize(size,Image.Resampling.LANCZOS) for size in sizes]
            tile.save(folder/filename,sizes=sizes,append_images=frames)


def app_version():
    bat = (ROOT / "PLAYSIN BOOST 3.0.bat").read_text("utf-8")
    return re.search(r"(?m)^\$P3Version\s*=\s*'(\d+\.\d+\.\d+)'", bat).group(1)


def interface():
    """The executable has its own entry point. Never bundle demo handlers or fixtures."""
    guides_dir = ROOT / "Программы"
    guides = json.loads((guides_dir / "catalog.json").read_text("utf-8-sig"))
    for guide in guides:
        if not guide["url"].startswith("https://"):
            raise ValueError("Invalid guide URL")
        guide["text"] = (guides_dir / guide["guide"]).read_text("utf-8-sig")
    parts = {
        "/* STYLE */": "\n".join((HERE / name).read_text("utf-8") for name in ("desktop.css", "settings.css")),
        "<!-- MARK -->": (HERE / "brand.svg").read_text("utf-8").replace("<svg ", '<svg aria-hidden="true" '),
        "/* GUIDES */": json.dumps(guides, ensure_ascii=False).replace("<", "\\u003c"),
        "@@VERSION@@": app_version(),
        "/* SHELL */": (HERE / "shell.js").read_text("utf-8"),
        "/* ART */": (HERE / "landscape.js").read_text("utf-8"),
        "/* DESKTOP */": (HERE / "desktop.js").read_text("utf-8").replace(
            "/* SETTINGS */", "\n".join((HERE / name).read_text("utf-8") for name in ("settings.js", "mode-options.js", "game-tools.js", "updates.js"))),
    }
    template = (HERE / "index.html").read_text("utf-8")
    if (HERE / "desktop.js").read_text("utf-8").count("/* SETTINGS */") != 1:
        raise ValueError("Expected a single settings marker")
    for marker in parts:
        if template.count(marker) != 1:
            raise ValueError(f"Expected a single {marker} in index.html")
    return re.sub("|".join(map(re.escape, parts)), lambda m: parts[m.group()], template)


def make_worker(folder):
    script = r"""
$ErrorActionPreference='Stop'
$source=[IO.File]::ReadAllText($env:PLAYSIN_INPUT)
$common=[regex]::Match($source,"(?ms)^\x24CommonCode = @'\r?\n(.*?)^'@").Groups[1].Value
$names=@('Initialize-BoostGraphicsNative','Split-RegPath','Open-RegBase','Get-RegValue','Convert-RegData','Set-RawReg','Remove-RawReg','Write-JsonAtomic','Write-BoostTextAtomic','Read-Json','Get-RtssDirectory','Get-GpuPreference','Get-SingleGameGpu','Set-SingleGameGpu','Get-SingleGameBackup','Get-SingleGameRestoreInfo','Get-SingleGameValue','Save-SingleGameValue')
$discovery=@('Split-RegPath','Open-RegBase','Get-RegValue','Get-GameFolders')
$update=@('Read-Json','Get-BoostUpdateSource','Get-OnlineBoostRelease','Receive-BoostUpdateFile','Save-OnlineBoostRelease','Get-BoostPackage','Install-BoostPackage','Test-GameRepairWorker','Assert-GameRepairIdle','Enter-BoostLock','Exit-BoostLock')
$module=@('Test-SameUser','Q','Get-NestedText','Get-DesktopGameRevision','Test-GameRepairWorker','Assert-GameRepairIdle','Get-GameRepairUser','Get-GameTaskDefinitions','Get-GameRepairTasks','Register-P3Task','Sync-BoostGameModule')
$blocks=@{}
$definitions=@{}
foreach($unit in @($common,$source)){
    $tokens=$null;$errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($unit,[ref]$tokens,[ref]$errors)
    if($errors.Count){throw $errors[0].Message}
    foreach($fn in $tree.EndBlock.Statements){
        if($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and ($names -contains $fn.Name -or $discovery -contains $fn.Name -or $update -contains $fn.Name -or $module -contains $fn.Name)){
            $definitions[$fn.Name]=$fn.Extent.Text
        }
        if($fn -is [Management.Automation.Language.AssignmentStatementAst] -and $fn.Left.Extent.Text -in @('$CommonCode','$NestedCode','$GameBody')) {
            $blocks[$fn.Left.Extent.Text]=$fn.Extent.Text
        }
        if($fn -is [Management.Automation.Language.AssignmentStatementAst] -and $fn.Left.Extent.Text -eq '$GameExeNames'){$games=$fn.Extent.Text}
    }
}
$code=@(foreach($name in $names){if(!$definitions.ContainsKey($name)){throw "Missing $name"};$definitions[$name]}) -join ([Environment]::NewLine)
$template=[IO.File]::ReadAllText($env:PLAYSIN_TEMPLATE)
[IO.File]::WriteAllText($env:PLAYSIN_WORKER,$template.Replace('# <profile-functions>',$code),[Text.UTF8Encoding]::new($false))
if(!$games){throw 'Missing game names'}
$code=@(foreach($name in $discovery){if(!$definitions.ContainsKey($name)){throw "Missing $name"};$definitions[$name]}) -join ([Environment]::NewLine)
$scan=@'
param([string[]]$Drives,[Threading.CancellationToken]$Token)
$ErrorActionPreference='Stop'
# <known-executables>
# <discovery-functions>
$status=@{}
$folders=@(Get-GameFolders $status -LocalDrives $Drives -SearchToken $Token)
@{folders=$folders; issues=$status.Issues.Count; names=$GameExeNames} | ConvertTo-Json -Compress -Depth 4
'@
[IO.File]::WriteAllText((Join-Path ([IO.Path]::GetDirectoryName($env:PLAYSIN_WORKER)) 'discovery.ps1'),$scan.Replace('# <known-executables>',$games).Replace('# <discovery-functions>',$code),[Text.UTF8Encoding]::new($false))
function Write-Worker([string]$name,[string]$text) {
    $errors=$null
    [void][Management.Automation.Language.Parser]::ParseInput($text,[ref]$null,[ref]$errors)
    if ($errors.Count) {throw $errors[0].Message}
    [IO.File]::WriteAllText((Join-Path ([IO.Path]::GetDirectoryName($env:PLAYSIN_WORKER)) $name),$text,[Text.UTF8Encoding]::new($false))
}
function Select-Definitions($list) {
    return (@(foreach($name in $list){if(!$definitions.ContainsKey($name)){throw "Missing $name"};$definitions[$name]}) -join [Environment]::NewLine)
}
$templateDir=[IO.Path]::GetDirectoryName($env:PLAYSIN_TEMPLATE)
$updateSource=[IO.File]::ReadAllText((Join-Path $templateDir 'updater.ps1'))
Write-Worker 'updater.ps1' ($updateSource.Replace('# <update-functions>',(Select-Definitions $update)))
# Only fixed declarations, worker bodies as data and selected functions go
# into the elevated helper. No external BAT is needed or executed by it.
$constants=[regex]::Match($source,'(?ms)^# @brand-begin.*?^\$GuidRx[^\r\n]+').Value
$signature=[regex]::Match($source,'(?ms)^:: =+.*?^:: =+[^\r\n]*').Value
if(!$constants -or !$signature -or $blocks.Count -ne 3){throw 'Missing game module definitions'}
$constants=$constants.Replace('Split-Path -Parent $env:P3_SELF','$ImageDirectory').Replace('Join-Path $env:SystemDrive $BR.Tag','$InstallRoot')
$moduleSource=[IO.File]::ReadAllText((Join-Path $templateDir 'module-update.ps1'))
$moduleSource=$moduleSource.Replace('# <module-constants>',$constants).Replace('# <signature>',$signature)
foreach($name in $blocks.Keys){$moduleSource=$moduleSource.Replace('# <'+$name+'>',$blocks[$name])}
Write-Worker 'module-update.ps1' ($moduleSource.Replace('# <module-functions>',(Select-Definitions $module)))
"""
    env = dict(os.environ, PLAYSIN_INPUT=str(ROOT/"PLAYSIN BOOST 3.0.bat"), PLAYSIN_TEMPLATE=str(HERE/"profile.ps1"), PLAYSIN_WORKER=str(folder/"profile.ps1"))
    subprocess.run(["powershell.exe","-NoProfile","-NonInteractive","-Command",script],check=True,env=env)

def build(out,sdk):
    version = app_version() + ".0"
    if version not in MANIFEST or f'AssemblyFileVersion("{version}")' not in (HERE/"App.cs").read_text("utf-8"):
        raise ValueError("Update the desktop version to match the launcher")
    windir = Path(os.environ["WINDIR"])
    csc = windir/"Microsoft.NET/Framework64/v4.0.30319/csc.exe"
    powershell = next((windir/"Microsoft.NET/assembly/GAC_MSIL/System.Management.Automation").glob("*/System.Management.Automation.dll"))
    out.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out.parent) as tmp:
        folder = Path(tmp)
        if sdk is None:
            sdk = folder/"webview2.nupkg"
            urllib.request.urlretrieve(f"https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/{VERSION}/microsoft.web.webview2.{VERSION}.nupkg",sdk)
        if hashlib.sha256(sdk.read_bytes()).hexdigest()!=DIGEST:
            raise ValueError("Unexpected WebView2 SDK checksum")
        with zipfile.ZipFile(sdk) as z:
            for dll in DLLS:
                (folder/dll).write_bytes(z.read("lib/net462/"+dll))
            (folder/"WebView2Loader.dll").write_bytes(z.read("runtimes/win-x64/native/WebView2Loader.dll"))
            (folder/"notices.txt").write_bytes(z.read("LICENSE.txt")+b"\n\n"+z.read("NOTICE.txt"))
        make_icon(folder)
        make_worker(folder)
        (folder/"interface.html").write_text(interface(),encoding="utf-8")
        (folder/"app.manifest").write_text(MANIFEST,encoding="utf-8")
        (folder/"launcher.sha256").write_bytes(hashlib.sha256((ROOT/"PLAYSIN BOOST 3.0.bat").read_bytes()).digest())
        (folder/"sources.sha256").write_bytes(source_stamp())
        resources = DLLS+["launcher.sha256","sources.sha256","WebView2Loader.dll","notices.txt","interface.html","profile.ps1","discovery.ps1","updater.ps1","module-update.ps1","tray-on.ico"]
        binary=folder/"playsin boost.exe"
        subprocess.run([str(csc),"/nologo","/utf8output","/optimize+","/target:winexe","/platform:x64","/codepage:65001",
                        "/win32icon:logo.ico","/win32manifest:app.manifest","/out:"+str(binary),
                        "/r:System.Windows.Forms.dll","/r:System.Drawing.dll","/r:System.Web.Extensions.dll","/r:System.Management.dll","/r:"+str(powershell)]
                       +["/r:"+dll for dll in DLLS]+["/resource:"+n+","+n for n in resources]+[str(HERE/n) for n in SOURCES],cwd=folder,check=True)
        os.replace(binary,out)
    print(out)

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,default=ROOT/"playsin boost.exe")
    parser.add_argument("--sdk",type=Path)
    args=parser.parse_args()
    build(args.output.resolve(),args.sdk.resolve() if args.sdk else None)

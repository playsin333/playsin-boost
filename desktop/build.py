"""Build the standalone x64 Windows application with the pinned Microsoft WebView2 SDK."""
import argparse
import base64
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import urllib.request
import zipfile

from PIL import Image, ImageOps

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
VERSION = "1.0.2903.40"
DIGEST = "ef128016dd1e51c59178c827ed5b8aa3322c57afa8675d930f8109505542ad74"
DLLS = ["Microsoft.Web.WebView2.Core.dll", "Microsoft.Web.WebView2.WinForms.dll"]
MANIFEST = """<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
<assemblyIdentity name="PlaysinBoost" version="3.1.0.0" processorArchitecture="amd64" type="win32"/>
<trustInfo xmlns="urn:schemas-microsoft-com:asm.v3"><security><requestedPrivileges><requestedExecutionLevel level="asInvoker" uiAccess="false"/></requestedPrivileges></security></trustInfo>
<compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1"><application><supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"/></application></compatibility>
<application xmlns="urn:schemas-microsoft-com:asm.v3"><windowsSettings><dpiAware xmlns="http://schemas.microsoft.com/SMI/2005/WindowsSettings">true</dpiAware></windowsSettings></application>
</assembly>"""

def make_icon(folder):
    sizes = [(n,n) for n in (16,20,24,32,40,48,64,128,256)]
    with Image.open(HERE/"playsin-boost.png") as image:
        for filename, artwork in [("logo.ico", image), ("tray-on.ico", ImageOps.invert(image.convert("RGB")))]:
            tile = artwork.convert("RGBA")
            frames = [tile.resize(size,Image.Resampling.BOX) for size in sizes]
            tile.save(folder/filename,sizes=sizes,append_images=frames)


def interface():
    html = (ROOT/"assets/interface/mono-full.html").read_text("utf-8")
    desktop = (HERE/"desktop.js").read_text("utf-8")
    icon = base64.b64encode((HERE/"playsin-boost.png").read_bytes()).decode("ascii")
    html = html.replace('<i class="mark"></i>', f'<img class="brand-icon" alt="" src="data:image/png;base64,{icon}">')
    html = html.replace('class="wordmark" href="#home"', 'class="wordmark" href="#home" aria-label="playsin boost — Главная"')
    html = html.replace("Деморежим · 3.0.18","Версия 3.1.0")
    html = html.replace("Завершить просмотр","Выход")
    html = html.replace("PLAYSIN BOOST — Моно","playsin boost").replace(" — PLAYSIN BOOST"," — playsin boost")
    html = html.replace("</style>", (HERE/"desktop.css").read_text("utf-8")+"</style>")
    html = html.replace("<script>\n'use strict';", "<script>\n"+desktop+"\n</script>\n<script>\n'use strict';")
    policy = "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; base-uri 'none'; form-action 'none'"
    return html.replace('<meta charset="utf-8">','<meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="'+policy+'">')

def make_worker(folder):
    script = r"""
$ErrorActionPreference='Stop'
$source=[IO.File]::ReadAllText($env:PLAYSIN_INPUT)
$common=[regex]::Match($source,"(?ms)^\x24CommonCode = @'\r?\n(.*?)^'@").Groups[1].Value
$names=@('Initialize-BoostGraphicsNative','Split-RegPath','Open-RegBase','Get-RegValue','Convert-RegData','Set-RawReg','Remove-RawReg','Write-JsonAtomic','Write-BoostTextAtomic','Read-Json','Get-RtssDirectory','Get-GpuPreference','Get-SingleGameGpu','Set-SingleGameGpu','Get-SingleGameBackup','Get-SingleGameValue','Save-SingleGameValue')
$definitions=@{}
foreach($unit in @($common,$source)){
    $tokens=$null;$errors=$null
    $tree=[Management.Automation.Language.Parser]::ParseInput($unit,[ref]$tokens,[ref]$errors)
    if($errors.Count){throw $errors[0].Message}
    foreach($fn in $tree.EndBlock.Statements){
        if($fn -is [Management.Automation.Language.FunctionDefinitionAst] -and $names -contains $fn.Name){
            $definitions[$fn.Name]=$fn.Extent.Text
        }
    }
}
$code=@(foreach($name in $names){if(!$definitions.ContainsKey($name)){throw "Missing $name"};$definitions[$name]}) -join ([Environment]::NewLine)
$template=[IO.File]::ReadAllText($env:PLAYSIN_TEMPLATE)
[IO.File]::WriteAllText($env:PLAYSIN_WORKER,$template.Replace('# <profile-functions>',$code),[Text.UTF8Encoding]::new($false))
"""
    env = dict(os.environ, PLAYSIN_INPUT=str(ROOT/"PLAYSIN BOOST 3.0.bat"), PLAYSIN_TEMPLATE=str(HERE/"profile.ps1"), PLAYSIN_WORKER=str(folder/"profile.ps1"))
    subprocess.run(["powershell.exe","-NoProfile","-NonInteractive","-Command",script],check=True,env=env)

def build(out,sdk):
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
        resources = DLLS+["launcher.sha256","WebView2Loader.dll","notices.txt","interface.html","profile.ps1","tray-on.ico"]
        binary=folder/"playsin boost.exe"
        subprocess.run([str(csc),"/nologo","/optimize+","/target:winexe","/platform:x64","/codepage:65001",
                        "/win32icon:logo.ico","/win32manifest:app.manifest","/out:"+str(binary),
                        "/r:System.Windows.Forms.dll","/r:System.Drawing.dll","/r:System.Web.Extensions.dll","/r:System.Management.dll","/r:"+str(powershell)]
                       +["/r:"+dll for dll in DLLS]+["/resource:"+n+","+n for n in resources]+[str(HERE/n) for n in ("App.cs","Tray.cs","InstalledGameMode.cs","AutomaticMode.cs","Library.cs","Diagnostics.cs")],cwd=folder,check=True)
        os.replace(binary,out)
    print(out)

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,default=ROOT/"playsin boost.exe")
    parser.add_argument("--sdk",type=Path)
    args=parser.parse_args()
    build(args.output.resolve(),args.sdk.resolve() if args.sdk else None)

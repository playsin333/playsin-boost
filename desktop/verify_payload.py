"""Verify the shipped resources without starting the app or running its scripts."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile

import build

READ = r"""
$ErrorActionPreference='Stop'
$bytes=[IO.File]::ReadAllBytes($env:BOOST_IMAGE)
$assembly=[Reflection.Assembly]::ReflectionOnlyLoad($bytes)
if($assembly.GetName().Version.ToString() -ne $env:BOOST_VERSION){throw 'Version mismatch'}
foreach($name in 'interface.html','profile.ps1','discovery.ps1','updater.ps1','module-update.ps1','launcher.sha256','sources.sha256'){
    $data=$assembly.GetManifestResourceStream($name)
    if(!$data){throw "Missing resource $name"}
    try {
        $file=[IO.File]::Create((Join-Path $env:BOOST_DEST $name))
        try {$data.CopyTo($file)} finally {$file.Dispose()}
    } finally {$data.Dispose()}
}
"""


def verify(binary, extract=None):
    with tempfile.TemporaryDirectory(prefix="boost-check-") as tmp:
        folder = Path(tmp)
        build.make_worker(folder)
        worker = (folder / "profile.ps1").read_bytes()
        (folder / "profile.ps1").unlink()
        discovery = (folder / "discovery.ps1").read_bytes()
        (folder / "discovery.ps1").unlink()
        updates = {name: (folder / name).read_bytes() for name in ("updater.ps1", "module-update.ps1")}
        for name in updates:
            (folder / name).unlink()
        env = dict(os.environ, BOOST_IMAGE=str(binary.resolve()), BOOST_DEST=str(folder.resolve()),
                   BOOST_VERSION=build.app_version() + ".0")
        subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", READ],
                       env=env, check=True)
        bat = (build.ROOT / "PLAYSIN BOOST 3.0.bat").read_bytes()
        expected = {
            "launcher.sha256": hashlib.sha256(bat).digest(),
            "interface.html": build.interface().replace("\n", "\r\n").encode("utf-8"),
            "profile.ps1": worker,
            "discovery.ps1": discovery,
            **updates,
            "sources.sha256": build.source_stamp(),
        }
        for name, value in expected.items():
            if (folder / name).read_bytes() != value:
                raise ValueError(f"{name} differs from source. Rebuild {binary.name}.")
        if extract:
            extract.write_bytes((folder / "interface.html").read_bytes())
        print("PASS: desktop version, " + ", ".join(expected))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", type=Path, default=build.ROOT / "playsin boost.exe")
    parser.add_argument("--extract", type=Path, help="write the verified HTML for browser tests")
    args = parser.parse_args()
    verify(args.binary, args.extract)

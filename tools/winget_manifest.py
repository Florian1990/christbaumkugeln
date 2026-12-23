#!/usr/bin/env python3
"""Writes the manifests for the Windows package manager winget: winget_manifest.py VERSION MSI FOLDER

They describe the MSI of the GitHub release v<VERSION> and belong into
https://github.com/microsoft/winget-pkgs. Needs msiinfo (apt-get install msitools).
"""
import hashlib
import pathlib
import re
import subprocess
import sys

version, msi, folder = sys.argv[1], pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3])
SCHEMA = "1.10.0"
ID = "Florian1990.Christbaumkugeln"
REPOSITORY = "https://github.com/Florian1990/christbumkugeln"
table = subprocess.run(["msiinfo", "export", msi, "Property"], check=True, capture_output=True, text=True).stdout
properties = dict(line.split("\t", 1) for line in table.splitlines() if "\t" in line)
assert properties["ProductVersion"] == version and re.fullmatch(r"\{[0-9A-F-]{36}\}", properties["ProductCode"])
texts = {
    "de-DE": ("Ein Christbaum mit einem Text in jeder Kugel",
              "Ein kleines Spiel, ein bisschen wie ein Adventskalender: Am Baum hängt für jeden Text eine Kugel."),
    "en-US": ("A Christmas tree with a text in every ornament",
              "A small game, a bit like an Advent calendar: there is an ornament on the tree for every text."),
}


def write(name, kind, body):
    text = (f"# yaml-language-server: $schema=https://aka.ms/winget-manifest.{kind}.{SCHEMA}.schema.json\n\n"
            f"PackageIdentifier: {ID}\nPackageVersion: {version}\n{body}ManifestType: {kind}\nManifestVersion: {SCHEMA}\n")
    (folder / f"{ID}{name}.yaml").write_text(text, encoding="utf-8")


folder.mkdir(parents=True, exist_ok=True)
write("", "version", "DefaultLocale: en-US\n")
write(".installer", "installer", f"""Platform:
- Windows.Desktop
MinimumOSVersion: 10.0.0.0
InstallerType: wix
Scope: user
InstallerSwitches:
  # Not the usual /passive: that would open the game afterwards, see installer/christbaumkugeln.wxs.
  SilentWithProgress: /quiet /norestart
UpgradeBehavior: install
ProductCode: '{properties["ProductCode"]}'
AppsAndFeaturesEntries:
- UpgradeCode: '{properties["UpgradeCode"]}'
Installers:
- Architecture: x64
  InstallerUrl: {REPOSITORY}/releases/download/v{version}/{msi.name}
  InstallerSha256: {hashlib.sha256(msi.read_bytes()).hexdigest().upper()}
""")
for language, (short, long) in texts.items():
    write(f".locale.{language}", "defaultLocale" if language == "en-US" else "locale", f"""PackageLocale: {language}
Publisher: Florian1990
PublisherUrl: https://github.com/Florian1990
PackageName: Christbaumkugeln
PackageUrl: {REPOSITORY}
License: MIT
LicenseUrl: {REPOSITORY}/blob/v{version}/LICENSE
ShortDescription: '{short}'
Description: '{long}'
ReleaseNotesUrl: {REPOSITORY}/releases/tag/v{version}
""")

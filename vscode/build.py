#!/usr/bin/python3
"""Packs the theme as a .vsix: build.py <theme.json> <out.vsix>"""
import sys
import zipfile
from pathlib import Path

here = Path(__file__).parent
MANIFEST = """<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011">
<Metadata><Identity Language="en-US" Id="fosforo-theme" Version="1.0.0" Publisher="fosforo"/><DisplayName>Fosforo</DisplayName><Description>Follows the wallpaper</Description><Categories>Themes</Categories></Metadata>
<Installation><InstallationTarget Id="Microsoft.VisualStudio.Code"/></Installation><Dependencies/>
<Assets><Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/></Assets>
</PackageManifest>"""
TYPES = '<?xml version="1.0" encoding="utf-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension=".json" ContentType="application/json"/><Default Extension=".vsixmanifest" ContentType="text/xml"/></Types>'
with zipfile.ZipFile(sys.argv[2], "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("[Content_Types].xml", TYPES)
    z.writestr("extension.vsixmanifest", MANIFEST)
    z.write(here / "package.json", "extension/package.json")
    z.write(sys.argv[1], "extension/themes/fosforo-color-theme.json")

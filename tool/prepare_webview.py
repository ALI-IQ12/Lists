#!/usr/bin/env python3
"""Align the pinned WebView plugin with the Android Gradle plugin used by Flutter."""
import json
import re
from pathlib import Path
from urllib.parse import unquote, urljoin, urlsplit

config = Path('.dart_tool/package_config.json').resolve()
packages = json.loads(config.read_text(encoding='utf-8'))['packages']
plugin = next(p for p in packages if p['name'] == 'flutter_inappwebview_android')
uri = urlsplit(urljoin(config.as_uri(), plugin['rootUri']))
if uri.scheme != 'file':
    raise SystemExit('Expected a local Flutter plugin')
gradle = Path(unquote(uri.path)) / 'android' / 'build.gradle'
source = gradle.read_text(encoding='utf-8')
# AGP 9 removed proguard-android.txt. Keep shrinking with the supported rules.
updated = source.replace("getDefaultProguardFile('proguard-android.txt')",
                         "getDefaultProguardFile('proguard-android-optimize.txt')")
updated = re.sub(r'(?m)^(\s*compileSdk\s+)(34|35)\s*$', r'\g<1>36', updated)
if updated != source:
    gradle.write_text(updated, encoding='utf-8')
    print('Updated WebView Gradle rules for Flutter 3.50')

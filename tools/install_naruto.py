#!/usr/bin/env python3
"""Install the X-ONXY Naruto theme into an EXISTING Flutter project.
Usage: python tools/install_naruto.py /path/to/existing/flutter_project
Run from the unpacked `Flutter` directory's root, with this file under tools/.
Does not delete files, preserves the destination project's pubspec and settings.
"""
import re
import shutil
import sys
from pathlib import Path

source = Path(__file__).resolve().parent.parent
if len(sys.argv) != 2:
    raise SystemExit('Usage: python tools/install_naruto.py /path/to/flutter_project')
target = Path(sys.argv[1]).expanduser().resolve()
pub = target / 'pubspec.yaml'
if not pub.exists():
    raise SystemExit('Target must contain your existing pubspec.yaml. No files changed.')
if not (source / 'lib/main.dart').is_file():
    raise SystemExit('Source lib/main.dart missing. No files changed.')
if not (source / 'assets/videos/naruto.mp4').is_file():
    raise SystemExit('Source Naruto MP4 missing. No files changed.')
text = pub.read_text(encoding='utf-8')
# Dependency already exists in the X-ONXY original project. Add only if absent.
if not re.search(r'(?m)^  video_player\s*:', text):
    m = re.search(r'(?m)^dependencies:\s*(?:#.*)?$', text)
    if not m:
        raise SystemExit('pubspec.yaml lacks dependencies section; nothing was changed')
    text = text[:m.end()] + '\n  video_player: ^2.9.2' + text[m.end():]
# Register asset even if the original project did not have a videos directory.
if 'assets/videos/naruto.mp4' not in text and 'assets/videos/' not in text:
    m = re.search(r'(?m)^flutter:\s*(?:#.*)?$', text)
    if not m:
        raise SystemExit('pubspec.yaml lacks flutter section; nothing was changed')
    start = m.end()
    nxt = re.search(r'(?m)^\S',text[start:])
    end = start+nxt.start() if nxt else len(text)
    block = text[start:end]
    assets = re.search(r'(?m)^  assets:\s*(?:#.*)?$', block)
    if assets:
        pos = start+assets.end()
        text = text[:pos] + '\n    - assets/videos/naruto.mp4' + text[pos:]
    else:
        text = text[:start] + '\n  assets:\n    - assets/videos/naruto.mp4' + text[start:]
# Preserve original YAML as a backup before changing.
backup = target / 'pubspec.before_naruto_260.yaml'
if not backup.exists():
    shutil.copy2(pub, backup)
for src in (source/'lib').rglob('*'):
    if src.is_file():
        dest=target/src.relative_to(source)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src,dest)
for src in (source/'assets').rglob('*'):
    if src.is_file():
        dest=target/src.relative_to(source)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src,dest)
pub.write_text(text,encoding='utf-8')
print(f'Installed theme files, mp4 and pubspec registration into {target}')
print('Next: flutter pub get && flutter build apk --release')

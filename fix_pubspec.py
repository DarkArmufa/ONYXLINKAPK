#!/usr/bin/env python3
"""Non-destructive Flutter dependency fix for an existing project.
Usage: python3 fix_pubspec.py /path/to/flutter_project
Updates only dependencies in pubspec.yaml; does not replace assets or project metadata.
"""
import pathlib, re, sys
if len(sys.argv) != 2:
    sys.exit('Usage: python3 fix_pubspec.py /path/to/flutter_project')
root = pathlib.Path(sys.argv[1]).expanduser().resolve()
pubspec = root / 'pubspec.yaml'
if not pubspec.is_file():
    sys.exit('pubspec.yaml not found: ' + str(pubspec))
content = pubspec.read_text(encoding='utf-8')
if not re.search(r'^dependencies:\s*$', content, flags=re.M):
    sys.exit('dependencies: section not found; original pubspec left untouched.')
# Versions verified on pub.dev as of 2026-11-08; 0.9.x supports older Dart 3 projects.
need = {'just_audio': '^0.9.46', 'youtube_explode_dart': '^3.1.0'}
for name, version in need.items():
    pattern = rf'^(\s{{2}}{re.escape(name)}:)\s*.*$'
    if re.search(pattern, content, flags=re.M):
        # Respect the dependency declaration already chosen by the project.
        print(name, 'already declared; preserving version')
    else:
        # Insert immediately underneath top-level `dependencies:`.
        content = re.sub(r'^(dependencies:\s*\n)', rf'\g<1>  {name}: {version}\n', content, count=1, flags=re.M)
        print('added', name, version)
pubspec.write_text(content, encoding='utf-8')
print('Next: run `flutter pub get`, then `flutter build apk`.')

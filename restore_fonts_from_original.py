"""Restore licensed font assets from YOUR ORIGINAL project ZIP (optional).

Usage: python restore_fonts_from_original.py "BASE XONXY V2.zip"
This script reads the user's existing local ZIP; it does not download fonts.
"""
from pathlib import Path
import sys
import zipfile


def main():
    if len(sys.argv) != 2:
        raise SystemExit('Usage: python restore_fonts_from_original.py "BASE XONXY V2.zip"')
    source = Path(sys.argv[1]).expanduser().resolve()
    target = Path(__file__).resolve().parent
    with zipfile.ZipFile(source) as archive:
        font_names = [
            name for name in archive.namelist()
            if name.startswith('fonts/') and name.lower().endswith(('.ttf', '.otf'))
            and not any(piece in ('.', '..') for piece in name.split('/'))
        ]
        for name in font_names:
            out = target / name
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_bytes(archive.read(name))
        original_spec = archive.read('pubspec.yaml').decode('utf-8')
    marker = '\n  fonts:\n'
    spec_path = target / 'pubspec.yaml'
    spec = spec_path.read_text(encoding='utf-8')
    if marker not in spec and marker in original_spec:
        # In the original Flutter project, the font declaration is at EOF.
        spec_path.write_text(spec.rstrip() + original_spec[original_spec.index(marker):], encoding='utf-8')
    print(f'Restored {len(font_names)} original font assets. Continue: flutter pub get')


if __name__ == '__main__':
    main()

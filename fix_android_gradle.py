#!/usr/bin/env python3
"""Perbaiki Android Gradle app untuk flutter_local_notifications 17.x.

Usage:
    python3 fix_android_gradle.py .
Run after `flutter create --platforms=android .` if project lacks android/.
Supports Groovy build.gradle and Kotlin DSL build.gradle.kts.
Does not change applicationId, signing config, or unrelated dependencies.
"""
import re
import sys
from pathlib import Path


def block_span(data: str, name: str):
    match = re.search(r'(?m)^\s*' + re.escape(name) + r'\s*\{', data)
    if not match:
        return None
    opener = data.find('{', match.start())
    depth = 0
    for idx in range(opener, len(data)):
        ch = data[idx]
        if ch == '{': depth += 1
        elif ch == '}':
            depth -= 1
            if depth == 0:
                return opener, idx
    raise ValueError(f'Unbalanced braces in block: {name}')


def inside_block(data: str, parent: str, child: str):
    bounds = block_span(data, parent)
    if bounds is None:
        return None
    beg, end = bounds
    fragment = data[beg + 1:end]
    child_bounds = block_span(fragment, child)
    if child_bounds is None:
        return None
    return beg + 1 + child_bounds[0], beg + 1 + child_bounds[1]


def insert_block_end(data: str, bounds, content: str):
    if bounds is None:
        raise ValueError('Target Gradle block missing')
    return data[:bounds[1]] + content + data[bounds[1]:]


def main(root: Path) -> int:
    android_app = root / 'android' / 'app'
    kts = android_app / 'build.gradle.kts'
    groovy = android_app / 'build.gradle'
    path = kts if kts.exists() else groovy
    if not path.exists():
        print('ERROR: Android project not found. First run: flutter create --platforms=android .', file=sys.stderr)
        return 2

    kotlin = path.suffix == '.kts'
    text = path.read_text(encoding='utf-8')
    if block_span(text, 'android') is None:
        print('ERROR: Android Gradle block missing in ' + str(path), file=sys.stderr)
        return 3

    # Only augment compileSdk if absent or clearly too low. Do not downgrade an existing value.
    android_bounds = block_span(text, 'android')
    android_body = text[android_bounds[0] + 1:android_bounds[1]]
    sdk_match = re.search(r'(?m)^\s*(?:compileSdk(?:Version)?)\s*(?:=|\s)\s*(\d+)', android_body)
    if sdk_match and int(sdk_match.group(1)) < 34:
        sub = android_body
        sub = sub[:sdk_match.start(1)] + '34' + sub[sdk_match.end(1):]
        text = text[:android_bounds[0] + 1] + sub + text[android_bounds[1]:]
        print('compileSdk updated to 34')
    elif not re.search(r'(?m)^\s*compileSdk(?:Version)?\b', android_body):
        stanza = '\n    compileSdk = 34\n' if kotlin else '\n    compileSdk 34\n'
        text = insert_block_end(text, android_bounds, stanza)
        print('compileSdk 34 inserted')
    elif 'flutter.compileSdkVersion' in android_body and not ('maxOf(' in android_body or 'Math.max(' in android_body):
        expr = ('maxOf(flutter.compileSdkVersion, 34)' if kotlin
                else 'Math.max(flutter.compileSdkVersion, 34)')
        text = text[:android_bounds[0] + 1] + android_body.replace('flutter.compileSdkVersion', expr, 1) + text[android_bounds[1]:]
        print('compileSdk uses Flutter value with API 34 floor')
    else:
        print('existing compileSdk preserved')

    options_bounds = inside_block(text, 'android', 'compileOptions')
    if options_bounds is None:
        stanza = ('\n    compileOptions {\n        isCoreLibraryDesugaringEnabled = true\n'
                  '        sourceCompatibility = JavaVersion.VERSION_17\n'
                  '        targetCompatibility = JavaVersion.VERSION_17\n    }\n') if kotlin else (
                  '\n    compileOptions {\n        coreLibraryDesugaringEnabled true\n'
                  '        sourceCompatibility JavaVersion.VERSION_17\n'
                  '        targetCompatibility JavaVersion.VERSION_17\n    }\n')
        text = insert_block_end(text, block_span(text, 'android'), stanza)
        print('compileOptions + desugaring added')
    else:
        options_content = text[options_bounds[0] + 1: options_bounds[1]]
        if not re.search(r'\b(?:isCoreLibraryDesugaringEnabled|coreLibraryDesugaringEnabled)\b', options_content):
            line = ('\n        isCoreLibraryDesugaringEnabled = true\n' if kotlin else
                    '\n        coreLibraryDesugaringEnabled true\n')
            text = insert_block_end(text, options_bounds, line)
            print('desugaring enabled in compileOptions')
        else:
            text = re.sub(r'(?m)^(\s*isCoreLibraryDesugaringEnabled\s*=\s*)false\b', r'\g<1>true', text)
            text = re.sub(r'(?m)^(\s*coreLibraryDesugaringEnabled\s+)false\b', r'\g<1>true', text)
            print('existing desugaring setting enabled')

    # Maintain toolchain consistency by never lowering existing Java/Kotlin levels.
    dep_line = ('    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n'
                if kotlin else "    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n")
    if 'coreLibraryDesugaring' not in text.split('dependencies', 1)[-1] or not re.search(r'coreLibraryDesugaring\s*\(?[\'\"]com\.android\.tools:desugar_jdk_libs:', text):
        deps = block_span(text, 'dependencies')
        if deps is None:
            text += '\n\ndependencies {\n' + dep_line + '}\n'
        else:
            text = insert_block_end(text, deps, '\n' + dep_line)
        print('desugar_jdk_libs 2.0.4 dependency inserted')
    else:
        print('desugar_jdk_libs existing dependency preserved')

    if path.read_text(encoding='utf-8') != text:
        backup = path.with_name(path.name + '.xonxy-backup')
        if not backup.exists(): backup.write_text(path.read_text(encoding='utf-8'), encoding='utf-8')
        path.write_text(text, encoding='utf-8')
    print(f'OK: {path}')
    return 0

if __name__ == '__main__':
    raise SystemExit(main(Path(sys.argv[1] if len(sys.argv) > 1 else '.').resolve()))

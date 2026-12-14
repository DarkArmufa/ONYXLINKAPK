import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;

// ═══════════════════════════════════════════════════════════════════════════
// GITHUB BUILDER API — Full Automation
// ═══════════════════════════════════════════════════════════════════════════
class GithubBuilderApi {
  static const String _apiBase = 'https://api.github.com';

  // ─── TOKEN MANAGEMENT ───────────────────────────────────────────────────
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('github_token', token);
  }

  static Future<String?> getSavedToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('github_token');
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('github_token');
  }

  // ═══════════════════════════════════════════════════════════════════════
  // MAIN BUILD FUNCTION
  // ═══════════════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> buildApk({
    required String token,
    required String zipPath,
    required String zipName,
    required String username,
  }) async {
    try {
      // ─── STEP 1: VALIDATE TOKEN ────────────────────────────────────
      final userRes = await http.get(
        Uri.parse('$_apiBase/user'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/vnd.github+json',
        },
      ).timeout(const Duration(seconds: 15));

      if (userRes.statusCode != 200) {
        return {
          'success': false,
          'message': 'Token GitHub tidak valid / expired',
        };
      }

      final userData = jsonDecode(userRes.body);
      final ownerLogin = userData['login'];

      // ─── STEP 2: PREPARE REPO ──────────────────────────────────────
      final repoName = 'xonxy-build-${DateTime.now().millisecondsSinceEpoch}';

      // Check if repo exists
      final checkRepo = await http.get(
        Uri.parse('$_apiBase/repos/$ownerLogin/$repoName'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/vnd.github+json',
        },
      );

      if (checkRepo.statusCode == 404) {
        // Create repo
        final createRes = await http.post(
          Uri.parse('$_apiBase/user/repos'),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/vnd.github+json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'name': repoName,
            'description': 'X-ONXY Auto Build APK',
            'auto_init': true,
            'private': false,
          }),
        ).timeout(const Duration(seconds: 20));

        if (createRes.statusCode != 201) {
          return {
            'success': false,
            'message': 'Gagal buat repo: ${createRes.body}',
          };
        }

        // Wait for repo init
        await Future.delayed(const Duration(seconds: 3));
      }

      // ─── STEP 3: UPLOAD ZIP ────────────────────────────────────────
      final zipFile = File(zipPath);
      if (!await zipFile.exists()) {
        return {'success': false, 'message': 'File ZIP tidak ditemukan'};
      }

      final zipBytes = await zipFile.readAsBytes();
      final zipBase64 = base64Encode(zipBytes);

      final uploadRes = await http.put(
        Uri.parse('$_apiBase/repos/$ownerLogin/$repoName/contents/project.zip'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/vnd.github+json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': 'Upload Flutter ZIP project',
          'content': zipBase64,
          'branch': 'main',
        }),
      ).timeout(const Duration(seconds: 60));

      if (uploadRes.statusCode != 201 && uploadRes.statusCode != 200) {
        return {
          'success': false,
          'message': 'Gagal upload ZIP: ${uploadRes.statusCode}',
        };
      }

      // ─── STEP 4: PUSH WORKFLOW ─────────────────────────────────────
      final workflowYaml = _buildWorkflowYaml();

      final workflowRes = await http.put(
        Uri.parse('$_apiBase/repos/$ownerLogin/$repoName/contents/.github/workflows/build.yml'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/vnd.github+json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': 'Add Flutter build workflow',
          'content': base64Encode(utf8.encode(workflowYaml)),
          'branch': 'main',
        }),
      ).timeout(const Duration(seconds: 30));

      if (workflowRes.statusCode != 201 && workflowRes.statusCode != 200) {
        return {
          'success': false,
          'message': 'Gagal push workflow: ${workflowRes.statusCode}',
        };
      }

      // ─── STEP 5: TRIGGER BUILD ─────────────────────────────────────
      // Wait workflow to register
      await Future.delayed(const Duration(seconds: 5));

      final triggerRes = await http.post(
        Uri.parse('$_apiBase/repos/$ownerLogin/$repoName/actions/workflows/build.yml/dispatches'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/vnd.github+json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'ref': 'main',
        }),
      ).timeout(const Duration(seconds: 20));

      if (triggerRes.statusCode != 204) {
        return {
          'success': false,
          'message': 'Gagal trigger build: ${triggerRes.statusCode}',
        };
      }

      // ─── SUCCESS ────────────────────────────────────────────────────
      return {
        'success': true,
        'repo': repoName,
        'owner': ownerLogin,
        'status': 'running',
        'message': 'Build dimulai! Cek repo: https://github.com/$ownerLogin/$repoName/actions',
        'actions_url': 'https://github.com/$ownerLogin/$repoName/actions',
        'repo_url': 'https://github.com/$ownerLogin/$repoName',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // WORKFLOW YAML GENERATOR
  // ═══════════════════════════════════════════════════════════════════════
  static String _buildWorkflowYaml() {
    return '''
name: Build Flutter APK

on:
  push:
    branches: [main]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    timeout-minutes: 30

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Setup Java 17
        uses: actions/setup-java@v4
        with:
          distribution: 'zulu'
          java-version: '17'

      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.24.0'
          channel: 'stable'
          cache: true

      - name: Extract Project ZIP
        run: |
          unzip -o project.zip -d ./project
          ls -la ./project

      - name: Get Dependencies
        working-directory: ./project
        run: flutter pub get

      - name: Build APK
        working-directory: ./project
        run: flutter build apk --release

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: xonxy-release-apk
          path: ./project/build/app/outputs/flutter-apk/app-release.apk
          retention-days: 30
''';
  }

  // ═══════════════════════════════════════════════════════════════════════
  // CHECK BUILD STATUS
  // ═══════════════════════════════════════════════════════════════════════
  static Future<Map<String, dynamic>> checkBuildStatus({
    required String token,
    required String owner,
    required String repo,
  }) async {
    try {
      final res = await http.get(
        Uri.parse('$_apiBase/repos/$owner/$repo/actions/runs'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/vnd.github+json',
        },
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) {
        return {'success': false, 'message': 'Gagal cek status'};
      }

      final data = jsonDecode(res.body);
      final runs = data['workflow_runs'] as List?;
      if (runs == null || runs.isEmpty) {
        return {'success': false, 'message': 'Belum ada build'};
      }

      final latest = runs[0];
      return {
        'success': true,
        'status': latest['status'],
        'conclusion': latest['conclusion'],
        'started_at': latest['run_started_at'],
        'url': latest['html_url'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}
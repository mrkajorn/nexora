import 'dart:convert';

import 'package:http/http.dart' as http;

const String kNexoraAppVersion = '1.1.0';
const String kNexoraDefaultGithubRepo = 'mrkajorn/nexora';

class NexoraUpdateInfo {
  const NexoraUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.hasUpdate,
    required this.releaseName,
    required this.releaseNotes,
    required this.releaseUrl,
    this.macDmgUrl,
    this.winZipUrl,
    this.errorMessage,
  });

  final String currentVersion;
  final String latestVersion;
  final bool hasUpdate;
  final String releaseName;
  final String releaseNotes;
  final String releaseUrl;
  final String? macDmgUrl;
  final String? winZipUrl;
  final String? errorMessage;
}

/// Checks GitHub Releases API for newer versions of NEXORA and resolves direct
/// macOS (.dmg) and Windows (.zip) installer download links.
class NexoraUpdaterService {
  NexoraUpdaterService._();

  static Future<NexoraUpdateInfo> checkForUpdates({
    String githubRepo = kNexoraDefaultGithubRepo,
  }) async {
    final cleanRepo = githubRepo.trim().replaceAll(RegExp(r'^/+|/+$'), '');
    final uri = Uri.parse(
      'https://api.github.com/repos/$cleanRepo/releases/latest',
    );
    try {
      final res = await http.get(
        uri,
        headers: const <String, String>{
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'Nexora-App/$kNexoraAppVersion',
        },
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 404) {
        return NexoraUpdateInfo(
          currentVersion: kNexoraAppVersion,
          latestVersion: kNexoraAppVersion,
          hasUpdate: false,
          releaseName: 'NEXORA v$kNexoraAppVersion',
          releaseNotes: 'คุณกำลังใช้งานเวอร์ชันล่าสุดแล้ว (ยังไม่มี Release ใหม่กว่านี้บน GitHub)',
          releaseUrl: 'https://github.com/$cleanRepo/releases',
        );
      }

      if (res.statusCode != 200) {
        return NexoraUpdateInfo(
          currentVersion: kNexoraAppVersion,
          latestVersion: kNexoraAppVersion,
          hasUpdate: false,
          releaseName: 'ไม่สามารถเชื่อมต่อ GitHub ได้',
          releaseNotes: '',
          releaseUrl: 'https://github.com/$cleanRepo/releases',
          errorMessage: 'HTTP ${res.statusCode} จาก GitHub Releases API',
        );
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] as String? ?? kNexoraAppVersion).trim();
      final latestClean = rawTag.replaceFirst(RegExp(r'^[vV]'), '');
      final name = (data['name'] as String? ?? 'NEXORA $rawTag').trim();
      final body = (data['body'] as String? ?? '').trim();
      final htmlUrl = (data['html_url'] as String? ??
              'https://github.com/$cleanRepo/releases')
          .trim();

      String? macUrl;
      String? winUrl;
      final assets = data['assets'] as List<dynamic>? ?? const <dynamic>[];
      for (final dynamic item in assets) {
        if (item is! Map<String, dynamic>) continue;
        final assetName = (item['name'] as String? ?? '').toLowerCase();
        final dlUrl = (item['browser_download_url'] as String? ?? '').trim();
        if (dlUrl.isEmpty) continue;
        if (assetName.endsWith('.dmg')) {
          macUrl = dlUrl;
        } else if (assetName.endsWith('.exe')) {
          winUrl = dlUrl;
        } else if (assetName.endsWith('.zip') && assetName.contains('win')) {
          winUrl ??= dlUrl;
        }
      }

      final hasUpdate = _compareSemver(latestClean, kNexoraAppVersion) > 0;
      return NexoraUpdateInfo(
        currentVersion: kNexoraAppVersion,
        latestVersion: latestClean,
        hasUpdate: hasUpdate,
        releaseName: name,
        releaseNotes: body.isEmpty
            ? 'อัปเดตประสิทธิภาพและฟีเจอร์ใหม่สำหรับ NEXORA'
            : body,
        releaseUrl: htmlUrl,
        macDmgUrl: macUrl,
        winZipUrl: winUrl,
      );
    } catch (e) {
      return NexoraUpdateInfo(
        currentVersion: kNexoraAppVersion,
        latestVersion: kNexoraAppVersion,
        hasUpdate: false,
        releaseName: 'ตรวจสอบอัปเดตไม่สำเร็จ',
        releaseNotes: '',
        releaseUrl: 'https://github.com/$cleanRepo/releases',
        errorMessage: 'ไม่สามารถติดต่อ GitHub ได้ในขณะนี้ ($e)',
      );
    }
  }

  static int _compareSemver(String a, String b) {
    final pa = a.split('.').map((String s) => int.tryParse(s) ?? 0).toList();
    final pb = b.split('.').map((String s) => int.tryParse(s) ?? 0).toList();
    while (pa.length < 3) {
      pa.add(0);
    }
    while (pb.length < 3) {
      pb.add(0);
    }
    for (var i = 0; i < 3; i++) {
      if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
    }
    return 0;
  }
}

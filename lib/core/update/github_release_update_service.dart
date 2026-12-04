import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class GitHubReleaseInfo {
  final String tagName;
  final String versionName;
  final String changelog;
  final String apkDownloadUrl;
  final String apkFileName;

  const GitHubReleaseInfo({
    required this.tagName,
    required this.versionName,
    required this.changelog,
    required this.apkDownloadUrl,
    required this.apkFileName,
  });
}

class GitHubReleaseUpdateService {
  static const String owner = 'grimmdai';
  static const String repo = 'comprasneso';

  Future<GitHubReleaseInfo?> checkMandatoryUpdate() async {
    if (kIsWeb || !Platform.isAndroid) return null;

    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersionName = packageInfo.version.trim();
    final currentBuildNumber = int.tryParse(packageInfo.buildNumber.trim()) ?? 0;

    final uri = Uri.parse(
      'https://api.github.com/repos/$owner/$repo/releases/latest',
    );

    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'ComprasNESO-App',
      },
    );

    if (response.statusCode != 200) {
      return null;
    }

    final Map<String, dynamic> data =
        jsonDecode(response.body) as Map<String, dynamic>;

    final rawTag = (data['tag_name'] ?? '').toString().trim();
    if (rawTag.isEmpty) return null;

    final cleanVersion = rawTag.startsWith('v') || rawTag.startsWith('V')
        ? rawTag.substring(1).trim()
        : rawTag;

    if (!_isRemoteVersionNewer(
      remoteVersion: cleanVersion,
      currentVersionName: currentVersionName,
      currentBuildNumber: currentBuildNumber,
    )) {
      return null;
    }

    final assets = (data['assets'] as List<dynamic>? ?? []);
    Map<String, dynamic>? apkAsset;

    for (final item in assets) {
      if (item is Map<String, dynamic>) {
        final name = (item['name'] ?? '').toString();
        if (name.toLowerCase().endsWith('.apk')) {
          apkAsset = item;
          break;
        }
      }
    }

    if (apkAsset == null) return null;

    final downloadUrl = (apkAsset['browser_download_url'] ?? '').toString();
    final assetName =
        (apkAsset['name'] ?? 'ComprasNESO-$cleanVersion.apk').toString();

    if (downloadUrl.isEmpty) return null;

    final body = (data['body'] ?? 'Nueva versión obligatoria disponible.')
        .toString()
        .trim();

    return GitHubReleaseInfo(
      tagName: rawTag,
      versionName: cleanVersion,
      changelog: body.isEmpty ? 'Mejoras y correcciones obligatorias.' : body,
      apkDownloadUrl: downloadUrl,
      apkFileName: assetName,
    );
  }

  bool _isRemoteVersionNewer({
    required String remoteVersion,
    required String currentVersionName,
    required int currentBuildNumber,
  }) {
    final remoteParts = _parseVersionNumbers(remoteVersion);
    final localParts = _parseVersionNumbers(currentVersionName);

    final maxLen = remoteParts.length > localParts.length
        ? remoteParts.length
        : localParts.length;

    for (int i = 0; i < maxLen; i++) {
      final r = i < remoteParts.length ? remoteParts[i] : 0;
      final l = i < localParts.length ? localParts[i] : 0;
      if (r > l) return true;
      if (r < l) return false;
    }

    final plusIndex = remoteVersion.indexOf('+');
    if (plusIndex != -1) {
      final remoteBuild =
          int.tryParse(remoteVersion.substring(plusIndex + 1).trim()) ?? 0;
      return remoteBuild > currentBuildNumber;
    }

    return false;
  }

  List<int> _parseVersionNumbers(String version) {
    final mainPart = version.split('+').first;
    return mainPart
        .split('.')
        .map((part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
  }

  Future<String> downloadApk({
    required GitHubReleaseInfo release,
    required void Function(double progress) onProgress,
  }) async {
    final dir = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final savePath = '${dir.path}/${release.apkFileName}';
    final file = File(savePath);

    final request = http.Request('GET', Uri.parse(release.apkDownloadUrl));
    request.headers['User-Agent'] = 'ComprasNESO-App';

    final client = http.Client();
    try {
      final streamedResponse = await client.send(request);
      if (streamedResponse.statusCode != 200) {
        throw Exception(
          'Error al descargar APK (${streamedResponse.statusCode})',
        );
      }

      final totalBytes = streamedResponse.contentLength ?? -1;
      int receivedBytes = 0;

      final sink = file.openWrite();
      await for (final chunk in streamedResponse.stream) {
        receivedBytes += chunk.length;
        sink.add(chunk);
        if (totalBytes > 0) {
          onProgress((receivedBytes / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();

      onProgress(1.0);
      return savePath;
    } finally {
      client.close();
    }
  }

  Future<void> installApk(String filePath) async {
    await OpenFilex.open(filePath);
  }
}

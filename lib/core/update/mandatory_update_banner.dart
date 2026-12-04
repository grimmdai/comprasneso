import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'github_release_update_service.dart';

class MandatoryUpdateOverlay extends StatefulWidget {
  final GitHubReleaseInfo release;
  final GitHubReleaseUpdateService service;

  const MandatoryUpdateOverlay({
    super.key,
    required this.release,
    required this.service,
  });

  @override
  State<MandatoryUpdateOverlay> createState() => _MandatoryUpdateOverlayState();
}

class _MandatoryUpdateOverlayState extends State<MandatoryUpdateOverlay> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _downloadedFilePath;
  String? _errorMessage;

  Future<void> _startDownload() async {
    if (_isDownloading) return;
    setState(() {
      _isDownloading = true;
      _errorMessage = null;
      _progress = 0.0;
    });

    try {
      final path = await widget.service.downloadApk(
        release: widget.release,
        onProgress: (p) {
          if (mounted) {
            setState(() => _progress = p);
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _downloadedFilePath = path;
      });
      await widget.service.installApk(path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _errorMessage = 'No se pudo descargar el APK. Revisa tu conexión e inténtalo de nuevo.';
      });
    }
  }

  Future<void> _openInstallerAgain() async {
    final path = _downloadedFilePath;
    if (path == null) return;
    try {
      await widget.service.installApk(path);
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'No se pudo abrir el instalador de Android.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentText = '${(_progress * 100).toStringAsFixed(0)}%';
    final isReadyToInstall = _downloadedFilePath != null && !_isDownloading;

    return PopScope(
      canPop: false,
      child: Material(
        color: Colors.black.withOpacity(0.82),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF15161A),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: NesoColors.primary.withOpacity(0.7),
                    width: 1.4,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: NesoColors.primary.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: NesoColors.primary.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.system_update_rounded,
                            size: 15,
                            color: NesoColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Actualización obligatoria · ${widget.release.tagName}',
                            style: const TextStyle(
                              color: NesoColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Hay una nueva versión de Compras NESO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Para seguir usando la aplicación debes descargar e instalar la versión más reciente.',
                      style: TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Changelog:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 160),
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E0F12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF282A30)),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          widget.release.changelog,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                    if (_isDownloading || _progress > 0) ...[
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isReadyToInstall
                                ? 'Descarga completada'
                                : 'Descargando ${widget.release.apkFileName}...',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            percentText,
                            style: const TextStyle(
                              color: NesoColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: _isDownloading ? (_progress > 0 ? _progress : null) : 1.0,
                          minHeight: 7,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            NesoColors.primary,
                          ),
                        ),
                      ),
                    ],
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isDownloading
                            ? null
                            : (isReadyToInstall
                                ? _openInstallerAgain
                                : _startDownload),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: NesoColors.primary,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: Icon(
                          isReadyToInstall
                              ? Icons.install_mobile_rounded
                              : Icons.download_rounded,
                        ),
                        label: Text(
                          _isDownloading
                              ? 'Descargando...'
                              : (isReadyToInstall
                                  ? 'Instalar actualización'
                                  : 'Descargar actualización'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

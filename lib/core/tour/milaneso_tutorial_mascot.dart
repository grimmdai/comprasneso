import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class MilanesoTutorialMascot extends StatefulWidget {
  final String stepId;
  final String? audioAssetPath;
  final double size;

  const MilanesoTutorialMascot({
    super.key,
    required this.stepId,
    required this.audioAssetPath,
    this.size = 132,
  });

  @override
  State<MilanesoTutorialMascot> createState() => _MilanesoTutorialMascotState();
}

class _MilanesoTutorialMascotState extends State<MilanesoTutorialMascot> {
  final AudioPlayer _player = AudioPlayer();
  final Random _random = Random();

  StreamSubscription<void>? _completeSub;
  Timer? _lipSyncTimer;
  Timer? _tailTimer;

  bool _isSpeaking = false;
  bool _isTailLooping = false;
  int _mouthFrame = 1;
  int _activeTailIndex = 1;
  int _tailFrame = 1;
  int _playSession = 0;

  @override
  void initState() {
    super.initState();
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      _finishSpeakingAndStartTail();
    });

    _startStepAudio();
  }

  @override
  void didUpdateWidget(covariant MilanesoTutorialMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stepId != widget.stepId ||
        oldWidget.audioAssetPath != widget.audioAssetPath) {
      _startStepAudio();
    }
  }

  void _stopTimers() {
    _lipSyncTimer?.cancel();
    _lipSyncTimer = null;
    _tailTimer?.cancel();
    _tailTimer = null;
  }

  Future<void> _startStepAudio() async {
    final session = ++_playSession;
    _stopTimers();

    setState(() {
      _isSpeaking = false;
      _isTailLooping = false;
      _mouthFrame = 1;
      _activeTailIndex = 1;
      _tailFrame = 1;
    });

    try {
      await _player.stop();
    } catch (_) {}

    if (!mounted || session != _playSession) return;

    final assetPath = widget.audioAssetPath?.trim() ?? '';
    if (assetPath.isEmpty) {
      _finishSpeakingAndStartTail();
      return;
    }

    _startLipSync();

    try {
      await _player.play(AssetSource(assetPath));
    } catch (_) {
      if (!mounted || session != _playSession) return;
      _finishSpeakingAndStartTail();
    }
  }

  void _startLipSync() {
    _lipSyncTimer?.cancel();
    _tailTimer?.cancel();
    setState(() {
      _isSpeaking = true;
      _isTailLooping = false;
      _mouthFrame = 2;
    });

    _lipSyncTimer = Timer.periodic(const Duration(milliseconds: 115), (_) {
      if (!mounted || !_isSpeaking) return;
      int nextFrame = _random.nextInt(6) + 1;
      if (nextFrame == _mouthFrame) {
        nextFrame = (nextFrame % 6) + 1;
      }
      setState(() => _mouthFrame = nextFrame);
    });
  }

  void _finishSpeakingAndStartTail() {
    _lipSyncTimer?.cancel();
    _lipSyncTimer = null;
    if (!mounted) return;

    final int finalMouthSprite = _mouthFrame.clamp(1, 6);
    setState(() {
      _isSpeaking = false;
      _mouthFrame = finalMouthSprite;
      _activeTailIndex = finalMouthSprite;
      _isTailLooping = true;
      _tailFrame = 1;
    });

    _tailTimer?.cancel();
    _tailTimer = Timer.periodic(const Duration(milliseconds: 130), (_) {
      if (!mounted || !_isTailLooping) return;
      setState(() {
        _tailFrame = (_tailFrame % 6) + 1;
      });
    });
  }

  String _activeSpriteAsset() {
    if (_isTailLooping) {
      final tailNumber = _activeTailIndex.clamp(1, 6);
      return 'assets/sprites/tail${tailNumber}_sprites/tail_sprite_$_tailFrame.png';
    }
    return 'assets/sprites/mouth_sprites/mouth_sprite_$_mouthFrame.png';
  }

  @override
  void dispose() {
    _playSession++;
    _stopTimers();
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asset = _activeSpriteAsset();

    return GestureDetector(
      onTap: _startStepAudio,
      child: Container(
        width: widget.size,
        height: widget.size + 18,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.28),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isSpeaking
                ? NesoColors.primary.withOpacity(0.85)
                : Colors.white.withOpacity(0.14),
            width: _isSpeaking ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Image.asset(
                asset,
                gaplessPlayback: true,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.pets_rounded,
                  color: Colors.amber,
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isSpeaking
                      ? Icons.graphic_eq_rounded
                      : Icons.replay_rounded,
                  size: 12,
                  color: _isSpeaking ? NesoColors.primary : Colors.white70,
                ),
                const SizedBox(width: 4),
                Text(
                  _isSpeaking ? 'Hablando' : 'Repetir',
                  style: TextStyle(
                    color: _isSpeaking ? NesoColors.primary : Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

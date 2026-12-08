import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class MilanesoTutorialMascot extends StatefulWidget {
  final String stepId;
  final String? audioAssetPath;
  final double size;

  const MilanesoTutorialMascot({
    super.key,
    required this.stepId,
    required this.audioAssetPath,
    this.size = 76,
  });

  @override
  State<MilanesoTutorialMascot> createState() => _MilanesoTutorialMascotState();
}

class _MilanesoTutorialMascotState extends State<MilanesoTutorialMascot> {
  final AudioPlayer _player = AudioPlayer();
  final Random _random = Random();

  StreamSubscription<PlayerState>? _stateSub;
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
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      if (state == PlayerState.playing && !_isSpeaking && !_isTailLooping) {
        _startLipSync();
      } else if ((state == PlayerState.completed || state == PlayerState.stopped) &&
          _isSpeaking) {
        _finishSpeakingAndStartTail();
      }
    });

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
    _stateSub?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asset = _activeSpriteAsset();

    return GestureDetector(
      onTap: () {
        if (!_isSpeaking) {
          _startStepAudio();
        }
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Image.asset(
          asset,
          gaplessPlayback: true,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.pets_rounded,
            color: Colors.amber,
            size: 40,
          ),
        ),
      ),
    );
  }
}

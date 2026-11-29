import 'dart:async';
import 'package:flutter/material.dart';
import '../models/trainer.dart';
import '../services/app_update_service.dart';
import '../services/gym_database.dart';
import '../widgets/poke_theme.dart';

class BootLoadingScreen extends StatefulWidget {
  final Trainer trainer;
  final VoidCallback onReady;

  const BootLoadingScreen({
    super.key,
    required this.trainer,
    required this.onReady,
  });

  @override
  State<BootLoadingScreen> createState() => _BootLoadingScreenState();
}

class _BootLoadingScreenState extends State<BootLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  double _progress = 0.0;
  String _statusLabel = 'Preparing Pocket Bump...';
  bool _started = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _runPreload());
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _completeBoot() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onReady();
  }

  Future<void> _runPreload() async {
    final trainer = widget.trainer;
    final List<({String path, String stage})> queue = [];
    final Set<String> seen = {};

    void addAsset(String path, String stage) {
      if (path.isEmpty || !seen.add(path)) return;
      queue.add((path: path, stage: stage));
    }

    // 1. Essential Hub & UI screens
    addAsset(
      trainer.party.isEmpty
          ? 'assets/images/bg_starter_select.png'
          : 'assets/images/home_bg.png',
      'Loading Hub & Core UI...',
    );
    addAsset('assets/images/bg_pokemon_center.png', 'Loading Hub & Core UI...');
    addAsset('assets/images/nurse_joy.png', 'Loading Hub & Core UI...');
    addAsset('assets/images/bg_poke_mart.png', 'Loading Hub & Core UI...');
    addAsset('assets/images/bg_pokemon_league.png', 'Loading Hub & Core UI...');
    addAsset('assets/images/bg_pokedex.png', 'Loading Hub & Core UI...');
    addAsset('assets/images/bg_pc_storage.png', 'Loading Hub & Core UI...');
    addAsset('assets/images/bg_pokemon_lab.png', 'Loading Hub & Core UI...');
    addAsset('assets/images/balls/poke_ball.png', 'Loading Hub & Core UI...');

    // 2. Trainer avatar + Active party sprites + Earned region badges
    addAsset(
      'assets/images/trainers/${trainer.avatar.id}_front.png',
      'Loading Party Sprites...',
    );
    addAsset(
      'assets/images/trainers/${trainer.avatar.id}_back_0.png',
      'Loading Party Sprites...',
    );
    for (final mon in trainer.party) {
      addAsset(mon.spriteAsset, 'Loading Party Sprites...');
      addAsset(mon.backSpriteAsset, 'Loading Party Sprites...');
    }
    for (final gym in GymDatabase.gymsForRegion(trainer.activeRegion)) {
      if (trainer.isGymCleared(gym.id)) {
        addAsset(gym.badgeAsset, 'Loading Party Sprites...');
      }
    }

    // 3. Core Wild Battle Arenas
    for (final arena in const [
      'assets/images/battle_bg_route.png',
      'assets/images/battle_bg_forest.png',
      'assets/images/battle_bg_cave.png',
      'assets/images/battle_bg_beach.png',
      'assets/images/battle_bg_urban.png',
    ]) {
      addAsset(arena, 'Warming Battle Arenas...');
    }

    final int total = queue.length;
    if (total == 0) {
      _completeBoot();
      return;
    }

    final Stopwatch elapsed = Stopwatch()..start();
    final Timer watchdog = Timer(const Duration(seconds: 7), _completeBoot);
    const int batchSize = 3;

    try {
      for (int i = 0; i < total; i += batchSize) {
        if (!mounted || _finished) break;
        final int end = (i + batchSize < total) ? i + batchSize : total;
        final batch = queue.sublist(i, end);

        if (mounted) {
          setState(() {
            _statusLabel = batch.first.stage;
          });
        }

        await Future.wait(
          batch.map((item) async {
            if (!mounted) return;
            try {
              await precacheImage(AssetImage(item.path), context)
                  .timeout(const Duration(milliseconds: 2200));
            } catch (_) {}
          }),
        );

        if (!mounted || _finished) break;
        setState(() {
          _progress = (end / total).clamp(0.0, 1.0);
        });
        await Future.delayed(const Duration(milliseconds: 16));
      }
    } finally {
      watchdog.cancel();
    }

    if (!mounted || _finished) return;
    setState(() {
      _progress = 1.0;
      _statusLabel = 'Ready!';
    });
    final int remainingMs = 1150 - elapsed.elapsedMilliseconds;
    await Future.delayed(
      Duration(milliseconds: remainingMs > 160 ? remainingMs : 160),
    );
    _completeBoot();
  }

  @override
  Widget build(BuildContext context) {
    final int pct = (_progress * 100).round().clamp(0, 100);
    return Scaffold(
      backgroundColor: const Color(0xFF050C24),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF132046),
              Color(0xFF050C24),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final double scale = 0.94 + 0.08 * _pulseController.value;
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: Container(
                        width: 92,
                        height: 92,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.22),
                            width: 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: PokeColors.pokeRed.withOpacity(0.32),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/balls/poke_ball.png',
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.none,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.catching_pokemon,
                            color: Colors.white,
                            size: 52,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'POCKET BUMP',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Text(
                        'v${AppUpdateService.currentVersion}',
                        style: const TextStyle(
                          color: Color(0xFFB8D4FF),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: _progress,
                        minHeight: 8,
                        backgroundColor: Colors.white.withOpacity(0.12),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF42A5F5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _statusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFD2E2FF),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$pct%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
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

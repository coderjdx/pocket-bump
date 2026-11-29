import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'models/trainer.dart';
import 'screens/boot_loading_screen.dart';
import 'screens/starter_select_screen.dart';
import 'screens/home_screen.dart';
import 'widgets/poke_theme.dart';
import 'services/connectivity_service.dart';
import 'services/pvp_link_service.dart';
import 'services/sound_service.dart';
import 'services/step_counter_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    PaintingBinding.instance.imageCache.maximumSize = 80;
    PaintingBinding.instance.imageCache.maximumSizeBytes = 48 * 1024 * 1024;
  }
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await ConnectivityService.instance.init();
  await PvpDeviceIdentity.loadOrInit();
  await SoundService.instance.init();
  final savedTrainer = await Trainer.loadOrCreate();
  runApp(PocketBumpApp(initialTrainer: savedTrainer));
}

class PocketBumpApp extends StatefulWidget {
  final Trainer initialTrainer;

  const PocketBumpApp({super.key, required this.initialTrainer});

  @override
  State<PocketBumpApp> createState() => _PocketBumpAppState();
}

class _PocketBumpAppState extends State<PocketBumpApp> with WidgetsBindingObserver {
  bool _bootComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    SoundService.instance.handleAppLifecycle(state);
    if (state == AppLifecycleState.resumed) {
      ConnectivityService.instance.refresh(force: true);
      StepCounterService.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<Trainer>.value(
      value: widget.initialTrainer,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => SoundService.instance.unlockOnUserGesture(),
        child: Consumer<Trainer>(
        builder: (context, trainer, child) {
          return MaterialApp(
            title: 'Pocket Bump',
            debugShowCheckedModeBanner: false,
            theme: ThemeData.light().copyWith(
              scaffoldBackgroundColor: PokeColors.canvasCream,
              primaryColor: PokeColors.pokeRed,
              textTheme: ThemeData.light().textTheme.copyWith(
                bodyMedium: const TextStyle(
                  color: PokeColors.inkDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
              colorScheme: const ColorScheme.light(
                primary: PokeColors.pokeRed,
                secondary: PokeColors.badgeGold,
                surface: PokeColors.creamSurface,
              ),
              dialogTheme: DialogThemeData(
                backgroundColor: PokeColors.creamSurface,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              bottomSheetTheme: const BottomSheetThemeData(
                backgroundColor: PokeColors.creamSurface,
                surfaceTintColor: Colors.transparent,
              ),
              snackBarTheme: const SnackBarThemeData(
                backgroundColor: PokeColors.inkDark,
                contentTextStyle: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: !_bootComplete
                  ? BootLoadingScreen(
                      key: const ValueKey('boot_loading'),
                      trainer: trainer,
                      onReady: () {
                        if (mounted && !_bootComplete) {
                          setState(() => _bootComplete = true);
                        }
                      },
                    )
                  : (trainer.party.isEmpty
                      ? const StarterSelectScreen(
                          key: ValueKey('starter_select'),
                        )
                      : const HomeScreen(
                          key: ValueKey('home_screen'),
                        )),
            ),
            builder: (context, child) {
              if (child == null) return const SizedBox.shrink();
              final mediaQuery = MediaQuery.of(context);
              final screenWidth = mediaQuery.size.width;
              final screenHeight = mediaQuery.size.height;

              // On mobile phones (portrait), adjust to phone's resolution directly
              if (screenWidth <= 500) return child;

              // On wide screens (e.g. desktop/web preview), frame in a sleek portrait phone viewport
              // that dynamically scales to the available window height so no scrolling is required
              final containerHeight = (screenHeight * 0.94).clamp(560.0, 840.0);
              final containerWidth = (containerHeight * (9.0 / 19.5)).clamp(320.0, 420.0);

              return Scaffold(
                backgroundColor: const Color(0xFF121217),
                body: Center(
                  child: Container(
                    width: containerWidth,
                    height: containerHeight,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white12, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 24,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: child,
                  ),
                ),
              );
            },
          );
        },
      ),
      ),
    );
  }
}

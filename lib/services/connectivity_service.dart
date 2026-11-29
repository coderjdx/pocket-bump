import 'dart:async';
import 'package:flutter/foundation.dart';
import 'pvp_transport.dart';

/// Tracks live online/offline connectivity across Web/iOS PWA and Android/IO
/// so online-only features gracefully switch into Offline Mode without
/// hanging or triggering retry storms.
class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  final ValueNotifier<bool> isOnlineListenable = ValueNotifier<bool>(true);
  bool _initialized = false;
  DateTime? _lastProbeAt;
  Future<bool>? _inFlightProbe;

  bool get isOnline => isOnlineListenable.value;
  bool get isOffline => !isOnlineListenable.value;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    _setOnline(isNavigatorOnline());
    listenWebConnectivity(onChanged: _setOnline);
    // Run non-blocking reachability probe on IO/Android right away.
    unawaited(refresh(force: true));
  }

  void _setOnline(bool value) {
    if (isOnlineListenable.value != value) {
      isOnlineListenable.value = value;
    }
  }

  void markOffline() => _setOnline(false);

  void markOnline() {
    if (isNavigatorOnline()) {
      _setOnline(true);
    }
  }

  Future<bool> refresh({bool force = false}) async {
    if (!isNavigatorOnline()) {
      _setOnline(false);
      return false;
    }
    if (kIsWeb) {
      _setOnline(true);
      return true;
    }
    final now = DateTime.now();
    if (!force &&
        _lastProbeAt != null &&
        now.difference(_lastProbeAt!) < const Duration(seconds: 3)) {
      return isOnline;
    }
    if (_inFlightProbe != null) {
      return _inFlightProbe!;
    }
    final completer = Completer<bool>();
    _inFlightProbe = completer.future;
    try {
      final online = await probeNetworkReachability();
      _lastProbeAt = DateTime.now();
      _setOnline(online);
      completer.complete(online);
      return online;
    } catch (_) {
      _lastProbeAt = DateTime.now();
      _setOnline(false);
      completer.complete(false);
      return false;
    } finally {
      _inFlightProbe = null;
    }
  }
}

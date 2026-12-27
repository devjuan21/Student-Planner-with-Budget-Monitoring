import 'package:flutter/foundation.dart';

/// Lightweight startup performance tracker active only in debug/profile builds
/// when `main()` invokes [markMainStart].
///
/// Silent in release builds and in isolated widget tests where `main()` was
/// not executed.
abstract final class StartupPerfTracker {
  static final Stopwatch _bootWatch = Stopwatch();
  static bool _firstFrameLogged = false;
  static bool _splashVisibleLogged = false;
  static bool _dashboardInteractiveLogged = false;

  static bool get _isActive => !kReleaseMode && _bootWatch.isRunning;

  static void markMainStart() {
    if (kReleaseMode) return;
    _bootWatch
      ..reset()
      ..start();
    _firstFrameLogged = false;
    _splashVisibleLogged = false;
    _dashboardInteractiveLogged = false;
    debugPrint('[KHEYORI-PERF] main_start=0ms');
  }

  static int get elapsedMs => _bootWatch.elapsedMilliseconds;

  static void markFirstFlutterFrame() {
    if (!_isActive || _firstFrameLogged) return;
    _firstFrameLogged = true;
    debugPrint('[KHEYORI-PERF] first_flutter_frame=${elapsedMs}ms');
  }

  static void markSplashVisible() {
    if (!_isActive || _splashVisibleLogged) return;
    _splashVisibleLogged = true;
    debugPrint('[KHEYORI-PERF] branded_splash_visible=${elapsedMs}ms');
  }

  static void logStage(String stage, int durationMs) {
    if (!_isActive) return;
    debugPrint(
      '[KHEYORI-PERF] stage=$stage duration=${durationMs}ms at=${elapsedMs}ms',
    );
  }

  static void markDashboardInteractive() {
    if (!_isActive || _dashboardInteractiveLogged) return;
    _dashboardInteractiveLogged = true;
    debugPrint('[KHEYORI-PERF] dashboard_interactive=${elapsedMs}ms');
  }
}

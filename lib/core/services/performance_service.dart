import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Lightweight frame metrics for development and profile builds.
///
/// It uses Flutter's engine timing batches instead of adding work to every
/// widget build. The latest values are available to diagnostics and slow
/// frames are reported only in debug mode.
class PerformanceService {
  PerformanceService._();

  static final instance = PerformanceService._();

  Duration lastBuildDuration = Duration.zero;
  Duration lastRasterDuration = Duration.zero;
  int slowFrameCount = 0;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addTimingsCallback(_onTimings);
  }

  void _onTimings(List<ui.FrameTiming> timings) {
    for (final timing in timings) {
      lastBuildDuration = timing.buildDuration;
      lastRasterDuration = timing.rasterDuration;
      if (timing.buildDuration > const Duration(milliseconds: 16) ||
          timing.rasterDuration > const Duration(milliseconds: 16)) {
        slowFrameCount++;
      }
    }
    if (kDebugMode && timings.any(_isSlow)) {
      debugPrint(
        'FlowPilot performance: ${timings.length} frame(s), '
        'build ${lastBuildDuration.inMicroseconds / 1000}ms, '
        'raster ${lastRasterDuration.inMicroseconds / 1000}ms',
      );
    }
  }

  bool _isSlow(ui.FrameTiming timing) =>
      timing.buildDuration > const Duration(milliseconds: 16) ||
      timing.rasterDuration > const Duration(milliseconds: 16);
}

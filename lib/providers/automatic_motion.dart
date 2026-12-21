import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ignore startup and isolated stalls. Count both UI and raster work against
/// a conservative 60 Hz budget, even on high-refresh displays.
class SlowFrameDetector {
  int _warmup = 60;
  int _frames = 0;
  int _slow = 0;
  int _slowWindows = 0;

  bool add(Duration build, Duration raster) {
    if (_warmup > 0) {
      _warmup--;
      return false;
    }
    const budget = Duration(microseconds: 16667);
    if (build > budget || raster > budget) _slow++;
    if (++_frames < 120) return false;
    _slowWindows = _slow >= 30 ? _slowWindows + 1 : 0;
    _slow = _frames = 0;
    return _slowWindows >= 2;
  }
}

// A downgrade lasts only while automatic mode is active, never persisted.
final automaticReducedMotionProvider =
    FutureProvider.autoDispose<bool>((ref) async {
  var disposed = false;
  ref.onDispose(() => disposed = true);
  try {
    if (Platform.isAndroid &&
        (await DeviceInfoPlugin().androidInfo).isLowRamDevice) {
      return true;
    }
  } on Exception {
    // Frame timings are also available without device information.
  }
  if (disposed || kDebugMode) return false;
  final binding = SchedulerBinding.instance;
  final result = Completer<bool>();
  final detector = SlowFrameDetector();
  void sample(List<FrameTiming> frames) {
    if (result.isCompleted ||
        binding.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    for (final frame in frames) {
      if (detector.add(frame.buildDuration, frame.rasterDuration)) {
        result.complete(true);
        return;
      }
    }
  }

  binding.addTimingsCallback(sample);
  ref.onDispose(() {
    if (!result.isCompleted) result.complete(false);
  });
  try {
    return await result.future;
  } finally {
    binding.removeTimingsCallback(sample);
  }
});

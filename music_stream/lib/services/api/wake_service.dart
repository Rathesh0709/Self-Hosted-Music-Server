import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';

/// Wakes the backend PC when it has gone to sleep.
///
/// The server suspends itself after a period of inactivity (see the backend
/// power manager). When the app then tries to reach it the request fails with a
/// connection error; calling [ensureAwake] pings the always-on Wake-on-LAN
/// agent ([AppConstants.wakeUrl]) and polls the backend's `/health` until it is
/// reachable again, so the caller can retry.
class WakeService {
  WakeService._();
  static final WakeService instance = WakeService._();

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
  ));

  /// True while a wake + health-poll cycle is in progress (drives a UI banner).
  final ValueNotifier<bool> isWaking = ValueNotifier(false);

  Future<bool>? _inFlight;

  /// Wakes the PC only when [url] targets our backend host AND it is currently
  /// unreachable. Returns true if a wake happened and the server is now back —
  /// the signal for the caller to retry. Returns false if the URL isn't ours or
  /// the server was already up (so a failure there isn't a sleep problem and
  /// shouldn't be retried).
  Future<bool> wakeIfBackend(String? url) async {
    if (!_isBackendUrl(url)) return false;
    if (await _healthy()) return false;
    return ensureAwake();
  }

  bool _isBackendUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final target = Uri.tryParse(url);
    final base = Uri.tryParse(AppConstants.baseUrl);
    return target != null && base != null && target.host == base.host;
  }

  /// Wakes the server (if needed) and resolves true once `/health` responds.
  /// De-duplicates concurrent callers so we only wake once per outage.
  Future<bool> ensureAwake() {
    return _inFlight ??= _run()..whenComplete(() => _inFlight = null);
  }

  Future<bool> _run() async {
    // Already up? Skip the wake entirely.
    if (await _healthy()) return true;

    isWaking.value = true;
    try {
      try {
        await _dio.get(AppConstants.wakeUrl);
      } catch (_) {
        // The agent may not reply in a normal way — that's fine, the magic
        // packet is what matters. Continue to poll for the server coming up.
      }

      // Poll for up to ~90s while the machine boots and the backend restarts.
      for (var i = 0; i < 30; i++) {
        await Future.delayed(const Duration(seconds: 3));
        if (await _healthy()) return true;
      }
      return false;
    } finally {
      isWaking.value = false;
    }
  }

  Future<bool> _healthy() async {
    try {
      final res = await _dio.get(AppConstants.healthUrl);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Lightweight cooperative async mutex to prevent concurrent read-modify-write
/// races on local caches and synchronization queues.
class AsyncLock {
  Future<void> _tail = Future<void>.value();

  Future<T> synchronized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        final result = await action();
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }
}

/// Deduplicates simultaneous identical reads (single-flight) and caches the
/// response for a short [ttl] to eliminate redundant parallel queries across controllers.
class RequestCoalescer<T> {
  final Duration ttl;
  final Map<String, Future<T>> _inFlight = {};
  final Map<String, _CacheEntry<T>> _cache = {};

  RequestCoalescer({this.ttl = const Duration(seconds: 8)});

  Future<R> run<R>(
    String key,
    Future<R> Function() fetcher, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = _cache[key];
      if (cached != null && DateTime.now().difference(cached.storedAt) < ttl) {
        return cached.value as R;
      }
    }

    final existing = _inFlight[key];
    if (existing != null) {
      return (await existing) as R;
    }

    final future = fetcher().then((value) {
      _cache[key] = _CacheEntry<T>(value: value as T, storedAt: DateTime.now());
      _inFlight.remove(key);
      return value as T;
    }).catchError((Object err, StackTrace st) {
      _inFlight.remove(key);
      Error.throwWithStackTrace(err, st);
    });

    _inFlight[key] = future;
    return (await future) as R;
  }

  void invalidate(String key) {
    _cache.remove(key);
  }

  void invalidatePrefix(String prefix) {
    _cache.removeWhere((k, _) => k.startsWith(prefix));
  }

  void clear() {
    _cache.clear();
  }
}

class _CacheEntry<T> {
  final T value;
  final DateTime storedAt;

  _CacheEntry({required this.value, required this.storedAt});
}

/// Retries transient failures (timeouts, 429 rate-limits, 5xx errors, sockets)
/// using exponential backoff with full jitter. Never retries 400/401/403/404 errors.
class RetryPolicy {
  static final _rand = Random();

  static Future<T> execute<T>(
    Future<T> Function() operation, {
    int maxAttempts = 3,
    Duration initialDelay = const Duration(milliseconds: 250),
    Duration timeout = const Duration(seconds: 20),
    bool Function(Object error)? shouldRetry,
  }) async {
    int attempt = 0;
    while (true) {
      attempt++;
      try {
        return await operation().timeout(timeout);
      } catch (e) {
        final retryable = shouldRetry != null ? shouldRetry(e) : _isDefaultRetryable(e);
        if (!retryable || attempt >= maxAttempts) {
          rethrow;
        }
        final baseMs = initialDelay.inMilliseconds * (1 << (attempt - 1));
        final jitterMs = _rand.nextInt((baseMs ~/ 2).clamp(1, 500));
        await Future<void>.delayed(Duration(milliseconds: baseMs + jitterMs));
      }
    }
  }

  static bool isDefaultRetryable(Object e) => _isDefaultRetryable(e);

  static bool _isDefaultRetryable(Object e) {
    if (e is TimeoutException) return true;
    final msg = e.toString().toLowerCase();
    // Never retry client validation, auth, or permission errors
    if (msg.contains('400') ||
        msg.contains('401') ||
        msg.contains('403') ||
        msg.contains('404') ||
        msg.contains('42501') ||
        msg.contains('23505') ||
        msg.contains('23503') ||
        msg.contains('pgrst202') ||
        msg.contains('invalid login')) {
      return false;
    }
    return msg.contains('timeout') ||
        msg.contains('socket') ||
        msg.contains('connection') ||
        msg.contains('503') ||
        msg.contains('502') ||
        msg.contains('504') ||
        msg.contains('429') ||
        msg.contains('temporarily unavailable');
  }
}

/// Cryptographic credential hashing helper so local offline fallback auth never
/// persists plaintext passwords in SharedPreferences.
class CredentialHasher {
  static final _rand = Random.secure();

  static String generateSalt() {
    final bytes = List<int>.generate(16, (_) => _rand.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String hashPassword(String password, String salt) {
    final input = utf8.encode('$salt:$password');
    final digest = sha256.convert(input);
    return '$salt\$${digest.toString()}';
  }

  static bool verifyPassword(String password, String storedHash) {
    final parts = storedHash.split('\$');
    if (parts.length != 2) return false;
    final expected = hashPassword(password, parts[0]);
    if (expected.length != storedHash.length) return false;
    int diff = 0;
    for (int i = 0; i < expected.length; i++) {
      diff |= expected.codeUnitAt(i) ^ storedHash.codeUnitAt(i);
    }
    return diff == 0;
  }
}

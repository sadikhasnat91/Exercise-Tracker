import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/concurrency_utils.dart';

/// Represents an offline/pending mutation waiting to synchronize with Supabase.
class PendingSyncOp {
  final String id;
  final String userId;
  final String entityType; // profile, goal, exercise, program, routine, session, weight, food, reminder
  final String action; // upsert | delete
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  PendingSyncOp({
    required this.id,
    required this.userId,
    required this.entityType,
    required this.action,
    required this.payload,
    required this.createdAt,
  });

  factory PendingSyncOp.fromJson(Map<String, dynamic> json) {
    return PendingSyncOp(
      id: json['id'] as String,
      userId: json['user_id'] as String? ?? 'local-user-id',
      entityType: json['entity_type'] as String,
      action: json['action'] as String,
      payload: Map<String, dynamic>.from(json['payload'] as Map? ?? {}),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'entity_type': entityType,
      'action': action,
      'payload': payload,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// Dedicated local persistence layer backed by SharedPreferences.
/// Serializes queue mutations via [AsyncLock] to prevent concurrent race conditions.
class LocalStorageService {
  static final LocalStorageService _instance = LocalStorageService._internal();
  factory LocalStorageService() => _instance;
  LocalStorageService._internal();

  SharedPreferences? _prefs;
  final AsyncLock _queueLock = AsyncLock();
  final pendingCount = 0.obs;
  final isSyncing = false.obs;
  final lastSyncAt = Rxn<DateTime>();

  Future<SharedPreferences> get prefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<void> init() async {
    final p = await prefs;
    final ops = await getPendingSyncOps();
    pendingCount.value = ops.length;
    final lastStr = p.getString('last_sync_at');
    if (lastStr != null) {
      lastSyncAt.value = DateTime.tryParse(lastStr);
    }
  }

  // ==========================================
  // AUTH & SESSION CACHE
  // ==========================================
  Future<void> setLoggedIn(bool value, {String? userId}) async {
    final p = await prefs;
    await p.setBool('is_logged_in', value);
    if (userId != null) {
      await p.setString('cached_user_id', userId);
    } else if (!value) {
      await p.remove('cached_user_id');
    }
  }

  Future<bool> getLoggedIn() async {
    final p = await prefs;
    return p.getBool('is_logged_in') ?? false;
  }

  bool getLoggedInSync() {
    return _prefs?.getBool('is_logged_in') ?? false;
  }

  Future<String?> getCachedUserId() async {
    final p = await prefs;
    return p.getString('cached_user_id');
  }

  String? getCachedUserIdSync() {
    return _prefs?.getString('cached_user_id');
  }

  Future<void> clearUserSessionCache() async {
    final p = await prefs;
    await p.setBool('is_logged_in', false);
    await p.remove('cached_user_id');
  }

  // ==========================================
  // GENERIC KEY-VALUE CACHE HELPERS
  // ==========================================
  Future<void> writeString(String key, String value) async {
    final p = await prefs;
    await p.setString(key, value);
  }

  Future<String?> readString(String key) async {
    final p = await prefs;
    return p.getString(key);
  }

  Future<void> removeKey(String key) async {
    final p = await prefs;
    await p.remove(key);
  }

  // ==========================================
  // PENDING SYNC QUEUE MANAGEMENT (LOCK-PROTECTED)
  // ==========================================
  static const String _pendingQueueKey = 'pending_sync_queue';

  Future<List<PendingSyncOp>> getPendingSyncOps() async {
    final p = await prefs;
    final raw = p.getString(_pendingQueueKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => PendingSyncOp.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> enqueuePendingSync(PendingSyncOp op) {
    return _queueLock.synchronized(() async {
      final p = await prefs;
      final ops = await getPendingSyncOps();
      // Deduplicate: replace any earlier pending operation for same userId + entityType + id
      ops.removeWhere(
        (existing) => existing.userId == op.userId && existing.entityType == op.entityType && existing.id == op.id,
      );
      ops.add(op);
      await p.setString(_pendingQueueKey, jsonEncode(ops.map((e) => e.toJson()).toList()));
      pendingCount.value = ops.length;
    });
  }

  Future<void> replacePendingSyncOps(List<PendingSyncOp> ops) {
    return _queueLock.synchronized(() async {
      final p = await prefs;
      await p.setString(_pendingQueueKey, jsonEncode(ops.map((e) => e.toJson()).toList()));
      pendingCount.value = ops.length;
    });
  }

  Future<void> markSyncedNow() async {
    final p = await prefs;
    final now = DateTime.now();
    await p.setString('last_sync_at', now.toIso8601String());
    lastSyncAt.value = now;
  }
}

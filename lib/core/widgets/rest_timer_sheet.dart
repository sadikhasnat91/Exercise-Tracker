import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'animated_progress_ring.dart';

/// Interactive athletic rest timer with radial countdown ring and quick-time controls.
class RestTimerSheet extends StatefulWidget {
  final int initialSeconds;
  final VoidCallback onDismiss;
  final VoidCallback? onComplete;

  const RestTimerSheet({
    super.key,
    this.initialSeconds = 90,
    required this.onDismiss,
    this.onComplete,
  });

  static void show(
    BuildContext context, {
    int initialSeconds = 90,
    VoidCallback? onComplete,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (_) => RestTimerSheet(
        initialSeconds: initialSeconds,
        onDismiss: () => Navigator.of(context).pop(),
        onComplete: onComplete,
      ),
    );
  }

  @override
  State<RestTimerSheet> createState() => _RestTimerSheetState();
}

class _RestTimerSheetState extends State<RestTimerSheet> {
  late int _totalSeconds;
  late int _remainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.initialSeconds;
    _remainingSeconds = widget.initialSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        _timer?.cancel();
        widget.onComplete?.call();
        widget.onDismiss();
      }
    });
  }

  void _adjustTime(int delta) {
    setState(() {
      _remainingSeconds = (_remainingSeconds + delta).clamp(5, 600);
      if (_remainingSeconds > _totalSeconds) {
        _totalSeconds = _remainingSeconds;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalSeconds > 0 ? (_remainingSeconds / _totalSeconds) : 0.0;
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.borderLight, width: 1.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderFocus,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'REST RECOVERY INTERVAL',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: AppColors.textMuted, size: 20),
                onPressed: widget.onDismiss,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Radial Timer Visual
          AnimatedProgressRing(
            progress: progress,
            size: 150,
            strokeWidth: 8,
            gradientColors: const [AppColors.amber, AppColors.accent],
            centerWidget: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$mins:$secs',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                    fontFamily: 'monospace',
                    letterSpacing: -1.0,
                  ),
                ),
                const Text(
                  'REMAINING',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Quick Time Adjustments
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildTimeAdjustButton('-15s', () => _adjustTime(-15)),
              const SizedBox(width: 12),
              _buildTimeAdjustButton('+30s', () => _adjustTime(30)),
              const SizedBox(width: 12),
              _buildTimeAdjustButton('+60s', () => _adjustTime(60)),
            ],
          ),

          const SizedBox(height: 20),

          // Skip / Done Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.cardSolidLight,
                foregroundColor: AppColors.textPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.borderLight),
                ),
              ),
              onPressed: widget.onDismiss,
              icon: const Icon(Icons.skip_next_rounded, size: 20, color: AppColors.accent),
              label: const Text(
                'SKIP REST & START SET',
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeAdjustButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.cardSolid,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.accent,
          ),
        ),
      ),
    );
  }
}


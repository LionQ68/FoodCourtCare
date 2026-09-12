import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';

class CountdownTimerWidget extends StatefulWidget {
  final String expiresAt;
  final VoidCallback onExpired;

  const CountdownTimerWidget({
    super.key,
    required this.expiresAt,
    required this.onExpired,
  });

  @override
  State<CountdownTimerWidget> createState() => _CountdownTimerWidgetState();
}

class _CountdownTimerWidgetState extends State<CountdownTimerWidget> {
  Timer? _timer;
  int _secondsRemaining = 0;

  @override
  void initState() {
    super.initState();
    _calculateSeconds();
    _startTimer();
  }

  @override
  void didUpdateWidget(CountdownTimerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expiresAt != widget.expiresAt) {
      _calculateSeconds();
      _startTimer();
    }
  }

  void _calculateSeconds() {
    final expiry = DateTime.tryParse(widget.expiresAt);
    if (expiry != null) {
      final diff = expiry.difference(DateTime.now()).inSeconds;
      _secondsRemaining = diff > 0 ? diff : 0;
    } else {
      _secondsRemaining = 0;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (_secondsRemaining <= 0) {
      widget.onExpired();
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
        widget.onExpired();
      }
    });
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = _formatTime(_secondsRemaining);
    final isUrgent = _secondsRemaining < 60;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isUrgent ? const Color(0xFFFEE2E2) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isUrgent ? const Color(0xFFFCA5A5) : const Color(0xFFFFEDD5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.access_time_filled_rounded,
            color: isUrgent ? Colors.red : Colors.orange[800],
            size: 16,
          ),
          const SizedBox(width: 6),
          const Text(
            'กรุณาชำระเงินภายใน ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTheme.textDarkGray,
            ),
          ),
          Text(
            timeStr,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isUrgent ? Colors.red : Colors.orange[900],
            ),
          ),
        ],
      ),
    );
  }
}

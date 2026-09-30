import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/api_client.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'web_push.dart';

class PushControls extends ConsumerStatefulWidget {
  const PushControls({super.key});
  @override
  ConsumerState<PushControls> createState() => _PushControlsState();
}

class _PushControlsState extends ConsumerState<PushControls> {
  bool _busy = false;
  Future<void> _change(bool enable) async {
    if (_busy) return;
    setState(() => _busy = true);
    final userId = ref.read(authProvider)?.id;
    final api = ref.read(apiClientProvider).dio;
    try {
      if (enable) {
        await requestWebPushPermission();
        final config = (await api.get('/notifications/push/config')).data;
        if (config['enabled'] != true) {
          throw StateError('เซิร์ฟเวอร์ยังไม่ได้ตั้งค่า Push');
        }
        final subscription = jsonDecode(
          await enableWebPush(config['public_key'] as String),
        );
        if (!mounted || ref.read(authProvider)?.id != userId) {
          await disableWebPush();
          return;
        }
        await api.post('/notifications/push', data: subscription);
      } else {
        final endpoint = await disableWebPush();
        if (endpoint.isNotEmpty &&
            mounted &&
            ref.read(authProvider)?.id == userId) {
          await api.delete('/notifications/push', data: {'endpoint': endpoint});
        }
      }
      if (mounted && ref.read(authProvider)?.id == userId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enable
                  ? 'เปิด Push สำหรับเบราว์เซอร์นี้แล้ว'
                  : 'ปิด Push สำหรับเบราว์เซอร์นี้แล้ว',
            ),
          ),
        );
      }
    } catch (_) {
      if (enable) {
        try {
          await disableWebPush();
        } catch (_) {}
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'ตั้งค่า Push ไม่สำเร็จ กรุณาตรวจสิทธิ์เบราว์เซอร์ HTTPS และการตั้งค่าเซิร์ฟเวอร์',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<bool>(
    enabled: !_busy,
    tooltip: 'แจ้งเตือนเมื่อปิดหน้าเว็บ',
    icon: Icon(
      _busy ? Icons.hourglass_empty : Icons.notifications_active_outlined,
    ),
    onSelected: _change,
    itemBuilder: (_) => const [
      PopupMenuItem(value: true, child: Text('เปิด Push บนเบราว์เซอร์นี้')),
      PopupMenuItem(value: false, child: Text('ปิด Push บนเบราว์เซอร์นี้')),
    ],
  );
}

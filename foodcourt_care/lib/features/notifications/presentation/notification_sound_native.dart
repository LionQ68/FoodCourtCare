import 'package:flutter/services.dart';

Future<void> playNotificationSound() => SystemSound.play(SystemSoundType.alert);

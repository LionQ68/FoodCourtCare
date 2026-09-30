import 'dart:js_interop';

@JS('AudioContext')
extension type AudioContext._(JSObject _) implements JSObject {
  external factory AudioContext();
  external JSObject get destination;
  external double get currentTime;
  external Oscillator createOscillator();
  external Gain createGain();
  external JSPromise<JSAny?> resume();
  external JSPromise<JSAny?> close();
}
extension type Oscillator._(JSObject _) implements JSObject {
  external AudioParam get frequency;
  external void connect(JSObject node);
  external void start(double time);
  external void stop(double time);
}
extension type Gain._(JSObject _) implements JSObject {
  external AudioParam get gain;
  external void connect(JSObject node);
}
extension type AudioParam._(JSObject _) implements JSObject {
  external set value(double value);
}

AudioContext? _context;
Future<void> playNotificationSound() async {
  final context = _context ??= AudioContext();
  await context.resume().toDart;
  final oscillator = context.createOscillator();
  final gain = context.createGain();
  gain.gain.value = 0.08;
  oscillator.frequency.value = 740;
  oscillator.connect(gain);
  gain.connect(context.destination);
  oscillator.start(context.currentTime);
  oscillator.stop(context.currentTime + 0.15);
}

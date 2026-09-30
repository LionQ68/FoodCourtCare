import 'dart:js_interop';

@JS('fccPushPermission')
external JSPromise<JSBoolean> _permission();
Future<void> requestWebPushPermission() async {
  await _permission().toDart;
}

@JS('fccEnablePush')
external JSPromise<JSString> _enable(JSString key);
@JS('fccDisablePush')
external JSPromise<JSString> _disable();
Future<String> enableWebPush(String key) async =>
    (await _enable(key.toJS).toDart).toDart;
Future<String> disableWebPush() async => (await _disable().toDart).toDart;

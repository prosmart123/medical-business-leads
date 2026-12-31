import 'dart:js_interop';
import 'dart:typed_data';

@JS('readVisitingCard')
external JSPromise<JSString> _readVisitingCard(JSUint8Array bytes);

@JS('cropVisitingCard')
external JSPromise<JSUint8Array> _cropVisitingCard(JSUint8Array bytes);

Future<Uint8List> cropCard(Uint8List bytes) async {
  try {
    return (await _cropVisitingCard(bytes.toJS).toDart).toDart;
  } catch (_) {
    return bytes;
  }
}

Future<String> readCardText(Uint8List bytes) async =>
    (await _readVisitingCard(bytes.toJS).toDart).toDart;

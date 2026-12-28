import 'dart:js_interop';
import 'dart:typed_data';

@JS('readVisitingCard')
external JSPromise<JSString> _readVisitingCard(JSUint8Array bytes);

Future<String> readCardText(Uint8List bytes) async =>
    (await _readVisitingCard(bytes.toJS).toDart).toDart;

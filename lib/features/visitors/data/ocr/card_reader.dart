import 'dart:typed_data';

import 'card_reader_stub.dart'
    if (dart.library.js_interop) 'card_reader_web.dart'
    as platform;

Future<String> readCardText(Uint8List bytes) => platform.readCardText(bytes);

Future<Uint8List> cropCard(Uint8List bytes) => platform.cropCard(bytes);

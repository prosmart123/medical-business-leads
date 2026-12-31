import 'dart:typed_data';

Future<String> readCardText(Uint8List bytes) async =>
    throw UnsupportedError('Card scanning is available in the web app.');

Future<Uint8List> cropCard(Uint8List bytes) async => bytes;

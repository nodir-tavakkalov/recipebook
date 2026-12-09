import 'dart:typed_data';

import 'package:flutter/painting.dart';

Future<String> savePhoto(Uint8List bytes, {required String mimeType}) async =>
    Uri.dataFromBytes(bytes, mimeType: mimeType).toString();

Future<void> deletePhoto(String imagePath) async {}

Future<ImageProvider?> storedPhoto(String imagePath) async => null;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

const _folderName = 'recipe_photos';
final _referencePattern = RegExp(r'^recipe_photos/([a-f0-9]{32}\.img)$');

Future<String> savePhoto(Uint8List bytes, {required String mimeType}) async {
  final folder = await _photoFolder();
  await folder.create(recursive: true);
  if (await FileSystemEntity.type(folder.path, followLinks: false) !=
      FileSystemEntityType.directory) {
    throw const FileSystemException('Recipe photo folder is unavailable.');
  }

  final random = Random.secure();
  final name = List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final filename = '$name.img';
  final file = File(path.join(folder.path, filename));
  await file.create(exclusive: true);
  try {
    await file.writeAsBytes(bytes, flush: true);
    return '$_folderName/$filename';
  } catch (_) {
    try {
      await file.delete();
    } on FileSystemException {
      // Preserve the original write error.
    }
    rethrow;
  }
}

Future<void> deletePhoto(String imagePath) async {
  final file = await _ownedFile(imagePath);
  if (file != null) await file.delete();
}

Future<ImageProvider?> storedPhoto(String imagePath) async {
  final file = await _ownedFile(imagePath);
  return file == null ? null : FileImage(file);
}

Future<Directory> _photoFolder() async {
  final support = await getApplicationSupportDirectory();
  return Directory(path.join(support.path, _folderName));
}

Future<File?> _ownedFile(String reference) async {
  final filename = _referencePattern.firstMatch(reference)?.group(1);
  if (filename == null) return null;

  final folder = await _photoFolder();
  if (await FileSystemEntity.type(folder.path, followLinks: false) !=
      FileSystemEntityType.directory) {
    return null;
  }
  final file = File(path.join(folder.path, filename));
  return await FileSystemEntity.type(file.path, followLinks: false) ==
          FileSystemEntityType.file
      ? file
      : null;
}

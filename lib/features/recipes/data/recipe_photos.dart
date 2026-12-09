import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';

import 'recipe_photo_storage_web.dart'
    if (dart.library.io) 'recipe_photo_storage_io.dart'
    as storage;

const _maxPhotoBytes = 3 * 1024 * 1024;
const _maxPhotoDimension = 3200;
const _photoMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

Future<Uint8List?> pickRecipePhoto() async {
  final selected = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 85,
    requestFullMetadata: false,
  );
  if (selected == null) return null;

  _validateLength(await selected.length());
  final bytes = await selected.readAsBytes();
  await _validatePhoto(bytes);
  return bytes;
}

Future<String> saveRecipePhoto(Uint8List bytes) async {
  final mimeType = await _validatePhoto(bytes);
  return storage.savePhoto(bytes, mimeType: mimeType);
}

Future<void> deleteRecipePhoto(String imagePath) =>
    storage.deletePhoto(imagePath);

ImageProvider? inlineRecipePhoto(String imagePath) {
  if (imagePath.startsWith('assets/images/')) return AssetImage(imagePath);
  if (!imagePath.startsWith('data:image/') ||
      imagePath.length > (_maxPhotoBytes + 2) ~/ 3 * 4 + 64) {
    return null;
  }

  try {
    final data = UriData.parse(imagePath);
    if (!data.isBase64 || !_photoMimeTypes.contains(data.mimeType)) return null;
    final bytes = data.contentAsBytes();
    if (bytes.isEmpty || bytes.length > _maxPhotoBytes) return null;
    return MemoryImage(bytes);
  } on FormatException {
    return null;
  }
}

Future<ImageProvider?> storedRecipePhoto(String imagePath) =>
    storage.storedPhoto(imagePath);

void _validateLength(int length) {
  if (length == 0 || length > _maxPhotoBytes) {
    throw const FormatException('Выберите фотографию размером до 3 МБ.');
  }
}

Future<String> _validatePhoto(Uint8List bytes) async {
  _validateLength(bytes.length);
  final mimeType = _photoMimeType(bytes);
  if (mimeType == null) {
    throw const FormatException(
      'Выберите фотографию в формате JPEG, PNG или WebP.',
    );
  }

  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? image;
  try {
    if (kIsWeb) {
      codec = await ui.instantiateImageCodec(bytes);
    } else {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      _validateDimensions(descriptor.width, descriptor.height);
      codec = await descriptor.instantiateCodec(
        targetWidth: 1,
        targetHeight: 1,
      );
    }
    image = (await codec.getNextFrame()).image;
    if (kIsWeb) _validateDimensions(image.width, image.height);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('Не удалось открыть фотографию.');
  } finally {
    image?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
  return mimeType;
}

void _validateDimensions(int width, int height) {
  if (width > _maxPhotoDimension || height > _maxPhotoDimension) {
    throw const FormatException(
      'Размер фотографии должен быть до 3200 × 3200 пикселей.',
    );
  }
}

String? _photoMimeType(Uint8List bytes) {
  if (_hasBytes(bytes, [0xff, 0xd8, 0xff])) return 'image/jpeg';
  if (_hasBytes(bytes, [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) {
    return 'image/png';
  }
  if (_hasBytes(bytes, [0x52, 0x49, 0x46, 0x46]) &&
      _hasBytes(bytes, [0x57, 0x45, 0x42, 0x50], offset: 8)) {
    return 'image/webp';
  }
  return null;
}

bool _hasBytes(Uint8List bytes, List<int> signature, {int offset = 0}) {
  if (bytes.length < offset + signature.length) return false;
  for (var index = 0; index < signature.length; index++) {
    if (bytes[offset + index] != signature[index]) return false;
  }
  return true;
}

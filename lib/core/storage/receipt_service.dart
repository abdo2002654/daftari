import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ReceiptService {
  ReceiptService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  Future<String?> pickFromGallery() async {
    final file = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    return file == null ? null : copyToAppStorage(file);
  }

  Future<String?> captureFromCamera() async {
    final file = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    return file == null ? null : copyToAppStorage(file);
  }

  Future<String> copyToAppStorage(XFile source) async {
    final directory = await getApplicationDocumentsDirectory();
    final receiptsDirectory = await Directory(
      p.join(directory.path, 'receipts'),
    ).create(recursive: true);
    final fileName = 'receipt-${DateTime.now().microsecondsSinceEpoch}.jpg';
    final destination = p.join(receiptsDirectory.path, fileName);
    try {
      final bytes = await File(source.path).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        await File(source.path).copy(destination);
      } else {
        final resized = decoded.width > 1600 || decoded.height > 1600
            ? img.copyResize(
                decoded,
                width: decoded.width >= decoded.height ? 1600 : null,
                height: decoded.height > decoded.width ? 1600 : null,
                maintainAspect: true,
              )
            : decoded;
        await File(
          destination,
        ).writeAsBytes(img.encodeJpg(resized, quality: 85), flush: true);
      }
    } catch (_) {
      await File(source.path).copy(destination);
    }
    return fileName;
  }

  Future<File?> resolveFile(String? fileName) async {
    if (fileName == null ||
        fileName.isEmpty ||
        fileName == '.' ||
        fileName == '..' ||
        fileName.contains('/') ||
        fileName.contains('\\')) {
      return null;
    }
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'receipts', fileName));
    return await file.exists() ? file : null;
  }

  Future<void> deleteIfUnused({
    required String? receiptPath,
    required Future<bool> Function(String path) isStillUsed,
  }) async {
    if (receiptPath == null || receiptPath.isEmpty) return;
    if (await isStillUsed(receiptPath)) return;

    final file = await resolveFile(receiptPath);
    if (file != null) {
      await file.delete();
    }
  }
}

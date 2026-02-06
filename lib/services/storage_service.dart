import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;
import 'package:flutter_image_compress/flutter_image_compress.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Resumable Upload Task for Progress Monitoring
  Future<UploadTask?> uploadImageTask(
    File file, {
    required String folder,
  }) async {
    try {
      // Compress & Rotate
      final File? compressedFile = await _compressImage(file);
      final File uploadFile = compressedFile ?? file;

      final String fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${path.basename(file.path)}';
      final Reference ref = _storage.ref().child('$folder/$fileName');

      final UploadTask task = ref.putFile(uploadFile);

      // Cleanup compressed file after upload completes (listener needed in UI or here)
      // For simplicity, we can't easily cleanup here if we return the task immediately.
      // We will rely on OS temp cleanup or manual cleanup if needed later.
      // Or we can attach a 'whenComplete' listener here before returning.
      task.whenComplete(() {
        if (compressedFile != null && compressedFile.path != file.path) {
          try {
            compressedFile.delete();
          } catch (_) {}
        }
      });

      return task;
    } catch (e) {
      print('Error starting upload task: $e');
      throw Exception('Failed to start upload: $e');
    }
  }

  // Keep original simple method for backward compatibility if needed, or update it to use task
  Future<String?> uploadImage(File file, {required String folder}) async {
    try {
      final task = await uploadImageTask(file, folder: folder);
      if (task == null) return null;
      final snapshot = await task;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
  }

  Future<File?> _compressImage(File file) async {
    try {
      final String targetPath = '${file.path}_compressed.jpg';

      // Check dimensions to determine rotation
      int rotate = 0;
      try {
        final Uint8List bytes = await file.readAsBytes();
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);
        final ui.FrameInfo frameInfo = await codec.getNextFrame();

        if (frameInfo.image.height > frameInfo.image.width) {
          rotate = 90; // Rotate 90 degrees if portrait
        }
        codec.dispose();
      } catch (e) {
        print("Error checking orientation: $e");
      }

      var result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 70,
        minWidth: 1024,
        minHeight: 1024,
        rotate: rotate,
      );

      if (result != null) {
        return File(result.path);
      }
      return null;
    } catch (e) {
      print("Compression error: $e");
      return null;
    }
  }

  Future<void> deleteImage(String imageUrl) async {
    try {
      final Reference ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      print('Error deleting image: $e');
    }
  }
}

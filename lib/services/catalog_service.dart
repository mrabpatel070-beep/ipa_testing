import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class CatalogService {
  // Get both PDFs - saves in DOWNLOADS folder (publicly accessible)
  static Future<List<File>> getAllPdfs() async {
    try {
      // For Android, use external storage Downloads directory
      Directory? downloadsDir;

      try {
        // Try to get Downloads directory
        if (Platform.isAndroid) {
          downloadsDir = Directory('/storage/emulated/0/Download');
          if (!await downloadsDir.exists()) {
            downloadsDir = Directory('/sdcard/Download');
          }
        } else {
          downloadsDir = await getDownloadsDirectory();
        }

        if (downloadsDir == null || !await downloadsDir.exists()) {
          // Fallback to external storage directory
          downloadsDir = await getExternalStorageDirectory();
        }
      } catch (e) {
        print('Error getting downloads dir: $e');
        // Final fallback to temporary directory
        downloadsDir = await getTemporaryDirectory();
      }

      if (downloadsDir == null) {
        throw Exception('Cannot access storage');
      }

      // Create a subdirectory for our app
      final appDir = Directory('${downloadsDir.path}/LeadbookCatalogs');
      if (!await appDir.exists()) {
        await appDir.create(recursive: true);
      }

      List<File> pdfFiles = [];

      // Load and save Whitecat.pdf
      final catalogBytes = await rootBundle.load('assets/pdfs/Whitecat.pdf');
      final catalogFile = File('${appDir.path}/Catalog_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await catalogFile.writeAsBytes(catalogBytes.buffer.asUint8List(
        catalogBytes.offsetInBytes,
        catalogBytes.lengthInBytes,
      ));
      pdfFiles.add(catalogFile);
      print('Saved catalog to: ${catalogFile.path}');

      // Load and save Blackcat.pdf
      final priceListBytes = await rootBundle.load('assets/pdfs/Blackcat.pdf');
      final priceListFile = File('${appDir.path}/PriceList_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await priceListFile.writeAsBytes(priceListBytes.buffer.asUint8List(
        priceListBytes.offsetInBytes,
        priceListBytes.lengthInBytes,
      ));
      pdfFiles.add(priceListFile);
      print('Saved price list to: ${priceListFile.path}');

      // Verify files exist and are readable
      for (var file in pdfFiles) {
        if (!await file.exists()) {
          throw Exception('File not created: ${file.path}');
        }
        final size = await file.length();
        if (size == 0) {
          throw Exception('File is empty: ${file.path}');
        }
      }

      return pdfFiles;
    } catch (e) {
      print('CatalogService Error: $e');
      throw Exception('Failed to load PDFs: $e');
    }
  }

  // Clean up files
  static Future<void> cleanupTempFiles(List<File> files) async {
    for (var file in files) {
      try {
        if (await file.exists()) {
          await file.delete();
          print('Cleaned up: ${file.path}');
        }
      } catch (e) {
        print('Cleanup error for ${file.path}: $e');
      }
    }
  }
}
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:file_saver/file_saver.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

class FileSaveResult {
  final bool isSuccess;
  final bool isCancelled;
  final String? filePath;
  final String? uri;
  final String? displayLocation;
  final String? errorMessage;

  const FileSaveResult({
    required this.isSuccess,
    this.isCancelled = false,
    this.filePath,
    this.uri,
    this.displayLocation,
    this.errorMessage,
  });
}

class FileDownloadService extends GetxService {
  static FileDownloadService get to => Get.isRegistered<FileDownloadService>()
      ? Get.find<FileDownloadService>()
      : Get.put(FileDownloadService());

  static const MethodChannel _fileSaverChannel = MethodChannel(
    'com.transwallet.min/file_saver',
  );

  final RxBool isSaving = false.obs;

  static const Map<String, String> _extensionToMime = {
    'csv': 'text/csv',
    'pdf': 'application/pdf',
    'xlsx':
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'xls': 'application/vnd.ms-excel',
    'txt': 'text/plain',
    'json': 'application/json',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
  };

  static const Map<String, String> _mimeToExtension = {
    'text/csv': 'csv',
    'application/pdf': 'pdf',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':
        'xlsx',
    'application/vnd.ms-excel': 'xls',
    'text/plain': 'txt',
    'application/json': 'json',
    'image/png': 'png',
    'image/jpeg': 'jpg',
  };

  ({String baseName, String ext, String fullName}) parseFileName(
    String rawName, {
    String? mimeType,
  }) {
    final cleaned = rawName.trim().replaceAll(RegExp(r'[/\\]'), '_');
    final fallbackExt =
        _mimeToExtension[mimeType?.toLowerCase().trim() ?? ''] ?? 'bin';

    if (cleaned.isEmpty) {
      return (
        baseName: 'download',
        ext: fallbackExt,
        fullName: 'download.$fallbackExt',
      );
    }

    final dotIdx = cleaned.lastIndexOf('.');
    if (dotIdx > 0 && dotIdx < cleaned.length - 1) {
      final base = cleaned.substring(0, dotIdx);
      final ext = cleaned.substring(dotIdx + 1).toLowerCase();
      return (baseName: base, ext: ext, fullName: '$base.$ext');
    }

    return (
      baseName: cleaned,
      ext: fallbackExt,
      fullName: '$cleaned.$fallbackExt',
    );
  }

  MimeType _resolveFileSaverMimeType(String ext, String? mimeType) {
    switch (ext.toLowerCase()) {
      case 'csv':
        return MimeType.csv;
      case 'pdf':
        return MimeType.pdf;
      case 'xlsx':
      case 'xls':
        return MimeType.microsoftExcel;
      case 'txt':
        return MimeType.text;
      case 'json':
        return MimeType.json;
      case 'png':
        return MimeType.png;
      case 'jpg':
      case 'jpeg':
        return MimeType.jpeg;
      default:
        final custom = (mimeType ?? '').trim();
        return custom.isNotEmpty ? MimeType.custom : MimeType.other;
    }
  }

  String resolveMimeType(String fileName, {String? mimeType}) {
    final normalizedMime = mimeType?.trim().toLowerCase() ?? '';
    if (normalizedMime.isNotEmpty &&
        normalizedMime != 'application/octet-stream') {
      return normalizedMime;
    }
    final dotIdx = fileName.lastIndexOf('.');
    if (dotIdx != -1 && dotIdx < fileName.length - 1) {
      final ext = fileName.substring(dotIdx + 1).toLowerCase();
      return _extensionToMime[ext] ?? 'application/octet-stream';
    }
    return 'application/octet-stream';
  }

  Future<FileSaveResult> saveTextContent({
    required String content,
    required String fileName,
    String? mimeType,
    bool useSaveAsOnAndroid = true,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    return saveBytes(
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
      useSaveAsOnAndroid: useSaveAsOnAndroid,
    );
  }

  Future<FileSaveResult> saveBytes({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
    bool useSaveAsOnAndroid = true,
  }) async {
    if (isSaving.value) {
      return const FileSaveResult(
        isSuccess: false,
        errorMessage: 'A download is already in progress.',
      );
    }
    if (bytes.isEmpty) {
      return const FileSaveResult(
        isSuccess: false,
        errorMessage: 'Cannot save an empty file.',
      );
    }

    isSaving.value = true;
    final parsed = parseFileName(fileName, mimeType: mimeType);
    final resolvedMimeStr = resolveMimeType(
      parsed.fullName,
      mimeType: mimeType,
    );
    final saverMime = _resolveFileSaverMimeType(parsed.ext, resolvedMimeStr);

    try {
      if (Platform.isAndroid) {
        // Save directly into Phone public Downloads via MediaStore (Android 10+)
        // or Environment.DIRECTORY_DOWNLOADS (Android 9 and below)
        try {
          final res = await _fileSaverChannel.invokeMapMethod<String, dynamic>(
            'saveToDownloads',
            {
              'fileName': parsed.fullName,
              'bytes': bytes,
              'mimeType': resolvedMimeStr,
            },
          );
          final savedPath = res?['path']?.toString();
          final savedUri = res?['uri']?.toString();
          final displayPath =
              res?['displayPath']?.toString() ?? 'Downloads/${parsed.fullName}';
          if ((savedPath == null || savedPath.isEmpty) &&
              (savedUri == null || savedUri.isEmpty)) {
            return const FileSaveResult(
              isSuccess: false,
              errorMessage: 'Failed to verify saved file in Downloads.',
            );
          }
          return FileSaveResult(
            isSuccess: true,
            filePath: savedPath,
            uri: savedUri,
            displayLocation: displayPath,
          );
        } catch (e) {
          developer.log(
            '[FileDownloadService] MediaStore saveToDownloads failed: $e',
          );
        }

        if (useSaveAsOnAndroid) {
          try {
            final savedPath = await FileSaver.instance.saveAs(
              name: parsed.baseName,
              bytes: bytes,
              ext: parsed.ext,
              mimeType: saverMime,
              customMimeType:
                  saverMime == MimeType.custom ? resolvedMimeStr : null,
            );

            if (savedPath == null || savedPath.trim().isEmpty) {
              return const FileSaveResult(isSuccess: false, isCancelled: true);
            }

            return FileSaveResult(
              isSuccess: true,
              filePath: savedPath,
              uri: savedPath.startsWith('content://') ? savedPath : null,
              displayLocation: parsed.fullName,
            );
          } catch (e) {
            developer.log(
              '[FileDownloadService] FileSaver.saveAs failed: $e',
            );
          }
        }

        // Never fall back to app-private Android/data storage on Android
        return const FileSaveResult(
          isSuccess: false,
          errorMessage: 'Unable to save file to public Downloads folder.',
        );
      }

      // iOS & other platforms: save a single physical copy in Documents (visible in iOS Files app)
      String uniqueBaseName = parsed.baseName;
      if (Platform.isIOS) {
        final docsDir = await getApplicationDocumentsDirectory();
        var counter = 1;
        while (await File('${docsDir.path}/$uniqueBaseName.${parsed.ext}').exists()) {
          uniqueBaseName = '${parsed.baseName} ($counter)';
          counter++;
        }
      }
      final savedFileName = '$uniqueBaseName.${parsed.ext}';
      final savedPath = await FileSaver.instance.saveFile(
        name: uniqueBaseName,
        bytes: bytes,
        ext: parsed.ext,
        mimeType: saverMime,
        customMimeType: saverMime == MimeType.custom ? resolvedMimeStr : null,
      );
      if (savedPath.trim().isEmpty ||
          !await File(savedPath).exists() ||
          await File(savedPath).length() <= 0) {
        return const FileSaveResult(
          isSuccess: false,
          errorMessage: 'Failed to verify saved file in Files.',
        );
      }
      return FileSaveResult(
        isSuccess: true,
        filePath: savedPath,
        uri: Uri.file(savedPath).toString(),
        displayLocation: 'Files/TransWallet/$savedFileName',
      );
    } catch (e) {
      developer.log('[FileDownloadService] Error saving file: $e');
      return const FileSaveResult(
        isSuccess: false,
        errorMessage: 'Unable to save file.',
      );
    } finally {
      isSaving.value = false;
    }
  }
}

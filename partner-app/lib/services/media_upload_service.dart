import 'dart:io';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api_client.dart';

class UploadedClipResult {
  final String assetId;
  final String fileName;
  final String url;
  final String provider;

  const UploadedClipResult({
    required this.assetId,
    required this.fileName,
    required this.url,
    required this.provider,
  });
}

/// Real media picker and uploader connected to POST /api/media/upload-url -> R2/Storage -> POST /api/media/finalize.
class PartnerMediaUploadService {
  final ImagePicker _picker = ImagePicker();

  Future<XFile?> pickVideoClip({required ImageSource source}) {
    return _picker.pickVideo(source: source);
  }

  Future<List<XFile>> pickMultipleVideos() async {
    final files = await _picker.pickMultipleMedia();
    return files
        .where((f) {
          final lower = f.path.toLowerCase();
          return lower.endsWith('.mp4') ||
              lower.endsWith('.mov') ||
              lower.endsWith('.avi') ||
              lower.endsWith('.webm') ||
              lower.endsWith('.mkv') ||
              lower.endsWith('.m4v');
        })
        .toList();
  }

  String _inferMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.mov')) return 'video/quicktime';
    if (lower.endsWith('.avi')) return 'video/x-msvideo';
    if (lower.endsWith('.webm')) return 'video/webm';
    return 'video/mp4';
  }

  Future<List<UploadedClipResult>> uploadClipsAndFinalize({
    required String bookingId,
    required List<XFile> clips,
    required void Function(double progress, String statusLabel) onProgress,
  }) async {
    if (clips.isEmpty) {
      throw ArgumentError('Please select at least one recorded video clip.');
    }

    final rawDio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 5),
      sendTimeout: const Duration(minutes: 5),
    ));

    final List<UploadedClipResult> uploaded = [];
    final int totalClips = clips.length;

    for (int i = 0; i < totalClips; i++) {
      final clip = clips[i];
      final file = File(clip.path);
      if (!await file.exists()) {
        throw Exception('Selected video file is missing: ${clip.name}');
      }
      final int sizeBytes = await file.length();
      final String mimeType = _inferMimeType(clip.path);
      final String fileName = clip.name.isNotEmpty
          ? clip.name
          : 'shoot_clip_${i + 1}.mp4';

      onProgress(
        i / totalClips,
        'Preparing clip ${i + 1} of $totalClips ($fileName)...',
      );

      final metaRes = await partnerApiClient.post('/media/upload-url', data: {
        'bookingId': bookingId,
        'fileName': fileName,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
      });

      final String uploadUrl = metaRes.data['uploadUrl']?.toString() ?? '';
      final String assetId = metaRes.data['assetId']?.toString() ?? '';
      final String publicUrl = metaRes.data['publicUrl']?.toString() ?? '';
      final String provider = metaRes.data['provider']?.toString() ?? 'r2';

      if (uploadUrl.isEmpty || assetId.isEmpty) {
        throw Exception('Server did not return a valid upload URL for $fileName.');
      }

      onProgress(
        i / totalClips,
        'Uploading $fileName (${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB)...',
      );

      if (uploadUrl.startsWith('http://') || uploadUrl.startsWith('https://')) {
        await rawDio.put(
          uploadUrl,
          data: file.openRead(),
          options: Options(
            headers: {
              'Content-Type': mimeType,
              'Content-Length': sizeBytes,
            },
          ),
          onSendProgress: (sent, total) {
            final fileProgress = total > 0 ? sent / total : 0.0;
            final overall = (i + fileProgress * 0.9) / totalClips;
            onProgress(overall, 'Uploading $fileName...');
          },
        );
      } else {
        final String relativePath = uploadUrl.startsWith('/api/')
            ? uploadUrl.substring(4)
            : uploadUrl;
        await partnerApiClient.dio.put(
          relativePath,
          data: file.openRead(),
          options: Options(
            headers: {
              'Content-Type': mimeType,
              'Content-Length': sizeBytes,
            },
          ),
          onSendProgress: (sent, total) {
            final fileProgress = total > 0 ? sent / total : 0.0;
            final overall = (i + fileProgress * 0.9) / totalClips;
            onProgress(overall, 'Uploading $fileName...');
          },
        );
      }

      uploaded.add(UploadedClipResult(
        assetId: assetId,
        fileName: fileName,
        url: publicUrl,
        provider: provider,
      ));
    }

    onProgress(0.95, 'Finalizing footage & notifying Editor Studio...');
    await partnerApiClient.post('/media/finalize', data: {
      'bookingId': bookingId,
      'assetIds': uploaded.map((u) => u.assetId).toList(),
    });
    onProgress(1.0, 'All ${uploaded.length} clip(s) uploaded and synced!');
    return uploaded;
  }
}

final partnerMediaUploadService = PartnerMediaUploadService();

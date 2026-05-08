import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class UploadService {
  UploadService(this._storage);
  final FirebaseStorage _storage;
  static const _uuid = Uuid();

  /// Uploads a video file to Firebase Storage under
  /// `videos/dishes/{uuid}.{ext}` and returns the public download URL.
  /// Throws on failure.
  Future<String> uploadDishVideo(File file, {void Function(double)? onProgress}) async {
    final ext = file.path.split('.').last.toLowerCase();
    final ref = _storage.ref('videos/dishes/${_uuid.v4()}.$ext');
    final task = ref.putFile(
      file,
      SettableMetadata(contentType: _videoMime(ext)),
    );
    if (onProgress != null) {
      task.snapshotEvents.listen((s) {
        if (s.totalBytes > 0) {
          onProgress(s.bytesTransferred / s.totalBytes);
        }
      });
    }
    await task;
    return ref.getDownloadURL();
  }

  /// Uploads raw bytes (e.g. an image_picker XFile that's been read).
  Future<String> uploadDishVideoBytes(
    Uint8List bytes, {
    String extension = 'mp4',
    void Function(double)? onProgress,
  }) async {
    final ref = _storage.ref('videos/dishes/${_uuid.v4()}.$extension');
    final task = ref.putData(
      bytes,
      SettableMetadata(contentType: _videoMime(extension)),
    );
    if (onProgress != null) {
      task.snapshotEvents.listen((s) {
        if (s.totalBytes > 0) {
          onProgress(s.bytesTransferred / s.totalBytes);
        }
      });
    }
    await task;
    return ref.getDownloadURL();
  }

  String _videoMime(String ext) {
    switch (ext.toLowerCase()) {
      case 'mp4':
      case 'm4v':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'webm':
        return 'video/webm';
      default:
        return 'video/mp4';
    }
  }
}

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/upload_service.dart';

final uploadServiceProvider = Provider<UploadService>(
  (_) => UploadService(FirebaseStorage.instance),
);

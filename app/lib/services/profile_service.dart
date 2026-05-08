import 'package:cloud_functions/cloud_functions.dart';

import '../models/app_user.dart';
import '../models/geo_pt.dart';

class ProfileService {
  ProfileService(this._fns);
  final FirebaseFunctions _fns;

  /// Calls the `createUserProfile` Cloud Function. Idempotent on the user
  /// doc so a flaky network on signup doesn't lock anyone out.
  Future<void> createProfile({
    required UserRole role,
    required String name,
    required GeoPt location,
    String? restaurantName,
  }) async {
    final args = <String, Object?>{
      'role': role == UserRole.owner ? 'owner' : 'customer',
      'name': name,
      'location': location.toMap(),
    };
    if (restaurantName != null) {
      args['restaurantName'] = restaurantName;
    }
    await _fns.httpsCallable('createUserProfile').call<Object?>(args);
  }
}

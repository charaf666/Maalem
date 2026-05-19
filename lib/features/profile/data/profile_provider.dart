import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalem/core/providers/app_providers.dart';

// Profile Model
class MaalemProfile {
  final String name;
  final String workshopName;
  final String imagePath;

  MaalemProfile({
    required this.name,
    required this.workshopName,
    required this.imagePath,
  });

  MaalemProfile copyWith({
    String? name,
    String? workshopName,
    String? imagePath,
  }) {
    return MaalemProfile(
      name: name ?? this.name,
      workshopName: workshopName ?? this.workshopName,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}

// StateNotifier for Profile
class ProfileNotifier extends StateNotifier<MaalemProfile> {
  final SharedPreferences prefs;

  ProfileNotifier(this.prefs) : super(MaalemProfile(
    name: prefs.getString('profile_name') ?? 'المعلم',
    workshopName: prefs.getString('profile_workshop') ?? '',
    imagePath: prefs.getString('profile_image') ?? '',
  ));

  Future<void> updateProfile({
    String? name,
    String? workshopName,
    String? imagePath,
  }) async {
    final updated = state.copyWith(
      name: name,
      workshopName: workshopName,
      imagePath: imagePath,
    );
    
    state = updated;

    if (name != null) await prefs.setString('profile_name', name);
    if (workshopName != null) await prefs.setString('profile_workshop', workshopName);
    if (imagePath != null) await prefs.setString('profile_image', imagePath);
  }
}

// Provider
final profileProvider = StateNotifierProvider<ProfileNotifier, MaalemProfile>((ref) {
  final prefs = ref.watch(prefsProvider);
  return ProfileNotifier(prefs);
});

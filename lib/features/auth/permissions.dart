import '../../data/models/user_profile.dart';

bool can(UserProfile profile, String code) =>
    profile.permissions.contains(code);

bool canAny(UserProfile profile, Iterable<String> codes) =>
    codes.any(profile.permissions.contains);

bool canAll(UserProfile profile, Iterable<String> codes) =>
    codes.every(profile.permissions.contains);

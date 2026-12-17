import '../../data/models/user_profile.dart';
import '../auth/permissions.dart';

bool canCreateChecklists(UserProfile profile) =>
    can(profile, 'audit_checklists:create');

bool canUpdateChecklists(UserProfile profile) =>
    can(profile, 'audit_checklists:update');

bool canPublishChecklists(UserProfile profile) =>
    can(profile, 'audit_checklists:publish');

bool canManageChecklists(UserProfile profile) => canAny(profile, const [
  'audit_checklists:create',
  'audit_checklists:update',
  'audit_checklists:publish',
]);

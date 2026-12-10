import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/branding.dart';
import 'package:aims_mobile/data/models/user_profile.dart';

final profileFixture = UserProfile(
  id: 'user-1',
  username: '1234',
  fullname: 'Auditor Satu',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: const ['AUDITOR'],
  permissions: const ['audit_plans:read'],
  scopeKind: 'organization',
);

const brandingFixture = Branding(
  appName: 'AIMS',
  appSubtitle: 'Audit & Improvement Management System',
  appDescription: '',
  logoUrl: null,
);

AuditPlanSummary planFixture(String id, {String status = 'planned'}) => AuditPlanSummary(
  id: id,
  planNo: 'AP-$id',
  title: 'Audit $id',
  status: status,
  plannedStart: null,
  plannedEnd: null,
  organizationUnitId: null,
  leadAuditorUserId: null,
);

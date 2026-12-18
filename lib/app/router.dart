import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin_org_unit_detail_screen.dart';
import '../features/admin/admin_org_unit_form_screen.dart';
import '../features/admin/admin_screen.dart';
import '../features/admin/admin_user_detail_screen.dart';
import '../features/admin/admin_user_form_screen.dart';
import '../features/audits/audit_dashboard_screen.dart';
import '../features/audits/audit_detail_screen.dart';
import '../features/audits/audit_list_screen.dart';
import '../features/audits/audit_plan_wizard_screen.dart';
import '../features/audits/audit_programs_screen.dart';
import '../features/audits/audit_report_screen.dart';
import '../features/audits/checklist_screen.dart';
import '../features/audits/checklist_template_detail_screen.dart';
import '../features/audits/checklist_templates_screen.dart';
import '../features/audits/item_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/capa/bulk_action_screen.dart';
import '../features/capa/capa_create_screen.dart';
import '../features/capa/capa_detail_screen.dart';
import '../features/capa/capa_list_screen.dart';
import '../features/capa/capa_summary_screen.dart';
import '../features/capa/finding_detail_screen.dart';
import '../features/capa/finding_edit_screen.dart';
import '../features/five_s/five_s_assessment_screen.dart';
import '../features/five_s/five_s_dashboard_screen.dart';
import '../features/five_s/five_s_list_screen.dart';
import '../features/five_s/five_s_report_screen.dart';
import '../features/five_s/five_s_templates_screen.dart';
import '../features/five_s/five_s_schedule_form_screen.dart';
import '../features/five_s/five_s_schedule_screen.dart';
import '../features/home/home_screen.dart';
import '../features/home/module_access.dart';
import '../features/p3/p3_assessment_screen.dart';
import '../features/p3/p3_coaching_screen.dart';
import '../features/p3/p3_dashboard_screen.dart';
import '../features/p3/p3_list_screen.dart';
import '../features/p3/p3_report_screen.dart';
import '../features/p3/p3_schedule_form_screen.dart';
import '../features/p3/p3_schedule_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/reports/executive_dashboard_screen.dart';
import '../features/reports/kpi_ratio_screen.dart';
import '../features/reports/report_screen.dart';
import '../features/session/session_controller.dart';
import '../features/splash/splash_screen.dart';
import '../features/workspace/approval_center_screen.dart';
import '../features/workspace/audit_trail_screen.dart';
import '../features/workspace/global_search_screen.dart';
import '../features/workspace/notifications_screen.dart';
import '../features/workspace/saved_views_screen.dart';
import 'app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen<SessionState>(sessionControllerProvider, (previous, next) {
    refresh.value += 1;
  });

  String? landing() {
    final session = ref.read(sessionControllerProvider);
    if (session is! SessionAuthenticated) {
      return null;
    }
    return homeLandingLocation(mobileModulesFor(session.profile));
  }

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionControllerProvider);
      final path = state.matchedLocation;
      if (session is SessionRestoring) {
        return path == '/splash' ? null : '/splash';
      }
      if (session is SessionUnauthenticated) {
        return path == '/login' ? null : '/login';
      }
      if (session is SessionAuthenticated &&
          (path == '/splash' || path == '/login')) {
        // Land directly so a single-module user skips the hub after login.
        return landing() ?? '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
              GoRoute(
                path: '/audits',
                builder: (context, state) => const AuditListScreen(),
              ),
              GoRoute(
                path: '/five-s',
                builder: (context, state) => const FiveSListScreen(),
              ),
              GoRoute(
                path: '/p3',
                builder: (context, state) => const P3ListScreen(),
              ),
              GoRoute(
                path: '/capa',
                builder: (context, state) => const CapaListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (context, state) => const ReportScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/reports/executive',
        builder: (context, state) => const ExecutiveDashboardScreen(),
      ),
      GoRoute(
        path: '/reports/kpi',
        builder: (context, state) => const KpiRatioScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/approvals',
        builder: (context, state) => const ApprovalCenterScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const GlobalSearchScreen(),
      ),
      GoRoute(
        path: '/workspace',
        builder: (context, state) => const SavedViewsScreen(),
      ),
      GoRoute(
        path: '/audit-trail',
        builder: (context, state) => const AuditTrailScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => AdminScreen(
          initialTab: state.uri.queryParameters['tab'],
        ),
      ),
      GoRoute(
        path: '/admin/users/new',
        builder: (context, state) => const AdminUserFormScreen(),
      ),
      GoRoute(
        path: '/admin/users/:userId',
        builder: (context, state) => AdminUserDetailScreen(
          userId: state.pathParameters['userId']!,
        ),
      ),
      GoRoute(
        path: '/admin/users/:userId/edit',
        builder: (context, state) => AdminUserFormScreen(
          userId: state.pathParameters['userId']!,
        ),
      ),
      GoRoute(
        path: '/admin/organization-units/new',
        builder: (context, state) => const AdminOrgUnitFormScreen(),
      ),
      GoRoute(
        path: '/admin/organization-units/:unitId',
        builder: (context, state) => AdminOrgUnitDetailScreen(
          unitId: state.pathParameters['unitId']!,
        ),
      ),
      GoRoute(
        path: '/admin/organization-units/:unitId/edit',
        builder: (context, state) => AdminOrgUnitFormScreen(
          unitId: state.pathParameters['unitId']!,
        ),
      ),
      GoRoute(
        path: '/audits/new',
        builder: (context, state) => const AuditPlanWizardScreen(),
      ),
      GoRoute(
        path: '/audits/dashboard',
        builder: (context, state) => const AuditDashboardScreen(),
      ),
      GoRoute(
        path: '/audits/programs',
        builder: (context, state) => const AuditProgramsScreen(),
      ),
      GoRoute(
        path: '/audits/report',
        builder: (context, state) => const AuditReportScreen(),
      ),
      GoRoute(
        path: '/audits/checklists',
        builder: (context, state) => const ChecklistTemplatesScreen(),
      ),
      GoRoute(
        path: '/audits/checklists/:templateId',
        builder: (context, state) => ChecklistTemplateDetailScreen(
          templateId: state.pathParameters['templateId']!,
        ),
      ),
      GoRoute(
        path: '/audits/:planId',
        builder: (context, state) => AuditDetailScreen(
          planId: state.pathParameters['planId']!,
        ),
      ),
      GoRoute(
        path: '/executions/:executionId',
        builder: (context, state) => ChecklistScreen(
          executionId: state.pathParameters['executionId']!,
        ),
      ),
      GoRoute(
        path: '/executions/:executionId/items/:itemId',
        builder: (context, state) => ItemScreen(
          executionId: state.pathParameters['executionId']!,
          itemId: state.pathParameters['itemId']!,
        ),
      ),
      GoRoute(
        path: '/five-s/dashboard',
        builder: (context, state) => const FiveSDashboardScreen(),
      ),
      GoRoute(
        path: '/five-s/report',
        builder: (context, state) => const FiveSReportScreen(),
      ),
      GoRoute(
        path: '/five-s/templates',
        builder: (context, state) => const FiveSTemplatesScreen(),
      ),
      GoRoute(
        path: '/five-s/templates/:templateId',
        builder: (context, state) => FiveSTemplateDetailScreen(
          templateId: state.pathParameters['templateId']!,
        ),
      ),
      GoRoute(
        path: '/five-s/new',
        builder: (context, state) => const FiveSScheduleFormScreen(),
      ),
      GoRoute(
        path: '/five-s/schedules/:id',
        builder: (context, state) => FiveSScheduleScreen(
          scheduleId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/five-s/assessments/:id',
        builder: (context, state) => FiveSAssessmentScreen(
          assessmentId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/p3/dashboard',
        builder: (context, state) => const P3DashboardScreen(),
      ),
      GoRoute(
        path: '/p3/report',
        builder: (context, state) => const P3ReportScreen(),
      ),
      GoRoute(
        path: '/p3/coaching',
        builder: (context, state) => const P3CoachingScreen(),
      ),
      GoRoute(
        path: '/p3/new',
        builder: (context, state) => const P3ScheduleFormScreen(),
      ),
      GoRoute(
        path: '/p3/schedules/:id',
        builder: (context, state) => P3ScheduleScreen(
          scheduleId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/p3/assessments/:id',
        builder: (context, state) => P3AssessmentScreen(
          assessmentId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/capa/findings/:findingId',
        builder: (context, state) => FindingDetailScreen(
          findingId: state.pathParameters['findingId']!,
        ),
      ),
      GoRoute(
        path: '/capa/findings/:findingId/edit',
        builder: (context, state) => FindingEditScreen(
          findingId: state.pathParameters['findingId']!,
        ),
      ),
      GoRoute(
        path: '/capa/findings/:findingId/capa/new',
        builder: (context, state) => CapaCreateScreen(
          findingId: state.pathParameters['findingId']!,
        ),
      ),
      GoRoute(
        path: '/capa/summary',
        builder: (context, state) => const CapaSummaryScreen(),
      ),
      GoRoute(
        path: '/capa/bulk-actions',
        builder: (context, state) => const BulkActionScreen(),
      ),
      GoRoute(
        path: '/capa/:id',
        builder: (context, state) => CapaDetailScreen(
          capaId: state.pathParameters['id']!,
        ),
      ),
    ],
  );
});

import 'package:dio/dio.dart';

import '../models/finding.dart';
import '../models/finding_detail.dart';
import '../models/page_result.dart';

abstract interface class FindingApi {
  Future<PageResult<Finding>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
  });

  Future<List<Finding>> myFindings();

  Future<Finding> create(FindingDraft draft);

  Future<Finding> update(String id, Map<String, dynamic> payload);

  Future<FindingDetail> detail(String id);

  Future<Finding> transition(
    String id,
    String action, {
    String? comment,
    String? assigneeUserId,
    String? assigneeEmployeeId,
    String? assigneeOrganizationUnitId,
  });
}

class HttpFindingApi implements FindingApi {
  HttpFindingApi(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<Finding>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/findings',
      queryParameters: {
        'page': page,
        'page_size': pageSize,
        'status': ?status,
      },
    );
    final data = response.data!;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => Finding.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? page,
      pageSize: data['page_size'] as int? ?? pageSize,
      total: data['total'] as int? ?? items.length,
    );
  }

  @override
  Future<List<Finding>> myFindings() async {
    final response = await _dio.get<Map<String, dynamic>>('/home/my-work');
    return (response.data?['my_tasks'] as List? ?? const [])
        .whereType<Map>()
        .where((row) => row['type'] == 'finding')
        .map((row) => Finding.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<Finding> create(FindingDraft draft) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/findings',
      data: draft.toJson(),
    );
    return Finding.fromJson(response.data!);
  }

  @override
  Future<FindingDetail> detail(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/findings/$id');
    return FindingDetail.fromJson(response.data!);
  }

  @override
  Future<Finding> update(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/findings/$id',
      data: payload,
    );
    return Finding.fromJson(response.data!);
  }

  @override
  Future<Finding> transition(
    String id,
    String action, {
    String? comment,
    String? assigneeUserId,
    String? assigneeEmployeeId,
    String? assigneeOrganizationUnitId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/findings/$id/transitions/$action',
      data: {
        'comment': ?comment,
        'assignee_user_id': ?assigneeUserId,
        'assignee_employee_id': ?assigneeEmployeeId,
        'assignee_organization_unit_id': ?assigneeOrganizationUnitId,
      },
    );
    return Finding.fromJson(response.data!);
  }
}

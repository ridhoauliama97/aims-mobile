class BulkItemResult {
  const BulkItemResult({
    required this.id,
    required this.ok,
    this.status,
    this.code,
    this.message,
  });

  factory BulkItemResult.fromJson(Map<String, dynamic> json) {
    return BulkItemResult(
      id: json['id'] as String? ?? '',
      ok: json['ok'] as bool? ?? false,
      status: json['status'] as String?,
      code: json['code'] as String?,
      message: json['message'] as String?,
    );
  }

  final String id;
  final bool ok;
  final String? status;
  final String? code;
  final String? message;
}

class BulkCancelResult {
  const BulkCancelResult({
    required this.total,
    required this.succeeded,
    required this.failed,
    required this.results,
  });

  factory BulkCancelResult.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'] as List? ?? const [];
    return BulkCancelResult(
      total: (json['total'] as num?)?.toInt() ?? 0,
      succeeded: (json['succeeded'] as num?)?.toInt() ?? 0,
      failed: (json['failed'] as num?)?.toInt() ?? 0,
      results: rawResults
          .whereType<Map>()
          .map((row) => BulkItemResult.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false),
    );
  }

  final int total;
  final int succeeded;
  final int failed;
  final List<BulkItemResult> results;
}

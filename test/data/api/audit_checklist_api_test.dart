import 'package:aims_mobile/data/api/audit_checklist_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

ResponseBody _json(String body, [int status = 200]) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

String _jsonBody(RequestOptions options) {
  final data = options.data;
  return data is Map ? data.toString() : '$data';
}

void main() {
  test('lists templates and fetches detail with version query', () async {
    final adapter = FakeAdapter()
      ..respondFactory = () => _json(
        '{"items":[{"id":"t1","code":"CHK","name":"Checklist","current_version_id":"v1"}]}',
      );
    final api = HttpAuditChecklistApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    final templates = await api.templates();
    expect(templates.single.code, 'CHK');
    expect(adapter.lastRequest!.path, '/audit-checklist-templates');
    expect(adapter.lastRequest!.queryParameters['page_size'], 50);

    adapter.respondFactory = () => _json(
      '{"id":"t1","code":"CHK","name":"Checklist","current_version_id":"v1","versions":[{"id":"v2","version_no":2,"status":"draft"}],"selected_version":{"id":"v2","version_no":2,"status":"draft","sections":[]}}',
    );
    final detail = await api.templateDetail('t1', versionId: 'v2');
    expect(detail.selectedVersion!.id, 'v2');
    expect(adapter.lastRequest!.path, '/audit-checklist-templates/t1');
    expect(adapter.lastRequest!.queryParameters['version_id'], 'v2');
  });

  test('creates draft and mutates sections, items, and publish', () async {
    final adapter = FakeAdapter();
    final api = HttpAuditChecklistApi(
      Dio(BaseOptions(baseUrl: 'http://x/api/v1'))
        ..httpClientAdapter = adapter,
    );

    adapter.respondFactory = () => _json(
      '{"id":"t-new","code":"CHK-NEW","name":"Checklist Baru","draft_version_id":"v-new"}',
      201,
    );
    final templateId = await api.createTemplate(
      code: 'CHK-NEW',
      name: 'Checklist Baru',
      description: 'Deskripsi',
    );
    expect(templateId, 't-new');
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/audit-checklist-templates');
    final templateBody = _jsonBody(adapter.lastRequest!);
    expect(templateBody, contains('code: CHK-NEW'));
    expect(templateBody, contains('name: Checklist Baru'));
    expect(templateBody, contains('description: Deskripsi'));

    adapter.respondFactory = () => _json('{"id":"draft-1","version_no":2}', 201);
    final draftId = await api.createDraftVersion('t1');
    expect(draftId, 'draft-1');
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/audit-checklist-templates/t1/versions');

    adapter.respondFactory = () => _json('{"id":"s1"}', 201);
    await api.createSection(
      versionId: 'draft-1',
      title: 'Bagian A',
      sectionNo: '2',
      sequenceNo: 2,
    );
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/audit-checklist-sections');
    final sectionBody = _jsonBody(adapter.lastRequest!);
    expect(sectionBody, contains('audit_checklist_template_version_id: draft-1'));
    expect(sectionBody, contains('title: Bagian A'));
    expect(sectionBody, contains('section_no: 2'));
    expect(sectionBody, contains('sequence_no: 2'));

    adapter.respondFactory = () => _json('{"id":"i1"}', 201);
    await api.createItem(
      sectionId: 's1',
      questionText: 'Apakah sesuai?',
      itemNo: '2.1',
      guidance: 'Lihat dokumen',
      sequenceNo: 1,
      questionBankId: 'bank1',
    );
    expect(adapter.lastRequest!.path, '/audit-checklist-items');
    final itemBody = _jsonBody(adapter.lastRequest!);
    expect(itemBody, contains('audit_checklist_section_id: s1'));
    expect(itemBody, contains('question_text: Apakah sesuai?'));
    expect(itemBody, contains('item_no: 2.1'));
    expect(itemBody, contains('guidance: Lihat dokumen'));
    expect(itemBody, contains('audit_question_bank_id: bank1'));

    adapter.respond = ResponseBody.fromString('{}', 200);
    await api.updateItem(
      'i1',
      questionText: 'Pertanyaan baru?',
      guidance: 'Panduan baru',
      expectedEvidence: 'Dokumen hasil',
      isRequired: false,
      masterActivityId: 'act1',
    );
    expect(adapter.lastRequest!.method, 'PATCH');
    expect(adapter.lastRequest!.path, '/audit-checklist-items/i1');
    final updateBody = _jsonBody(adapter.lastRequest!);
    expect(updateBody, contains('question_text: Pertanyaan baru?'));
    expect(updateBody, contains('guidance: Panduan baru'));
    expect(updateBody, contains('expected_evidence: Dokumen hasil'));
    expect(updateBody, contains('is_required: false'));
    expect(updateBody, contains('master_activity_id: act1'));

    await api.addIsoLink('i1', 'iso1');
    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, '/audit-checklist-item-iso-links');
    expect(_jsonBody(adapter.lastRequest!), contains('iso_requirement_id: iso1'));

    await api.removeIsoLink('link1');
    expect(adapter.lastRequest!.method, 'DELETE');
    expect(adapter.lastRequest!.path, '/audit-checklist-item-iso-links/link1');

    adapter.respond = ResponseBody.fromString('', 204);
    await api.deleteSection('s1');
    expect(adapter.lastRequest!.method, 'DELETE');
    expect(adapter.lastRequest!.path, '/audit-checklist-sections/s1');

    await api.deleteItem('i1');
    expect(adapter.lastRequest!.method, 'DELETE');
    expect(adapter.lastRequest!.path, '/audit-checklist-items/i1');

    await api.publishVersion('draft-1');
    expect(adapter.lastRequest!.method, 'POST');
    expect(
      adapter.lastRequest!.path,
      '/audit-checklist-versions/draft-1/publish',
    );
  });
}

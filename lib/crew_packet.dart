import 'dart:convert';
import 'dart:math';

String newCrewId() => List.generate(16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'))
    .join();

String crewWorkerKey(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

List<String> crewWorkerNames(String assignment) {
  final seen = <String>{};
  return assignment
      .split(RegExp(r'[,;\n]+'))
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty && seen.add(crewWorkerKey(name)))
      .toList();
}

String crewFileName(String title, {String fallback = 'job-update'}) {
  final safe = title
      .trim()
      .replaceAll(RegExp(r'\.pw$', caseSensitive: false), '')
      .replaceAll(RegExp(r'[^A-Za-z0-9_.-]+'), '-')
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^[-.]+|[-.]+$'), '');
  final stem = safe.isEmpty ? fallback : safe;
  return '${stem.length > 100 ? stem.substring(0, 100) : stem}.pw';
}

/// Manual exchange format. Sender names are labels, not authenticated identities.
class CrewPacket {
  CrewPacket(
      {required this.kind,
      required this.sender,
      required this.job,
      required this.payload,
      this.title,
      String? id,
      DateTime? created})
      : id = id ?? newCrewId(),
        created = created ?? DateTime.now().toUtc();
  final String kind, sender, job, id;
  final String? title;
  final DateTime created;
  final Map<String, dynamic> payload;
  String get filename => crewFileName(
      title ??
          (kind == 'job_update' ? '$job - Job Update' : '$job - Crew Report'),
      fallback: kind == 'job_update' ? 'job-update' : 'crew-report');
  String encode() => jsonEncode({
        'format': 'pipe-and-wire',
        'version': 1,
        'id': id,
        'kind': kind,
        'sender': sender,
        'job': job,
        if (title != null) 'title': title,
        'created': created.toIso8601String(),
        'payload': payload
      });
  factory CrewPacket.decode(String text) {
    if (utf8.encode(text).length > 1024 * 1024)
      throw const FormatException('File is too large (maximum 1 MB).');
    final value = jsonDecode(text);
    if (value is! Map ||
        value['format'] != 'pipe-and-wire' ||
        value['version'] != 1 ||
        !['report', 'job_update'].contains(value['kind']) ||
        value['payload'] is! Map) {
      throw const FormatException('Not a supported Pipe & Wire file.');
    }
    for (final key in ['id', 'sender', 'job', 'created']) {
      if (value[key] is! String ||
          (value[key] as String).isEmpty ||
          (value[key] as String).length > 200) {
        throw const FormatException('Invalid file details.');
      }
    }
    final created = DateTime.tryParse(value['created']);
    if (created == null) throw const FormatException('Invalid file date.');
    final title = value['title'];
    if (title != null &&
        (title is! String || title.trim().isEmpty || title.length > 200)) {
      throw const FormatException('Invalid attachment title.');
    }
    final payload = Map<String, dynamic>.from(value['payload']);
    if (value['kind'] == 'report' &&
        (payload['message'] is! String ||
            (payload['message'] as String).trim().isEmpty ||
            (payload['message'] as String).length > 10000)) {
      throw const FormatException('Invalid crew report.');
    }
    if (value['kind'] == 'job_update') {
      for (final key in [
        'tasks',
        'daily',
        'inventory',
        'generalMaterials',
        'materialButtons',
        'locations'
      ]) {
        if (payload[key] is! List || (payload[key] as List).length > 5000)
          throw const FormatException('Incomplete job update.');
      }
    }
    if (value['kind'] == 'report' && payload.containsKey('changes')) {
      final changes = payload['changes'];
      if (changes is! List ||
          changes.length > 5000 ||
          changes.any((c) =>
              c is! Map ||
              c['id'] is! String ||
              c['taskId'] is! String ||
              c['title'] is! String ||
              c['location'] is! String ||
              !['status', 'materials', 'newTask'].contains(c['field']) ||
              (c['field'] == 'materials' &&
                  (c['before'] is! List || c['after'] is! List)) ||
              (c['field'] == 'newTask' && c['after'] is! Map) ||
              (c['field'] == 'status' &&
                  (c['taskId'] == '' ||
                      !['Not started', 'In progress', 'Blocked', 'Completed']
                          .contains(c['after']))))) {
        throw const FormatException('Invalid worker changes.');
      }
    }
    return CrewPacket(
        kind: value['kind'],
        sender: value['sender'],
        job: value['job'],
        title: title as String?,
        id: value['id'],
        created: created,
        payload: payload);
  }
}

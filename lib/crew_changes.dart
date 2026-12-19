import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'crew_packet.dart';

const crewChangesKey = 'pipe_wire_changes_v1';

/// Changes keep their original value so importing cannot silently overwrite
/// a coordinator's newer edits. Inventory counts are deliberately separate.
List<Map<String, dynamic>> boardChanges(Map before, Map after) {
  final changes = <Map<String, dynamic>>[];
  final oldTasks = {for (final t in before['tasks'] as List) t['id']: t};
  for (final task in after['tasks'] as List) {
    final old = oldTasks[task['id']];
    if (old == null) continue;
    for (final field in ['status', 'materials']) {
      if (jsonEncode(old[field]) == jsonEncode(task[field])) continue;
      changes.add({
        'id': newCrewId(),
        'taskId': task['id'],
        'title': task['title'],
        'location': task['location'] ?? '',
        'field': field,
        'before': old[field],
        'after': task[field],
      });
    }
  }
  if (jsonEncode(before['generalMaterials']) !=
      jsonEncode(after['generalMaterials'])) {
    changes.add({
      'id': newCrewId(),
      'taskId': '',
      'title': 'Unassigned materials',
      'location': '',
      'field': 'materials',
      'before': before['generalMaterials'],
      'after': after['generalMaterials'],
    });
  }
  // New tasks can be reviewed and added as complete task records.
  for (final task in after['tasks'] as List) {
    if (!oldTasks.containsKey(task['id'])) {
      changes.add({
        'id': newCrewId(),
        'taskId': task['id'],
        'title': task['title'],
        'location': task['location'] ?? '',
        'field': 'newTask',
        'before': null,
        'after': task,
      });
    }
  }
  return changes;
}

String describeCrewChange(Map change) {
  final where =
      '${change['title']}${change['location'] == '' ? '' : ' • ${change['location']}'}';
  if (change['field'] == 'status') return '$where → ${change['after']}';
  if (change['field'] == 'newTask') return 'New task: $where';
  final items = (change['after'] as List)
      .map((m) =>
          '${m['quantity']} ${m['unit']} • ${m['name']}${m['size'] == '' ? '' : ' • ${m['size']}'} • ${m['state']}')
      .join('\n');
  return '$where — updated material list:\n${items.isEmpty ? 'No materials' : items}';
}

/// Keep the original value and the latest value of repeated local edits.
/// A discontinuous chain is retained for manual review rather than guessed.
List<Map<String, dynamic>> compactCrewChanges(List changes) {
  final result = <Map<String, dynamic>>[];
  for (final raw in changes) {
    final change = Map<String, dynamic>.from(raw);
    final index = result.lastIndexWhere((item) =>
        item['taskId'] == change['taskId'] && item['field'] == change['field']);
    if (index >= 0 &&
        change['field'] != 'newTask' &&
        jsonEncode(result[index]['after']) == jsonEncode(change['before'])) {
      final original = result[index];
      original['after'] = change['after'];
      original['title'] = change['title'];
      original['location'] = change['location'];
      if (jsonEncode(original['before']) == jsonEncode(original['after']))
        result.removeAt(index);
    } else {
      result.add(change);
    }
  }
  return result;
}

Future<void> recordCrewChanges(
    SharedPreferences prefs, Map<String, dynamic> board,
    {required Map<String, dynamic> previous, bool collect = true}) async {
  final raw = prefs.getString(crewChangesKey);
  final data = raw == null
      ? <String, dynamic>{'baseline': previous, 'changes': <dynamic>[]}
      : Map<String, dynamic>.from(jsonDecode(raw));
  if (collect) {
    data['changes'] = compactCrewChanges([
      ...(data['changes'] as List),
      ...boardChanges(data['baseline'] as Map, board)
    ]);
  }
  data['baseline'] = board;
  if (!await prefs.setString(crewChangesKey, jsonEncode(data))) {
    throw StateError('Could not save outgoing crew changes.');
  }
}

Map<String, dynamic> applyCrewChanges(
    Map<String, dynamic> board, List changes) {
  final result = Map<String, dynamic>.from(jsonDecode(jsonEncode(board)));
  final tasks = result['tasks'] as List;
  for (final raw in changes) {
    final change = Map<String, dynamic>.from(raw);
    final field = change['field'];
    if (!['status', 'materials', 'newTask'].contains(field) ||
        change['taskId'] is! String ||
        change['title'] is! String) {
      throw const FormatException('Invalid worker change.');
    }
    final matches = tasks.where((t) => t['id'] == change['taskId']).toList();
    if (field == 'newTask') {
      if (matches.isNotEmpty)
        throw StateError('Task already exists: ${change['title']}.');
      if (change['after'] is! Map ||
          change['after']['id'] != change['taskId']) {
        throw const FormatException('Invalid new task.');
      }
      tasks.add(change['after']);
      continue;
    }
    final target = change['taskId'] == ''
        ? result
        : matches.length == 1
            ? matches.first
            : null;
    if (target == null) throw StateError('Task not found: ${change['title']}.');
    final key = change['taskId'] == '' ? 'generalMaterials' : field;
    if (jsonEncode(target[key]) != jsonEncode(change['before'])) {
      throw StateError(
          'This item has changed on this phone: ${change['title']}. Keep the report for manual review.');
    }
    target[key] = change['after'];
    if (field == 'status') {
      target['completed'] = change['after'] == 'Completed'
          ? DateTime.now().toIso8601String()
          : null;
    }
  }
  return result;
}

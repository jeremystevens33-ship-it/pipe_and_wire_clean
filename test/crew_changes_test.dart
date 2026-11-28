import 'package:flutter_test/flutter_test.dart';
import '../lib/crew_changes.dart';

void main() {
  Map<String, dynamic> board(String status) => {
        'tasks': [
          {
            'id': 'task-1',
            'title': 'Lights',
            'location': '201',
            'status': status,
            'materials': <dynamic>[]
          }
        ],
        'generalMaterials': <dynamic>[],
      };
  test('completion update leaves other board data intact', () {
    final before = board('Not started')
      ..['inventory'] = [
        {'balance': 25}
      ];
    final changes = boardChanges(before, board('Completed'));
    final result = applyCrewChanges(before, changes);
    expect(result['tasks'][0]['status'], 'Completed');
    expect(result['inventory'][0]['balance'], 25);
    expect(before['tasks'][0]['status'], 'Not started');
  });
  test('conflicting update and replay leave original board intact', () {
    final changes = boardChanges(board('Not started'), board('Completed'));
    final newer = board('In progress');
    expect(() => applyCrewChanges(newer, changes), throwsStateError);
    expect(newer['tasks'][0]['status'], 'In progress');
    expect(
        () => applyCrewChanges(board('Completed'), changes), throwsStateError);
  });
  test(
      'material snapshots replace lists rather than adding duplicate quantities',
      () {
    final before = board('Not started');
    final after = board('Not started');
    after['tasks'][0]['materials'] = [
      {'name': 'Connector', 'quantity': '12'}
    ];
    final result = applyCrewChanges(before, boardChanges(before, after));
    expect(result['tasks'][0]['materials'], hasLength(1));
    expect(result['tasks'][0]['materials'][0]['quantity'], '12');
  });
}

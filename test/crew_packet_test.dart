import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/crew_packet.dart';
import 'package:pipe_and_wire_clean/job_material_catalog.dart';

void main() {
  test('report attachment preserves sender, job and multiline text', () {
    final sent = CrewPacket(
        kind: 'report',
        sender: 'Priscilla Santana',
        job: 'Room 201',
        payload: {'message': 'Finished boxes.\nNeed 12 half-inch connectors.'});
    final received = CrewPacket.decode(sent.encode());
    expect(sent.filename, 'Room-201-Crew-Report.pw');
    expect(received.filename, 'Room-201-Crew-Report.pw');
    expect(received.id, sent.id);
    expect(received.sender, 'Priscilla Santana');
    expect(received.payload['message'], sent.payload['message']);
    expect(received.created, sent.created);
  });
  test('future versions and ordinary text cannot be imported as updates', () {
    final sent = CrewPacket(
        kind: 'report',
        sender: 'Jeremy',
        job: 'Job',
        payload: {'message': 'Done'});
    final future = jsonDecode(sent.encode()) as Map<String, dynamic>;
    future['version'] = 2;
    expect(() => CrewPacket.decode(jsonEncode(future)), throwsFormatException);
    expect(() => CrewPacket.decode('Some message'), throwsFormatException);
  });
  test('incomplete snapshots and oversized attachments are rejected', () {
    final incomplete = CrewPacket(
        kind: 'job_update',
        sender: 'Foreman',
        job: 'Job',
        payload: {'tasks': []});
    expect(() => CrewPacket.decode(incomplete.encode()), throwsFormatException);
    expect(() => CrewPacket.decode('x' * (1024 * 1024 + 1)),
        throwsFormatException);
  });
  test('saved option and selected size survive a job update file', () {
    final choice = MaterialChoice('Drill Bits', 'Drill Bits — Hole saw',
        variant: 'Hole saw', quickSizes: ['1/2"', '1"'], defaultSize: '1"');
    final packet =
        CrewPacket(kind: 'job_update', sender: 'Foreman', job: 'Job', payload: {
      'tasks': [],
      'daily': [],
      'inventory': [],
      'generalMaterials': [],
      'locations': ['Electric room'],
      'materialButtons': [choice.toJson()],
    });
    final received = CrewPacket.decode(packet.encode());
    expect(packet.filename, 'Job-Job-Update.pw');
    expect(received.id, packet.id);
    final restored = MaterialChoice.fromJson(Map<String, dynamic>.from(
        (received.payload['materialButtons'] as List).single));
    expect(restored.variant, 'Hole saw');
    expect(restored.quickSizes, ['1/2"', '1"']);
    expect(restored.defaultSize, '1"');
  });
  test('edited update title persists with a safe attachment filename', () {
    final packet = CrewPacket(
        kind: 'job_update',
        sender: 'Jeremy',
        job: 'VA',
        title: 'VA / update 2.pw',
        payload: {
          'tasks': [],
          'daily': [],
          'inventory': [],
          'generalMaterials': [],
          'materialButtons': [],
          'locations': [],
        });
    final received = CrewPacket.decode(packet.encode());
    expect(received.title, 'VA / update 2.pw');
    expect(received.filename, 'VA-update-2.pw');
    expect(crewFileName('x' * 200).length, 103);
  });
}

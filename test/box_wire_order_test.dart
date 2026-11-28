import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_wire_order.dart';

void main() {
  test(
      'each shared neutral stays after its hot group, with odd groups together',
      () {
    final entries = [
      for (var n = 1; n <= 11; n++) BoxWireOrderEntry('h$n', 'H', 'LP', {n}, n),
      const BoxWireOrderEntry('n246', 'N', 'LP', {2, 4, 6}, 20),
      const BoxWireOrderEntry('n7911', 'N', 'LP', {7, 9, 11}, 21),
      const BoxWireOrderEntry('n135', 'N', 'LP', {1, 3, 5}, 22),
      const BoxWireOrderEntry('g', 'G', '', {}, 23),
    ];
    final result = orderBoxWires(entries);
    expect(result.take(12), [
      'h1',
      'h3',
      'h5',
      'n135',
      'h7',
      'h9',
      'h11',
      'n7911',
      'h2',
      'h4',
      'h6',
      'n246'
    ]);
    expect(result.toSet().length, entries.length);
    expect(result.last, 'g');
    expect(entries.first.circuits, {1});
  });
  test('same circuit numbers in different panels do not share a display group',
      () {
    final result = orderBoxWires(const [
      BoxWireOrderEntry('a1', 'H', 'A', {1}, 0),
      BoxWireOrderEntry('b1', 'H', 'B', {1}, 1),
      BoxWireOrderEntry('bn', 'N', 'B', {1}, 2),
      BoxWireOrderEntry('an', 'N', 'A', {1}, 3),
    ]);
    expect(result, ['a1', 'an', 'b1', 'bn']);
  });
  test('unassigned and ambiguously paired wires are retained without guessing',
      () {
    final result = orderBoxWires(const [
      BoxWireOrderEntry('h', 'H', '', {1}, 0),
      BoxWireOrderEntry('n1', 'N', '', {1}, 1),
      BoxWireOrderEntry('n2', 'N', '', {1}, 2),
      BoxWireOrderEntry('blank', 'H', '', {}, 3),
    ]);
    expect(result, ['h', 'blank', 'n1', 'n2']);
  });
}

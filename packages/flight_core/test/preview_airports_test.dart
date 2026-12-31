import 'package:flight_core/preview_airports.dart';
import 'package:test/test.dart';

void main() {
  const PreviewAirport airport = PreviewAirport(
    id: 'DEMO-01',
    name: 'Alder Inlet',
  );
  const Map<String, bool> queries = <String, bool>{
    '': true,
    '  \t ': true,
    'DeMo-01': true,
    'ALDER': true,
    'inlet\t  demo-01': true,
    'inlet demo-02': false,
    'KSEA': false,
    '\u{1F681}': false,
  };
  for (final MapEntry<String, bool> entry in queries.entries) {
    test('matches airport query "${entry.key}" as ${entry.value}', () {
      expect(airport.matches(entry.key), entry.value);
    });
  }
}

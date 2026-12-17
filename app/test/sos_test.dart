import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/features/sos/sos_page.dart';

void main() {
  test('the SMS text has the message, the place with a map link, and the name', () {
    final s = placeMessage('I am safe.', (2.2401, 102.2702), 'Nadia');
    expect(s, startsWith('I am safe.\n2.24010, 102.27020\n'));
    expect(s, contains('https://www.openstreetmap.org/?mlat=2.24010&mlon=102.27020#map=17'));
    expect(s, endsWith('\n- Nadia'));
  });

  test('with no GPS fix, it says so', () {
    expect(placeMessage('I am safe.', null, null), 'I am safe.\nMy location is not available.');
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:sanad/domain/models.dart';
import 'package:sanad/features/help/cards.dart';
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

  group('medical info', () {
    test('starts empty', () {
      expect(MedicalInfo.empty.isEmpty, isTrue);
      expect(const MedicalInfo(allergies: 'Penicillin').isEmpty, isFalse);
    });

    test('keeps every field through JSON', () {
      const m = MedicalInfo(bloodType: 'O+', allergies: 'Penicillin', conditions: 'Asthma, inhaler', contactName: 'Aisyah', contactPhone: '012-000 0000');
      final back = MedicalInfo.fromJson(m.toJson());
      expect(back.toJson(), m.toJson());
    });

    test('drops a blood type it does not know', () {
      expect(MedicalInfo.fromJson({'bloodType': 'Z'}).bloodType, isNull);
      expect(MedicalInfo.fromJson({}).isEmpty, isTrue);
    });
  });

  test('the on-my-way SMS has the time, the reference and the name', () {
    expect(onMyWayMessage(minutes: 20, ref: 'SND-FRWVQK', name: 'Nadia'), "I'm on my way. About 20 min.\nRef SND-FRWVQK\n- Nadia");
    expect(onMyWayMessage(minutes: null, ref: 'SND-FRWVQK', name: ''), "I'm on my way.\nRef SND-FRWVQK");
  });
}

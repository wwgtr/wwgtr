import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/hekma_notes_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = HekmaNotesService.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await service.debugReset();
  });

  test('saves, trims and reads an explanation', () async {
    await service.save(42, '  تأمل شخصي  ');

    expect(service.textFor(42), 'تأمل شخصي');
    expect(service.notes[42], 'تأمل شخصي');
  });

  test('notifies listeners when an explanation changes', () async {
    var notifications = 0;
    void listener() => notifications++;
    service.addListener(listener);
    addTearDown(() => service.removeListener(listener));

    await service.save(7, 'شرح');
    await service.save(7, 'شرح محدث');

    expect(notifications, 2);
  });

  test('persists explanations and reloads them from storage', () async {
    await service.save(3, 'معنى الحكمة');
    await service.debugReload();

    expect(service.textFor(3), 'معنى الحكمة');
  });

  test('removes an explanation when saved empty', () async {
    await service.save(9, 'شرح مؤقت');
    await service.save(9, '   ');

    expect(service.textFor(9), isNull);
    expect(service.notes.containsKey(9), isFalse);
  });
}

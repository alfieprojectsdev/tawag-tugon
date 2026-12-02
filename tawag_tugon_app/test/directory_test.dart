import 'package:flutter_test/flutter_test.dart';

import 'package:tawag_tugon_app/directory.dart';
import 'package:tawag_tugon_app/seed_data.dart';

Map<String, dynamic> c(String name, String category, int priority) => {
  'name': name,
  'category': category,
  'priority': priority,
};

void main() {
  test('top three by priority become the big buttons', () {
    final d = buildDirectory([
      c('Low', 'Utility', 10),
      c('911', 'Emergency', 100),
      c('EOC', 'Emergency', 94),
      c('122', 'Emergency', 95),
    ]);
    expect(d.hero.map((x) => x['name']), ['911', '122', 'EOC']);
    expect(d.groups.single.title, 'Utilities');
  });

  test('groups follow groupOrder, police and fire share one group', () {
    final d = buildDirectory([
      c('a', 'Emergency', 100),
      c('b', 'Emergency', 99),
      c('c', 'Emergency', 98),
      c('Fire', 'Fire', 80),
      c('Police', 'Police', 85),
      c('Red Cross', 'Medical', 88),
    ]);
    expect(d.groups.map((g) => g.title), ['Medical', 'Police and fire']);
    expect(d.groups[1].contacts.map((x) => x['name']), ['Police', 'Fire']);
  });

  test('unknown category goes to Other numbers at the end', () {
    final d = buildDirectory([
      c('Mystery', 'Something new', 70),
      c('Meralco', 'Utility', 30),
    ], heroCount: 0);
    expect(d.groups.map((g) => g.title), ['Utilities', otherGroupTitle]);
  });

  test('bundled list: 911, 122 and EOC landline on top, every contact shown once', () {
    final d = buildDirectory(seedContacts);
    expect(d.hero.map((x) => x['phone_number']), ['911', '122', '(02) 8988-4242']);
    final shown = d.hero.length + d.groups.fold<int>(0, (n, g) => n + g.contacts.length);
    expect(shown, seedContacts.length);
    expect(d.groups.any((g) => g.title == otherGroupTitle), isFalse);
  });
}

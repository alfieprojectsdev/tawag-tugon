/// Splits the contact list into the big buttons at the top and the
/// category groups below them. Pure Dart so it can be unit-tested.
library;

class DirectoryGroup {
  final String title;
  final List<Map<String, dynamic>> contacts;
  const DirectoryGroup(this.title, this.contacts);
}

/// Display order of the groups and the contact categories each one takes.
/// A category not listed here lands in "Other numbers" at the end.
const List<(String, Set<String>)> groupOrder = [
  ('Emergency Operations Center', {'Emergency'}),
  ('Rescue and ambulance', {'Rescue'}),
  ('Medical', {'Medical'}),
  ('Police and fire', {'Police', 'Fire'}),
  ('Barangay', {'Barangay'}),
  ('Traffic and child protection', {'Traffic', 'Social Welfare'}),
  ('Utilities', {'Utility'}),
];

const String otherGroupTitle = 'Other numbers';

/// The [heroCount] highest-priority contacts become the big buttons; the
/// rest are grouped by [groupOrder], highest priority first within each
/// group. Empty groups are dropped.
({List<Map<String, dynamic>> hero, List<DirectoryGroup> groups})
buildDirectory(List<Map<String, dynamic>> contacts, {int heroCount = 3}) {
  final sorted = List<Map<String, dynamic>>.of(contacts)
    ..sort(
      (a, b) =>
          ((b['priority'] as int?) ?? 0).compareTo((a['priority'] as int?) ?? 0),
    );
  final hero = sorted.take(heroCount).toList();
  final rest = sorted.skip(heroCount);

  final buckets = <String, List<Map<String, dynamic>>>{};
  for (final contact in rest) {
    final category = contact['category'] as String? ?? '';
    final title = groupOrder
        .firstWhere(
          (g) => g.$2.contains(category),
          orElse: () => (otherGroupTitle, const <String>{}),
        )
        .$1;
    buckets.putIfAbsent(title, () => []).add(contact);
  }

  final groups = [
    for (final (title, _) in groupOrder)
      if (buckets[title] != null) DirectoryGroup(title, buckets[title]!),
    if (buckets[otherGroupTitle] != null)
      DirectoryGroup(otherGroupTitle, buckets[otherGroupTitle]!),
  ];
  return (hero: hero, groups: groups);
}

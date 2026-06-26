import 'package:hive/hive.dart';

class Contact {
  final String id;
  final String name;
  final String avatarUrl;

  Contact({required this.id, required this.name, this.avatarUrl = ''});

  /// Save this contact to Hive so we can recall it later
  static Future<void> save(Contact contact) async {
    final box = Hive.box('contacts_box');
    await box.put(contact.id, {
      'id': contact.id,
      'name': contact.name,
      'avatarUrl': contact.avatarUrl,
    });
  }

  /// Load all saved contacts from Hive
  static List<Contact> loadAll() {
    final box = Hive.box('contacts_box');
    return box.values.map((v) {
      final map = Map<String, dynamic>.from(v as Map);
      return Contact(
        id: map['id'] as String,
        name: map['name'] as String,
        avatarUrl: (map['avatarUrl'] as String?) ?? '',
      );
    }).toList();
  }

  /// Find contacts whose name or id contains the query (case-insensitive)
  static List<Contact> search(String query) {
    final q = query.toLowerCase();
    return loadAll()
        .where((c) => c.id.contains(q) || c.name.toLowerCase().contains(q))
        .toList();
  }
}

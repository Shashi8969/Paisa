import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

class ContactEntry {
  final String name;
  final String phone;
  ContactEntry({required this.name, required this.phone});
}

class ContactsService {
  // Request permission then fetch all contacts with a phone number
  Future<List<ContactEntry>> fetchContacts() async {
    final status = await Permission.contacts.request();
    if (!status.isGranted) return [];

    final contacts = await FlutterContacts.getContacts(
      withProperties: true,
      withPhoto: false,
    );

    final result = <ContactEntry>[];
    for (final c in contacts) {
      if (c.phones.isEmpty) continue;
      final phone = c.phones.first.number
          .replaceAll(RegExp(r'\s|-|\(|\)'), ''); // normalise
      result.add(ContactEntry(
        name:  c.displayName,
        phone: phone,
      ));
    }

    // Sort alphabetically
    result.sort((a, b) => a.name.compareTo(b.name));
    return result;
  }

  // Filter contacts by search query
  List<ContactEntry> search(List<ContactEntry> contacts, String query) {
    if (query.isEmpty) return contacts;
    final q = query.toLowerCase();
    return contacts.where((c) =>
      c.name.toLowerCase().contains(q) || c.phone.contains(q)
    ).toList();
  }
}

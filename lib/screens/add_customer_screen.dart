import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../services/contacts_service.dart';

const _avatarColors = [
  '#818CF8', '#22C55E', '#F87171', '#FBBF24', '#34D399',
  '#60A5FA', '#F472B6', '#A78BFA', '#FB923C', '#2DD4BF',
];

class AddCustomerScreen extends ConsumerStatefulWidget {
  const AddCustomerScreen({super.key});
  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  final _nameCtrl  = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _fromContacts    = false; // default manual — contacts don't work on web
  bool _loadingContacts = false;
  bool _saving          = false;
  List<ContactEntry> _contacts = [];
  List<ContactEntry> _filtered = [];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() => _loadingContacts = true);
    final contacts = await ref.read(contactsServiceProvider).fetchContacts();
    if (mounted) {
      setState(() {
        _contacts = contacts;
        _filtered = contacts;
        _loadingContacts = false;
      });
    }
  }

  void _filterContacts(String query) {
    setState(() {
      _filtered = ref.read(contactsServiceProvider).search(_contacts, query);
    });
  }

  Future<void> _addCustomer({String? name, String? phone}) async {
    final n = (name ?? _nameCtrl.text.trim());
    final p = (phone ?? _phoneCtrl.text.trim());

    if (n.isEmpty) {
      _showError('Please enter a customer name');
      return;
    }

    setState(() => _saving = true);

    try {
      final color = _avatarColors[DateTime.now().millisecond % _avatarColors.length];
      await ref.read(firestoreServiceProvider).addCustomer(
        name: n,
        phone: p,
        avatarColor: color,
      );

      if (!mounted) return;

      // Show success then navigate
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Text('$n added successfully!',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
          backgroundColor: const Color(0xFF22C55E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      context.go('/customers');

    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _showError('Failed to add customer. Check your internet and try again.');
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFFF87171),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Customer')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Toggle
            Container(
              decoration: BoxDecoration(
                color: PaisaColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(children: [
                _ToggleTab(
                  icon: Icons.edit_outlined,
                  label: 'Manual entry',
                  active: !_fromContacts,
                  onTap: () => setState(() => _fromContacts = false),
                ),
                _ToggleTab(
                  icon: Icons.contacts_outlined,
                  label: 'From contacts',
                  active: _fromContacts,
                  onTap: () {
                    setState(() => _fromContacts = true);
                    if (_contacts.isEmpty) _loadContacts();
                  },
                ),
              ]),
            ),
            const SizedBox(height: 24),

            if (!_fromContacts) ...[
              // ── Manual entry ─────────────────────────────────────
              Text('Customer name *',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: PaisaColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'e.g. Vinay Kumar',
                  prefixIcon: Icon(Icons.person_outline,
                      color: PaisaColors.textMuted, size: 20),
                ),
              ),
              const SizedBox(height: 16),
              Text('Phone number (optional)',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: PaisaColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'e.g. 9876543210',
                  prefixIcon: Icon(Icons.phone_outlined,
                      color: PaisaColors.textMuted, size: 20),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _saving ? null : _addCustomer,
                  child: _saving
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 18, width: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            ),
                            SizedBox(width: 12),
                            Text('Saving...'),
                          ],
                        )
                      : const Text('Add Customer'),
                ),
              ),
            ] else ...[
              // ── From contacts ────────────────────────────────────
              TextField(
                onChanged: _filterContacts,
                decoration: const InputDecoration(
                  hintText: 'Search contacts...',
                  prefixIcon: Icon(Icons.search,
                      color: PaisaColors.textMuted),
                ),
              ),
              const SizedBox(height: 12),
              if (_loadingContacts)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(
                        color: PaisaColors.primary),
                  ),
                )
              else if (_filtered.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(children: [
                      const Icon(Icons.contacts_outlined,
                          size: 48, color: PaisaColors.textMuted),
                      const SizedBox(height: 12),
                      Text(
                        _contacts.isEmpty
                            ? 'No contacts found.\nContacts may not be available on web.'
                            : 'No matching contacts.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ]),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filtered.length,
                  itemBuilder: (ctx, i) {
                    final c = _filtered[i];
                    return ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
                      leading: CircleAvatar(
                        backgroundColor:
                            PaisaColors.primary.withAlpha(40),
                        child: Text(
                          c.name.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                              color: PaisaColors.primary,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      title: Text(c.name,
                          style: Theme.of(context).textTheme.titleMedium),
                      subtitle: Text(c.phone,
                          style: Theme.of(context).textTheme.bodySmall),
                      trailing: Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          color: PaisaColors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.add,
                            color: Colors.white, size: 18),
                      ),
                      onTap: _saving
                          ? null
                          : () => _addCustomer(
                              name: c.name, phone: c.phone),
                    );
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ToggleTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ToggleTab(
      {required this.icon,
      required this.label,
      required this.active,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? PaisaColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon,
                size: 15,
                color: active ? Colors.white : PaisaColors.textMuted),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                  color: active ? Colors.white : PaisaColors.textMuted,
                  fontWeight:
                      active ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 12,
                )),
          ]),
        ),
      ),
    );
  }
}

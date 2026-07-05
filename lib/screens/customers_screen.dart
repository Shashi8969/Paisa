// ═════════════════════════════════════════════════════════════════════════════
// customers_screen.dart
// ═════════════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../models/customer_model.dart';

final _rupee = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class CustomersScreen extends ConsumerWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customers = ref.watch(filteredCustomersProvider);
    final search    = ref.watch(customerSearchProvider);
    final filter    = ref.watch(customerFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined),
            onPressed: () => context.go('/add-customer'),
          ),
        ],
      ),
      body: Column(children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            onChanged: (v) => ref.read(customerSearchProvider.notifier).state = v,
            decoration: const InputDecoration(
              hintText: 'Search customers...',
              prefixIcon: Icon(Icons.search, color: PaisaColors.textMuted),
            ),
          ),
        ),
        // Filter chips
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _FilterChip(label: 'All',        value: 'all',       current: filter, ref: ref),
              const SizedBox(width: 8),
              _FilterChip(label: 'To receive', value: 'toReceive', current: filter, ref: ref),
              const SizedBox(width: 8),
              _FilterChip(label: 'To pay',     value: 'toPay',     current: filter, ref: ref),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Customer list
        Expanded(
          child: customers.isEmpty
            ? Center(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.people_outline, size: 56, color: PaisaColors.textMuted),
                  const SizedBox(height: 12),
                  Text(search.isNotEmpty ? 'No customers found' : 'Add your first customer',
                      style: Theme.of(context).textTheme.bodyLarge),
                  if (search.isEmpty) ...[
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => context.go('/add-customer'),
                      child: const Text('Add customer'),
                    ),
                  ],
                ]),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemCount: customers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) => _CustomerCard(customer: customers[i]),
              ),
        ),
      ]),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label, value, current;
  final WidgetRef ref;
  const _FilterChip({required this.label, required this.value, required this.current, required this.ref});

  @override
  Widget build(BuildContext context) {
    final active = value == current;
    return GestureDetector(
      onTap: () => ref.read(customerFilterProvider.notifier).state = value,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color:  active ? PaisaColors.primary : PaisaColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? PaisaColors.primary : PaisaColors.border),
        ),
        child: Text(label, style: TextStyle(
          color: active ? Colors.white : PaisaColors.textMuted,
          fontSize: 12, fontWeight: FontWeight.w600,
        )),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  final CustomerModel customer;
  const _CustomerCard({required this.customer});

  @override
  Widget build(BuildContext context) {
    final isPositive = customer.netBalance >= 0;
    return GestureDetector(
      onTap: () => context.go('/customer/${customer.id}'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: PaisaColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PaisaColors.border),
        ),
        child: Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: PaisaColors.primary.withOpacity(0.15),
            child: Text(customer.initials, style: const TextStyle(
              color: PaisaColors.primary, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(customer.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(customer.lastTransactionAt != null
                ? 'Last txn: ${DateFormat('d MMM').format(customer.lastTransactionAt!)}'
                : 'No transactions yet',
              style: Theme.of(context).textTheme.bodySmall),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(_rupee.format(customer.netBalance.abs()), style: TextStyle(
              color: isPositive ? PaisaColors.credit : PaisaColors.debit,
              fontWeight: FontWeight.w700, fontSize: 14,
            )),
            const SizedBox(height: 2),
            Text(isPositive ? 'to receive' : 'to pay',
              style: TextStyle(
                color: (isPositive ? PaisaColors.credit : PaisaColors.debit).withOpacity(0.7),
                fontSize: 10,
              )),
          ]),
        ]),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../models/customer_model.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ADD TRANSACTION SCREEN
// ═══════════════════════════════════════════════════════════════════════════
class AddTransactionScreen extends ConsumerStatefulWidget {
  final String customerId;
  final String customerName;
  final TransactionType initialType;

  const AddTransactionScreen({
    super.key,
    required this.customerId,
    required this.customerName,
    this.initialType = TransactionType.gave,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState
    extends ConsumerState<AddTransactionScreen> {
  late TransactionType _type;
  final _amountCtrl = TextEditingController();
  final _noteCtrl   = TextEditingController();
  DateTime _date    = DateTime.now();
  bool _saving      = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType; // use the type passed in — never resets
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final img = await ImagePicker()
          .pickImage(source: ImageSource.camera, imageQuality: 60);
      if (img != null) {
        _showSnack('Bill photo added', color: PaisaColors.primary);
      }
    } catch (_) {
      _showSnack('Camera not available on web', color: PaisaColors.gold);
    }
  }

  Future<void> _save() async {
    // Validate amount
    final raw = _amountCtrl.text.replaceAll(',', '').trim();
    if (raw.isEmpty) {
      _showSnack('Please enter an amount', color: PaisaColors.debit);
      return;
    }
    final amount = double.tryParse(raw);
    if (amount == null || amount <= 0) {
      _showSnack('Enter a valid amount greater than 0',
          color: PaisaColors.debit);
      return;
    }

    setState(() => _saving = true);

    try {
      await ref.read(firestoreServiceProvider).addTransaction(
        customerId:   widget.customerId,
        customerName: widget.customerName,
        type:         _type,
        amount:       amount,
        date:         _date,
        note:         _noteCtrl.text.trim(),
      );

      if (!mounted) return;

      // Success snackbar
      final isGot   = _type == TransactionType.got;
      final amtText = '₹${amount.toStringAsFixed(0)}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            Icon(
              isGot
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Text(
              isGot
                  ? '$amtText received — saved!'
                  : '$amtText given — saved!',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ]),
          backgroundColor:
              isGot ? const Color(0xFF22C55E) : const Color(0xFF818CF8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );

      // Short delay so user sees the banner, then pop back
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        _showSnack('Error saving. Check internet and try again.',
            color: PaisaColors.debit);
        setState(() => _saving = false);
      }
    }
  }

  void _showSnack(String msg, {Color color = PaisaColors.primary}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg,
            style: const TextStyle(fontWeight: FontWeight.w500)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isGot = _type == TransactionType.got;

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Transaction'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Customer label ────────────────────────────────────
            Text('Customer', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: PaisaColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: PaisaColors.primary.withAlpha(80)),
              ),
              child: Row(children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: PaisaColors.primary.withAlpha(40),
                  child: Text(
                    widget.customerName
                        .substring(0, 1)
                        .toUpperCase(),
                    style: const TextStyle(
                        color: PaisaColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13),
                  ),
                ),
                const SizedBox(width: 12),
                Text(widget.customerName,
                    style: Theme.of(context).textTheme.titleMedium),
              ]),
            ),
            const SizedBox(height: 20),

            // ── I gave / I got toggle ─────────────────────────────
            Text('Transaction type',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: PaisaColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(children: [
                // I gave
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_type != TransactionType.gave) {
                        setState(() => _type = TransactionType.gave);
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _type == TransactionType.gave
                            ? PaisaColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.arrow_upward_rounded,
                            size: 16,
                            color: _type == TransactionType.gave
                                ? Colors.white
                                : PaisaColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'I gave',
                            style: TextStyle(
                              color: _type == TransactionType.gave
                                  ? Colors.white
                                  : PaisaColors.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // I got
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_type != TransactionType.got) {
                        setState(() => _type = TransactionType.got);
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _type == TransactionType.got
                            ? PaisaColors.credit
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.arrow_downward_rounded,
                            size: 16,
                            color: _type == TransactionType.got
                                ? Colors.white
                                : PaisaColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'I got',
                            style: TextStyle(
                              color: _type == TransactionType.got
                                  ? Colors.white
                                  : PaisaColors.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Amount ────────────────────────────────────────────
            Text('Amount (₹)', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
              ],
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PaisaColors.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
              decoration: const InputDecoration(
                hintText: '0',
                hintStyle: TextStyle(fontSize: 28),
              ),
            ),
            const SizedBox(height: 16),

            // ── Note ──────────────────────────────────────────────
            Text('Note (optional)',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              style: const TextStyle(color: PaisaColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'e.g. Rent for May, Loan, Purchase...',
              ),
            ),
            const SizedBox(height: 16),

            // ── Date + Photo ───────────────────────────────────────
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                          colorScheme: const ColorScheme.dark(
                            primary: PaisaColors.primary,
                            surface: PaisaColors.surface,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: PaisaColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: PaisaColors.border),
                    ),
                    child: Row(children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 16, color: PaisaColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('d MMM yyyy').format(_date),
                        style: const TextStyle(
                            color: PaisaColors.textPrimary,
                            fontSize: 13),
                      ),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: _pickPhoto,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: PaisaColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: PaisaColors.border),
                    ),
                    child: const Row(children: [
                      Icon(Icons.camera_alt_outlined,
                          size: 16, color: PaisaColors.textMuted),
                      SizedBox(width: 8),
                      Text('Add bill',
                          style: TextStyle(
                              color: PaisaColors.textMuted,
                              fontSize: 13)),
                    ]),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 32),

            // ── Save button ───────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isGot ? PaisaColors.credit : PaisaColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _saving
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 20, width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white),
                          ),
                          SizedBox(width: 12),
                          Text('Saving...',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600)),
                        ],
                      )
                    : Text(
                        isGot ? 'Save — I Got ₹' : 'Save — I Gave ₹',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CUSTOMER DETAIL SCREEN
// ═══════════════════════════════════════════════════════════════════════════
class CustomerDetailScreen extends ConsumerWidget {
  final String customerId;
  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customersAsync = ref.watch(customersProvider);
    final txnsAsync      = ref.watch(transactionsProvider(customerId));
    final fs             = ref.read(firestoreServiceProvider);
    final rupee = NumberFormat.currency(
        locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return customersAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(
            child: CircularProgressIndicator(color: PaisaColors.primary)),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $e')),
      ),
      data: (customers) {
        final customer =
            customers.where((c) => c.id == customerId).firstOrNull;
        if (customer == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Customer not found')),
          );
        }

        final isPositive = customer.netBalance >= 0;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Row(children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: PaisaColors.primary.withAlpha(40),
                child: Text(customer.initials,
                    style: const TextStyle(
                        color: PaisaColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 10)),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                    if (customer.phone.isNotEmpty)
                      Text(customer.phone,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 10, color: PaisaColors.textMuted)),
                  ],
                ),
              ),
            ]),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline,
                          color: PaisaColors.debit, size: 18),
                      SizedBox(width: 8),
                      Text('Delete customer',
                          style: TextStyle(color: PaisaColors.debit)),
                    ]),
                  ),
                ],
                onSelected: (v) async {
                  if (v == 'delete') {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        backgroundColor: PaisaColors.surface,
                        title: const Text('Delete customer?'),
                        content: Text(
                            'This will delete ${customer.name} and all their transactions.'),
                        actions: [
                          TextButton(
                              onPressed: () =>
                                  Navigator.pop(context, false),
                              child: const Text('Cancel')),
                          TextButton(
                              onPressed: () =>
                                  Navigator.pop(context, true),
                              child: const Text('Delete',
                                  style: TextStyle(
                                      color: PaisaColors.debit))),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await fs.deleteCustomer(customerId);
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  }
                },
              ),
            ],
          ),
          body: Column(children: [
            // Balance summary card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: PaisaColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: PaisaColors.border),
              ),
              child: Column(children: [
                Text('Total balance',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                Text(
                  rupee.format(customer.netBalance.abs()),
                  style: TextStyle(
                    color: isPositive
                        ? PaisaColors.credit
                        : PaisaColors.debit,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  isPositive
                      ? '${customer.name} owes you'
                      : 'You owe ${customer.name}',
                  style: TextStyle(
                    color: (isPositive
                            ? PaisaColors.credit
                            : PaisaColors.debit)
                        .withAlpha(180),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: PaisaColors.bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(children: [
                        const Text('Given',
                            style: TextStyle(
                                color: PaisaColors.textMuted,
                                fontSize: 11)),
                        const SizedBox(height: 4),
                        Text(rupee.format(customer.totalGiven),
                            style: const TextStyle(
                                color: PaisaColors.debit,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: PaisaColors.bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(children: [
                        const Text('Received',
                            style: TextStyle(
                                color: PaisaColors.textMuted,
                                fontSize: 11)),
                        const SizedBox(height: 4),
                        Text(rupee.format(customer.totalReceived),
                            style: const TextStyle(
                                color: PaisaColors.credit,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                      ]),
                    ),
                  ),
                ]),
              ]),
            ),

            // Action buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PaisaColors.credit,
                      minimumSize: const Size(0, 46),
                    ),
                    icon: const Icon(Icons.arrow_downward_rounded,
                        size: 16),
                    label: const Text('I Got ₹'),
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AddTransactionScreen(
                            customerId:   customerId,
                            customerName: customer.name,
                            initialType:  TransactionType.got,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PaisaColors.debit,
                      minimumSize: const Size(0, 46),
                    ),
                    icon: const Icon(Icons.arrow_upward_rounded,
                        size: 16),
                    label: const Text('I Gave ₹'),
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AddTransactionScreen(
                            customerId:   customerId,
                            customerName: customer.name,
                            initialType:  TransactionType.gave,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.share_outlined),
                  tooltip: 'Share reminder',
                  style: IconButton.styleFrom(
                    backgroundColor: PaisaColors.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final msg = customer.netBalance > 0
                        ? 'Hi ${customer.name}, you have a pending due of ${rupee.format(customer.netBalance)}. Please pay when convenient. 🙏'
                        : 'Hi ${customer.name}, your balance is settled. Thank you!';
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Message copied: $msg')));
                  },
                ),
              ]),
            ),
            const SizedBox(height: 16),

            // Transaction history header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Transaction history',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
            const SizedBox(height: 8),

            // Transaction list
            Expanded(
              child: txnsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                      color: PaisaColors.primary)),
                error: (e, _) =>
                    Center(child: Text('Error loading: $e')),
                data: (txns) {
                  if (txns.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.receipt_long_outlined,
                              size: 48, color: PaisaColors.textMuted),
                          const SizedBox(height: 12),
                          const Text('No transactions yet',
                              style: TextStyle(
                                  color: PaisaColors.textMuted)),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () =>
                                Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AddTransactionScreen(
                                  customerId:   customerId,
                                  customerName: customer.name,
                                ),
                              ),
                            ),
                            child: const Text('Add first transaction'),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    itemCount: txns.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 6),
                    itemBuilder: (ctx, i) {
                      final t = txns[i];
                      return Dismissible(
                        key: Key(t.id),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) => showDialog<bool>(
                          context: ctx,
                          builder: (_) => AlertDialog(
                            backgroundColor: PaisaColors.surface,
                            title:
                                const Text('Delete this transaction?'),
                            content: const Text(
                                'This will reverse the balance.'),
                            actions: [
                              TextButton(
                                  onPressed: () =>
                                      Navigator.pop(ctx, false),
                                  child: const Text('Cancel')),
                              TextButton(
                                  onPressed: () =>
                                      Navigator.pop(ctx, true),
                                  child: const Text('Delete',
                                      style: TextStyle(
                                          color: PaisaColors.debit))),
                            ],
                          ),
                        ),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 16),
                          decoration: BoxDecoration(
                            color: PaisaColors.debit.withAlpha(40),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.delete_outline,
                              color: PaisaColors.debit),
                        ),
                        onDismissed: (_) => fs.deleteTransaction(t),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: PaisaColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: PaisaColors.border),
                          ),
                          child: Row(children: [
                            Container(
                              width: 8, height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: t.isCredit
                                    ? PaisaColors.credit
                                    : PaisaColors.debit,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.isCredit
                                        ? 'Received'
                                        : 'Given',
                                    style: Theme.of(ctx)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${DateFormat('d MMM yyyy').format(t.date)}'
                                    '${t.note.isNotEmpty ? ' · ${t.note}' : ''}',
                                    style: Theme.of(ctx)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${t.isCredit ? '+' : '-'}${rupee.format(t.amount)}',
                              style: TextStyle(
                                color: t.isCredit
                                    ? PaisaColors.credit
                                    : PaisaColors.debit,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ]),
        );
      },
    );
  }
}

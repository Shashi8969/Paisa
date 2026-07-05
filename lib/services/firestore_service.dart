import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/customer_model.dart';

class FirestoreService {
  final _db  = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser!.uid;
  CollectionReference get _customers => _db.collection('users').doc(_uid).collection('customers');
  CollectionReference get _transactions => _db.collection('users').doc(_uid).collection('transactions');

  // ── CUSTOMERS ─────────────────────────────────────────────────────────────

  // Real-time stream of all customers
  Stream<List<CustomerModel>> watchCustomers() {
    return _customers
      .orderBy('lastTransactionAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => CustomerModel.fromMap(d.data() as Map<String, dynamic>, d.id))
          .toList());
  }

  // Add a new customer
  Future<CustomerModel> addCustomer({
    required String name,
    required String phone,
    required String avatarColor,
  }) async {
    final ref = _customers.doc();
    final customer = CustomerModel(
      id: ref.id,
      name: name,
      phone: phone,
      avatarColor: avatarColor,
      addedAt: DateTime.now(),
    );
    await ref.set(customer.toMap());
    return customer;
  }

  // Delete a customer and all their transactions
  Future<void> deleteCustomer(String customerId) async {
    final batch = _db.batch();
    // Delete customer doc
    batch.delete(_customers.doc(customerId));
    // Delete all transactions for this customer
    final txns = await _transactions
        .where('customerId', isEqualTo: customerId)
        .get();
    for (final doc in txns.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // ── TRANSACTIONS ──────────────────────────────────────────────────────────

  // Real-time stream of transactions for one customer
  Stream<List<TransactionModel>> watchTransactions(String customerId) {
    return _transactions
      .where('customerId', isEqualTo: customerId)
      .orderBy('date', descending: true)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => TransactionModel.fromMap(d.data() as Map<String, dynamic>, d.id))
          .toList());
  }

  // Recent transactions across all customers (for dashboard)
  Stream<List<TransactionModel>> watchRecentTransactions({int limit = 10}) {
    return _transactions
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => TransactionModel.fromMap(d.data() as Map<String, dynamic>, d.id))
          .toList());
  }

  // Add transaction + atomically update customer balances
  Future<void> addTransaction({
    required String customerId,
    required String customerName,
    required TransactionType type,
    required double amount,
    required DateTime date,
    String note = '',
    String? photoUrl,
  }) async {
    final batch = _db.batch();

    // 1. Create transaction doc
    final txnRef = _transactions.doc();
    batch.set(txnRef, {
      'customerId':    customerId,
      'customerName':  customerName,
      'type':          type == TransactionType.got ? 'got' : 'gave',
      'amount':        amount,
      'note':          note,
      'date':          Timestamp.fromDate(date),
      'photoUrl':      photoUrl,
      'createdAt':     FieldValue.serverTimestamp(),
    });

    // 2. Update customer balance fields atomically
    final customerRef = _customers.doc(customerId);
    if (type == TransactionType.got) {
      batch.update(customerRef, {
        'totalReceived':      FieldValue.increment(amount),
        'lastTransactionAt':  FieldValue.serverTimestamp(),
      });
    } else {
      batch.update(customerRef, {
        'totalGiven':         FieldValue.increment(amount),
        'lastTransactionAt':  FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  // Delete a transaction + reverse the balance update
  Future<void> deleteTransaction(TransactionModel txn) async {
    final batch = _db.batch();

    // 1. Delete transaction
    batch.delete(_transactions.doc(txn.id));

    // 2. Reverse the balance
    final customerRef = _customers.doc(txn.customerId);
    if (txn.type == TransactionType.got) {
      batch.update(customerRef, {'totalReceived': FieldValue.increment(-txn.amount)});
    } else {
      batch.update(customerRef, {'totalGiven': FieldValue.increment(-txn.amount)});
    }

    await batch.commit();
  }

  // ── DASHBOARD SUMMARY ─────────────────────────────────────────────────────

  // Get totals across all customers in one shot
  Future<Map<String, double>> getDashboardSummary() async {
    final snap = await _customers.get();
    double totalToReceive = 0;
    double totalToPay = 0;

    for (final doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final given    = (data['totalGiven'] ?? 0).toDouble();
      final received = (data['totalReceived'] ?? 0).toDouble();
      final net      = received - given;
      if (net > 0) totalToReceive += net;
      if (net < 0) totalToPay     += net.abs();
    }

    return {
      'toReceive':  totalToReceive,
      'toPay':      totalToPay,
      'net':        totalToReceive - totalToPay,
    };
  }

  // Monthly summary for reports bar chart
  Future<List<Map<String, dynamic>>> getMonthlySummary({int months = 6}) async {
    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month - months + 1, 1);

    final snap = await _transactions
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .get();

    final Map<String, Map<String, double>> grouped = {};
    for (final doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final date = (data['date'] as Timestamp).toDate();
      final key  = '${date.year}-${date.month.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => {'given': 0, 'received': 0, 'count': 0});

      final amount = (data['amount'] ?? 0).toDouble();
      if (data['type'] == 'got') {
        grouped[key]!['received'] = (grouped[key]!['received'] ?? 0) + amount;
      } else {
        grouped[key]!['given'] = (grouped[key]!['given'] ?? 0) + amount;
      }
      grouped[key]!['count'] = (grouped[key]!['count'] ?? 0) + 1;
    }

    return grouped.entries
        .map((e) => {'month': e.key, ...e.value})
        .toList()
      ..sort((a, b) => (a['month'] as String).compareTo(b['month'] as String));
  }
}

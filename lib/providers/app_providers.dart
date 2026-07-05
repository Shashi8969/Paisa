import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/contacts_service.dart';
import '../models/customer_model.dart';

// ── Services ──────────────────────────────────────────────────────────────────
final authServiceProvider      = Provider<AuthService>((ref) => AuthService());
final firestoreServiceProvider = Provider<FirestoreService>((ref) => FirestoreService());
final contactsServiceProvider  = Provider<ContactsService>((ref) => ContactsService());

// ── Auth state ────────────────────────────────────────────────────────────────
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

// ── Customers stream ──────────────────────────────────────────────────────────
final customersProvider = StreamProvider<List<CustomerModel>>((ref) {
  final auth = ref.watch(authStateProvider);
  return auth.when(
    data: (user) => user != null
        ? ref.watch(firestoreServiceProvider).watchCustomers()
        : const Stream.empty(),
    loading: () => const Stream.empty(),
    error:   (_, __) => const Stream.empty(),
  );
});

// ── Transactions for one customer ─────────────────────────────────────────────
final transactionsProvider =
    StreamProvider.family<List<TransactionModel>, String>((ref, customerId) {
  return ref.watch(firestoreServiceProvider).watchTransactions(customerId);
});

// ── Recent transactions (dashboard) ──────────────────────────────────────────
final recentTransactionsProvider = StreamProvider<List<TransactionModel>>((ref) {
  final auth = ref.watch(authStateProvider);
  return auth.when(
    data: (user) => user != null
        ? ref.watch(firestoreServiceProvider).watchRecentTransactions()
        : const Stream.empty(),
    loading: () => const Stream.empty(),
    error:   (_, __) => const Stream.empty(),
  );
});

// ── Dashboard summary ─────────────────────────────────────────────────────────
final dashboardSummaryProvider = FutureProvider<Map<String, double>>((ref) async {
  ref.watch(customersProvider);
  return ref.watch(firestoreServiceProvider).getDashboardSummary();
});

// ── Customer search / filter ──────────────────────────────────────────────────
final customerSearchProvider = StateProvider<String>((ref) => '');
final customerFilterProvider = StateProvider<String>((ref) => 'all');

final filteredCustomersProvider = Provider<List<CustomerModel>>((ref) {
  final customers = ref.watch(customersProvider).value ?? [];
  final query     = ref.watch(customerSearchProvider).toLowerCase();
  final filter    = ref.watch(customerFilterProvider);

  return customers.where((c) {
    final matchesSearch = query.isEmpty ||
        c.name.toLowerCase().contains(query) ||
        c.phone.contains(query);
    final matchesFilter = filter == 'all' ||
        (filter == 'toReceive' && c.netBalance > 0) ||
        (filter == 'toPay'     && c.netBalance < 0);
    return matchesSearch && matchesFilter;
  }).toList();
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';

final _rupee = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user       = ref.watch(authStateProvider).valueOrNull;
    final summary    = ref.watch(dashboardSummaryProvider);
    final recent     = ref.watch(recentTransactionsProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: PaisaColors.primary,
          onRefresh: () => ref.refresh(dashboardSummaryProvider.future),
          child: CustomScrollView(
            slivers: [
              // ── Header ──────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Good morning',
                              style: Theme.of(context).textTheme.bodySmall),
                            Text(user?.displayName ?? 'Rishi 👋',
                              style: Theme.of(context).textTheme.headlineMedium),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.notifications_outlined),
                        onPressed: () {},
                      ),
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: PaisaColors.primary,
                        child: Text('R', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Balance card ─────────────────────────────────────────
              SliverToBoxAdapter(
                child: summary.when(
                  data: (s) => _BalanceCard(
                    net:       s['net'] ?? 0,
                    toReceive: s['toReceive'] ?? 0,
                    toPay:     s['toPay'] ?? 0,
                  ),
                  loading: () => const _BalanceCardSkeleton(),
                  error: (_, __) => const SizedBox(),
                ),
              ),

              // ── Quick actions ────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _QuickAction(icon: Icons.person_add_outlined, label: 'Add customer',
                          color: PaisaColors.primary, onTap: () => context.go('/add-customer')),
                      _QuickAction(icon: Icons.add_circle_outline, label: 'New txn',
                          color: PaisaColors.credit, onTap: () => context.go('/customers')),
                      _QuickAction(icon: Icons.bar_chart_outlined, label: 'Reports',
                          color: PaisaColors.gold, onTap: () => context.go('/reports')),
                      _QuickAction(icon: Icons.share_outlined, label: 'Share',
                          color: PaisaColors.debit, onTap: () {}),
                    ],
                  ),
                ),
              ),

              // ── Recent transactions header ────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Row(children: [
                    Text('Recent', style: Theme.of(context).textTheme.titleLarge),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.go('/customers'),
                      child: const Text('See all'),
                    ),
                  ]),
                ),
              ),

              // ── Recent transactions list ──────────────────────────────
              recent.when(
                data: (txns) => txns.isEmpty
                  ? SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(children: [
                            const Icon(Icons.receipt_long_outlined,
                                size: 48, color: PaisaColors.textMuted),
                            const SizedBox(height: 12),
                            Text('No transactions yet',
                              style: Theme.of(context).textTheme.bodyLarge),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () => context.go('/add-customer'),
                              child: const Text('Add your first customer'),
                            ),
                          ]),
                        ),
                      ),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) {
                          final t = txns[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
                            child: _TxnTile(
                              name:     t.customerName,
                              date:     DateFormat('d MMM, h:mm a').format(t.date),
                              amount:   t.signedAmount,
                              isCredit: t.isCredit,
                              onTap:    () => context.go('/customer/${t.customerId}'),
                            ),
                          );
                        },
                        childCount: txns.length,
                      ),
                    ),
                loading: () => const SliverToBoxAdapter(child: SizedBox()),
                error: (_, __) => const SliverToBoxAdapter(child: SizedBox()),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Balance card widget ────────────────────────────────────────────────────────
class _BalanceCard extends StatelessWidget {
  final double net, toReceive, toPay;
  const _BalanceCard({required this.net, required this.toReceive, required this.toPay});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B4B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PaisaColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Net balance', style: TextStyle(
            color: Color(0xFFC7D2FE), fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(_rupee.format(net), style: const TextStyle(
            color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, fontFamily: 'Sora')),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('To receive', style: TextStyle(color: Color(0x99C7D2FE), fontSize: 11)),
              const SizedBox(height: 3),
              Text(_rupee.format(toReceive), style: const TextStyle(
                color: PaisaColors.credit, fontWeight: FontWeight.w700, fontSize: 14)),
            ])),
            Container(width: 1, height: 32, color: Colors.white12),
            Expanded(child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('To pay', style: TextStyle(color: Color(0x99C7D2FE), fontSize: 11)),
                const SizedBox(height: 3),
                Text(_rupee.format(toPay), style: const TextStyle(
                  color: PaisaColors.debit, fontWeight: FontWeight.w700, fontSize: 14)),
              ]),
            )),
          ]),
        ],
      ),
    );
  }
}

class _BalanceCardSkeleton extends StatelessWidget {
  const _BalanceCardSkeleton();
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
    height: 130,
    decoration: BoxDecoration(color: PaisaColors.surface, borderRadius: BorderRadius.circular(20)),
  );
}

// ── Quick action button ────────────────────────────────────────────────────────
class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 10, color: PaisaColors.textMuted)),
      ]),
    );
  }
}

// ── Transaction tile ──────────────────────────────────────────────────────────
class _TxnTile extends StatelessWidget {
  final String name, date;
  final double amount;
  final bool isCredit;
  final VoidCallback onTap;
  const _TxnTile({required this.name, required this.date, required this.amount,
      required this.isCredit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: PaisaColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PaisaColors.border),
        ),
        child: Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: PaisaColors.primary.withOpacity(0.15),
            child: Text(
              name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase(),
              style: const TextStyle(color: PaisaColors.primary, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(date, style: Theme.of(context).textTheme.bodySmall),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (isCredit ? PaisaColors.credit : PaisaColors.debit).withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${isCredit ? '+' : '-'}${_rupee.format(amount.abs())}',
              style: TextStyle(
                color:      isCredit ? PaisaColors.credit : PaisaColors.debit,
                fontWeight: FontWeight.w700, fontSize: 12,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

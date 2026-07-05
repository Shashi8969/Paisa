// ═════════════════════════════════════════════════════════════════════════════
// reports_screen.dart
// ═════════════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../providers/app_providers.dart';

final _monthlySummaryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(customersProvider);
  return ref.read(firestoreServiceProvider).getMonthlySummary();
});

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary  = ref.watch(dashboardSummaryProvider);
    final monthly  = ref.watch(_monthlySummaryProvider);
    final customers = ref.watch(customersProvider);
    final rupee    = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final now      = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.download_outlined, size: 16),
            label: const Text('Export'),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(DateFormat('MMMM yyyy').format(now),
            style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),

          // Summary cards
          summary.when(
            data: (s) => GridView.count(
              crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.6,
              children: [
                _SummaryCard(icon: Icons.arrow_downward, label: 'Total received',
                  value: rupee.format(s['toReceive'] ?? 0), color: PaisaColors.credit),
                _SummaryCard(icon: Icons.arrow_upward, label: 'Total given',
                  value: rupee.format(s['toPay'] ?? 0), color: PaisaColors.debit),
                _SummaryCard(icon: Icons.people_outline, label: 'Active customers',
                  value: '${customers.value?.length ?? 0}', color: PaisaColors.primary),
                _SummaryCard(icon: Icons.receipt_long_outlined, label: 'Net balance',
                  value: rupee.format((s['net'] ?? 0).abs()),
                  color: (s['net'] ?? 0) >= 0 ? PaisaColors.credit : PaisaColors.debit),
              ],
            ),
            loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator(color: PaisaColors.primary))),
            error: (_, __) => const SizedBox(),
          ),
          const SizedBox(height: 24),

          // Bar chart
          Text('Monthly overview', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          monthly.when(
            data: (data) => data.isEmpty
              ? const Center(child: Text('No data yet', style: TextStyle(color: PaisaColors.textMuted)))
              : SizedBox(
                  height: 180,
                  child: BarChart(BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: data.map((d) => (d['received'] as double).toDouble()).fold(0.0, (a, b) => a > b ? a : b) * 1.2,
                    barGroups: data.asMap().entries.map((e) {
                      return BarChartGroupData(x: e.key, barRods: [
                        BarChartRodData(
                          toY: (e.value['received'] as double).toDouble(),
                          color: PaisaColors.primary,
                          width: 14, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ]);
                    }).toList(),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          if (v.toInt() >= data.length) return const SizedBox();
                          final parts = (data[v.toInt()]['month'] as String).split('-');
                          final month = DateTime(int.parse(parts[0]), int.parse(parts[1]));
                          return Text(DateFormat('MMM').format(month),
                            style: const TextStyle(color: PaisaColors.textMuted, fontSize: 11));
                        },
                      )),
                    ),
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                  )),
                ),
            loading: () => const SizedBox(height: 180, child: Center(child: CircularProgressIndicator(color: PaisaColors.primary))),
            error: (_, __) => const SizedBox(),
          ),
          const SizedBox(height: 24),

          // Top customers
          Text('Top customers', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          customers.when(
            data: (list) {
              final sorted = [...list]..sort((a, b) => b.netBalance.abs().compareTo(a.netBalance.abs()));
              return Column(
                children: sorted.take(5).toList().asMap().entries.map((e) {
                  final c = e.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(color: PaisaColors.surface, borderRadius: BorderRadius.circular(6)),
                        child: Center(child: Text('#${e.key + 1}',
                          style: const TextStyle(color: PaisaColors.textMuted, fontSize: 10))),
                      ),
                      const SizedBox(width: 10),
                      CircleAvatar(
                        radius: 14, backgroundColor: PaisaColors.primary.withOpacity(0.15),
                        child: Text(c.initials, style: const TextStyle(color: PaisaColors.primary, fontWeight: FontWeight.w700, fontSize: 10)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(c.name, style: Theme.of(context).textTheme.titleMedium)),
                      Text(rupee.format(c.netBalance.abs()), style: TextStyle(
                        color: c.netBalance >= 0 ? PaisaColors.credit : PaisaColors.debit,
                        fontWeight: FontWeight.w700, fontSize: 13,
                      )),
                    ]),
                  );
                }).toList(),
              );
            },
            loading: () => const SizedBox(),
            error: (_, __) => const SizedBox(),
          ),
        ]),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const _SummaryCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PaisaColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PaisaColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 18),
        const Spacer(),
        Text(label, style: const TextStyle(color: PaisaColors.textMuted, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 15)),
      ]),
    );
  }
}


// ═════════════════════════════════════════════════════════════════════════════
// settings_screen.dart
// ═════════════════════════════════════════════════════════════════════════════
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          // Profile card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PaisaColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: PaisaColors.border),
            ),
            child: Row(children: [
              CircleAvatar(
                radius: 24, backgroundColor: PaisaColors.primary.withOpacity(0.2),
                child: Text(
                  (user?.displayName ?? user?.email ?? 'U').substring(0, 1).toUpperCase(),
                  style: const TextStyle(color: PaisaColors.primary, fontWeight: FontWeight.w700, fontSize: 18),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user?.displayName ?? 'User', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 2),
                Text(user?.email ?? user?.phoneNumber ?? '', style: Theme.of(context).textTheme.bodySmall),
              ])),
              const Icon(Icons.chevron_right, color: PaisaColors.textMuted),
            ]),
          ),
          const SizedBox(height: 16),

          // Settings list
          _SettingsTile(icon: Icons.notifications_outlined, label: 'Reminders',
            trailing: Switch(value: true, onChanged: (_) {}, activeThumbColor: PaisaColors.primary)),
          _SettingsTile(icon: Icons.lock_outlined, label: 'App lock / PIN',
            trailing: const Icon(Icons.chevron_right, color: PaisaColors.textMuted), onTap: () {}),
          _SettingsTile(icon: Icons.download_outlined, label: 'Backup & Restore',
            trailing: const Icon(Icons.chevron_right, color: PaisaColors.textMuted), onTap: () {}),
          _SettingsTile(icon: Icons.people_outline, label: 'Invite friends',
            trailing: const Icon(Icons.chevron_right, color: PaisaColors.textMuted), onTap: () {}),
          _SettingsTile(icon: Icons.language_outlined, label: 'Language',
            trailing: const Text('English', style: TextStyle(color: PaisaColors.textMuted, fontSize: 13)), onTap: () {}),
          _SettingsTile(icon: Icons.info_outline, label: 'About Paisa',
            trailing: const Icon(Icons.chevron_right, color: PaisaColors.textMuted), onTap: () {}),
          const SizedBox(height: 8),

          // Logout
          _SettingsTile(
            icon: Icons.logout,
            label: 'Logout',
            iconColor: PaisaColors.debit,
            labelColor: PaisaColors.debit,
            onTap: () async {
              await ref.read(authServiceProvider).signOut();
            },
          ),
          const SizedBox(height: 24),
          const Text('Paisa v1.0.0 · Free forever · No ads',
            style: TextStyle(color: PaisaColors.textMuted, fontSize: 11)),
        ]),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor, labelColor;
  const _SettingsTile({required this.icon, required this.label, this.trailing, this.onTap, this.iconColor, this.labelColor});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: PaisaColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PaisaColors.border),
        ),
        child: Row(children: [
          Icon(icon, size: 20, color: iconColor ?? PaisaColors.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(
            color: labelColor ?? PaisaColors.textPrimary,
            fontSize: 14, fontWeight: FontWeight.w500,
          ))),
          if (trailing != null) trailing!,
        ]),
      ),
    );
  }
}

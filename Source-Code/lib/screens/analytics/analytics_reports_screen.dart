import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/payment_transaction.dart';
import '../../providers/craft_provider.dart';
import '../../services/analytics_report_service.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/cockpit_section_header.dart';
import '../../widgets/radial_gauge.dart';
import '../../widgets/telemetry_metric.dart';

class AnalyticsReportsScreen extends StatelessWidget {
  const AnalyticsReportsScreen({super.key});

  Future<void> _exportPdf(BuildContext context, AnalyticsReportData data) async {
    try {
      final bytes = await AnalyticsReportService.generatePdf(data);
      final name =
          'UsedCraftTrack_Report_${data.generatedAt.year}_${data.generatedAt.month}_${data.generatedAt.day}.pdf';
      final saved = await FilePicker.platform.saveFile(
        dialogTitle: 'Download Analytics Report (PDF)',
        fileName: name,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (context.mounted && saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF report saved: $name')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF export failed: $e')),
        );
      }
    }
  }

  Future<void> _exportCsv(BuildContext context, AnalyticsReportData data) async {
    try {
      final bytes = AnalyticsReportService.generateCsv(data);
      final name =
          'UsedCraftTrack_Report_${data.generatedAt.year}_${data.generatedAt.month}_${data.generatedAt.day}.csv';
      final saved = await FilePicker.platform.saveFile(
        dialogTitle: 'Download Analytics Report (CSV)',
        fileName: name,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (context.mounted && saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV report saved: $name')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV export failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final data = AnalyticsReportService.compute(
      cases: provider.transferCases,
      vehicles: provider.vehicles,
      payments: provider.payments,
    );
    final scheme = Theme.of(context).colorScheme;
    final pct = (data.completionRate * 100).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics & reports')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
        children: [
          // Download actions
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _exportPdf(context, data),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Export PDF'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportCsv(context, data),
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: const Text('Export CSV'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Completion gauge hero
          CockpitCard(
            useGradient: true,
            radius: 22,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                RepaintBoundary(
                  child: RadialGauge(
                    value: data.completionRate,
                    label: 'Complete',
                    valueText: '$pct%',
                    size: 108,
                    strokeWidth: 9,
                    accentColor: scheme.secondary,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NET REVENUE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: scheme.primary,
                        ),
                      ),
                      Text(
                        PaymentTransaction.formatInr(data.netRevenueInr),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${data.totalApplications} total cases · ${data.activeApplications} active · ${data.completedApplications} done',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Collected',
                  value: PaymentTransaction.formatInr(data.totalCollectedInr),
                  icon: Icons.trending_up,
                  accent: scheme.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TelemetryMetricTile(
                  label: 'Refunded',
                  value: PaymentTransaction.formatInr(data.totalRefundedInr),
                  icon: Icons.replay_outlined,
                  accent: scheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const CockpitSectionHeader(title: 'Application stage funnel'),
          const SizedBox(height: 8),
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: data.stageCounts.entries.map((entry) {
                final ratio = data.totalApplications == 0
                    ? 0.0
                    : entry.value / data.totalApplications;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            entry.key.label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${entry.value}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 6,
                          backgroundColor:
                              scheme.outlineVariant.withValues(alpha: 0.5),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(entry.key.color),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 22),
          const CockpitSectionHeader(title: 'Agent statistics'),
          const SizedBox(height: 8),
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: data.agentStats.isEmpty
                ? Text(
                    'No cases assigned to agents yet.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < data.agentStats.length; i++) ...[
                        if (i > 0) const Divider(height: 18),
                        Builder(builder: (_) {
                          final a = data.agentStats[i];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      a.agentName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${(a.completionRate * 100).round()}% done',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.secondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Total: ${a.totalCases} · Active: ${a.activeCases} · Completed: ${a.completedCases}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: a.completionRate,
                                  minHeight: 5,
                                  backgroundColor:
                                      scheme.outlineVariant.withValues(alpha: 0.5),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    scheme.secondary,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ],
                  ),
          ),
          if (data.methodTotalsInr.isNotEmpty) ...[
            const SizedBox(height: 22),
            const CockpitSectionHeader(title: 'Revenue by method'),
            const SizedBox(height: 8),
            CockpitCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: data.methodTotalsInr.entries.map((e) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(e.key.icon, size: 17, color: scheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          e.key.label,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Text(
                          PaymentTransaction.formatInr(e.value),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

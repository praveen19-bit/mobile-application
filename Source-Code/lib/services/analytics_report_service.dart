import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/formatters.dart';
import '../models/payment_transaction.dart';
import '../models/transfer_case.dart';
import '../models/vehicle.dart';

class AgentStatRow {
  const AgentStatRow({
    required this.agentName,
    required this.totalCases,
    required this.activeCases,
    required this.completedCases,
  });

  final String agentName;
  final int totalCases;
  final int activeCases;
  final int completedCases;

  double get completionRate =>
      totalCases == 0 ? 0.0 : completedCases / totalCases;
}

class AnalyticsReportData {
  const AnalyticsReportData({
    required this.totalApplications,
    required this.activeApplications,
    required this.completedApplications,
    required this.cancelledApplications,
    required this.completionRate,
    required this.stageCounts,
    required this.vehicleTypeCounts,
    required this.totalCollectedInr,
    required this.totalRefundedInr,
    required this.netRevenueInr,
    required this.methodTotalsInr,
    required this.agentStats,
    required this.generatedAt,
  });

  final int totalApplications;
  final int activeApplications;
  final int completedApplications;
  final int cancelledApplications;
  final double completionRate;
  final Map<TransferCaseStatus, int> stageCounts;
  final Map<VehicleType, int> vehicleTypeCounts;
  final double totalCollectedInr;
  final double totalRefundedInr;
  final double netRevenueInr;
  final Map<PaymentMethod, double> methodTotalsInr;
  final List<AgentStatRow> agentStats;
  final DateTime generatedAt;
}

abstract final class AnalyticsReportService {
  static AnalyticsReportData compute({
    required List<TransferCase> cases,
    required List<Vehicle> vehicles,
    required List<PaymentTransaction> payments,
  }) {
    final completed =
        cases.where((c) => c.status == TransferCaseStatus.completed).length;
    final cancelled =
        cases.where((c) => c.status == TransferCaseStatus.cancelled).length;
    final active = cases.length - completed - cancelled;
    final completionRate =
        cases.isEmpty ? 0.0 : completed / cases.length;

    final stageCounts = <TransferCaseStatus, int>{
      for (final s in TransferCaseStatus.pipeline)
        s: cases.where((c) => c.status == s).length,
    };

    final vehicleTypeCounts = <VehicleType, int>{
      for (final t in VehicleType.values)
        t: vehicles.where((v) => v.type == t).length,
    };

    final validPayments = payments.where(
      (p) => p.status != PaymentStatus.failed && p.status != PaymentStatus.pending,
    );
    final collected = validPayments.fold(0.0, (sum, p) => sum + p.amountInr);
    final refunded = payments.fold(0.0, (sum, p) => sum + p.refundedAmountInr);
    final net = (collected - refunded) < 0 ? 0.0 : (collected - refunded);

    final methodTotals = <PaymentMethod, double>{};
    for (final p in validPayments) {
      methodTotals[p.method] = (methodTotals[p.method] ?? 0) + p.amountInr;
    }

    final agentGroups = <String, List<TransferCase>>{};
    for (final tc in cases) {
      final key = tc.assignedAgentName.trim().isEmpty
          ? 'Unassigned'
          : tc.assignedAgentName.trim();
      agentGroups.putIfAbsent(key, () => []).add(tc);
    }

    final agentStats = agentGroups.entries.map((entry) {
      final list = entry.value;
      final done =
          list.where((c) => c.status == TransferCaseStatus.completed).length;
      final open = list
          .where(
            (c) =>
                c.status != TransferCaseStatus.completed &&
                c.status != TransferCaseStatus.cancelled,
          )
          .length;
      return AgentStatRow(
        agentName: entry.key,
        totalCases: list.length,
        activeCases: open,
        completedCases: done,
      );
    }).toList()
      ..sort((a, b) => b.totalCases.compareTo(a.totalCases));

    return AnalyticsReportData(
      totalApplications: cases.length,
      activeApplications: active,
      completedApplications: completed,
      cancelledApplications: cancelled,
      completionRate: completionRate,
      stageCounts: stageCounts,
      vehicleTypeCounts: vehicleTypeCounts,
      totalCollectedInr: collected,
      totalRefundedInr: refunded,
      netRevenueInr: net,
      methodTotalsInr: methodTotals,
      agentStats: agentStats,
      generatedAt: DateTime.now(),
    );
  }

  static Uint8List generateCsv(AnalyticsReportData data) {
    final buf = StringBuffer();
    buf.writeln('Section,Metric,Value');
    buf.writeln('Applications,Total,${data.totalApplications}');
    buf.writeln('Applications,Active,${data.activeApplications}');
    buf.writeln('Applications,Completed,${data.completedApplications}');
    buf.writeln('Applications,Cancelled,${data.cancelledApplications}');
    buf.writeln(
      'Completion,Rate %,${(data.completionRate * 100).toStringAsFixed(1)}%',
    );
    for (final e in data.stageCounts.entries) {
      buf.writeln('Stage Funnel,${e.key.label},${e.value}');
    }
    for (final e in data.vehicleTypeCounts.entries) {
      buf.writeln('Vehicles,${e.key.label},${e.value}');
    }
    buf.writeln('Revenue,Collected INR,${data.totalCollectedInr.toStringAsFixed(2)}');
    buf.writeln('Revenue,Refunded INR,${data.totalRefundedInr.toStringAsFixed(2)}');
    buf.writeln('Revenue,Net Retained INR,${data.netRevenueInr.toStringAsFixed(2)}');
    for (final e in data.methodTotalsInr.entries) {
      buf.writeln('Payment Method,${e.key.label},${e.value.toStringAsFixed(2)}');
    }
    for (final a in data.agentStats) {
      buf.writeln(
        'Agent,${_escapeCsv(a.agentName)},Total ${a.totalCases} / Active ${a.activeCases} / Done ${a.completedCases}',
      );
    }
    return Uint8List.fromList(utf8.encode(buf.toString()));
  }

  static String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static Future<Uint8List> generatePdf(AnalyticsReportData data) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'ANALYTICS & PERFORMANCE REPORT',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.amber800,
              ),
            ),
            pw.Text(
              'Used Craft Track · Generated ${Formatters.shortDate(data.generatedAt)}',
              style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 10),
            pw.Divider(color: PdfColors.grey800, thickness: 1.5),
            pw.SizedBox(height: 12),
            _box('APPLICATION & COMPLETION STATISTICS', [
              _kv('Total Applications', '${data.totalApplications}'),
              _kv('Active', '${data.activeApplications}'),
              _kv('Completed', '${data.completedApplications}'),
              _kv('Cancelled', '${data.cancelledApplications}'),
              _kv(
                'Completion Rate',
                '${(data.completionRate * 100).toStringAsFixed(1)}%',
              ),
            ]),
            pw.SizedBox(height: 10),
            _box('STAGE FUNNEL', [
              for (final e in data.stageCounts.entries)
                _kv(e.key.label, '${e.value}'),
            ]),
            pw.SizedBox(height: 10),
            _box('REVENUE SUMMARY (INR)', [
              _kv('Total Collected', 'INR ${data.totalCollectedInr.toStringAsFixed(2)}'),
              _kv('Total Refunded', 'INR ${data.totalRefundedInr.toStringAsFixed(2)}'),
              _kv('Net Retained', 'INR ${data.netRevenueInr.toStringAsFixed(2)}'),
              for (final e in data.methodTotalsInr.entries)
                _kv(e.key.label, 'INR ${e.value.toStringAsFixed(2)}'),
            ]),
            pw.SizedBox(height: 10),
            _box('AGENT PERFORMANCE', [
              if (data.agentStats.isEmpty)
                pw.Text('No agent-assigned cases yet.', style: const pw.TextStyle(fontSize: 9.5))
              else
                for (final a in data.agentStats)
                  _kv(
                    a.agentName,
                    'Total: ${a.totalCases} · Active: ${a.activeCases} · Completed: ${a.completedCases} (${(a.completionRate * 100).round()}%)',
                  ),
            ]),
            pw.Spacer(),
            pw.Divider(color: PdfColors.grey400),
            pw.Text(
              'Used Craft Track Analytics Export',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static pw.Widget _box(String heading, List<pw.Widget> children) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            heading,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }

  static pw.Widget _kv(String k, String v) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 150,
            child: pw.Text(
              k,
              style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              v,
              style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

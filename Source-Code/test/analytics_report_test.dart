import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/models/payment_transaction.dart';
import 'package:used_craft_track/models/transfer_case.dart';
import 'package:used_craft_track/models/vehicle.dart';
import 'package:used_craft_track/services/analytics_report_service.dart';

void main() {
  test('computes application, revenue, and agent stats and exports CSV/PDF',
      () async {
    final now = DateTime.now();
    final data = AnalyticsReportService.compute(
      cases: [
        TransferCase(
          applicationId: 'UCT-2026-1',
          vehicleId: 1,
          vehicleLabel: 'TN37CX1111',
          buyerId: 1,
          buyerName: 'Buyer',
          sellerId: 2,
          sellerName: 'Seller',
          rtoOffice: 'TN-37',
          transferType: TransferType.ownership,
          status: TransferCaseStatus.completed,
          assignedAgentName: 'Devon Brooks',
          createdAt: now,
          updatedAt: now,
        ),
        TransferCase(
          applicationId: 'UCT-2026-2',
          vehicleId: 2,
          vehicleLabel: 'MH12AB2222',
          buyerId: 1,
          buyerName: 'Buyer',
          sellerId: 2,
          sellerName: 'Seller',
          rtoOffice: 'MH-12',
          transferType: TransferType.ownership,
          status: TransferCaseStatus.rtoProcessing,
          assignedAgentName: 'Devon Brooks',
          createdAt: now,
          updatedAt: now,
        ),
      ],
      vehicles: [
        Vehicle(
          type: VehicleType.car,
          regNumber: 'MH12AB2222',
          make: 'Hyundai',
          model: 'i20',
          year: 2022,
          rcNumber: 'RC-1',
          chassisNumber: 'VIN1',
          engineNumber: 'ENG1',
          ownerName: 'Seller',
          createdAt: now,
          updatedAt: now,
        ),
      ],
      payments: [
        PaymentTransaction(
          orderId: 'order_1',
          paymentId: 'pay_1',
          receiptNumber: 'RCPT-1',
          applicationId: 'UCT-2026-1',
          customerName: 'Buyer',
          serviceLabel: 'Transfer',
          amountInr: 2500,
          refundedAmountInr: 500,
          status: PaymentStatus.partiallyRefunded,
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );

    expect(data.totalApplications, 2);
    expect(data.completionRate, 0.5);
    expect(data.netRevenueInr, 2000);
    expect(data.agentStats.first.agentName, 'Devon Brooks');

    final csv = utf8.decode(AnalyticsReportService.generateCsv(data));
    expect(csv, contains('Net Retained INR,2000.00'));

    final pdfBytes = await AnalyticsReportService.generatePdf(data);
    expect(pdfBytes.length, greaterThan(500));
    expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');
  });
}

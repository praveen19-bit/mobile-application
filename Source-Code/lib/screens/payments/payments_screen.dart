import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../core/utils/formatters.dart';
import '../../models/payment_transaction.dart';
import '../../models/vault_document.dart';
import '../../providers/craft_provider.dart';
import '../../services/razorpay_payment_service.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/telemetry_metric.dart';
import 'checkout_screen.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final RazorpayGateway _gateway = TestModeRazorpayGateway();
  PaymentStatus? _statusFilter;

  Future<void> _downloadReceipt(PaymentTransaction txn) async {
    final provider = context.read<CraftProvider>();
    try {
      final bytes = await ReceiptPdfGenerator.generateReceipt(txn);
      final fileName = '${txn.receiptNumber}.pdf';
      final now = DateTime.now();

      await provider.addDocument(
        VaultDocument(
          title: 'Receipt ${txn.receiptNumber}',
          category: VaultDocCategory.transferForm,
          fileName: fileName,
          extension: 'pdf',
          sizeBytes: bytes.length,
          sha256Hash: sha256.convert(bytes).toString(),
          linkedLabel: txn.applicationId,
          status: VaultDocStatus.verified,
          notes: 'Razorpay payment receipt (${txn.paymentId})',
          hasFileData: true,
          uploadedAt: now,
          updatedAt: now,
        ),
        bytes: bytes,
      );

      await FilePicker.platform.saveFile(
        dialogTitle: 'Save Receipt PDF',
        fileName: fileName,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Receipt ${txn.receiptNumber} generated & saved.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Receipt error: $e')),
        );
      }
    }
  }

  Future<void> _showRefundDialog(PaymentTransaction txn) async {
    final amountController = TextEditingController(
      text: txn.refundableAmount.toStringAsFixed(0),
    );
    final reasonController = TextEditingController();
    String? error;

    final confirmed = await showDialog<(double, String)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Refund ${txn.receiptNumber}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Max refundable: ${PaymentTransaction.formatInr(txn.refundableAmount)}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Refund amount (₹)',
                  errorText: error,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason (optional)',
                  hintText: 'e.g. Service cancelled / duplicate fee',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final val = double.tryParse(amountController.text.trim());
                if (val == null || val <= 0 || val > txn.refundableAmount + 0.001) {
                  setDialogState(() => error = 'Enter valid refundable amount.');
                  return;
                }
                Navigator.of(ctx).pop((val, reasonController.text.trim()));
              },
              child: const Text('Issue refund'),
            ),
          ],
        ),
      ),
    );

    amountController.dispose();
    reasonController.dispose();
    if (confirmed == null || !mounted) return;

    try {
      final updated = await _gateway.issueRefund(
        transaction: txn,
        refundAmountInr: confirmed.$1,
        reason: confirmed.$2,
      );
      await context.read<CraftProvider>().updatePayment(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Refund of ${PaymentTransaction.formatInr(confirmed.$1)} processed (${updated.refundId}).',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Refund failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;
    final list = _statusFilter == null
        ? provider.payments
        : provider.payments.where((p) => p.status == _statusFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payments & receipts'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => CraftRoute.push<void>(
          context,
          const CheckoutScreen(),
        ),
        icon: const Icon(Icons.payment),
        label: const Text('Pay fee'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TelemetryMetricTile(
                    label: 'Collected',
                    value: PaymentTransaction.formatInr(provider.totalCollectedInr),
                    icon: Icons.payments_outlined,
                    accent: scheme.secondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TelemetryMetricTile(
                    label: 'Refunded',
                    value: PaymentTransaction.formatInr(provider.totalRefundedInr),
                    icon: Icons.replay_outlined,
                    accent: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('All (${provider.payments.length})'),
                    selected: _statusFilter == null,
                    onSelected: (_) => setState(() => _statusFilter = null),
                  ),
                ),
                ...PaymentStatus.values.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.label),
                      selected: _statusFilter == s,
                      onSelected: (sel) =>
                          setState(() => _statusFilter = sel ? s : null),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions yet',
                    message:
                        'Pay transfer service fees via Razorpay to generate receipts and track refunds.',
                    actionLabel: 'Pay service fee',
                    onAction: () => CraftRoute.push<void>(
                      context,
                      const CheckoutScreen(),
                    ),
                  )
                : ListView.separated(
                    cacheExtent: 600,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, idx) {
                      final txn = list[idx];
                      return RepaintBoundary(
                        child: CockpitCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color:
                                          txn.status.color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      txn.method.icon,
                                      color: txn.status.color,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          txn.serviceLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        Text(
                                          '${txn.receiptNumber} · ${txn.applicationId}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        txn.formattedAmount,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        txn.status.label.toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: txn.status.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Payment ID: ${txn.paymentId} · ${txn.method.label} · ${Formatters.relativeTime(txn.createdAt)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              if (txn.refundedAmountInr > 0) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Refunded ${txn.formattedRefunded}${txn.refundReason.isNotEmpty ? ' · ${txn.refundReason}' : ''}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _downloadReceipt(txn),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 36),
                                      ),
                                      icon: const Icon(
                                        Icons.picture_as_pdf_outlined,
                                        size: 16,
                                      ),
                                      label: const Text('Receipt PDF'),
                                    ),
                                  ),
                                  if (txn.canRefund) ...[
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: FilledButton.tonalIcon(
                                        onPressed: () => _showRefundDialog(txn),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                        ),
                                        icon: const Icon(Icons.undo, size: 16),
                                        label: const Text('Refund'),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

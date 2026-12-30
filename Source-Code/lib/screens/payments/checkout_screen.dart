import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/payment_transaction.dart';
import '../../models/transfer_case.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../services/razorpay_payment_service.dart';
import '../../widgets/cockpit_card.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, this.initialCase});

  final TransferCase? initialCase;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final RazorpayGateway _gateway = TestModeRazorpayGateway();
  final _serviceController = TextEditingController(text: 'Ownership Transfer & RTO Filing');
  late final TextEditingController _amountController;
  PaymentMethod _method = PaymentMethod.upi;
  int? _caseId;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    final tc = widget.initialCase;
    _caseId = tc?.id;
    _amountController = TextEditingController(
      text: tc != null && tc.feeAmount > 0
          ? tc.feeAmount.toStringAsFixed(0)
          : '2500',
    );
  }

  @override
  void dispose() {
    _serviceController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount in ₹.')),
      );
      return;
    }

    setState(() => _processing = true);
    try {
      final provider = context.read<CraftProvider>();
      final user = context.read<AuthProvider>().currentUser;
      final tc = _caseId != null ? provider.transferById(_caseId!) : null;

      final txn = await _gateway.processPayment(
        transferCaseId: tc?.id,
        applicationId: tc?.applicationId ?? 'DIRECT-SERVICE',
        customerName: tc?.buyerName ?? user?.fullName ?? 'Customer',
        serviceLabel: _serviceController.text.trim().isEmpty
            ? 'Vehicle Transfer Service'
            : _serviceController.text.trim(),
        amountInr: amount,
        method: _method,
      );
      await provider.addPayment(txn);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Payment successful (${txn.formattedAmount}) · ${txn.receiptNumber}',
            ),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;
    final amountDisplay = double.tryParse(_amountController.text.trim()) ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Razorpay checkout')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'RAZORPAY TEST MODE active. In production, create orders & verify signatures on your backend — never store key_secret in the app.',
                    style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ORDER DETAILS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                if (provider.transferCases.isNotEmpty) ...[
                  DropdownButtonFormField<int?>(
                    initialValue: _caseId,
                    decoration: const InputDecoration(
                      labelText: 'Linked transfer case',
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Direct service fee'),
                      ),
                      ...provider.transferCases.map(
                        (tc) => DropdownMenuItem<int?>(
                          value: tc.id,
                          child: Text(
                            '${tc.applicationId} · ${tc.vehicleLabel}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _caseId = v;
                        if (v != null) {
                          final tc = provider.transferById(v);
                          if (tc != null && tc.feeAmount > 0) {
                            _amountController.text =
                                tc.feeAmount.toStringAsFixed(0);
                          }
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _serviceController,
                  decoration: const InputDecoration(labelText: 'Service description'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amountController,
                  onChanged: (_) => setState(() {}),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount (INR ₹)',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CockpitCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PAYMENT METHOD',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PaymentMethod.values.map((m) {
                    return ChoiceChip(
                      avatar: Icon(m.icon, size: 17),
                      label: Text(m.label),
                      selected: _method == m,
                      onSelected: (_) => setState(() => _method = m),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _processing ? null : _pay,
            icon: _processing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lock_outline),
            label: Text(
              'Pay ${PaymentTransaction.formatInr(amountDisplay)} with Razorpay',
            ),
          ),
        ],
      ),
    );
  }
}

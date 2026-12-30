import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/party_profile.dart';
import '../../models/transfer_case.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';

class CreateTransferCaseScreen extends StatefulWidget {
  const CreateTransferCaseScreen({super.key});

  @override
  State<CreateTransferCaseScreen> createState() =>
      _CreateTransferCaseScreenState();
}

class _CreateTransferCaseScreenState extends State<CreateTransferCaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _appIdController = TextEditingController();
  final _rtoController = TextEditingController(text: 'TN-37 Coimbatore North');
  final _feeController = TextEditingController(text: '2500');
  final _notesController = TextEditingController();

  int? _vehicleId;
  int? _buyerId;
  int? _sellerId;
  TransferType _transferType = TransferType.ownership;
  bool _saving = false;

  static const _commonRtos = [
    'TN-37 Coimbatore North',
    'MH-12 Pune',
    'KA-01 Bengaluru Central',
    'DL-01 Delhi North',
    'TN-09 Chennai West',
  ];

  @override
  void initState() {
    super.initState();
    _appIdController.text = TransferCase.generateApplicationId();
    final provider = context.read<CraftProvider>();
    if (provider.vehicles.isNotEmpty) {
      _vehicleId = provider.vehicles.first.id;
    }
    final buyers = provider.parties
        .where((p) => p.partyType == PartyType.buyer || p.partyType == PartyType.both)
        .toList();
    final sellers = provider.parties
        .where((p) => p.partyType == PartyType.seller || p.partyType == PartyType.both)
        .toList();
    if (buyers.isNotEmpty) {
      _buyerId = buyers.first.id;
    } else if (provider.parties.isNotEmpty) {
      _buyerId = provider.parties.first.id;
    }
    if (sellers.isNotEmpty) {
      _sellerId = sellers.first.id;
    } else if (provider.parties.length > 1) {
      _sellerId = provider.parties[1].id;
    }
  }

  @override
  void dispose() {
    _appIdController.dispose();
    _rtoController.dispose();
    _feeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<CraftProvider>();
    if (_vehicleId == null || _buyerId == null || _sellerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select a vehicle, buyer, and seller first.'),
        ),
      );
      return;
    }
    final vehicle = provider.vehicleById(_vehicleId!);
    final buyer = provider.partyById(_buyerId!);
    final seller = provider.partyById(_sellerId!);
    if (vehicle == null || buyer == null || seller == null) return;

    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      await provider.addTransferCase(
        TransferCase(
          applicationId: _appIdController.text.trim().toUpperCase(),
          vehicleId: vehicle.id!,
          vehicleLabel: '${vehicle.regNumber} · ${vehicle.displayName}',
          buyerId: buyer.id!,
          buyerName: buyer.fullName,
          sellerId: seller.id!,
          sellerName: seller.fullName,
          rtoOffice: _rtoController.text.trim(),
          transferType: _transferType,
          status: TransferCaseStatus.initiated,
          feeAmount: double.tryParse(_feeController.text.trim()) ?? 0,
          notes: _notesController.text.trim(),
          createdAt: now,
          updatedAt: now,
        ),
        actorName: context.read<AuthProvider>().currentUser?.fullName ?? 'Agent',
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create case: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final vehicles = provider.vehicles;
    final parties = provider.parties;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('New transfer case')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            CockpitCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'APPLICATION ID',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _appIdController,
                          textCapitalization: TextCapitalization.characters,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Unique Application ID *',
                            prefixIcon: Icon(Icons.confirmation_number_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().length < 5)
                              ? 'Enter valid App ID'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: 'Regenerate ID',
                        onPressed: () => setState(() {
                          _appIdController.text =
                              TransferCase.generateApplicationId();
                        }),
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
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
                    'VEHICLE & PARTIES',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _vehicleId,
                    decoration: const InputDecoration(
                      labelText: 'Vehicle *',
                      prefixIcon: Icon(Icons.directions_car_outlined),
                    ),
                    items: vehicles
                        .map(
                          (v) => DropdownMenuItem(
                            value: v.id,
                            child: Text(
                              '${v.regNumber} · ${v.displayName}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _vehicleId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _sellerId,
                    decoration: const InputDecoration(
                      labelText: 'Seller (current owner) *',
                      prefixIcon: Icon(Icons.sell_outlined),
                    ),
                    items: parties
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.fullName} (${p.partyType.label})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _sellerId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _buyerId,
                    decoration: const InputDecoration(
                      labelText: 'Buyer (new owner) *',
                      prefixIcon: Icon(Icons.shopping_bag_outlined),
                    ),
                    items: parties
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.fullName} (${p.partyType.label})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _buyerId = v),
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
                    'RTO & TRANSFER TYPE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<TransferType>(
                    initialValue: _transferType,
                    decoration: const InputDecoration(
                      labelText: 'Transfer type *',
                      prefixIcon: Icon(Icons.swap_horiz_rounded),
                    ),
                    items: TransferType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _transferType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _rtoController,
                    decoration: const InputDecoration(
                      labelText: 'RTO office *',
                      hintText: 'e.g. TN-37 Coimbatore North',
                      prefixIcon: Icon(Icons.location_city_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter RTO office' : null,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _commonRtos
                        .map(
                          (rto) => ActionChip(
                            label: Text(rto, style: const TextStyle(fontSize: 11.5)),
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                setState(() => _rtoController.text = rto),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _feeController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Service / RTO fee (optional)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notes (Form 29/30, NOC, appointment slot…)',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: const Text('Create transfer case'),
            ),
          ],
        ),
      ),
    );
  }
}

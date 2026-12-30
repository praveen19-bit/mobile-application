import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../models/vehicle.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';

class RegisterVehicleScreen extends StatefulWidget {
  const RegisterVehicleScreen({super.key, this.existingVehicle});

  final Vehicle? existingVehicle;

  @override
  State<RegisterVehicleScreen> createState() => _RegisterVehicleScreenState();
}

class _RegisterVehicleScreenState extends State<RegisterVehicleScreen> {
  final _formKey = GlobalKey<FormState>();

  late VehicleType _type;
  late FuelType _fuelType;
  late RcStatus _rcStatus;
  DateTime? _rcExpiry;
  DateTime? _insuranceExpiry;
  bool _saving = false;

  late final TextEditingController _regController;
  late final TextEditingController _makeController;
  late final TextEditingController _modelController;
  late final TextEditingController _yearController;
  late final TextEditingController _rcController;
  late final TextEditingController _chassisController;
  late final TextEditingController _engineController;
  late final TextEditingController _ownerNameController;
  late final TextEditingController _ownerPhoneController;
  late final TextEditingController _notesController;

  bool get _isEditing => widget.existingVehicle != null;

  @override
  void initState() {
    super.initState();
    final v = widget.existingVehicle;
    _type = v?.type ?? VehicleType.twoWheeler;
    _fuelType = v?.fuelType ?? FuelType.petrol;
    _rcStatus = v?.rcStatus ?? RcStatus.pending;
    _rcExpiry = v?.rcExpiryDate;
    _insuranceExpiry = v?.insuranceExpiryDate;

    _regController = TextEditingController(text: v?.regNumber ?? '');
    _makeController = TextEditingController(text: v?.make ?? '');
    _modelController = TextEditingController(text: v?.model ?? '');
    _yearController = TextEditingController(
      text: v != null ? '${v.year}' : '${DateTime.now().year}',
    );
    _rcController = TextEditingController(text: v?.rcNumber ?? '');
    _chassisController = TextEditingController(text: v?.chassisNumber ?? '');
    _engineController = TextEditingController(text: v?.engineNumber ?? '');
    _ownerNameController = TextEditingController(text: v?.ownerName ?? '');
    _ownerPhoneController = TextEditingController(text: v?.ownerPhone ?? '');
    _notesController = TextEditingController(text: v?.notes ?? '');
  }

  @override
  void dispose() {
    _regController.dispose();
    _makeController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _rcController.dispose();
    _chassisController.dispose();
    _engineController.dispose();
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isRc}) async {
    final now = DateTime.now();
    final current = isRc ? _rcExpiry : _insuranceExpiry;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now.add(const Duration(days: 365)),
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null) {
      setState(() {
        if (isRc) {
          _rcExpiry = picked;
        } else {
          _insuranceExpiry = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final provider = context.read<CraftProvider>();
      final now = DateTime.now();
      final year = int.tryParse(_yearController.text.trim()) ?? now.year;

      final draft = Vehicle(
        id: widget.existingVehicle?.id,
        type: _type,
        regNumber: _regController.text.trim().toUpperCase(),
        make: _makeController.text.trim(),
        model: _modelController.text.trim(),
        year: year,
        rcNumber: _rcController.text.trim().toUpperCase(),
        chassisNumber: _chassisController.text.trim().toUpperCase(),
        engineNumber: _engineController.text.trim().toUpperCase(),
        fuelType: _fuelType,
        ownerName: _ownerNameController.text.trim(),
        ownerPhone: _ownerPhoneController.text.trim(),
        rcExpiryDate: _rcExpiry,
        insuranceExpiryDate: _insuranceExpiry,
        rcStatus: _rcStatus,
        notes: _notesController.text.trim(),
        createdAt: widget.existingVehicle?.createdAt ?? now,
        updatedAt: now,
      );

      if (_isEditing) {
        await provider.updateVehicle(draft);
      } else {
        await provider.addVehicle(draft);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not register vehicle: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit vehicle & RC' : 'Register vehicle'),
      ),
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
                    'VEHICLE CLASS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<VehicleType>(
                    segments: VehicleType.values
                        .map(
                          (t) => ButtonSegment(
                            value: t,
                            icon: Icon(t.icon, size: 18),
                            label: Text(
                              t == VehicleType.twoWheeler ? '2-Wheel' : t.label,
                            ),
                          ),
                        )
                        .toList(),
                    selected: {_type},
                    onSelectionChanged: (sel) =>
                        setState(() => _type = sel.first),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _makeController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Make *',
                            hintText: 'Honda, Hyundai, Tata',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _modelController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Model *',
                            hintText: 'Activa, i20, Ace',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _yearController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Mfg. year *',
                            hintText: '2022',
                          ),
                          validator: (v) {
                            final y = int.tryParse((v ?? '').trim());
                            if (y == null || y < 1950 || y > DateTime.now().year + 1) {
                              return 'Valid year';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<FuelType>(
                          initialValue: _fuelType,
                          decoration: const InputDecoration(labelText: 'Fuel type'),
                          items: FuelType.values
                              .map(
                                (f) => DropdownMenuItem(
                                  value: f,
                                  child: Text(f.label),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _fuelType = v);
                          },
                        ),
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
                    'RC & VEHICLE IDENTIFICATION',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _regController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Registration / Plate number *',
                      hintText: 'e.g. TN37CX4521',
                      prefixIcon: Icon(Icons.pin_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Enter a valid registration plate.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _rcController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'RC certificate number *',
                      hintText: 'e.g. RC-TN37-2022-88412',
                      prefixIcon: Icon(Icons.description_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter the RC number.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _chassisController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Chassis number (VIN) *',
                      hintText: 'e.g. ME4JF507KNT123456',
                      prefixIcon: Icon(Icons.qr_code_2_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().length < 6)
                        ? 'Enter chassis / VIN number.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _engineController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Engine number *',
                      hintText: 'e.g. JF50ET9876543',
                      prefixIcon: Icon(Icons.settings_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Enter engine number.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(isRc: true),
                          icon: const Icon(Icons.event_outlined, size: 17),
                          label: Text(
                            _rcExpiry != null
                                ? 'RC: ${Formatters.shortDate(_rcExpiry!)}'
                                : 'RC expiry',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(isRc: false),
                          icon: const Icon(Icons.shield_outlined, size: 17),
                          label: Text(
                            _insuranceExpiry != null
                                ? 'Ins: ${Formatters.shortDate(_insuranceExpiry!)}'
                                : 'Insurance',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('RC verification status',
                      style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: RcStatus.values.map((s) {
                      return ChoiceChip(
                        label: Text(s.label),
                        selected: _rcStatus == s,
                        onSelected: (_) => setState(() => _rcStatus = s),
                      );
                    }).toList(),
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
                    'REGISTERED OWNER',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _ownerNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Owner name *',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter registered owner name.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _ownerPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Owner phone (optional)',
                      hintText: '+15550101001',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notes / NOC / hypothecation details',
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
              label: Text(
                _isEditing ? 'Update vehicle record' : 'Register vehicle',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

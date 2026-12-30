import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/party_profile.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';

class AddEditPartyScreen extends StatefulWidget {
  const AddEditPartyScreen({super.key, this.existingParty});

  final PartyProfile? existingParty;

  @override
  State<AddEditPartyScreen> createState() => _AddEditPartyScreenState();
}

class _AddEditPartyScreenState extends State<AddEditPartyScreen> {
  final _formKey = GlobalKey<FormState>();

  late PartyType _partyType;
  late IdDocType _idDocType;
  late DocVerificationStatus _docStatus;
  bool _saving = false;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _postalController;
  late final TextEditingController _docNumberController;
  late final TextEditingController _docNoteController;
  late final TextEditingController _notesController;

  bool get _isEditing => widget.existingParty != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingParty;
    _partyType = p?.partyType ?? PartyType.buyer;
    _idDocType = p?.idDocType ?? IdDocType.aadhaar;
    _docStatus = p?.idDocStatus ?? DocVerificationStatus.pending;

    _nameController = TextEditingController(text: p?.fullName ?? '');
    _phoneController = TextEditingController(text: p?.phone ?? '');
    _emailController = TextEditingController(text: p?.email ?? '');
    _addressController = TextEditingController(text: p?.addressLine ?? '');
    _cityController = TextEditingController(text: p?.city ?? '');
    _stateController = TextEditingController(text: p?.state ?? '');
    _postalController = TextEditingController(text: p?.postalCode ?? '');
    _docNumberController = TextEditingController(text: p?.idDocNumber ?? '');
    _docNoteController = TextEditingController(text: p?.idDocNote ?? '');
    _notesController = TextEditingController(text: p?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalController.dispose();
    _docNumberController.dispose();
    _docNoteController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final provider = context.read<CraftProvider>();
      final now = DateTime.now();
      final draft = PartyProfile(
        id: widget.existingParty?.id,
        partyType: _partyType,
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        addressLine: _addressController.text.trim(),
        city: _cityController.text.trim(),
        state: _stateController.text.trim(),
        postalCode: _postalController.text.trim(),
        idDocType: _idDocType,
        idDocNumber: _docNumberController.text.trim().toUpperCase(),
        idDocStatus: _docStatus,
        idDocNote: _docNoteController.text.trim(),
        notes: _notesController.text.trim(),
        createdAt: widget.existingParty?.createdAt ?? now,
        updatedAt: now,
      );
      if (_isEditing) {
        await provider.updateParty(draft);
      } else {
        await provider.addParty(draft);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save profile: $e')),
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
        title: Text(_isEditing ? 'Edit profile' : 'New buyer / seller'),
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
                    'PROFILE TYPE & CONTACT',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<PartyType>(
                    segments: const [
                      ButtonSegment(value: PartyType.buyer, label: Text('Buyer')),
                      ButtonSegment(value: PartyType.seller, label: Text('Seller')),
                      ButtonSegment(value: PartyType.both, label: Text('Both')),
                    ],
                    selected: {_partyType},
                    onSelectionChanged: (sel) =>
                        setState(() => _partyType = sel.first),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full name *',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone number *',
                      hintText: '+15550101001',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 7) ? 'Valid phone required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email (optional)',
                      prefixIcon: Icon(Icons.email_outlined),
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
                    'ADDRESS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Street / building address',
                      prefixIcon: Icon(Icons.home_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _cityController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'City'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _stateController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'State'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _postalController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'PIN / Postal code'),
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
                    'IDENTITY DOCUMENT (KYC)',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<IdDocType>(
                    initialValue: _idDocType,
                    decoration: const InputDecoration(labelText: 'Document type'),
                    items: IdDocType.values
                        .map(
                          (d) => DropdownMenuItem(value: d, child: Text(d.label)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _idDocType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _docNumberController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Document ID number',
                      hintText: 'Masked on list views for privacy',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: DocVerificationStatus.values.map((s) {
                      return ChoiceChip(
                        label: Text(s.label),
                        selected: _docStatus == s,
                        onSelected: (_) => setState(() => _docStatus = s),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _docNoteController,
                    decoration: const InputDecoration(
                      labelText: 'Verification remark (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'General notes',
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
              label: Text(_isEditing ? 'Update profile' : 'Save profile'),
            ),
          ],
        ),
      ),
    );
  }
}

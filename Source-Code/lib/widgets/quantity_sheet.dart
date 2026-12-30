import 'package:material_ui/material_ui.dart';

import '../core/constants/craft_constants.dart';
import '../core/utils/formatters.dart';
import '../models/craft_item.dart';

class QuantityAdjustmentResult {
  const QuantityAdjustmentResult({
    required this.delta,
    required this.action,
    required this.note,
  });

  final double delta;
  final UsageAction action;
  final String note;
}

Future<QuantityAdjustmentResult?> showQuantitySheet(
  BuildContext context, {
  required CraftItem item,
  UsageAction initialAction = UsageAction.used,
}) {
  return showModalBottomSheet<QuantityAdjustmentResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _QuantitySheetContent(
      item: item,
      initialAction: initialAction,
    ),
  );
}

class _QuantitySheetContent extends StatefulWidget {
  const _QuantitySheetContent({
    required this.item,
    required this.initialAction,
  });

  final CraftItem item;
  final UsageAction initialAction;

  @override
  State<_QuantitySheetContent> createState() => _QuantitySheetContentState();
}

class _QuantitySheetContentState extends State<_QuantitySheetContent> {
  late UsageAction _action;
  final _amountController = TextEditingController(text: '1');
  final _noteController = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _action = widget.initialAction;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = double.tryParse(_amountController.text.trim());
    if (parsed == null || parsed <= 0) {
      setState(() => _error = 'Enter a valid amount greater than 0.');
      return;
    }

    final delta = switch (_action) {
      UsageAction.used => -parsed,
      UsageAction.restocked => parsed,
      UsageAction.adjusted => parsed - widget.item.quantity,
      _ => parsed,
    };

    if (_action == UsageAction.used && parsed > widget.item.quantity) {
      setState(
        () => _error =
            'Only ${Formatters.quantity(widget.item.quantity)} ${widget.item.unit} available.',
      );
      return;
    }

    Navigator.of(context).pop(
      QuantityAdjustmentResult(
        delta: delta,
        action: _action,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final scheme = Theme.of(context).colorScheme;
    final amountLabel = _action == UsageAction.adjusted
        ? 'New total quantity (${widget.item.unit})'
        : 'Amount (${widget.item.unit})';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.item.name,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Current stock: ${Formatters.quantity(widget.item.quantity)} ${widget.item.unit}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<UsageAction>(
            segments: const [
              ButtonSegment(value: UsageAction.used, label: Text('Use'), icon: Icon(Icons.remove)),
              ButtonSegment(value: UsageAction.restocked, label: Text('Restock'), icon: Icon(Icons.add)),
              ButtonSegment(value: UsageAction.adjusted, label: Text('Set'), icon: Icon(Icons.tune)),
            ],
            selected: {_action},
            onSelectionChanged: (sel) {
              setState(() {
                _action = sel.first;
                _error = null;
                if (_action == UsageAction.adjusted) {
                  _amountController.text = Formatters.quantity(widget.item.quantity);
                } else {
                  _amountController.text = '1';
                }
              });
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: amountLabel,
              errorText: _error,
            ),
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'e.g. Used for tote bag lining',
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _submit,
              child: Text(switch (_action) {
                UsageAction.used => 'Log usage',
                UsageAction.restocked => 'Add stock',
                _ => 'Update stock',
              }),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/support_models.dart';
import '../../models/vault_document.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import 'support_hub_screen.dart';

class TicketDetailScreen extends StatefulWidget {
  const TicketDetailScreen({super.key, required this.ticketId});

  final int ticketId;

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  final _replyController = TextEditingController();
  String _attachName = '';
  String _attachExt = '';
  int _attachSize = 0;
  String _attachBase64 = '';

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ChatMessage.allowedAttachmentExts.toList(),
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    final file = res.files.first;
    final ext = (file.extension ?? '').toLowerCase();
    if (!ChatMessage.allowedAttachmentExts.contains(ext) ||
        file.bytes == null ||
        file.bytes!.length > ChatMessage.maxAttachmentBytes) {
      return;
    }
    setState(() {
      _attachName = VaultDocument.sanitizeFileName(file.name);
      _attachExt = ext;
      _attachSize = file.bytes!.length;
      _attachBase64 = base64Encode(file.bytes!);
    });
  }

  Future<void> _sendReply() async {
    final text = _replyController.text.trim();
    if (text.isEmpty && _attachName.isEmpty) return;
    final user = context.read<AuthProvider>().currentUser;
    await context.read<CraftProvider>().sendChatMessage(
          ChatMessage(
            ticketId: widget.ticketId,
            senderName: user?.fullName ?? 'Customer',
            senderRole: user?.role.dbValue ?? 'customer',
            text: text.isEmpty ? 'Shared attachment: $_attachName' : text,
            attachmentName: _attachName,
            attachmentExt: _attachExt,
            attachmentSizeBytes: _attachSize,
            attachmentBase64: _attachBase64,
            createdAt: DateTime.now(),
          ),
        );
    setState(() {
      _replyController.clear();
      _attachName = '';
      _attachExt = '';
      _attachSize = 0;
      _attachBase64 = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final ticketMatches = provider.tickets.where((t) => t.id == widget.ticketId);
    if (ticketMatches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ticket')),
        body: const Center(child: Text('Ticket not found.')),
      );
    }
    final ticket = ticketMatches.first;
    final messages = provider.messagesForTicket(ticket.id);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(ticket.ticketNumber)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: CockpitCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ticket.subject,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  if (ticket.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      ticket.description,
                      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    children: TicketStatus.values.map((s) {
                      return ChoiceChip(
                        label: Text(s.label),
                        selected: ticket.status == s,
                        onSelected: (_) =>
                            provider.updateTicket(ticket.copyWith(status: s)),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              itemCount: messages.length,
              itemBuilder: (ctx, idx) => ChatBubbleTile(message: messages[idx]),
            ),
          ),
          if (_attachName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Row(
                children: [
                  const Icon(Icons.attach_file, size: 15),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      _attachName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              child: Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Attach file',
                    onPressed: _pickAttachment,
                    icon: const Icon(Icons.attach_file),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _replyController,
                      decoration: const InputDecoration(hintText: 'Write a reply…'),
                      onSubmitted: (_) => _sendReply(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send reply',
                    onPressed: _sendReply,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:convert';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/craft_route.dart';
import '../../core/utils/formatters.dart';
import '../../models/support_models.dart';
import '../../models/vault_document.dart';
import '../../providers/auth_provider.dart';
import '../../providers/craft_provider.dart';
import '../../widgets/cockpit_card.dart';
import '../../widgets/empty_state.dart';
import 'ticket_detail_screen.dart';

class SupportHubScreen extends StatefulWidget {
  const SupportHubScreen({super.key});

  @override
  State<SupportHubScreen> createState() => _SupportHubScreenState();
}

class _SupportHubScreenState extends State<SupportHubScreen> {
  final _msgController = TextEditingController();
  final _faqSearchController = TextEditingController();

  String _pendingFileName = '';
  String _pendingFileExt = '';
  int _pendingFileSize = 0;
  String _pendingFileBase64 = '';
  TicketStatus? _ticketFilter;

  @override
  void dispose() {
    _msgController.dispose();
    _faqSearchController.dispose();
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Allowed attachments: PDF/Images/TXT under 5 MB.'),
          ),
        );
      }
      return;
    }
    setState(() {
      _pendingFileName = VaultDocument.sanitizeFileName(file.name);
      _pendingFileExt = ext;
      _pendingFileSize = file.bytes!.length;
      _pendingFileBase64 = base64Encode(file.bytes!);
    });
  }

  Future<void> _sendGeneralMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty && _pendingFileName.isEmpty) return;
    final user = context.read<AuthProvider>().currentUser;
    await context.read<CraftProvider>().sendChatMessage(
          ChatMessage(
            senderName: user?.fullName ?? 'Customer',
            senderRole: user?.role.dbValue ?? 'customer',
            text: text.isEmpty ? 'Shared attachment: $_pendingFileName' : text,
            attachmentName: _pendingFileName,
            attachmentExt: _pendingFileExt,
            attachmentSizeBytes: _pendingFileSize,
            attachmentBase64: _pendingFileBase64,
            createdAt: DateTime.now(),
          ),
        );
    setState(() {
      _msgController.clear();
      _pendingFileName = '';
      _pendingFileExt = '';
      _pendingFileSize = 0;
      _pendingFileBase64 = '';
    });
  }

  Future<void> _showNewTicketSheet() async {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    var category = 'Documents';
    var priority = TicketPriority.normal;

    final created = await showModalBottomSheet<SupportTicket>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'New support ticket',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: subjectCtrl,
                    decoration: const InputDecoration(labelText: 'Subject *'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const [
                      'Documents',
                      'RTO Visit',
                      'Payments & Refunds',
                      'Vehicle RC / VIN',
                      'General',
                    ]
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: refCtrl,
                    decoration: const InputDecoration(
                      labelText: 'App ID / Receipt # (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Describe your issue',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: TicketPriority.values.map((p) {
                      return ChoiceChip(
                        label: Text(p.label),
                        selected: priority == p,
                        onSelected: (_) => setSheetState(() => priority = p),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () {
                      final subj = subjectCtrl.text.trim();
                      if (subj.isEmpty) return;
                      final user = context.read<AuthProvider>().currentUser;
                      final now = DateTime.now();
                      final numCode = Random.secure().nextInt(9000) + 1000;
                      Navigator.of(ctx).pop(
                        SupportTicket(
                          ticketNumber: 'TKT-${now.year}-$numCode',
                          subject: subj,
                          category: category,
                          description: descCtrl.text.trim(),
                          customerName: user?.fullName ?? 'Customer',
                          priority: priority,
                          referenceId: refCtrl.text.trim(),
                          createdAt: now,
                          updatedAt: now,
                        ),
                      );
                    },
                    child: const Text('Submit ticket'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    subjectCtrl.dispose();
    descCtrl.dispose();
    refCtrl.dispose();
    if (created != null && mounted) {
      await context.read<CraftProvider>().addTicket(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CraftProvider>();
    final scheme = Theme.of(context).colorScheme;
    final messages = provider.messagesForTicket(null);
    final tickets = _ticketFilter == null
        ? provider.tickets
        : provider.tickets.where((t) => t.status == _ticketFilter).toList();
    final faqQuery = _faqSearchController.text.trim().toLowerCase();
    final faqs = FaqItem.defaults.where((f) {
      if (faqQuery.isEmpty) return true;
      return f.question.toLowerCase().contains(faqQuery) ||
          f.answer.toLowerCase().contains(faqQuery) ||
          f.category.toLowerCase().contains(faqQuery);
    }).toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Support & chat'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Chat', icon: Icon(Icons.chat_bubble_outline, size: 18)),
              Tab(text: 'Tickets', icon: Icon(Icons.confirmation_number_outlined, size: 18)),
              Tab(text: 'FAQs', icon: Icon(Icons.help_outline, size: 18)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Customer–Agent Chat with attachments
            Column(
              children: [
                Expanded(
                  child: messages.isEmpty
                      ? const EmptyState(
                          icon: Icons.chat_bubble_outline,
                          title: 'Start a conversation',
                          message: 'Chat with your transfer agent and attach PDFs or photos.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          itemCount: messages.length,
                          itemBuilder: (ctx, idx) =>
                              ChatBubbleTile(message: messages[idx]),
                        ),
                ),
                if (_pendingFileName.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.attach_file, size: 16, color: scheme.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _pendingFileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _pendingFileName = '';
                            _pendingFileExt = '';
                            _pendingFileSize = 0;
                            _pendingFileBase64 = '';
                          }),
                          icon: const Icon(Icons.close, size: 16),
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
                            controller: _msgController,
                            decoration: const InputDecoration(
                              hintText: 'Message your agent…',
                            ),
                            onSubmitted: (_) => _sendGeneralMessage(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          tooltip: 'Send',
                          onPressed: _sendGeneralMessage,
                          icon: const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // TAB 2: Support Tickets
            Scaffold(
              floatingActionButton: FloatingActionButton.extended(
                onPressed: _showNewTicketSheet,
                icon: const Icon(Icons.add),
                label: const Text('New ticket'),
              ),
              body: Column(
                children: [
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('All (${provider.tickets.length})'),
                            selected: _ticketFilter == null,
                            onSelected: (_) => setState(() => _ticketFilter = null),
                          ),
                        ),
                        ...TicketStatus.values.map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(s.label),
                              selected: _ticketFilter == s,
                              onSelected: (sel) =>
                                  setState(() => _ticketFilter = sel ? s : null),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: tickets.isEmpty
                        ? EmptyState(
                            icon: Icons.confirmation_number_outlined,
                            title: 'No support tickets',
                            message: 'Open a ticket to track document, RTO, or payment questions.',
                            actionLabel: 'New ticket',
                            onAction: _showNewTicketSheet,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                            itemCount: tickets.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (ctx, idx) {
                              final t = tickets[idx];
                              return CockpitCard(
                                padding: const EdgeInsets.all(14),
                                onTap: () => CraftRoute.push<void>(
                                  context,
                                  TicketDetailScreen(ticketId: t.id!),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          t.ticketNumber,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: scheme.primary,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          t.status.label.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: t.status.color,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      t.subject,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${t.category} · ${t.priority.label} priority · ${Formatters.relativeTime(t.updatedAt)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),

            // TAB 3: Searchable FAQs
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: TextField(
                    controller: _faqSearchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search FAQs (Form 29, NOC, refunds, OCR)…',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                    itemCount: faqs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final faq = faqs[idx];
                      return CockpitCard(
                        padding: EdgeInsets.zero,
                        child: ExpansionTile(
                          shape: const Border(),
                          title: Text(
                            faq.question,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            faq.category,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          children: [
                            Text(
                              faq.answer,
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ChatBubbleTile extends StatelessWidget {
  const ChatBubbleTile({super.key, required this.message});

  final ChatMessage message;

  Future<void> _downloadAttachment(BuildContext context) async {
    if (message.attachmentBase64.isEmpty) return;
    final bytes = base64Decode(message.attachmentBase64);
    await FilePicker.platform.saveFile(
      dialogTitle: 'Save attachment',
      fileName: message.attachmentName,
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: [message.attachmentExt],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isAgent = message.senderRole == 'agent' || message.senderRole == 'admin';

    return Align(
      alignment: isAgent ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: const BoxConstraints(maxWidth: 310),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isAgent
              ? scheme.surfaceContainerLow
              : scheme.primary.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isAgent
                ? scheme.outlineVariant
                : scheme.primary.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${message.senderName} · ${message.senderRole.toUpperCase()}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: isAgent ? scheme.secondary : scheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(message.text, style: const TextStyle(fontSize: 13.5)),
            if (message.hasAttachment) ...[
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _downloadAttachment(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.attach_file, size: 15),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${message.attachmentName} (${message.formattedAttachmentSize})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              Formatters.relativeTime(message.createdAt),
              style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

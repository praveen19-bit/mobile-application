import 'package:flutter_test/flutter_test.dart';
import 'package:used_craft_track/models/support_models.dart';
import 'package:used_craft_track/services/prefs_craft_repository.dart';

void main() {
  test('creates ticket, attaches file message, and updates status', () async {
    final repo = InMemoryCraftRepository(seedSamples: false);
    await repo.initialize();
    final now = DateTime.now();

    final ticket = await repo.addTicket(
      SupportTicket(
        ticketNumber: 'TKT-2026-9001',
        subject: 'Need RC photocopy help',
        category: 'Documents',
        description: 'Uploading blurred scan by mistake.',
        customerName: 'Maya Patel',
        createdAt: now,
        updatedAt: now,
      ),
    );
    expect(ticket.status, TicketStatus.open);

    await repo.addChatMessage(
      ChatMessage(
        ticketId: ticket.id,
        senderName: 'Maya Patel',
        senderRole: 'customer',
        text: 'Attached clear copy',
        attachmentName: 'rc_clear.pdf',
        attachmentExt: 'pdf',
        attachmentSizeBytes: 2048,
        attachmentBase64: 'JVBERi0xLjc=',
        createdAt: now,
      ),
    );

    final updated = await repo.updateTicket(
      ticket.copyWith(status: TicketStatus.resolved),
    );
    expect(updated.status, TicketStatus.resolved);

    final snap = await repo.loadAll();
    expect(
      snap.chatMessages.where((m) => m.ticketId == ticket.id).first.hasAttachment,
      isTrue,
    );
  });
}

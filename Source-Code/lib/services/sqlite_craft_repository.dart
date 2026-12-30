import 'dart:convert';
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../core/constants/craft_constants.dart';
import '../models/app_notification.dart';
import '../models/category_model.dart';
import '../models/craft_item.dart';
import '../models/craft_project.dart';
import '../models/craft_request.dart';
import '../models/project_material.dart';
import '../models/party_profile.dart';
import '../models/payment_transaction.dart';
import '../models/rto_appointment.dart';
import '../models/security_audit_log.dart';
import '../models/support_models.dart';
import '../models/transfer_case.dart';
import '../models/usage_log.dart';
import '../models/vault_document.dart';
import '../models/vehicle.dart';
import 'craft_repository.dart';
import 'database_helper.dart';

class SqliteCraftRepository implements CraftRepository {
  SqliteCraftRepository({DatabaseHelper? helper})
      : _helper = helper ?? DatabaseHelper.instance;

  final DatabaseHelper _helper;

  Future<Database> get _db => _helper.database;

  @override
  Future<void> initialize() async {
    await _db;
  }

  @override
  Future<StudioSnapshot> loadAll() async {
    final db = await _db;
    final results = await Future.wait([
      db.query('categories', orderBy: 'name COLLATE NOCASE ASC'),
      db.query('craft_items', orderBy: 'updated_at DESC'),
      db.query('projects', orderBy: 'updated_at DESC'),
      db.query('project_materials', orderBy: 'added_at DESC'),
      db.query('usage_logs', orderBy: 'created_at DESC', limit: 300),
      db.query('craft_requests', orderBy: 'updated_at DESC'),
      db.query('vehicles', orderBy: 'updated_at DESC'),
      db.query('party_profiles', orderBy: 'updated_at DESC'),
      db.query('transfer_cases', orderBy: 'updated_at DESC'),
      db.query(
        'vault_documents',
        columns: [
          'id',
          'title',
          'category',
          'file_name',
          'extension',
          'size_bytes',
          'sha256_hash',
          'linked_label',
          'status',
          'notes',
          'has_file_data',
          'uploaded_at',
          'updated_at',
        ],
        orderBy: 'updated_at DESC',
      ),
      db.query('transfer_case_events', orderBy: 'created_at ASC'),
      db.query('rto_appointments', orderBy: 'visit_date ASC'),
      db.query('payment_transactions', orderBy: 'created_at DESC'),
      db.query('app_notifications', orderBy: 'created_at DESC', limit: 200),
      db.query('support_tickets', orderBy: 'updated_at DESC'),
      db.query('chat_messages', orderBy: 'created_at ASC'),
      db.query('security_audit_logs', orderBy: 'created_at DESC', limit: 200),
    ]);

    return StudioSnapshot(
      categories: results[0].map(CraftCategory.fromMap).toList(),
      items: results[1].map(CraftItem.fromMap).toList(),
      projects: results[2].map(CraftProject.fromMap).toList(),
      projectMaterials: results[3].map(ProjectMaterial.fromMap).toList(),
      usageLogs: results[4].map(UsageLog.fromMap).toList(),
      requests: results[5].map(CraftRequest.fromMap).toList(),
      vehicles: results[6].map(Vehicle.fromMap).toList(),
      parties: results[7].map(PartyProfile.fromMap).toList(),
      transferCases: results[8].map(TransferCase.fromMap).toList(),
      documents: results[9].map(VaultDocument.fromMap).toList(),
      transferEvents: results[10].map(TransferCaseEvent.fromMap).toList(),
      appointments: results[11].map(RtoAppointment.fromMap).toList(),
      payments: results[12].map(PaymentTransaction.fromMap).toList(),
      notifications: results[13].map(AppNotification.fromMap).toList(),
      tickets: results[14].map(SupportTicket.fromMap).toList(),
      chatMessages: results[15].map(ChatMessage.fromMap).toList(),
      auditLogs: results[16].map(SecurityAuditLog.fromMap).toList(),
    );
  }

  @override
  Future<CraftCategory> addCategory(CraftCategory category) async {
    final db = await _db;
    final id = await db.insert('categories', category.toMap());
    return category.copyWith(id: id);
  }

  @override
  Future<CraftCategory> updateCategory(CraftCategory category) async {
    final db = await _db;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
    return category;
  }

  @override
  Future<void> deleteCategory(int categoryId) async {
    final db = await _db;
    final inUse = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM craft_items WHERE category_id = ?',
        [categoryId],
      ),
    );
    if ((inUse ?? 0) > 0) {
      throw StateError('Cannot delete a category that still contains items.');
    }
    await db.delete('categories', where: 'id = ?', whereArgs: [categoryId]);
  }

  @override
  Future<CraftItem> addItem(CraftItem item) async {
    final db = await _db;
    return db.transaction((txn) async {
      final now = DateTime.now();
      final toInsert = item.copyWith(createdAt: now, updatedAt: now);
      final id = await txn.insert('craft_items', toInsert.toMap());
      final created = toInsert.copyWith(id: id);
      await txn.insert(
        'usage_logs',
        UsageLog(
          craftItemId: id,
          itemName: created.name,
          action: UsageAction.added,
          quantityDelta: created.quantity,
          unit: created.unit,
          note: created.source.isNotEmpty ? created.source : 'Added to studio stash',
          createdAt: now,
        ).toMap(),
      );
      return created;
    });
  }

  @override
  Future<CraftItem> updateItem(CraftItem item) async {
    final db = await _db;
    return db.transaction((txn) async {
      final existingRows = await txn.query(
        'craft_items',
        where: 'id = ?',
        whereArgs: [item.id],
        limit: 1,
      );
      final now = DateTime.now();
      final updated = item.copyWith(updatedAt: now);
      await txn.update(
        'craft_items',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [item.id],
      );
      if (existingRows.isNotEmpty) {
        final prev = CraftItem.fromMap(existingRows.first);
        final delta = updated.quantity - prev.quantity;
        if (delta.abs() > 0.0001) {
          await txn.insert(
            'usage_logs',
            UsageLog(
              craftItemId: updated.id,
              itemName: updated.name,
              action: UsageAction.adjusted,
              quantityDelta: delta,
              unit: updated.unit,
              note: 'Updated from item details',
              createdAt: now,
            ).toMap(),
          );
        }
      }
      return updated;
    });
  }

  @override
  Future<void> deleteItem(int itemId) async {
    final db = await _db;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'craft_items',
        where: 'id = ?',
        whereArgs: [itemId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final item = CraftItem.fromMap(rows.first);
      await txn.insert(
        'usage_logs',
        UsageLog(
          craftItemId: null,
          itemName: item.name,
          action: UsageAction.deleted,
          quantityDelta: -item.quantity,
          unit: item.unit,
          note: 'Item removed from inventory',
          createdAt: DateTime.now(),
        ).toMap(),
      );
      await txn.delete('craft_items', where: 'id = ?', whereArgs: [itemId]);
    });
  }

  @override
  Future<CraftItem> adjustItemQuantity({
    required int itemId,
    required double delta,
    required UsageAction action,
    String note = '',
    int? projectId,
    String? projectTitle,
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'craft_items',
        where: 'id = ?',
        whereArgs: [itemId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Item not found.');
      }
      final current = CraftItem.fromMap(rows.first);
      final rawNext = current.quantity + delta;
      final nextQuantity = rawNext < 0 ? 0.0 : rawNext;
      final actualDelta = nextQuantity - current.quantity;
      final now = DateTime.now();

      final updated = current.copyWith(quantity: nextQuantity, updatedAt: now);
      await txn.update(
        'craft_items',
        {'quantity': nextQuantity, 'updated_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [itemId],
      );

      if (actualDelta.abs() > 0.0001 || note.isNotEmpty) {
        await txn.insert(
          'usage_logs',
          UsageLog(
            craftItemId: itemId,
            itemName: current.name,
            projectId: projectId,
            projectTitle: projectTitle,
            action: action,
            quantityDelta: actualDelta,
            unit: current.unit,
            note: note,
            createdAt: now,
          ).toMap(),
        );
      }
      return updated;
    });
  }

  @override
  Future<CraftProject> addProject(CraftProject project) async {
    final db = await _db;
    final now = DateTime.now();
    final toInsert = project.copyWith(createdAt: now, updatedAt: now);
    final id = await db.insert('projects', toInsert.toMap());
    return toInsert.copyWith(id: id);
  }

  @override
  Future<CraftProject> updateProject(CraftProject project) async {
    final db = await _db;
    final updated = project.copyWith(updatedAt: DateTime.now());
    await db.update(
      'projects',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [project.id],
    );
    return updated;
  }

  @override
  Future<void> deleteProject(int projectId) async {
    final db = await _db;
    await db.delete('projects', where: 'id = ?', whereArgs: [projectId]);
  }

  @override
  Future<ProjectMaterial> addMaterialToProject({
    required int projectId,
    required int craftItemId,
    required double quantityUsed,
    String notes = '',
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final itemRows = await txn.query(
        'craft_items',
        where: 'id = ?',
        whereArgs: [craftItemId],
        limit: 1,
      );
      final projRows = await txn.query(
        'projects',
        where: 'id = ?',
        whereArgs: [projectId],
        limit: 1,
      );
      if (itemRows.isEmpty || projRows.isEmpty) {
        throw StateError('Project or craft item not found.');
      }
      final item = CraftItem.fromMap(itemRows.first);
      final project = CraftProject.fromMap(projRows.first);
      if (quantityUsed <= 0) {
        throw ArgumentError('Quantity used must be greater than zero.');
      }
      if (quantityUsed > item.quantity) {
        throw StateError('Not enough stock available for ${item.name}.');
      }

      final now = DateTime.now();
      final link = ProjectMaterial(
        projectId: projectId,
        craftItemId: craftItemId,
        quantityUsed: quantityUsed,
        notes: notes,
        addedAt: now,
      );
      final id = await txn.insert('project_materials', link.toMap());

      final nextQty = item.quantity - quantityUsed;
      await txn.update(
        'craft_items',
        {'quantity': nextQty < 0 ? 0.0 : nextQty, 'updated_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [craftItemId],
      );
      await txn.update(
        'projects',
        {'updated_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [projectId],
      );
      await txn.insert(
        'usage_logs',
        UsageLog(
          craftItemId: craftItemId,
          itemName: item.name,
          projectId: projectId,
          projectTitle: project.title,
          action: UsageAction.used,
          quantityDelta: -quantityUsed,
          unit: item.unit,
          note: notes.isNotEmpty ? notes : 'Linked to ${project.title}',
          createdAt: now,
        ).toMap(),
      );
      return link.copyWith(id: id);
    });
  }

  @override
  Future<void> removeMaterialFromProject(
    int projectMaterialId, {
    bool restoreStock = true,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      final linkRows = await txn.query(
        'project_materials',
        where: 'id = ?',
        whereArgs: [projectMaterialId],
        limit: 1,
      );
      if (linkRows.isEmpty) return;
      final link = ProjectMaterial.fromMap(linkRows.first);

      if (restoreStock) {
        final itemRows = await txn.query(
          'craft_items',
          where: 'id = ?',
          whereArgs: [link.craftItemId],
          limit: 1,
        );
        final projRows = await txn.query(
          'projects',
          where: 'id = ?',
          whereArgs: [link.projectId],
          limit: 1,
        );
        if (itemRows.isNotEmpty) {
          final item = CraftItem.fromMap(itemRows.first);
          final projectTitle = projRows.isNotEmpty
              ? CraftProject.fromMap(projRows.first).title
              : null;
          final now = DateTime.now();
          await txn.update(
            'craft_items',
            {
              'quantity': item.quantity + link.quantityUsed,
              'updated_at': now.toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [item.id],
          );
          await txn.insert(
            'usage_logs',
            UsageLog(
              craftItemId: item.id,
              itemName: item.name,
              projectId: link.projectId,
              projectTitle: projectTitle,
              action: UsageAction.restocked,
              quantityDelta: link.quantityUsed,
              unit: item.unit,
              note: projectTitle != null
                  ? 'Returned from $projectTitle'
                  : 'Returned from project',
              createdAt: now,
            ).toMap(),
          );
        }
      }

      await txn.delete(
        'project_materials',
        where: 'id = ?',
        whereArgs: [projectMaterialId],
      );
    });
  }

  @override
  Future<CraftRequest> addRequest(CraftRequest request) async {
    final db = await _db;
    final now = DateTime.now();
    final draft = request.copyWith(createdAt: now, updatedAt: now);
    final id = await db.insert('craft_requests', draft.toMap());
    return draft.copyWith(id: id);
  }

  @override
  Future<CraftRequest> updateRequestStatus({
    required int requestId,
    required RequestStatus status,
    String? agentId,
    String? agentName,
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'craft_requests',
        where: 'id = ?',
        whereArgs: [requestId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Request not found.');
      }
      final existing = CraftRequest.fromMap(rows.first);
      final now = DateTime.now();

      // Deduct inventory transactionally when fulfilling a non-fulfilled request.
      if (status == RequestStatus.fulfilled &&
          existing.status != RequestStatus.fulfilled) {
        final itemRows = await txn.query(
          'craft_items',
          where: 'id = ?',
          whereArgs: [existing.craftItemId],
          limit: 1,
        );
        if (itemRows.isEmpty) {
          throw StateError('Requested craft item no longer exists.');
        }
        final item = CraftItem.fromMap(itemRows.first);
        if (existing.quantityRequested > item.quantity) {
          throw StateError(
            'Insufficient stock for ${item.name} (${item.quantity} ${item.unit} left).',
          );
        }
        await txn.update(
          'craft_items',
          {
            'quantity': item.quantity - existing.quantityRequested,
            'updated_at': now.toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [item.id],
        );
        await txn.insert(
          'usage_logs',
          UsageLog(
            craftItemId: item.id,
            itemName: item.name,
            action: UsageAction.used,
            quantityDelta: -existing.quantityRequested,
            unit: item.unit,
            note: 'Fulfilled request for ${existing.customerName}',
            createdAt: now,
          ).toMap(),
        );
      }

      final updated = existing.copyWith(
        status: status,
        assignedAgentId: agentId ?? existing.assignedAgentId,
        assignedAgentName: agentName ?? existing.assignedAgentName,
        updatedAt: now,
      );
      await txn.update(
        'craft_requests',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [requestId],
      );
      return updated;
    });
  }

  @override
  Future<CraftRequest> setRequestDocumentsVerified({
    required int requestId,
    required bool verified,
    String? missingDocs,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'craft_requests',
      where: 'id = ?',
      whereArgs: [requestId],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('Request not found.');
    final existing = CraftRequest.fromMap(rows.first);
    final updated = existing.copyWith(
      documentsVerified: verified,
      missingDocs: verified ? '' : (missingDocs ?? existing.missingDocs),
      updatedAt: DateTime.now(),
    );
    await db.update(
      'craft_requests',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [requestId],
    );
    return updated;
  }

  @override
  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    final db = await _db;
    final now = DateTime.now();
    final draft = vehicle.copyWith(
      regNumber: vehicle.regNumber.trim().toUpperCase(),
      rcNumber: vehicle.rcNumber.trim().toUpperCase(),
      chassisNumber: vehicle.chassisNumber.trim().toUpperCase(),
      engineNumber: vehicle.engineNumber.trim().toUpperCase(),
      createdAt: now,
      updatedAt: now,
    );
    final id = await db.insert('vehicles', draft.toMap());
    return draft.copyWith(id: id);
  }

  @override
  Future<Vehicle> updateVehicle(Vehicle vehicle) async {
    final db = await _db;
    final updated = vehicle.copyWith(
      regNumber: vehicle.regNumber.trim().toUpperCase(),
      rcNumber: vehicle.rcNumber.trim().toUpperCase(),
      chassisNumber: vehicle.chassisNumber.trim().toUpperCase(),
      engineNumber: vehicle.engineNumber.trim().toUpperCase(),
      updatedAt: DateTime.now(),
    );
    await db.update(
      'vehicles',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [vehicle.id],
    );
    return updated;
  }

  @override
  Future<void> deleteVehicle(int vehicleId) async {
    final db = await _db;
    await db.delete('vehicles', where: 'id = ?', whereArgs: [vehicleId]);
  }

  @override
  Future<PartyProfile> addParty(PartyProfile party) async {
    final db = await _db;
    final now = DateTime.now();
    final draft = party.copyWith(
      idDocNumber: party.idDocNumber.trim().toUpperCase(),
      createdAt: now,
      updatedAt: now,
    );
    final id = await db.insert('party_profiles', draft.toMap());
    return draft.copyWith(id: id);
  }

  @override
  Future<PartyProfile> updateParty(PartyProfile party) async {
    final db = await _db;
    final updated = party.copyWith(
      idDocNumber: party.idDocNumber.trim().toUpperCase(),
      updatedAt: DateTime.now(),
    );
    await db.update(
      'party_profiles',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [party.id],
    );
    return updated;
  }

  @override
  Future<void> deleteParty(int partyId) async {
    final db = await _db;
    await db.delete('party_profiles', where: 'id = ?', whereArgs: [partyId]);
  }

  @override
  Future<TransferCase> addTransferCase(
    TransferCase transferCase, {
    String actorName = 'System',
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final now = DateTime.now();
      final draft = transferCase.copyWith(
        applicationId: transferCase.applicationId.trim().isEmpty
            ? TransferCase.generateApplicationId(now)
            : transferCase.applicationId.trim().toUpperCase(),
        createdAt: now,
        updatedAt: now,
      );
      final id = await txn.insert('transfer_cases', draft.toMap());
      await txn.insert(
        'transfer_case_events',
        TransferCaseEvent(
          transferCaseId: id,
          stage: draft.status,
          actorName: actorName,
          note: 'Case created for ${draft.rtoOffice}',
          createdAt: now,
        ).toMap(),
      );
      return draft.copyWith(id: id);
    });
  }

  @override
  Future<TransferCase> updateTransferCase(
    TransferCase transferCase, {
    String actorName = 'System',
    String stageNote = '',
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final existingRows = await txn.query(
        'transfer_cases',
        columns: ['status'],
        where: 'id = ?',
        whereArgs: [transferCase.id],
        limit: 1,
      );
      final now = DateTime.now();
      final updated = transferCase.copyWith(updatedAt: now);
      await txn.update(
        'transfer_cases',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [transferCase.id],
      );
      final prevStatus = existingRows.isNotEmpty
          ? existingRows.first['status'] as String?
          : null;
      if (prevStatus != updated.status.dbValue || stageNote.isNotEmpty) {
        await txn.insert(
          'transfer_case_events',
          TransferCaseEvent(
            transferCaseId: updated.id!,
            stage: updated.status,
            actorName: actorName,
            note: stageNote.isNotEmpty
                ? stageNote
                : 'Stage updated to ${updated.status.label}',
            createdAt: now,
          ).toMap(),
        );
      }
      return updated;
    });
  }

  @override
  Future<void> deleteTransferCase(int transferCaseId) async {
    final db = await _db;
    await db.delete('transfer_cases', where: 'id = ?', whereArgs: [transferCaseId]);
  }

  @override
  Future<VaultDocument> addDocument(VaultDocument doc, {Uint8List? bytes}) async {
    final db = await _db;
    final now = DateTime.now();
    final draft = doc.copyWith(
      hasFileData: bytes != null && bytes.isNotEmpty,
      uploadedAt: now,
      updatedAt: now,
    );
    final row = <String, Object?>{
      ...draft.toMetadataMap(),
      if (bytes != null && bytes.isNotEmpty) 'content_base64': base64Encode(bytes),
    };
    final id = await db.insert('vault_documents', row);
    return draft.copyWith(id: id);
  }

  @override
  Future<VaultDocument> updateDocument(VaultDocument doc) async {
    final db = await _db;
    final updated = doc.copyWith(updatedAt: DateTime.now());
    await db.update(
      'vault_documents',
      updated.toMetadataMap(),
      where: 'id = ?',
      whereArgs: [doc.id],
    );
    return updated;
  }

  @override
  Future<Uint8List?> loadDocumentBytes(int documentId) async {
    final db = await _db;
    final rows = await db.query(
      'vault_documents',
      columns: ['content_base64'],
      where: 'id = ?',
      whereArgs: [documentId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final encoded = rows.first['content_base64'] as String?;
    if (encoded == null || encoded.isEmpty) return null;
    return base64Decode(encoded);
  }

  @override
  Future<void> deleteDocument(int documentId) async {
    final db = await _db;
    await db.delete('vault_documents', where: 'id = ?', whereArgs: [documentId]);
  }

  @override
  Future<RtoAppointment> addAppointment(RtoAppointment appointment) async {
    final db = await _db;
    final now = DateTime.now();
    final draft = appointment.copyWith(createdAt: now, updatedAt: now);
    final id = await db.insert('rto_appointments', draft.toMap());
    return draft.copyWith(id: id);
  }

  @override
  Future<RtoAppointment> updateAppointment(RtoAppointment appointment) async {
    final db = await _db;
    final updated = appointment.copyWith(updatedAt: DateTime.now());
    await db.update(
      'rto_appointments',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [appointment.id],
    );
    return updated;
  }

  @override
  Future<void> deleteAppointment(int appointmentId) async {
    final db = await _db;
    await db.delete('rto_appointments', where: 'id = ?', whereArgs: [appointmentId]);
  }

  @override
  Future<PaymentTransaction> addPayment(PaymentTransaction payment) async {
    final db = await _db;
    final now = DateTime.now();
    final draft = payment.copyWith(createdAt: now, updatedAt: now);
    final id = await db.insert('payment_transactions', draft.toMap());
    return draft.copyWith(id: id);
  }

  @override
  Future<PaymentTransaction> updatePayment(PaymentTransaction payment) async {
    final db = await _db;
    final updated = payment.copyWith(updatedAt: DateTime.now());
    await db.update(
      'payment_transactions',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [payment.id],
    );
    return updated;
  }

  @override
  Future<AppNotification> addNotification(AppNotification notification) async {
    final db = await _db;
    final id = await db.insert('app_notifications', notification.toMap());
    return notification.copyWith(id: id);
  }

  @override
  Future<void> markNotificationRead(int notificationId) async {
    final db = await _db;
    await db.update(
      'app_notifications',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [notificationId],
    );
  }

  @override
  Future<void> markAllNotificationsRead() async {
    final db = await _db;
    await db.update('app_notifications', {'is_read': 1});
  }

  @override
  Future<SupportTicket> addTicket(SupportTicket ticket) async {
    final db = await _db;
    final now = DateTime.now();
    final draft = ticket.copyWith(createdAt: now, updatedAt: now);
    final id = await db.insert('support_tickets', draft.toMap());
    return draft.copyWith(id: id);
  }

  @override
  Future<SupportTicket> updateTicket(SupportTicket ticket) async {
    final db = await _db;
    final updated = ticket.copyWith(updatedAt: DateTime.now());
    await db.update(
      'support_tickets',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [ticket.id],
    );
    return updated;
  }

  @override
  Future<ChatMessage> addChatMessage(ChatMessage message) async {
    final db = await _db;
    final id = await db.insert('chat_messages', message.toMap());
    return message.copyWith(id: id);
  }

  @override
  Future<SecurityAuditLog> addAuditLog(SecurityAuditLog log) async {
    final db = await _db;
    final id = await db.insert('security_audit_logs', log.toMap());
    return SecurityAuditLog(
      id: id,
      eventType: log.eventType,
      actorName: log.actorName,
      actorRole: log.actorRole,
      target: log.target,
      detail: log.detail,
      severity: log.severity,
      createdAt: log.createdAt,
    );
  }

  @override
  Future<void> seedSampleData() async {
    final db = await _db;
    await db.transaction((txn) async {
      await _helper.seedDefaults(txn, includeSamples: true);
    });
  }

  @override
  Future<void> clearAllData() async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('security_audit_logs');
      await txn.delete('chat_messages');
      await txn.delete('support_tickets');
      await txn.delete('app_notifications');
      await txn.delete('payment_transactions');
      await txn.delete('rto_appointments');
      await txn.delete('vault_documents');
      await txn.delete('transfer_case_events');
      await txn.delete('transfer_cases');
      await txn.delete('party_profiles');
      await txn.delete('vehicles');
      await txn.delete('craft_requests');
      await txn.delete('usage_logs');
      await txn.delete('project_materials');
      await txn.delete('projects');
      await txn.delete('craft_items');
      await txn.delete('categories');
      await _helper.seedDefaults(txn, includeSamples: false);
    });
  }

  @override
  Future<Map<String, Object?>> exportJson() async {
    final snap = await loadAll();
    return {
      'app': 'Used Craft Track',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': snap.categories.map((c) => c.toMap()).toList(),
      'craft_items': snap.items.map((i) => i.toMap()).toList(),
      'projects': snap.projects.map((p) => p.toMap()).toList(),
      'project_materials': snap.projectMaterials.map((m) => m.toMap()).toList(),
      'usage_logs': snap.usageLogs.map((l) => l.toMap()).toList(),
      'craft_requests': snap.requests.map((r) => r.toMap()).toList(),
      'vehicles': snap.vehicles.map((v) => v.toMap()).toList(),
      'party_profiles': snap.parties.map((p) => p.toMap()).toList(),
      'transfer_cases': snap.transferCases.map((t) => t.toMap()).toList(),
      'vault_documents': snap.documents.map((d) => d.toMetadataMap()).toList(),
      'rto_appointments': snap.appointments.map((a) => a.toMap()).toList(),
      'payment_transactions': snap.payments.map((p) => p.toMap()).toList(),
    };
  }
}

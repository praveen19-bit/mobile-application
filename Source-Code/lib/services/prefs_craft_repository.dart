import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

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
import 'seed_data.dart';

class InMemoryCraftRepository implements CraftRepository {
  InMemoryCraftRepository({bool seedSamples = false}) : _seedOnInit = seedSamples;

  final bool _seedOnInit;
  int _nextId = 1;

  List<CraftCategory> categories = [];
  List<CraftItem> items = [];
  List<CraftProject> projects = [];
  List<ProjectMaterial> projectMaterials = [];
  List<UsageLog> usageLogs = [];
  List<CraftRequest> requests = [];
  List<Vehicle> vehicles = [];
  List<PartyProfile> parties = [];
  List<TransferCase> transferCases = [];
  List<VaultDocument> documents = [];
  List<TransferCaseEvent> transferEvents = [];
  List<RtoAppointment> appointments = [];
  List<PaymentTransaction> payments = [];
  List<AppNotification> notifications = [];
  List<SupportTicket> tickets = [];
  List<ChatMessage> chatMessages = [];
  List<SecurityAuditLog> auditLogs = [];
  final Map<int, Uint8List> _docBytes = {};

  int _genId() => _nextId++;

  Future<void> persist() async {}

  void hydrateFromJson(Map<String, Object?> data) {
    categories = ((data['categories'] as List<Object?>?) ?? [])
        .map((e) => CraftCategory.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    items = ((data['craft_items'] as List<Object?>?) ?? [])
        .map((e) => CraftItem.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    projects = ((data['projects'] as List<Object?>?) ?? [])
        .map((e) => CraftProject.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    projectMaterials = ((data['project_materials'] as List<Object?>?) ?? [])
        .map((e) => ProjectMaterial.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    usageLogs = ((data['usage_logs'] as List<Object?>?) ?? [])
        .map((e) => UsageLog.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    requests = ((data['craft_requests'] as List<Object?>?) ?? [])
        .map((e) => CraftRequest.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    vehicles = ((data['vehicles'] as List<Object?>?) ?? [])
        .map((e) => Vehicle.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    parties = ((data['party_profiles'] as List<Object?>?) ?? [])
        .map((e) => PartyProfile.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    transferCases = ((data['transfer_cases'] as List<Object?>?) ?? [])
        .map((e) => TransferCase.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    documents = ((data['vault_documents'] as List<Object?>?) ?? [])
        .map((e) => VaultDocument.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    transferEvents = ((data['transfer_case_events'] as List<Object?>?) ?? [])
        .map((e) => TransferCaseEvent.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    appointments = ((data['rto_appointments'] as List<Object?>?) ?? [])
        .map((e) => RtoAppointment.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    payments = ((data['payment_transactions'] as List<Object?>?) ?? [])
        .map((e) => PaymentTransaction.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    notifications = ((data['app_notifications'] as List<Object?>?) ?? [])
        .map((e) => AppNotification.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    tickets = ((data['support_tickets'] as List<Object?>?) ?? [])
        .map((e) => SupportTicket.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    chatMessages = ((data['chat_messages'] as List<Object?>?) ?? [])
        .map((e) => ChatMessage.fromMap(Map<String, Object?>.from(e! as Map)))
        .toList();
    _nextId = (data['next_id'] as num?)?.toInt() ?? _computeNextId();
  }

  int _computeNextId() {
    var maxId = 0;
    for (final c in categories) {
      if ((c.id ?? 0) > maxId) maxId = c.id!;
    }
    for (final i in items) {
      if ((i.id ?? 0) > maxId) maxId = i.id!;
    }
    for (final p in projects) {
      if ((p.id ?? 0) > maxId) maxId = p.id!;
    }
    for (final m in projectMaterials) {
      if ((m.id ?? 0) > maxId) maxId = m.id!;
    }
    for (final l in usageLogs) {
      if ((l.id ?? 0) > maxId) maxId = l.id!;
    }
    for (final r in requests) {
      if ((r.id ?? 0) > maxId) maxId = r.id!;
    }
    for (final v in vehicles) {
      if ((v.id ?? 0) > maxId) maxId = v.id!;
    }
    for (final p in parties) {
      if ((p.id ?? 0) > maxId) maxId = p.id!;
    }
    for (final t in transferCases) {
      if ((t.id ?? 0) > maxId) maxId = t.id!;
    }
    for (final d in documents) {
      if ((d.id ?? 0) > maxId) maxId = d.id!;
    }
    return maxId + 1;
  }

  @override
  Future<void> initialize() async {
    if (categories.isEmpty) {
      await _seed(includeSamples: _seedOnInit);
    }
  }

  Future<void> _seed({required bool includeSamples}) async {
    final categoryIds = <String, int>{};
    for (final category in SeedData.defaultCategories()) {
      final existing = categories.where((c) => c.name == category.name).toList();
      if (existing.isNotEmpty) {
        categoryIds[category.name] = existing.first.id!;
      } else {
        final created = category.copyWith(id: _genId());
        categories.add(created);
        categoryIds[category.name] = created.id!;
      }
    }

    if (includeSamples) {
      final now = DateTime.now();
      final createdItems = <CraftItem>[];
      for (final item in SeedData.sampleItems(categoryIds, now)) {
        final saved = item.copyWith(id: _genId());
        items.add(saved);
        createdItems.add(saved);
      }
      final createdProjects = <CraftProject>[];
      for (final project in SeedData.sampleProjects(now)) {
        final saved = project.copyWith(id: _genId());
        projects.add(saved);
        createdProjects.add(saved);
      }
      for (final link in SeedData.sampleLinks(createdProjects, createdItems, now)) {
        projectMaterials.add(link.copyWith(id: _genId()));
      }
      for (final log in SeedData.sampleLogs(createdItems, createdProjects, now)) {
        usageLogs.add(
          UsageLog(
            id: _genId(),
            craftItemId: log.craftItemId,
            itemName: log.itemName,
            projectId: log.projectId,
            projectTitle: log.projectTitle,
            action: log.action,
            quantityDelta: log.quantityDelta,
            unit: log.unit,
            note: log.note,
            createdAt: log.createdAt,
          ),
        );
      }
      for (final req in SeedData.sampleRequests(createdItems, now)) {
        requests.add(req.copyWith(id: _genId()));
      }
      final createdVehicles = <Vehicle>[];
      for (final vehicle in SeedData.sampleVehicles(now)) {
        if (!vehicles.any((v) => v.regNumber == vehicle.regNumber)) {
          final saved = vehicle.copyWith(id: _genId());
          vehicles.add(saved);
          createdVehicles.add(saved);
        }
      }
      final createdParties = <PartyProfile>[];
      for (final party in SeedData.sampleParties(now)) {
        final saved = party.copyWith(id: _genId());
        parties.add(saved);
        createdParties.add(saved);
      }
      for (final tc in SeedData.sampleTransferCases(
        createdVehicles,
        createdParties,
        now,
      )) {
        final id = _genId();
        transferCases.add(tc.copyWith(id: id));
        transferEvents.add(
          TransferCaseEvent(
            id: _genId(),
            transferCaseId: id,
            stage: TransferCaseStatus.initiated,
            actorName: 'Devon Brooks',
            note: 'Application ${tc.applicationId} created for ${tc.rtoOffice}',
            createdAt: tc.createdAt,
          ),
        );
        transferEvents.add(
          TransferCaseEvent(
            id: _genId(),
            transferCaseId: id,
            stage: TransferCaseStatus.docsVerified,
            actorName: 'Devon Brooks',
            note: 'RC, Form 29 & Form 30 checked and verified',
            createdAt: tc.updatedAt,
          ),
        );
      }
      for (final doc in SeedData.sampleVaultDocuments(now)) {
        documents.add(doc.copyWith(id: _genId()));
      }
      for (final appt in SeedData.sampleAppointments(now)) {
        appointments.add(appt.copyWith(id: _genId()));
      }
      for (final txn in SeedData.samplePayments(now)) {
        payments.add(txn.copyWith(id: _genId()));
      }
      for (final n in SeedData.sampleNotifications(now)) {
        notifications.add(n.copyWith(id: _genId()));
      }
      for (final t in SeedData.sampleTickets(now)) {
        tickets.add(t.copyWith(id: _genId()));
      }
      for (final m in SeedData.sampleChatMessages(now)) {
        chatMessages.add(m.copyWith(id: _genId()));
      }
    }
    await persist();
  }

  @override
  Future<StudioSnapshot> loadAll() async {
    final sortedCategories = [...categories]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final sortedItems = [...items]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final sortedProjects = [...projects]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final sortedLinks = [...projectMaterials]
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    final sortedLogs = [...usageLogs]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final sortedRequests = [...requests]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final sortedVehicles = [...vehicles]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final sortedParties = [...parties]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final sortedCases = [...transferCases]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final sortedDocs = [...documents]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final sortedEvents = [...transferEvents]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final sortedAppts = [...appointments]
      ..sort((a, b) => a.visitDate.compareTo(b.visitDate));
    final sortedPayments = [...payments]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final sortedNotifs = [...notifications]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final sortedTickets = [...tickets]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final sortedMessages = [...chatMessages]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final sortedAudit = [...auditLogs]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return StudioSnapshot(
      categories: sortedCategories,
      items: sortedItems,
      projects: sortedProjects,
      projectMaterials: sortedLinks,
      usageLogs: sortedLogs,
      requests: sortedRequests,
      vehicles: sortedVehicles,
      parties: sortedParties,
      transferCases: sortedCases,
      documents: sortedDocs,
      transferEvents: sortedEvents,
      appointments: sortedAppts,
      payments: sortedPayments,
      notifications: sortedNotifs,
      tickets: sortedTickets,
      chatMessages: sortedMessages,
      auditLogs: sortedAudit,
    );
  }

  @override
  Future<CraftCategory> addCategory(CraftCategory category) async {
    if (categories.any((c) => c.name.toLowerCase() == category.name.toLowerCase())) {
      throw StateError('Category "${category.name}" already exists.');
    }
    final created = category.copyWith(id: _genId());
    categories.add(created);
    await persist();
    return created;
  }

  @override
  Future<CraftCategory> updateCategory(CraftCategory category) async {
    final idx = categories.indexWhere((c) => c.id == category.id);
    if (idx != -1) categories[idx] = category;
    await persist();
    return category;
  }

  @override
  Future<void> deleteCategory(int categoryId) async {
    if (items.any((i) => i.categoryId == categoryId)) {
      throw StateError('Cannot delete a category that still contains items.');
    }
    categories.removeWhere((c) => c.id == categoryId);
    await persist();
  }

  @override
  Future<CraftItem> addItem(CraftItem item) async {
    final now = DateTime.now();
    final created = item.copyWith(id: _genId(), createdAt: now, updatedAt: now);
    items.add(created);
    usageLogs.add(
      UsageLog(
        id: _genId(),
        craftItemId: created.id,
        itemName: created.name,
        action: UsageAction.added,
        quantityDelta: created.quantity,
        unit: created.unit,
        note: created.source.isNotEmpty ? created.source : 'Added to studio stash',
        createdAt: now,
      ),
    );
    await persist();
    return created;
  }

  @override
  Future<CraftItem> updateItem(CraftItem item) async {
    final idx = items.indexWhere((i) => i.id == item.id);
    final now = DateTime.now();
    final updated = item.copyWith(updatedAt: now);
    if (idx != -1) {
      final prev = items[idx];
      items[idx] = updated;
      final delta = updated.quantity - prev.quantity;
      if (delta.abs() > 0.0001) {
        usageLogs.add(
          UsageLog(
            id: _genId(),
            craftItemId: updated.id,
            itemName: updated.name,
            action: UsageAction.adjusted,
            quantityDelta: delta,
            unit: updated.unit,
            note: 'Updated from item details',
            createdAt: now,
          ),
        );
      }
    }
    await persist();
    return updated;
  }

  @override
  Future<void> deleteItem(int itemId) async {
    final idx = items.indexWhere((i) => i.id == itemId);
    if (idx == -1) return;
    final removed = items.removeAt(idx);
    projectMaterials.removeWhere((m) => m.craftItemId == itemId);
    usageLogs.add(
      UsageLog(
        id: _genId(),
        craftItemId: null,
        itemName: removed.name,
        action: UsageAction.deleted,
        quantityDelta: -removed.quantity,
        unit: removed.unit,
        note: 'Item removed from inventory',
        createdAt: DateTime.now(),
      ),
    );
    await persist();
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
    final idx = items.indexWhere((i) => i.id == itemId);
    if (idx == -1) throw StateError('Item not found.');
    final current = items[idx];
    final nextQty = (current.quantity + delta) < 0 ? 0.0 : current.quantity + delta;
    final actualDelta = nextQty - current.quantity;
    final now = DateTime.now();
    final updated = current.copyWith(quantity: nextQty, updatedAt: now);
    items[idx] = updated;
    if (actualDelta.abs() > 0.0001 || note.isNotEmpty) {
      usageLogs.add(
        UsageLog(
          id: _genId(),
          craftItemId: itemId,
          itemName: current.name,
          projectId: projectId,
          projectTitle: projectTitle,
          action: action,
          quantityDelta: actualDelta,
          unit: current.unit,
          note: note,
          createdAt: now,
        ),
      );
    }
    await persist();
    return updated;
  }

  @override
  Future<CraftProject> addProject(CraftProject project) async {
    final now = DateTime.now();
    final created = project.copyWith(id: _genId(), createdAt: now, updatedAt: now);
    projects.add(created);
    await persist();
    return created;
  }

  @override
  Future<CraftProject> updateProject(CraftProject project) async {
    final idx = projects.indexWhere((p) => p.id == project.id);
    final updated = project.copyWith(updatedAt: DateTime.now());
    if (idx != -1) projects[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<void> deleteProject(int projectId) async {
    projects.removeWhere((p) => p.id == projectId);
    projectMaterials.removeWhere((m) => m.projectId == projectId);
    await persist();
  }

  @override
  Future<ProjectMaterial> addMaterialToProject({
    required int projectId,
    required int craftItemId,
    required double quantityUsed,
    String notes = '',
  }) async {
    final itemIdx = items.indexWhere((i) => i.id == craftItemId);
    final projIdx = projects.indexWhere((p) => p.id == projectId);
    if (itemIdx == -1 || projIdx == -1) {
      throw StateError('Project or craft item not found.');
    }
    final item = items[itemIdx];
    final project = projects[projIdx];
    if (quantityUsed <= 0) {
      throw ArgumentError('Quantity used must be greater than zero.');
    }
    if (quantityUsed > item.quantity) {
      throw StateError('Not enough stock available for ${item.name}.');
    }

    final now = DateTime.now();
    final link = ProjectMaterial(
      id: _genId(),
      projectId: projectId,
      craftItemId: craftItemId,
      quantityUsed: quantityUsed,
      notes: notes,
      addedAt: now,
    );
    projectMaterials.add(link);
    items[itemIdx] = item.copyWith(
      quantity: (item.quantity - quantityUsed) < 0 ? 0.0 : item.quantity - quantityUsed,
      updatedAt: now,
    );
    projects[projIdx] = project.copyWith(updatedAt: now);
    usageLogs.add(
      UsageLog(
        id: _genId(),
        craftItemId: craftItemId,
        itemName: item.name,
        projectId: projectId,
        projectTitle: project.title,
        action: UsageAction.used,
        quantityDelta: -quantityUsed,
        unit: item.unit,
        note: notes.isNotEmpty ? notes : 'Linked to ${project.title}',
        createdAt: now,
      ),
    );
    await persist();
    return link;
  }

  @override
  Future<void> removeMaterialFromProject(
    int projectMaterialId, {
    bool restoreStock = true,
  }) async {
    final idx = projectMaterials.indexWhere((m) => m.id == projectMaterialId);
    if (idx == -1) return;
    final link = projectMaterials.removeAt(idx);
    if (restoreStock) {
      final itemIdx = items.indexWhere((i) => i.id == link.craftItemId);
      if (itemIdx != -1) {
        final item = items[itemIdx];
        final proj = projects.where((p) => p.id == link.projectId).toList();
        final projectTitle = proj.isNotEmpty ? proj.first.title : null;
        final now = DateTime.now();
        items[itemIdx] = item.copyWith(
          quantity: item.quantity + link.quantityUsed,
          updatedAt: now,
        );
        usageLogs.add(
          UsageLog(
            id: _genId(),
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
          ),
        );
      }
    }
    await persist();
  }

  @override
  Future<CraftRequest> addRequest(CraftRequest request) async {
    final now = DateTime.now();
    final created = request.copyWith(id: _genId(), createdAt: now, updatedAt: now);
    requests.add(created);
    await persist();
    return created;
  }

  @override
  Future<CraftRequest> updateRequestStatus({
    required int requestId,
    required RequestStatus status,
    String? agentId,
    String? agentName,
  }) async {
    final idx = requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) throw StateError('Request not found.');
    final existing = requests[idx];
    final now = DateTime.now();

    if (status == RequestStatus.fulfilled &&
        existing.status != RequestStatus.fulfilled) {
      final itemIdx = items.indexWhere((i) => i.id == existing.craftItemId);
      if (itemIdx == -1) {
        throw StateError('Requested craft item no longer exists.');
      }
      final item = items[itemIdx];
      if (existing.quantityRequested > item.quantity) {
        throw StateError(
          'Insufficient stock for ${item.name} (${item.quantity} ${item.unit} left).',
        );
      }
      items[itemIdx] = item.copyWith(
        quantity: item.quantity - existing.quantityRequested,
        updatedAt: now,
      );
      usageLogs.add(
        UsageLog(
          id: _genId(),
          craftItemId: item.id,
          itemName: item.name,
          action: UsageAction.used,
          quantityDelta: -existing.quantityRequested,
          unit: item.unit,
          note: 'Fulfilled request for ${existing.customerName}',
          createdAt: now,
        ),
      );
    }

    final updated = existing.copyWith(
      status: status,
      assignedAgentId: agentId ?? existing.assignedAgentId,
      assignedAgentName: agentName ?? existing.assignedAgentName,
      updatedAt: now,
    );
    requests[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<CraftRequest> setRequestDocumentsVerified({
    required int requestId,
    required bool verified,
    String? missingDocs,
  }) async {
    final idx = requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) throw StateError('Request not found.');
    final existing = requests[idx];
    final updated = existing.copyWith(
      documentsVerified: verified,
      missingDocs: verified ? '' : (missingDocs ?? existing.missingDocs),
      updatedAt: DateTime.now(),
    );
    requests[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    final reg = vehicle.regNumber.trim().toUpperCase();
    if (vehicles.any((v) => v.regNumber.toUpperCase() == reg)) {
      throw StateError('Registration number "$reg" is already registered.');
    }
    final now = DateTime.now();
    final created = vehicle.copyWith(
      id: _genId(),
      regNumber: reg,
      rcNumber: vehicle.rcNumber.trim().toUpperCase(),
      chassisNumber: vehicle.chassisNumber.trim().toUpperCase(),
      engineNumber: vehicle.engineNumber.trim().toUpperCase(),
      createdAt: now,
      updatedAt: now,
    );
    vehicles.add(created);
    await persist();
    return created;
  }

  @override
  Future<Vehicle> updateVehicle(Vehicle vehicle) async {
    final idx = vehicles.indexWhere((v) => v.id == vehicle.id);
    final updated = vehicle.copyWith(
      regNumber: vehicle.regNumber.trim().toUpperCase(),
      rcNumber: vehicle.rcNumber.trim().toUpperCase(),
      chassisNumber: vehicle.chassisNumber.trim().toUpperCase(),
      engineNumber: vehicle.engineNumber.trim().toUpperCase(),
      updatedAt: DateTime.now(),
    );
    if (idx != -1) vehicles[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<void> deleteVehicle(int vehicleId) async {
    vehicles.removeWhere((v) => v.id == vehicleId);
    await persist();
  }

  @override
  Future<PartyProfile> addParty(PartyProfile party) async {
    final now = DateTime.now();
    final created = party.copyWith(
      id: _genId(),
      idDocNumber: party.idDocNumber.trim().toUpperCase(),
      createdAt: now,
      updatedAt: now,
    );
    parties.add(created);
    await persist();
    return created;
  }

  @override
  Future<PartyProfile> updateParty(PartyProfile party) async {
    final idx = parties.indexWhere((p) => p.id == party.id);
    final updated = party.copyWith(
      idDocNumber: party.idDocNumber.trim().toUpperCase(),
      updatedAt: DateTime.now(),
    );
    if (idx != -1) parties[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<void> deleteParty(int partyId) async {
    parties.removeWhere((p) => p.id == partyId);
    await persist();
  }

  @override
  Future<TransferCase> addTransferCase(
    TransferCase transferCase, {
    String actorName = 'System',
  }) async {
    final appId = transferCase.applicationId.trim().isEmpty
        ? TransferCase.generateApplicationId()
        : transferCase.applicationId.trim().toUpperCase();
    if (transferCases.any((t) => t.applicationId == appId)) {
      throw StateError('Application ID "$appId" already exists.');
    }
    final now = DateTime.now();
    final created = transferCase.copyWith(
      id: _genId(),
      applicationId: appId,
      createdAt: now,
      updatedAt: now,
    );
    transferCases.add(created);
    transferEvents.add(
      TransferCaseEvent(
        id: _genId(),
        transferCaseId: created.id!,
        stage: created.status,
        actorName: actorName,
        note: 'Case created for ${created.rtoOffice}',
        createdAt: now,
      ),
    );
    await persist();
    return created;
  }

  @override
  Future<TransferCase> updateTransferCase(
    TransferCase transferCase, {
    String actorName = 'System',
    String stageNote = '',
  }) async {
    final idx = transferCases.indexWhere((t) => t.id == transferCase.id);
    final now = DateTime.now();
    final updated = transferCase.copyWith(updatedAt: now);
    final prevStatus = idx != -1 ? transferCases[idx].status : null;
    if (idx != -1) transferCases[idx] = updated;
    if (prevStatus != updated.status || stageNote.isNotEmpty) {
      transferEvents.add(
        TransferCaseEvent(
          id: _genId(),
          transferCaseId: updated.id!,
          stage: updated.status,
          actorName: actorName,
          note: stageNote.isNotEmpty
              ? stageNote
              : 'Stage updated to ${updated.status.label}',
          createdAt: now,
        ),
      );
    }
    await persist();
    return updated;
  }

  @override
  Future<void> deleteTransferCase(int transferCaseId) async {
    transferCases.removeWhere((t) => t.id == transferCaseId);
    transferEvents.removeWhere((e) => e.transferCaseId == transferCaseId);
    await persist();
  }

  @override
  Future<VaultDocument> addDocument(VaultDocument doc, {Uint8List? bytes}) async {
    final now = DateTime.now();
    final id = _genId();
    final created = doc.copyWith(
      id: id,
      hasFileData: bytes != null && bytes.isNotEmpty,
      uploadedAt: now,
      updatedAt: now,
    );
    documents.add(created);
    if (bytes != null && bytes.isNotEmpty) {
      _docBytes[id] = bytes;
    }
    await persist();
    return created;
  }

  @override
  Future<VaultDocument> updateDocument(VaultDocument doc) async {
    final idx = documents.indexWhere((d) => d.id == doc.id);
    final updated = doc.copyWith(updatedAt: DateTime.now());
    if (idx != -1) documents[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<Uint8List?> loadDocumentBytes(int documentId) async {
    return _docBytes[documentId];
  }

  @override
  Future<void> deleteDocument(int documentId) async {
    documents.removeWhere((d) => d.id == documentId);
    _docBytes.remove(documentId);
    await persist();
  }

  @override
  Future<RtoAppointment> addAppointment(RtoAppointment appointment) async {
    final now = DateTime.now();
    final created = appointment.copyWith(
      id: _genId(),
      createdAt: now,
      updatedAt: now,
    );
    appointments.add(created);
    await persist();
    return created;
  }

  @override
  Future<RtoAppointment> updateAppointment(RtoAppointment appointment) async {
    final idx = appointments.indexWhere((a) => a.id == appointment.id);
    final updated = appointment.copyWith(updatedAt: DateTime.now());
    if (idx != -1) appointments[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<void> deleteAppointment(int appointmentId) async {
    appointments.removeWhere((a) => a.id == appointmentId);
    await persist();
  }

  @override
  Future<PaymentTransaction> addPayment(PaymentTransaction payment) async {
    final now = DateTime.now();
    final created = payment.copyWith(
      id: _genId(),
      createdAt: now,
      updatedAt: now,
    );
    payments.add(created);
    await persist();
    return created;
  }

  @override
  Future<PaymentTransaction> updatePayment(PaymentTransaction payment) async {
    final idx = payments.indexWhere((p) => p.id == payment.id);
    final updated = payment.copyWith(updatedAt: DateTime.now());
    if (idx != -1) payments[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<AppNotification> addNotification(AppNotification notification) async {
    final created = notification.copyWith(id: _genId());
    notifications.add(created);
    await persist();
    return created;
  }

  @override
  Future<void> markNotificationRead(int notificationId) async {
    final idx = notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1) notifications[idx] = notifications[idx].copyWith(isRead: true);
    await persist();
  }

  @override
  Future<void> markAllNotificationsRead() async {
    for (var i = 0; i < notifications.length; i++) {
      notifications[i] = notifications[i].copyWith(isRead: true);
    }
    await persist();
  }

  @override
  Future<SupportTicket> addTicket(SupportTicket ticket) async {
    final now = DateTime.now();
    final created = ticket.copyWith(
      id: _genId(),
      createdAt: now,
      updatedAt: now,
    );
    tickets.add(created);
    await persist();
    return created;
  }

  @override
  Future<SupportTicket> updateTicket(SupportTicket ticket) async {
    final idx = tickets.indexWhere((t) => t.id == ticket.id);
    final updated = ticket.copyWith(updatedAt: DateTime.now());
    if (idx != -1) tickets[idx] = updated;
    await persist();
    return updated;
  }

  @override
  Future<ChatMessage> addChatMessage(ChatMessage message) async {
    final created = message.copyWith(id: _genId());
    chatMessages.add(created);
    await persist();
    return created;
  }

  @override
  Future<SecurityAuditLog> addAuditLog(SecurityAuditLog log) async {
    final created = SecurityAuditLog(
      id: _genId(),
      eventType: log.eventType,
      actorName: log.actorName,
      actorRole: log.actorRole,
      target: log.target,
      detail: log.detail,
      severity: log.severity,
      createdAt: log.createdAt,
    );
    auditLogs.add(created);
    await persist();
    return created;
  }

  @override
  Future<void> seedSampleData() async {
    await _seed(includeSamples: true);
  }

  @override
  Future<void> clearAllData() async {
    categories.clear();
    items.clear();
    projects.clear();
    projectMaterials.clear();
    usageLogs.clear();
    requests.clear();
    vehicles.clear();
    parties.clear();
    transferCases.clear();
    transferEvents.clear();
    documents.clear();
    appointments.clear();
    payments.clear();
    notifications.clear();
    tickets.clear();
    chatMessages.clear();
    auditLogs.clear();
    _docBytes.clear();
    _nextId = 1;
    await _seed(includeSamples: false);
  }

  @override
  Future<Map<String, Object?>> exportJson() async {
    return {
      'app': 'Used Craft Track',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'next_id': _nextId,
      'categories': categories.map((c) => c.toMap()).toList(),
      'craft_items': items.map((i) => i.toMap()).toList(),
      'projects': projects.map((p) => p.toMap()).toList(),
      'project_materials': projectMaterials.map((m) => m.toMap()).toList(),
      'usage_logs': usageLogs.map((l) => l.toMap()).toList(),
      'craft_requests': requests.map((r) => r.toMap()).toList(),
      'vehicles': vehicles.map((v) => v.toMap()).toList(),
      'party_profiles': parties.map((p) => p.toMap()).toList(),
      'transfer_cases': transferCases.map((t) => t.toMap()).toList(),
      'vault_documents': documents.map((d) => d.toMetadataMap()).toList(),
      'transfer_case_events': transferEvents.map((e) => e.toMap()).toList(),
      'rto_appointments': appointments.map((a) => a.toMap()).toList(),
      'payment_transactions': payments.map((p) => p.toMap()).toList(),
      'app_notifications': notifications.map((n) => n.toMap()).toList(),
      'support_tickets': tickets.map((t) => t.toMap()).toList(),
      'chat_messages': chatMessages.map((m) => m.toMap()).toList(),
    };
  }
}

class PrefsCraftRepository extends InMemoryCraftRepository {
  PrefsCraftRepository({SharedPreferences? prefs})
      : _prefs = prefs,
        super(seedSamples: true);

  static const String _storageKey = 'used_craft_track_store_v1';
  SharedPreferences? _prefs;

  @override
  Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = Map<String, Object?>.from(jsonDecode(raw) as Map);
      hydrateFromJson(decoded);
      if (categories.isNotEmpty) return;
    }
    await super.initialize();
  }

  @override
  Future<void> persist() async {
    _prefs ??= await SharedPreferences.getInstance();
    final snapshot = await exportJson();
    await _prefs!.setString(_storageKey, jsonEncode(snapshot));
  }
}

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/craft_constants.dart';
import '../models/app_notification.dart';
import '../models/category_model.dart';
import '../models/craft_item.dart';
import '../models/craft_project.dart';
import '../models/craft_request.dart';
import '../models/project_material.dart';
import '../models/studio_stats.dart';
import '../models/party_profile.dart';
import '../models/payment_transaction.dart';
import '../models/rto_appointment.dart';
import '../models/security_audit_log.dart';
import '../models/support_models.dart';
import '../models/transfer_case.dart';
import '../models/usage_log.dart';
import '../models/vault_document.dart';
import '../models/vehicle.dart';
import '../services/craft_repository.dart';
import '../services/notification_service.dart';

class CraftProvider extends ChangeNotifier {
  CraftProvider({
    required CraftRepository repository,
    SharedPreferences? prefs,
  })  : _repository = repository,
        _prefs = prefs;

  static const String _themePrefKey = 'used_craft_track_theme_mode';
  static const String _notifPrefsKey = 'used_craft_track_notif_channels';

  final CraftRepository _repository;
  SharedPreferences? _prefs;

  bool _isLoading = true;
  String? _errorMessage;
  ThemeMode _themeMode = ThemeMode.dark;

  List<CraftCategory> _categories = [];
  List<CraftItem> _items = [];
  List<CraftProject> _projects = [];
  List<ProjectMaterial> _projectMaterials = [];
  List<UsageLog> _usageLogs = [];
  List<CraftRequest> _requests = [];
  List<Vehicle> _vehicles = [];
  List<PartyProfile> _parties = [];
  List<TransferCase> _transferCases = [];
  List<VaultDocument> _documents = [];
  List<TransferCaseEvent> _transferEvents = [];
  List<RtoAppointment> _appointments = [];
  List<PaymentTransaction> _payments = [];
  List<AppNotification> _notifications = [];
  List<SupportTicket> _tickets = [];
  List<ChatMessage> _chatMessages = [];
  List<SecurityAuditLog> _auditLogs = [];
  NotificationPreferences _notifPrefs = const NotificationPreferences();

  // O(1) lookup caches and derived memoization
  Map<int, CraftCategory> _categoryById = const {};
  Map<int, CraftItem> _itemById = const {};
  Map<int, CraftProject> _projectById = const {};
  Map<int, Vehicle> _vehicleById = const {};
  Map<int, PartyProfile> _partyById = const {};
  Map<int, TransferCase> _transferById = const {};
  Map<int, VaultDocument> _documentById = const {};
  StudioStats? _statsCache;
  List<CraftItem>? _lowStockCache;
  List<CraftItem>? _filteredItemsCache;
  List<CraftRequest>? _activeTransfersCache;
  List<CraftRequest>? _pendingDocsCache;

  // Inventory filter state
  String _searchQuery = '';
  int? _selectedCategoryId;
  CraftCondition? _selectedCondition;
  bool _lowStockOnly = false;
  InventorySort _sort = InventorySort.updatedDesc;

  // Project filter state
  ProjectStatus? _selectedProjectStatus;

  // Activity filter state
  UsageAction? _selectedActionFilter;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ThemeMode get themeMode => _themeMode;

  List<CraftCategory> get categories => List.unmodifiable(_categories);
  List<CraftItem> get items => List.unmodifiable(_items);
  List<CraftProject> get projects => List.unmodifiable(_projects);
  List<ProjectMaterial> get projectMaterials => List.unmodifiable(_projectMaterials);
  List<UsageLog> get usageLogs => List.unmodifiable(_usageLogs);
  List<CraftRequest> get requests => List.unmodifiable(_requests);
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);
  List<PartyProfile> get parties => List.unmodifiable(_parties);
  List<TransferCase> get transferCases => List.unmodifiable(_transferCases);
  List<VaultDocument> get documents => List.unmodifiable(_documents);
  List<RtoAppointment> get appointments => List.unmodifiable(_appointments);
  List<PaymentTransaction> get payments => List.unmodifiable(_payments);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  List<SupportTicket> get tickets => List.unmodifiable(_tickets);
  List<SecurityAuditLog> get auditLogs => List.unmodifiable(_auditLogs);

  Future<void> recordAuditLog({
    required String eventType,
    required String actorName,
    required String actorRole,
    required String detail,
    String target = '',
    AuditSeverity severity = AuditSeverity.info,
  }) async {
    await _repository.addAuditLog(
      SecurityAuditLog(
        eventType: eventType,
        actorName: actorName,
        actorRole: actorRole,
        target: target,
        detail: detail,
        severity: severity,
        createdAt: DateTime.now(),
      ),
    );
    await _reload();
  }

  List<ChatMessage> messagesForTicket(int? ticketId) {
    return _chatMessages
        .where((m) => m.ticketId == ticketId)
        .toList(growable: false);
  }
  NotificationPreferences get notificationPreferences => _notifPrefs;
  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  Future<void> updateNotificationPreferences(NotificationPreferences prefs) async {
    _notifPrefs = prefs;
    notifyListeners();
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs?.setStringList(
      _notifPrefsKey,
      prefs.activeChannels.map((c) => c.dbValue).toList(),
    );
  }

  Future<void> _dispatchAlert({
    required String title,
    required String body,
    required NotificationCategory category,
    String referenceId = '',
  }) async {
    final alert = NotificationDispatcher.buildDispatch(
      title: title,
      body: body,
      category: category,
      preferences: _notifPrefs,
      referenceId: referenceId,
    );
    await _repository.addNotification(alert);
  }

  Future<void> markNotificationRead(int id) async {
    await _repository.markNotificationRead(id);
    await _reload();
  }

  Future<void> markAllNotificationsRead() async {
    await _repository.markAllNotificationsRead();
    await _reload();
  }

  Future<SupportTicket> addTicket(SupportTicket ticket) async {
    final created = await _repository.addTicket(ticket);
    await _reload();
    return created;
  }

  Future<void> updateTicket(SupportTicket ticket) async {
    await _repository.updateTicket(ticket);
    await _reload();
  }

  Future<ChatMessage> sendChatMessage(ChatMessage message) async {
    final saved = await _repository.addChatMessage(message);
    await _reload();
    return saved;
  }

  double get totalCollectedInr => _payments
      .where((p) => p.status != PaymentStatus.failed && p.status != PaymentStatus.pending)
      .fold(0.0, (sum, p) => sum + p.amountInr);

  double get totalRefundedInr =>
      _payments.fold(0.0, (sum, p) => sum + p.refundedAmountInr);

  List<RtoAppointment> get upcomingAppointments =>
      _appointments.where((a) => a.isActive).toList(growable: false);

  List<TransferCaseEvent> eventsForTransferCase(int transferCaseId) {
    return _transferEvents
        .where((e) => e.transferCaseId == transferCaseId)
        .toList(growable: false);
  }

  Vehicle? vehicleById(int id) => _vehicleById[id];
  PartyProfile? partyById(int id) => _partyById[id];
  TransferCase? transferById(int id) => _transferById[id];
  VaultDocument? documentById(int id) => _documentById[id];

  int get activeTransferCaseCount => _transferCases
      .where(
        (t) =>
            t.status != TransferCaseStatus.completed &&
            t.status != TransferCaseStatus.cancelled,
      )
      .length;

  int get completedTransferCaseCount => _transferCases
      .where((t) => t.status == TransferCaseStatus.completed)
      .length;

  int get pendingRcVehicleCount =>
      _vehicles.where((v) => v.rcStatus != RcStatus.verified).length;

  int get pendingRequestCount =>
      _requests.where((r) => r.status == RequestStatus.pending).length;

  List<CraftRequest> get activeTransfers {
    return _activeTransfersCache ??= _requests
        .where(
          (r) =>
              r.status == RequestStatus.pending ||
              r.status == RequestStatus.approved,
        )
        .toList(growable: false);
  }

  List<CraftRequest> get pendingDocumentRequests {
    return _pendingDocsCache ??= _requests
        .where(
          (r) =>
              r.status != RequestStatus.rejected &&
              r.status != RequestStatus.fulfilled &&
              !r.documentsVerified,
        )
        .toList(growable: false);
  }

  int get completedCasesCount =>
      completedTransferCaseCount +
      _requests.where((r) => r.status == RequestStatus.fulfilled).length +
      _projects.where((p) => p.status == ProjectStatus.completed).length;

  int get totalAlertCount =>
      lowStockItems.length + pendingDocumentRequests.length;

  List<CraftRequest> requestsForCustomer(String customerId) {
    return _requests.where((r) => r.customerId == customerId).toList();
  }

  String get searchQuery => _searchQuery;
  int? get selectedCategoryId => _selectedCategoryId;
  CraftCondition? get selectedCondition => _selectedCondition;
  bool get lowStockOnly => _lowStockOnly;
  InventorySort get sort => _sort;
  ProjectStatus? get selectedProjectStatus => _selectedProjectStatus;
  UsageAction? get selectedActionFilter => _selectedActionFilter;

  bool get hasActiveInventoryFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _selectedCondition != null ||
      _lowStockOnly;

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final savedTheme = _prefs?.getString(_themePrefKey);
      _themeMode = switch (savedTheme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };
      final savedNotif = _prefs?.getStringList(_notifPrefsKey);
      if (savedNotif != null) {
        _notifPrefs = NotificationPreferences(
          inAppEnabled: savedNotif.contains('in_app'),
          pushEnabled: savedNotif.contains('push'),
          smsEnabled: savedNotif.contains('sms'),
          emailEnabled: savedNotif.contains('email'),
        );
      }
      await _repository.initialize();
      await _reload();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reload() async {
    final snapshot = await _repository.loadAll();
    _categories = snapshot.categories;
    _items = snapshot.items;
    _projects = snapshot.projects;
    _projectMaterials = snapshot.projectMaterials;
    _usageLogs = snapshot.usageLogs;
    _requests = snapshot.requests;
    _vehicles = snapshot.vehicles;
    _parties = snapshot.parties;
    _transferCases = snapshot.transferCases;
    _documents = snapshot.documents;
    _transferEvents = snapshot.transferEvents;
    _appointments = snapshot.appointments;
    _payments = snapshot.payments;
    _notifications = snapshot.notifications;
    _tickets = snapshot.tickets;
    _chatMessages = snapshot.chatMessages;
    _auditLogs = snapshot.auditLogs;
    _rebuildCaches();
    _errorMessage = null;
    notifyListeners();
  }

  void _rebuildCaches() {
    _categoryById = {
      for (final c in _categories)
        if (c.id != null) c.id!: c,
    };
    _itemById = {
      for (final i in _items)
        if (i.id != null) i.id!: i,
    };
    _projectById = {
      for (final p in _projects)
        if (p.id != null) p.id!: p,
    };
    _vehicleById = {
      for (final v in _vehicles)
        if (v.id != null) v.id!: v,
    };
    _partyById = {
      for (final p in _parties)
        if (p.id != null) p.id!: p,
    };
    _transferById = {
      for (final t in _transferCases)
        if (t.id != null) t.id!: t,
    };
    _documentById = {
      for (final d in _documents)
        if (d.id != null) d.id!: d,
    };
    _statsCache = null;
    _lowStockCache = null;
    _filteredItemsCache = null;
    _activeTransfersCache = null;
    _pendingDocsCache = null;
  }

  void _invalidateFilterCache() {
    _filteredItemsCache = null;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    _prefs ??= await SharedPreferences.getInstance();
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs?.setString(_themePrefKey, raw);
  }

  // Filters & sorting
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _invalidateFilterCache();
    notifyListeners();
  }

  void setCategoryFilter(int? categoryId) {
    if (_selectedCategoryId == categoryId) return;
    _selectedCategoryId = categoryId;
    _invalidateFilterCache();
    notifyListeners();
  }

  void setConditionFilter(CraftCondition? condition) {
    if (_selectedCondition == condition) return;
    _selectedCondition = condition;
    _invalidateFilterCache();
    notifyListeners();
  }

  void setLowStockOnly(bool value) {
    if (_lowStockOnly == value) return;
    _lowStockOnly = value;
    _invalidateFilterCache();
    notifyListeners();
  }

  void setSort(InventorySort sort) {
    if (_sort == sort) return;
    _sort = sort;
    _invalidateFilterCache();
    notifyListeners();
  }

  void clearInventoryFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedCondition = null;
    _lowStockOnly = false;
    _invalidateFilterCache();
    notifyListeners();
  }

  void setProjectStatusFilter(ProjectStatus? status) {
    _selectedProjectStatus = status;
    notifyListeners();
  }

  void setActionFilter(UsageAction? action) {
    _selectedActionFilter = action;
    notifyListeners();
  }

  // O(1) Lookups & memoized derived views
  CraftCategory? categoryById(int id) => _categoryById[id];

  CraftItem? itemById(int id) => _itemById[id];

  CraftProject? projectById(int id) => _projectById[id];

  int itemCountForCategory(int categoryId) {
    return _items.where((i) => i.categoryId == categoryId).length;
  }

  List<CraftItem> get lowStockItems {
    return _lowStockCache ??= (_items.where((i) => i.isLowStock).toList()
      ..sort((a, b) => a.quantity.compareTo(b.quantity)));
  }

  List<CraftItem> get filteredItems {
    final cached = _filteredItemsCache;
    if (cached != null) return cached;
    final q = _searchQuery.trim().toLowerCase();
    final filtered = _items.where((item) {
      if (_selectedCategoryId != null && item.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_selectedCondition != null && item.condition != _selectedCondition) {
        return false;
      }
      if (_lowStockOnly && !item.isLowStock) {
        return false;
      }
      if (q.isNotEmpty) {
        final catName = categoryById(item.categoryId)?.name.toLowerCase() ?? '';
        final matches = item.name.toLowerCase().contains(q) ||
            item.location.toLowerCase().contains(q) ||
            item.source.toLowerCase().contains(q) ||
            item.notes.toLowerCase().contains(q) ||
            catName.contains(q);
        if (!matches) return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case InventorySort.updatedDesc:
        filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case InventorySort.nameAsc:
        filtered.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case InventorySort.quantityAsc:
        filtered.sort((a, b) => a.quantity.compareTo(b.quantity));
      case InventorySort.valueDesc:
        filtered.sort((a, b) => b.totalValue.compareTo(a.totalValue));
    }
    _filteredItemsCache = filtered;
    return filtered;
  }

  List<CraftProject> get filteredProjects {
    final status = _selectedProjectStatus;
    if (status == null) return _projects;
    return _projects.where((p) => p.status == status).toList();
  }

  List<ProjectMaterial> materialsForProject(int projectId) {
    return _projectMaterials.where((m) => m.projectId == projectId).toList();
  }

  double estimatedCostForProject(int projectId) {
    var total = 0.0;
    for (final link in materialsForProject(projectId)) {
      final item = itemById(link.craftItemId);
      if (item != null) {
        total += link.quantityUsed * item.estimatedValue;
      }
    }
    return total;
  }

  List<UsageLog> logsForItem(int itemId) {
    return _usageLogs.where((l) => l.craftItemId == itemId).toList();
  }

  List<UsageLog> get filteredLogs {
    final action = _selectedActionFilter;
    if (action == null) return _usageLogs;
    return _usageLogs.where((l) => l.action == action).toList();
  }

  StudioStats get stats {
    final cached = _statsCache;
    if (cached != null) return cached;
    var totalUnits = 0.0;
    var totalValue = 0.0;
    var lowCount = 0;

    final counts = <int, int>{};
    final values = <int, double>{};

    for (final item in _items) {
      totalUnits += item.quantity;
      totalValue += item.totalValue;
      if (item.isLowStock) lowCount++;
      counts[item.categoryId] = (counts[item.categoryId] ?? 0) + 1;
      values[item.categoryId] = (values[item.categoryId] ?? 0) + item.totalValue;
    }

    final breakdown = _categories
        .map(
          (cat) => CategoryBreakdown(
            category: cat,
            itemCount: counts[cat.id] ?? 0,
            totalValue: values[cat.id] ?? 0,
          ),
        )
        .where((b) => b.itemCount > 0)
        .toList()
      ..sort((a, b) => b.itemCount.compareTo(a.itemCount));

    final activeProjects = _projects
        .where((p) => p.status != ProjectStatus.completed)
        .length;
    final completedProjects = _projects
        .where((p) => p.status == ProjectStatus.completed)
        .length;

    final computed = StudioStats(
      totalItems: _items.length,
      totalUnits: totalUnits,
      totalValue: totalValue,
      lowStockCount: lowCount,
      activeProjectCount: activeProjects,
      completedProjectCount: completedProjects,
      breakdown: breakdown,
    );
    _statsCache = computed;
    return computed;
  }

  // Mutations
  Future<CraftCategory> addCategory(CraftCategory category) async {
    final created = await _repository.addCategory(category);
    await _reload();
    return created;
  }

  Future<void> updateCategory(CraftCategory category) async {
    await _repository.updateCategory(category);
    await _reload();
  }

  Future<void> deleteCategory(int categoryId) async {
    await _repository.deleteCategory(categoryId);
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
    }
    await _reload();
  }

  Future<CraftItem> addItem(CraftItem item) async {
    final created = await _repository.addItem(item);
    await _reload();
    return created;
  }

  Future<void> updateItem(CraftItem item) async {
    await _repository.updateItem(item);
    await _reload();
  }

  Future<void> deleteItem(int itemId) async {
    await _repository.deleteItem(itemId);
    await _reload();
  }

  Future<void> adjustItemQuantity({
    required int itemId,
    required double delta,
    required UsageAction action,
    String note = '',
    int? projectId,
    String? projectTitle,
  }) async {
    await _repository.adjustItemQuantity(
      itemId: itemId,
      delta: delta,
      action: action,
      note: note,
      projectId: projectId,
      projectTitle: projectTitle,
    );
    await _reload();
  }

  Future<CraftProject> addProject(CraftProject project) async {
    final created = await _repository.addProject(project);
    await _reload();
    return created;
  }

  Future<void> updateProject(CraftProject project) async {
    await _repository.updateProject(project);
    await _reload();
  }

  Future<void> deleteProject(int projectId) async {
    await _repository.deleteProject(projectId);
    await _reload();
  }

  Future<void> addMaterialToProject({
    required int projectId,
    required int craftItemId,
    required double quantityUsed,
    String notes = '',
  }) async {
    await _repository.addMaterialToProject(
      projectId: projectId,
      craftItemId: craftItemId,
      quantityUsed: quantityUsed,
      notes: notes,
    );
    await _reload();
  }

  Future<void> removeMaterialFromProject(
    int projectMaterialId, {
    bool restoreStock = true,
  }) async {
    await _repository.removeMaterialFromProject(
      projectMaterialId,
      restoreStock: restoreStock,
    );
    await _reload();
  }

  Future<CraftRequest> submitRequest(CraftRequest request) async {
    final created = await _repository.addRequest(request);
    await _reload();
    return created;
  }

  Future<void> updateRequestStatus({
    required int requestId,
    required RequestStatus status,
    String? agentId,
    String? agentName,
  }) async {
    await _repository.updateRequestStatus(
      requestId: requestId,
      status: status,
      agentId: agentId,
      agentName: agentName,
    );
    await _reload();
  }

  Future<void> setRequestDocumentsVerified({
    required int requestId,
    required bool verified,
    String? missingDocs,
  }) async {
    await _repository.setRequestDocumentsVerified(
      requestId: requestId,
      verified: verified,
      missingDocs: missingDocs,
    );
    await _reload();
  }

  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    final created = await _repository.addVehicle(vehicle);
    await _reload();
    return created;
  }

  Future<void> updateVehicle(Vehicle vehicle) async {
    await _repository.updateVehicle(vehicle);
    await _reload();
  }

  Future<void> deleteVehicle(int vehicleId) async {
    await _repository.deleteVehicle(vehicleId);
    await _reload();
  }

  Future<PartyProfile> addParty(PartyProfile party) async {
    final created = await _repository.addParty(party);
    await _reload();
    return created;
  }

  Future<void> updateParty(PartyProfile party) async {
    await _repository.updateParty(party);
    await _reload();
  }

  Future<void> deleteParty(int partyId) async {
    await _repository.deleteParty(partyId);
    await _reload();
  }

  Future<TransferCase> addTransferCase(
    TransferCase tc, {
    String actorName = 'System',
  }) async {
    final created = await _repository.addTransferCase(tc, actorName: actorName);
    await _reload();
    return created;
  }

  Future<void> updateTransferCase(
    TransferCase tc, {
    String actorName = 'System',
    String stageNote = '',
  }) async {
    await _repository.updateTransferCase(
      tc,
      actorName: actorName,
      stageNote: stageNote,
    );
    await _dispatchAlert(
      title: 'Transfer Stage: ${tc.status.label}',
      body: '${tc.applicationId} (${tc.vehicleLabel}) moved to ${tc.status.label}.',
      category: NotificationCategory.statusChange,
      referenceId: tc.applicationId,
    );
    await _reload();
  }

  Future<void> requestCaseUpdate({
    required TransferCase tc,
    required String agentName,
    required String message,
  }) async {
    await _repository.updateTransferCase(
      tc,
      actorName: agentName,
      stageNote: 'Update requested: $message',
    );
    await _dispatchAlert(
      title: 'Update Requested (${tc.applicationId})',
      body: '$agentName requested: $message',
      category: NotificationCategory.documents,
      referenceId: tc.applicationId,
    );
    await _reload();
  }

  Future<void> deleteTransferCase(int id) async {
    await _repository.deleteTransferCase(id);
    await _reload();
  }

  Future<VaultDocument> addDocument(VaultDocument doc, {Uint8List? bytes}) async {
    final created = await _repository.addDocument(doc, bytes: bytes);
    await _dispatchAlert(
      title: 'Document Uploaded',
      body: '${created.title} (${created.category.label}) added to vault.',
      category: NotificationCategory.documents,
      referenceId: created.linkedLabel,
    );
    await _reload();
    return created;
  }

  Future<void> updateDocument(VaultDocument doc) async {
    await _repository.updateDocument(doc);
    await _dispatchAlert(
      title: 'Document ${doc.status.label}',
      body: '${doc.title} marked as ${doc.status.label}.',
      category: NotificationCategory.documents,
      referenceId: doc.linkedLabel,
    );
    await _reload();
  }

  Future<Uint8List?> loadDocumentBytes(int documentId) {
    return _repository.loadDocumentBytes(documentId);
  }

  Future<void> deleteDocument(int documentId) async {
    await _repository.deleteDocument(documentId);
    await _reload();
  }

  Future<RtoAppointment> addAppointment(RtoAppointment appointment) async {
    final created = await _repository.addAppointment(appointment);
    await _dispatchAlert(
      title: 'RTO Visit Scheduled',
      body: '${created.rtoOffice} · ${created.timeSlot} (${created.applicationId}).',
      category: NotificationCategory.appointments,
      referenceId: created.applicationId,
    );
    await _reload();
    return created;
  }

  Future<void> updateAppointment(RtoAppointment appointment) async {
    await _repository.updateAppointment(appointment);
    await _reload();
  }

  Future<void> rescheduleAppointment({
    required RtoAppointment appointment,
    required DateTime newDate,
    required String newSlot,
    required bool reminderEnabled,
    required int reminderMinutesBefore,
  }) async {
    await _repository.updateAppointment(
      appointment.copyWith(
        visitDate: newDate,
        timeSlot: newSlot,
        reminderEnabled: reminderEnabled,
        reminderMinutesBefore: reminderMinutesBefore,
        status: AppointmentStatus.rescheduled,
        rescheduleCount: appointment.rescheduleCount + 1,
      ),
    );
    await _reload();
  }

  Future<void> cancelAppointment({
    required RtoAppointment appointment,
    String reason = '',
  }) async {
    await _repository.updateAppointment(
      appointment.copyWith(
        status: AppointmentStatus.cancelled,
        cancellationReason: reason,
        reminderEnabled: false,
      ),
    );
    await _reload();
  }

  Future<PaymentTransaction> addPayment(PaymentTransaction payment) async {
    final created = await _repository.addPayment(payment);
    await _dispatchAlert(
      title: 'Payment Received (${created.formattedAmount})',
      body: '${created.serviceLabel} · Receipt ${created.receiptNumber}.',
      category: NotificationCategory.payments,
      referenceId: created.receiptNumber,
    );
    await _reload();
    return created;
  }

  Future<void> updatePayment(PaymentTransaction payment) async {
    await _repository.updatePayment(payment);
    if (payment.refundedAmountInr > 0) {
      await _dispatchAlert(
        title: 'Refund Processed (${payment.formattedRefunded})',
        body: '${payment.receiptNumber} updated to ${payment.status.label}.',
        category: NotificationCategory.payments,
        referenceId: payment.receiptNumber,
      );
      await _repository.addAuditLog(
        SecurityAuditLog(
          eventType: 'refund_issued',
          actorName: 'Authorized User',
          actorRole: 'admin',
          target: payment.receiptNumber,
          detail:
              'Refunded ${payment.formattedRefunded} (${payment.refundReason.isEmpty ? 'no reason' : payment.refundReason})',
          severity: AuditSeverity.warning,
          createdAt: DateTime.now(),
        ),
      );
    }
    await _reload();
  }

  Future<void> seedSampleData() async {
    await _repository.seedSampleData();
    await _reload();
  }

  Future<void> clearAllData() async {
    await _repository.clearAllData();
    clearInventoryFilters();
    await _reload();
  }

  Future<Map<String, Object?>> exportJson() {
    return _repository.exportJson();
  }
}

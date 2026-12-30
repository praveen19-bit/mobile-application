import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/craft_constants.dart';
import '../models/category_model.dart';
import '../models/craft_item.dart';
import '../models/craft_project.dart';
import '../models/craft_request.dart';
import '../models/project_material.dart';
import '../models/studio_stats.dart';
import '../models/usage_log.dart';
import '../models/vehicle.dart';
import '../services/craft_repository.dart';

class CraftProvider extends ChangeNotifier {
  CraftProvider({
    required CraftRepository repository,
    SharedPreferences? prefs,
  })  : _repository = repository,
        _prefs = prefs;

  static const String _themePrefKey = 'used_craft_track_theme_mode';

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

  Vehicle? vehicleById(int id) {
    for (final v in _vehicles) {
      if (v.id == id) return v;
    }
    return null;
  }

  int get pendingRcVehicleCount =>
      _vehicles.where((v) => v.rcStatus != RcStatus.verified).length;

  int get pendingRequestCount =>
      _requests.where((r) => r.status == RequestStatus.pending).length;

  List<CraftRequest> get activeTransfers => _requests
      .where(
        (r) =>
            r.status == RequestStatus.pending ||
            r.status == RequestStatus.approved,
      )
      .toList();

  List<CraftRequest> get pendingDocumentRequests => _requests
      .where(
        (r) =>
            r.status != RequestStatus.rejected &&
            r.status != RequestStatus.fulfilled &&
            !r.documentsVerified,
      )
      .toList();

  int get completedCasesCount =>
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
    _errorMessage = null;
    notifyListeners();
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
    _searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(int? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setConditionFilter(CraftCondition? condition) {
    _selectedCondition = condition;
    notifyListeners();
  }

  void setLowStockOnly(bool value) {
    _lowStockOnly = value;
    notifyListeners();
  }

  void setSort(InventorySort sort) {
    _sort = sort;
    notifyListeners();
  }

  void clearInventoryFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedCondition = null;
    _lowStockOnly = false;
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

  // Lookups & derived views
  CraftCategory? categoryById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  CraftItem? itemById(int id) {
    for (final i in _items) {
      if (i.id == id) return i;
    }
    return null;
  }

  CraftProject? projectById(int id) {
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  int itemCountForCategory(int categoryId) {
    return _items.where((i) => i.categoryId == categoryId).length;
  }

  List<CraftItem> get lowStockItems {
    final list = _items.where((i) => i.isLowStock).toList()
      ..sort((a, b) => a.quantity.compareTo(b.quantity));
    return list;
  }

  List<CraftItem> get filteredItems {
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

    return StudioStats(
      totalItems: _items.length,
      totalUnits: totalUnits,
      totalValue: totalValue,
      lowStockCount: lowCount,
      activeProjectCount: activeProjects,
      completedProjectCount: completedProjects,
      breakdown: breakdown,
    );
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

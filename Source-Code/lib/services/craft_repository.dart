import 'dart:typed_data';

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
import '../core/constants/craft_constants.dart';

class StudioSnapshot {
  const StudioSnapshot({
    required this.categories,
    required this.items,
    required this.projects,
    required this.projectMaterials,
    required this.usageLogs,
    required this.requests,
    required this.vehicles,
    required this.parties,
    required this.transferCases,
    required this.documents,
    required this.transferEvents,
    required this.appointments,
    required this.payments,
    required this.notifications,
    required this.tickets,
    required this.chatMessages,
    required this.auditLogs,
  });

  final List<CraftCategory> categories;
  final List<CraftItem> items;
  final List<CraftProject> projects;
  final List<ProjectMaterial> projectMaterials;
  final List<UsageLog> usageLogs;
  final List<CraftRequest> requests;
  final List<Vehicle> vehicles;
  final List<PartyProfile> parties;
  final List<TransferCase> transferCases;
  final List<VaultDocument> documents;
  final List<TransferCaseEvent> transferEvents;
  final List<RtoAppointment> appointments;
  final List<PaymentTransaction> payments;
  final List<AppNotification> notifications;
  final List<SupportTicket> tickets;
  final List<ChatMessage> chatMessages;
  final List<SecurityAuditLog> auditLogs;
}

abstract class CraftRepository {
  Future<void> initialize();
  Future<StudioSnapshot> loadAll();

  // Categories
  Future<CraftCategory> addCategory(CraftCategory category);
  Future<CraftCategory> updateCategory(CraftCategory category);
  Future<void> deleteCategory(int categoryId);

  // Inventory items
  Future<CraftItem> addItem(CraftItem item);
  Future<CraftItem> updateItem(CraftItem item);
  Future<void> deleteItem(int itemId);
  Future<CraftItem> adjustItemQuantity({
    required int itemId,
    required double delta,
    required UsageAction action,
    String note = '',
    int? projectId,
    String? projectTitle,
  });

  // Projects
  Future<CraftProject> addProject(CraftProject project);
  Future<CraftProject> updateProject(CraftProject project);
  Future<void> deleteProject(int projectId);

  // Project material links (runs transactionally with stock deduction)
  Future<ProjectMaterial> addMaterialToProject({
    required int projectId,
    required int craftItemId,
    required double quantityUsed,
    String notes = '',
  });
  Future<void> removeMaterialFromProject(
    int projectMaterialId, {
    bool restoreStock = true,
  });

  // Customer craft requests (Agent/Admin workflow)
  Future<CraftRequest> addRequest(CraftRequest request);
  Future<CraftRequest> updateRequestStatus({
    required int requestId,
    required RequestStatus status,
    String? agentId,
    String? agentName,
  });
  Future<CraftRequest> setRequestDocumentsVerified({
    required int requestId,
    required bool verified,
    String? missingDocs,
  });

  // Registered vehicles & RC identification
  Future<Vehicle> addVehicle(Vehicle vehicle);
  Future<Vehicle> updateVehicle(Vehicle vehicle);
  Future<void> deleteVehicle(int vehicleId);

  // Buyer / Seller profiles & identity documents
  Future<PartyProfile> addParty(PartyProfile party);
  Future<PartyProfile> updateParty(PartyProfile party);
  Future<void> deleteParty(int partyId);

  // Transfer cases
  Future<TransferCase> addTransferCase(
    TransferCase transferCase, {
    String actorName = 'System',
  });
  Future<TransferCase> updateTransferCase(
    TransferCase transferCase, {
    String actorName = 'System',
    String stageNote = '',
  });
  Future<void> deleteTransferCase(int transferCaseId);

  // Secure document vault (metadata cached separately from file bytes)
  Future<VaultDocument> addDocument(VaultDocument doc, {Uint8List? bytes});
  Future<VaultDocument> updateDocument(VaultDocument doc);
  Future<Uint8List?> loadDocumentBytes(int documentId);
  Future<void> deleteDocument(int documentId);

  // RTO visit scheduling
  Future<RtoAppointment> addAppointment(RtoAppointment appointment);
  Future<RtoAppointment> updateAppointment(RtoAppointment appointment);
  Future<void> deleteAppointment(int appointmentId);

  // Payments, receipts & refunds (Razorpay)
  Future<PaymentTransaction> addPayment(PaymentTransaction payment);
  Future<PaymentTransaction> updatePayment(PaymentTransaction payment);

  // Multi-channel notifications
  Future<AppNotification> addNotification(AppNotification notification);
  Future<void> markNotificationRead(int notificationId);
  Future<void> markAllNotificationsRead();

  // Customer-agent chat & support tickets
  Future<SupportTicket> addTicket(SupportTicket ticket);
  Future<SupportTicket> updateTicket(SupportTicket ticket);
  Future<ChatMessage> addChatMessage(ChatMessage message);

  // Security audit logs
  Future<SecurityAuditLog> addAuditLog(SecurityAuditLog log);

  // Maintenance & backup
  Future<void> seedSampleData();
  Future<void> clearAllData();
  Future<Map<String, Object?>> exportJson();
}

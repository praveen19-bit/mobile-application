import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/craft_item.dart';
import '../models/craft_project.dart';
import '../models/app_notification.dart';
import '../models/party_profile.dart';
import '../models/payment_transaction.dart';
import '../models/rto_appointment.dart';
import '../models/security_audit_log.dart';
import '../models/support_models.dart';
import '../models/transfer_case.dart';
import '../models/vault_document.dart';
import '../models/vehicle.dart';
import 'seed_data.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static const String _dbName = 'used_craft_track.db';
  static const int _dbVersion = 14;

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    _database = await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await seedDefaults(db, includeSamples: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createRequestsTable(db);
        }
        if (oldVersion < 3 && oldVersion >= 2) {
          await db.execute(
            'ALTER TABLE craft_requests ADD COLUMN documents_verified INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute(
            "ALTER TABLE craft_requests ADD COLUMN missing_docs TEXT NOT NULL DEFAULT ''",
          );
        }
        if (oldVersion < 4) {
          await _createVehiclesTable(db);
        }
        if (oldVersion < 5) {
          await _createPartiesTable(db);
        }
        if (oldVersion < 6) {
          await _createTransferCasesTable(db);
        }
        if (oldVersion < 7) {
          await _createVaultTable(db);
        }
        if (oldVersion < 8) {
          await _createTransferEventsTable(db);
        }
        if (oldVersion < 9) {
          await _createAppointmentsTable(db);
        }
        if (oldVersion < 10) {
          await _createPaymentsTable(db);
        }
        if (oldVersion < 11) {
          await _createNotificationsTable(db);
        }
        if (oldVersion < 12) {
          await _createSupportTables(db);
        }
        if (oldVersion < 13) {
          await db.execute(
            "ALTER TABLE transfer_cases ADD COLUMN assigned_agent_name TEXT NOT NULL DEFAULT ''",
          );
        }
        if (oldVersion < 14) {
          await _createAuditTable(db);
        }
      },
    );
  }

  Future<void> _createAuditTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS security_audit_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        event_type TEXT NOT NULL,
        actor_name TEXT NOT NULL,
        actor_role TEXT NOT NULL,
        target TEXT NOT NULL DEFAULT '',
        detail TEXT NOT NULL,
        severity TEXT NOT NULL DEFAULT 'info',
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_audit_created ON security_audit_logs(created_at DESC)',
    );
  }

  Future<void> _createSupportTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS support_tickets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ticket_number TEXT NOT NULL UNIQUE,
        subject TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        customer_name TEXT NOT NULL,
        assigned_agent_name TEXT NOT NULL DEFAULT 'Devon Brooks',
        status TEXT NOT NULL DEFAULT 'open',
        priority TEXT NOT NULL DEFAULT 'normal',
        reference_id TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS chat_messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ticket_id INTEGER,
        sender_name TEXT NOT NULL,
        sender_role TEXT NOT NULL,
        text TEXT NOT NULL,
        attachment_name TEXT NOT NULL DEFAULT '',
        attachment_ext TEXT NOT NULL DEFAULT '',
        attachment_size_bytes INTEGER NOT NULL DEFAULT 0,
        attachment_base64 TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (ticket_id) REFERENCES support_tickets(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_chat_ticket ON chat_messages(ticket_id, created_at ASC)',
    );
  }

  Future<void> _createNotificationsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        category TEXT NOT NULL,
        channels TEXT NOT NULL,
        reference_id TEXT NOT NULL DEFAULT '',
        delivery_note TEXT NOT NULL DEFAULT '',
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notifications_created ON app_notifications(created_at DESC)',
    );
  }

  Future<void> _createPaymentsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS payment_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id TEXT NOT NULL,
        payment_id TEXT NOT NULL,
        receipt_number TEXT NOT NULL UNIQUE,
        transfer_case_id INTEGER,
        application_id TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        service_label TEXT NOT NULL,
        amount_inr REAL NOT NULL,
        refunded_amount_inr REAL NOT NULL DEFAULT 0,
        currency TEXT NOT NULL DEFAULT 'INR',
        method TEXT NOT NULL DEFAULT 'upi',
        status TEXT NOT NULL DEFAULT 'paid',
        refund_id TEXT NOT NULL DEFAULT '',
        refund_reason TEXT NOT NULL DEFAULT '',
        is_test_mode INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_payments_status ON payment_transactions(status, created_at DESC)',
    );
  }

  Future<void> _createAppointmentsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS rto_appointments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transfer_case_id INTEGER,
        application_id TEXT NOT NULL,
        vehicle_label TEXT NOT NULL,
        rto_office TEXT NOT NULL,
        visit_date TEXT NOT NULL,
        time_slot TEXT NOT NULL,
        reminder_enabled INTEGER NOT NULL DEFAULT 1,
        reminder_minutes_before INTEGER NOT NULL DEFAULT 60,
        status TEXT NOT NULL DEFAULT 'scheduled',
        counter_note TEXT NOT NULL DEFAULT '',
        cancellation_reason TEXT NOT NULL DEFAULT '',
        reschedule_count INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_rto_appointments_date ON rto_appointments(visit_date, status)',
    );
  }

  Future<void> _createTransferEventsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transfer_case_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transfer_case_id INTEGER NOT NULL,
        stage TEXT NOT NULL,
        actor_name TEXT NOT NULL DEFAULT 'System',
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (transfer_case_id) REFERENCES transfer_cases(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transfer_events_case ON transfer_case_events(transfer_case_id, created_at DESC)',
    );
  }

  Future<void> _createVaultTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vault_documents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        file_name TEXT NOT NULL,
        extension TEXT NOT NULL,
        size_bytes INTEGER NOT NULL DEFAULT 0,
        sha256_hash TEXT NOT NULL,
        linked_label TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'pending',
        notes TEXT NOT NULL DEFAULT '',
        has_file_data INTEGER NOT NULL DEFAULT 0,
        content_base64 TEXT,
        uploaded_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_vault_category ON vault_documents(category)',
    );
  }

  Future<void> _createTransferCasesTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transfer_cases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        application_id TEXT NOT NULL UNIQUE,
        vehicle_id INTEGER NOT NULL,
        vehicle_label TEXT NOT NULL,
        buyer_id INTEGER NOT NULL,
        buyer_name TEXT NOT NULL,
        seller_id INTEGER NOT NULL,
        seller_name TEXT NOT NULL,
        rto_office TEXT NOT NULL,
        transfer_type TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'initiated',
        assigned_agent_name TEXT NOT NULL DEFAULT '',
        fee_amount REAL NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transfer_cases_status ON transfer_cases(status)',
    );
  }

  Future<void> _createPartiesTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS party_profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        party_type TEXT NOT NULL,
        full_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT NOT NULL DEFAULT '',
        address_line TEXT NOT NULL DEFAULT '',
        city TEXT NOT NULL DEFAULT '',
        state TEXT NOT NULL DEFAULT '',
        postal_code TEXT NOT NULL DEFAULT '',
        id_doc_type TEXT NOT NULL DEFAULT 'aadhaar',
        id_doc_number TEXT NOT NULL DEFAULT '',
        id_doc_status TEXT NOT NULL DEFAULT 'pending',
        id_doc_note TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_parties_type ON party_profiles(party_type)',
    );
  }

  Future<void> _createVehiclesTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vehicles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_type TEXT NOT NULL,
        reg_number TEXT NOT NULL UNIQUE,
        make TEXT NOT NULL,
        model TEXT NOT NULL,
        year INTEGER NOT NULL,
        rc_number TEXT NOT NULL,
        chassis_number TEXT NOT NULL,
        engine_number TEXT NOT NULL,
        fuel_type TEXT NOT NULL DEFAULT 'petrol',
        owner_name TEXT NOT NULL,
        owner_phone TEXT NOT NULL DEFAULT '',
        rc_expiry_date TEXT,
        insurance_expiry_date TEXT,
        rc_status TEXT NOT NULL DEFAULT 'pending',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_vehicles_type ON vehicles(vehicle_type)',
    );
  }

  Future<void> _createRequestsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS craft_requests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        craft_item_id INTEGER NOT NULL,
        item_name TEXT NOT NULL,
        unit TEXT NOT NULL,
        quantity_requested REAL NOT NULL,
        customer_id TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        assigned_agent_id TEXT,
        assigned_agent_name TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        documents_verified INTEGER NOT NULL DEFAULT 0,
        missing_docs TEXT NOT NULL DEFAULT '',
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_craft_requests_status ON craft_requests(status)',
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE craft_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        quantity REAL NOT NULL DEFAULT 0,
        unit TEXT NOT NULL,
        condition TEXT NOT NULL,
        location TEXT NOT NULL DEFAULT '',
        source TEXT NOT NULL DEFAULT '',
        estimated_value REAL NOT NULL DEFAULT 0,
        min_threshold REAL NOT NULL DEFAULT 1,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE projects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'planned',
        due_date TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE project_materials (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        project_id INTEGER NOT NULL,
        craft_item_id INTEGER NOT NULL,
        quantity_used REAL NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        added_at TEXT NOT NULL,
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
        FOREIGN KEY (craft_item_id) REFERENCES craft_items(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE usage_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        craft_item_id INTEGER,
        item_name TEXT NOT NULL,
        project_id INTEGER,
        project_title TEXT,
        action TEXT NOT NULL,
        quantity_delta REAL NOT NULL,
        unit TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (craft_item_id) REFERENCES craft_items(id) ON DELETE SET NULL,
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_craft_items_category ON craft_items(category_id)');
    await db.execute('CREATE INDEX idx_craft_items_condition ON craft_items(condition)');
    await db.execute('CREATE INDEX idx_project_materials_project ON project_materials(project_id)');
    await db.execute('CREATE INDEX idx_project_materials_item ON project_materials(craft_item_id)');
    await db.execute('CREATE INDEX idx_usage_logs_created_at ON usage_logs(created_at DESC)');
    await db.execute('CREATE INDEX idx_usage_logs_item ON usage_logs(craft_item_id)');
    await _createRequestsTable(db);
    await _createVehiclesTable(db);
    await _createPartiesTable(db);
    await _createTransferCasesTable(db);
    await _createVaultTable(db);
    await _createTransferEventsTable(db);
    await _createAppointmentsTable(db);
    await _createPaymentsTable(db);
    await _createNotificationsTable(db);
    await _createSupportTables(db);
    await _createAuditTable(db);
  }

  Future<void> seedDefaults(DatabaseExecutor db, {required bool includeSamples}) async {
    final categoryIds = <String, int>{};
    for (final category in SeedData.defaultCategories()) {
      final existing = await db.query(
        'categories',
        where: 'name = ?',
        whereArgs: [category.name],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        categoryIds[category.name] = (existing.first['id'] as num).toInt();
      } else {
        final id = await db.insert('categories', category.toMap());
        categoryIds[category.name] = id;
      }
    }

    if (!includeSamples) return;

    final now = DateTime.now();
    final insertedItems = <CraftItem>[];
    for (final item in SeedData.sampleItems(categoryIds, now)) {
      final id = await db.insert('craft_items', item.toMap());
      insertedItems.add(item.copyWith(id: id));
    }

    final insertedProjects = <CraftProject>[];
    for (final project in SeedData.sampleProjects(now)) {
      final id = await db.insert('projects', project.toMap());
      insertedProjects.add(project.copyWith(id: id));
    }

    for (final link in SeedData.sampleLinks(insertedProjects, insertedItems, now)) {
      await db.insert('project_materials', link.toMap());
    }

    for (final log in SeedData.sampleLogs(insertedItems, insertedProjects, now)) {
      await db.insert('usage_logs', log.toMap());
    }

    for (final req in SeedData.sampleRequests(insertedItems, now)) {
      await db.insert('craft_requests', req.toMap());
    }

    final insertedVehicles = <Vehicle>[];
    for (final vehicle in SeedData.sampleVehicles(now)) {
      final id = await db.insert(
        'vehicles',
        vehicle.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      if (id > 0) insertedVehicles.add(vehicle.copyWith(id: id));
    }

    final insertedParties = <PartyProfile>[];
    for (final party in SeedData.sampleParties(now)) {
      final id = await db.insert('party_profiles', party.toMap());
      insertedParties.add(party.copyWith(id: id));
    }

    for (final tc in SeedData.sampleTransferCases(
      insertedVehicles,
      insertedParties,
      now,
    )) {
      final id = await db.insert(
        'transfer_cases',
        tc.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      if (id > 0) {
        await db.insert(
          'transfer_case_events',
          TransferCaseEvent(
            transferCaseId: id,
            stage: TransferCaseStatus.initiated,
            actorName: 'Devon Brooks',
            note: 'Application ${tc.applicationId} created for ${tc.rtoOffice}',
            createdAt: tc.createdAt,
          ).toMap(),
        );
        await db.insert(
          'transfer_case_events',
          TransferCaseEvent(
            transferCaseId: id,
            stage: TransferCaseStatus.docsVerified,
            actorName: 'Devon Brooks',
            note: 'RC, Form 29 & Form 30 checked and verified',
            createdAt: tc.updatedAt,
          ).toMap(),
        );
      }
    }

    for (final doc in SeedData.sampleVaultDocuments(now)) {
      await db.insert('vault_documents', doc.toMetadataMap());
    }

    for (final appt in SeedData.sampleAppointments(now)) {
      await db.insert('rto_appointments', appt.toMap());
    }

    for (final txn in SeedData.samplePayments(now)) {
      await db.insert(
        'payment_transactions',
        txn.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    for (final n in SeedData.sampleNotifications(now)) {
      await db.insert('app_notifications', n.toMap());
    }

    for (final t in SeedData.sampleTickets(now)) {
      await db.insert(
        'support_tickets',
        t.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    for (final m in SeedData.sampleChatMessages(now)) {
      await db.insert('chat_messages', m.toMap());
    }

    await db.insert(
      'security_audit_logs',
      SecurityAuditLog(
        eventType: 'system_init',
        actorName: 'System',
        actorRole: 'system',
        target: 'Database v14',
        detail: 'Initialized Encrypt-then-MAC helpers, RoleGate RBAC, and input guards.',
        severity: AuditSeverity.info,
        createdAt: now,
      ).toMap(),
    );
  }
}

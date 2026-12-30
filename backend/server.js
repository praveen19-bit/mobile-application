import http from 'node:http';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PREVIEW_HTML_PATH = path.join(__dirname, 'preview.html');
const ASSETS_DIR = path.join(__dirname, 'assets');

const PORT = Number(process.env.PORT || 8787);
const TOKEN_SECRET =
  process.env.TOKEN_SECRET || crypto.randomBytes(32).toString('hex');
const RAZORPAY_SECRET = process.env.RAZORPAY_KEY_SECRET || '';
const ALLOWED_ORIGIN = process.env.ALLOWED_ORIGIN || '*';
const MAX_BODY_BYTES = 1024 * 1024; // 1 MB JSON guard

// In-memory store matching backend/schema.sql (swap with pg Pool using DATABASE_URL).
export function createStore() {
  const users = [];
  const vehicles = [];
  const parties = [];
  const transfers = [];
  const transferEvents = [];
  const documents = [];
  const appointments = [];
  const payments = [];
  const notifications = [];
  const tickets = [];
  const chatMessages = [];
  const auditLogs = [];
  const rateHits = new Map();
  let nextId = 1;
  const id = () => nextId++;
  const hoursAgo = (h) => new Date(Date.now() - h * 3600_000).toISOString();
  const daysFromNow = (d) => new Date(Date.now() + d * 86400_000).toISOString().slice(0, 10);

  const hashPassword = (password, salt) => {
    let digest = Buffer.from(`${salt}::${password}`);
    for (let i = 0; i < 64; i++) {
      digest = crypto.createHash('sha256').update(digest).digest();
    }
    return digest.toString('base64url');
  };

  const constantEq = (a, b) => {
    const ba = Buffer.from(a);
    const bb = Buffer.from(b);
    return ba.length === bb.length && crypto.timingSafeEqual(ba, bb);
  };

  const signToken = (payload) => {
    const header = Buffer.from(JSON.stringify({ alg: 'HS256', typ: 'JWT' })).toString('base64url');
    const body = Buffer.from(JSON.stringify({
      ...payload,
      exp: Math.floor(Date.now() / 1000) + 60 * 60 * 12,
    })).toString('base64url');
    const sig = crypto
      .createHmac('sha256', TOKEN_SECRET)
      .update(`${header}.${body}`)
      .digest('base64url');
    return `${header}.${body}.${sig}`;
  };

  const verifyToken = (token) => {
    if (!token || typeof token !== 'string') return null;
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    const [h, b, s] = parts;
    const expected = crypto
      .createHmac('sha256', TOKEN_SECRET)
      .update(`${h}.${b}`)
      .digest('base64url');
    if (!constantEq(s, expected)) return null;
    const payload = JSON.parse(Buffer.from(b, 'base64url').toString('utf8'));
    if (!payload.exp || payload.exp < Math.floor(Date.now() / 1000)) return null;
    const user = users.find((u) => u.id === payload.sub);
    if (!user || !user.is_active) return null;
    return user;
  };

  const recordAudit = (event_type, actor, target, detail, severity = 'info') => {
    auditLogs.unshift({
      id: id(),
      event_type,
      actor_name: actor?.full_name || 'System',
      actor_role: actor?.role || 'system',
      target: String(target || ''),
      detail: String(detail || ''),
      severity,
      created_at: new Date().toISOString(),
    });
  };

  const allowRate = (key, max = 30, windowMs = 60_000) => {
    const now = Date.now();
    const hits = (rateHits.get(key) || []).filter((t) => now - t < windowMs);
    if (hits.length >= max) return false;
    hits.push(now);
    rateHits.set(key, hits);
    return true;
  };

  const seedAdmin = (email, password, role, full_name) => {
    const salt = crypto.randomBytes(16).toString('base64url');
    users.push({
      id: `u_${role}_${id()}`,
      full_name,
      email,
      phone: '',
      salt,
      password_hash: hashPassword(password, salt),
      role,
      is_active: true,
      created_at: new Date().toISOString(),
    });
  };

  const demoPass = process.env.SEED_DEMO_PASSWORD || 'CraftDemo@123';
  seedAdmin('admin@crafttrack.local', demoPass, 'admin', 'Praveen Admin');
  seedAdmin('agent@crafttrack.local', demoPass, 'agent', 'Devon Brooks');
  seedAdmin('customer@crafttrack.local', demoPass, 'customer', 'Maya Patel');
  seedAdmin('kavya.agent@crafttrack.local', demoPass, 'agent', 'Kavya Nair');
  seedAdmin('rohan@crafttrack.local', demoPass, 'customer', 'Rohan Mehta');

  if (process.env.SEED_DEMO_DATA !== 'false') {
    const seedYear = new Date().getFullYear();

    // Vehicles (Two-Wheelers, Cars, Commercial)
    const v1 = {
      id: id(),
      vehicle_type: 'two_wheeler',
      reg_number: 'TN37CX4521',
      make: 'Honda',
      model: 'Activa 6G',
      year: 2022,
      rc_number: 'RC-TN37-2022-88412',
      chassis_number: 'ME4JF507KNT123456',
      engine_number: 'JF50ET9876543',
      owner_name: 'Maya Patel',
      rc_status: 'verified',
      insurance_expiry: daysFromNow(140),
      created_at: hoursAgo(192),
    };
    const v2 = {
      id: id(),
      vehicle_type: 'car',
      reg_number: 'MH12AB9044',
      make: 'Hyundai',
      model: 'i20 Sportz',
      year: 2021,
      rc_number: 'RC-MH12-2021-44109',
      chassis_number: 'MALBM51BLMM234567',
      engine_number: 'G4LAEM4567890',
      owner_name: 'Rohan Mehta',
      rc_status: 'pending',
      insurance_expiry: daysFromNow(22),
      created_at: hoursAgo(120),
    };
    const v3 = {
      id: id(),
      vehicle_type: 'commercial',
      reg_number: 'KA01AG7712',
      make: 'Tata',
      model: 'Ace Gold',
      year: 2020,
      rc_number: 'RC-KA01-2020-33918',
      chassis_number: 'MAT445123KPG67890',
      engine_number: '275IDI0698765',
      owner_name: 'Apex Craft Logistics',
      rc_status: 'pending',
      insurance_expiry: daysFromNow(90),
      created_at: hoursAgo(72),
    };
    const v4 = {
      id: id(),
      vehicle_type: 'car',
      reg_number: 'DL08CAF3210',
      make: 'Maruti Suzuki',
      model: 'Swift ZXi+',
      year: 2023,
      rc_number: 'RC-DL08-2023-55201',
      chassis_number: 'MA3EJKD1S00812345',
      engine_number: 'K12MN4455123',
      owner_name: 'Vikram Joshi',
      rc_status: 'verified',
      insurance_expiry: daysFromNow(210),
      created_at: hoursAgo(240),
    };
    const v5 = {
      id: id(),
      vehicle_type: 'two_wheeler',
      reg_number: 'TN09BP8811',
      make: 'Royal Enfield',
      model: 'Classic 350',
      year: 2021,
      rc_number: 'RC-TN09-2021-19044',
      chassis_number: 'ME3U3S5C1MF098765',
      engine_number: 'U3S5C1MF112233',
      owner_name: 'Ananya Iyer',
      rc_status: 'verified',
      insurance_expiry: daysFromNow(64),
      created_at: hoursAgo(160),
    };
    vehicles.push(v1, v2, v3, v4, v5);

    // Parties & KYC Profiles
    parties.push(
      {
        id: id(),
        party_type: 'seller',
        full_name: 'Rohan Mehta',
        phone: '+91 98201 10220',
        email: 'rohan@crafttrack.local',
        city: 'Pune',
        state: 'Maharashtra',
        id_doc_type: 'PAN',
        id_doc_number: 'ABCDE1234F',
        id_doc_masked: 'XXXXXX234F',
        kyc_status: 'verified',
        created_at: hoursAgo(144),
      },
      {
        id: id(),
        party_type: 'buyer',
        full_name: 'Maya Patel',
        phone: '+91 98422 01001',
        email: 'customer@crafttrack.local',
        city: 'Coimbatore',
        state: 'Tamil Nadu',
        id_doc_type: 'Aadhaar',
        id_doc_number: '482199007654',
        id_doc_masked: 'XXXX-XXXX-7654',
        kyc_status: 'pending',
        created_at: hoursAgo(96),
      },
      {
        id: id(),
        party_type: 'seller',
        full_name: 'Vikram Joshi',
        phone: '+91 98111 45009',
        email: 'vikram.joshi@example.com',
        city: 'New Delhi',
        state: 'Delhi',
        id_doc_type: 'PAN',
        id_doc_number: 'BKVPJ7782K',
        id_doc_masked: 'XXXXXX782K',
        kyc_status: 'verified',
        created_at: hoursAgo(220),
      },
      {
        id: id(),
        party_type: 'buyer',
        full_name: 'Ananya Iyer',
        phone: '+91 97900 33112',
        email: 'ananya.iyer@example.com',
        city: 'Chennai',
        state: 'Tamil Nadu',
        id_doc_type: 'Driving Licence',
        id_doc_number: 'TN09-2021-0094512',
        id_doc_masked: 'TN09-XXXX-4512',
        kyc_status: 'verified',
        created_at: hoursAgo(110),
      },
      {
        id: id(),
        party_type: 'seller',
        full_name: 'Apex Craft Logistics',
        phone: '+91 80412 90880',
        email: 'fleet@apexcraft.example.com',
        city: 'Bengaluru',
        state: 'Karnataka',
        id_doc_type: 'GST / Corp PAN',
        id_doc_number: 'AABCA4412M',
        id_doc_masked: 'XXXXXX412M',
        kyc_status: 'pending',
        created_at: hoursAgo(70),
      },
    );

    // Transfer Cases spanning all pipeline stages
    const tc1 = {
      id: id(),
      application_id: `UCT-${seedYear}-40812`,
      vehicle_label: 'MH12AB9044 · Hyundai i20 Sportz',
      buyer_name: 'Maya Patel',
      seller_name: 'Rohan Mehta',
      rto_office: 'MH-12 Pune',
      transfer_type: 'ownership',
      assigned_agent_name: 'Devon Brooks',
      status: 'docs_verified',
      fee_amount: 2500,
      created_at: hoursAgo(48),
    };
    const tc2 = {
      id: id(),
      application_id: `UCT-${seedYear}-40905`,
      vehicle_label: 'TN37CX4521 · Honda Activa 6G',
      buyer_name: 'Ananya Iyer',
      seller_name: 'Maya Patel',
      rto_office: 'TN-37 Coimbatore North',
      transfer_type: 'ownership',
      assigned_agent_name: 'Kavya Nair',
      status: 'rto_processing',
      fee_amount: 1450,
      created_at: hoursAgo(84),
    };
    const tc3 = {
      id: id(),
      application_id: `UCT-${seedYear}-40730`,
      vehicle_label: 'DL08CAF3210 · Maruti Swift ZXi+',
      buyer_name: 'Rohan Mehta',
      seller_name: 'Vikram Joshi',
      rto_office: 'DL-08 Wazirpur',
      transfer_type: 'interstate_noc',
      assigned_agent_name: 'Devon Brooks',
      status: 'completed',
      fee_amount: 3200,
      created_at: hoursAgo(216),
    };
    const tc4 = {
      id: id(),
      application_id: `UCT-${seedYear}-41002`,
      vehicle_label: 'KA01AG7712 · Tata Ace Gold',
      buyer_name: 'Vikram Joshi',
      seller_name: 'Apex Craft Logistics',
      rto_office: 'KA-01 Koramangala',
      transfer_type: 'commercial_transfer',
      assigned_agent_name: 'Kavya Nair',
      status: 'initiated',
      fee_amount: 4800,
      created_at: hoursAgo(12),
    };
    transfers.push(tc1, tc2, tc3, tc4);

    // Lifecycle Timeline Events
    transferEvents.push(
      { id: id(), transfer_case_id: tc1.id, stage: 'initiated', actor_name: 'Devon Brooks', note: 'Case opened with Form 29 & 30 draft.', created_at: hoursAgo(48) },
      { id: id(), transfer_case_id: tc1.id, stage: 'docs_verified', actor_name: 'Devon Brooks', note: 'RC & Form 29/30 verified; awaiting buyer insurance renewal.', created_at: hoursAgo(4) },
      { id: id(), transfer_case_id: tc2.id, stage: 'initiated', actor_name: 'Kavya Nair', note: 'Two-wheeler ownership transfer created.', created_at: hoursAgo(84) },
      { id: id(), transfer_case_id: tc2.id, stage: 'docs_verified', actor_name: 'Kavya Nair', note: 'All KYC & RC scans matched via OCR.', created_at: hoursAgo(50) },
      { id: id(), transfer_case_id: tc2.id, stage: 'rto_submitted', actor_name: 'Kavya Nair', note: 'Submitted at Counter 2.', created_at: hoursAgo(28) },
      { id: id(), transfer_case_id: tc2.id, stage: 'rto_processing', actor_name: 'Kavya Nair', note: 'Smart card RC printing in progress.', created_at: hoursAgo(6) },
      { id: id(), transfer_case_id: tc3.id, stage: 'initiated', actor_name: 'Devon Brooks', note: 'Interstate transfer with Form 28 NOC.', created_at: hoursAgo(216) },
      { id: id(), transfer_case_id: tc3.id, stage: 'docs_verified', actor_name: 'Devon Brooks', note: 'NOC clearance confirmed.', created_at: hoursAgo(168) },
      { id: id(), transfer_case_id: tc3.id, stage: 'rto_submitted', actor_name: 'Devon Brooks', note: 'Counter 1 filing accepted.', created_at: hoursAgo(120) },
      { id: id(), transfer_case_id: tc3.id, stage: 'rto_processing', actor_name: 'Devon Brooks', note: 'Chassis & engine numbers approved.', created_at: hoursAgo(60) },
      { id: id(), transfer_case_id: tc3.id, stage: 'completed', actor_name: 'Praveen Admin', note: 'Transferred RC dispatched & archived.', created_at: hoursAgo(18) },
      { id: id(), transfer_case_id: tc4.id, stage: 'initiated', actor_name: 'Kavya Nair', note: 'Commercial vehicle transfer awaiting fitness cert.', created_at: hoursAgo(12) },
    );

    // Document Vault & OCR Status
    documents.push(
      {
        id: id(),
        title: 'RC Book — TN37CX4521',
        category: 'RC',
        file_name: 'TN37CX4521_RC.pdf',
        size_kb: 243,
        linked_app: tc2.application_id,
        status: 'verified',
        ocr_status: 'matched',
        ocr_summary: 'Plate TN37CX4521 · Engine JF50ET9876543 matched.',
        uploaded_at: hoursAgo(96),
      },
      {
        id: id(),
        title: 'Insurance Policy — MH12AB9044',
        category: 'Insurance',
        file_name: 'MH12AB9044_insurance.pdf',
        size_kb: 403,
        linked_app: tc1.application_id,
        status: 'flagged',
        ocr_status: 'mismatch_review',
        ocr_summary: 'Policy expires in 22 days; owner spelling "R. Mehta" needs review.',
        uploaded_at: hoursAgo(42),
      },
      {
        id: id(),
        title: 'Signed Form 29 & 30',
        category: 'Transfer Form',
        file_name: 'form_29_30_signed.pdf',
        size_kb: 507,
        linked_app: tc1.application_id,
        status: 'verified',
        ocr_status: 'matched',
        ocr_summary: 'Both seller and buyer signatures detected.',
        uploaded_at: hoursAgo(24),
      },
      {
        id: id(),
        title: 'Buyer Aadhaar KYC — Maya Patel',
        category: 'ID Proof',
        file_name: 'maya_aadhaar_masked.jpg',
        size_kb: 189,
        linked_app: tc1.application_id,
        status: 'pending',
        ocr_status: 'matched',
        ocr_summary: 'Masked ID verified; awaiting back-side address scan.',
        uploaded_at: hoursAgo(18),
      },
      {
        id: id(),
        title: 'Commercial Fitness Certificate',
        category: 'Permit / Fitness',
        file_name: 'KA01AG7712_fitness.pdf',
        size_kb: 318,
        linked_app: tc4.application_id,
        status: 'flagged',
        ocr_status: 'low_readability',
        ocr_summary: 'Scan glare detected near expiry date — re-upload recommended.',
        uploaded_at: hoursAgo(9),
      },
    );

    // RTO Appointments
    appointments.push(
      {
        id: id(),
        application_id: tc1.application_id,
        vehicle_label: tc1.vehicle_label,
        rto_office: 'MH-12 Pune',
        visit_date: daysFromNow(2),
        time_slot: '10:30 AM',
        counter: 'Counter 3 · Ownership Desk',
        reminder: '60 min before',
        status: 'scheduled',
      },
      {
        id: id(),
        application_id: tc2.application_id,
        vehicle_label: tc2.vehicle_label,
        rto_office: 'TN-37 Coimbatore North',
        visit_date: daysFromNow(1),
        time_slot: '02:00 PM',
        counter: 'Counter 2 · Smart Card Pickup',
        reminder: '120 min before',
        status: 'scheduled',
      },
      {
        id: id(),
        application_id: tc4.application_id,
        vehicle_label: tc4.vehicle_label,
        rto_office: 'KA-01 Koramangala',
        visit_date: daysFromNow(5),
        time_slot: '11:15 AM',
        counter: 'Counter 5 · Commercial Fitness',
        reminder: '1 day before',
        status: 'rescheduled',
      },
    );

    // Payments (Razorpay Test Mode)
    payments.push(
      {
        id: id(),
        order_id: 'order_demoRzp101',
        payment_id: 'pay_demoRzp101',
        receipt_number: `RCPT-${seedYear}-10421`,
        application_id: tc1.application_id,
        customer_name: 'Maya Patel',
        service_label: 'Ownership Transfer & RTO Filing',
        method: 'UPI',
        amount_inr: 2500,
        refunded_amount_inr: 0,
        status: 'paid',
        is_test_mode: true,
        created_at: hoursAgo(44),
      },
      {
        id: id(),
        order_id: 'order_demoRzp102',
        payment_id: 'pay_demoRzp102',
        receipt_number: `RCPT-${seedYear}-10422`,
        application_id: tc2.application_id,
        customer_name: 'Ananya Iyer',
        service_label: 'Two-Wheeler Transfer & Courier',
        method: 'Card',
        amount_inr: 1450,
        refunded_amount_inr: 300,
        status: 'partially_refunded',
        refund_id: 'rfnd_demoRzp102',
        is_test_mode: true,
        created_at: hoursAgo(78),
      },
      {
        id: id(),
        order_id: 'order_demoRzp103',
        payment_id: 'pay_demoRzp103',
        receipt_number: `RCPT-${seedYear}-10423`,
        application_id: tc3.application_id,
        customer_name: 'Rohan Mehta',
        service_label: 'Interstate NOC & Transfer Bundle',
        method: 'NetBanking',
        amount_inr: 3200,
        refunded_amount_inr: 0,
        status: 'paid',
        is_test_mode: true,
        created_at: hoursAgo(200),
      },
      {
        id: id(),
        order_id: 'order_demoRzp104',
        payment_id: '',
        receipt_number: `RCPT-${seedYear}-10424`,
        application_id: tc4.application_id,
        customer_name: 'Vikram Joshi',
        service_label: 'Commercial Transfer & Fitness Filing',
        method: 'UPI',
        amount_inr: 4800,
        refunded_amount_inr: 0,
        status: 'pending',
        is_test_mode: true,
        created_at: hoursAgo(10),
      },
    );

    // Multi-channel Notifications
    notifications.push(
      {
        id: id(),
        title: 'OCR Flag: Insurance Copy Needs Review',
        body: 'MH12AB9044 expires in 22 days and shows abbreviated owner name "R. Mehta".',
        category: 'documents',
        channels: ['in-app', 'push', 'email'],
        reference_id: tc1.application_id,
        is_read: false,
        created_at: hoursAgo(1),
      },
      {
        id: id(),
        title: 'Payment Confirmed (₹2,500)',
        body: `Receipt RCPT-${seedYear}-10421 issued via Razorpay (UPI Test Mode).`,
        category: 'payments',
        channels: ['in-app', 'sms', 'email'],
        reference_id: `RCPT-${seedYear}-10421`,
        is_read: false,
        created_at: hoursAgo(4),
      },
      {
        id: id(),
        title: 'Upcoming RTO Slot — TN-37 Coimbatore',
        body: 'Smart card pickup scheduled tomorrow at 02:00 PM (Counter 2).',
        category: 'appointments',
        channels: ['in-app', 'push', 'sms'],
        reference_id: tc2.application_id,
        is_read: false,
        created_at: hoursAgo(6),
      },
      {
        id: id(),
        title: 'Transfer Completed — DL08CAF3210',
        body: `${tc3.application_id} marked Completed. Transferred RC archived in Vault.`,
        category: 'status',
        channels: ['in-app', 'email'],
        reference_id: tc3.application_id,
        is_read: true,
        created_at: hoursAgo(18),
      },
    );

    // Support Tickets & Chat
    tickets.push(
      {
        id: id(),
        ticket_number: `TKT-${seedYear}-2041`,
        subject: 'Clarification on Form 28 NOC requirement',
        category: 'Documents',
        customer_name: 'Maya Patel',
        assigned_agent: 'Devon Brooks',
        status: 'in_progress',
        priority: 'normal',
        reference_id: tc1.application_id,
        created_at: hoursAgo(24),
      },
      {
        id: id(),
        ticket_number: `TKT-${seedYear}-2042`,
        subject: 'Re-upload clearer commercial fitness certificate',
        category: 'OCR Review',
        customer_name: 'Vikram Joshi',
        assigned_agent: 'Kavya Nair',
        status: 'open',
        priority: 'high',
        reference_id: tc4.application_id,
        created_at: hoursAgo(8),
      },
    );
    chatMessages.push(
      {
        id: id(),
        sender_name: 'Maya Patel',
        sender_role: 'customer',
        text: 'Hi Devon, I uploaded the signed Form 29 & 30. Is anything else needed before my MH-12 slot?',
        created_at: hoursAgo(5),
      },
      {
        id: id(),
        sender_name: 'Devon Brooks',
        sender_role: 'agent',
        text: 'Thanks Maya! Everything matches except the insurance policy expires in 22 days — please bring the renewed copy & original Aadhaar.',
        created_at: hoursAgo(4),
      },
      {
        id: id(),
        sender_name: 'Maya Patel',
        sender_role: 'customer',
        text: 'Got it, renewing insurance today and bringing originals to Counter 3.',
        created_at: hoursAgo(3),
      },
    );

    // Initial Audit Trail
    auditLogs.push(
      {
        id: id(),
        event_type: 'ocr_flag_raised',
        actor_name: 'System OCR',
        actor_role: 'system',
        target: 'MH12AB9044_insurance.pdf',
        detail: 'Abbreviated owner name & near-expiry insurance flagged for agent review',
        severity: 'warning',
        created_at: hoursAgo(2),
      },
      {
        id: id(),
        event_type: 'transfer_stage_updated',
        actor_name: 'Devon Brooks',
        actor_role: 'agent',
        target: tc1.application_id,
        detail: 'Advanced stage to docs_verified',
        severity: 'info',
        created_at: hoursAgo(4),
      },
      {
        id: id(),
        event_type: 'payment_verified',
        actor_name: 'Maya Patel',
        actor_role: 'customer',
        target: `RCPT-${seedYear}-10421`,
        detail: 'Verified Razorpay HMAC signature for INR 2,500',
        severity: 'info',
        created_at: hoursAgo(44),
      },
      {
        id: id(),
        event_type: 'refund_issued',
        actor_name: 'Praveen Admin',
        actor_role: 'admin',
        target: `RCPT-${seedYear}-10422`,
        detail: 'Partial refund INR 300 (pickup fee waived)',
        severity: 'warning',
        created_at: hoursAgo(52),
      },
      {
        id: id(),
        event_type: 'transfer_completed',
        actor_name: 'Praveen Admin',
        actor_role: 'admin',
        target: tc3.application_id,
        detail: 'DL08CAF3210 transfer completed and RC archived',
        severity: 'info',
        created_at: hoursAgo(18),
      },
    );
  }

  return {
    users,
    vehicles,
    parties,
    transfers,
    transferEvents,
    documents,
    appointments,
    payments,
    notifications,
    tickets,
    chatMessages,
    auditLogs,
    id,
    hashPassword,
    constantEq,
    signToken,
    verifyToken,
    recordAudit,
    allowRate,
  };
}

function sanitizeText(raw, max = 500) {
  return String(raw ?? '')
    .replace(/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/g, '')
    .replaceAll('<', '')
    .replaceAll('>', '')
    .trim()
    .slice(0, max);
}

function safeUser(u) {
  return {
    id: u.id,
    full_name: u.full_name,
    email: u.email,
    phone: u.phone,
    role: u.role,
    is_active: u.is_active,
    created_at: u.created_at,
  };
}

function sendJson(res, status, data) {
  const payload = JSON.stringify(data);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'X-Content-Type-Options': 'nosniff',
    'X-Frame-Options': 'DENY',
    'Access-Control-Allow-Origin': ALLOWED_ORIGIN,
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Access-Control-Allow-Methods': 'GET, POST, PATCH, DELETE, OPTIONS',
  });
  res.end(payload);
}

async function readBody(req) {
  return new Promise((resolve, reject) => {
    let size = 0;
    const chunks = [];
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY_BYTES) {
        reject(Object.assign(new Error('Payload too large'), { status: 413 }));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      if (chunks.length === 0) return resolve({});
      try {
        resolve(JSON.parse(Buffer.concat(chunks).toString('utf8')));
      } catch {
        reject(Object.assign(new Error('Invalid JSON payload'), { status: 400 }));
      }
    });
    req.on('error', reject);
  });
}

export function createAppServer(store = createStore()) {
  const server = http.createServer(async (req, res) => {
    if (req.method === 'OPTIONS') {
      return sendJson(res, 204, {});
    }

    const url = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);
    const path = url.pathname;
    const ip = req.socket.remoteAddress || 'local';

    if (!store.allowRate(`ip:${ip}`, 120, 60_000)) {
      return sendJson(res, 429, { error: 'Rate limit exceeded. Try again shortly.' });
    }

    const authHeader = req.headers.authorization || '';
    const bearer = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';
    const currentUser = bearer ? store.verifyToken(bearer) : null;

    const requireAuth = () => {
      if (!currentUser) {
        sendJson(res, 401, { error: 'Authentication required.' });
        return false;
      }
      return true;
    };

    const requireRoles = (allowed) => {
      if (!requireAuth()) return false;
      if (!allowed.includes(currentUser.role)) {
        store.recordAudit(
          'permission_denied',
          currentUser,
          path,
          `Role ${currentUser.role} denied access to ${req.method} ${path}`,
          'warning',
        );
        sendJson(res, 403, { error: 'Forbidden: insufficient role permissions.' });
        return false;
      }
      return true;
    };

    try {
      // Interactive Web Companion Preview
      if (req.method === 'GET' && (path === '/' || path === '/index.html')) {
        const html = fs.readFileSync(PREVIEW_HTML_PATH, 'utf8');
        res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
        res.end(html);
        return;
      }

      // Safe static hero asset serving
      const assetMatch = path.match(/^\/assets\/([a-zA-Z0-9_-]+\.(png|webp|jpg|jpeg))$/);
      if (req.method === 'GET' && assetMatch) {
        const fileName = assetMatch[1];
        const ext = assetMatch[2].toLowerCase();
        const filePath = `${ASSETS_DIR}${fileName.startsWith('/') ? '' : '/'}${fileName}`;
        if (fs.existsSync(filePath)) {
          const mime = ext === 'png' ? 'image/png' : ext === 'webp' ? 'image/webp' : 'image/jpeg';
          res.writeHead(200, { 'Content-Type': mime, 'Cache-Control': 'public, max-age=3600' });
          fs.createReadStream(filePath).pipe(res);
          return;
        }
        res.writeHead(404);
        res.end();
        return;
      }

      // Health
      if (req.method === 'GET' && path === '/api/health') {
        return sendJson(res, 200, {
          status: 'ok',
          service: 'used-craft-track-api',
          schemaVersion: 14,
          razorpayConfigured: Boolean(RAZORPAY_SECRET),
          timestamp: new Date().toISOString(),
        });
      }

      // Auth: Register (always creates customer role — no self-elevation)
      if (req.method === 'POST' && path === '/api/auth/register') {
        if (!store.allowRate(`reg:${ip}`, 10, 60_000)) {
          return sendJson(res, 429, { error: 'Too many registrations. Wait a minute.' });
        }
        const body = await readBody(req);
        const full_name = sanitizeText(body.full_name, 100);
        const email = sanitizeText(body.email, 160).toLowerCase();
        const password = String(body.password || '');
        if (!full_name || !email.includes('@') || password.length < 8) {
          return sendJson(res, 400, {
            error: 'Valid full_name, email, and password (min 8 chars) required.',
          });
        }
        if (store.users.some((u) => u.email === email)) {
          return sendJson(res, 409, { error: 'Email is already registered.' });
        }
        const salt = crypto.randomBytes(16).toString('base64url');
        const user = {
          id: `u_${store.id()}`,
          full_name,
          email,
          phone: sanitizeText(body.phone, 20),
          salt,
          password_hash: store.hashPassword(password, salt),
          role: 'customer',
          is_active: true,
          created_at: new Date().toISOString(),
        };
        store.users.push(user);
        store.recordAudit('auth_register', user, user.email, 'Registered as customer');
        return sendJson(res, 201, {
          token: store.signToken({ sub: user.id, role: user.role }),
          user: safeUser(user),
        });
      }

      // Auth: Login
      if (req.method === 'POST' && path === '/api/auth/login') {
        if (!store.allowRate(`login:${ip}`, 15, 60_000)) {
          return sendJson(res, 429, { error: 'Too many login attempts.' });
        }
        const body = await readBody(req);
        const email = sanitizeText(body.email, 160).toLowerCase();
        const password = String(body.password || '');
        const user = store.users.find((u) => u.email === email);
        if (!user || !store.constantEq(store.hashPassword(password, user.salt), user.password_hash)) {
          store.recordAudit('auth_failed', null, email, 'Invalid credentials', 'warning');
          return sendJson(res, 401, { error: 'Invalid email or password.' });
        }
        if (!user.is_active) {
          return sendJson(res, 403, { error: 'Account suspended.' });
        }
        store.recordAudit('auth_login', user, user.email, 'Signed in successfully');
        return sendJson(res, 200, {
          token: store.signToken({ sub: user.id, role: user.role }),
          user: safeUser(user),
        });
      }

      // Vehicles
      if (req.method === 'GET' && path === '/api/vehicles') {
        if (!requireAuth()) return;
        return sendJson(res, 200, { vehicles: store.vehicles });
      }
      if (req.method === 'POST' && path === '/api/vehicles') {
        if (!requireRoles(['agent', 'admin'])) return;
        const body = await readBody(req);
        const reg_number = sanitizeText(body.reg_number, 20).toUpperCase().replace(/\s+/g, '');
        if (!reg_number || reg_number.length < 5) {
          return sendJson(res, 400, { error: 'Valid reg_number required.' });
        }
        if (store.vehicles.some((v) => v.reg_number === reg_number)) {
          return sendJson(res, 409, { error: 'Vehicle plate already registered.' });
        }
        const vehicle = {
          id: store.id(),
          vehicle_type: ['two_wheeler', 'car', 'commercial'].includes(body.vehicle_type)
            ? body.vehicle_type
            : 'car',
          reg_number,
          make: sanitizeText(body.make, 60),
          model: sanitizeText(body.model, 60),
          year: Number(body.year) || new Date().getFullYear(),
          rc_number: sanitizeText(body.rc_number, 40).toUpperCase(),
          chassis_number: sanitizeText(body.chassis_number, 32).toUpperCase(),
          engine_number: sanitizeText(body.engine_number, 32).toUpperCase(),
          owner_name: sanitizeText(body.owner_name, 100),
          rc_status: 'pending',
          created_at: new Date().toISOString(),
        };
        store.vehicles.push(vehicle);
        store.recordAudit('vehicle_created', currentUser, reg_number, 'Vehicle registered');
        return sendJson(res, 201, { vehicle });
      }

      // Transfer cases + lifecycle transitions
      if (req.method === 'GET' && path === '/api/transfers') {
        if (!requireAuth()) return;
        return sendJson(res, 200, { transfers: store.transfers });
      }
      if (req.method === 'POST' && path === '/api/transfers') {
        if (!requireRoles(['agent', 'admin'])) return;
        const body = await readBody(req);
        const application_id =
          sanitizeText(body.application_id, 30).toUpperCase() ||
          `UCT-${new Date().getFullYear()}-${crypto.randomInt(10000, 99999)}`;
        if (store.transfers.some((t) => t.application_id === application_id)) {
          return sendJson(res, 409, { error: 'Application ID already exists.' });
        }
        const tc = {
          id: store.id(),
          application_id,
          vehicle_label: sanitizeText(body.vehicle_label, 120),
          buyer_name: sanitizeText(body.buyer_name, 100),
          seller_name: sanitizeText(body.seller_name, 100),
          rto_office: sanitizeText(body.rto_office, 100),
          transfer_type: sanitizeText(body.transfer_type, 40) || 'ownership',
          status: 'initiated',
          fee_amount: Number(body.fee_amount) || 0,
          created_at: new Date().toISOString(),
        };
        store.transfers.push(tc);
        store.transferEvents.push({
          id: store.id(),
          transfer_case_id: tc.id,
          stage: 'initiated',
          actor_name: currentUser.full_name,
          created_at: tc.created_at,
        });
        return sendJson(res, 201, { transfer: tc });
      }

      const stageMatch = path.match(/^\/api\/transfers\/(\d+)\/stage$/);
      if (req.method === 'PATCH' && stageMatch) {
        if (!requireRoles(['agent', 'admin'])) return;
        const tcId = Number(stageMatch[1]);
        const tc = store.transfers.find((t) => t.id === tcId);
        if (!tc) return sendJson(res, 404, { error: 'Transfer case not found.' });
        const body = await readBody(req);
        const valid = ['initiated', 'docs_verified', 'rto_submitted', 'rto_processing', 'completed', 'cancelled'];
        if (!valid.includes(body.status)) {
          return sendJson(res, 400, { error: 'Invalid stage status.' });
        }
        tc.status = body.status;
        store.transferEvents.push({
          id: store.id(),
          transfer_case_id: tc.id,
          stage: body.status,
          actor_name: currentUser.full_name,
          note: sanitizeText(body.note, 250),
          created_at: new Date().toISOString(),
        });
        return sendJson(res, 200, { transfer: tc });
      }

      // Overview KPIs (authenticated)
      if (req.method === 'GET' && path === '/api/overview') {
        if (!requireAuth()) return;
        const paidNet = store.payments
          .filter((p) => p.status === 'paid' || p.status === 'partially_refunded')
          .reduce((sum, p) => sum + (p.amount_inr - p.refunded_amount_inr), 0);
        return sendJson(res, 200, {
          vehicles: store.vehicles.length,
          transfers: store.transfers.length,
          activeTransfers: store.transfers.filter((t) => t.status !== 'completed' && t.status !== 'cancelled').length,
          completedTransfers: store.transfers.filter((t) => t.status === 'completed').length,
          pendingDocuments: store.documents.filter((d) => d.status !== 'verified').length,
          flaggedOcr: store.documents.filter((d) => d.ocr_status !== 'matched').length,
          upcomingAppointments: store.appointments.filter((a) => a.status !== 'cancelled').length,
          unreadAlerts: store.notifications.filter((n) => !n.is_read).length,
          netRevenueInr: paidNet,
        });
      }

      // Parties & KYC profiles
      if (req.method === 'GET' && path === '/api/parties') {
        if (!requireAuth()) return;
        return sendJson(res, 200, { parties: store.parties });
      }
      if (req.method === 'POST' && path === '/api/parties') {
        if (!requireRoles(['agent', 'admin'])) return;
        const body = await readBody(req);
        const full_name = sanitizeText(body.full_name, 100);
        const phone = sanitizeText(body.phone, 24);
        const idNum = sanitizeText(body.id_doc_number, 32).toUpperCase();
        if (!full_name || !phone || !idNum) {
          return sendJson(res, 400, { error: 'Name, phone, and ID number are required.' });
        }
        const masked = idNum.length > 4 ? `XXXX-XXXX-${idNum.slice(-4)}` : 'XXXX';
        const party = {
          id: store.id(),
          party_type: body.party_type === 'seller' ? 'seller' : 'buyer',
          full_name,
          phone,
          email: sanitizeText(body.email, 160),
          city: sanitizeText(body.city, 60) || 'Coimbatore',
          state: sanitizeText(body.state, 60) || 'Tamil Nadu',
          id_doc_type: sanitizeText(body.id_doc_type, 40) || 'Aadhaar',
          id_doc_number: idNum,
          id_doc_masked: masked,
          kyc_status: 'pending',
          created_at: new Date().toISOString(),
        };
        store.parties.unshift(party);
        store.recordAudit('party_created', currentUser, full_name, `Added ${party.party_type} KYC profile`);
        return sendJson(res, 201, { party });
      }

      // Document Vault metadata & OCR status
      if (req.method === 'GET' && path === '/api/documents') {
        if (!requireAuth()) return;
        return sendJson(res, 200, { documents: store.documents });
      }
      const verifyDocMatch = path.match(/^\/api\/documents\/(\d+)\/verify$/);
      if (req.method === 'PATCH' && verifyDocMatch) {
        if (!requireRoles(['agent', 'admin'])) return;
        const doc = store.documents.find((x) => x.id === Number(verifyDocMatch[1]));
        if (!doc) return sendJson(res, 404, { error: 'Document not found.' });
        const body = await readBody(req);
        const status = ['verified', 'flagged', 'pending'].includes(body.status) ? body.status : 'verified';
        doc.status = status;
        doc.ocr_status = status === 'verified' ? 'matched' : status === 'flagged' ? 'mismatch_review' : doc.ocr_status;
        store.recordAudit('document_reviewed', currentUser, doc.file_name, `Marked ${status}`);
        return sendJson(res, 200, { document: doc });
      }

      // RTO Appointments
      if (req.method === 'GET' && path === '/api/appointments') {
        if (!requireAuth()) return;
        return sendJson(res, 200, { appointments: store.appointments });
      }
      if (req.method === 'POST' && path === '/api/appointments') {
        if (!requireAuth()) return;
        const body = await readBody(req);
        const rto_office = sanitizeText(body.rto_office, 100);
        const visit_date = sanitizeText(body.visit_date, 20);
        const time_slot = sanitizeText(body.time_slot, 20) || '10:30 AM';
        if (!rto_office || !visit_date) {
          return sendJson(res, 400, { error: 'RTO office and visit date are required.' });
        }
        const appt = {
          id: store.id(),
          application_id: sanitizeText(body.application_id, 40) || 'GENERAL',
          vehicle_label: sanitizeText(body.vehicle_label, 120) || 'Pending Vehicle Assignment',
          rto_office,
          visit_date,
          time_slot,
          counter: 'Counter 2 · Transfer Desk',
          reminder: '60 min before',
          status: 'scheduled',
        };
        store.appointments.unshift(appt);
        store.recordAudit('appointment_booked', currentUser, rto_office, `${visit_date} at ${time_slot}`);
        return sendJson(res, 201, { appointment: appt });
      }
      const cancelApptMatch = path.match(/^\/api\/appointments\/(\d+)\/cancel$/);
      if (req.method === 'PATCH' && cancelApptMatch) {
        if (!requireAuth()) return;
        const appt = store.appointments.find((x) => x.id === Number(cancelApptMatch[1]));
        if (!appt) return sendJson(res, 404, { error: 'Appointment not found.' });
        appt.status = 'cancelled';
        store.recordAudit('appointment_cancelled', currentUser, appt.rto_office, `${appt.visit_date} ${appt.time_slot}`, 'warning');
        return sendJson(res, 200, { appointment: appt });
      }

      // Transfer events timeline
      const eventsMatch = path.match(/^\/api\/transfers\/(\d+)\/events$/);
      if (req.method === 'GET' && eventsMatch) {
        if (!requireAuth()) return;
        const tcId = Number(eventsMatch[1]);
        return sendJson(res, 200, {
          events: store.transferEvents.filter((e) => e.transfer_case_id === tcId),
        });
      }

      // Payments list
      if (req.method === 'GET' && path === '/api/payments') {
        if (!requireAuth()) return;
        return sendJson(res, 200, { payments: store.payments });
      }

      // Notifications
      if (req.method === 'GET' && path === '/api/notifications') {
        if (!requireAuth()) return;
        return sendJson(res, 200, { notifications: store.notifications });
      }
      if (req.method === 'PATCH' && path === '/api/notifications/read-all') {
        if (!requireAuth()) return;
        store.notifications.forEach((n) => { n.is_read = true; });
        return sendJson(res, 200, { ok: true });
      }
      const readNotifMatch = path.match(/^\/api\/notifications\/(\d+)\/read$/);
      if (req.method === 'PATCH' && readNotifMatch) {
        if (!requireAuth()) return;
        const n = store.notifications.find((x) => x.id === Number(readNotifMatch[1]));
        if (!n) return sendJson(res, 404, { error: 'Notification not found.' });
        n.is_read = true;
        return sendJson(res, 200, { notification: n });
      }

      // Support tickets & live chat
      if (req.method === 'GET' && path === '/api/support') {
        if (!requireAuth()) return;
        return sendJson(res, 200, { tickets: store.tickets, messages: store.chatMessages });
      }
      if (req.method === 'POST' && path === '/api/support/tickets') {
        if (!requireAuth()) return;
        const body = await readBody(req);
        const subject = sanitizeText(body.subject, 140);
        if (!subject) return sendJson(res, 400, { error: 'Ticket subject required.' });
        const ticket = {
          id: store.id(),
          ticket_number: `TKT-${new Date().getFullYear()}-${crypto.randomInt(2050, 9999)}`,
          subject,
          category: sanitizeText(body.category, 40) || 'General',
          customer_name: currentUser.full_name,
          assigned_agent: 'Devon Brooks',
          status: 'open',
          priority: body.priority === 'high' ? 'high' : 'normal',
          reference_id: sanitizeText(body.reference_id, 40) || 'GENERAL',
          created_at: new Date().toISOString(),
        };
        store.tickets.unshift(ticket);
        return sendJson(res, 201, { ticket });
      }
      if (req.method === 'POST' && path === '/api/support/messages') {
        if (!requireAuth()) return;
        const body = await readBody(req);
        const text = sanitizeText(body.text, 500);
        if (!text) return sendJson(res, 400, { error: 'Message text required.' });
        const msg = {
          id: store.id(),
          sender_name: currentUser.full_name,
          sender_role: currentUser.role,
          text,
          created_at: new Date().toISOString(),
        };
        store.chatMessages.push(msg);
        return sendJson(res, 201, { message: msg });
      }

      // Payments: Create Order
      if (req.method === 'POST' && path === '/api/payments/orders') {
        if (!requireAuth()) return;
        const body = await readBody(req);
        const amount = Number(body.amount_inr);
        if (!Number.isFinite(amount) || amount <= 0 || amount > 10_000_000) {
          return sendJson(res, 400, { error: 'Invalid payment amount.' });
        }
        const txn = {
          id: store.id(),
          order_id: `order_${crypto.randomBytes(7).toString('hex')}`,
          payment_id: '',
          receipt_number: `RCPT-${new Date().getFullYear()}-${crypto.randomInt(10000, 99999)}`,
          application_id: sanitizeText(body.application_id, 40) || 'DIRECT',
          customer_name: currentUser.full_name,
          amount_inr: amount,
          refunded_amount_inr: 0,
          status: 'pending',
          is_test_mode: !RAZORPAY_SECRET,
          created_at: new Date().toISOString(),
        };
        store.payments.push(txn);
        return sendJson(res, 201, { order: txn });
      }

      // Payments: Verify Signature (HMAC-SHA256)
      if (req.method === 'POST' && path === '/api/payments/verify') {
        if (!requireAuth()) return;
        const body = await readBody(req);
        const txn = store.payments.find((p) => p.order_id === body.order_id);
        if (!txn) return sendJson(res, 404, { error: 'Order not found.' });
        const payment_id = sanitizeText(body.payment_id, 60);
        const signature = String(body.signature || '');
        const secret = RAZORPAY_SECRET || 'test_mode_ephemeral_verify';
        const expected = crypto
          .createHmac('sha256', secret)
          .update(`${txn.order_id}|${payment_id}`)
          .digest('hex');
        if (!store.constantEq(signature, expected)) {
          store.recordAudit('payment_sig_failed', currentUser, txn.order_id, 'Invalid signature', 'critical');
          return sendJson(res, 400, { error: 'Payment signature verification failed.' });
        }
        txn.payment_id = payment_id;
        txn.status = 'paid';
        store.recordAudit('payment_verified', currentUser, txn.receipt_number, `Paid INR ${txn.amount_inr}`);
        return sendJson(res, 200, { payment: txn });
      }

      // Payments: Refund (Admin only)
      const refundMatch = path.match(/^\/api\/payments\/(\d+)\/refund$/);
      if (req.method === 'POST' && refundMatch) {
        if (!requireRoles(['admin'])) return;
        const txn = store.payments.find((p) => p.id === Number(refundMatch[1]));
        if (!txn) return sendJson(res, 404, { error: 'Payment not found.' });
        const body = await readBody(req);
        const refundAmt = Number(body.amount_inr);
        const remaining = txn.amount_inr - txn.refunded_amount_inr;
        if (txn.status !== 'paid' && txn.status !== 'partially_refunded') {
          return sendJson(res, 400, { error: 'Transaction is not refundable.' });
        }
        if (!Number.isFinite(refundAmt) || refundAmt <= 0 || refundAmt > remaining) {
          return sendJson(res, 400, { error: `Refund must be between 1 and ${remaining}.` });
        }
        txn.refunded_amount_inr += refundAmt;
        txn.status = txn.refunded_amount_inr >= txn.amount_inr ? 'refunded' : 'partially_refunded';
        txn.refund_id = `rfnd_${crypto.randomBytes(7).toString('hex')}`;
        store.recordAudit('refund_issued', currentUser, txn.receipt_number, `Refunded INR ${refundAmt}`, 'warning');
        return sendJson(res, 200, { payment: txn });
      }

      // Admin: Users & Role Updates
      if (req.method === 'GET' && path === '/api/admin/users') {
        if (!requireRoles(['admin'])) return;
        return sendJson(res, 200, { users: store.users.map(safeUser) });
      }

      // Admin: Audit Logs
      if (req.method === 'GET' && path === '/api/audit-logs') {
        if (!requireRoles(['admin'])) return;
        return sendJson(res, 200, { audit_logs: store.auditLogs });
      }

      return sendJson(res, 404, { error: 'Endpoint not found.' });
    } catch (err) {
      return sendJson(res, err.status || 500, {
        error: err.message || 'Internal server error.',
      });
    }
  });

  return server;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  createAppServer().listen(PORT, () => {
    console.log(`Used Craft Track API listening on http://localhost:${PORT}`);
  });
}

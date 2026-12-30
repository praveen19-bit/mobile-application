import http from 'node:http';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PREVIEW_HTML = fs.readFileSync(path.join(__dirname, 'preview.html'), 'utf8');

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
  const payments = [];
  const auditLogs = [];
  const rateHits = new Map();
  let nextId = 1;
  const id = () => nextId++;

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

  return {
    users,
    vehicles,
    parties,
    transfers,
    transferEvents,
    payments,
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
        res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
        res.end(PREVIEW_HTML);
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

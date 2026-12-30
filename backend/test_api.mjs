import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import test from 'node:test';
import { createAppServer, createStore } from './server.js';

async function startTestServer() {
  const store = createStore();
  const server = createAppServer(store);
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address();
  const baseUrl = `http://127.0.0.1:${port}`;
  return { server, store, baseUrl };
}

async function req(baseUrl, path, { method = 'GET', token, body } = {}) {
  const res = await fetch(`${baseUrl}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  return { status: res.status, data: await res.json() };
}

test('full E2E workflows, RBAC permissions, Razorpay HMAC verification, refunds & errors', async () => {
  const { server, baseUrl } = await startTestServer();
  try {
    // 1. Health check
    const health = await req(baseUrl, '/api/health');
    assert.equal(health.status, 200);
    assert.equal(health.data.schemaVersion, 14);

    // 2. Unauthenticated request rejected (401)
    const noAuth = await req(baseUrl, '/api/vehicles');
    assert.equal(noAuth.status, 401);

    // 3. Public registration always assigns Customer role (no self-elevation)
    const reg = await req(baseUrl, '/api/auth/register', {
      method: 'POST',
      body: {
        full_name: 'Test Customer',
        email: 'cust_e2e@example.com',
        password: 'StrongPassword#1',
        role: 'admin', // attempted privilege escalation ignored!
      },
    });
    assert.equal(reg.status, 201);
    assert.equal(reg.data.user.role, 'customer');
    const customerToken = reg.data.token;

    // 4. Customer blocked from Agent/Admin routes (403)
    const custVehicle = await req(baseUrl, '/api/vehicles', {
      method: 'POST',
      token: customerToken,
      body: { reg_number: 'TN01AA1111' },
    });
    assert.equal(custVehicle.status, 403);
    const custAudit = await req(baseUrl, '/api/audit-logs', { token: customerToken });
    assert.equal(custAudit.status, 403);

    // 5. Agent login & workflow (register vehicle + create case + advance stage)
    const agentLogin = await req(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { email: 'agent@crafttrack.local', password: 'CraftDemo@123' },
    });
    assert.equal(agentLogin.status, 200);
    const agentToken = agentLogin.data.token;

    const veh = await req(baseUrl, '/api/vehicles', {
      method: 'POST',
      token: agentToken,
      body: {
        vehicle_type: 'car',
        reg_number: 'tn37cx9999',
        make: 'Hyundai',
        model: 'i20',
        year: 2023,
        rc_number: 'RC-9999',
        chassis_number: 'VIN999999',
        engine_number: 'ENG999999',
        owner_name: 'Maya Patel',
      },
    });
    assert.equal(veh.status, 201);
    assert.equal(veh.data.vehicle.reg_number, 'TN37CX9999');

    // Duplicate plate rejected (409)
    const dupVeh = await req(baseUrl, '/api/vehicles', {
      method: 'POST',
      token: agentToken,
      body: { reg_number: 'TN37CX9999' },
    });
    assert.equal(dupVeh.status, 409);

    const tc = await req(baseUrl, '/api/transfers', {
      method: 'POST',
      token: agentToken,
      body: {
        application_id: 'UCT-2026-88888',
        vehicle_label: 'TN37CX9999 · Hyundai i20',
        buyer_name: 'Test Customer',
        seller_name: 'Maya Patel',
        rto_office: 'TN-37 Coimbatore North',
        transfer_type: 'ownership',
        fee_amount: 2500,
      },
    });
    assert.equal(tc.status, 201);

    const stage = await req(baseUrl, `/api/transfers/${tc.data.transfer.id}/stage`, {
      method: 'PATCH',
      token: agentToken,
      body: { status: 'rto_processing', note: 'Counter 4' },
    });
    assert.equal(stage.status, 200);
    assert.equal(stage.data.transfer.status, 'rto_processing');

    // 6. Payment Order + Bad Signature Rejected (400) + Valid HMAC Verified (200)
    const order = await req(baseUrl, '/api/payments/orders', {
      method: 'POST',
      token: customerToken,
      body: { application_id: 'UCT-2026-88888', amount_inr: 2500 },
    });
    assert.equal(order.status, 201);

    const badSig = await req(baseUrl, '/api/payments/verify', {
      method: 'POST',
      token: customerToken,
      body: {
        order_id: order.data.order.order_id,
        payment_id: 'pay_test123',
        signature: 'tampered_sig',
      },
    });
    assert.equal(badSig.status, 400);

    const goodSigValue = crypto
      .createHmac('sha256', 'test_mode_ephemeral_verify')
      .update(`${order.data.order.order_id}|pay_test123`)
      .digest('hex');
    const verified = await req(baseUrl, '/api/payments/verify', {
      method: 'POST',
      token: customerToken,
      body: {
        order_id: order.data.order.order_id,
        payment_id: 'pay_test123',
        signature: goodSigValue,
      },
    });
    assert.equal(verified.status, 200);
    assert.equal(verified.data.payment.status, 'paid');

    // 7. Agent blocked from Admin-only refund (403)
    const agentRefund = await req(baseUrl, `/api/payments/${order.data.order.id}/refund`, {
      method: 'POST',
      token: agentToken,
      body: { amount_inr: 500 },
    });
    assert.equal(agentRefund.status, 403);

    // 8. Admin refund (partial + over-refund rejection + audit logs)
    const adminLogin = await req(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { email: 'admin@crafttrack.local', password: 'CraftDemo@123' },
    });
    assert.equal(adminLogin.status, 200);
    const adminToken = adminLogin.data.token;

    const partial = await req(baseUrl, `/api/payments/${order.data.order.id}/refund`, {
      method: 'POST',
      token: adminToken,
      body: { amount_inr: 500 },
    });
    assert.equal(partial.status, 200);
    assert.equal(partial.data.payment.status, 'partially_refunded');

    const overRefund = await req(baseUrl, `/api/payments/${order.data.order.id}/refund`, {
      method: 'POST',
      token: adminToken,
      body: { amount_inr: 5000 },
    });
    assert.equal(overRefund.status, 400);

    const audits = await req(baseUrl, '/api/audit-logs', { token: adminToken });
    assert.equal(audits.status, 200);
    assert.ok(audits.data.audit_logs.some((a) => a.event_type === 'payment_sig_failed'));
    assert.ok(audits.data.audit_logs.some((a) => a.event_type === 'permission_denied'));
    assert.ok(audits.data.audit_logs.some((a) => a.event_type === 'refund_issued'));
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
});

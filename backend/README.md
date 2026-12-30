# Used Craft Track — Backend API & PostgreSQL Schema

Zero-dependency Node.js REST API (`server.js`) paired with the complete Neon / PostgreSQL schema (`schema.sql`).

## Run & Test

```powershell
cd backend
npm test       # Runs live HTTP E2E integration tests (auth, RBAC, workflows, Razorpay HMAC, refunds, errors)
npm start      # Starts API at http://localhost:8787
```

## Connect Neon PostgreSQL

1. Copy `.env.example` to `.env` and fill `DATABASE_URL`, `TOKEN_SECRET`, `RAZORPAY_KEY_ID`, and `RAZORPAY_KEY_SECRET` (never commit `.env`).
2. Apply the schema:
   ```powershell
   psql "$DATABASE_URL" -f schema.sql
   ```

## Flutter Frontend Connection

Use `BackendApiClient` from `Source-Code/lib/services/backend_api_client.dart`:
- Android Emulator: `BackendApiClient(baseUrl: 'http://10.0.2.2:8787')`
- Web / Desktop local: `BackendApiClient(baseUrl: 'http://localhost:8787')`

## Endpoints

- `GET /api/health`
- `POST /api/auth/register` (always assigns `customer` role)
- `POST /api/auth/login`
- `GET/POST /api/vehicles` (`POST`: Agent/Admin only)
- `GET/POST /api/transfers` (`POST`: Agent/Admin only)
- `PATCH /api/transfers/:id/stage` (Agent/Admin only)
- `POST /api/payments/orders`
- `POST /api/payments/verify` (HMAC-SHA256 signature check)
- `POST /api/payments/:id/refund` (Admin only, capped to refundable balance)
- `GET /api/admin/users` (Admin only)
- `GET /api/audit-logs` (Admin only)

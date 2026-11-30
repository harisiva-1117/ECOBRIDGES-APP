# National E-Waste Management & Formalization Platform (DPI)

An enterprise-grade Digital Public Infrastructure (DPI) connecting Citizens, Informal Waste Aggregators, Field Collectors, CPCB Authorized Recyclers, and Government Regulators in accordance with India's **E-Waste (Management) Rules 2022**.

---

## 1. Project Purpose

India generates over 1.7 million tonnes of e-waste annually, with 90%+ handled by the informal sector. This platform addresses:
- **Price Opacity**: AI dynamic scrap price intelligence benchmarks commodity recovery rates.
- **Occupational Health & Safety**: Contextual vernacular guidance alerts workers to hazardous handling (e.g. CRT implosions, Li-ion thermal runaway).
- **CPCB Regulatory Compliance**: End-to-end chain of custody with Form 6 digital manifests and auditable EPR credit generation.
- **Incentive Alignment**: Formal recycler premiums increase net profit margins for informal collectors and scrap aggregators by 15–25%.

---

## 2. Master System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    REACT.JS CLIENT (PWA)                    │
│    - Citizen Portal       - Aggregator Command Hub          │
│    - Collector Field App  - Recycler B2B Console            │
│    - Government Admin Real-time Command Center              │
└──────────────────────────────┬──────────────────────────────┘
                               │ REST (HTTPS) / WebSocket
                               ▼
┌─────────────────────────────────────────────────────────────┐
│                       NESTJS GATEWAY                        │
│    - Role-Based Access Control (RBAC) & Supabase JWT Auth   │
│    - Material Lot Lifecycle Finite State Machine            │
│    - Smart Collector Dispatch & Recycler Match Router       │
│    - Double-Entry Ledger & Form 6 Manifest Generator        │
└──────────────┬──────────────────────────────┬───────────────┘
               │                              │
               ▼                              ▼
┌──────────────────────────────┐ ┌────────────────────────────┐
│      SUPABASE PLATFORM       │ │   PYTHON FASTAPI AI ENGINE  │
│  - PostgreSQL 15+ & PostGIS  │ │  - YOLOv8 Vision Classifier│
│  - Supabase Auth (Phone OTP) │ │  - Dynamic Price Regressor │
│  - 5 Secure Storage Buckets  │ │  - Multi-Criteria Matcher  │
│  - Realtime WebSocket Stream │ │  - Anomaly Outlier Engine  │
└──────────────────────────────┘ └────────────────────────────┘
```

---

## 3. Directory Structure

```
sih-229/
├── frontend/             # React 18 + Vite + TypeScript PWA
│   ├── src/
│   │   ├── app/          # App providers & entry
│   │   ├── components/   # Common buttons, badges, modals
│   │   ├── layouts/      # AuthLayout & RoleLayout
│   │   ├── pages/        # Auth & Role-based dashboards
│   │   ├── routes/       # Protected RBAC routing
│   │   ├── services/     # Axios client & health check
│   │   ├── store/        # Zustand session & role store
│   │   ├── i18n/         # English, Hindi, Marathi catalogs
│   │   └── types/        # TypeScript interfaces
│   ├── package.json
│   └── vite.config.ts
│
├── backend/              # NestJS Modular Backend
│   ├── src/
│   │   ├── common/       # Guards, Decorators, Interceptors, Errors
│   │   ├── config/       # Supabase service & environment
│   │   ├── health/       # Health controller & dependency probes
│   │   ├── audit/        # Non-repudiation audit logger
│   │   ├── auth/         # Token verification & profile sync
│   │   ├── lots/         # Lot creation & state transitions
│   │   ├── ai/           # Bridge to Python microservice
│   │   ├── admin/        # Government command center endpoints
│   │   ├── aggregators/  # Scrap godown consolidation
│   │   ├── collectors/   # Field job queue & verification
│   │   └── main.ts       # Helmet, CORS, Swagger, Prefix
│   ├── package.json
│   └── tsconfig.json
│
├── ai-service/           # Python 3.11+ FastAPI Microservice
│   ├── app/
│   │   ├── api/          # Endpoints for classification, pricing, anomalies
│   │   ├── schemas/      # Pydantic request/response schemas
│   │   ├── services/     # AI Inference & algorithm implementations
│   │   └── main.py       # FastAPI application bootstrap
│   └── requirements.txt
│
├── supabase/             # Database Schemas & Migrations
│   ├── migrations/
│   │   ├── 01_core_schema.sql             # 24 normalized tables + PostGIS
│   │   ├── 02_auth_and_roles_triggers.sql # Auth user sync & role helpers
│   │   ├── 03_storage_buckets_and_policies.sql # 5 storage buckets
│   │   ├── 04_row_level_security.sql      # RLS security rules
│   │   └── 05_seed_data.sql               # Taxonomy & multilingual safety
│   └── supabase_setup.sql                 # Master copy-paste script for SQL editor
│
└── docs/                 # Architecture, API & CPCB specifications
```

---

## 4. Prerequisites

- **Node.js**: v18+ (tested on Node v24.13.1)
- **npm**: v9+ (tested on npm 11.8.0)
- **Python**: v3.10+ (tested on Python 3.14.3)
- **Supabase Project**: Free tier or self-hosted Supabase instance

---

## 5. Environment Configuration

### Frontend (`frontend/.env`)
```env
VITE_SUPABASE_URL=https://your-project-id.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=your-supabase-publishable-key
VITE_SUPABASE_ANON_KEY=your-supabase-publishable-key
VITE_API_URL=http://localhost:5000/api/v1
```

### Backend (`backend/.env`)
```env
PORT=5000
NODE_ENV=production
API_PREFIX=api/v1
FRONTEND_URL=http://localhost:5173
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_PUBLISHABLE_KEY=your-supabase-publishable-key
SUPABASE_ANON_KEY=your-supabase-publishable-key
SUPABASE_SERVICE_ROLE_KEY=your-supabase-secret-key
SUPABASE_SECRET_KEY=your-supabase-secret-key
SUPABASE_JWKS_URL=https://your-project-id.supabase.co/auth/v1/.well-known/jwks.json
DATABASE_URL=postgresql://postgres:your-db-password@db.your-project-id.supabase.co:5432/postgres
AI_SERVICE_URL=http://localhost:8000
ALLOW_DEV_MOCK_AUTH=false
```

`DATABASE_URL` is only needed for the SQL migration scripts. The running API uses the Supabase service-role key.

### AI Microservice (`ai-service/.env`)
```env
PORT=8000
HOST=0.0.0.0
ENVIRONMENT=production
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your-supabase-secret-key
```

---

## 6. How to Run Services

### A. Run Python FastAPI Microservice
```bash
cd ai-service
# Activate virtual environment
# Windows:
.\venv\Scripts\activate
# macOS/Linux:
source venv/bin/activate

uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```
*Health endpoint:* `http://localhost:8000/health`  
*Swagger docs:* `http://localhost:8000/docs`

---

### B. Run NestJS API Gateway
```bash
cd backend
npm run start:dev
```
*Health endpoint:* `http://localhost:5000/api/v1/health`  
*Swagger docs:* `http://localhost:5000/api/docs`

---

### C. Run React.js Frontend
```bash
cd frontend
npm run dev
```
*Web Application:* `http://localhost:5173`

---

## 7. Supabase Database Setup

The canonical fresh-install script is **`supabase/bootstrap.sql`**. It combines the core schema, compatibility schema, and migrations 02–14 in the correct order.

1. Open your Supabase Project Dashboard.
2. Go to the **SQL Editor**.
3. Paste the full contents of `supabase/bootstrap.sql`.
4. Click **Run**.
5. Verify locally with `npm --prefix backend run verify:supabase`.

Do **not** use `supabase_setup.sql`, `full_migration.sql`, or `combined_complete_setup.sql` for a fresh install — they are outdated snapshots. If you need a database connection string for the migration scripts, you can apply them with `npm --prefix backend run migrate:supabase` after setting `DATABASE_URL`.

All domain data, lot drafts, and offline collector operations are stored in Supabase. Browser storage is only a short-lived cache.

---

## 8. Role-Based Access Control (RBAC) Test Accounts

You can test any role directly via the one-click quick login buttons on the `/login` screen or using the **Active Role** dropdown in the top navigation bar:

| Role | Responsibility | Default Route |
| :--- | :--- | :--- |
| `USER` | Citizen disposing waste, requesting AI appraisal | `/user/dashboard` |
| `INFORMAL_AGGREGATOR` | Scrap godown consolidation, margins & dispatch | `/aggregator/dashboard` |
| `COLLECTION_COLLECTOR` | Field agent weighing on scale, GPS proof & payout | `/collector/dashboard` |
| `AUTHORIZED_RECYCLER` | CPCB licensed dismantler, Form 6 & EPR credits | `/recycler/dashboard` |
| `GOVERNMENT_ADMIN` | CPCB/SPCB Command Center, macro KPIs & anomalies | `/admin/dashboard` |

---

## 9. Launch Checklist

1. Set `NODE_ENV=production` and `ALLOW_DEV_MOCK_AUTH=false` in `backend/.env`.
2. Apply `supabase/bootstrap.sql` in the Supabase SQL Editor, then run `npm --prefix backend run verify:supabase`.
3. Run `npm --prefix frontend run typecheck` and `npm --prefix backend run typecheck`.
4. Build with `npm --prefix frontend run build` and `npm --prefix backend run build`.
5. Start all three services, or run `docker compose up --build` from the repository root.
6. Open `http://localhost:8080` (Docker) or `http://localhost:5173` (Vite dev).
7. Confirm `/api/v1/health` reports Supabase as connected.
8. Sign in with a real Supabase account and create one lot; confirm the row appears in the `material_lots` table.

Never commit `.env` files. The service-role key must exist only in backend/AI runtime secrets.

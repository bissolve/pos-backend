# POS System — Backend API

A production-ready, multi-tenant Point of Sale backend built with NestJS, PostgreSQL, Redis, and WebSockets. Designed to power restaurant franchises with multiple branches, supporting dine-in, takeaway, delivery, and third-party platform integrations such as Talabat.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | NestJS (TypeScript) |
| Database | PostgreSQL 15 via TypeORM |
| Cache / Pub-Sub | Redis 7 |
| Real-time | Socket.IO (WebSockets) |
| Auth | JWT + Argon2 password hashing |
| API Docs | Swagger / OpenAPI |
| Containerisation | Docker + Docker Compose |
| Rate Limiting | @nestjs/throttler (100 req / 60 s) |

---

## Quick Start

### 1. Copy environment file and set credentials

```bash
cp .env.example .env
# Open .env and fill in DB_PASSWORD, JWT_SECRET, etc.
```

### 2. Start PostgreSQL and Redis with Docker

```bash
docker-compose up -d
```

### 3. Install dependencies

```bash
npm install
```

### 4. Start the development server

```bash
npm run start:dev
```

The API is available at **http://localhost:3000/api/v1**

Swagger UI is available at **http://localhost:3000/api/docs**

---

## Webhook API

The webhook module allows external systems and the Flutter POS app to push orders directly into the backend.

### Generic POS Webhook

**POST** `/api/v1/webhooks/pos`

Accepts orders from the Flutter offline app, automation tools, or any integration that speaks JSON.

```json
{
  "branchId": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "channel": "car_delivery",
  "customerName": "Ahmed Al Mansoori",
  "customerPhone": "+971501234567",
  "notes": "Extra sauce, no onions",
  "items": [
    {
      "productId": "prod-uuid-here",
      "name": "Shawarma Plate",
      "quantity": 2,
      "unitPrice": 28.00,
      "modifiers": []
    },
    {
      "productId": "drink-uuid-here",
      "name": "Pepsi Can",
      "quantity": 2,
      "unitPrice": 5.00
    }
  ]
}
```

### Talabat Integration Webhook

**POST** `/api/v1/webhooks/talabat`

Accepts the Talabat order notification payload. Orders are automatically created with `channel: talabat` and broadcast to the Kitchen Display System.

---

## WebSocket Events

Connect to the orders namespace and join a branch room to receive live order updates.

**Namespace:** `ws://localhost:3000/orders`

### Join a branch room

```js
socket.emit('joinBranch', { branchId: 'your-branch-uuid' });
```

### Events to listen for

| Event | Payload | Description |
|---|---|---|
| `newOrder` | `{ order }` | A new order has been placed |
| `orderStatusChanged` | `{ orderId, status }` | Order status updated (e.g. preparing, ready) |
| `tableStatusChanged` | `{ tableId, status }` | Restaurant table status changed |
| `inventoryAlert` | `{ itemId, name, currentStock }` | Stock has fallen below the reorder threshold |

---

## Flutter Offline Sync

The sync module lets the Flutter POS app operate completely offline and push batched data when connectivity is restored.

### Push offline orders

**POST** `/api/v1/sync/push`

```json
{
  "branchId": "branch-uuid",
  "orders": [ /* array of CreateOrderDto objects */ ]
}
```

### Pull latest data since a timestamp

**GET** `/api/v1/sync/pull?branchId=<uuid>&since=<ISO_TIMESTAMP>`

```
GET /api/v1/sync/pull?branchId=abc123&since=2025-01-01T00:00:00.000Z
```

Returns updated products, tables, and any orders modified since the given timestamp — allowing the Flutter app to stay in sync after reconnecting.

---

## Docker Production Deployment

Build and run the entire stack (API + PostgreSQL + Redis) with a single command:

```bash
docker-compose up --build
```

The production image uses a multi-stage Dockerfile, compiles TypeScript to JavaScript, and runs on Node 20 Alpine for a minimal footprint.

---

## Environment Variables

| Variable | Default | Description |
|---|---|---|
| `NODE_ENV` | `development` | Set to `production` for prod build |
| `PORT` | `3000` | HTTP port the API listens on |
| `DB_HOST` | `localhost` | PostgreSQL host |
| `DB_PORT` | `5432` | PostgreSQL port |
| `DB_USERNAME` | `postgres` | PostgreSQL user |
| `DB_PASSWORD` | `postgres` | PostgreSQL password |
| `DB_NAME` | `pos_db` | PostgreSQL database name |
| `DB_SSL` | `false` | Set to `true` for SSL connections |
| `REDIS_HOST` | `localhost` | Redis host |
| `REDIS_PORT` | `6379` | Redis port |
| `JWT_SECRET` | — | Secret key for signing JWT tokens (required) |
| `JWT_EXPIRES_IN` | `7d` | JWT token expiry duration |
| `THROTTLE_TTL` | `60000` | Rate limit window in milliseconds |
| `THROTTLE_LIMIT` | `100` | Max requests per window per IP |

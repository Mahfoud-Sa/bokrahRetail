# Store Catalog Sync API Contract (Proposed)

Status: **Planned** — not yet implemented on the backend (`https://jeetk-api.runasp.net`).
Until these endpoints are live, the Flutter client defaults to local mock sync (`--dart-define=USE_MOCK_SYNC=true`). Opt in to the HTTP client with:

```powershell
flutter run -d windows --dart-define=USE_MOCK_SYNC=false
```

## Authentication & Common Headers

Every request sent by `AuthenticatedHttpClient` includes:

| Header | Required | Description |
| --- | --- | --- |
| `Authorization` | Yes | `Bearer <JWT_ACCESS_TOKEN>` |
| `X-Store-Id` | Yes | Active tenant Store ID (must match `{storeId}` route param) |
| `Idempotency-Key` | On mutations | Unique key per outbox operation (safe retries without duplicates) |
| `Content-Type` | On JSON bodies | `application/json` |

## Supported Resource Wire Names

Dependency order (parents synced before children):

1. `departments`
2. `categories`
3. `companies`
4. `units`
5. `items`
6. `barcodes`
7. `barcode_links`

## Endpoints

### 1. Incremental Pull

`GET /api/stores/{storeId}/sync/pull?since=<ISO-8601-UTC>`

- Omit `since` for a full initial snapshot.
- Include `deleted: true` (or `isDeleted: true`) tombstones for records removed on the server since `since`.

**Response (`200 OK`)**

```json
{
  "serverTimestamp": "2026-12-27T15:00:00Z",
  "departments": [{ "id": 1, "name": "Electronics" }],
  "categories": [{ "id": 2, "name": "Phones", "parentId": null }],
  "companies": [{ "id": 3, "name": "Acme", "arabicName": "أكمي", "englishName": "Acme" }],
  "units": [{ "id": 4, "name": "Piece", "itemId": 10 }],
  "items": [
    { "id": 10, "name": "Phone X", "departmentId": 1, "categoryId": 2 },
    { "id": 11, "deleted": true }
  ],
  "barcodes": [{ "id": 20, "code": "6280000000001" }],
  "barcode_links": [{ "itemId": 10, "barcodeId": 20 }]
}
```

### 2. Push Mutations (Outbox)

| Operation | Method & Path | Behavior |
| --- | --- | --- |
| Create | `POST /api/stores/{storeId}/{resource}` | Returns canonical record including server-assigned `id`. Repeated requests with the same `Idempotency-Key` must return the original result without creating a duplicate. |
| Update | `PUT /api/stores/{storeId}/{resource}/{id}` | Updates record and returns canonical JSON. Respect `forceOverwrite: true` when the operator chooses **Keep Local** after a conflict. |
| Delete | `DELETE /api/stores/{storeId}/{resource}/{id}` | Soft-deletes record (emits tombstone in future pulls). |

### 3. Conflict & Error Responses

| Status | Client Handling |
| --- | --- |
| `401` / `403` | Abort sync cycle immediately; keep outbox entries intact. |
| `409 Conflict` | Record conflict in Drift (`SyncConflictEntries`) for manual resolution. |
| `4xx` / `5xx` / network | Exponential backoff retry (5s → 10s → 20s … capped at 300s). |

**Expected `409 Conflict` Body**

```json
{
  "message": "Record was modified by another operator.",
  "serverRecord": { "id": 10, "name": "Server Value", "version": 4 }
}
```

## Client Guarantees

- **Zero data loss on pull**: Local-only records and records with `isSynced == false` or pending outbox entries are preserved unless explicitly deleted by a server tombstone and unprotected.
- **Atomic outbox**: Outbox operations, conflicts, ID mappings, and checkpoints live in Drift SQLite (`AppDatabase` schema v4).
- **Local Backup & Restore**: Operators can export and safely merge-restore JSON snapshots (`schemaVersion: 1`) from `SyncStatusPage` at any time.

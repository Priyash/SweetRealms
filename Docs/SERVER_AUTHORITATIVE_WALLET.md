# Production commerce and wallet integration contract

## Current client state

StoreKit 2 transactions are verified on-device, entitlements refreshed and restore supported. Consumable grants are persisted in a local transaction ledger; the player-journey milestone applies each grant to a wallet snapshot with its transaction receipt, then acknowledges it in StoreManager. This is crash-safe local idempotency, not a server-authoritative wallet or cross-device balance.

## Required server architecture

The production backend owns the wallet and immutable transaction ledger. The client must never mint paid currency by sending an amount to a generic credit endpoint.

- Client submits StoreKit signed transaction JWS and app-account token to an authenticated backend.
- Backend validates signature/certificate chain, bundle ID, environment, product ID, transaction ID, original transaction ID, refund/revocation state and app-account token.
- Persist transaction ID under a unique constraint before granting currency; duplicates return the prior result.
- App Store Server Notifications V2 update refunds, revocations, renewals, billing retry and subscription status.
- Scheduled App Store Server API reconciliation repairs missed notifications.

| Endpoint | Purpose | Idempotency |
|---|---|---|
| POST /v1/storekit/transactions | Verify signed transaction and apply grant | Unique transaction ID + request key |
| GET /v1/wallet | Return authoritative balance/version | Read-only |
| GET /v1/wallet/transactions | Paginated ledger history | Read-only cursor |
| POST /v1/storekit/notifications | Receive server notifications | Notification UUID |
| POST /v1/storekit/reconcile | Scheduled reconciliation | Transaction/original ID |

Data model: store_transactions (unique transaction ID, original ID, product, environment, dates, signed payload digest, account, status); wallet_ledger (immutable entry, account, transaction ID, delta, reason, timestamp); wallet_accounts (cached balance and monotonic ledger version); subscription_entitlements (account, product, original ID, status, expiry/grace, last verified).

Refunds/revocations create compensating ledger entries; never delete history. Never store private signing keys in the app or repository.

## Sandbox acceptance matrix

Verify success exactly once, duplicate delivery, crash between purchase and response, pending/Ask to Buy, cancellation, refund/revocation, renewal/grace/billing retry/expiration, restore, reinstall/new device, offline retry without optimistic paid credit, and server-notification reconciliation.

## External dependencies

No authenticated account service, production backend/database, deployment secrets, App Store Connect products, sandbox accounts, App Store Server API credentials or notification endpoint are present. Until these exist and the matrix passes, wallet remains local-only and monetisation non-production.

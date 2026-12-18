# Production commerce and wallet integration contract

## Current client state

The iOS app verifies StoreKit 2 transactions on-device, refreshes subscription entitlements, supports restore, and persists a local transaction-to-grant ledger. The follow-on player-journey work applies each grant to a wallet snapshot together with the transaction receipt, then acknowledges it in StoreManager. This makes local replay idempotent across a crash, but it is not a server-authoritative wallet and does not protect balances across devices or reinstall.

## Required server architecture

The production backend must own the wallet balance and transaction ledger. The iOS client must never mint paid currency by sending an amount to a generic credit endpoint.

### Transaction ingestion

- Client obtains a StoreKit 2 signed transaction JWS after verified purchase.
- Client submits the signed transaction and app-account token to an authenticated backend endpoint.
- Backend validates JWS signature/certificate chain, bundle ID, environment, product ID, transaction ID, original transaction ID, revocation/refund state and app-account token.
- Backend stores the transaction ID under a unique constraint before granting currency.
- Duplicate deliveries return the previously recorded result without a second credit.
- App Store Server Notifications V2 update refunds, revocations, renewals, billing retry and subscription status.
- A periodic reconciliation job queries App Store Server API for gaps and repairs missed notifications.

### Suggested endpoints

| Endpoint | Purpose | Idempotency |
|---|---|---|
| POST /v1/storekit/transactions | Verify signed transaction and apply eligible grant | Unique transaction ID + request idempotency key |
| GET /v1/wallet | Return authoritative balance and ledger version | Read-only |
| GET /v1/wallet/transactions | Paginated wallet history | Read-only cursor |
| POST /v1/storekit/notifications | Receive App Store Server Notifications V2 | Notification UUID |
| POST /v1/storekit/reconcile | Internal scheduled reconciliation | Original/transaction ID |

### Data model

- store_transactions: transaction ID (unique), original transaction ID, product ID, environment, purchase date, revocation date, signed payload digest, account ID and status.
- wallet_ledger: immutable entry ID, account ID, transaction ID (unique for purchase grants), currency delta, reason and created timestamp.
- wallet_accounts: account ID, cached balance and monotonic ledger version.
- subscription_entitlements: account ID, product ID, original transaction ID, status, expiry, grace-period expiry and last verified timestamp.

Balance is a projection of immutable ledger entries. Refunds/revocations create compensating ledger entries; they do not delete history. Never store private signing keys in the app or repository.

## Sandbox acceptance matrix

Before enabling monetisation:
- Successful consumable purchase grants exactly once.
- Duplicate transaction delivery does not double-credit.
- App termination between purchase and backend response recovers on relaunch.
- Pending / Ask to Buy grants nothing until verified completion.
- User cancellation grants nothing.
- Refund/revocation applies the documented compensating action.
- Subscription renewal, grace period, billing retry, expiration and restore update entitlements.
- Device reinstall/new device returns the same server wallet after authentication.
- Offline purchase completion queues a retry safely without optimistic paid-balance credit.
- App Store Server Notifications V2 and reconciliation repair missed events.

## Required external dependencies

Not present in this repository: authenticated account service, production backend, database, deployment/secret management, App Store Connect products, sandbox test accounts, App Store Server API credentials and notification endpoint. Until those exist and the acceptance matrix passes, label the wallet local-only and monetisation non-production.

# Tsumugi Backend Operations

This document defines the first production operations boundary for Tsumugi.

## Service Shape

- Runtime: TypeScript/Node HTTP service.
- Persistence: PostgreSQL.
- Realtime: WebSocket endpoint at `/v1/realtime`.
- Push: APNs token authentication from backend-managed secrets.
- Region policy: choose a Japan-region app runtime and PostgreSQL deployment before opening the service to end users.
- iOS release configuration: set `TSUMUGI_API_BASE_URL` to the reviewed HTTPS endpoint. Release builds use a non-routable fail-closed host when it is absent.

## Secrets

Keep these outside Git:

- `DATABASE_URL`
- `SESSION_SECRET`
- `DEVICE_TOKEN_ENCRYPTION_KEY`
- `APNS_PRIVATE_KEY_PEM`
- `APNS_KEY_ID`
- `APNS_TEAM_ID`
- managed provider deployment tokens

Use a different value for `DEVICE_TOKEN_ENCRYPTION_KEY` and `SESSION_SECRET` in production. APNs device tokens are encrypted at rest and must never be logged or placed in URLs.

## Launch Gate

Do not serve real users until the following are complete:

- Apple Developer Program agreement accepted by the Account Holder.
- Explicit App ID `com.masudaso.Tsumugi` registered with Push Notifications enabled.
- App Store Connect app record created.
- Formal terms, privacy policy, external transmission disclosure, retention/deletion policy, communication-secrecy policy, abuse/report operations, and telecom applicability/filing status reviewed.
- Production database backups, restore test, log retention, incident response contact, and abuse handling workflow configured.
- Apply the PostgreSQL migration and run real database integration tests; TypeScript unit tests alone do not validate SQL behavior.

# Tsumugi Backend

Tsumugi backend is the first production-oriented service boundary for the iOS app. It provides REST APIs, WebSocket realtime delivery, PostgreSQL persistence, APNs device registration, and a minimal public-post surface.

The service is not production-ready yet. The primary iOS account, friend, conversation, message, notification-preference, public-post, block/report, Push registration, and deletion flows call this service, while database-backed integration tests, rate limiting, email verification/recovery, operational monitoring, backup/restore, and staffed moderation operations remain launch gates.

## Local Start

1. Create a PostgreSQL database.
2. Copy `.env.example` to `.env` and fill secrets locally. Do not commit `.env` or APNs keys.
3. Run `npm install`.
4. Run `npm run migrate`.
5. Run `npm run dev`.

## Production Notes

- Use a Japan-region application runtime and PostgreSQL provider before serving end users.
- Keep `SESSION_SECRET`, `DEVICE_TOKEN_ENCRYPTION_KEY`, `APNS_PRIVATE_KEY_PEM`, `APNS_KEY_ID`, and database credentials in managed secrets.
- APNs device tokens are encrypted before database storage. Use a dedicated production encryption key and rotate it through an explicit migration procedure.
- WebSocket authentication uses the `Authorization` header. Do not place session tokens in URLs or query strings.
- APNs payloads intentionally avoid message bodies.
- Push notifications depend on Bundle ID, APNs capability, device tokens, and server-side APNs calls. They do not point at this Git repository.

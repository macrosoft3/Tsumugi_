# Release Readiness Gap

This is an engineering release-readiness tracker for MAS-9. It is not legal advice.

## Current Local App State

- Registration/login, Keychain session restore, friends, one-to-one/group conversations, messages/read state, public posts, WebSocket message delivery, APNs device registration, profile updates, logout, and account deletion are connected to the repository/API layer. The signed-in demo launch argument remains intentionally in-memory for screenshots and UI verification.
- Terms of Use and Privacy Policy placeholder screens are available from onboarding and the trust center for in-app route verification.
- Communications secrecy, domestic operation, and safety operations placeholder screens are available from the trust center.
- Data retention and deletion matrix placeholder screens are available from the trust center and the profile account section.
- External transmission inventory is available from the trust center. API transmission is shown as awaiting production endpoint configuration, and APNs is described as permission-dependent.
- The user-facing trust center no longer displays the internal release gate/status list. MAS-9 progress tracking stays in this document and Linear.
- PrivacyInfo.xcprivacy declares the account, profile, user ID, user content, and device ID categories intended for the production service. The binary does not use contact, location, camera, photo, or tracking APIs. Network, Keychain, APNs, and backend code paths are present and must be re-audited against actual runtime behavior before public submission.
- App Store Connect has an app record for `つむぎメッセージ` (`6788973393`). The local Xcode project uses version `1.0` / build `1`.
- serve-sim plus the Codex in-app browser is the preferred visual verification loop for Simulator UI.

## Distribution Gates

| Gate | Current state | Before public distribution |
| --- | --- | --- |
| Terms of Use | User-facing trust center route implemented; internal placeholder wording removed from app UI | Draft, review, and ship final in-app/web access |
| Privacy Policy | User-facing trust center route implemented; internal placeholder wording removed from app UI | Draft, review, and publish final data categories |
| Communications secrecy | User-facing operational policy route implemented; internal progress wording removed from app UI | Finalize exceptional-access process, approval trail, audit scope, and retention |
| Domestic operation | User-facing operational policy route implemented; internal progress wording removed from app UI | Choose hosting/provider/region and record operator responsibility |
| Data retention | User-facing retention/deletion route implemented; internal progress wording removed from app UI | Define message, account, backup, security log, and report retention |
| Account deletion | API revokes sessions/devices, anonymizes identifiers, removes relationships, cancels pending requests, and ends conversation membership | Review message/report/audit retention periods and customer-support workflow |
| Report/block | Friend/post/conversation/message reports and user blocks use backend persistence; user-facing safety route implemented | Define abuse triage, takedown, safety escalation, staff tooling, and audit handling |
| External transmission list | User-facing inventory covers API and permission-dependent APNs; analytics/crash/font/CDN remain unused | Set and review the production API/provider/region, then maintain the inventory for every new destination |
| Telecommunications classification | Treated as launch blocker | Confirm filing/notification status before public beta |
| App Store Connect app record | Created as `つむぎメッセージ` (`6788973393`) and visible as iOS `1.0` in App Store Connect | Complete metadata, screenshots, build selection, privacy/export compliance, review information, and final approval before submission |

## App Store Connect App Record Values

These values reflect the current App Store Connect app record and local project alignment. Do not submit for review or release without explicit user approval.

| Field | Current value | Source / note |
| --- | --- | --- |
| Team / seller | Ether LLC | Current App Store Connect login context |
| Platform | iOS | Tsumugi is an iOS SwiftUI app |
| App name | `つむぎメッセージ` | Current App Store Connect display name |
| Home Screen display name | `Tsumugi` | Kept short intentionally for Home Screen readability |
| Primary language | Japanese | Japan-first product scope and Japanese product/readiness docs |
| Bundle ID | `com.masudaso.Tsumugi` | Matches local `PRODUCT_BUNDLE_IDENTIFIER` and App Store Connect bundle selection |
| App Store Connect ID | `6788973393` | Visible in the App Store Connect URL/list |
| SKU | `TSUMUGI-IOS-001` | Internal-only unique SKU |
| User access | Full access / all eligible team users | Selected during app record creation |
| Initial version | `1.0` | Local `MARKETING_VERSION` |
| Initial build | `1` | Local `CURRENT_PROJECT_VERSION` |
| App category | Social Networking | Local `LSApplicationCategoryType = public.app-category.social-networking` |
| URL scheme | `tsumugi` | Local `CFBundleURLSchemes` |

### App Store Connect Blockers

- Select the processed `1.0` build in App Store Connect once it is available.
- Add App Store metadata, screenshots, App Review information, privacy questionnaire, export compliance, and age rating.
- Formal Terms of Use, Privacy Policy, communications secrecy, domestic operation, data retention/deletion, external transmission, and support/legal request workflows still require review.
- Telecommunications classification / notification status must be confirmed before public beta or production launch.
- Configure `TSUMUGI_API_BASE_URL` to a reviewed HTTPS production endpoint. Release builds intentionally fail closed at an invalid host while this value is absent.
- Real-user database migration/integration tests, deployed backend operation, APNs delivery, moderation, backups/restores, monitoring, and support workflows must be production-ready before public release.

## Next Small Tasks For MAS-9

- MAS-9A: Replace Terms of Use and Privacy Policy placeholders with reviewed public drafts.
- MAS-9B: Replace communications secrecy, domestic operation, and safety operations placeholders with reviewed workflows.
- MAS-9C: Replace data retention/deletion matrix placeholders with reviewed retention periods and deletion workflows.
- MAS-9D: Review the external transmission inventory for Tsumugi API and APNs before release; keep analytics, crash reporting, hosting/CDN/font additions behind a fresh inventory update.
- MAS-9E: Keep authentication in Keychain and server data in PostgreSQL; re-evaluate PrivacyInfo.xcprivacy before adding any new local persistence API.
- MAS-9F: Re-run build/run, PrivacyInfo bundle check, and serve-sim browser screenshots after each MVP flow change.
- MAS-9G: Keep release-readiness/progress language out of user-facing app UI; use Linear and this document for internal gates.
- MAS-9H: Complete App Store Connect metadata/screenshots/build selection/privacy/export-compliance/review-info after explicit approval; keep final submission/release gated.

## Backend and Production Communication Update

- Added `Backend/` as the production service boundary for REST, WebSocket, PostgreSQL persistence, APNs device registration, direct/group messaging, and public posts.
- Added iOS API, Keychain token, WebSocket, and Push registration infrastructure files.
- Hardened the backend boundary by validating persisted sessions for HTTP/WebSocket access, encrypting APNs device tokens at rest, selecting the APNs environment per registered device, using JOSE-compatible ES256 signatures, and removing WebSocket credentials from URLs.
- The primary iOS flows and notification preferences call the repository/API layer. The signed-in demo remains local; production still requires a deployed HTTPS endpoint and database.
- Added the `オープン` tab for the first minimal public-post surface.
- Push notifications do not point to Git. They depend on Bundle ID, APNs, device token registration, backend APNs delivery, and secrets held outside Git.
- App Store Connect work remains blocked at the Apple Developer Program License Agreement until the Account Holder reviews and accepts it. Codex must not click the agreement button.

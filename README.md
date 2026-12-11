# FIELDWORK (native iOS, SwiftUI) - Consentera test app

Uses ConsenteraConsent 2.0.0. The app holds no key: the SDK talks to your backend proxy
(`consent-backend.devdeepanshu.info`: `POST /signin` returns a per-person address), which forwards to Consentera with X-API-Key.

## Flow
sign in (email) -> `ConsenteraSession` -> `validate` each purpose -> banner / checkout / Privacy tab
-> `createSession` + `presentConsent` (consent page, returns via `fieldwork://consent/callback`)
-> `validate` again (the callback hint is not the decision) -> `withdraw` for granted purposes.
Every call is listed in the Logs tab (exportable).

## Before the first run
1. Backend: the four routes (`/consent/sessions`, `/validate`, `/withdraw`, `/portal-sessions`) live and reachable.
2. Consentera client: Callback Allowlist holds `fieldwork://consent`; Session-end URL set if you use the portal.
3. Have the purpose code(s) ready (from `GET $CONSENTERA_API_URL/api/v1/public/df/config`): the app asks for them each time consent is requested.

## Build from Windows (free)
Push to private GitHub -> Codemagic workflow "FIELDWORK iOS simulator build" -> download
`FIELDWORK-simulator.zip` -> upload to appetize.io (iOS).
If the SDK package cannot be resolved, remove the `packages:` and `dependencies:` entries in `project.yml`
(or set `useMockService = true`): the app then builds against the local mock.

## Layout
- `Config/AppConfig.swift` - org, notice code, scheme, backend, purposes
- `Consent/ConsentService.swift` - protocol + mock; `ConsenteraSDKService.swift` - real SDK calls
- `Consent/ConsentStore.swift`, `EventLog.swift`
- `Views/` - sign-in, banner, shop, checkout, privacy, logs

# Changelog

All notable changes are documented in this file.

This changelog is based on `STORE.md` and links to detailed release notes in `changelog/`.

## [2.7] - in progress
- Card view rebuilt: description reads as plain text, tap to edit, one-row format bar above the keyboard; tasks are checkable in place; uniform property rows; iPhone and iPad share the same building blocks.
- Saving rebuilt: opening a card no longer writes to the server, only changed fields are sent on top of a fresh server copy, title edits and last-second typing are kept, failed saves are shown with a retry, cards no longer jump to the end of the list (`order: 999`).
- Fixed: local mode lost all cards on restart and could not open cards.
- Settings: account status with switch account / sign out instead of the full login form.
- Performance: hidden tabs no longer rebuild on every change, a single-board sync re-reads only that board, large responses are decoded off the UI thread, search runs in one pass.
- Upcoming is one list sorted by due date with pull to refresh; column mode removed. It could show the wrong card when a card was missing.
- Settings reduced to five sections; language now follows iOS.
- New card sheet with description; keeps your text if creation fails.
- Better contrast for text on coloured surfaces and due badges; VoiceOver names for icon buttons.
- Minimum iOS version lowered from 26.2 to 15.0.
- Details: `changelog/2.7.md`.

## [2.6]
- Sign in with Nextcloud (Login Flow v2): enter the server, sign in on the regular Nextcloud page in an in-app browser (2FA/SSO included), and the app receives an automatically generated, per-device app password. No more manual app passwords; the manual login remains as a collapsible fallback. Poll token and app password are never written to the network log.
- Attachments are stored like in the Deck web UI: uploads now use `type=file`, so files land in the user's Nextcloud "Deck" folder and are visible in the Files app (fixes the "shadow copy" of edited PDFs). Automatic fallback to Deck's internal storage when the server rejects it (e.g. quota full, older Deck). Corrects the #83 assumption that `type=file` is not an upload.
- Attachment actions via ⋯ menu: details (storage, size, type, dates, creator), copy or move to any card on any board (download → upload → delete original only on success), delete with confirmation.
- Fixed: attachments could not be deleted (the type was guessed as `file`/`link`; Deck defaults to `deck_file`) — the real type is now used, via the v1.1 typed route with v1.0 fallback.
- Fixed: opening a Deck-internal attachment could open a same-named file from the user's Files root (WebDAV lookup by name); WebDAV is now used only for real Files attachments, downloads pass the attachment type.
- Settings show an account status card at the top (signed in as user @ server / not signed in / sign-in rejected / local mode); account fields now refill once credentials are loaded from the keychain (previously empty when the page was built before keychain read).
- Details: `changelog/2.6.md`.

## [2.5]
- Archive fetch fixed: a 2xx response with an OCS error body (998 "Invalid query") ended the URL-variant cascade before the working index.php forms were tried — the archive list came back silently empty. Cascade now prefers index.php forms, treats a response as success only after parsing, and sends OCS-APIRequest (fixes the 412 CSRF on the internal route).
- Archive-mode trap defused: the persistent "show archived cards" switch is now visible as a tappable orange banner on the board; "Clear local data" resets it; the empty-board state explains it and offers the way back.
- Empty boards self-heal: viewing a board without loaded columns automatically triggers one reload (plus the manual Refresh button); the hint text no longer blames throttling.
- Credential writes hardened: ALL four keychain slots (server, username, password, mode) are now verified after writing with one retry — a silently lost baseUrl/username write could previously leave an invisible mixed state after restart (old server + new password).
- Rate-limit callback is now also wired on the "Clear local data" sync path; stale stacks_ cache keys are cleaned up on account switch.
- Details: `changelog/2.5.md`.

## [2.4]
- CRITICAL login fix: tapping "Test login" with an empty password field silently overwrote the stored keychain password with an empty string — breaking existing accounts (401 everywhere) while fresh test accounts kept working. An empty field now reuses the stored password; with none stored, a clear message asks for the app password.
- Username and app password are trimmed on login (invisible spaces/newlines from iOS copy-paste caused 401s); password field disables autocorrect/suggestions.
- Auth circuit breaker: after repeated 401/403 the app pauses ALL background polling/sync (previously every poll fed Nextcloud's brute-force throttle until even correct logins failed), shows a tappable banner in Upcoming, and resumes after new credentials or a successful login test.
- Login test reports the actual reason: 401/403 → app-password/2FA guidance, 429 → throttling hint with wait advice, DNS failure → "server not found (try www.)"; retries once on transient errors — and no longer hammers 4 URL variants per attempt.
- Server URL input is normalized: everything from `/index.php`, `/login` or `/apps/` on is stripped, so URLs copied from the browser address bar just work (previously they produced 404 on every API call).
- Sync speaks BOTH URL forms: `/index.php/apps/…` and pretty URLs, falling back on 404 — fixes "boards load but cards never do" on servers that only route one form (seen on NC 35 subpath installs answering 404 with a correct body).
- Rate-limit circuit breaker: on HTTP/OCS 429 ("Reached maximum delay") the app enters a cool-down (no retries, background sync paused, orange self-healing banner) instead of keeping the server's brute-force throttle at maximum.
- Critical sync fix: after a failed login attempt, Nextcloud's brute-force protection throttles all responses; card loads then died silently in the 15 s timeout and boards showed endless skeletons. Sync requests now retry up to 3 times with backoff (25 s timeout, 429/5xx + Retry-After handling) plus a sequential healing pass for failed boards.
- Honest status: the login flow now reports boards whose cards could not be loaded yet instead of claiming "all synced"; login test retries once before showing an error (avoids triggering throttling).
- Board view: skeletons only while a sync is actually running; an empty board now shows a clear message with a Refresh button instead of loading forever.
- Hardened stacks parsing: `cards: null` in the boards response no longer caches empty columns.
- Details: `changelog/2.4.md`.

## [2.2]
- Collapsible sections: Nextcloud Deck's <details>/<summary> markup in card descriptions now renders as animated expandable panels (closed by default, `open` attribute honored, nested blocks supported, graceful fallback for broken markup) instead of raw tags.
- New editor toolbar button inserts a collapsible-section scaffold with smart placeholder selection; markdown help updated (DE/EN/ES).
- Card tiles on Board and Upcoming exclude <details> blocks from the description preview — no more raw markup on cards.
- Details: `changelog/2.2.md`.

## [2.1]
- Search everywhere: new glass search button in the top-left of Upcoming, Board (scoped to the current board) and Overview; redesigned search page with pill-style field, native clear button and live results.
- Upcoming auto-refreshes after local card changes (label, title, text, due date) via a cache revision counter — no manual sync needed.
- Attachment transfers show a modal progress overlay with a hint and a working Cancel button (uploads and downloads are truly aborted via a cancel token).
- Fixed: labels could not be assigned to or removed from existing cards (405) — label calls rewritten against the real Deck routes; board context priority fixed in card detail.
- Unified glass design: `GlassIconButton` in all navigation bars, new `GlassBackButton` on all sub-pages; version shown without build number.
- Details: `changelog/2.1.md`.

## [2.0]
- Complete "Liquid Glass" redesign (iOS 26 style): refractive floating tab bar with morphing indicator, glass popover board menu, glass FAB, pager pill, light-edged cards with tinted due badges and assignee avatars, redesigned Overview/Upcoming/Settings/Card detail, board-color accent across the whole chrome, iPad grid up to 4 columns.
- Edit PDF attachments in-app (native Markup: draw, sign, annotate) and attach the result as a new version with an auto-suffixed filename (#77/#86.3).
- File upload fixed for current Deck servers (missing required `data` parameter; hardened with timeouts, duplicate protection, fallback routes) (#83, #86.2).
- Configurable due-date reminder lead times from 15 minutes to 1 week (#73); "No due date" bucket in Upcoming (#84); Enter continues checklists (#82).
- Fixes: done cards no longer flagged overdue (#75), PDFs open on iPad (#78), no accidental card moves while scrolling (#70, #85), person filter in wide iPad layout (#87), hidden boards excluded from Upcoming everywhere, instant card open from Upcoming, reliable credential storage on fresh installs (#69).
- Sync: parallel boot sync, official lightweight `/reorder` endpoint, per-board error isolation (a failing board can no longer wipe cached cards), hidden boards skipped in delta refresh.
- Platform: UIScene lifecycle migration (required by upcoming iOS versions), deep links via SceneDelegate.
- Details: `changelog/2.0.md`

## [1.8]
- Modernized UI: floating glass tab bar (iOS 17/18 look), softer card shadows, design-token system.
- Faster sync: HTTP keep-alive pool, large JSON payloads decoded in a background isolate, ~80x fewer UI rebuilds per sync via notify coalescing.
- Conflict protection: optimistic-concurrency detection on every card save with a clear "Reload current / Overwrite anyway" dialog.
- iOS Shortcuts / Siri integration: create cards directly via `nextdeck://newcard?title=…`.
- Server-side notification polling: banners for assignments, comment-@-mentions, and shares come from the central Nextcloud notifications API — works across all boards.
- Bug fixes: clickable links (#50, #68), card order stability (#58), MP3 attachments (#61), board delete (#62), list rename (#63), status-chip overlap (#65), file uploads on current Nextcloud (#67), brighter board overview palette (#51).
- Improvements: two-row markdown toolbar with auto-selected placeholders (#53), per-board sync interval (#54), local notifications for assignments/mentions (#55), hideable info chips (#66), scrollable long descriptions, skeleton loaders, haptic feedback.
- Details: `changelog/1.8.md`

## [1.7]
- Added board/upcoming filters (`assigned to me` vs `all`) in views and settings.
- Added board actions (create boards, add/move columns, change board color).
- Added overdue notifications, @mentions, archive filters, and home screen widgets.
- Improved card handling (color mode, assigned-only filters, attachments, PDF opening on iOS).
- Details: `changelog/1.7.md`

## [1.6]
- Added done/undone toggle in card details.
- Improved dark-mode readability and localized tags label.
- Added due-date removal via `X` and improved description editing UX.
- Added theme selection (Light/Dark/System).
- Details: `changelog/1.6.md`

## [1.5]
- Improved loading speed and reduced network load.
- Added one-column mode in Upcoming.
- Added local-data delete button and stability improvements for many boards.
- Details: `changelog/1.5.md`

## [1.4]
- Overview sorted boards A-Z with pull-down search.
- Language texts refined and unified.
- App opens settings directly when credentials are missing.
- Improved dark-mode readability.
- Details: `changelog/1.4.md`

## [1.3.0]
- Board selection now opens the board directly (instead of Upcoming).
- Added `mark as undone` flow for cards from Done back to to-do.
- Details: `changelog/1.3.0.md`

## [1.2.0-3]
- Board selection now opens the board directly (instead of Upcoming).
- Added `mark as undone` in card menu.
- Details: `changelog/1.2.0-3.md`

## [1.2]
- Added global search, upcoming aggregation, archived-board section, delete card, and mark-as-done.
- Improved overdue highlighting and settings version visibility.
- Details: `changelog/1.2.md`

## [1.1]
- Bug fixes and stability improvements.
- Enforced HTTPS for server URLs.
- Details: `changelog/1.1.md`

[1.8]: changelog/1.8.md
[1.7]: changelog/1.7.md
[1.6]: changelog/1.6.md
[1.5]: changelog/1.5.md
[1.4]: changelog/1.4.md
[1.3.0]: changelog/1.3.0.md
[1.2.0-3]: changelog/1.2.0-3.md
[1.2]: changelog/1.2.md
[1.1]: changelog/1.1.md

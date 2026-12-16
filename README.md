# Payday Bridge

Offline iPhone payday planner for irregular earners: place upcoming bills against confirmed pay envelopes and see what remains without banking access.

## Why and who
Monthly budgets hide the gap between a bill's due date and the next paycheck. Payday Bridge helps shift workers, freelancers and households with uneven pay dates plan one short horizon at a time. It is a manual planning worksheet, not a bank balance, payment service or financial adviser.

## Intended workflow and use cases
1. Choose one currency and enter a dated opening cash snapshot yourself.
2. Add dated income entries, distinguishing expected from confirmed amounts. Expected income never appears in confirmed coverage.
3. Add one-off or monthly bill occurrences with due dates; an unknown amount stays unknown rather than becoming zero.
4. Assign a bill to a pay envelope. The app flags funding dates after the bill's due date and envelopes whose assigned amounts exceed confirmed funds. A warning does not move or pay a bill.
5. Compare the original plan with a separate what-if draft. Confirm changes explicitly; editing a draft cannot alter the saved plan.
6. Mark an occurrence paid or undo the mark; backup the whole worksheet or export a dated CSV snapshot.

Examples: plan rent before a delayed paycheck, reserve a utility bill with an uncertain amount, or compare which confirmed paycheck covers a yearly fee. Totals are user-entered planning estimates, never verified available bank funds.

## MVP
- Single-currency, 90-day worksheet with dated cash snapshot, confirmed/expected income and bills.
- Manual pay-envelope assignment, decimal-safe amounts and explainable coverage warnings.
- Monthly recurrence with explicit month-end clamping and independently editable occurrences.
- Draft what-if comparison with explicit apply/discard; pending/paid/unknown states.
- Local JSON persistence, portable versioned JSON backup with previewed restore, and CSV export.
- Accessible compact iPhone workflow and a `PaydayWorkspaceLayout` composition seam.

## Platform and dual-screen direction
Native Swift (SwiftUI/UIKit) iPhone-only; iOS 26-or-newer SDK. Planned pin: Xcode 26.0.1 (17A400), Swift 6, iOS SDK 26.0.
Set `TARGETED_DEVICE_FAMILY = 1` in every app configuration and generator; verify built `UIDeviceFamily == [1]` on Apple CI. Native iPad support is disabled.
Bundle identifier: `com.infinityball.paydaybridge`; ASC registration returned `CREATED com.infinityball.paydaybridge`.

iPhone Duo is a design target, not a verified device capability. One future display keeps the dated bill timeline visible while the other hosts envelope allocation and a what-if comparison. Today build a standard single-screen iPhone app, preserving selection/drafts across compact layout changes through `PaydayWorkspaceLayout`. No unavailable fold SDK APIs; iPad layouts require explicit opt-in.

## Privacy, storage and accessibility
No accounts, networking, ads, trackers, bank login, or cloud sync. Store Codable JSON in device Application Support using atomic replacement and file protection; no raw account numbers or credentials. User exports contain sensitive financial amounts: show a preview and share only on deliberate action. OS backup/share destinations remain user-controlled; do not describe them as never leaving the phone. Import validates version, currency, identifiers, amounts, dates and file limits before modifying anything, creates a recovery backup and restores transactionally. Confirm destructive replacement; keep current data on parse/write failure.

No camera, contacts, location, microphone, HealthKit, notification or sensor permission is needed. VoiceOver announces uncertainty and coverage reasons, Dynamic Type reflows, color is never the sole warning cue, and all controls have accessible labels and adequate touch targets.

## Non-goals
No Android, native iPad support, cloud/bank sync, payments, borrowing, investment/tax advice, guaranteed solvency, multi-currency conversion, household sharing or automated bill cancellation.
No Flutter, React Native, Expo, Kotlin Multiplatform, .NET MAUI, Unity or other cross-platform/hybrid frameworks.
No generic expense tracker, receipt splitting or long-term forecasting. The lazier alternative is a dated spreadsheet; this app earns its existence through due-date-aware assignment and safe what-if comparisons.

## Status and milestones
- M1 (Issue #1): Native SwiftUI iPhone skeleton, shared Xcode scheme, pure-Swift PaydayBridgeKit package, exact toolchain pin on macos-26, iPhone-only enforcement (`TARGETED_DEVICE_FAMILY = 1` and built `UIDeviceFamily == [1]`), zero-network allowlist gate, and native-only dependency gate.
- M2 (Issue #2): Pure-Swift Foundation package implements validated Codable money/civil dates, anchored recurrence, stable paid/amount overrides, exclusive envelope assignments and explainable coverage. App worksheet editing is still unavailable; the app remains a launch-only skeleton. Linux package tests do not establish native iOS build or UI evidence.
- M3 (Issue #3): `WorksheetStore` provides versioned, validated Application Support JSON (8 MiB limit), protected atomic replacement, actionable recovery and persisted what-if drafts. Saved revisions and rotating draft IDs reject competing edits; stale apply requires explicit review. App editing remains unavailable.
- M4 (Issue #4): Native worksheet editor, timeline, funding controls, paid/undo and what-if plan comparison.
- M5 (Issue #5): `PaydayWorkspaceLayout` composes timeline and funding/draft controls in one scrollable iPhone list; selecting a dated occurrence reveals controls without losing draft mode. AX5 Dynamic Type and orientation continuity are covered by native XCUITest. Bill labels state unknown amounts, expected vs confirmed income, and coverage warning reasons in words; primary actions have 44pt minimum targets. See manual VoiceOver gap below.
- M6 (Issue #6): Bounded JSON backup/restore (`WorksheetBackupPreview`), recovery snapshot preservation, transactional restore, and RFC 4180 CSV export with formula neutralization (`'=...`). Sensitive data preview precedes every export share; no cloud accounts or network.
- M7: App Store listing and release workflow are in place. The generated icon and signed TestFlight validation remain outstanding; see PLAN.md.

## Accessibility acceptance gap
XCUITest checks the accessibility element tree, human-readable warnings, large-text touch targets, selection/draft continuity, and orientation reflow on a simulator. It does not speak VoiceOver output, validate rotor order, or exercise gestures with VoiceOver enabled. A physical iPhone VoiceOver pass across bills, funding picker, warning reasons, and what-if controls remains required before accessibility sign-off. No Duo hardware/fold SDK validation exists; planned split will re-host `PaydayWorkspaceLayout` timeline on one display and controls on the other using the shared `PaydayWorkspaceSelection` state. Standard single-screen iPhone is the only shipping layout. Native iPad support stays disabled.

Domain ceilings are deliberate: 1–90 day civil span (start through start + days, inclusive endpoints), years 1900–9999, amounts below 1,000,000,000 (including aggregate displayed funds), 1,000 bills/incomes each, 10,000 overrides/assignments each, and nonblank bill titles of at most 200 characters. Supported currencies: USD/EUR/GBP/CAD/AUD/CHF/NZD (2 decimal places), JPY (0). No conversion. Monthly keys use bill UUID plus original year-month, independent of clamped day and amount; one-off keys use UUID plus `once`. The optional `AmountOverride` distinguishes inheritance (`nil`), explicit unknown (`.unknown`) and a known value (`.value(Money)`). The existing `OccurrenceOverride(amount: Money? = nil, paid:)` convenience initializer still treats nil as inheritance; use `amountOverride: .unknown` to clear a known amount. JSON stores this distinction in `amountOverride`.

Canonical monthly references remain valid before the current recurrence start. Moving the start later preserves saved override identities, amounts and paid history; visible generation includes months with saved overrides before that start, using the current clamped day anchor. Unsaved months before the start are not generated. All valid assigned occurrences, including off-window one-off and recurring keys, reserve their envelopes regardless of the visible horizon. Unknown reservations propagate to visible unpaid bills sharing the envelope.

Coverage starts on or after the cash snapshot. **Conservative civil-date rule: opening cash includes all cash received on or before `openingDate`.** Only income strictly after that date and through the horizon end contributes to confirmed/expected totals. Assignments to income on or before the snapshot show `snapshotAlreadyIncluded` and cannot fund a separate envelope. Opening cash counts once. **The snapshot already reflects paid bills assigned to opening cash**, so those paid commitments are excluded. Paid occurrences assigned to income after the snapshot still consume that income, including off-window payments and unknown amounts. Expected income is separate and never supplies confirmed coverage. `Coverage` and `CoverageItem` are derived `Sendable` results, not Codable inputs; import a validated worksheet and recompute coverage.

## Development quickstart
- **Linux package tests (pure Swift domain)**: `swift test --package-path Packages/PaydayBridgeKit`
- **Gate checks**: `bash scripts/check_zero_network.sh && bash scripts/check_native_only.sh`
- **Native iOS package tests**: after selecting exact Xcode 26.0.1 (17A400), SDK 26.0 and an available iOS 26.0 runtime, run `python3 scripts/test_ios_package.py`. From `Packages/PaydayBridgeKit`, CI checks the automatic `PaydayBridgeKit` scheme and runs `xcodebuild test` on a concrete iPhone simulator. The full package suite includes storage protection attributes, replacement failures and draft conflict/review errors. Boot and test commands have bounded deadlines; CI always attempts diagnostic log/xcresult upload.
- **Native iOS app build**: macOS with measured Xcode 26.0.1 (17A400) and iOS 26+ SDK:
  `xcodebuild -project PaydayBridge.xcodeproj -scheme PaydayBridge -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' build`

## Store and distribution contract
`AppStore/description.txt` is pre-release copy reflecting the implemented features; review it again before release. Generate real `AppStore/icon.png` after the skeleton exists using the requested `hermes-image-gen` model and the exact issue #7 brief; verify opaque square edge-to-edge artwork and Xcode asset wiring. No placeholder icon or silent model substitution.

The **Release (TestFlight)** workflow runs an unsigned iPhone archive check on packaging PRs and on manual runs with **Upload to TestFlight and publish a GitHub release** left unchecked (the default). This mode needs no signing credentials and does not upload or deploy the app.

Publishing is separate: pushing a `v*` tag such as `v0.1.0`, or explicitly selecting publish on an existing version tag, archives the tagged commit with Xcode 26.0.1 (17A400) and iOS 26+ SDK. It requires the approved, wired icon and `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`, and `ASC_TEAM_ID` configured in GitHub. The workflow verifies the signed iPhone archive, exports and uploads it via Xcode, waits for TestFlight processing, and only then publishes a GitHub release. Bundle ID registration is not proof of signing readiness. Issue #7 remains open until the icon and a successful run with a processed build number are recorded.

MIT licensed.

## Storage integration seam
`try WorksheetStore.applicationSupport()` locates `PaydayBridge/worksheet.json`. `load()` returns missing, a validated snapshot, or a recovery reason with `recoveryAction`. A failed read never becomes an empty worksheet: all mutation APIs reread under the same advisory lock and refuse corrupt, unsupported or inaccessible files. Recovery backup/restore UI belongs to issue #6; this seam never automatically resets or replaces damaged input.

Create with `save(worksheet, expectedRevision: nil)` only when missing; subsequent saves require the loaded revision. `beginDraft(baseRevision:)`, `editDraft(id:worksheet:)`, `applyDraft(id:)` and `discardDraft(id:)` persist the separate candidate. Draft edits rotate their ID and preserve the saved revision and worksheet. If the base is stale, compare both worksheets and explicitly submit a reconciled candidate through `editDraft(id:worksheet:reviewedRevision:)` using the current revision before applying. A further saved edit requires review again. Discard preserves the saved worksheet. Presentation and undo controls remain issue #4 work.

Transactions stage a sibling file with mode 0600, request complete file protection on iOS, synchronize it, then rename it over the destination under a sibling advisory lock. Interrupted staging leaves the last snapshot intact; orphan temporary files are ignored. Linux XCTest re-execs subprocesses and kills writers with SIGKILL at staging, before replacement, and after rename; independent verifier processes check complete old/new snapshots, persisted drafts, and released locks. These tests cover process interruption, not power-loss durability. The native package CI gate exercises the iOS-only `.complete` protection-attribute assertion on a simulator, without adding an app test target. The mode-000 permission-denial test is macOS-only and skips root; iOS still tests unreadable directory input. A configured gate is not a recorded passing Apple run: inspect the native test artifact and CI result before claiming verification. Simulator attributes do not establish locked-device protection enforcement. Physical-device and locked-device validation remain gaps.

# Extension: Bifrost Shopify

## Customer
Origo / AppSource

## Prefix
(none - objects use raw names with the mandatory `ori` suffix inside the `Origo.Bifrost.Shopify` namespace; same as Bifrost Subscription Billing)

## Namespace
Origo.Bifrost.Shopify (tests: Origo.Bifrost.Shopify.Test)

## Object ID Range
App:   73731950-73732149
Tests: 97400-97599

| Type | ID | Object |
| --- | --- | --- |
| Codeunit | 73732120 | Location Sync Impl ori |
| Codeunit | 73732121 | Location Sync Run ori |
| EnumExtension | 73732120 | Location Sync MsgType ori (Shopify.Location.Sync) |
| Test Codeunit | 97570 | Shopify Location Tests ori |
| Codeunit | 97571 | Shopify Location Stub ori |
| Test Codeunit | 97572 | Shopify Location Fixture ori |
| Codeunit | 73732046 | Payment Disputes Impl ori |
| Codeunit | 73732047 | Payment Disputes Run ori |
| EnumExtension | 73732046 | Payment Disputes MsgType ori (Shopify.Payment.SyncDisputes) |
| Test Codeunit | 97517 | Shopify Disputes Tests ori |
| Codeunit | 97518 | Shopify Disputes Stub ori |
| Test Codeunit | 97519 | Shopify Disputes Fixture ori |
| Codeunit | 73731950 | Shopify Registration ori |
| EnumExtension | 73732050 | Product AddVariants Msg ori (value Shopify.Product.AddItemsAsVariants) |
| Codeunit | 73732050 | Product AddVariants Impl ori |
| Codeunit | 73732051 | Product AddVariants Run ori |
| Test Codeunit | 97500 | Shopify Issue 10 Tests ori |
| Codeunit | 97501 | Shpfy AddVariants Stub ori |
| Test Codeunit | 97502 | Shpfy AddVariants MCP ori |
| EnumExtension | 73732060 | Metafield Sync MsgType ori (value Shopify.Metafield.Sync) |
| Codeunit | 73732060 | Metafield Sync Impl ori |
| Codeunit | 73732061 | Metafield Sync Run ori |
| Test Codeunit | 97510 | Shopify Issue 35 Tests ori |
| Codeunit | 97511 | Shpfy Metafield Stub ori |
| Test Codeunit | 97512 | Shpfy Metafield MCP ori |
| Codeunit | 73732110 | Payment Sync Impl ori |
| Codeunit | 73732111 | Payment Sync Run ori |
| EnumExtension | 73732110 | Payment Sync MsgType ori (value Shopify.Payment.Sync) |
| Test Codeunit | 97550 | Shpfy Pay Sync Test ori |
| Codeunit | 97551 | Shpfy Pay Sync Stub ori |
| Test Codeunit | 97552 | Shpfy Pay Sync MCP ori |
| PermissionSet | 73731950 | SHOPIFY Base ori |
| PermissionSet | 73731951 | SHOPIFY Read ori |
| PermissionSet | 73731952 | SHOPIFY Full ori |
| PermissionSetExtension | 73731951 | Shopify Read ori |
| PermissionSetExtension | 73731952 | Shopify Full ori |
| Codeunit | 73731970 | Product CreateItem Impl ori |
| Codeunit | 73731971 | Product CreateItem Run ori |
| EnumExtension | 73731970 | Product CreateItem MsgType ori (value Shopify.Product.CreateItem) |
| Codeunit | 73731980 | Fulfillment Sync Impl ori |
| EnumExtension | 73731980 | Fulfillment Sync MsgType ori (value Shopify.Fulfillment.Sync) |
| Codeunit | 73731981 | Fulfillment Sync Run ori |
| Codeunit | 73732010 | Product Sync Impl ori |
| EnumExtension | 73732010 | Product Sync MsgType ori (value Shopify.Product.Sync) |
| Codeunit | 73732000 | Customer Sync Impl ori |
| EnumExtension | 73732000 | Customer Sync MsgType ori |
| Codeunit | 73732001 | Customer Sync Run ori |
| Codeunit | 73732002 | Customer Sync Monitor ori |
| Table | 73732000 | Customer Sync Marker ori |
| Codeunit | 73732020 | Order CreateSalesDoc Impl ori |
| EnumExtension | 73732020 | Order SalesDoc MsgType ori (value Shopify.Order.CreateSalesDocument) |
| Codeunit | 73731960 | Order Import Impl ori |
| Codeunit | 73731961 | Order Import Run ori |
| EnumExtension | 73731960 | Order Import MsgType ori (value Shopify.Order.Import) |
| Test Codeunit | 97472 | Shopify Order Import Tests ori |
| Test Codeunit | 97473 | Shopify OrdImport Fixture ori |
| Test Codeunit | 97400 | Shopify Issue 1 Tests ori |
| Test Codeunit | 97430 | Shpfy Fulfill Sync Tests ori |
| Test Codeunit | 97431 | Shpfy Fulfill MCP Fixture ori |
| Test Codeunit | 97460 | Shpfy Prod Sync Test ori |
| Test Codeunit | 97461 | Shpfy Prod Sync MCP ori |
| Test Codeunit | 97450 | Shpfy Cust Sync Test ori |
| Test Codeunit | 97451 | Shpfy Customer MCP Fixture ori |
| Test Codeunit | 97452 | Shpfy Cust Sync Stub ori |
| Test Codeunit | 97453 | Shpfy Cust Fail Step ori |
| Test Codeunit | 97470 | Shopify Order Create Tests ori |
| Test Codeunit | 97471 | Shopify Order MCP Fixture ori |
| EnumExtension | 73732070 | Company Add MsgType ori (value Shopify.Company.Add) |
| Codeunit | 73732070 | Company Add Impl ori |
| Codeunit | 73732071 | Company Add Run ori |
| Test Codeunit | 97527 | Shpfy Company Add Test ori |
| Codeunit | 97528 | Shpfy Company Add Stub ori |
| Test Codeunit | 97529 | Shpfy Company Add MCP ori |
| Codeunit | 73732100 | Product SyncImages Impl ori |
| EnumExtension | 73732100 | Product SyncImages MsgType ori (value Shopify.Product.SyncImages) |
| Codeunit | 73732101 | Product SyncImages Run ori |
| Test Codeunit | 97540 | Shpfy Prod SyncImg Test ori |
| Test Codeunit | 97541 | Shpfy SyncImg Stub ori |
| Test Codeunit | 97542 | Shpfy SyncImg MCP ori |

| Codeunit | 73732042 | Order Cancel Impl ori |
| Codeunit | 73732043 | Order Cancel Run ori |
| EnumExtension | 73732042 | Order Cancel MsgType ori (value Shopify.Order.Cancel) |
| Test Codeunit | 97503 | Shopify Order Cancel Tests ori |
| Codeunit | 97504 | Shopify Cancel Stub ori (manual mock) |
| Codeunit | 97505 | Shopify Cancel MCP Stub ori (fixture-only mock) |
| Test Codeunit | 97506 | Shopify Cancel Fixture ori |
New issue #34 objects (test IDs checked against main and all 14 other open PR heads on 26.11.2026): enum extension/value and implementation 73732063 `Suggest Payments MsgType ori` / `Suggest Payments Impl ori`; runner 73732064 `Suggest Payments Run ori`; manual journal-navigation subscriber 73732062 `Suggest Payments UI Guard ori`; tests 97560 `Shpfy Suggest Tests ori`, mock subscriber 97561 `Shpfy Suggest Stub ori`, MCP fixture 97562 `Shpfy Suggest Fixture ori`. App IDs moved during the main merge to avoid Metafield Sync; test IDs moved to 97560–97562 after review to avoid open PRs #75 and #79.

Integration note for PR #43: the temporary import app IDs 73732030/73732031 in commit 79654f2 are reconciled to 73731960/73731961, following the published #54 mapping (70013400+n → 73731950+n). Import test codeunits remain 97472/97473 from that branch update; the 97400–97599 test range is unchanged.

## Issue 22 objects

| Type | ID | Object |
| --- | --- | --- |
| Codeunit / EnumExtension / Enum value | 73732082 | Catalog SyncPrices Impl ori / Catalog SyncPrices MsgType ori / Shopify.Catalog.SyncPrices |
| Codeunit | 73732083 | Catalog SyncPrices Run ori |
| Test Codeunit | 97520 | Shopify Issue 22 Tests ori |
| Codeunit | 97521 | Shpfy Catalog Prices Stub ori |
| Test Codeunit | 97522 | Shpfy Catalog MCP Fixture ori |
| Codeunit | 97523 | Shpfy Catalog MCP Stub ori |

Checked main and open PRs #67–#69 before allocation. Connector report 30116 uses Shop and Catalog data items,
ShopifyCatalogType as an ordinal, and Company SystemId for its company filter. The message accepts Shopify company Id
and resolves it within the selected shop. Table 30159 is internal: RecordRef reads its documented field IDs to count new
log rows for the selected catalog RecordIds; no internal connector procedures are called.

## Catalog sync and other merged objects

| Type | ID | Object |
| --- | --- | --- |
| Codeunit | 73731955 | Invoice Sync Impl ori |
| Codeunit | 73731956 | Invoice Sync Run ori |
| EnumExtension | 73731955 | Invoice Sync MsgType ori (value 73731956: Shopify.Invoice.Sync) |
| Test Codeunit | 97507 | Shopify Issue 31 Tests ori |
| Test Codeunit | 97586 | Shopify Invoice Gate Tests ori |
| Codeunit | 97587 | Shpfy Invoice Read Run ori |
| Table | 97587 | Shpfy Read Proof ori (test evidence only) |
| PermissionSet | 97587 | SHPFY READ PROOF ori (test evidence only) |
| Test Codeunit | 97596 | Shopify Gate Role Tests ori |
| Codeunit | 97508 | Shpfy Invoice Stub ori |
| Test Codeunit | 97509 | Shpfy Invoice MCP ori |
| Codeunit | 73732080 | Catalog Sync Impl ori |
| Codeunit | 73732081 | Catalog Sync Run ori |
| EnumExtension | 73732080 | Catalog Sync MsgType ori (Shopify.Catalog.Sync) |
| Test Codeunit | 97533 | Shpfy Catalog Sync Test ori |
| Codeunit | 97534 | Shpfy Catalog Sync Stub ori |
| Test Codeunit | 97535 | Shpfy Catalog Fixture ori |
| Codeunit | 73732044 | Company Sync Impl ori |
| Codeunit | 73732045 | Company Sync Run ori |
| EnumExtension | 73732044 | Company Sync MsgType ori (value Shopify.Company.Sync) |
| Test Codeunit | 97513 | Shopify Company Sync Tests ori |
| Codeunit | 97514 | Shopify Company Stub ori (manual mock) |
| Codeunit | 97515 | Shopify Company MCP Stub ori (fixture-only mock) |
| Test Codeunit | 97516 | Shopify Company Fixture ori |
| Codeunit | 73732140 | Customer Add Impl ori |
| Codeunit | 73732141 | Customer Add Run ori |
| EnumExtension | 73732140 | Customer Add MsgType ori (value Shopify.Customer.Add) |
| Test Codeunit | 97590 | Shopify Customer Add Tests ori |
| Codeunit | 97591 | Shopify Customer Add Stub ori (manual mock) |
| Codeunit | 97592 | Shopify CustAdd MCP Stub ori (fixture-only mock) |
| Test Codeunit | 97593 | Shopify CustAdd Fixture ori |
Issue #26 objects: enum extension/value and implementation 73732090 `Order MarkPaid MsgType ori` / `Order MarkPaid Impl ori`; runner 73732091 `Order MarkPaid Run ori`; table 73732090 `Order Paid Marker ori`. Tests: 97530 `Shpfy MarkPaid Tests ori`, subscriber 97531 `Shpfy MarkPaid Stub ori`, MCP fixture 97532 `Shpfy MarkPaid Fixture ori`. Open PRs #67–#69 were checked before allocation.

Issue #28 (checked against open PRs on 26 November 2026):
- Codeunit 73731951 `Order ForceSync Impl ori`; codeunit 73731952 `Order ForceSync Run ori`.
- Enum extension/value 73731951 `Order ForceSync MsgType ori` / `Shopify.Order.ForceSync`.
- Test codeunits 97524 `Shopify ForceSync Tests ori`, 97525 `Shopify ForceSync Stub ori`, 97526 `Shopify ForceSync Fixture ori`.

## Issue 121 help-example regression objects

| Type | ID | Object |
| --- | --- | --- |
| Test Codeunit | 97594 | Shopify Example Tests ori |
| Test PermissionSet | 97594 | SHPFY EXAMPLE TEST ori |

Checked main and all open PRs (none) before allocation. Tests enumerate every Shopify message type and every contract example without executing requests or creating fixtures.

## Issue 119 value-kind regression object

| Type | ID | Object |
| --- | --- | --- |
| Test Codeunit | 97595 | Shopify Value Kind Tests ori |

Checked main and open PRs #126 and #127 (97588) before allocation. The nine types read `shopCode` / `shipmentNo` with `TokenAsText`: a number or boolean is accepted as text and must stay accepted (released contract).

## Microsoft source
Wrapped Microsoft app: Shopify Connector (`ec255f57-31d0-4ca2-b751-f2fa7c745abb`, minimum 28.0.0.0). Source: https://github.com/microsoft/BCApps/tree/main/src/Apps/W1/Shopify
Read it there before designing message types.

## Setup Notifications
Setup notifications live **only** on Bifröst Foundation's `Setup ori` page. This app never raises a `Notification` of its own.
It makes itself known to Foundation by subscribing to `App Registry ori.OnRegisterApps` and calling `AddApp` with this
app's module id, its display name and its setup page id (`0` while the app has no setup page). Follow
`app/src/Common/SubRegistration.Codeunit.al` in Bifrost Subscription Billing.

## Target BC Version
29.0 minimum (application 29.0.0.0, platform 29.0.0.0, runtime 18.0), per Gunnar 26.11.2026.
Deploy and test on the worker's assigned BC 29 tenant.

## Source Control
Platform: GitHub
Organization: businesscentralal
Repository: bc-origo-bifrost-shopify
Default branch: main

## Dependencies
- Bifrost Foundation (`7505e808-6e52-4b96-a328-82573391297a`, 28.0.26.0; the build probes the latest build of core `main` until this app's own release)
- Shopify Connector (Microsoft, 29.0.0.0; application floor 29.0.0.0)

## Naming Rules
- Every object carries the `ori` suffix (AppSource mandatory affix), max 30 characters.
- The brand name "Bifrost" lives in the namespace, the app name ("Bifrost Shopify"), the permission sets and
  user-facing captions - never as an object-name prefix.
- Message type names have three parts: `Domain.Entity.Action`.
- Icelandic captions use "Bifröst".

## Development Standards

This project follows the **Origo BC Development Standards** (https://github.com/OrigoSoftwareSolutions/bc-dev-standards).

Before writing any AL code, load the relevant skills: `origo-bc-al-coding-standards`, `origo-bc-test-writer`, `origo-bc-documentation-writer`.

Key rules always in effect:
- Namespace `Origo.Bifrost.Shopify` at the top of every app file (`Origo.Bifrost.Shopify.Test` in tests)
- XML documentation on every object and non-local procedure
- Bilingual captions (en-US + is-IS) on all user-facing text
- `SetLoadFields` on all record reads
- `Format(guid, 0, 4)` for GUIDs, `Format(value, 0, 9)` / `Evaluate(var, text, 9)` for culture-invariant serialization
- Never use `Format()` / `Evaluate()` on enum values - use `.Names()`, `.Ordinals()`, `.AsInteger()`, `.FromInteger()`
- Implementation = code + tests + documentation (the contract chapters of `Msg Contract ori`)

## Development Environment
- COSMO Alpaca containers are defined in `app/.vscode/launch.json` (git-ignored, the authority for instance ids).
- Compile locally with alc.exe + CodeCop/UICop/AppSourceCop; AL-Go CI is the gate for AppSource affix rules (AS0011).
- `app/AppSourceCop.json` sets `mandatoryAffixes`/`mandatorySuffix` to `ori` and the supported countries.
- Reference implementation: Bifrost Subscription Billing (businesscentralal/bc-origo-bifrost-subscription-billing).

## Message Type Conventions
- One enum extension of Foundation's `Message Type ori` with one value per type, named `Domain.Entity.Action`. These
  keys are the published external API contract and must never be renamed or removed.
- Each type has an Impl codeunit implementing `Msg Interface ori`, `Msg Discovery ori` and `Msg Contract ori`, with
  `TableNo = "Message Argument ori"` and an `OnRun` that runs its own write, as in Bifrost Subscription Billing.
- Errors are returned as `status = Error` with a helpful message; never let an unhandled exception reach the API.

## Test App Rules
- The test app uses Bifröst Foundation's public API only. Run message types through the public `Dispatcher ori`.

## Testing Through the MCP Server
- Keep MCP calls serial - parallel bursts crash the server.

## Issue 86 objects

| Type | ID | Object |
| --- | --- | --- |
| Codeunit | 73731957 | Shopify App Status ori |
| Test Codeunit | 97580 | Shopify App Status Tests ori |
| Test Codeunit | 97581 | Shopify Status Fixture ori |
| Test PermissionSet | 97589 | SHPFY FND READ ori (#131) |
| Test PermissionSet | 97597 | SHPFY FND FULL ori (#131) |
| Test PermissionSet | 97599 | SHPFY SHOP READ ori (#131) |

Main and all open PRs (none) checked before allocation.

## Issue 90 test support objects

| Type | ID | Object |
| --- | --- | --- |
| Test Codeunit | 97582 | Shopify Success Tests ori |
| Codeunit | 97583 | Shopify Success Support ori |
| Test Codeunit | 97584 | Shopify Success Capture ori |
| Codeunit | 97585 | Shopify Success Stub ori |
| Report | 97582 | Shopify Import Mock ori |

Main and all open PRs (none) checked before allocation. A manually bound subscriber to ReportManagement.OnAfterSubstituteReport replaces connector report 30104 with a test-only mock report; the same manual subscriber handles the internal Fulfillment Sync Run connector event; no new production message type or credential state. See `test/MOCK-SUCCESS.md`.

## Role-grant regression objects (#98–#100)

| Type | ID | Object |
| --- | --- | --- |
| Test Codeunit | 97586 | Shopify Invoice Gate Tests ori |
| Test PermissionSet | 97586 | SHPFY NOSHOP ori |
| Test Codeunit | 97596 | Shopify Gate Role Tests ori |

Checked main and the only open Shopify PR (#104 at c59c214); no competing allocation.

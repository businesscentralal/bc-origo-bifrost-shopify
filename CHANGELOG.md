# Changelog

## [29.0.1.0] - Unreleased

### Fixed

- #131: `Help.Apps.Get` answers for a user without this app's permission sets. The status codeunit 73731957 carries its own execute right, and a user without read permission on Shopify shops gets `ready` false and a translated next step that names the permission instead of a permission error. Answers for users who can read the shops are unchanged. New tests in codeunit 97580 and test permission sets 97589, 97597 and 97599. No new app object IDs.
- #124: `Shopify.Refund.CreateCreditMemo` names the cause of the two refusals Microsoft returns without one: refund lines already counted at order import and a pending refund transaction are refused as `PreconditionFailed`. A refusal without any error text says that Business Central gave no reason. New test codeunit 97403.
- #123: Shopify test codeunits 97440 and 97527 dispatch in the test session language without committing, independently of the Bifrost default language. The price-sync refusal test also checks the app sentence in English and Icelandic while preserving the connector's original error text. No new object IDs.

### Maintenance

- #133: CodeCop and UICop run for the app and the test app, and the warnings they show are fixed: the test app no longer hides four rules, and its files are named after their objects. No object, field, public procedure or behaviour changes. No new object IDs.

## [29.0.0.0] - Unreleased

### Changed

- #116: Bifrost Shopify registers with Foundation as not needing outbound HTTP (`HttpRequired` = false; the Shopify Connector makes the API calls under its own setting), so the Foundation setup wizard shows it as "Not needed". Foundation dependency floor 28.0.26.0 (app and tests); the AL-Go build probes the latest build of core `main` until this app's own release. No new object IDs.

### Fixed

- #119: the help of `Shopify.Inventory.Sync`, `Shopify.Company.Add`, `Shopify.Customer.Sync`, `Shopify.Order.Import`, `Shopify.Product.AddItems`, `Shopify.Product.Sync`, `Shopify.Product.SyncImages`, `Shopify.Product.SyncPrices` (`shopCode`) and `Shopify.Fulfillment.Sync` (`shipmentNo`) says that a number or boolean is read as its text, and which values give `InvalidParameterFormat`. Help text only; requests are handled as before. New test codeunit 97595.

- #120: Correct Icelandic import instructions (Flyttu) and overwrite confirmations (yfirskrifun) in Shopify next steps and refusals, including the matching XLIFF translations. No new object IDs.
- #122: the `Shopify.Order.Import` permission test (codeunit 97472) now proves the refusal: the read role gets `PermissionDenied` without reaching the connector or writing orders, and the same request succeeds with the full role, in 1033 and 1039. Test-only; new test permission set 97588 (Execute on `Name/Value Buffer`, which Foundation's daily usage-sync check needs under the lowered roles).
- #121: `Shopify.Product.AddItemsAsVariants` help wraps its example parameters in the complete `type`/`data` request envelope. Every example of every Shopify message type is checked through the public contract interface, including under the Read role. New test codeunit and test permission set 97594.

- #113: Runtime Package workflow synced from core (#1832): a BC major below the app's `application` is skipped with a step-summary line instead of failing. No new object IDs.
- #109: the Alpaca v2.11 container wait no longer hangs when Test reconnects to the container Default already started. A live app-info answer skips the replayed log, which does not contain `Ready for connections!`. Otherwise Test fails after 10 minutes (5 with no new log line) and Default after 20 minutes (10 with no new log line), with a clear message. No new object IDs.
- Test `AutoCreditMemoShopIsRefused` (codeunit 97470) passes an explicit language (1033) for its English call so the suite passes when the Bifrost Setup or company language is Icelandic (#96). No new objects.

### Added

- Test-only deterministic success support for order import and fulfillment sync (#90): real dispatcher and runners, manually bound import-report substitution and internal fulfillment runner seam, bilingual regression coverage, removable screenshot fixture. New test/helper codeunits 97582–97585 and mock report 97582; production contracts are unchanged.

- Reports local Shopify setup to `Help.Apps.Get`: create a shop, then enable at least one shop. Includes bilingual next steps and read-only status checks; Foundation dependency floor 28.0.22.0. New subscriber codeunit 73731957, Dispatcher tests 97580 and removable MCP fixture 97581 (#86).

- `Shopify.Catalog.SyncPrices` (#22): sends prices for selected catalogs with Sync Prices enabled through connector report 30116. Supports catalog, type and Shopify company filters, typed refusals, new skipped-record counts and mock-only tests. Adds codeunits 73732082–73732083, enum extension/value 73732082 (reassigned during the #21 merge to avoid its Catalog.Sync object IDs) and test/helper codeunits 97520–97523.
- Added message type `Shopify.Company.Add` (enum value 73732070, codeunits 73732070/73732071): creates Shopify companies, each with a main contact and a location, from selected Business Central customers (`customerNos`, 1 to 100, `expectedCount` equal to the array length) by running the connector report Shpfy Add Company to Shopify (30113) once per customer; a customer already linked in that shop is `alreadyLinked` and a customer the connector cannot export is `failed` with the connector's text without stopping the others; granted through `SHOPIFY Full ori` (#19). Tests in codeunit 97527 (stand-in 97528, MCP fixture 97529; remapped after #75 merged).
- Added `Shopify.Transaction.SuggestPayments` (#34): fills an existing cash receipt journal batch through connector report 30118 without posting. Typed preflight refusals, exact eligible count, used/unposted transaction exclusion and isolated rollback protect the batch. New enum extension/value and implementation 73732063, runner 73732064, journal navigation guard 73732062; mock-only dispatcher tests 97560, stand-in 97561 and removable MCP fixture 97562. Granted only through `SHOPIFY Full ori`. Merge repair: moved the PR’s implementation/enum value 73732060 → 73732063, runner 73732061 → 73732064 and test objects 97510–97512 → 97560–97562 to avoid the Metafield Sync IDs on main; navigation guard 73732062 is unchanged.

- Add Shopify.Invoice.Sync to export selected posted invoices through connector report 30119 with batch preflight, per-invoice outcomes and mock-only tests. New objects: codeunits 73731955/73731956, enum extension 73731955/value 73731956; test codeunits 97507/97509 and stand-in 97508.

- `Shopify.Location.Sync` (#15): reconciles Shopify locations through Get Locations, preserving retained mappings and deleting stale locations with their mappings (Gunnar’s approved exception). Returns before/after, net, inserted and removed counts; isolates local connector failures. Objects: implementation and enum/value 73732120, runner 73732121, mock Dispatcher tests/stand-in/fixture 97570–97572.
- #28: Add `Shopify.Order.ForceSync` to re-import one existing order with `expectedCount = 1`, refuse the two connector paths that can write to Shopify, and roll back local changes including explicit connector commits and failed-run Shopify logs. New codeunits 73731951/73731952, enum extension/value 73731951, test codeunits 97524/97525/97526.

### Fixed

- Full role enables Shopify.Invoice.Sync using invoice/shop read and Shopify document-link write; posted invoice modification remains code-mediated. Adds exact-role and isolated guard tests (codeunit and test-only permissionset 97586), and the permanent 26-operation Read/Full × English/Icelandic matrix (97596) (#98–#100).

- Full role enables Shopify.Order.MarkAsPaid: SHOPIFY Full ori marker grant RIM → RIMD (approved, #93 ruling 7560658286 item 3) (#100)
- Full role enables Shopify.Fulfillment.Sync: the permission check reads the posted Sales Shipment Header and requires a direct write on Shpfy FulFillment Order Line (granted by Shpfy - Admin), because the connector changes the header only through its indirect grant; help notes name Shpfy - Admin. No permission-set change, no new object IDs (#99)

### Changed

- Tests: 97440 checks the localized missing-URL cause and proves the setup-cause guard with owned VAT fixtures (#94). No new objects.
- Tests: 97450 verifies the full connector LASTERROR cause in explicit English and Icelandic calls; 97453 exposes its stand-in cause (#95, #93). No new objects.
- Test `AutoCreditMemoShopIsRefused` (codeunit 97470) passes an explicit language (1033) for its English call so the suite passes when the Bifrost Setup or company language is Icelandic (#96). No new objects.
- Tests: 97527 no-e-mail cause asserted against the connector's own en-US/is-IS label and logged skip reason (#97). No new objects.

- Raised the floor to Business Central 29.0: version, application and platform 29.0.0.0, runtime 18.0, Shopify Connector 29.0.0.0, and the CI artifacts on 29.0 (main and floor projects; Test Current on 29.1). Gunnar 26.11.2026.

## [28.0.0.0] - Unreleased

### Added
- Added `Shopify.Order.Cancel` (#27): explicit reason, notification, refund, restock and expectedCount = 1 cancel one imported order irreversibly through public `Shpfy Orders.CancelOrder`. Linked BC sales documents and imported order rows remain unchanged. Full-role execution only; mock-only dispatcher tests. New enum extension/value and implementation 73732042, connector runner 73732043; test/mock/fixture codeunits 97503–97506.
- Added `Shopify.Product.AddItemsAsVariants` (#10), enum/implementation 73732050 and runner 73732051. Validates product, shop, all 1–100 items and `expectedCount` before writes; runs report 30117 once per item, stops on refusal and reports earlier successful additions. Duplicate mappings are refused. Granted through `SHOPIFY Full ori`; bilingual refusal text and mock-only dispatcher tests 97500, stand-in 97501 and MCP fixture 97502.

- Added `Shopify.Catalog.Sync` to import company and market catalogs for one enabled shop through report 30115, with typed refusals and rollback on failure. Company catalogs require imported companies; market catalogs work without them. Catalogs absent from Shopify remain locally. Objects: enum/implementation 73732080, runner 73732081; mock-only tests 97533–97535 (#21; reassigned to avoid the merged MarkAsPaid test IDs).
- `Shopify.Metafield.Sync` (#35): loads definitions or sends changed values for one product, variant, customer or company using public connector codeunit 30418. Full permission only; validates shop, owner and expected local row count. Adds enum extension/value and implementation 73732060, runner 73732061, and mock tests/fixtures 97510–97512. Local counts do not imply sent counts; legacy types and empty values follow connector filtering.
- Added message type `Shopify.Payment.Sync` (enum value 73732110, codeunits 73732110/73732111): imports Shopify Payments payouts and payment transactions for one enabled shop by running report Shpfy Sync Payments (30105); granted through `SHOPIFY Full ori` (#32). A connector failure rolls back payout, payment transaction and Shopify log rows from that run, including commits the connector made between its steps. Unchanged counts can also mean the shop has no Shopify Payments account. Tests in codeunits 97550–97552.
- Added `Shopify.Company.Sync` (#18), enum/value and implementation 73732044, rollback runner 73732045: synchronizes companies through connector codeunit 30285, echoes the shop settings and local before/after counts. Only `SHOPIFY Full ori` grants execution. Explicit connector commits stay inside the rollback boundary. Mock dispatcher tests 97513, manual stub 97514, fixture-only MCP stub 97515 and seed/cleanup fixture 97516.
- `Shopify.Customer.Add`: create and link 1–100 selected BC customers through connector report 30112, with expected-count confirmation, existing-link handling and isolated per-customer failures. English help and Icelandic translations included. Objects: enumextension/value and implementation 73732140, runner 73732141; tests/stand-ins/fixture 97590–97593.
- `Shopify.Order.MarkAsPaid` (#26): confirmed, hard-to-undo Shopify payment write through public `Shpfy Orders.MarkAsPaid`; refuses repeats without refreshing the imported order. Enum/value and implementation 73732090; runner 73732091; success-marker table 73732090. Dispatcher tests 97530, mock subscriber 97531 and MCP fixture 97532. Explicit connector commits are ignored inside the rollback runner; a false result rolls back local writes.
- Added `Shopify.Payment.SyncDisputes` (#33): imports new disputes and refreshes open disputes for one enabled shop, returns shop-scoped before/after counts, and rolls back failed imports including explicit connector commits. Unchanged counts can also mean the shop has no Shopify Payments account. New enum/value and implementation 73732046, runner 73732047, tests 97517, mock 97518 and MCP fixture 97519.

- Prepared the first AppSource release with all nine Shopify operations, raised the Foundation minimum to 28.0.15.807 (release 28.0.15); context-sensitive help retains the Shopify app page URL because the app has no pages of its own (#62). No new objects. The release date is set when the release is approved.

- `Shopify.Order.CreateSalesDocument` (enum value 73732020, codeunit 73732020) refuses with `PreconditionFailed` before any change when the order's shop has Return and Refund Process = Auto Create Credit Memo, and the success response adds `documentStatus` (Open, Released, Pending Approval, Pending Prepayment), the same name in every language. Existing request and response fields are unchanged (#59). Tests in codeunit 97470. No new objects.
- Moved Shopify scaffold objects 70013400–70013402 to 73731950–73731952 and the app allocation to 73731950–73732149 (#54). Test objects remain in 97400–97599.
- Moved `Shopify.Order.CreateSalesDocument` enum extension, enum value and codeunit from 70013470 to 73732020 (the #54 mapping); restores the main build after #55 (AL0297) (#56).
- Numbered `Shopify.Fulfillment.Sync` enum extension, enum value and codeunits 73731980/73731981 (the #54 mapping of 70013430/70013431) when merging main into #46 (#29).
- MCP fixture codeunit 97471 now sets the fixture shop's "Order Attributes To Shopify" to false, so `Shopify.Order.CreateSalesDocument` can create the document without asking Shopify for an access token (#56).

- Repository scaffolded from Bifrost Subscription Billing setup.
- Added Foundation app registration, adapter permission roles and registration smoke tests (#1).
- Set application and Shopify Connector minimum versions to 28.0.0.0; validated deployment on bc28-kappi without upgrading the container.

- Bound permission-set captions to 30 characters (70013400–70013402), shortened the Icelandic Full caption, and removed API role extension 70013400 to keep the scaffold aligned with the Subscription Billing roles.
- Added restricted Read/Full registration checks to test codeunit 97400; assertions run after restoring runner permissions.
- Added message type `Shopify.Product.SyncPrices` (enum value 73731990, codeunit 73731990): sends the Business Central prices of one shop's mapped products to Shopify through the connector's own price sync (report Shpfy Sync Products with Only Sync Price); granted through `SHOPIFY Full ori` (#9). Tests in codeunit 97440.
- Added message type `Shopify.Order.Import` (enum value 73731960, codeunits 73731960/73731961): fetches new and changed orders of one Shopify shop and imports and maps them by running report Sync Orders from Shopify (30104); granted through `SHOPIFY Full ori` (#23). Tests in codeunit 97472.
- Added message type `Shopify.Product.CreateItem` (enum value 73731970, codeunits 73731970/73731971): creates and maps Business Central items for the variants of one imported Shopify product through the connector codeunit Shpfy Create Item (30171); granted through `SHOPIFY Full ori` (#8). Tests in codeunit 97420.
- Added message type `Shopify.Refund.CreateCreditMemo` (enum value 73731955, codeunit 73731954): creates the credit memo of an imported Shopify refund through the shop's refund process (Shpfy RetRefProc Cr.Memo, which runs Shpfy Create Sales Doc. Refund 30246); granted through `SHOPIFY Full ori` (#30). Tests in codeunit 97401.
- Added message type `Shopify.Customer.Sync` (enum value 73732000, codeunits 73732000/73732001): imports Shopify customers and updates Shopify customers from Business Central for one shop, as the shop is set up, through the connector codeunit Shpfy Sync Customers (30123), the code behind the Sync action; granted through `SHOPIFY Full ori` (#16). A customer counts as updated or created only when the connector committed its work on it: writes are marked in the internal table `Customer Sync Marker ori` (73732000) inside the connector transaction, so a write a later step rolled back is reported, as are a new Shopify customer whose retrieval failed and an error the connector kept for the last customer. AC04 limit, accepted by Gunnar 21.11.2026 (decision d-20261121-shopify47-customer-sync-contract, option A): the connector does not expose a retrieval failure of an existing Shopify customer, when it fails before anything is written and a later customer succeeds, so that one case still answers Success; the help text (Notes) says so. Tests in codeunits 97450/97451 (stand-ins 97452/97453).
- Added message type `Shopify.Fulfillment.Sync` (enum value 73731980, codeunits 73731980/73731981): sends one posted sales shipment of a Shopify order to Shopify as a fulfillment by running the connector report Sync Shipments To Shopify (30109); granted through `SHOPIFY Full ori` (#29). Tests in codeunit 97430; the live Shopify success path is not covered by container tests.
- Added message type `Shopify.Order.CreateSalesDocument` (enum value 73732020, codeunit 73732020): creates the sales order or invoice of an imported Shopify order by running Shopify's report Shpfy Create Sales Orders (30103) for that one order; granted through `SHOPIFY Full ori` (#24). Tests in codeunits 97470 and 97471.
- Added message type `Shopify.Product.Sync` (enum value 73732010, codeunit 73732010): runs the connector's own product sync for one shop (report Shpfy Sync Products, not the price-only mode) to import products from Shopify and export changed items as the shop is set up; granted through `SHOPIFY Full ori` (#6). Tests in codeunit 97460.
- Added message type `Shopify.Product.AddItems` (enum value 73732040, codeunits 73732040/73732041): adds a selection of Business Central items (`itemNos`, 1 to 100) to one enabled Shopify shop as products by running the connector report Shpfy Add Item to Shopify (30106), the code behind the action Add Items on Shopify Products, with Sync Images and Sync Inventory off; per item the response says Added, AlreadyInShop or NotAdded (skipped by the connector); granted through `SHOPIFY Full ori` (#7). Tests in codeunit 97490 (stand-in 97491 for the live Shopify API, MCP fixture 97492).
- Added message type `Shopify.Product.SyncImages` (enum value 73732100, codeunits 73732100/73732101): imports Shopify product images or exports item pictures for one enabled shop by running the connector report Shpfy Sync Images (30107); the direction follows the shop setting Sync Item Images (`syncDirection` ToShopify or FromShopify), an optional `productIdFilter` limits the products, and a shop with Sync Item Images Disabled is refused with `PreconditionFailed`. Test codeunits 97540-97542 (#12).
- Added message type `Shopify.Inventory.Sync` (enum value 73732030, codeunits 73732030/73732031): sends the stock levels per location of one enabled shop to Shopify by running the connector report Shpfy Sync Stock to Shopify (30102); options `skipImport` and `variantIdFilter`; granted through `SHOPIFY Full ori` (#14). Tests in codeunit 97480.

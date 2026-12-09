# Shopify 29.0.0 release gate — issue 93

**FAILED: the candidate is not cleared for release.**

| Check | Result |
| --- | --- |
| Candidate | `f8107f309c5ecad4ac4c8d515ad7df53f63cd603` |
| Shopify / Tests | 29.0.0.39 |
| Foundation / Foundation Tests | 28.0.22.896 |
| AC01 English suite | 505 executed, 505 passed, 0 failed, 0 errors, 0 skipped |
| AC01 Icelandic suite | 505 executed, 501 passed, 4 failed, 0 errors, 0 skipped |
| AC02 is-IS catalogue | 661 generated units, 661 targets, no gaps or orphan IDs |
| AC03 upgrade | Shop and location mapping retained their IDs and values; ready in both languages |
| AC03 help | Full help for all 26 operations in both languages: 52 successful calls |
| AC03 readiness | No shop / disabled / enabled return app-owned status and false / false / true readiness in both languages |
| AC03 Read role | All 26 operations unavailable in both languages |
| AC03 Full role | 23 operations available and reached input validation; three unavailable in both languages |
| AC04 floors | Both manifests match all five required floors |
| AC05 failure tracking | Separate bugs linked below; three test failures reproduced at the live tag |
| AC06 receipt | No success receipt or handoff: the zero-failure gate is unmet |
| Licence-path checks | NOT_RUN — verified before release, per standing ruling |

[Per-codeunit counts](per-codeunit-counts.csv) list all 57 codeunits, executed/passed/failed/errors/skipped for each language. The run respects each codeunit's declared isolation: 22 codeunits / 309 tests use codeunit isolation, and 35 / 196 require isolation disabled. Test Method Line records were read after each group. An initial empty suite returned zero tests; it was rejected and is excluded from every count above.

## Candidate and package provenance

- [Candidate CI run 47990830800](https://github.com/businesscentralal/bc-origo-bifrost-shopify/actions/runs/47990830800) passed at the full SHA above. Its English result also contains 505 passes and no failures/errors/skips.
- Shopify was rebuilt from the exact candidate source. All 168 AL source files in product and Tests match the candidate. Temporary build manifests set the real build version to 29.0.0.39, including the Tests dependency on that product version. No version containing 2147483647 was used.
- Foundation's released TestApps asset at tag 28.0.22 supplied the released product source and resources. Foundation and its Tests were compiled locally at the real 28.0.22.896 version, from release tag source `9c79c86da18d9540cdd31edafdf1babc9e07e633`. No core-main or 28.0.23 dependency was used for verification.
- The baseline was locally rebuilt from Shopify tag 28.0.0 / `44ea3fd8ee5c18efb26154bf2fab44deae76307a`, with the real 28.0.0.17 version. Its Tests were compiled against that baseline product, not candidate symbols.
- The worker's local-tenant binding requires own compiler output and forbids publishing CI packages. Therefore these checks exercise immutable release/candidate source at the real versions; they are not a binary-signature or AppSource-deployment verification.

Product and Tests compiled with CodeCop, UICop and AppSourceCop: **0 errors, 0 warnings**. Foundation product/Tests and the local harness also compiled with zero errors/warnings. The harness used CodeCop and UICop with no warning suppressions. Existing candidate warning settings were not changed.

## Failures

| Bug | Failure | Baseline classification |
| --- | --- | --- |
| [#94](https://github.com/businesscentralal/bc-origo-bifrost-shopify/issues/94) | 97440 ConnectorFailureIsRefused expects English connector-cause text | Reproduced: 28.0.0.17, 1039, 0 passed / 1 failed |
| [#95](https://github.com/businesscentralal/bc-origo-bifrost-shopify/issues/95) | 97450 FailedRetrievalLeftAsLastErrorIsReported expects English response text | Reproduced: 28.0.0.17, 1039, 0 passed / 1 failed |
| [#96](https://github.com/businesscentralal/bc-origo-bifrost-shopify/issues/96) | 97470 AutoCreditMemoShopIsRefused compares an English sentence | Reproduced: 28.0.0.17, 1039, 0 passed / 1 failed |
| [#97](https://github.com/businesscentralal/bc-origo-bifrost-shopify/issues/97) | 97527 CustomerWithoutEmailIsFailedByConnector expects English connector text | This test codeunit is absent at tag 28.0.0 |
| [#98](https://github.com/businesscentralal/bc-origo-bifrost-shopify/issues/98) | Full does not enable Shopify.Invoice.Sync | Operation absent at tag 28.0.0 |
| [#99](https://github.com/businesscentralal/bc-origo-bifrost-shopify/issues/99) | Full does not enable Shopify.Fulfillment.Sync | Baseline exact-role runtime probe NOT_RUN |
| [#100](https://github.com/businesscentralal/bc-origo-bifrost-shopify/issues/100) | Full does not enable Shopify.Order.MarkAsPaid | Baseline exact-role runtime probe NOT_RUN |

Every pre-existing failure remains a release blocker. No failing assertion was removed, skipped or weakened. The final role probe accumulates all failures before asserting, so all 26 operations are checked. Read uses exact BIFROST Read ori plus Shpfy - Read; Full uses exact BIFROST Full ori plus D365 BUS FULL ACCESS and Shpfy - Admin. Both language cases enforce the same permission boundary. Missing-input dispatches run only for available Full operations, under BlockOutboundRequests; they must return a typed validation/confirmation refusal.

## Upgrade, MCP and UI

| Fixture | Before | After |
| --- | --- | --- |
| Enabled shop X86-STATUS | Shopify 28.0.0.17 | Same SystemId and enabled value at 29.0.0.39 |
| Shop location -93 | BLUE mapping and filter; active | Same SystemId and all configured values |
| Help.Apps.Get | Candidate after upgrade | installedVersion 29.0.0.39, statusSource app, ready true in 1033 and 1039 |

[Upgrade details](upgrade-summary.json), [help summaries](help-summary.json), [readiness cases](status-summary.json), [translation audit](xlf-audit.json), [manifest floors](manifest-floors.json), [source integrity](source-integrity.json) and [role results](role-summary.json) retain the structured evidence.

All BC checks used worker-4's own local BC 29 W1 tenant and CRONUS demo data. No live Shopify store or other external provider was called. The released suite supplies the connector mocks. MCP retrieved the help and readiness contracts in both languages. No product message type was modified by this evidence branch.

Playwright screenshots show the Bifrost Message Types page filtered to the 26 Shopify operations in 1033 and 1039. They exclude the browser URL bar and user account header. The original Icelandic UI preference was restored and the browser context closed. Screenshots are attached to the PR Current state comment.

## Local harness

| Object | Purpose |
| --- | --- |
| 97594 Shopify Gate Language ori | Pins only Shopify test methods to 1039 when company language X93ISL is selected; restores each session language |
| 97595 Shopify Gate Fixture ori | Creates, verifies and removes the explicit upgrade mapping and test language |
| 97596 Shopify Gate Role Tests ori | Enumerates all 26 operations under exact Read/Full roles in both languages |

These objects are **not part of the shipped app or Tests app**. Copy the three AL files and `harness.app.json.example` as `app.json` into an out-of-tree temporary project, compile against owned symbols, and publish only to the assigned own tenant. The marker language and mapping must be removed through the fixture cleanup. Use only the frozen candidate product and Tests for the 505-test suite; do not add the harness to that count.

## Final tenant state

Cleanup removes the gate mapping, X93ISL language and X86-STATUS shop. Read-back confirms zero shops and zero matching location mappings. Company and Bifrost default languages are blank again, and ChangeLog Write Guard is Blocked. Session-source approval was never changed.

The gate apps/harness and Foundation 28.0.22.896 are removed at tenant scope. The worker's original own Foundation and Foundation Tests 28.0.23.0 packages are restored, with the expected own-tenant EULA approval. The disposable Foundation test data was reset. Six packages that were already uninstalled at pickup remain unpublished after the required downgrade reset: ODBC, ODBC Tests, Service Management, Subcontracting, Subscription Billing and Subscription Billing Tests. Microsoft Global apps are unchanged.

The release remains blocked until the seven linked findings are resolved and a successor candidate passes this full gate. This branch does not close #93 and requests no release or success receipt.

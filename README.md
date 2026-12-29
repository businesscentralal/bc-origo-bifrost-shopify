# Bifröst Shopify

**App name:** Bifrost Shopify
**Publisher:** Origo — **Version:** 28.0.0.0 — **Target:** Cloud (BC 28.0 minimum, runtime 17.0)
**App ID:** `61a67425-c1e2-45e1-85b5-9e01488f6c1d` — **Test app ID:** `435aa982-b3bd-4074-8b2a-f30781c17504`
**Object ID range:** 73731950–73732149 (tests 97400–97599) — **Namespace:** `Origo.Bifrost.Shopify`

Bifrost Shopify makes Microsoft's **Shopify Connector** app callable from outside Business Central through
Bifröst message types, so an agent can operate it end to end. It is built on the same basis as
[Bifrost Subscription Billing](https://github.com/businesscentralal/bc-origo-bifrost-subscription-billing).

**Microsoft source:** <https://github.com/microsoft/BCApps/tree/main/src/Apps/W1/Shopify>

**Status:** Shopify Connector operations are registered as Bifröst message types. See the in-app message contracts for supported requests, permissions and effects. `Shopify.Transaction.SuggestPayments` writes cash receipt journal lines through the connector without posting; its runtime help explains eligibility, confirmation count and repeat-call behavior.

## Shopify.Catalog.SyncPrices

`Shopify.Catalog.SyncPrices` sends changed BC prices for catalogs with Sync Prices enabled. It accepts optional catalog, type and Shopify company filters and reports considered catalogs and new skip-log rows. This type requires Shopify Connector 29 or later. Runtime help provides the full request and response contract.

## Shopify.Location.Sync

```json
{"type":"Shopify.Location.Sync","data":{"shopCode":"WEBSHOP"}}
```

Runs Microsoft Get Locations (codeunit 30198) for one enabled shop. Inserts and updates Shopify locations, removes stale locations **and their BC location mappings**, and may update the fulfillment service callback URL in Shopify. Mapping fields on retained locations are preserved. Mapping locations separately remains a `Data.Records.Set` operation.

The response contains `status`, `shopCode`, `locationsBefore`, `locationsAfter`, `netChange`, `inserted` and `removed`. Counts compare local location IDs for the selected shop; one insertion plus one removal gives `netChange: 0`, `inserted: 1`, `removed: 1`. Repeating a call without Shopify changes is idempotent. Connector failure returns `BusinessCentralError` and rolls back local changes; completed Shopify callback updates cannot be rolled back. Requires `SHOPIFY Full ori` and Microsoft Shopify Connector permissions. Runtime help provides Overview, Notes and Examples.

## Shopify.Catalog.Sync

`Shopify.Catalog.Sync` imports company and market catalogs for one enabled shop (`shopCode`).
It returns `status`, `shopCode`, `catalogsBefore` and `catalogsAfter`. Run `Shopify.Company.Sync`
first to include company catalogs; market catalogs are imported without companies. Repeated calls
update existing rows. Catalogs absent from Shopify remain locally, and market relations are rebuilt
for returned market catalogs. The operation writes only to Business Central and requires
`SHOPIFY Full ori` plus Microsoft Shopify permissions. A failed run rolls back its local changes.
Use `Help.Implementation.Get` for the full contract, refusals and examples.

## Shopify.Payment.SyncDisputes

`Shopify.Payment.SyncDisputes` imports new disputes and refreshes open disputes for one enabled shop:

```json
{"type":"Shopify.Payment.SyncDisputes","data":{"shopCode":"WEBSHOP"}}
```

It returns `status`, `shopCode`, `disputesBefore` and `disputesAfter`. Repeated calls are idempotent.
Unchanged counts can also mean the shop has no Shopify Payments account. Connector errors roll back
dispute changes and Shopify log entries from the failed run. Callers need `SHOPIFY Full ori` and
Microsoft Shopify Connector permissions. Runtime help supplies the full contract, notes and examples.

---

## Shopify.Customer.Add

```json
{"type":"Shopify.Customer.Add","data":{"shopCode":"WEBSHOP","customerNos":["C00010"],"expectedCount":1}}
```

Creates and links selected Business Central customers through connector report 30112. Use `Help.MessageType.Get` for its runtime contract. Use an enabled shop with a configured positive Shop Id, 1–100 distinct customer numbers and a matching integer `expectedCount`. Callers need `SHOPIFY Full ori` and Microsoft Shopify customer permissions. Existing links in the selected shop return `alreadyLinked`; repeating a completed call creates no duplicate.

The response reports `requested`, `created`, `alreadyLinked`, `failed` and one result per customer with its Shopify ID. Failed customers include the connector error or fresh skipped-record reason and do not stop the others. Local writes roll back separately for each failed customer; completed Shopify requests cannot be rolled back. After a connection failure, check Shopify before retrying. Runtime help contains the complete English Overview, Notes, Examples and error contract; labels and refusals support English and Icelandic.

## Shopify.Metafield.Sync

```json
{"type":"Shopify.Metafield.Sync","data":{"shopCode":"WEBSHOP","direction":"SendValues","ownerType":"Product","ownerId":123,"expectedCount":2}}
```

Use `GetDefinitions` to load one owner's metafield definitions into Business Central, or `SendValues` to send changed values to Shopify. Required keys are `shopCode`, `direction`, `ownerType` (`Product`, `Variant`, `Customer` or `Company`) and a positive Shopify `ownerId`. `SendValues` also requires `expectedCount` to match all local metafield rows for that owner. Both directions are idempotent for unchanged data.

The shop must be enabled and the owner must belong to that shop. Callers need `SHOPIFY Full ori` and Microsoft Shopify permissions. Edit values separately with `Data.Records.Set`. The response includes `status`, the four target keys, `metafieldsBefore` and `metafieldsAfter`. Counts describe local rows, including unsent rows. Connector 28 excludes legacy `string`/`integer` types and empty values from bulk sending; Money values must use the shop currency. Local runner writes roll back on refusal; completed Shopify requests cannot be rolled back.

The public `Shpfy Metafields` API (30418) is wrapped by implementation/enum value 73732060 and runner 73732061. Mock dispatcher tests 97510, stand-in 97511 and fixture 97512 cover both directions, all owners, refusals and rollback. Unknown keys are rejected by Foundation as `UnknownParameter` before dispatch. Runtime help contains the full English Overview, Notes, Examples and error contract; captions and refusals support English and Icelandic.

## Shopify.Payment.Sync

```json
{"type":"Shopify.Payment.Sync","data":{"shopCode":"WEBSHOP"}}
```

Imports Shopify Payments payouts and payment transactions for one enabled shop through report Shpfy Sync Payments (30105). The response is `status`, `shopCode`, `payoutsBefore`, `payoutsAfter`, `paymentTransactionsBefore` and `paymentTransactionsAfter`. Repeated calls are idempotent. Unchanged counts can also mean the shop has no Shopify Payments account. Nothing is sent to Shopify and no ledger entry is posted. A connector failure returns `BusinessCentralError` with the connector text, and payout, payment transaction and Shopify log rows from that run are rolled back, including commits the connector made between its steps. Callers need `SHOPIFY Full ori`.

## Object ranges

| Object | Range |
| --- | --- |
| App (`app/`) | 73731950-73732149 |
| Test app (`test/`) | 97400-97599 |

---

## Export posted invoices to Shopify

```json
{"type":"Shopify.Invoice.Sync","data":{"shopCode":"WEBSHOP","invoiceNos":["INV-1001"],"expectedCount":1}}
```

Creates real completed, fulfilled Shopify orders through connector report 30119. Enable the shop and
Posted Invoice Sync, configure Payment Terms Mapping, and grant SHOPIFY Full ori plus the Microsoft
Shopify and posted invoice permissions. The entire selection is checked before export begins.
Inspect each result: exported, skipped, failed or notExportable. Repeated calls skip positive order IDs;
negative IDs are reported without reset or retry. External Shopify orders cannot be undone by a BC rollback.
The discovery help includes Overview, Notes and Examples.

## Documentation

All public documentation lives in the [businesscentralal/bifrost](https://github.com/businesscentralal/bifrost)
site repository and is published at <https://docs.bifrost.origo.is>.

| What | Where |
| --- | --- |
| Product documentation | <https://docs.bifrost.origo.is/en-us/shopify/> |
| Bifröst documentation home | <https://docs.bifrost.origo.is> |
| Release notes | [CHANGELOG.md](CHANGELOG.md) |

---

## Dependencies

| App | ID | Publisher | Version |
| --- | --- | --- | --- |
| Bifrost Foundation | `7505e808-6e52-4b96-a328-82573391297a` | Origo | 28.0.15.807 |
| Shopify Connector | `ec255f57-31d0-4ca2-b751-f2fa7c745abb` | Microsoft | 28.0.0.0 |

---

## Repository layout

| Folder | Content |
| --- | --- |
| `app/` | The AppSource app (`Bifrost Shopify`), registration and permission roles |
| `test/` | Test app (`Bifrost Shopify - Tests`) |
| `tools/` | Pipeline guard scripts |
| `.AL-Go/`, `.github/`, `.alpaca/` | AL-Go for GitHub / COSMO Alpaca pipeline configuration |

| `Shopify.Order.ForceSync` | Re-imports one existing order with expectedCount = 1; overwrites local order data, refuses Shopify write paths, and rolls back failed runs. |

`Shopify.Company.Sync` synchronizes one shop’s B2B companies and BC customer links according to its company settings. Call with `{"shopCode":"WEBSHOP"}`; the response echoes import/export settings and local company counts. Full permission is required. The runtime contract supplies Overview, Notes and Examples.

`Help.Apps.Get` reports this app's setup status: create a Shopify shop, then enable it; the check reads local setup without contacting Shopify. A caller without read permission on Shopify shops gets `ready` false and a next step that names the missing permission.

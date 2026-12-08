# Capture mocked Shopify success

1. Compile and tenant-publish Foundation, Foundation Tests, this product app and this test app on **your own BC 29 demo tenant**. Approve the test EULA through `Test.Eula.Set {"approved":true}`. Use locally compiled packages.
2. Run codeunit **97582**, `Shopify Success Tests ori`, for regression checks. It exercises both LCIDs, then removes its reserved data.
3. For English screenshots run only **97584 / CaptureEnglish**, with test isolation **Disabled** (runner 130451). For Icelandic use only **CaptureIcelandic**. Example Origo MCP arguments:

   ```json
   {"mode":"local","tenant":"<your-owned-tenant>","testCodeunit":"97584","testFunction":"CaptureEnglish","testIsolation":"Disabled","companyName":"<your-demo-company>"}
   ```

4. Open the BC Web Client on that same owned tenant; set the UI language to English (1033) or Icelandic (1039). Search for **Shopify Orders** and filter Shop Code to **XMOCK90**. Orders **909000001 / XMOCK90-1** and **909000002 / XMOCK90-2** and their lines are created by the mock import. Open **Posted Sales Shipments**, filter No. to **XMOCK90-S1** and inspect its Shopify fulfillment Id **909000101**. The matching row in **Shpfy Order Fulfillment** (30111) belongs to order **909000001**. Use personalization if the Shopify field is hidden.
5. Label screenshots **mocked connector result**. The helper invokes the existing `Shopify.Order.Import` and `Shopify.Fulfillment.Sync` through the public dispatcher and their real runners. A manually bound subscriber replaces connector report 30104 with test report 97582 and handles the internal `Fulfillment Sync Run ori.OnBeforeRunConnector` event to create local stand-in records; this proves the wrapper success paths, not Shopify connectivity or connector internals. There is no provider connection, credential write, new production message or production success override.
6. Run only **97584 / CleanupCapture** with isolation Disabled after capture (including after a failed capture). It deletes only the helper's reserved shop, two orders, their lines, shipment/line and fulfillment, then asserts they are absent. Do not run the entire capture codeunit for screenshots: its cleanup method removes the evidence.

The mock is active only inside tests that explicitly bind the manual substitution subscriber. A separate MCP call to either production operation does **not** inherit it. Do not call the live operations separately for these screenshots. Do not use the reserved `XMOCK90` records for other work.

## Taktu skjámyndir af prufuniðurstöðu

1. Settu upp eigin þýdda Foundation-, Foundation Tests-, Shopify- og Shopify Tests-pakka á **eigin BC 29 prufuleigjanda**. Samþykktu prufu-EULA með `Test.Eula.Set {"approved":true}`.
2. Keyrðu kóðaeiningu **97582** fyrir sjálfvirk próf á ensku (1033) og íslensku (1039); prófin hreinsa prufugögnin.
3. Keyrðu eingöngu **97584 / CaptureEnglish** eða **CaptureIcelandic**, með einangrun prófa **Disabled** (130451). Dæmið hér að ofan sýnir MCP-breytur; notaðu eigin leigjanda og prufufyrirtæki.
4. Opnaðu vefbiðlara sama leigjanda og veldu viðeigandi tungumál. Finndu Shopify-pantanir fyrir verslun **XMOCK90**: pantanir **909000001 / XMOCK90-1** og **909000002 / XMOCK90-2** ásamt línum. Finndu bókaða söluafhendingu **XMOCK90-S1**, með Shopify-afgreiðslunúmer **909000101**; samsvarandi færsla í töflu **30111** tilheyrir pöntun **909000001**. Birtu falinn Shopify-reit með sérstillingu ef þörf er á.
5. Merktu skjámyndir **niðurstaða með prufutengli**. Raunverulegur miðlari og keyrslukóðaeiningar eru notuð, en handvirkt tengdur prófaáskrifandi leysir Shopify-skýrslu **30104** af hólmi með prófskýrslu **97582** og annast innri prófunaratburðinn `Fulfillment Sync Run ori.OnBeforeRunConnector`. Þetta sannar árangursleið hjúpsins, ekki tengingu við Shopify eða innri virkni tengilsins. Engin auðkenni eru skrifuð og engin köll fara til Shopify.
6. Keyrðu eingöngu **97584 / CleanupCapture**, með einangrun **Disabled**, eftir skjámyndatöku eða misheppnaða keyrslu. Hreinsun fjarlægir aðeins frátekin prufugögn og staðfestir að þau séu farin.

Prufuskýrslurnar gilda aðeins í prófuninni. Sérstakt MCP-kall á framleiðsluaðgerðirnar notar þau ekki; ekki keyra slíkt kall fyrir skjámyndir. Ekki nota frátekin **XMOCK90** gögn í aðra vinnu.

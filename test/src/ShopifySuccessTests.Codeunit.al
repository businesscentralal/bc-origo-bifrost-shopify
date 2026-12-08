namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Microsoft.Sales.History;
using Origo.Bifrost;
using Origo.Bifrost.Shopify;
using System.TestLibraries.Utilities;

/// <summary>Issue #90: dispatcher success and boundary tests with manually bound connector-report substitution.</summary>
codeunit 97582 "Shopify Success Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;

    var
        Support: Codeunit "Shopify Success Support ori";
        Assert: Codeunit "Library Assert";
        ConnectorStub: Codeunit "Shopify Success Stub ori";

    /// <summary>Imports new orders and creates a new fulfillment through the real dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC01_NewOrdersAndFulfillmentEnglish()
    begin
        // Story #90, AC01/02 | Time: no date assumptions | Risk: real dispatcher and runners.
        VerifySuccess(1033);
    end;

    /// <summary>Imports new orders and creates a new fulfillment through the real dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC01_NewOrdersAndFulfillmentIcelandic()
    begin
        // Story #90, AC01/02 | Time: no date assumptions | Risk: real dispatcher and runners.
        VerifySuccess(1039);
    end;

    /// <summary>The real runner validates the newly created fulfillment independently of dispatcher error handling.</summary>
    [Test]
    procedure Scenario_AC02_RunnerCreatesFulfillment()
    var
        SyncRun: Codeunit "Fulfillment Sync Run ori";
    begin
        // Story #90, AC02 | Time: no date assumptions | Risk: seam and real positive-ID guard.
        Support.Seed();
        Support.ImportOrders();
        Commit();
        Clear(ConnectorStub);
        BindSubscription(ConnectorStub);
        SyncRun.SetShipmentNo('XMOCK90-S1');
        if not SyncRun.Run() then
            Error('Mock fulfillment runner failed: %1', GetLastErrorText());
        Assert.AreEqual(1, ConnectorStub.GetFulfillmentCalls(), 'The real runner reaches the bound seam.');
        UnbindSubscription(ConnectorStub);
        Support.Cleanup();
        Support.AssertClean();
    end;

    /// <summary>Malformed requests are refused before either connector report runs in both languages.</summary>
    [Test]
    procedure Scenario_AC03_InvalidInputDoesNotRunConnector()
    var
        Response: JsonObject;
        PreviousLanguage: Integer;
        LanguageId: Integer;
    begin
        // Story #90, AC03 | Time: no date assumptions | Risk: None.
        Support.Seed();
        Clear(ConnectorStub);
        BindSubscription(ConnectorStub);
        PreviousLanguage := GlobalLanguage();
        foreach LanguageId in Languages() do begin
            GlobalLanguage(LanguageId);
            Response := Support.Execute("Message Type ori"::"Shopify.Order.Import", '{}');
            Assert.AreEqual('MissingParameter', Support.ReadText(Response, 'code'), 'Import requires shopCode.');
            Response := Support.Execute("Message Type ori"::"Shopify.Fulfillment.Sync", '{"shipmentNo":""}');
            Assert.AreEqual('InvalidParameterFormat', Support.ReadText(Response, 'code'), 'Fulfillment requires a nonempty shipmentNo.');
        end;
        GlobalLanguage(PreviousLanguage);
        Assert.AreEqual(0, ConnectorStub.GetImportCalls(), 'Invalid import never selects the connector.');
        Assert.AreEqual(0, ConnectorStub.GetFulfillmentCalls(), 'Invalid fulfillment never selects the connector.');
        UnbindSubscription(ConnectorStub);
        Support.Cleanup();
        Support.AssertClean();
    end;

    /// <summary>A second import does not duplicate existing orders in either language.</summary>
    [Test]
    procedure Scenario_AC04_ReimportDoesNotDuplicateOrders()
    var
        Response: JsonObject;
        PreviousLanguage: Integer;
        LanguageId: Integer;
    begin
        // Story #90, AC04 | Time: no date assumptions | Risk: None.
        PreviousLanguage := GlobalLanguage();
        foreach LanguageId in Languages() do begin
            Support.Seed();
            Clear(ConnectorStub);
            BindSubscription(ConnectorStub);
            GlobalLanguage(LanguageId);
            Response := Support.Execute("Message Type ori"::"Shopify.Order.Import", '{"shopCode":"XMOCK90"}');
            Support.AssertImported(Response);
            Response := Support.Execute("Message Type ori"::"Shopify.Order.Import", '{"shopCode":"XMOCK90"}');
            Assert.AreEqual('Success', Support.ReadText(Response, 'status'), 'Repeat import succeeds.');
            Assert.AreEqual('2', Support.ReadText(Response, 'ordersBefore'), 'Existing orders counted.');
            Assert.AreEqual('2', Support.ReadText(Response, 'ordersAfter'), 'No duplicates.');
            UnbindSubscription(ConnectorStub);
            Support.Cleanup();
            Support.AssertClean();
        end;
        GlobalLanguage(PreviousLanguage);
    end;

    /// <summary>A connector report that creates no fulfillment cannot produce a successful response.</summary>
    [Test]
    procedure Scenario_AC05_NoFulfillmentIsRefused()
    var
        Shipment: Record "Sales Shipment Header";
        Response: JsonObject;
        PreviousLanguage: Integer;
        LanguageId: Integer;
    begin
        // Story #90, AC05 | Time: no date assumptions | Risk: runner positive-ID guard.
        PreviousLanguage := GlobalLanguage();
        foreach LanguageId in Languages() do begin
            Support.Seed();
            Clear(ConnectorStub);
            ConnectorStub.ReturnEmptyFulfillment();
            BindSubscription(ConnectorStub);
            GlobalLanguage(LanguageId);
            Response := Support.Execute("Message Type ori"::"Shopify.Order.Import", '{"shopCode":"XMOCK90"}');
            Support.AssertImported(Response);
            Response := Support.Execute("Message Type ori"::"Shopify.Fulfillment.Sync", '{"shipmentNo":"XMOCK90-S1"}');
            Assert.AreEqual('BusinessCentralError', Support.ReadText(Response, 'code'), 'Zero Id is refused by the real runner.');
            Assert.AreEqual('Error', Support.ReadText(Response, 'status'), 'Empty connector result is an error.');
            if LanguageId = 1033 then
                Assert.IsTrue(Support.ReadText(Response, 'error').Contains('Shopify did not create a fulfillment for shipment XMOCK90-S1.'), 'The real NoFulfillmentErr must reach the dispatcher.')
            else
                Assert.IsTrue(Support.ReadText(Response, 'error').Contains('Shopify bjó ekki til afgreiðslu fyrir vöruafhendingu XMOCK90-S1.'), 'The Icelandic NoFulfillmentErr must reach the dispatcher.');
            Shipment.SetLoadFields("Shpfy Fulfillment Id");
            Shipment.Get('XMOCK90-S1');
            Assert.AreEqual(0L, Shipment."Shpfy Fulfillment Id", 'No fulfillment stored.');
            UnbindSubscription(ConnectorStub);
            Support.Cleanup();
            Support.AssertClean();
        end;
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure VerifySuccess(LanguageId: Integer)
    var
        Shipment: Record "Sales Shipment Header";
        Fulfillment: RecordRef;
        Response: JsonObject;
        PreviousLanguage: Integer;
    begin
        // [GIVEN] An empty mock shop and a new unfulfilled shipment; no provider connection.
        Support.Seed();
        Clear(ConnectorStub);
        BindSubscription(ConnectorStub);
        Shipment.SetLoadFields("Shpfy Fulfillment Id");
        Shipment.Get('XMOCK90-S1');
        Assert.AreEqual(0L, Shipment."Shpfy Fulfillment Id", 'Shipment starts unfulfilled.');
        Fulfillment.Open(30111);
        Fulfillment.Field(1).SetRange(909000101);
        Assert.IsTrue(Fulfillment.IsEmpty(), 'The fulfillment does not exist before dispatch.');
        Fulfillment.Close();
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        // [WHEN] The existing message types run through their real dispatcher and runners.
        Response := Support.Execute("Message Type ori"::"Shopify.Order.Import", '{"shopCode":"XMOCK90"}');
        // [THEN] New orders and lines exist, not just a success response.
        Support.AssertImported(Response);
        Assert.AreEqual(1, ConnectorStub.GetImportCalls(), 'Real import runner invoked connector report 30104.');
        Response := Support.Execute("Message Type ori"::"Shopify.Fulfillment.Sync", '{"shipmentNo":"XMOCK90-S1"}');
        Support.AssertFulfilled(Response);
        Assert.AreEqual(1, ConnectorStub.GetFulfillmentCalls(), 'Real fulfillment runner reached its connector boundary.');
        Response := Support.Execute("Message Type ori"::"Shopify.Fulfillment.Sync", '{"shipmentNo":"XMOCK90-S1"}');
        Assert.AreEqual('PreconditionFailed', Support.ReadText(Response, 'code'), 'Repeat fulfillment is refused.');
        Assert.AreEqual(1, ConnectorStub.GetFulfillmentCalls(), 'Repeat request never reaches the connector.');
        GlobalLanguage(PreviousLanguage);
        UnbindSubscription(ConnectorStub);
        Support.Cleanup();
        Support.AssertClean();
    end;

    local procedure Languages() LanguageIds: List of [Integer]
    begin
        LanguageIds.Add(1033);
        LanguageIds.Add(1039);
    end;
}

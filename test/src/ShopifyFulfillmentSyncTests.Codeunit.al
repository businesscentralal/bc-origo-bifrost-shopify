namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Microsoft.Sales.History;
using Origo.Bifrost;
using Origo.Bifrost.Shopify;
using System.TestLibraries.Utilities;

/// <summary>
/// Issue #29: Shopify.Fulfillment.Sync refusals and permissions. The success path calls the live Shopify GraphQL API,
/// which a container cannot reach; it is not covered here and is reported as unverified.
/// </summary>
codeunit 97430 "Shpfy Fulfill Sync Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        ShipmentNoTok: Label 'BIFT29-S1', Locked = true;
        ShopCodeTok: Label 'BIFT29', Locked = true;
        Role: Option Full,Read,FullMinus,NoHeader;

    /// <summary>A request without shipmentNo is refused with MissingParameter and changes nothing.</summary>
    [Test]
    procedure MissingKeyIsRefused()
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := ExecuteRaw('{}');
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Missing key status.');
        Assert.AreEqual('MissingParameter', ReadText(Response, 'code'), 'Missing key code.');
        Assert.AreEqual('shipmentNo', ReadText(Response, 'parameter'), 'Missing key parameter.');
    end;

    /// <summary>An unknown key is refused as UnknownParameter.</summary>
    [Test]
    procedure UnknownKeyIsRefused()
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := ExecuteRaw('{"shipmentNo":"X","bogus":true}');
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Unknown key status.');
        Assert.AreEqual('UnknownParameter', ReadText(Response, 'code'), 'Unknown key code.');
    end;

    /// <summary>A shipment that does not exist is refused as RecordNotFound.</summary>
    [Test]
    procedure UnknownShipmentIsRefused()
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := Execute('BIFT29-NONE');
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Unknown shipment status.');
        Assert.AreEqual('RecordNotFound', ReadText(Response, 'code'), 'Unknown shipment code.');
    end;

    /// <summary>A shipment not created from a Shopify order is refused and left untouched.</summary>
    [Test]
    procedure NonShopifyShipmentIsRefused()
    begin
        AssertPreconditionRefusal(0, true, true, 0);
    end;

    /// <summary>A shipment that already has a fulfillment is refused and keeps its Id.</summary>
    [Test]
    procedure AlreadySentShipmentIsRefused()
    begin
        AssertPreconditionRefusal(930000029, true, true, 777);
    end;

    /// <summary>A shipment without item lines is refused and not marked as skipped.</summary>
    [Test]
    procedure ShipmentWithoutLinesIsRefused()
    begin
        AssertPreconditionRefusal(930000029, false, true, 0);
    end;

    /// <summary>A shipment whose Shopify order is not imported is refused.</summary>
    [Test]
    procedure ShipmentWithoutImportedOrderIsRefused()
    begin
        AssertPreconditionRefusal(930000029, true, false, 0);
    end;

    /// <summary>The connector report itself fails when the Shopify shop is not reachable and the shipment keeps Fulfillment Id 0.</summary>
    [Test]
    procedure ShopifyFailureLeavesShipmentUnchanged()
    var
        SalesShipmentHeader: Record "Sales Shipment Header";
        SalesShipmentFilter: Record "Sales Shipment Header";
        SyncReport: Report "Shpfy Sync Shipm. to Shopify";
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        SalesShipmentFilter.SetRange("No.", ShipmentNoTok);
        SyncReport.SetTableView(SalesShipmentFilter);
        SyncReport.UseRequestPage(false);
        asserterror SyncReport.RunModal();
        Assert.AreNotEqual('', GetLastErrorText(), 'The failure has a text.');
        SalesShipmentHeader.Get(ShipmentNoTok);
        Assert.IsTrue(SalesShipmentHeader."Shpfy Fulfillment Id" = 0, 'No partial marker is stored.');
        Cleanup();
    end;

    /// <summary>A caller without the app permissions is refused and the shipment is unchanged.</summary>
    [Test]
    procedure CallerWithoutPermissionIsRefused()
    var
        SalesShipmentHeader: Record "Sales Shipment Header";
        Response: JsonObject;
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
        Response := Execute(ShipmentNoTok);
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.AreNotEqual('Success', ReadText(Response, 'status'), 'Caller without permission must be refused.');
        SalesShipmentHeader.Get(ShipmentNoTok);
        Assert.IsTrue(SalesShipmentHeader."Shpfy Fulfillment Id" = 0, 'Shipment unchanged without permission.');
        Cleanup();
    end;

    /// <summary>#99 AC01: exact Full in 1033 enables the message type.</summary>
    [Test]
    procedure Scenario_AC01_FullRoleEnabledEnglish()
    begin
        AssertEnabledInLanguage(1033);
    end;

    /// <summary>#99 AC02: exact Full in 1039 enables the message type.</summary>
    [Test]
    procedure Scenario_AC02_FullRoleEnabledIcelandic()
    begin
        AssertEnabledInLanguage(1039);
    end;

    /// <summary>#99 AC03: exact Read does not enable the message type.</summary>
    [Test]
    procedure Scenario_AC03_ReadRoleDisabled()
    var
        Impl: Codeunit "Fulfillment Sync Impl ori";
        Enabled: Boolean;
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        ApplyRole(Role::Read);
        Enabled := Impl.IsEnabled();
        Assert.IsFalse(Enabled, 'Exact Read must not enable Shopify.Fulfillment.Sync.');
    end;

    /// <summary>#99 AC04: Full-minus (Shpfy - Read instead of Shpfy - Admin) is refused with PermissionDenied.</summary>
    [Test]
    procedure Scenario_AC04_NoLineWriteRefused()
    var
        Response: JsonObject;
    begin
        Response := RunFullMinusRequest();
        Assert.AreEqual('PermissionDenied', ReadText(Response, 'code'), 'Full-minus is refused.');
    end;

    /// <summary>#99 AC05: the Full-minus refusal names shipmentNo.</summary>
    [Test]
    procedure Scenario_AC05_NoLineWriteParameter()
    var
        Response: JsonObject;
    begin
        Response := RunFullMinusRequest();
        Assert.AreEqual('shipmentNo', ReadText(Response, 'parameter'), 'Full-minus refusal parameter.');
    end;

    /// <summary>#99 AC06: the Full-minus refusal never reaches the connector seam.</summary>
    [Test]
    procedure Scenario_AC06_RefusalSkipsConnector()
    var
        FulfillmentOrderLine: Record "Shpfy FulFillment Order Line";
        Stub: Codeunit "Shopify Success Stub ori";
        Response: JsonObject;
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        ApplyRole(Role::FullMinus);
        Assert.IsFalse(FulfillmentOrderLine.WritePermission(), 'Guard: Full-minus must not grant the fulfillment order line write.');
        BindSpy(Stub);
        Response := Execute(ShipmentNoTok);
        UnbindSubscription(Stub);
        Assert.AreEqual('PermissionDenied', ReadText(Response, 'code'), 'Full-minus is refused.');
        Assert.AreEqual(0, Stub.GetFulfillmentCalls(), 'The refusal does not reach the connector seam.');
        Assert.AreEqual(0, Stub.GetHandledCalls(), 'The connector stand-in never completed.');
    end;

    /// <summary>#99 AC07: the Full-minus refusal leaves the shipment without a fulfillment.</summary>
    [Test]
    procedure Scenario_AC07_RefusalWritesNothing()
    var
        SalesShipmentHeader: Record "Sales Shipment Header";
        Response: JsonObject;
    begin
        Response := RunFullMinusRequest();
        Assert.AreEqual('PermissionDenied', ReadText(Response, 'code'), 'Full-minus is refused.');
        SalesShipmentHeader.Get(ShipmentNoTok);
        Assert.IsTrue(SalesShipmentHeader."Shpfy Fulfillment Id" = 0, 'The refused shipment keeps Fulfillment Id 0.');
    end;

    /// <summary>#99 AC08: exact Full with an empty request gets MissingParameter.</summary>
    [Test]
    procedure Scenario_AC08_FullRoleMissingCode()
    var
        Response: JsonObject;
    begin
        Response := RunFullEmptyRequest();
        Assert.AreEqual('MissingParameter', ReadText(Response, 'code'), 'Exact Full reaches input validation.');
    end;

    /// <summary>#99 AC09: the exact Full missing-parameter refusal names shipmentNo.</summary>
    [Test]
    procedure Scenario_AC09_FullRoleMissingParameter()
    var
        Response: JsonObject;
    begin
        Response := RunFullEmptyRequest();
        Assert.AreEqual('shipmentNo', ReadText(Response, 'parameter'), 'Missing parameter name.');
    end;

    /// <summary>#99 AC10: exact Full with a valid request reaches the connector seam once.</summary>
    [Test]
    procedure Scenario_AC10_FullRoleReachesConnectorSeam()
    var
        Stub: Codeunit "Shopify Success Stub ori";
        Response: JsonObject;
    begin
        RunFullValidRequest(Stub, Response);
        Assert.AreEqual(1, Stub.GetFulfillmentCalls(), 'Exact Full reaches the connector seam once.');
        Assert.AreEqual(1, Stub.GetHandledCalls(), 'The connector stand-in completed once.');
    end;

    /// <summary>#99 AC11: the AC10 run ends in the runner's no-fulfillment error, not a permission refusal.</summary>
    [Test]
    procedure Scenario_AC11_FullRoleSeamResultCode()
    var
        Stub: Codeunit "Shopify Success Stub ori";
        Response: JsonObject;
    begin
        RunFullValidRequest(Stub, Response);
        Assert.AreEqual('BusinessCentralError', ReadText(Response, 'code'), 'The empty connector result is a Business Central error.');
        Assert.AreNotEqual('PermissionDenied', ReadText(Response, 'code'), 'Exact Full is not refused for permissions.');
        Assert.IsTrue(ReadText(Response, 'error').Contains('Shopify did not create a fulfillment for shipment BIFT29-S1'), 'The message is the runner no-fulfillment error.');
    end;

    /// <summary>#99 AC12: the help notes name the Shpfy - Admin prerequisite.</summary>
    [Test]
    procedure Scenario_AC12_NotesNamePrerequisite()
    var
        Impl: Codeunit "Fulfillment Sync Impl ori";
        Notes: Text;
    begin
        Impl.GetNotes(Notes);
        Assert.IsTrue(Notes.Contains('Shpfy - Admin'), 'Notes name Shpfy - Admin.');
    end;

    /// <summary>#99 AC13: the old vague permission text is gone from the help notes.</summary>
    [Test]
    procedure Scenario_AC13_NotesOldTextGone()
    var
        Impl: Codeunit "Fulfillment Sync Impl ori";
        Notes: Text;
    begin
        Impl.GetNotes(Notes);
        Assert.IsFalse(Notes.Contains('for shipments and fulfillments'), 'The old permission text is gone.');
    end;

    /// <summary>#99 AC20: without Sales Shipment Header read the request is refused before any shipment access.</summary>
    [Test]
    procedure Scenario_AC20_NoHeaderReadRefused()
    var
        SalesShipmentHeader: Record "Sales Shipment Header";
        FulfillmentOrderLine: Record "Shpfy FulFillment Order Line";
        ShopifyOrderHeader: Record "Shpfy Order Header";
        Shop: Record "Shpfy Shop";
        Stub: Codeunit "Shopify Success Stub ori";
        Response: JsonObject;
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        ApplyRole(Role::NoHeader);
        Assert.IsFalse(SalesShipmentHeader.ReadPermission(), 'Guard: No-header has no Sales Shipment Header read.');
        Assert.IsTrue(FulfillmentOrderLine.WritePermission(), 'Guard: No-header writes fulfillment order lines.');
        Assert.IsTrue(ShopifyOrderHeader.ReadPermission(), 'Guard: No-header reads Shopify orders.');
        Assert.IsTrue(Shop.ReadPermission(), 'Guard: No-header reads Shopify shops.');
        BindSpy(Stub);
        Response := Execute(ShipmentNoTok);
        UnbindSubscription(Stub);
        Assert.AreEqual('PermissionDenied', ReadText(Response, 'code'), 'No-header is refused.');
        Assert.AreEqual('shipmentNo', ReadText(Response, 'parameter'), 'No-header refusal parameter.');
        Assert.AreEqual(0, Stub.GetFulfillmentCalls(), 'The refusal does not reach the connector seam.');
    end;

    /// <summary>#99: last test; removes the committed fixture left by the restrictive tests and proves it is gone.</summary>
    [Test]
    procedure ZZ_FixtureRemoved()
    var
        Shop: Record "Shpfy Shop";
        OrderHeader: Record "Shpfy Order Header";
        SalesShipmentHeader: Record "Sales Shipment Header";
        SalesShipmentLine: Record "Sales Shipment Line";
    begin
        Initialize();
        Assert.IsFalse(Shop.Get(ShopCodeTok), 'Shop BIFT29 is removed.');
        Assert.IsFalse(OrderHeader.Get(930000029), 'Order 930000029 is removed.');
        Assert.IsFalse(SalesShipmentHeader.Get(ShipmentNoTok), 'Shipment BIFT29-S1 is removed.');
        SalesShipmentLine.SetRange("Document No.", ShipmentNoTok);
        Assert.IsTrue(SalesShipmentLine.IsEmpty(), 'Shipment lines of BIFT29-S1 are removed.');
    end;

    local procedure AssertEnabledInLanguage(LanguageId: Integer)
    var
        Impl: Codeunit "Fulfillment Sync Impl ori";
        SavedLanguage: Integer;
        Enabled: Boolean;
        EnabledInLanguageLbl: Label 'Exact Full enables Shopify.Fulfillment.Sync in %1.', Comment = '%1 = language ID', Locked = true;
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        ApplyRole(Role::Full);
        Enabled := Impl.IsEnabled();
        GlobalLanguage(SavedLanguage);
        Assert.IsTrue(Enabled, StrSubstNo(EnabledInLanguageLbl, LanguageId));
    end;

    local procedure RunFullMinusRequest() Response: JsonObject
    var
        FulfillmentOrderLine: Record "Shpfy FulFillment Order Line";
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        ApplyRole(Role::FullMinus);
        Assert.IsFalse(FulfillmentOrderLine.WritePermission(), 'Guard: Full-minus must not grant the fulfillment order line write.');
        Response := Execute(ShipmentNoTok);
    end;

    local procedure RunFullEmptyRequest() Response: JsonObject
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        ApplyRole(Role::Full);
        Response := ExecuteRaw('{}');
    end;

    local procedure RunFullValidRequest(var Stub: Codeunit "Shopify Success Stub ori"; var Response: JsonObject)
    var
        SavedLanguage: Integer;
    begin
        Initialize();
        Seed(930000029, true, true, 0);
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        ApplyRole(Role::Full);
        Stub.SetExpectedShipmentNo(CopyStr(ShipmentNoTok, 1, 20));
        Stub.ReturnEmptyFulfillment();
        BindSpy(Stub);
        Response := ExecuteWithCommits('{"shipmentNo":"' + ShipmentNoTok + '"}');
        UnbindSubscription(Stub);
        GlobalLanguage(SavedLanguage);
    end;

    local procedure BindSpy(var Stub: Codeunit "Shopify Success Stub ori")
    begin
        Assert.IsTrue(BindSubscription(Stub), 'Spy bound.');
    end;

    local procedure ApplyRole(NewRole: Option)
    begin
        case NewRole of
            Role::Full:
                begin
                    LowerPermissions.SetExactPermissionSet('BIFROST Full ori');
                    LowerPermissions.AddPermissionSet('D365 BUS FULL ACCESS');
                    LowerPermissions.AddPermissionSet('Shpfy - Admin');
                end;
            Role::Read:
                begin
                    LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
                    LowerPermissions.AddPermissionSet('Shpfy - Read');
                end;
            Role::FullMinus:
                begin
                    LowerPermissions.SetExactPermissionSet('BIFROST Full ori');
                    LowerPermissions.AddPermissionSet('D365 BUS FULL ACCESS');
                    LowerPermissions.AddPermissionSet('Shpfy - Read');
                end;
            Role::NoHeader:
                begin
                    LowerPermissions.SetExactPermissionSet('BIFROST Full ori');
                    LowerPermissions.AddPermissionSet('Shpfy - Admin');
                end;
        end;
    end;

    local procedure AssertPreconditionRefusal(OrderId: BigInteger; WithLines: Boolean; WithOrder: Boolean; FulfillmentId: BigInteger)
    var
        SalesShipmentHeader: Record "Sales Shipment Header";
        Response: JsonObject;
    begin
        Initialize();
        Seed(OrderId, WithLines, WithOrder, FulfillmentId);
        Response := Execute(ShipmentNoTok);
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Refusal status.');
        Assert.AreEqual('PreconditionFailed', ReadText(Response, 'code'), 'Refusal code.');
        SalesShipmentHeader.Get(ShipmentNoTok);
        Assert.IsTrue(SalesShipmentHeader."Shpfy Fulfillment Id" = FulfillmentId, 'Shipment keeps its fulfillment Id.');
        Cleanup();
    end;

    local procedure Initialize()
    begin
        GlobalLanguage(1033);
        Cleanup();
    end;

    local procedure Seed(OrderId: BigInteger; WithLines: Boolean; WithOrder: Boolean; FulfillmentId: BigInteger)
    var
        Shop: Record "Shpfy Shop";
        OrderHeader: Record "Shpfy Order Header";
        SalesShipmentHeader: Record "Sales Shipment Header";
        SalesShipmentLine: Record "Sales Shipment Line";
    begin
        Shop.Init();
        Shop.Code := CopyStr(ShopCodeTok, 1, MaxStrLen(Shop.Code));
        Shop.Insert();
        if WithOrder and (OrderId <> 0) then begin
            OrderHeader.Init();
            OrderHeader."Shopify Order Id" := OrderId;
            OrderHeader."Shop Code" := Shop.Code;
            OrderHeader."Shopify Order No." := 'BIFT29-1';
            OrderHeader.Insert();
        end;
        SalesShipmentHeader.Init();
        SalesShipmentHeader."No." := CopyStr(ShipmentNoTok, 1, MaxStrLen(SalesShipmentHeader."No."));
        SalesShipmentHeader."Shpfy Order Id" := OrderId;
        SalesShipmentHeader."Shpfy Fulfillment Id" := FulfillmentId;
        SalesShipmentHeader.Insert();
        if WithLines then begin
            SalesShipmentLine.Init();
            SalesShipmentLine."Document No." := SalesShipmentHeader."No.";
            SalesShipmentLine."Line No." := 10000;
            SalesShipmentLine.Type := SalesShipmentLine.Type::Item;
            SalesShipmentLine."No." := 'BIFT29-I';
            SalesShipmentLine.Quantity := 1;
            SalesShipmentLine.Insert();
        end;
        Commit();
    end;

    local procedure Cleanup()
    var
        Shop: Record "Shpfy Shop";
        OrderHeader: Record "Shpfy Order Header";
        SalesShipmentHeader: Record "Sales Shipment Header";
        SalesShipmentLine: Record "Sales Shipment Line";
    begin
        SalesShipmentLine.SetRange("Document No.", ShipmentNoTok);
        SalesShipmentLine.DeleteAll();
        if SalesShipmentHeader.Get(ShipmentNoTok) then
            SalesShipmentHeader.Delete();
        if OrderHeader.Get(930000029) then
            OrderHeader.Delete(true);
        if Shop.Get(ShopCodeTok) then
            Shop.Delete(true);
        Commit();
    end;

    local procedure Execute(ShipmentNo: Text): JsonObject
    begin
        exit(ExecuteRaw('{"shipmentNo":"' + ShipmentNo + '"}'));
    end;

    local procedure ExecuteRaw(RequestText: Text) ResponseJson: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.Execute("Message Type ori"::"Shopify.Fulfillment.Sync", MessageVersion, '', '', 'application/json', RequestContent, ResponseContent, ResponseContentType);
        ResponseContent.GetSubText(ResponseText, 1);
        ResponseJson.ReadFrom(ResponseText);
    end;

    local procedure ExecuteWithCommits(RequestText: Text) ResponseJson: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        ResponseText: Text;
        EmptyTaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
    begin
        // The runner starts the connector with Codeunit.Run, which needs no open write transaction: allow the dispatcher commits (as 97583).
        Commit();
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Shopify.Fulfillment.Sync", MessageVersion, '', '', 'application/json', RequestContent, EmptyTaskId, GlobalLanguage(), MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        ResponseJson.ReadFrom(ResponseText);
    end;

    local procedure ReadText(JsonObj: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if not JsonObj.Get(PropertyName, Token) then
            exit('');
        if not Token.IsValue() then
            exit('');
        exit(Token.AsValue().AsText());
    end;
}

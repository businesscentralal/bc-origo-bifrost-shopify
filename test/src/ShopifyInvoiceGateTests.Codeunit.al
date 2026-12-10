namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Microsoft.Sales.History;
using Origo.Bifrost;
using Origo.Bifrost.Shopify;
using System.TestLibraries.Utilities;

/// <summary>Issue #98: exact-role invoice gate, mocked export and isolated read/write guards.</summary>
codeunit 97586 "Shopify Invoice Gate Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        Role: Option Full,Read,NoLink,NoInvoice,NoShop;

    /// <summary>#98 AC01: exact Full enables the invoice operation in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC01_FullEnablesInvoiceSync_1033()
    begin
        AssertEnabled(1033);
    end;

    /// <summary>#98 AC02: exact Full enables the invoice operation in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_FullEnablesInvoiceSync_1039()
    begin
        AssertEnabled(1039);
    end;

    /// <summary>#98 AC03: Full reaches missing invoice input in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC03_FullMissingInvoiceNos_1033()
    var
        Response: JsonObject;
    begin
        Initialize();
        Seed();
        ApplyRole(Role::Full);
        Response := Execute('{"shopCode":"BIFT31"}', 1033);
        Assert.AreEqual('MissingParameter', ReadText(Response, 'code'), 'Full reaches input validation.');
        Assert.AreEqual('invoiceNos', ReadText(Response, 'parameter'), 'Missing invoiceNos.');
    end;

    /// <summary>#98 AC04: Full reaches missing invoice input in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC04_FullMissingInvoiceNos_1039()
    var
        Response: JsonObject;
    begin
        Initialize();
        Seed();
        ApplyRole(Role::Full);
        Response := Execute('{"shopCode":"BIFT31"}', 1039);
        Assert.AreEqual('MissingParameter', ReadText(Response, 'code'), 'Full reaches input validation.');
        Assert.AreEqual('invoiceNos', ReadText(Response, 'parameter'), 'Missing invoiceNos.');
    end;

    /// <summary>#98 AC05: verifies the mocked export FullMockedExportStatus under exact Full.</summary>
    [Test]
    procedure Scenario_AC05_FullMockedExportStatus()
    var
        Response: JsonObject;
    begin
        Initialize();
        Seed();
        ApplyRole(Role::Full);
        Response := Execute(ValidRequest(), 1033);
        Assert.AreEqual('Success', ReadText(Response, 'status'), ResponseText(Response));
    end;

    /// <summary>#98 AC06: verifies the mocked export FullMockedExportCounts under exact Full.</summary>
    [Test]
    procedure Scenario_AC06_FullMockedExportCounts()
    var
        Response: JsonObject;
    begin
        Initialize();
        Seed();
        ApplyRole(Role::Full);
        Response := Execute(ValidRequest(), 1033);
        Assert.AreEqual('1', ReadText(Response, 'exported'), ResponseText(Response));
        Assert.AreEqual('0', ReadText(Response, 'failed'), ResponseText(Response));
    end;

    /// <summary>#98 AC07: verifies the mocked export FullMockedExportStoresOrderId under exact Full.</summary>
    [Test]
    procedure Scenario_AC07_FullMockedExportStoresOrderId()
    var
        Invoice: Record "Sales Invoice Header";
        Response: JsonObject;
    begin
        Initialize();
        Seed();
        ApplyRole(Role::Full);
        Response := Execute(ValidRequest(), 1033);
        Invoice.SetLoadFields("Shpfy Order Id");
        Invoice.Get('BIFT31-A');
        Assert.IsTrue(Invoice."Shpfy Order Id" = 31001, 'The mock performed the code-mediated modify.');
    end;

    /// <summary>#98 AC08: Read cannot enable invoice export in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC08_ReadRejectsInvoiceSync_1033()
    var
        Impl: Codeunit "Invoice Sync Impl ori";
        SavedLanguage: Integer;
        Enabled: Boolean;
    begin
        Initialize();
        ApplyRole(Role::Read);
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Enabled := Impl.IsEnabled();
        GlobalLanguage(SavedLanguage);
        Assert.IsFalse(Enabled, 'Read cannot enable invoice export.');
    end;

    /// <summary>#98 AC09: Read cannot enable invoice export in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC09_ReadRejectsInvoiceSync_1039()
    var
        Impl: Codeunit "Invoice Sync Impl ori";
        SavedLanguage: Integer;
        Enabled: Boolean;
    begin
        Initialize();
        ApplyRole(Role::Read);
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1039);
        Enabled := Impl.IsEnabled();
        GlobalLanguage(SavedLanguage);
        Assert.IsFalse(Enabled, 'Read cannot enable invoice export.');
    end;

    /// <summary>#98 AC10: lacking document-link write cannot enable the operation.</summary>
    [Test]
    procedure Scenario_AC10_NoDocLinkWriteRejects()
    var
        Invoice: Record "Sales Invoice Header";
        Shop: Record "Shpfy Shop";
        DocLink: Record "Shpfy Doc. Link To Doc.";
        Impl: Codeunit "Invoice Sync Impl ori";
    begin
        Initialize();
        ApplyRole(Role::NoLink);
        Assert.IsTrue(Invoice.ReadPermission(), 'NoLink reads invoices.');
        Assert.IsTrue(Shop.ReadPermission(), 'NoLink reads shops.');
        Assert.IsFalse(DocLink.WritePermission(), 'NoLink cannot write document links.');
        Assert.IsFalse(Impl.IsEnabled(), 'NoLink is unavailable; Impl execute was permitted.');
    end;

    /// <summary>#98 AC11: exact Read is unavailable (Foundation refusal or PermissionDenied); connector is not entered.</summary>
    [Test]
    procedure Scenario_AC11_ReadValidRequestRefused()
    begin
        Initialize();
        Seed();
        ApplyRole(Role::Read);
        AssertReadUnavailable('AC11');
    end;

    /// <summary>#98 AC12: exact Read is unavailable (Foundation refusal or PermissionDenied); invoice stays unexported.</summary>
    [Test]
    procedure Scenario_AC12_ReadRefusalNoMutation()
    var
        Invoice: Record "Sales Invoice Header";
    begin
        Initialize();
        Seed();
        ApplyRole(Role::Read);
        AssertReadUnavailable('AC12');
        // The operation ran under exact Read. Elevate only the post-operation observation:
        // Shpfy - Read does not grant Sales Invoice Header read permission.
        LowerPermissions.SetOutsideO365Scope();
        Invoice.SetLoadFields("Shpfy Order Id");
        Invoice.Get('BIFT31-A');
        Assert.IsTrue(Invoice."Shpfy Order Id" = 0, 'Read leaves the invoice unchanged.');
    end;

    /// <summary>#98 AC13: isolates invoice-read permission while retaining shop read and link write.</summary>
    [Test]
    procedure Scenario_AC13_NoInvoiceReadRefused()
    var
        Invoice: Record "Sales Invoice Header";
        Shop: Record "Shpfy Shop";
        DocLink: Record "Shpfy Doc. Link To Doc.";
        Impl: Codeunit "Invoice Sync Impl ori";
        Response: JsonObject;
    begin
        Initialize();
        Seed();
        ApplyRole(Role::NoInvoice);
        Assert.IsFalse(Invoice.ReadPermission(), 'NoInvoice cannot read invoices.');
        Assert.IsTrue(Shop.ReadPermission(), 'NoInvoice reads shops.');
        Assert.IsTrue(DocLink.WritePermission(), 'NoInvoice writes document links.');
        Assert.IsFalse(Impl.IsEnabled(), 'Invoice guard refuses; Impl execute was permitted.');
        Response := Execute(ValidRequest(), 1033);
        AssertRefused(Response);
    end;

    /// <summary>#98 AC14: isolates shop-read permission while retaining invoice read and link write.</summary>
    [Test]
    procedure Scenario_AC14_NoShopReadRefused()
    var
        Invoice: Record "Sales Invoice Header";
        Shop: Record "Shpfy Shop";
        DocLink: Record "Shpfy Doc. Link To Doc.";
        Impl: Codeunit "Invoice Sync Impl ori";
        Response: JsonObject;
    begin
        Initialize();
        Seed();
        ApplyRole(Role::NoShop);
        Assert.IsTrue(Invoice.ReadPermission(), 'NoShop reads invoices.');
        Assert.IsFalse(Shop.ReadPermission(), 'NoShop cannot read shops.');
        Assert.IsTrue(DocLink.WritePermission(), 'NoShop writes document links.');
        Assert.IsFalse(Impl.IsEnabled(), 'Shop guard refuses; Impl execute was permitted.');
        Response := Execute(ValidRequest(), 1033);
        AssertRefused(Response);
    end;

    /// <summary>Removes committed fixtures even after a failed restrictive assertion.</summary>
    [Test]
    procedure ZZ_FixtureRemoved()
    var
        Invoice: Record "Sales Invoice Header";
        Shop: Record "Shpfy Shop";
    begin
        Initialize();
        Assert.IsFalse(Invoice.Get('BIFT31-A'), 'Reserved invoice removed.');
        Assert.IsFalse(Shop.Get('BIFT31'), 'Reserved shop removed.');
    end;

    local procedure AssertEnabled(LanguageId: Integer)
    var
        Impl: Codeunit "Invoice Sync Impl ori";
        SavedLanguage: Integer;
        Enabled: Boolean;
    begin
        Initialize();
        ApplyRole(Role::Full);
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Enabled := Impl.IsEnabled();
        GlobalLanguage(SavedLanguage);
        Assert.IsTrue(Enabled, 'Exact Full enables invoice export.');
    end;

    local procedure ApplyRole(NewRole: Option)
    begin
        if NewRole = Role::Read then begin
            LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
            LowerPermissions.AddPermissionSet('Shpfy - Read');
            exit;
        end;
        LowerPermissions.SetExactPermissionSet('BIFROST Full ori');
        if NewRole = Role::NoShop then begin
            LowerPermissions.AddPermissionSet('SHPFY NOSHOP ori');
            exit;
        end;
        if NewRole <> Role::NoInvoice then
            LowerPermissions.AddPermissionSet('D365 BUS FULL ACCESS');
        if NewRole = Role::NoLink then
            LowerPermissions.AddPermissionSet('Shpfy - Read')
        else
            LowerPermissions.AddPermissionSet('Shpfy - Admin');
    end;

    local procedure Initialize()
    var
        Shop: Record "Shpfy Shop";
        Invoice: Record "Sales Invoice Header";
        Terms: RecordRef;
        Field: FieldRef;
    begin
        GlobalLanguage(1033);
        Terms.Open(30158);
        Field := Terms.Field(1);
        Field.SetRange('BIFT31');
        Terms.DeleteAll();
        Terms.Close();
        Invoice.SetRange("No.", 'BIFT31-A');
        Invoice.DeleteAll();
        Shop.SetRange(Code, 'BIFT31');
        Shop.DeleteAll();
        Commit();
    end;

    local procedure Seed()
    var
        Shop: Record "Shpfy Shop";
        Invoice: Record "Sales Invoice Header";
        Terms: RecordRef;
        Field: FieldRef;
    begin
        Shop.Init();
        Shop.Code := 'BIFT31';
        Shop.Enabled := true;
        Shop."Posted Invoice Sync" := true;
        Shop.Insert();
        Terms.Open(30158);
        Terms.Init();
        Field := Terms.Field(1);
        Field.Value := 'BIFT31';
        Field := Terms.Field(2);
        Field.Value := 31001;
        Field := Terms.Field(60);
        Field.Value := true;
        Terms.Insert();
        Terms.Close();
        Invoice.Init();
        Invoice."No." := 'BIFT31-A';
        Invoice.Insert();
        Commit();
    end;

    local procedure AssertReadUnavailable(Criterion: Code[10])
    var
        ReadProof: Record "Shpfy Read Proof ori";
        ReadDispatch: Codeunit "Shpfy Invoice Read Run ori";
        Stub: Codeunit "Shpfy Invoice Stub ori";
        Response: JsonObject;
        DispatchError: Text;
        RunSucceeded: Boolean;
    begin
        BindSubscription(Stub);
        ReadDispatch.SetRequest(ValidRequest());
        ClearLastError();
        RunSucceeded := ReadDispatch.Run();
        DispatchError := GetLastErrorText();
        UnbindSubscription(Stub);
        // Exact Read cannot execute the test stub's observer in a fresh session.
        // Restore the test scope only after dispatch and subscription removal.
        LowerPermissions.SetOutsideO365Scope();
        Assert.AreEqual(0, Stub.GetCalls(), 'Exact Read must never enter the connector.');
        if not RunSucceeded then
            Assert.IsTrue(StrPos(DispatchError, 'Message Task ori') > 0, DispatchError)
        else begin
            Response := ReadDispatch.GetResponse();
            AssertRefused(Response);
        end;
        // Record the accepted branch after observing the exact-Read call.
        ReadProof.Init();
        ReadProof.Criterion := Criterion;
        ReadProof."Language Id" := GlobalLanguage();
        if RunSucceeded then
            ReadProof.Branch := 'PermissionDenied'
        else
            ReadProof.Branch := 'Foundation refusal';
        ReadProof.Insert();
        Commit();
    end;

    local procedure Execute(RequestText: Text; LanguageId: Integer) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        Stub: Codeunit "Shpfy Invoice Stub ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        Version: Enum "Message Version ori";
        ResponsePayload: Text;
        EmptyTaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
        SavedLanguage: Integer;
        Calls: Integer;
    begin
        BindSubscription(Stub);
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Shopify.Invoice.Sync", Version, '', '', 'application/json', RequestContent, EmptyTaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        GlobalLanguage(SavedLanguage);
        Calls := Stub.GetCalls();
        UnbindSubscription(Stub);
        ResponseContent.GetSubText(ResponsePayload, 1);
        Response.ReadFrom(ResponsePayload);
        if ReadText(Response, 'code') = 'PermissionDenied' then
            Assert.AreEqual(0, Calls, 'Permission refusal cannot enter the connector.');
        if ReadText(Response, 'status') = 'Success' then
            Assert.AreEqual(1, Calls, 'The bound mock connector executed exactly once.');
    end;

    local procedure ValidRequest(): Text
    begin
        exit('{"shopCode":"BIFT31","invoiceNos":["BIFT31-A"],"expectedCount":1}');
    end;

    local procedure AssertRefused(Response: JsonObject)
    begin
        Assert.AreEqual('Error', ReadText(Response, 'status'), ResponseText(Response));
        Assert.AreEqual('PermissionDenied', ReadText(Response, 'code'), ResponseText(Response));
        Assert.AreEqual('shopCode', ReadText(Response, 'parameter'), ResponseText(Response));
    end;

    local procedure ReadText(Response: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if not Response.Get(PropertyName, Token) then
            exit('');
        exit(Token.AsValue().AsText());
    end;

    local procedure ResponseText(Response: JsonObject) Value: Text
    begin
        Response.WriteTo(Value);
    end;
}

namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Origo.Bifrost;
using Origo.Bifrost.Shopify;
using System.TestLibraries.Utilities;

/// <summary>Issue 26 acceptance through the public dispatcher; all connector execution is mocked.</summary>
codeunit 97530 "Shpfy MarkPaid Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;

    var
        Assert: Codeunit "Library Assert";
        Fixture: Codeunit "Shpfy MarkPaid Fixture ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        Capture: Codeunit "Shpfy MarkPaid Capture ori";

    /// <summary>AC02/06: the response comes from the order shop, and the local order stays stale.</summary>
    [Test]
    procedure AC02_HappyPath()
    var
        OrderHeader: Record "Shpfy Order Header";
        PaidMarker: Record "Order Paid Marker ori";
        Response: JsonObject;
    begin
        // Fixture assumption: the reserved unpaid order has no credentials and is handled by the stand-in.
        Fixture.A1SeedFixture();
        Response := Execute('{"orderId":975300001,"expectedCount":1}');
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Success response.');
        Assert.AreEqual('975300001', ReadText(Response, 'orderId'), 'Order id.');
        Assert.AreEqual('X26ON', ReadText(Response, 'shopCode'), 'Shop derived from order.');
        Assert.AreEqual('true', ReadText(Response, 'fullyPaid'), 'Remote paid result.');
        OrderHeader.Get(975300001);
        Assert.IsFalse(OrderHeader."Fully Paid", 'The imported order is not refreshed.');
        Assert.IsTrue(PaidMarker.Get('X26ON', 975300001), 'Successful request remembered.');
        Fixture.A2RemoveFixture();
    end;

    /// <summary>AC03/06: repeated calls are refused even with a stale local unpaid row.</summary>
    [Test]
    procedure AC03_RepeatRefused()
    var
        Response: JsonObject;
    begin
        Fixture.A1SeedFixture();
        Response := Execute('{"orderId":975300001,"expectedCount":1}');
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Initial write succeeds.');
        Response := Execute('{"orderId":975300001,"expectedCount":1}');
        Assert.AreEqual('PreconditionFailed', ReadText(Response, 'code'), 'Repeat is refused.');
        Fixture.A2RemoveFixture();
    end;

    /// <summary>AC03/06: MissingOrder returns MissingParameter without storing a successful write.</summary>
    [Test]
    procedure AC03_MissingOrder()
    begin
        AssertRefusal('{"expectedCount":1}', 'MissingParameter');
    end;

    /// <summary>AC03/06: MissingCount returns MissingParameter without storing a successful write.</summary>
    [Test]
    procedure AC03_MissingCount()
    begin
        AssertRefusal('{"orderId":975300001}', 'MissingParameter');
    end;

    /// <summary>AC03/06: UnknownKey returns UnknownParameter without storing a successful write.</summary>
    [Test]
    procedure AC03_UnknownKey()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":1,"extra":true}', 'UnknownParameter');
    end;

    /// <summary>AC03/06: ZeroOrder returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_ZeroOrder()
    begin
        AssertRefusal('{"orderId":0,"expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: NegativeOrder returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_NegativeOrder()
    begin
        AssertRefusal('{"orderId":-1,"expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: StringOrder returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_StringOrder()
    begin
        AssertRefusal('{"orderId":"975300001","expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: DecimalOrder returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_DecimalOrder()
    begin
        AssertRefusal('{"orderId":1.5,"expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: NullOrder returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_NullOrder()
    begin
        AssertRefusal('{"orderId":null,"expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: ArrayOrder returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_ArrayOrder()
    begin
        AssertRefusal('{"orderId":[],"expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: ObjectOrder returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_ObjectOrder()
    begin
        AssertRefusal('{"orderId":{},"expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: BooleanOrder returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_BooleanOrder()
    begin
        AssertRefusal('{"orderId":true,"expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: OrderOverflow returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_OrderOverflow()
    begin
        AssertRefusal('{"orderId":9223372036854775808,"expectedCount":1}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: UnknownOrder returns RecordNotFound without storing a successful write.</summary>
    [Test]
    procedure AC03_UnknownOrder()
    begin
        AssertRefusal('{"orderId":975309999,"expectedCount":1}', 'RecordNotFound');
    end;

    /// <summary>AC03/06: MaximumOrder returns RecordNotFound without storing a successful write.</summary>
    [Test]
    procedure AC03_MaximumOrder()
    begin
        AssertRefusal('{"orderId":9223372036854775807,"expectedCount":1}', 'RecordNotFound');
    end;

    /// <summary>AC03/06: AlreadyPaid returns PreconditionFailed without storing a successful write.</summary>
    [Test]
    procedure AC03_AlreadyPaid()
    begin
        AssertRefusal('{"orderId":975300004,"expectedCount":1}', 'PreconditionFailed');
    end;

    /// <summary>AC03/06: DisabledShop returns PreconditionFailed without storing a successful write.</summary>
    [Test]
    procedure AC03_DisabledShop()
    begin
        AssertRefusal('{"orderId":975300005,"expectedCount":1}', 'PreconditionFailed');
    end;

    /// <summary>AC03/06: UnknownShop returns RecordNotFound without storing a successful write.</summary>
    [Test]
    procedure AC03_UnknownShop()
    begin
        AssertRefusal('{"orderId":975300006,"expectedCount":1}', 'RecordNotFound');
    end;

    /// <summary>AC03/06: CountZero returns PreconditionFailed without storing a successful write.</summary>
    [Test]
    procedure AC03_CountZero()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":0}', 'PreconditionFailed');
    end;

    /// <summary>AC03/06: CountTwo returns PreconditionFailed without storing a successful write.</summary>
    [Test]
    procedure AC03_CountTwo()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":2}', 'PreconditionFailed');
    end;

    /// <summary>AC03/06: CountNegative returns PreconditionFailed without storing a successful write.</summary>
    [Test]
    procedure AC03_CountNegative()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":-1}', 'PreconditionFailed');
    end;

    /// <summary>AC03/06: CountString returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_CountString()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":"1"}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: CountDecimal returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_CountDecimal()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":1.5}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: CountNull returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_CountNull()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":null}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: CountArray returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_CountArray()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":[]}', 'InvalidParameterFormat');
    end;

    /// <summary>AC03/06: CountOverflow returns InvalidParameterFormat without storing a successful write.</summary>
    [Test]
    procedure AC03_CountOverflow()
    begin
        AssertRefusal('{"orderId":975300001,"expectedCount":9223372036854775808}', 'InvalidParameterFormat');
    end;

    /// <summary>AC04/06: a false return rolls back writes across the connector's explicit commit.</summary>
    [Test]
    procedure AC04_FalseRollsBack()
    begin
        AssertConnectorRollback(975300002);
    end;

    /// <summary>AC04/06: an exception also rolls back all local changes.</summary>
    [Test]
    procedure AC04_ExceptionRollsBack()
    begin
        AssertConnectorRollback(975300003);
    end;

    /// <summary>AC01/06: a read-only caller cannot invoke the payment write.</summary>
    [Test]
    procedure AC01_PermissionDenied()
    var
        Response: JsonObject;
    begin
        Fixture.A1SeedFixture();
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
        Response := Execute('{"orderId":975300001,"expectedCount":1}');
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.AreEqual('PermissionDenied', ReadText(Response, 'code'), 'Typed permission refusal.');
        AssertNoMarkers();
        Fixture.A2RemoveFixture();
    end;

    /// <summary>AC05: the same refusal is translated in both supported session languages.</summary>
    [Test]
    procedure AC05_TranslatedRefusal()
    var
        Response: JsonObject;
        English: Text;
        Icelandic: Text;
    begin
        Fixture.A1SeedFixture();
        Response := ExecuteInLanguage('{"orderId":975300001,"expectedCount":0}', 1033);
        English := ReadText(Response, 'error');
        Response := ExecuteInLanguage('{"orderId":975300001,"expectedCount":0}', 1039);
        Icelandic := ReadText(Response, 'error');
        Assert.AreNotEqual('', English, 'English refusal text.');
        Assert.AreNotEqual('', Icelandic, 'Icelandic refusal text.');
        Assert.AreNotEqual(English, Icelandic, 'Translated refusal.');
        Fixture.A2RemoveFixture();
    end;

    /// <summary>AC01/05: the public help path validates all contract chapters and related types.</summary>
    [Test]
    procedure AC01_HelpContractValid()
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        ResponseText: Text;
        Response: JsonObject;
        Row: JsonObject;
        Effect: JsonObject;
        Token: JsonToken;
    begin
        RequestContent.AddText('{"detail":"full"}');
        Dispatcher.Execute("Message Type ori"::"Help.Implementation.Get", MessageVersion, 'Shopify.Order.MarkAsPaid', '', 'application/json', RequestContent, ResponseContent, ContentType);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'The full contract is valid.');
        Response.Get('result', Token);
        Token.AsArray().Get(0, Token);
        Row := Token.AsObject();
        Assert.AreEqual('Success', ReadText(Row, 'status'), 'The requested type resolves.');
        Row.Get('effect', Token);
        Effect := Token.AsObject();
        Assert.AreEqual('write', ReadText(Effect, 'effect'), 'Discovery declares a write.');
        Assert.AreEqual('false', ReadText(Effect, 'idempotent'), 'A repeat is refused.');
        Assert.AreEqual('SHOPIFY Full ori', ReadText(Effect, 'permissionSet'), 'Full permission required.');
    end;

    /// <summary>#100 AC01: under exact Full the MarkAsPaid discovery predicate is true.</summary>
    [Test]
    procedure Scenario_AC01_FullRoleEnabled()
    var
        Enabled: Boolean;
        Callable: Boolean;
    begin
        LowerPermissions.StartLoggingNAVPermissions();
        ApplyRole(true);
        Callable := TryIsEnabled(Enabled);
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.IsTrue(Callable, 'The predicate ran under exact Full.');
        Assert.IsTrue(Enabled, 'Exact Full enables Shopify.Order.MarkAsPaid.');
    end;

    /// <summary>#100 AC02-04: exact Read is denied, stores no marker and never reaches the connector mock.</summary>
    [Test]
    procedure Scenario_AC02_ReadRoleDenied()
    var
        Response: JsonObject;
        Code: Text;
        Marker: Boolean;
        Reached: Integer;
    begin
        Fixture.A1SeedFixture();
        Capture.Reset();
        LowerPermissions.StartLoggingNAVPermissions();
        ApplyRole(false);
        Response := Execute('{"orderId":975300001,"expectedCount":1}');
        LowerPermissions.StopLoggingNAVPermissions();
        Code := ReadText(Response, 'code');
        Marker := MarkerExists(975300001);
        Reached := Capture.EnteredCount(975300001);
        Capture.Reset();
        Fixture.A2RemoveFixture();
        Assert.AreEqual('PermissionDenied', Code, 'AC02 exact Read is denied.');
        Assert.IsFalse(Marker, 'AC03 no marker for (X26ON, 975300001).');
        Assert.AreEqual(0, Reached, 'AC04 the connector mock was not reached.');
    end;

    /// <summary>#100 AC05-06: under exact Full a request without orderId is a missing-parameter refusal.</summary>
    [Test]
    procedure Scenario_AC05_FullRoleMissingOrder()
    var
        Response: JsonObject;
        Code: Text;
        ParameterName: Text;
    begin
        Fixture.A1SeedFixture();
        Capture.Reset();
        LowerPermissions.StartLoggingNAVPermissions();
        ApplyRole(true);
        Response := Execute('{"expectedCount":1}');
        LowerPermissions.StopLoggingNAVPermissions();
        Code := ReadText(Response, 'code');
        ParameterName := ReadText(Response, 'parameter');
        Capture.Reset();
        Fixture.A2RemoveFixture();
        Assert.AreEqual('MissingParameter', Code, 'AC05 response code.');
        Assert.AreEqual('orderId', ParameterName, 'AC06 response parameter.');
    end;

    /// <summary>#100 AC07-08: under exact Full the mocked connector succeeds and the marker is stored.</summary>
    [Test]
    procedure Scenario_AC07_FullRoleSuccess()
    var
        Response: JsonObject;
        Status: Text;
        Reached: Integer;
        Outcome: Text;
        Marker: Boolean;
    begin
        Fixture.A1SeedFixture();
        Capture.Reset();
        LowerPermissions.StartLoggingNAVPermissions();
        ApplyRole(true);
        Response := Execute('{"orderId":975300001,"expectedCount":1}');
        LowerPermissions.StopLoggingNAVPermissions();
        Status := ReadText(Response, 'status');
        Reached := Capture.EnteredCount(975300001);
        Outcome := Capture.Outcome(975300001);
        Marker := MarkerExists(975300001);
        Capture.Reset();
        Fixture.A2RemoveFixture();
        Assert.AreEqual('Success', Status, 'AC07 response.');
        Assert.AreEqual(1, Reached, 'AC07 the mock was reached once.');
        Assert.AreEqual('true', Outcome, 'AC07 the mock completed with success.');
        Assert.IsTrue(Marker, 'AC08 marker (X26ON, 975300001) exists.');
    end;

    /// <summary>#100 AC09-10: under exact Full a repeat is refused without a second mock call.</summary>
    [Test]
    procedure Scenario_AC09_FullRoleRepeatRefused()
    var
        Response: JsonObject;
        First: Text;
        Code: Text;
        Reached: Integer;
    begin
        Fixture.A1SeedFixture();
        Capture.Reset();
        LowerPermissions.StartLoggingNAVPermissions();
        ApplyRole(true);
        Response := Execute('{"orderId":975300001,"expectedCount":1}');
        First := ReadText(Response, 'status');
        Response := Execute('{"orderId":975300001,"expectedCount":1}');
        LowerPermissions.StopLoggingNAVPermissions();
        Code := ReadText(Response, 'code');
        Reached := Capture.EnteredCount(975300001);
        Capture.Reset();
        Fixture.A2RemoveFixture();
        Assert.AreEqual('Success', First, 'The first request succeeded.');
        Assert.AreEqual('PreconditionFailed', Code, 'AC09 repeat is refused.');
        Assert.AreEqual(1, Reached, 'AC10 no second mock invocation.');
    end;

    /// <summary>#100 AC11-14: under exact Full a false connector result rolls back marker and local write.</summary>
    [Test]
    procedure Scenario_AC11_FullRoleConnectorRefused()
    var
        OrderHeader: Record "Shpfy Order Header";
        Response: JsonObject;
        Code: Text;
        Outcome: Text;
        Marker: Boolean;
        Paid: Boolean;
    begin
        Fixture.A1SeedFixture();
        Capture.Reset();
        LowerPermissions.StartLoggingNAVPermissions();
        ApplyRole(true);
        Response := Execute('{"orderId":975300002,"expectedCount":1}');
        LowerPermissions.StopLoggingNAVPermissions();
        Code := ReadText(Response, 'code');
        Outcome := Capture.Outcome(975300002);
        Marker := MarkerExists(975300002);
        OrderHeader.Get(975300002);
        Paid := OrderHeader."Fully Paid";
        Capture.Reset();
        Fixture.A2RemoveFixture();
        Assert.AreEqual('false-after-modify-and-commit', Outcome, 'AC11 the stub reached the false branch after Modify and Commit.');
        Assert.AreEqual('BusinessCentralError', Code, 'AC12 response code.');
        Assert.IsFalse(Marker, 'AC13 no marker at (X26ON, 975300002).');
        Assert.IsFalse(Paid, 'AC14 order 975300002 stays unpaid.');
    end;

    local procedure ApplyRole(FullRole: Boolean)
    begin
        if FullRole then begin
            LowerPermissions.SetExactPermissionSet('BIFROST Full ori');
            LowerPermissions.AddPermissionSet('D365 BUS FULL ACCESS');
            LowerPermissions.AddPermissionSet('Shpfy - Admin');
        end else begin
            LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
            LowerPermissions.AddPermissionSet('Shpfy - Read');
        end;
    end;

    local procedure MarkerExists(OrderId: BigInteger): Boolean
    var
        PaidMarker: Record "Order Paid Marker ori";
    begin
        exit(PaidMarker.Get('X26ON', OrderId));
    end;

    [TryFunction]
    local procedure TryIsEnabled(var Enabled: Boolean)
    var
        Implementation: Interface "Msg Interface ori";
        MessageType: Enum "Message Type ori";
    begin
        MessageType := "Message Type ori"::"Shopify.Order.MarkAsPaid";
        Implementation := MessageType;
        Enabled := Implementation.IsEnabled();
    end;

    local procedure AssertRefusal(Request: Text; ExpectedCode: Text)
    var
        Response: JsonObject;
    begin
        Fixture.A1SeedFixture();
        Response := Execute(Request);
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Refusal status.');
        Assert.AreEqual(ExpectedCode, ReadText(Response, 'code'), 'Typed refusal: ' + Request);
        AssertNoMarkers();
        Fixture.A2RemoveFixture();
    end;

    local procedure AssertConnectorRollback(OrderId: BigInteger)
    var
        OrderHeader: Record "Shpfy Order Header";
        Response: JsonObject;
    begin
        Fixture.A1SeedFixture();
        Response := Execute('{"orderId":' + Format(OrderId, 0, 9) + ',"expectedCount":1}');
        Assert.AreEqual('BusinessCentralError', ReadText(Response, 'code'), 'Connector refusal.');
        Assert.IsTrue(ReadText(Response, 'error').Contains('30115'), 'Names the log table.');
        OrderHeader.Get(OrderId);
        Assert.IsFalse(OrderHeader."Fully Paid", 'Mock write and explicit commit rolled back.');
        AssertNoMarkers();
        Fixture.A2RemoveFixture();
    end;

    local procedure AssertNoMarkers()
    var
        PaidMarker: Record "Order Paid Marker ori";
    begin
        PaidMarker.SetFilter("Shop Code", 'X26ON|X26OFF|X26MISSING');
        Assert.IsTrue(PaidMarker.IsEmpty(), 'No successful write recorded.');
    end;

    local procedure Execute(RequestText: Text): JsonObject
    begin
        exit(ExecuteInLanguage(RequestText, 1033));
    end;

    local procedure ExecuteInLanguage(RequestText: Text; LanguageId: Integer) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        ResponseText: Text;
        EmptyTaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Shopify.Order.MarkAsPaid", MessageVersion, '', '', 'application/json', RequestContent, EmptyTaskId, LanguageId, MessageId, ResponseContent, ContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
    end;

    local procedure ReadText(Response: JsonObject; ParameterName: Text): Text
    var
        Token: JsonToken;
    begin
        if not Response.Get(ParameterName, Token) then
            exit('');
        if not Token.IsValue() then
            exit('');
        exit(Token.AsValue().AsText());
    end;
}

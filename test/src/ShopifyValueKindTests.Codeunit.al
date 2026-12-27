namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Microsoft.Inventory.Item;
using Microsoft.Sales.Customer;
using Microsoft.Sales.History;
using Origo.Bifrost;
using System.TestLibraries.Utilities;

/// <summary>
/// Issue #119: the nine types that read shopCode or shipmentNo as text answer every kind of JSON value as their help says.
/// Every request stops at a refusal before the connector is called.
/// </summary>
codeunit 97595 "Shopify Value Kind Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;

    var
        Assert: Codeunit "Library Assert";
        ShopCodeTok: Label '123', Locked = true;
        ShipmentNoTok: Label '97595119', Locked = true;
        TwentyCharsTok: Label 'BIFT119-ABCDEFGHIJKL', Locked = true;

    /// <summary>A request without the parameter is refused with MissingParameter in both languages.</summary>
    [Test]
    procedure Scenario_AC01_MissingParameterIsRefused()
    begin
        // Story #119, AC01 | Time: none | Risk: None
        Cleanup();
        CheckAllTypes('', 'MissingParameter');
    end;

    /// <summary>Null, an object, an array, empty text and 21 characters are refused with InvalidParameterFormat in both languages.</summary>
    [Test]
    procedure Scenario_AC01_UnreadableValuesAreRefused()
    begin
        // Story #119, AC01 | Time: none | Risk: None
        Cleanup();
        CheckAllTypes('null', 'InvalidParameterFormat');
        CheckAllTypes('{}', 'InvalidParameterFormat');
        CheckAllTypes('{"code":"123"}', 'InvalidParameterFormat');
        CheckAllTypes('[]', 'InvalidParameterFormat');
        CheckAllTypes('["123"]', 'InvalidParameterFormat');
        CheckAllTypes('""', 'InvalidParameterFormat');
        CheckAllTypes('"' + TwentyCharsTok + '1"', 'InvalidParameterFormat');
    end;

    /// <summary>A number, a boolean and text of up to 20 characters are looked up, also when no record has that code.</summary>
    [Test]
    procedure Scenario_AC02_NumberAndBooleanReachTheLookup()
    begin
        // Story #119, AC02 | Time: none | Risk: None
        Cleanup();
        CheckAllTypes('123', 'RecordNotFound');
        CheckAllTypes('"123"', 'RecordNotFound');
        CheckAllTypes('true', 'RecordNotFound');
        CheckAllTypes('"' + TwentyCharsTok + '"', 'RecordNotFound');
    end;

    /// <summary>A number finds the record whose code has the same digits: the disabled shop and the shipment without a Shopify order.</summary>
    [Test]
    procedure Scenario_AC02_NumberFindsTheRecord()
    var
        TypeName: Text;
        Number: Text;
        Failures: Text;
    begin
        // Story #119, AC02 | Time: none | Risk: None
        Cleanup();
        Seed();
        foreach TypeName in TypeNames() do begin
            Number := ShopCodeTok;
            if ParameterName(TypeName) = 'shipmentNo' then
                Number := ShipmentNoTok;
            CheckValue(TypeName, Number, 'PreconditionFailed', Failures);
            CheckValue(TypeName, '"' + Number + '"', 'PreconditionFailed', Failures);
        end;
        Cleanup();
        Assert.AreEqual('', Failures, 'A number finds the same record as its text.');
    end;

    /// <summary>The help names the refused values and says that a number or boolean is read as its text; it is English in both languages.</summary>
    [Test]
    procedure Scenario_AC01_HelpDescribesTheValues()
    begin
        // Story #119, AC01 | Time: none | Risk: None
        CheckHelpInLanguage(1033);
        CheckHelpInLanguage(1039);
    end;

    /// <summary>The corrected help is available with the restricted Bifrost Read role.</summary>
    [Test]
    procedure Scenario_AC01_ReadRoleReadsTheHelp()
    var
        LowerPermissions: Codeunit "Library - Lower Permissions";
        TypeName: Text;
        Failures: Text;
    begin
        // Story #119, AC01 | Time: none | Risk: None
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
        foreach TypeName in TypeNames() do
            CheckHelp(TypeName, Failures);
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.AreEqual('', Failures, 'Help under the Read role.');
    end;

    local procedure CheckHelpInLanguage(LanguageId: Integer)
    var
        PreviousLanguage: Integer;
        TypeName: Text;
        Failures: Text;
    begin
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        foreach TypeName in TypeNames() do
            CheckHelp(TypeName, Failures);
        GlobalLanguage(PreviousLanguage);
        Assert.AreEqual('', Failures, 'Help in language ' + Format(LanguageId, 0, 9));
    end;

    local procedure CheckHelp(TypeName: Text; var Failures: Text)
    var
        Contract: Interface "Msg Contract ori";
        Parameters: JsonArray;
        Errors: JsonArray;
        Entry: JsonToken;
        ParameterText: Text;
        ErrorText: Text;
        EntryText: Text;
    begin
        Contract := MessageTypeOf(TypeName);
        Contract.GetParameters(Parameters);
        foreach Entry in Parameters do begin
            Entry.WriteTo(EntryText);
            if ReadText(Entry.AsObject(), 'name') = ParameterName(TypeName) then
                ParameterText := EntryText;
        end;
        if not ParameterText.Contains('Send it as text; a number or boolean is read as its text.') then
            Failures += TypeName + ': the parameter text does not name numbers and booleans; ';
        if not ParameterText.Contains('"string"') then
            Failures += TypeName + ': the documented type is not string; ';

        // The entry of the parameter is the first InvalidParameterFormat entry; later ones belong to optional filters.
        Contract.GetErrors(Errors);
        foreach Entry in Errors do begin
            Entry.WriteTo(EntryText);
            if (ErrorText = '') and EntryText.Contains('InvalidParameterFormat') then
                ErrorText := EntryText;
        end;
        if not ErrorText.Contains('is empty, null, an object, an array or longer than 20 characters') then
            Failures += TypeName + ': the InvalidParameterFormat entry does not name the refused values; ';
        if ErrorText.Contains('not text') then
            Failures += TypeName + ': the InvalidParameterFormat entry still says "not text"; ';
    end;

    local procedure CheckAllTypes(ValueJson: Text; ExpectedCode: Text)
    var
        TypeName: Text;
        Failures: Text;
    begin
        foreach TypeName in TypeNames() do
            CheckValue(TypeName, ValueJson, ExpectedCode, Failures);
        Assert.AreEqual('', Failures, 'Value ' + ValueJson);
    end;

    local procedure CheckValue(TypeName: Text; ValueJson: Text; ExpectedCode: Text; var Failures: Text)
    begin
        CheckValueInLanguage(TypeName, ValueJson, ExpectedCode, 1033, Failures);
        CheckValueInLanguage(TypeName, ValueJson, ExpectedCode, 1039, Failures);
    end;

    local procedure CheckValueInLanguage(TypeName: Text; ValueJson: Text; ExpectedCode: Text; LanguageId: Integer; var Failures: Text)
    var
        Response: JsonObject;
    begin
        Response := Execute(TypeName, RequestText(TypeName, ValueJson), LanguageId);
        if (ReadText(Response, 'status') <> 'Error') or (ReadText(Response, 'code') <> ExpectedCode) or (ReadText(Response, 'parameter') <> ParameterName(TypeName)) then
            Failures += StrSubstNo('%1 (%2): %3 %4 %5; ', TypeName, LanguageId, ReadText(Response, 'status'), ReadText(Response, 'code'), ReadText(Response, 'parameter'));
    end;

    local procedure RequestText(TypeName: Text; ValueJson: Text): Text
    var
        Properties: List of [Text];
        PropertyText: Text;
        Result: Text;
    begin
        // Company.Add and Product.AddItems check their other parameters before the shop lookup, so those are valid here.
        if ValueJson <> '' then
            Properties.Add('"' + ParameterName(TypeName) + '":' + ValueJson);
        case TypeName of
            'Shopify.Company.Add':
                Properties.Add('"customerNos":["BIFT119"],"expectedCount":1');
            'Shopify.Product.AddItems':
                Properties.Add('"itemNos":["BIFT119"]');
        end;
        foreach PropertyText in Properties do begin
            if Result <> '' then
                Result += ',';
            Result += PropertyText;
        end;
        exit('{' + Result + '}');
    end;

    local procedure Execute(TypeName: Text; RequestJson: Text; LanguageId: Integer) ResponseJson: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        ResponseText: Text;
        TaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
    begin
        RequestContent.AddText(RequestJson);
        Dispatcher.EnqueueAndProcess(MessageTypeOf(TypeName), MessageVersion, '', '', 'application/json', RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        ResponseJson.ReadFrom(ResponseText);
    end;

    local procedure MessageTypeOf(TypeName: Text): Enum "Message Type ori"
    var
        MessageType: Enum "Message Type ori";
    begin
        exit(Enum::"Message Type ori".FromInteger(MessageType.Ordinals().Get(MessageType.Names().IndexOf(TypeName))));
    end;

    local procedure ParameterName(TypeName: Text): Text
    begin
        if TypeName = 'Shopify.Fulfillment.Sync' then
            exit('shipmentNo');
        exit('shopCode');
    end;

    local procedure TypeNames() Names: List of [Text]
    begin
        Names.Add('Shopify.Inventory.Sync');
        Names.Add('Shopify.Company.Add');
        Names.Add('Shopify.Customer.Sync');
        Names.Add('Shopify.Order.Import');
        Names.Add('Shopify.Product.AddItems');
        Names.Add('Shopify.Product.Sync');
        Names.Add('Shopify.Product.SyncImages');
        Names.Add('Shopify.Product.SyncPrices');
        Names.Add('Shopify.Fulfillment.Sync');
    end;

    local procedure Seed()
    var
        Shop: Record "Shpfy Shop";
        SalesShipmentHeader: Record "Sales Shipment Header";
        Customer: Record Customer;
        Item: Record Item;
    begin
        // The shop stays disabled and the shipment has no Shopify order, so every type stops at PreconditionFailed.
        Shop.Init();
        Shop.Code := ShopCodeTok;
        Shop.Insert(false);
        SalesShipmentHeader.Init();
        SalesShipmentHeader."No." := ShipmentNoTok;
        SalesShipmentHeader.Insert(false);
        Customer.Init();
        Customer."No." := 'BIFT119';
        Customer.Insert(false);
        Item.Init();
        Item."No." := 'BIFT119';
        Item.Insert(false);
    end;

    local procedure Cleanup()
    var
        Shop: Record "Shpfy Shop";
        SalesShipmentHeader: Record "Sales Shipment Header";
        Customer: Record Customer;
        Item: Record Item;
    begin
        Shop.SetRange(Code, ShopCodeTok);
        Shop.DeleteAll(false);
        SalesShipmentHeader.SetRange("No.", ShipmentNoTok);
        SalesShipmentHeader.DeleteAll(false);
        Customer.SetRange("No.", 'BIFT119');
        Customer.DeleteAll(false);
        Item.SetRange("No.", 'BIFT119');
        Item.DeleteAll(false);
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

namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.VAT.Setup;
using Microsoft.Integration.Shopify;
using Microsoft.Inventory.Item;
using Microsoft.Inventory.Setup;
using Microsoft.Sales.Document;
using Origo.Bifrost;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>
/// Issue #9: Shopify.Product.SyncPrices. The call that sends changed variant prices to the live Shopify GraphQL API
/// cannot be reached from a container; the tests cover the connector price sync without changed variants, the
/// refusals and the permission check.
/// </summary>
codeunit 97440 "Shpfy Prod SyncPrices Test ori"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        ShopCodeTok: Label 'BIFT9', Locked = true;
        SyncPricesFailureEnuTok: Label 'Can not send the prices of shop BIFT9 to Shopify.', Locked = true;
        SyncPricesFailureIslTok: Label 'Ekki er hægt að senda verð verslunar BIFT9 til Shopify.', Locked = true;
        UnsupportedTestLanguageErr: Label 'Unsupported connector expectation language: %1.', Locked = true;

    /// <summary>An enabled shop without mapped products runs the connector price sync and succeeds with nothing to send.</summary>
    [Test]
    procedure EnabledShopSucceeds()
    var
        Response: JsonObject;
    begin
        Initialize();
        SeedShop(true);
        Response := Execute(ShopCodeTok);
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Success status.');
        Assert.AreEqual(ShopCodeTok, ReadText(Response, 'shopCode'), 'Shop code echoed.');
        Assert.AreEqual('0', ReadText(Response, 'productsConsidered'), 'No mapped products.');
        Cleanup();
    end;

    /// <summary>A mapped variant with a changed price makes the connector call Shopify, which a container cannot reach: the failure is returned as a refusal.</summary>
    [Test]
    procedure ConnectorFailureIsRefused()
    var
        ShopifyVariant: Record "Shpfy Variant";
        Shop: Record "Shpfy Shop";
        ShopRef: RecordRef;
        Response: JsonObject;
        ResponseText: Text;
    begin
        Initialize();
        SeedShop(true);
        SeedMappedVariant();
        Response := Execute(ShopCodeTok);
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Connector failure status.');
        Assert.AreEqual('BusinessCentralError', ReadText(Response, 'code'), 'Connector failure code.');
        ResponseText := ReadText(Response, 'error');
        Assert.IsTrue(ResponseText.StartsWith(ExpectedSyncPricesFailure()), 'The app refusal sentence must use the test session language: ' + ResponseText);
        Shop.Get(ShopCodeTok);
        ShopRef.GetTable(Shop);
        Assert.IsTrue(ResponseText.Contains(ShopRef.Field(2).Caption()), 'The refusal must name the connector cause (missing Shopify Admin URL), not a setup failure: ' + ResponseText);
        Assert.IsFalse(HasSetupCause(ResponseText), 'The refusal must not come from localized price calculation setup: ' + ResponseText);
        Assert.IsFalse(ResponseText.Contains('Posting Group'), 'The refusal must not come from price calculation setup: ' + ResponseText);
        ShopifyVariant.Get(940000010);
        Assert.AreEqual(1, ShopifyVariant.Price, 'A refused sync must leave the stored variant price unchanged.');
        Assert.AreEqual(0DT, ShopifyVariant."Updated At", 'A refused sync must leave Updated At blank.');
        Cleanup();
    end;

    /// <summary>A request without shopCode is refused with MissingParameter and changes nothing.</summary>
    [Test]
    procedure MissingKeyIsRefused()
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := ExecuteRaw('{}');
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Missing key status.');
        Assert.AreEqual('MissingParameter', ReadText(Response, 'code'), 'Missing key code.');
        Assert.AreEqual('shopCode', ReadText(Response, 'parameter'), 'Missing key parameter.');
    end;

    /// <summary>An unknown key is refused as UnknownParameter.</summary>
    [Test]
    procedure UnknownKeyIsRefused()
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := ExecuteRaw('{"shopCode":"X","bogus":true}');
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Unknown key status.');
        Assert.AreEqual('UnknownParameter', ReadText(Response, 'code'), 'Unknown key code.');
    end;

    /// <summary>A shop that does not exist is refused as RecordNotFound.</summary>
    [Test]
    procedure UnknownShopIsRefused()
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := Execute('BIFT9-NONE');
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Unknown shop status.');
        Assert.AreEqual('RecordNotFound', ReadText(Response, 'code'), 'Unknown shop code.');
    end;

    /// <summary>A shop that is not enabled is refused as PreconditionFailed and left unchanged.</summary>
    [Test]
    procedure DisabledShopIsRefused()
    var
        Shop: Record "Shpfy Shop";
        Response: JsonObject;
    begin
        Initialize();
        SeedShop(false);
        Response := Execute(ShopCodeTok);
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Disabled shop status.');
        Assert.AreEqual('PreconditionFailed', ReadText(Response, 'code'), 'Disabled shop code.');
        Shop.Get(ShopCodeTok);
        Assert.IsFalse(Shop.Enabled, 'Shop stays disabled.');
        Cleanup();
    end;

    /// <summary>A caller without the app permissions is refused and nothing runs.</summary>
    [Test]
    procedure CallerWithoutPermissionIsRefused()
    var
        Response: JsonObject;
    begin
        Initialize();
        SeedShop(true);
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
        Response := Execute(ShopCodeTok);
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Caller without permission status.');
        Assert.AreEqual('PermissionDenied', ReadText(Response, 'code'), 'Caller without permission code.');
        Cleanup();
    end;

    /// <summary>The setup-cause guard detects a real missing VAT Posting Setup in the session language.</summary>
    [Test]
    procedure Scenario_AC04_MissingVATSetupIsNamedInSessionLanguage()
    var
        Item: Record Item;
        VATProdPostingGroup: Record "VAT Product Posting Group";
        VATPostingSetup: Record "VAT Posting Setup";
        Response: JsonObject;
        ErrorText: Text;
    begin
        // Story #94, AC04 | Time: Today and WorkDate ignored | Risk: None
        Initialize();
        SeedShop(true);
        SeedMappedVariant();
        VATProdPostingGroup.Init();
        VATProdPostingGroup.Code := 'BIFT9-V';
        VATProdPostingGroup.Insert();
        Item.Get('BIFT9-I');
        Item."VAT Prod. Posting Group" := VATProdPostingGroup.Code;
        Item.Modify();
        Commit();
        Response := Execute(ShopCodeTok);
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Missing VAT setup status.');
        Assert.AreEqual('BusinessCentralError', ReadText(Response, 'code'), 'Missing VAT setup code.');
        ErrorText := ReadText(Response, 'error');
        Assert.IsTrue(HasSetupCause(ErrorText), 'The guard must recognize a real setup refusal: ' + ErrorText);
        Assert.IsTrue(ErrorText.Contains(VATPostingSetup.TableCaption()), 'The refusal must name VAT Posting Setup: ' + ErrorText);
        Assert.IsTrue(ErrorText.Contains('BIFT9-V'), 'The refusal must name the missing fixture VAT product group: ' + ErrorText);
        Cleanup();
    end;

    local procedure HasSetupCause(ErrorText: Text): Boolean
    var
        VATPostingSetup: Record "VAT Posting Setup";
        GeneralPostingSetup: Record "General Posting Setup";
        Item: Record Item;
        SalesHeader: Record "Sales Header";
    begin
        exit(ErrorText.Contains(VATPostingSetup.TableCaption()) or
            ErrorText.Contains(VATPostingSetup.FieldCaption("VAT Bus. Posting Group")) or
            ErrorText.Contains(GeneralPostingSetup.TableCaption()) or
            ErrorText.Contains(Item.FieldCaption("Gen. Prod. Posting Group")) or
            ErrorText.Contains(Item.FieldCaption("VAT Prod. Posting Group")) or
            ErrorText.Contains(Item.FieldCaption("Inventory Posting Group")) or
            ErrorText.Contains(SalesHeader.FieldCaption("Gen. Bus. Posting Group")) or
            ErrorText.Contains(SalesHeader.FieldCaption("Customer Posting Group")));
    end;

    local procedure Initialize()
    begin
        Cleanup();
    end;

    local procedure SeedShop(Enabled: Boolean)
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.Init();
        Shop.Code := CopyStr(ShopCodeTok, 1, MaxStrLen(Shop.Code));
        Shop.Insert();
        Shop.Enabled := Enabled;
        Shop.Modify();
        Commit();
    end;

    local procedure SeedMappedVariant()
    var
        GenProdPostingGroup: Record "Gen. Product Posting Group";
        VATProdPostingGroup: Record "VAT Product Posting Group";
        VATPostingSetup: Record "VAT Posting Setup";
        InventoryPostingGroup: Record "Inventory Posting Group";
        Item: Record Item;
        ShopifyProduct: Record "Shpfy Product";
        ShopifyVariant: Record "Shpfy Variant";
    begin
        Item.Init();
        Item."No." := 'BIFT9-I';
        Item.Insert();
        Item."Unit Price" := 25;
        GenProdPostingGroup.ReadIsolation := IsolationLevel::ReadCommitted;
        Assert.IsTrue(GenProdPostingGroup.FindFirst(), 'Fixture prerequisite missing: ' + GenProdPostingGroup.TableCaption());
        Item."Gen. Prod. Posting Group" := GenProdPostingGroup.Code;
        VATProdPostingGroup.Init();
        VATProdPostingGroup.Code := 'BIFT9-P';
        VATProdPostingGroup.Insert();
        VATPostingSetup.Init();
        VATPostingSetup."VAT Bus. Posting Group" := '';
        VATPostingSetup."VAT Prod. Posting Group" := VATProdPostingGroup.Code;
        VATPostingSetup."VAT Calculation Type" := VATPostingSetup."VAT Calculation Type"::"Normal VAT";
        VATPostingSetup."VAT %" := 0;
        VATPostingSetup.Insert();
        Item."VAT Prod. Posting Group" := VATProdPostingGroup.Code;
        InventoryPostingGroup.ReadIsolation := IsolationLevel::ReadCommitted;
        Assert.IsTrue(InventoryPostingGroup.FindFirst(), 'Fixture prerequisite missing: ' + InventoryPostingGroup.TableCaption());
        Item."Inventory Posting Group" := InventoryPostingGroup.Code;
        Item.Modify();
        ShopifyProduct.Init();
        ShopifyProduct.Id := 940000009;
        ShopifyProduct."Shop Code" := CopyStr(ShopCodeTok, 1, MaxStrLen(ShopifyProduct."Shop Code"));
        ShopifyProduct."Item SystemId" := Item.SystemId;
        ShopifyProduct.Insert();
        ShopifyVariant.Init();
        ShopifyVariant.Id := 940000010;
        ShopifyVariant."Product Id" := ShopifyProduct.Id;
        ShopifyVariant."Shop Code" := ShopifyProduct."Shop Code";
        ShopifyVariant."Item SystemId" := Item.SystemId;
        ShopifyVariant.Price := 1;
        ShopifyVariant.Insert();
        Commit();
    end;

    local procedure Cleanup()
    var
        VATPostingSetup: Record "VAT Posting Setup";
        VATProdPostingGroup: Record "VAT Product Posting Group";
        Shop: Record "Shpfy Shop";
        Item: Record Item;
        ShopifyProduct: Record "Shpfy Product";
        ShopifyVariant: Record "Shpfy Variant";
    begin
        if ShopifyVariant.Get(940000010) then
            ShopifyVariant.Delete();
        if ShopifyProduct.Get(940000009) then
            ShopifyProduct.Delete();
        if Item.Get('BIFT9-I') then
            Item.Delete();
        if VATPostingSetup.Get('', 'BIFT9-P') then
            VATPostingSetup.Delete();
        if VATPostingSetup.Get('', 'BIFT9-V') then
            VATPostingSetup.Delete();
        if VATProdPostingGroup.Get('BIFT9-P') then
            VATProdPostingGroup.Delete();
        if VATProdPostingGroup.Get('BIFT9-V') then
            VATProdPostingGroup.Delete();
        if Shop.Get(ShopCodeTok) then
            Shop.Delete(true);
        Commit();
    end;

    local procedure Execute(ShopCode: Text): JsonObject
    begin
        exit(ExecuteRaw('{"shopCode":"' + ShopCode + '"}'));
    end;

    local procedure ExecuteRaw(RequestText: Text) ResponseJson: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseTempBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseStream: InStream;
        ResponseContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        EmptyTaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Shopify.Product.SyncPrices", MessageVersion, '', '', 'application/json', RequestContent, EmptyTaskId, GlobalLanguage(), MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseStream);
        ResponseContent.GetSubText(ResponseText, 1);
        ResponseJson.ReadFrom(ResponseText);
    end;

    local procedure ExpectedSyncPricesFailure(): Text
    begin
        case GlobalLanguage() of
            1033:
                exit(SyncPricesFailureEnuTok);
            1039:
                exit(SyncPricesFailureIslTok);
            else
                Error(UnsupportedTestLanguageErr, GlobalLanguage());
        end;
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

namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Origo.Bifrost;
using System.TestLibraries.Utilities;

/// <summary>Verifies issue 86 through the public Dispatcher in English and Icelandic without calling Shopify.</summary>
codeunit 97580 "Shopify App Status Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";

    /// <summary>No shop is not ready and offers the first setup step in both languages.</summary>
    [Test]
    procedure NoShopInBothLanguages()
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.DeleteAll(false);
        VerifyState(1033, false, false);
        VerifyState(1039, false, false);
    end;

    /// <summary>A disabled shop leaves only enabling incomplete.</summary>
    [Test]
    procedure DisabledShopInBothLanguages()
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.DeleteAll(false);
        SeedShop('X86-DISABLED', false);
        VerifyState(1033, true, false);
        VerifyState(1039, true, false);
    end;

    /// <summary>One enabled shop is sufficient even when another shop is disabled.</summary>
    [Test]
    procedure EnabledShopInBothLanguages()
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.DeleteAll(false);
        SeedShop('X86-DISABLED', false);
        SeedShop('X86-ENABLED', true);
        VerifyState(1033, true, true);
        VerifyState(1039, true, true);
    end;

    /// <summary>Shopify setup changes do not overwrite the Foundation app's answer.</summary>
    [Test]
    procedure OtherAppIsIgnored()
    var
        Shop: Record "Shpfy Shop";
        BeforeResult: JsonObject;
        AfterResult: JsonObject;
        LanguageId: Integer;
    begin
        foreach LanguageId in LanguageIds() do begin
            Shop.DeleteAll(false);
            BeforeResult := Execute('Bifrost Foundation', LanguageId);
            SeedShop('X86-ENABLED', true);
            AfterResult := Execute('Bifrost Foundation', LanguageId);
            Assert.AreEqual(ReadText(BeforeResult, 'ready'), ReadText(AfterResult, 'ready'), 'Another app keeps its ready state.');
            Assert.AreEqual(ReadText(BeforeResult, 'nextStep'), ReadText(AfterResult, 'nextStep'), 'Another app keeps its next step.');
            Assert.AreEqual(ReadText(BeforeResult, 'statusSource'), ReadText(AfterResult, 'statusSource'), 'Another app keeps its status source.');
        end;
    end;

    local procedure VerifyState(LanguageId: Integer; HasShop: Boolean; IsReady: Boolean)
    var
        Result: JsonObject;
        Step: JsonObject;
        Token: JsonToken;
        Steps: JsonArray;
        Notes: JsonArray;
    begin
        Result := Execute('Bifrost Shopify', LanguageId);
        Assert.AreEqual('app', ReadText(Result, 'statusSource'), 'The app answers for itself.');
        Result.Get('ready', Token);
        Assert.AreEqual(IsReady, Token.AsValue().AsBoolean(), 'Readiness reflects enabled shops.');
        Result.Get('setupSteps', Token);
        Steps := Token.AsArray();
        Assert.AreEqual(2, Steps.Count(), 'Two real setup steps.');
        Steps.Get(0, Token);
        Step := Token.AsObject();
        Assert.AreEqual('SHOP', ReadText(Step, 'code'), 'Create shop first.');
        Step.Get('completed', Token);
        Assert.AreEqual(HasShop, Token.AsValue().AsBoolean(), 'Shop existence.');
        Assert.IsTrue(Step.Contains('pageUrl'), 'Create step links to setup.');
        if LanguageId = 1039 then
            Assert.AreEqual('Stofnaðu Shopify verslun', ReadText(Step, 'name'), 'Icelandic setup step.')
        else
            Assert.AreEqual('Create a Shopify shop', ReadText(Step, 'name'), 'English setup step.');
        Steps.Get(1, Token);
        Step := Token.AsObject();
        Assert.AreEqual('ENABLE', ReadText(Step, 'code'), 'Enable shop second.');
        Step.Get('completed', Token);
        Assert.AreEqual(IsReady, Token.AsValue().AsBoolean(), 'Enabled shop existence.');
        Assert.IsTrue(Step.Contains('pageUrl'), 'Enable step links to setup.');
        if not HasShop then
            if LanguageId = 1039 then
                Assert.AreEqual('Opnaðu Shopify verslanir og stofnaðu verslun fyrir netverslunina þína.', ReadText(Result, 'nextStep'), 'Create is the next action.')
            else
                Assert.AreEqual('Open Shopify Shops and create a shop for your store.', ReadText(Result, 'nextStep'), 'Create is the next action.')
        else
            if not IsReady then
                if LanguageId = 1039 then
                    Assert.AreEqual('Opnaðu Shopify verslunarspjaldið, færðu inn stillingar verslunarinnar og virkjaðu hana.', ReadText(Result, 'nextStep'), 'Enable is the next action.')
                else
                    Assert.AreEqual('Open the Shopify Shop Card, enter the shop settings and enable the shop.', ReadText(Result, 'nextStep'), 'Enable is the next action.');
        Assert.IsTrue(Result.Contains('nextPageUrl'), 'Next action links to setup.');
        if IsReady then
            Assert.AreEqual('Data.Records.Get', ReadText(Result, 'nextMessageType'), 'Ready next action is read-only.');
        Result.Get('notes', Token);
        Notes := Token.AsArray();
        Assert.AreEqual(1, Notes.Count(), 'Detail explains the local-only check.');
    end;

    local procedure Execute(AppName: Text[250]; LanguageId: Integer) Result: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        Response: JsonObject;
        Token: JsonToken;
        ResponseText: Text;
        TaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
    begin
        RequestContent.AddText('{}');
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Help.Apps.Get", MessageVersion, AppName, '', 'application/json', RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Dispatcher succeeds: ' + ResponseText);
        Response.Get('result', Token);
        Result := Token.AsObject();
    end;

    local procedure SeedShop(ShopCode: Code[20]; IsEnabled: Boolean)
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.Init();
        Shop.Code := ShopCode;
        Shop.Enabled := IsEnabled;
        Shop.Insert(false);
    end;

    local procedure ReadText(Object: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if Object.Get(Name, Token) then
            exit(Token.AsValue().AsText());
        exit('');
    end;

    local procedure LanguageIds() Values: List of [Integer]
    begin
        Values.Add(1033);
        Values.Add(1039);
    end;
}

namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Origo.Bifrost;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Verifies issue 86 through the public Dispatcher in English and Icelandic without calling Shopify.</summary>
codeunit 97580 "Shopify App Status Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";

    // The role tests (#131) come first: Business Central remembers an execute right for the rest of the session, so a test
    // that ran this app's status codeunit with full rights before them would hide a missing execute right.

    /// <summary>A caller who can read the shops gets the normal answer without any permission set of this app (#131).</summary>
    [Test]
    procedure ReadableShopWithoutThisAppGetsTheAnswer()
    var
        Result: JsonObject;
        LanguageId: Integer;
    begin
        SeedOnlyEnabledShop();
        foreach LanguageId in LanguageIds() do begin
            Result := ExecuteAs('SHPFY FND READ ori', 'SHPFY SHOP READ ori', 'Bifrost Shopify', LanguageId);
            Assert.AreEqual('app', ReadText(Result, 'statusSource'), 'The app answers for itself.');
            Assert.AreEqual('true', LowerCase(ReadText(Result, 'ready')), 'The enabled shop is read.');
            Assert.AreEqual(ReadyText(LanguageId), ReadText(Result, 'nextStep'), 'The normal next step is kept.');
        end;
    end;

    /// <summary>The read Foundation role without this app's own sets gets an answer for this app and for Foundation (#131).</summary>
    [Test]
    procedure ReadRoleWithoutThisAppGetsAnAnswer()
    begin
        VerifyRole('SHPFY FND READ ori');
    end;

    /// <summary>The full Foundation role without this app's own sets gets an answer for this app and for Foundation (#131).</summary>
    [Test]
    procedure FullRoleWithoutThisAppGetsAnAnswer()
    begin
        VerifyRole('SHPFY FND FULL ori');
    end;

    /// <summary>The Foundation API role, which this app does not extend, gets an answer for this app and for Foundation (#131).</summary>
    [Test]
    procedure ApiRoleGetsAnAnswer()
    begin
        VerifyRole('BIFROST API ori');
    end;

    /// <summary>The read Foundation role, as assigned with this app's extension, gets an answer for this app and for Foundation (#131).</summary>
    [Test]
    procedure ReadRoleGetsAnAnswer()
    begin
        VerifyRole('BIFROST Read ori');
    end;

    /// <summary>The full Foundation role, as assigned with this app's extension, gets an answer for this app and for Foundation (#131).</summary>
    [Test]
    procedure FullRoleGetsAnAnswer()
    begin
        VerifyRole('BIFROST Full ori');
    end;

    /// <summary>The overview of all apps also answers a caller without any permission set of this app (#131).</summary>
    [Test]
    procedure OverviewWithoutThisAppGetsAnAnswer()
    var
        Result: JsonObject;
        Entry: JsonObject;
        LanguageId: Integer;
    begin
        SeedOnlyEnabledShop();
        foreach LanguageId in LanguageIds() do begin
            Result := ExecuteAs('SHPFY FND READ ori', '', '', LanguageId);
            Assert.IsTrue(FindApp(Result, 'setupNotFinished', 'Bifrost Shopify', Entry), 'The unreadable setup is listed as not finished: ' + Format(Result));
            Assert.AreEqual(UnreadableText(LanguageId), ReadText(Entry, 'nextStep'), 'The overview says how to get read permission.');
        end;
    end;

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

    local procedure VerifyRole(RoleId: Code[20])
    var
        OtherResult: JsonObject;
        LanguageId: Integer;
    begin
        // An enabled shop exists, so a ready answer would mean that the shops were read.
        SeedOnlyEnabledShop();
        foreach LanguageId in LanguageIds() do begin
            VerifyUnreadable(ExecuteAs(RoleId, '', 'Bifrost Shopify', LanguageId), LanguageId);
            OtherResult := ExecuteAs(RoleId, '', 'Bifrost Foundation', LanguageId);
            Assert.IsTrue(OtherResult.Contains('ready'), 'Another app gets its answer.');
        end;
    end;

    local procedure ExecuteAs(RoleId: Code[20]; ExtraRoleId: Code[20]; AppName: Text[250]; LanguageId: Integer): JsonObject
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        LoadDispatcher();
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet(RoleId);
        LowerPermissions.AddPermissionSet('SHPFY DISPATCH ori');
        if ExtraRoleId <> '' then
            LowerPermissions.AddPermissionSet(ExtraRoleId);
        Response := ExecuteDirect("Message Type ori"::"Help.Apps.Get", AppName, LanguageId);
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.AreEqual('Success', ReadText(Response, 'status'), RoleId + ': ' + Format(Response));
        Response.Get('result', Token);
        exit(Token.AsObject());
    end;

    /// <summary>
    /// Runs another message type with full rights. Foundation's read and API roles do not grant execute on Foundation's own
    /// message task; that is not what these tests are about. Help.WhoAmI.Get does not raise the app status event.
    /// </summary>
    local procedure LoadDispatcher()
    begin
        ExecuteDirect("Message Type ori"::"Help.WhoAmI.Get", '', GlobalLanguage());
    end;

    local procedure ExecuteDirect(MessageType: Enum "Message Type ori"; AppName: Text[250]; LanguageId: Integer) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseTempBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseInStream: InStream;
        ResponseContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        TaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
    begin
        RequestContent.AddText('{}');
        Dispatcher.EnqueueAndProcess(MessageType, MessageVersion, AppName, '', 'application/json', RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        Response.ReadFrom(ResponseInStream);
    end;

    local procedure SeedOnlyEnabledShop()
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.DeleteAll(false);
        SeedShop('X131-ENABLED', true);
    end;

    local procedure VerifyUnreadable(Result: JsonObject; LanguageId: Integer)
    var
        Token: JsonToken;
    begin
        Assert.AreEqual('app', ReadText(Result, 'statusSource'), 'The app answers for itself.');
        Result.Get('ready', Token);
        Assert.IsFalse(Token.AsValue().AsBoolean(), 'An unreadable setup is not ready.');
        Assert.AreEqual(UnreadableText(LanguageId), ReadText(Result, 'nextStep'), 'The next step names the missing permission.');
        Assert.IsFalse(Result.Contains('nextPageUrl'), 'No page link to a page the caller cannot open.');
        if Result.Get('setupSteps', Token) then
            Assert.AreEqual(0, Token.AsArray().Count(), 'No step is reported, because its state is unknown.');
        Result.Get('notes', Token);
        Assert.AreEqual(1, Token.AsArray().Count(), 'Detail explains the local-only check.');
    end;

    local procedure UnreadableText(LanguageId: Integer): Text
    begin
        if LanguageId = 1039 then
            exit('Ekki er hægt að lesa uppsetningu Shopify. Biddu kerfisstjóra um lesheimild á Shopify verslanir, til dæmis heimildasettið Shpfy - Read.');
        exit('The Shopify setup cannot be read. Ask an administrator for read permission on Shopify shops, for example the permission set Shpfy - Read.');
    end;

    local procedure ReadyText(LanguageId: Integer): Text
    begin
        if LanguageId = 1039 then
            exit('Lestu Shopify verslanir með Data.Records.Get áður en þú velur verslun til að vinna með.');
        exit('Read the Shopify shops with Data.Records.Get before choosing a shop to work with.');
    end;

    local procedure FindApp(Result: JsonObject; ListName: Text; AppName: Text; var Entry: JsonObject): Boolean
    var
        Token: JsonToken;
        EntryToken: JsonToken;
    begin
        if not Result.Get(ListName, Token) then
            exit(false);
        foreach EntryToken in Token.AsArray() do begin
            Entry := EntryToken.AsObject();
            if ReadText(Entry, 'name') = AppName then
                exit(true);
        end;
        exit(false);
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

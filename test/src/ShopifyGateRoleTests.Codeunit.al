namespace Origo.Bifrost.Shopify.Test;
using Origo.Bifrost;
using System.TestLibraries.Utilities;

/// <summary>Checks the executable discovery predicate of every Shopify operation under exact adapter roles, in both languages.</summary>
codeunit 97596 "Shopify Gate Role Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;
    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";

    /// <summary>The read role cannot enable any Shopify operation in English.</summary>
    [Test]
    procedure ReadRoleEnglish()
    begin
        CheckRole(false, 1033);
    end;

    /// <summary>The read role cannot enable any Shopify operation in Icelandic.</summary>
    [Test]
    procedure ReadRoleIcelandic()
    begin
        CheckRole(false, 1039);
    end;

    /// <summary>The full role, with the required Microsoft business permissions, enables every operation in English.</summary>
    [Test]
    procedure FullRoleEnglish()
    begin
        CheckRole(true, 1033);
    end;

    /// <summary>The full role, with the required Microsoft business permissions, enables every operation in Icelandic.</summary>
    [Test]
    procedure FullRoleIcelandic()
    begin
        CheckRole(true, 1039);
    end;

    // #100 AC15-AC22: exact Read/Full roles, both LCIDs; no connector input is supplied.
    local procedure CheckRole(FullRole: Boolean; LanguageId: Integer)
    var
        MessageType: Enum "Message Type ori";
        Names: List of [Text];
        Ordinals: List of [Integer];
        Name: Text;
        Index: Integer;
        Count: Integer;
        PreviousLanguage: Integer;
        Enabled: Boolean;
        Callable: Boolean;
        ResponseCode: Text;
        Failures: Text;
    begin
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Names := MessageType.Names();
        Ordinals := MessageType.Ordinals();
        foreach Name in Names do begin
            Index += 1;
            if CopyStr(Name, 1, 8) = 'Shopify.' then begin
                Count += 1;
                MessageType := Enum::"Message Type ori".FromInteger(Ordinals.Get(Index));
                LowerPermissions.StartLoggingNAVPermissions();
                if FullRole then begin
                    LowerPermissions.SetExactPermissionSet('BIFROST Full ori');
                    LowerPermissions.AddPermissionSet('D365 BUS FULL ACCESS');
                    LowerPermissions.AddPermissionSet('Shpfy - Admin');
                end else begin
                    LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
                    LowerPermissions.AddPermissionSet('Shpfy - Read');
                end;
                Enabled := false;
                Callable := TryIsEnabled(MessageType, Enabled);
                if FullRole and Callable and Enabled then
                    ResponseCode := DispatchMissingInput(MessageType, LanguageId);
                LowerPermissions.StopLoggingNAVPermissions();
                if FullRole <> (Callable and Enabled) then
                    Failures += Name + ': availability does not follow the role; ';
                if FullRole and Callable and Enabled then
                    if not (ResponseCode in ['MissingParameter', 'InvalidParameter', 'InvalidParameterFormat', 'ConfirmationRequired']) then
                        Failures += Name + ': Full did not reach input validation (' + ResponseCode + '); ';
            end;
        end;
        GlobalLanguage(PreviousLanguage);
        Assert.AreEqual(26, Count, 'Every candidate Shopify operation was checked.');
        Assert.AreEqual('', Failures, 'Role matrix at ' + Format(LanguageId, 0, 9));
    end;


    local procedure DispatchMissingInput(MessageType: Enum "Message Type ori"; LanguageId: Integer): Text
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
        Dispatcher.EnqueueAndProcess(MessageType, MessageVersion, '', '', 'application/json', RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        if Response.Get('code', Token) then
            exit(Token.AsValue().AsText());
        exit(ResponseText);
    end;

    [TryFunction]
    local procedure TryIsEnabled(MessageType: Enum "Message Type ori"; var Enabled: Boolean)
    var
        Implementation: Interface "Msg Interface ori";
    begin
        Implementation := MessageType;
        Enabled := Implementation.IsEnabled();
    end;
}

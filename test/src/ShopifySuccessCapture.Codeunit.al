namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Origo.Bifrost;

/// <summary>Issue #90: opt-in screenshot fixture. Run one Capture method with isolation disabled, then CleanupCapture.</summary>
codeunit 97584 "Shopify Success Capture ori"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;

    var
        Support: Codeunit "Shopify Success Support ori";

    /// <summary>Leaves verified mocked success records for English screenshots on an owned demo tenant.</summary>
    [Test]
    procedure CaptureEnglish()
    begin
        Capture(1033);
    end;

    /// <summary>Leaves verified mocked success records for Icelandic screenshots on an owned demo tenant.</summary>
    [Test]
    procedure CaptureIcelandic()
    begin
        Capture(1039);
    end;

    /// <summary>Removes every reserved record and verifies cleanup; run after taking screenshots.</summary>
    [Test]
    procedure CleanupCapture()
    begin
        Support.Cleanup();
        Support.AssertClean();
    end;

    local procedure Capture(LanguageId: Integer)
    var
        ConnectorStub: Codeunit "Shopify Success Stub ori";
        PreviousLanguage: Integer;
        Response: JsonObject;
    begin
        Support.Seed();
        BindSubscription(ConnectorStub);
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Response := Support.Execute("Message Type ori"::"Shopify.Order.Import", '{"shopCode":"XMOCK90"}');
        Support.AssertImported(Response);
        Response := Support.Execute("Message Type ori"::"Shopify.Fulfillment.Sync", '{"shipmentNo":"XMOCK90-S1"}');
        Support.AssertFulfilled(Response);
        GlobalLanguage(PreviousLanguage);
        UnbindSubscription(ConnectorStub);
        Commit();
    end;
}

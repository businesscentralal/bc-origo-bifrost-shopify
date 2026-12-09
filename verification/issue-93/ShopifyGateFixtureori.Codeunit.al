namespace Origo.Bifrost.Shopify.Test;
using Microsoft.Integration.Shopify;
using System.Globalization;
using System.TestLibraries.Utilities;

/// <summary>Creates and removes only local release-gate fixtures, without connector validation or outbound requests.</summary>
codeunit 97595 "Shopify Gate Fixture ori"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;

    /// <summary>Adds a local location mapping to the enabled baseline shop and a dedicated Icelandic language.</summary>
    [Test]
    procedure SeedUpgradeMapping()
    var
        Shop: Record "Shpfy Shop";
        ShopLocation: Record "Shpfy Shop Location";
        Language: Record Language;
    begin
        Shop.Get('X86-STATUS');
        Shop.TestField(Enabled, true);
        ShopLocation.Init();
        ShopLocation."Shop Code" := Shop.Code;
        ShopLocation.Id := -93;
        ShopLocation.Name := 'X93 local release fixture';
        ShopLocation."Default Location Code" := 'BLUE';
        ShopLocation."Location Filter" := 'BLUE';
        ShopLocation.Active := true;
        ShopLocation.Insert(false);
        if not Language.Get('X93ISL') then begin
            Language.Init();
            Language.Code := 'X93ISL';
            Language.Name := 'X93 Icelandic test language';
            Language."Windows Language ID" := 1039;
            Language.Insert(false);
        end;
        Commit();
    end;

    /// <summary>Asserts that the configured shop and its location mapping survived the version upgrade.</summary>
    [Test]
    procedure VerifyUpgradeMapping()
    var
        Shop: Record "Shpfy Shop";
        ShopLocation: Record "Shpfy Shop Location";
    begin
        Shop.Get('X86-STATUS');
        Shop.TestField(Enabled, true);
        ShopLocation.Get(Shop.Code, -93);
        ShopLocation.TestField("Default Location Code", 'BLUE');
        ShopLocation.TestField("Location Filter", 'BLUE');
        ShopLocation.TestField(Active, true);
    end;

    /// <summary>Removes the explicit gate mapping and language; the released status fixture removes its shop.</summary>
    [Test]
    procedure RemoveGateFixtures()
    var
        ShopLocation: Record "Shpfy Shop Location";
        Language: Record Language;
        Assert: Codeunit "Library Assert";
    begin
        ShopLocation.SetRange("Shop Code", 'X86-STATUS');
        ShopLocation.SetRange(Id, -93);
        ShopLocation.DeleteAll(false);
        if Language.Get('X93ISL') then
            Language.Delete(false);
        Assert.IsTrue(ShopLocation.IsEmpty(), 'The local release mapping was removed.');
        Commit();
    end;
}

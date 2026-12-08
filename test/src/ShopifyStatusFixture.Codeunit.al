namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using System.TestLibraries.Utilities;

/// <summary>Seeds local-only issue 86 demo shops for bilingual MCP and Web Client evidence.</summary>
codeunit 97581 "Shopify Status Fixture ori"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;

    /// <summary>Seeds a disabled shop without authentication or connector triggers.</summary>
    [Test]
    procedure A1SeedDisabled()
    var
        Shop: Record "Shpfy Shop";
    begin
        Cleanup();
        Shop.Init();
        Shop.Code := 'X86-STATUS';
        Shop.Insert(false);
        Commit();
    end;

    /// <summary>Sets only the fixture's local enabled flag; never calls Shopify.</summary>
    [Test]
    procedure A2SeedEnabled()
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.Get('X86-STATUS');
        Shop.Enabled := true;
        Shop.Modify(false);
        Commit();
    end;

    /// <summary>Removes the fixture and verifies cleanup.</summary>
    [Test]
    procedure A3RemoveFixture()
    var
        Shop: Record "Shpfy Shop";
        Assert: Codeunit "Library Assert";
    begin
        Cleanup();
        Shop.SetRange(Code, 'X86-STATUS');
        Assert.IsTrue(Shop.IsEmpty(), 'Status fixture removed.');
    end;

    local procedure Cleanup()
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.SetRange(Code, 'X86-STATUS');
        Shop.DeleteAll(false);
        Commit();
    end;
}

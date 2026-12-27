namespace Origo.Bifrost.Shopify.Test;

using Origo.Bifrost;
using System.TestLibraries.Utilities;

/// <summary>Issue #121: every Shopify help example contains a complete request envelope.</summary>
codeunit 97594 "Shopify Example Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = BlockOutboundRequests;

    var
        Assert: Codeunit "Library Assert";

    /// <summary>Checks every example of every registered Shopify message type.</summary>
    [Test]
    procedure Scenario_AC02_AllExamplesHaveTypeAndData()
    begin
        // Story #121, AC02 | Time: none | Risk: None
        CheckAllExamples();
    end;

    /// <summary>Help examples remain available with the restricted Bifrost Read role.</summary>
    [Test]
    procedure Scenario_AC02_ReadRoleCanReadAllExamples()
    var
        LowerPermissions: Codeunit "Library - Lower Permissions";
    begin
        // Story #121, AC02 | Time: none | Risk: None
        LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
        CheckAllExamples();
    end;

    /// <summary>The corrected variant example keeps its original parameter values inside data.</summary>
    [Test]
    procedure Scenario_AC01_VariantExampleKeepsParameters()
    var
        Contract: Interface "Msg Contract ori";
        Request: JsonObject;
        Data: JsonObject;
        Examples: JsonArray;
        ItemNos: JsonArray;
        Token: JsonToken;
    begin
        // Story #121, AC01 | Time: none | Risk: None
        Contract := Enum::"Message Type ori"::"Shopify.Product.AddItemsAsVariants";
        Assert.IsTrue(Contract.GetExamples(Examples), 'Variant examples are supplied.');
        Assert.AreEqual(1, Examples.Count(), 'The variant example is retained.');
        Examples.Get(0, Token);
        Token.AsObject().Get('request', Token);
        Request := Token.AsObject();
        Request.Get('type', Token);
        Assert.AreEqual('Shopify.Product.AddItemsAsVariants', Token.AsValue().AsText(), 'The request names the variant operation.');
        Request.Get('data', Token);
        Data := Token.AsObject();
        Data.Get('productId', Token);
        Assert.AreEqual(123456, Token.AsValue().AsInteger(), 'The product is unchanged.');
        Data.Get('expectedCount', Token);
        Assert.AreEqual(2, Token.AsValue().AsInteger(), 'The confirmation count is unchanged.');
        Data.Get('itemNos', Token);
        ItemNos := Token.AsArray();
        Assert.AreEqual(2, ItemNos.Count(), 'Both items are retained.');
        ItemNos.Get(0, Token);
        Assert.AreEqual('1000', Token.AsValue().AsText(), 'The first item is unchanged.');
        ItemNos.Get(1, Token);
        Assert.AreEqual('1001', Token.AsValue().AsText(), 'The second item is unchanged.');
    end;

    local procedure CheckAllExamples()
    var
        MessageType: Enum "Message Type ori";
        Contract: Interface "Msg Contract ori";
        Names: List of [Text];
        Ordinals: List of [Integer];
        Name: Text;
        Index: Integer;
        TypeCount: Integer;
        ExampleIndex: Integer;
        Examples: JsonArray;
        Example: JsonToken;
    begin
        Names := MessageType.Names();
        Ordinals := MessageType.Ordinals();
        foreach Name in Names do begin
            Index += 1;
            if Name.StartsWith('Shopify.') then begin
                TypeCount += 1;
                Contract := Enum::"Message Type ori".FromInteger(Ordinals.Get(Index));
                Clear(Examples);
                Assert.IsTrue(Contract.GetExamples(Examples), Name + ': examples are supplied.');
                Assert.IsTrue(Examples.Count() > 0, Name + ': at least one example is checked.');
                for ExampleIndex := 0 to Examples.Count() - 1 do begin
                    Examples.Get(ExampleIndex, Example);
                    CheckEnvelope(Name, Example.AsObject());
                end;
            end;
        end;
        Assert.IsTrue(TypeCount > 0, 'The Shopify message types were enumerated.');
    end;

    local procedure CheckEnvelope(MessageTypeName: Text; Example: JsonObject)
    var
        Request: JsonObject;
        Token: JsonToken;
    begin
        Assert.IsTrue(Example.Get('request', Token), MessageTypeName + ': request exists.');
        Assert.IsTrue(Token.IsObject(), MessageTypeName + ': request is an object.');
        Request := Token.AsObject();
        Assert.IsTrue(Request.Get('type', Token), MessageTypeName + ': request.type exists.');
        Assert.IsTrue(Token.IsValue(), MessageTypeName + ': request.type is a value.');
        Assert.AreEqual(MessageTypeName, Token.AsValue().AsText(), MessageTypeName + ': request.type matches its contract.');
        Assert.IsTrue(Request.Get('data', Token), MessageTypeName + ': request.data exists.');
        Assert.IsTrue(Token.IsObject(), MessageTypeName + ': request.data is an object.');
    end;
}

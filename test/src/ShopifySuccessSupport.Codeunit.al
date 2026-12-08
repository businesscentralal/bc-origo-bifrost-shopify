namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Microsoft.Sales.History;
using Origo.Bifrost;
using System.TestLibraries.Utilities;

/// <summary>Issue #90: reserved demo data and connector-report stand-ins; no credentials or HTTP calls.</summary>
codeunit 97583 "Shopify Success Support ori"
{
    Access = Internal;

    /// <summary>Creates only the reserved issue 90 shop and an unfulfilled posted shipment.</summary>
    procedure Seed()
    var
        Shop: Record "Shpfy Shop";
        Shipment: Record "Sales Shipment Header";
        ShipmentLine: Record "Sales Shipment Line";
    begin
        Cleanup();
        Shop.Init();
        Shop.Code := 'XMOCK90';
        Shop.Enabled := true;
        Shop.Insert(false);
        Shipment.Init();
        Shipment."No." := 'XMOCK90-S1';
        Shipment."Shpfy Order Id" := 909000001;
        Shipment.Insert(false);
        ShipmentLine.Init();
        ShipmentLine."Document No." := Shipment."No.";
        ShipmentLine."Line No." := 10000;
        ShipmentLine.Type := ShipmentLine.Type::Item;
        ShipmentLine."No." := 'XMOCK90-I';
        ShipmentLine.Description := 'Mock Shopify shipment / Prufuafhending';
        ShipmentLine.Quantity := 1;
        ShipmentLine.Insert(false);
        Commit();
    end;

    /// <summary>Removes the exact demo shipment, orders and shop created by this helper.</summary>
    procedure Cleanup()
    var
        Shop: Record "Shpfy Shop";
        OrderHeader: Record "Shpfy Order Header";
        OrderLine: Record "Shpfy Order Line";
        Shipment: Record "Sales Shipment Header";
        ShipmentLine: Record "Sales Shipment Line";
        Fulfillment: RecordRef;
    begin
        ShipmentLine.SetRange("Document No.", 'XMOCK90-S1');
        ShipmentLine.DeleteAll(false);
        if Shipment.Get('XMOCK90-S1') then
            Shipment.Delete(false);
        Fulfillment.Open(30111);
        Fulfillment.Field(1).SetRange(909000101);
        Fulfillment.DeleteAll(false);
        Fulfillment.Close();
        OrderLine.SetRange("Shopify Order Id", 909000001, 909000002);
        OrderLine.DeleteAll(false);
        OrderHeader.SetRange("Shopify Order Id", 909000001, 909000002);
        OrderHeader.SetRange("Shop Code", 'XMOCK90');
        OrderHeader.DeleteAll(false);
        if Shop.Get('XMOCK90') then
            Shop.Delete(false);
        Commit();
    end;

    /// <summary>Mocks connector report 30104 by importing two reserved orders and their lines.</summary>
    procedure ImportOrders()
    var
        Shop: Record "Shpfy Shop";
    begin
        Shop.SetLoadFields(Enabled);
        Shop.Get('XMOCK90');
        Shop.TestField(Enabled, true);
        InsertOrder(909000001, 'XMOCK90-1');
        InsertOrder(909000002, 'XMOCK90-2');
    end;

    /// <summary>Mocks report 30109: creates a fulfillment and links the previously unfulfilled shipment.</summary>
    procedure FulfillShipment()
    var
        Shipment: Record "Sales Shipment Header";
        Fulfillment: RecordRef;
    begin
        Shipment.SetLoadFields("Shpfy Fulfillment Id", "Shpfy Order Id");
        Shipment.Get('XMOCK90-S1');
        Shipment.TestField("Shpfy Fulfillment Id", 0);
        Fulfillment.Open(30111);
        Fulfillment.Init();
        Fulfillment.Field(1).Value := 909000101;
        Fulfillment.Field(2).Value := Shipment."Shpfy Order Id";
        Fulfillment.Insert(false);
        Fulfillment.Close();
        Shipment."Shpfy Fulfillment Id" := 909000101;
        Shipment.Modify(false);
    end;

    /// <summary>Invokes the real public dispatcher with a JSON request.</summary>
    /// <param name="MessageType">Existing production message type.</param>
    /// <param name="RequestText">JSON data.</param>
    /// <returns>The parsed dispatcher response.</returns>
    procedure Execute(MessageType: Enum "Message Type ori"; RequestText: Text) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        ResponseText: Text;
        EmptyTaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
    begin
        Commit();
        RequestContent.AddText(RequestText);
        // Execute uses the setup default language; queue explicitly in the requested test language.
        // The fulfillment runner owns a Codeunit.Run transaction; allow normal dispatcher commits.
        Dispatcher.EnqueueAndProcess(MessageType, MessageVersion, '', '', 'application/json', RequestContent, EmptyTaskId, GlobalLanguage(), MessageId, ResponseContent, ResponseContentType, ResponseTime, false);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
    end;

    /// <summary>Checks the real import response against newly inserted local orders and lines.</summary>
    /// <param name="Response">Dispatcher response.</param>
    procedure AssertImported(Response: JsonObject)
    var
        OrderHeader: Record "Shpfy Order Header";
        OrderLine: Record "Shpfy Order Line";
        Assert: Codeunit "Library Assert";
    begin
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Import response: ' + Format(Response));
        Assert.AreEqual('XMOCK90', ReadText(Response, 'shopCode'), 'Selected shop.');
        Assert.AreEqual('0', ReadText(Response, 'ordersBefore'), 'No orders existed before import.');
        Assert.AreEqual('2', ReadText(Response, 'ordersAfter'), 'Both new orders were counted.');
        OrderHeader.SetLoadFields("Shop Code");
        OrderLine.SetLoadFields("Shopify Order Id", "Line Id");
        Assert.IsTrue(OrderHeader.Get(909000001), 'First imported order exists.');
        Assert.AreEqual('XMOCK90', OrderHeader."Shop Code", 'First order shop.');
        Assert.IsTrue(OrderLine.Get(909000001, 1), 'First imported order line exists.');
        Assert.IsTrue(OrderHeader.Get(909000002), 'Second imported order exists.');
        Assert.AreEqual('XMOCK90', OrderHeader."Shop Code", 'Second order shop.');
        Assert.IsTrue(OrderLine.Get(909000002, 1), 'Second imported order line exists.');
    end;

    /// <summary>Checks that the real runner returned a new positive fulfillment linked to its order and shipment.</summary>
    /// <param name="Response">Dispatcher response.</param>
    procedure AssertFulfilled(Response: JsonObject)
    var
        Shipment: Record "Sales Shipment Header";
        Assert: Codeunit "Library Assert";
        Fulfillment: RecordRef;
    begin
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Fulfillment response: ' + Format(Response));
        Assert.AreEqual('XMOCK90-S1', ReadText(Response, 'shipmentNo'), 'Selected shipment.');
        Assert.AreEqual('909000001', ReadText(Response, 'shopifyOrderId'), 'Imported order Id.');
        Shipment.SetLoadFields("Shpfy Fulfillment Id", "Shpfy Order Id");
        Shipment.Get('XMOCK90-S1');
        Assert.IsTrue(Shipment."Shpfy Fulfillment Id" > 0, 'The previously unfulfilled shipment has a positive Id.');
        Assert.AreEqual(Format(Shipment."Shpfy Fulfillment Id", 0, 9), ReadText(Response, 'fulfillmentId'), 'Response matches stored Id.');
        Fulfillment.Open(30111);
        Fulfillment.Field(1).SetRange(Shipment."Shpfy Fulfillment Id");
        Assert.IsTrue(Fulfillment.FindFirst(), 'New local fulfillment exists.');
        Assert.AreEqual(Shipment."Shpfy Order Id", Fulfillment.Field(2).Value, 'Fulfillment belongs to the shipment order.');
        Fulfillment.Close();
    end;

    /// <summary>Reads a scalar response property using its invariant JSON value.</summary>
    /// <param name="Response">JSON response.</param>
    /// <param name="PropertyName">Property to read.</param>
    /// <returns>The scalar as text, or empty when absent.</returns>
    procedure ReadText(Response: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if Response.Get(PropertyName, Token) then
            exit(Token.AsValue().AsText());
        exit('');
    end;

    /// <summary>Checks that the reserved fixture left no shop, orders, lines, shipment or fulfillment.</summary>
    procedure AssertClean()
    var
        Shop: Record "Shpfy Shop";
        OrderHeader: Record "Shpfy Order Header";
        OrderLine: Record "Shpfy Order Line";
        Shipment: Record "Sales Shipment Header";
        ShipmentLine: Record "Sales Shipment Line";
        Assert: Codeunit "Library Assert";
        Fulfillment: RecordRef;
    begin
        Assert.IsFalse(Shop.Get('XMOCK90'), 'Shop removed.');
        OrderHeader.SetRange("Shop Code", 'XMOCK90');
        Assert.IsTrue(OrderHeader.IsEmpty(), 'Orders removed.');
        OrderLine.SetRange("Shopify Order Id", 909000001, 909000002);
        Assert.IsTrue(OrderLine.IsEmpty(), 'Order lines removed.');
        Assert.IsFalse(Shipment.Get('XMOCK90-S1'), 'Shipment removed.');
        ShipmentLine.SetRange("Document No.", 'XMOCK90-S1');
        Assert.IsTrue(ShipmentLine.IsEmpty(), 'Shipment lines removed.');
        Fulfillment.Open(30111);
        Fulfillment.Field(1).SetRange(909000101);
        Assert.IsTrue(Fulfillment.IsEmpty(), 'Fulfillment removed.');
        Fulfillment.Close();
    end;

    local procedure InsertOrder(OrderId: BigInteger; OrderNo: Code[50])
    var
        OrderHeader: Record "Shpfy Order Header";
        OrderLine: Record "Shpfy Order Line";
    begin
        OrderHeader.SetLoadFields("Shopify Order Id");
        if OrderHeader.Get(OrderId) then
            exit;
        OrderHeader.Init();
        OrderHeader."Shopify Order Id" := OrderId;
        OrderHeader."Shop Code" := 'XMOCK90';
        OrderHeader."Shopify Order No." := OrderNo;
        OrderHeader.Insert(false);
        OrderLine.Init();
        OrderLine."Shopify Order Id" := OrderId;
        OrderLine."Line Id" := 1;
        OrderLine.Description := 'Mock imported order / Innflutt prufupöntun';
        OrderLine.Quantity := 1;
        OrderLine.Insert(false);
    end;
}

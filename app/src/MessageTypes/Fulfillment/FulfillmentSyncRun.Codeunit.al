namespace Origo.Bifrost.Shopify;

using Microsoft.Integration.Shopify;
using Microsoft.Sales.History;

/// <summary>
/// Runs the Shopify connector report Shpfy Sync Shipm. to Shopify (30109), the code behind the task Sync Shipments To Shopify,
/// for one posted sales shipment. The caller starts this codeunit with Run in an if statement, so a failure rolls back
/// everything it changed, including the skip markers the Shopify report writes on the shipment.
/// </summary>
codeunit 73731981 "Fulfillment Sync Run ori"
{
    Access = Internal;

    var
        ShipmentNo: Code[20];
        NoFulfillmentErr: Label 'Shopify did not create a fulfillment for shipment %1. The Shopify skipped-record log holds the reason.', Comment = '%1 = Shipment No.||is-IS=Shopify bjó ekki til afgreiðslu fyrir vöruafhendingu %1. Ástæðan er í skráningu Shopify á sleppt færslum.';

    trigger OnRun()
    var
        SalesShipmentHeader: Record "Sales Shipment Header";
        SyncReport: Report "Shpfy Sync Shipm. to Shopify";
        Handled: Boolean;
    begin
        SalesShipmentHeader.SetRange("No.", ShipmentNo);
        OnBeforeRunConnector(ShipmentNo, Handled);
        if not Handled then begin
            SyncReport.SetTableView(SalesShipmentHeader);
            SyncReport.UseRequestPage(false);
            SyncReport.RunModal();
        end;
        SalesShipmentHeader.Get(ShipmentNo);
        if SalesShipmentHeader."Shpfy Fulfillment Id" <= 0 then
            Error(NoFulfillmentErr, ShipmentNo);
    end;

    /// <summary>Allows tests to replace the connector with a credential-free stand-in.</summary>
    /// <param name="SelectedShipmentNo">The selected posted sales shipment.</param>
    /// <param name="Handled">Set true when the connector is replaced.</param>
    [IntegrationEvent(false, false)]
    internal procedure OnBeforeRunConnector(SelectedShipmentNo: Code[20]; var Handled: Boolean)
    begin
    end;

    /// <summary>Sets the posted sales shipment that is synced.</summary>
    /// <param name="NewShipmentNo">The posted sales shipment No.</param>
    procedure SetShipmentNo(NewShipmentNo: Code[20])
    begin
        ShipmentNo := NewShipmentNo;
    end;
}

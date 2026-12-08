namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Foundation.Reporting;
using Microsoft.Integration.Shopify;
using Origo.Bifrost.Shopify;
using System.TestLibraries.Utilities;

/// <summary>Issue #90: manually bound import-report substitution and fulfillment runner stand-in for owned test sessions only.</summary>
codeunit 97585 "Shopify Success Stub ori"
{
    Access = Internal;
    EventSubscriberInstance = Manual;

    var
        ImportCalls: Integer;
        FulfillmentCalls: Integer;
        EmptyFulfillment: Boolean;

    /// <summary>Models a connector completing without creating a fulfillment.</summary>
    procedure ReturnEmptyFulfillment()
    begin
        EmptyFulfillment := true;
    end;

    /// <summary>Returns how many times the real import runner selected report 30104.</summary>
    /// <returns>Intercepted report calls.</returns>
    procedure GetImportCalls(): Integer
    begin
        exit(ImportCalls);
    end;

    /// <summary>Returns how many times the real fulfillment runner reached its connector boundary.</summary>
    /// <returns>Intercepted report calls.</returns>
    procedure GetFulfillmentCalls(): Integer
    begin
        exit(FulfillmentCalls);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, OnAfterSubstituteReport, '', false, false)]
    local procedure SubstituteConnector(ReportId: Integer; RequestPageXml: Text; var NewReportId: Integer)
    var
        Assert: Codeunit "Library Assert";
    begin
        case ReportId of
            Report::"Shpfy Sync Orders from Shopify":
                begin
                    Assert.IsTrue(RequestPageXml.Contains('XMOCK90'), 'The real import runner filters the mock shop.');
                    ImportCalls += 1;
                    NewReportId := Report::"Shopify Import Mock ori";
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Fulfillment Sync Run ori", OnBeforeRunConnector, '', false, false)]
    local procedure ReplaceFulfillment(SelectedShipmentNo: Code[20]; var Handled: Boolean)
    var
        Support: Codeunit "Shopify Success Support ori";
        Assert: Codeunit "Library Assert";
    begin
        Assert.AreEqual('XMOCK90-S1', SelectedShipmentNo, 'Only the reserved shipment may use this stand-in.');
        FulfillmentCalls += 1;
        if not EmptyFulfillment then
            Support.FulfillShipment();
        Handled := true;
    end;
}

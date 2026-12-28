namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Microsoft.Sales.Document;

/// <summary>Issue #124: while bound, makes Microsoft's credit memo creation fail without any error text.</summary>
codeunit 97403 "Shopify Silent Refusal ori"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Shpfy Refund Process Events", OnBeforeCreateSalesHeader, '', false, false)]
    local procedure FailWithoutText(RefundHeader: Record "Shpfy Refund Header"; var SalesHeader: Record "Sales Header"; var Handled: Boolean)
    begin
        Error('');
    end;
}

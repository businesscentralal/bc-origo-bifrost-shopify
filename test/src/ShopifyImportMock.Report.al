namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;

/// <summary>Test-only replacement of connector report 30104; respects the runner's shop filter.</summary>
report 97582 "Shopify Import Mock ori"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Shop; "Shpfy Shop")
        {
            trigger OnAfterGetRecord()
            var
                Support: Codeunit "Shopify Success Support ori";
            begin
                Shop.TestField(Code, 'XMOCK90');
                Support.ImportOrders();
            end;
        }
    }
}

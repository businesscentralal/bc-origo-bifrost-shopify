namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Microsoft.Sales.History;

/// <summary>Isolates the shop-read guard without granting shop access.</summary>
permissionset 97586 "SHPFY NOSHOP ori"
{
    Assignable = false;
    Permissions = tabledata "Sales Invoice Header" = R,
                  tabledata "Shpfy Doc. Link To Doc." = RIMD;
}

namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;

/// <summary>Issue #131: read permission on the Shopify shops and nothing else, so that the only right a lowered role lacks is execute on this app's status codeunit.</summary>
permissionset 97599 "SHPFY SHOP READ ori"
{
    Assignable = false;
    Permissions = table "Shpfy Shop" = X,
                  tabledata "Shpfy Shop" = R;
}

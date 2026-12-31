namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Utilities;

/// <summary>Issue #122: the only extra right the lowered test roles need. Foundation's daily usage-sync check runs inside the dispatcher and executes on Name/Value Buffer; no Shopify access is granted.</summary>
permissionset 97588 "SHPFY DISPATCH ori"
{
    Assignable = false;
    Permissions = table "Name/Value Buffer" = X;
}

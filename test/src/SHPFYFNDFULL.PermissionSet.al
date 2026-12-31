namespace Origo.Bifrost.Shopify.Test;

using Origo.Bifrost;
using Origo.Bifrost.Shopify;

/// <summary>Issue #131: Foundation's full role without this app's own permission sets, which this app's extension otherwise adds to it.</summary>
permissionset 97597 "SHPFY FND FULL ori"
{
    Assignable = false;
    IncludedPermissionSets = "BIFROST Full ori";
    ExcludedPermissionSets = "SHOPIFY Full ori";
}

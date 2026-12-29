namespace Origo.Bifrost.Shopify.Test;

using Origo.Bifrost;
using Origo.Bifrost.Shopify;

/// <summary>Issue #131: Foundation's read role without this app's own permission sets, which this app's extension otherwise adds to it.</summary>
permissionset 97589 "SHPFY FND READ ori"
{
    Assignable = false;
    IncludedPermissionSets = "BIFROST Read ori";
    ExcludedPermissionSets = "SHOPIFY Read ori";
}

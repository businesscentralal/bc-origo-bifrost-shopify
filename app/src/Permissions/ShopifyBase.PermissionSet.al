namespace Origo.Bifrost.Shopify;

/// <summary>Grants Execute on this adapter; Microsoft Shopify permissions are assigned separately.</summary>
permissionset 73731950 "SHOPIFY Base ori"
{
    Assignable = false;
    Caption = 'Bifrost Shopify Base', MaxLength = 30, Comment = 'is-IS=Bifröst Shopify grunnur';
    Permissions = codeunit "Shopify Registration ori" = X,
                  codeunit "Shopify App Status ori" = X;
}
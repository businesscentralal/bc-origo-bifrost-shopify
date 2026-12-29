namespace Origo.Bifrost.Shopify;

using Microsoft.Integration.Shopify;
using Origo.Bifrost;

/// <summary>Reports the local Shopify setup required by this adapter to Help.Apps.Get.</summary>
/// <remarks>
/// Foundation raises the event for every caller of Help.Apps.Get, also one without this app's permission sets, so the
/// codeunit carries its own execute right. A caller without read permission on the shops is told how to get it.
/// </remarks>
codeunit 73731957 "Shopify App Status ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Help Apps Events ori", OnGetAppStatus, '', false, false)]
    local procedure GetAppStatus(
        AppId: Guid;
        Detail: Boolean;
        var AppStatus: Codeunit "Help App Status ori")
    var
        Shop: Record "Shpfy Shop";
        AppInfo: ModuleInfo;
        HasShop: Boolean;
        HasEnabledShop: Boolean;
        CreateShopLbl: Label 'Create a Shopify shop', Comment = 'is-IS=Stofnaðu Shopify verslun';
        EnableShopLbl: Label 'Enable a Shopify shop', Comment = 'is-IS=Virkjaðu Shopify verslun';
        CreateActionLbl: Label 'Open Shopify Shops and create a shop for your store.', Comment = 'is-IS=Opnaðu Shopify verslanir og stofnaðu verslun fyrir netverslunina þína.';
        EnableActionLbl: Label 'Open the Shopify Shop Card, enter the shop settings and enable the shop.', Comment = 'is-IS=Opnaðu Shopify verslunarspjaldið, færðu inn stillingar verslunarinnar og virkjaðu hana.';
        ReadyActionLbl: Label 'Read the Shopify shops with Data.Records.Get before choosing a shop to work with.', Comment = 'is-IS=Lestu Shopify verslanir með Data.Records.Get áður en þú velur verslun til að vinna með.';
        NoReadPermissionLbl: Label 'The Shopify setup cannot be read. Ask an administrator for read permission on Shopify shops, for example the permission set Shpfy - Read.', Comment = 'is-IS=Ekki er hægt að lesa uppsetningu Shopify. Biddu kerfisstjóra um lesheimild á Shopify verslanir, til dæmis heimildasettið Shpfy - Read.';
        LocalSetupLbl: Label 'Readiness means at least one Shopify shop is enabled. This check does not contact Shopify or test the connection.', Comment = 'is-IS=Uppsetning er tilbúin þegar að minnsta kosti ein Shopify verslun er virk. Þessi athugun hefur ekki samband við Shopify og prófar ekki tenginguna.';
    begin
        NavApp.GetCurrentModuleInfo(AppInfo);
        if AppId <> AppInfo.Id() then
            exit;

        if not Shop.ReadPermission() then begin
            AppStatus.SetReady(false);
            AppStatus.SetNextStep(NoReadPermissionLbl, '', 0);
            if Detail then
                AppStatus.AddNote(LocalSetupLbl);
            exit;
        end;

        Shop.ReadIsolation := IsolationLevel::ReadCommitted;
        Shop.SetLoadFields(Enabled);
        HasShop := not Shop.IsEmpty();
        Shop.SetRange(Enabled, true);
        HasEnabledShop := not Shop.IsEmpty();
        AppStatus.SetReady(HasEnabledShop);
        if not HasShop then
            AppStatus.SetNextStep(CreateActionLbl, '', Page::"Shpfy Shops")
        else
            if not HasEnabledShop then
                AppStatus.SetNextStep(EnableActionLbl, '', Page::"Shpfy Shops")
            else
                AppStatus.SetNextStep(ReadyActionLbl, 'Data.Records.Get', Page::"Shpfy Shops");

        if not Detail then
            exit;
        AppStatus.AddStep('SHOP', CreateShopLbl, HasShop);
        AppStatus.SetStepAction('SHOP', '', Page::"Shpfy Shops", CreateActionLbl);
        AppStatus.AddStep('ENABLE', EnableShopLbl, HasEnabledShop);
        AppStatus.SetStepAction('ENABLE', '', Page::"Shpfy Shops", EnableActionLbl);
        AppStatus.AddNote(LocalSetupLbl);
    end;
}

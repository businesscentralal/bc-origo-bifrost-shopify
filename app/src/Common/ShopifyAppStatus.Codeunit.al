namespace Origo.Bifrost.Shopify;

using Microsoft.Integration.Shopify;
using Origo.Bifrost;

/// <summary>Reports the local Shopify setup required by this adapter to Help.Apps.Get.</summary>
codeunit 73731957 "Shopify App Status ori"
{
    Access = Internal;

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
        LocalSetupLbl: Label 'Readiness means at least one Shopify shop is enabled. This check does not contact Shopify or test the connection.', Comment = 'is-IS=Uppsetning er tilbúin þegar að minnsta kosti ein Shopify verslun er virk. Þessi athugun hefur ekki samband við Shopify og prófar ekki tenginguna.';
    begin
        NavApp.GetCurrentModuleInfo(AppInfo);
        if AppId <> AppInfo.Id() then
            exit;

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

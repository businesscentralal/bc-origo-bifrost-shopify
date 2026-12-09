namespace Origo.Bifrost.Shopify.Test;
using Microsoft.Foundation.Company;
using System.TestTools.TestRunner;

/// <summary>Pins only the released Shopify tests to Icelandic when the explicit local fixture language is selected.</summary>
codeunit 97594 "Shopify Gate Language ori"
{
    SingleInstance = true;
    var
        Active: Boolean;
        SavedLanguage: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Test Runner - Mgt", 'OnBeforeCodeunitRun', '', false, false)]
    local procedure SelectLanguage(var TestMethodLine: Record "Test Method Line")
    var
        CompanyInformation: Record "Company Information";
    begin
        Active := false;
        if (TestMethodLine."Test Codeunit" < 97400) or (TestMethodLine."Test Codeunit" > 97593) then
            exit;
        if CompanyInformation.Get() then
            Active := CompanyInformation."Default Language Code" = 'X93ISL';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Test Runner - Mgt", 'OnBeforeTestMethodRun', '', false, false)]
    local procedure PinLanguage(var CurrentTestMethodLine: Record "Test Method Line"; CodeunitID: Integer; CodeunitName: Text[30]; FunctionName: Text[128]; FunctionTestPermissions: TestPermissions; var Skip: Boolean)
    begin
        if not Active or Skip or (FunctionName = '') or (FunctionName = 'OnRun') then
            exit;
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1039);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Test Runner - Mgt", 'OnAfterTestMethodRun', '', false, false)]
    local procedure RestoreLanguage(var CurrentTestMethodLine: Record "Test Method Line"; CodeunitID: Integer; CodeunitName: Text[30]; FunctionName: Text[128]; FunctionTestPermissions: TestPermissions; IsSuccess: Boolean)
    begin
        if not Active or (FunctionName = '') or (FunctionName = 'OnRun') then
            exit;
        GlobalLanguage(SavedLanguage);
    end;
}

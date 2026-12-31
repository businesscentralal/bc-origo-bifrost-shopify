namespace Origo.Bifrost.Shopify.Test;

using Origo.Bifrost;

/// <summary>Test-only boundary that catches exact-Read Foundation refusal without elevating data permissions.</summary>
codeunit 97587 "Shpfy Invoice Read Run ori"
{
    Access = Internal;
    // Exact Read grants no test-wrapper execution; only this wrapper is callable.
    InherentPermissions = X;

    var
        RequestText: Text;
        Response: JsonObject;

    trigger OnRun()
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        Version: Enum "Message Version ori";
        ResponsePayload: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.Execute("Message Type ori"::"Shopify.Invoice.Sync", Version, '', '', 'application/json', RequestContent, ResponseContent, ResponseContentType);
        ResponseContent.GetSubText(ResponsePayload, 1);
        Response.ReadFrom(ResponsePayload);
    end;

    /// <summary>Supplies the seeded valid request before entering the caught execution boundary.</summary>
    /// <param name="RequestValue">The request JSON.</param>
    procedure SetRequest(RequestValue: Text)
    begin
        RequestText := RequestValue;
    end;

    /// <summary>Returns the response when Foundation allowed dispatch to finish.</summary>
    /// <returns>The dispatcher response.</returns>
    procedure GetResponse(): JsonObject
    begin
        exit(Response);
    end;
}

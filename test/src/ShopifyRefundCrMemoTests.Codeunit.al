namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Integration.Shopify;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using Origo.Bifrost;
using System.TestLibraries.Utilities;

/// <summary>Issue #30: Shopify.Refund.CreateCreditMemo creates the credit memo of an imported refund, with refusals and permissions.</summary>
codeunit 97401 "Shopify Refund Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        ShopCodeTok: Label 'BIFT30', Locked = true;

    /// <summary>Happy path in English: the refund gets a released credit memo linked to it.</summary>
    [Test]
    procedure CreatesCreditMemoEnglish()
    begin
        AssertCreatesCreditMemo(1033);
    end;

    /// <summary>Happy path in Icelandic: the refund gets a released credit memo linked to it.</summary>
    [Test]
    procedure CreatesCreditMemoIcelandic()
    begin
        AssertCreatesCreditMemo(1039);
    end;

    /// <summary>A second call on the same refund is refused and creates no second credit memo.</summary>
    [Test]
    procedure SecondCallIsRefused()
    var
        SalesHeader: Record "Sales Header";
        Response: JsonObject;
        RefundId: BigInteger;
        Before: Integer;
    begin
        Initialize();
        RefundId := SeedRefund(true, true);
        Response := Execute(RefundId);
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'First call must succeed.');
        SalesHeader.SetRange("Document Type", SalesHeader."Document Type"::"Credit Memo");
        Before := SalesHeader.Count();
        Response := Execute(RefundId);
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Second call must be refused.');
        Assert.AreEqual('PreconditionFailed', ReadText(Response, 'code'), 'Second call code.');
        Assert.AreEqual(Before, SalesHeader.Count(), 'No second credit memo.');
        Cleanup();
    end;

    /// <summary>A request without refundId is refused with MissingParameter and changes nothing.</summary>
    [Test]
    procedure MissingKeyIsRefused()
    var
        SalesHeader: Record "Sales Header";
        Response: JsonObject;
        Before: Integer;
    begin
        Initialize();
        Before := SalesHeader.Count();
        Response := ExecuteRaw('{}');
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Missing key status.');
        Assert.AreEqual('MissingParameter', ReadText(Response, 'code'), 'Missing key code.');
        Assert.AreEqual('refundId', ReadText(Response, 'parameter'), 'Missing key parameter.');
        Assert.AreEqual(Before, SalesHeader.Count(), 'Nothing created.');
    end;

    /// <summary>An unknown key is refused as UnknownParameter and changes nothing.</summary>
    [Test]
    procedure UnknownKeyIsRefused()
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := ExecuteRaw('{"refundId":1,"bogus":true}');
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Unknown key status.');
        Assert.AreEqual('UnknownParameter', ReadText(Response, 'code'), 'Unknown key code.');
    end;

    /// <summary>A refund whose Shopify order is not processed is refused by the Shopify process and leaves no document.</summary>
    [Test]
    procedure BusinessCentralRefusalIsReturned()
    var
        SalesHeader: Record "Sales Header";
        Response: JsonObject;
        RefundId: BigInteger;
        Before: Integer;
    begin
        Initialize();
        RefundId := SeedRefund(false, true);
        Before := SalesHeader.Count();
        Response := Execute(RefundId);
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Refusal status.');
        Assert.AreEqual('PreconditionFailed', ReadText(Response, 'code'), 'Refusal code.');
        Assert.AreEqual(Before, SalesHeader.Count(), 'No partial data.');
        Cleanup();
    end;

    /// <summary>A shop that is not set to Auto Create Credit Memo is refused.</summary>
    [Test]
    procedure ShopWithoutAutoProcessIsRefused()
    var
        Response: JsonObject;
        RefundId: BigInteger;
    begin
        Initialize();
        RefundId := SeedRefund(true, false);
        Response := Execute(RefundId);
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Shop refusal status.');
        Assert.AreEqual('PreconditionFailed', ReadText(Response, 'code'), 'Shop refusal code.');
        Cleanup();
    end;

    /// <summary>A caller without the app permissions is refused and nothing is created.</summary>
    [Test]
    procedure CallerWithoutPermissionIsRefused()
    var
        SalesHeader: Record "Sales Header";
        Response: JsonObject;
        RefundId: BigInteger;
        Before: Integer;
    begin
        Initialize();
        RefundId := SeedRefund(true, true);
        Before := SalesHeader.Count();
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet('BIFROST Read ori');
        Response := Execute(RefundId);
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.AreNotEqual('Success', ReadText(Response, 'status'), 'Caller without permission must be refused.');
        Assert.AreEqual(Before, SalesHeader.Count(), 'Nothing created without permission.');
        Cleanup();
    end;

    /// <summary>Issue #124: one refund line counted at order import is named and refused in English and Icelandic.</summary>
    [Test]
    procedure OneCountedLineIsRefused()
    begin
        AssertCountedLinesRefused(1033, 1, 'Refund line 950000001 of Shopify refund 940000001 was already counted', 'No credit memo is needed');
        AssertCountedLinesRefused(1039, 1, 'Endurgreiðslulína 950000001 í Shopify endurgreiðslu 940000001 var þegar tekin til greina', 'Ekki þarf kreditreikning');
    end;

    /// <summary>Issue #124: two counted refund lines are refused with the first line and the number of lines.</summary>
    [Test]
    procedure TwoCountedLinesAreRefused()
    begin
        AssertCountedLinesRefused(1033, 2, 'has 2 refund lines that were already counted when the order was imported and reduced the order. The first is line 950000001.', 'table 30145');
        AssertCountedLinesRefused(1039, 2, 'Fjöldi lína: 2. Sú fyrsta er 950000001.', 'tafla 30145');
    end;

    /// <summary>Issue #124: a pending refund transaction is refused in English and Icelandic.</summary>
    [Test]
    procedure PendingTransactionIsRefused()
    begin
        AssertPendingRefused(1033, 'Shopify refund 940000001 has a pending refund transaction.', 'Import the refund again');
        AssertPendingRefused(1039, 'Shopify endurgreiðsla 940000001 er með endurgreiðslufærslu sem bíður afgreiðslu.', 'Flyttu endurgreiðsluna aftur inn');
    end;

    /// <summary>Issue #124: a refusal without any error text from Business Central still names a cause.</summary>
    [Test]
    procedure RefusalWithoutReasonSaysSo()
    begin
        AssertNoReason(1033, 'Business Central gave no reason.', 'Open the refund in Business Central.');
        AssertNoReason(1039, 'Business Central gaf enga ástæðu.', 'Opnaðu endurgreiðsluna í Business Central.');
    end;

    /// <summary>Issue #124: another refund's counted line, a succeeded refund transaction and a pending sale do not block.</summary>
    [Test]
    procedure UnrelatedLineAndTransactionsDoNotBlock()
    var
        Response: JsonObject;
        RefundId: BigInteger;
    begin
        Initialize();
        RefundId := SeedRefund(true, true);
        SeedRefundLine(RefundId + 1, 950000001, false);
        SeedTransaction(960000001, RefundId, "Shpfy Transaction Type"::Refund, "Shpfy Transaction Status"::Success);
        SeedTransaction(960000002, RefundId, "Shpfy Transaction Type"::Sale, "Shpfy Transaction Status"::Pending);
        Response := Execute(RefundId);
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Create must succeed: ' + ReadText(Response, 'error'));
        Cleanup();
    end;

    /// <summary>Issue #124: the role of a Shopify user can read what the two new checks read.</summary>
    [Test]
    procedure FullRoleGetsCountedLineRefusal()
    var
        Response: JsonObject;
        RefundId: BigInteger;
    begin
        Initialize();
        RefundId := SeedRefund(true, true);
        SeedRefundLine(RefundId, 950000001, false);
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('D365 BUS FULL ACCESS');
        LowerPermissions.AddPermissionSet('Shpfy - Admin');
        Response := Execute(RefundId);
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.AreEqual('PreconditionFailed', ReadText(Response, 'code'), 'Full role refusal: ' + ReadText(Response, 'error'));
        Cleanup();
    end;

    local procedure AssertCountedLinesRefused(LanguageId: Integer; LineCount: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        Response: JsonObject;
        RefundId: BigInteger;
        Index: Integer;
        Before: Integer;
    begin
        Initialize();
        RefundId := SeedRefund(true, true);
        for Index := 1 to LineCount do
            SeedRefundLine(RefundId, 950000000 + Index, false);
        SeedRefundLine(RefundId, 950000009, true);
        Before := CreditMemoCount();
        Response := ExecuteInLanguage(RefundId, LanguageId);
        AssertRefusal(Response, 'PreconditionFailed', ExpectedError, ExpectedNextStep);
        AssertRefundUntouched(RefundId, Before);
        Cleanup();
    end;

    local procedure AssertPendingRefused(LanguageId: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        Response: JsonObject;
        RefundId: BigInteger;
        Before: Integer;
    begin
        Initialize();
        RefundId := SeedRefund(true, true);
        SeedTransaction(960000001, RefundId, "Shpfy Transaction Type"::Refund, "Shpfy Transaction Status"::Pending);
        Before := CreditMemoCount();
        Response := ExecuteInLanguage(RefundId, LanguageId);
        AssertRefusal(Response, 'PreconditionFailed', ExpectedError, ExpectedNextStep);
        AssertRefundUntouched(RefundId, Before);
        Cleanup();
    end;

    local procedure AssertNoReason(LanguageId: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        SilentRefusal: Codeunit "Shopify Silent Refusal ori";
        Response: JsonObject;
        RefundId: BigInteger;
        Before: Integer;
    begin
        Initialize();
        RefundId := SeedRefund(true, true);
        Before := CreditMemoCount();
        BindSubscription(SilentRefusal);
        Response := ExecuteInLanguage(RefundId, LanguageId);
        UnbindSubscription(SilentRefusal);
        AssertRefusal(Response, 'BusinessCentralError', ExpectedError, ExpectedNextStep);
        Assert.AreEqual(Before, CreditMemoCount(), 'No credit memo.');
        Cleanup();
    end;

    local procedure AssertRefusal(Response: JsonObject; ExpectedCode: Text; ExpectedError: Text; ExpectedNextStep: Text)
    begin
        Assert.AreEqual('Error', ReadText(Response, 'status'), 'Refusal status.');
        Assert.AreEqual(ExpectedCode, ReadText(Response, 'code'), 'Refusal code: ' + ReadText(Response, 'error'));
        Assert.AreEqual('refundId', ReadText(Response, 'parameter'), 'Refusal parameter.');
        Assert.IsTrue(ReadText(Response, 'error').Contains(ExpectedError), 'Refusal text: ' + ReadText(Response, 'error'));
        Assert.IsTrue(ReadText(Response, 'nextStep').Contains(ExpectedNextStep), 'Next step: ' + ReadText(Response, 'nextStep'));
    end;

    local procedure AssertRefundUntouched(RefundId: BigInteger; CreditMemosBefore: Integer)
    var
        DocLink: Record "Shpfy Doc. Link To Doc.";
        RefundHeader: Record "Shpfy Refund Header";
    begin
        Assert.AreEqual(CreditMemosBefore, CreditMemoCount(), 'No credit memo.');
        DocLink.SetRange("Shopify Document Type", "Shpfy Shop Document Type"::"Shopify Shop Refund");
        DocLink.SetRange("Shopify Document Id", RefundId);
        Assert.IsTrue(DocLink.IsEmpty(), 'No document link.');
        RefundHeader.Get(RefundId);
        RefundHeader.CalcFields("Last Error Description");
        Assert.IsFalse(RefundHeader."Has Processing Error", 'The refund is not marked.');
        Assert.IsFalse(RefundHeader."Last Error Description".HasValue(), 'The refund keeps no error text.');
    end;

    local procedure CreditMemoCount(): Integer
    var
        SalesHeader: Record "Sales Header";
    begin
        SalesHeader.SetRange("Document Type", SalesHeader."Document Type"::"Credit Memo");
        exit(SalesHeader.Count());
    end;

    local procedure SeedRefundLine(RefundId: BigInteger; LineId: BigInteger; CanCreate: Boolean)
    var
        RefundLine: Record "Shpfy Refund Line";
    begin
        RefundLine.Init();
        RefundLine."Refund Id" := RefundId;
        RefundLine."Refund Line Id" := LineId;
        RefundLine."Can Create Credit Memo" := CanCreate;
        RefundLine.Insert();
    end;

    local procedure SeedTransaction(TransactionId: BigInteger; RefundId: BigInteger; TransactionType: Enum "Shpfy Transaction Type"; Status: Enum "Shpfy Transaction Status")
    var
        OrderTransaction: Record "Shpfy Order Transaction";
    begin
        OrderTransaction.Init();
        OrderTransaction."Shopify Transaction Id" := TransactionId;
        OrderTransaction."Shopify Order Id" := 930000001;
        OrderTransaction."Refund Id" := RefundId;
        OrderTransaction.Type := TransactionType;
        OrderTransaction.Status := Status;
        OrderTransaction.Insert();
    end;

    local procedure AssertCreatesCreditMemo(LanguageId: Integer)
    var
        DocLink: Record "Shpfy Doc. Link To Doc.";
        SalesHeader: Record "Sales Header";
        Response: JsonObject;
        RefundId: BigInteger;
        PreviousLanguage: Integer;
    begin
        Initialize();
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        RefundId := SeedRefund(true, true);
        Response := Execute(RefundId);
        GlobalLanguage(PreviousLanguage);
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Create must succeed: ' + ReadText(Response, 'error'));
        DocLink.SetRange("Shopify Document Type", "Shpfy Shop Document Type"::"Shopify Shop Refund");
        DocLink.SetRange("Shopify Document Id", RefundId);
        Assert.IsTrue(DocLink.FindFirst(), 'The refund must be linked to a document.');
        Assert.IsTrue(SalesHeader.Get(SalesHeader."Document Type"::"Credit Memo", DocLink."Document No."), 'The credit memo must exist.');
        Assert.AreEqual(ReadText(Response, 'documentNo'), SalesHeader."No.", 'Response names the credit memo.');
        Assert.AreEqual(Format(SalesHeader.Status::Released), Format(SalesHeader.Status), 'The credit memo is released.');
        Cleanup();
    end;

    local procedure Initialize()
    begin
        Cleanup();
    end;

    local procedure SeedRefund(OrderProcessed: Boolean; AutoCreate: Boolean) RefundId: BigInteger
    var
        Shop: Record "Shpfy Shop";
        OrderHeader: Record "Shpfy Order Header";
        RefundHeader: Record "Shpfy Refund Header";
        Customer: Record Customer;
        LibrarySales: Codeunit "Library - Sales";
        LibraryERM: Codeunit "Library - ERM";
        OrderId: BigInteger;
    begin
        LibrarySales.CreateCustomer(Customer);
        Shop.Init();
        Shop.Code := CopyStr(ShopCodeTok, 1, MaxStrLen(Shop.Code));
        Shop.Insert();
        if AutoCreate then
            Shop."Return and Refund Process" := Shop."Return and Refund Process"::"Auto Create Credit Memo"
        else
            Shop."Return and Refund Process" := Shop."Return and Refund Process"::"Import Only";
        Shop."Refund Account" := LibraryERM.CreateGLAccountWithSalesSetup();
        Shop.Modify();
        OrderId := 930000001;
        RefundId := 940000001;
        OrderHeader.Init();
        OrderHeader."Shopify Order Id" := OrderId;
        OrderHeader."Shop Code" := Shop.Code;
        OrderHeader."Shopify Order No." := 'BIFT30-1';
        OrderHeader."Sell-to Customer No." := Customer."No.";
        OrderHeader."Bill-to Customer No." := Customer."No.";
        OrderHeader.Processed := OrderProcessed;
        OrderHeader."Processed Currency Handling" := "Shpfy Currency Handling"::"Shop Currency";
        OrderHeader.Insert();
        RefundHeader.Init();
        RefundHeader."Refund Id" := RefundId;
        RefundHeader."Order Id" := OrderId;
        RefundHeader."Shop Code" := Shop.Code;
        RefundHeader."Created At" := CurrentDateTime();
        RefundHeader."Total Refunded Amount" := 100;
        RefundHeader.Insert();
    end;

    local procedure Cleanup()
    var
        Shop: Record "Shpfy Shop";
        OrderHeader: Record "Shpfy Order Header";
        RefundHeader: Record "Shpfy Refund Header";
        DocLink: Record "Shpfy Doc. Link To Doc.";
        SalesHeader: Record "Sales Header";
        RefundLine: Record "Shpfy Refund Line";
        OrderTransaction: Record "Shpfy Order Transaction";
    begin
        DocLink.SetRange("Shopify Document Type", "Shpfy Shop Document Type"::"Shopify Shop Refund");
        DocLink.SetRange("Shopify Document Id", 940000001);
        if DocLink.FindSet() then
            repeat
                if SalesHeader.Get(SalesHeader."Document Type"::"Credit Memo", DocLink."Document No.") then
                    SalesHeader.Delete(true);
            until DocLink.Next() = 0;
        DocLink.DeleteAll();
        RefundLine.SetFilter("Refund Id", '940000001|940000002');
        RefundLine.DeleteAll();
        OrderTransaction.SetRange("Shopify Order Id", 930000001);
        OrderTransaction.DeleteAll();
        if RefundHeader.Get(940000001) then
            RefundHeader.Delete(true);
        if OrderHeader.Get(930000001) then
            OrderHeader.Delete(true);
        if Shop.Get(ShopCodeTok) then
            Shop.Delete(true);
        Commit();
    end;

    local procedure Execute(RefundId: BigInteger): JsonObject
    begin
        exit(ExecuteRaw('{"refundId":' + Format(RefundId, 0, 9) + '}'));
    end;

    // Dispatcher.Execute answers in the Bifrost default language, so the language checks pass an explicit language id.
    local procedure ExecuteInLanguage(RefundId: BigInteger; LanguageId: Integer) ResponseJson: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        EmptyTaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
        ResponseText: Text;
    begin
        RequestContent.AddText('{"refundId":' + Format(RefundId, 0, 9) + '}');
        Commit();
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Shopify.Refund.CreateCreditMemo", "Message Version ori"::"1.0", '', '', 'application/json', RequestContent, EmptyTaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        ResponseJson.ReadFrom(ResponseText);
    end;

    local procedure ExecuteRaw(RequestText: Text) ResponseJson: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        MessageVersion: Enum "Message Version ori";
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.Execute("Message Type ori"::"Shopify.Refund.CreateCreditMemo", MessageVersion, '', '', 'application/json', RequestContent, ResponseContent, ResponseContentType);
        ResponseContent.GetSubText(ResponseText, 1);
        ResponseJson.ReadFrom(ResponseText);
    end;

    local procedure ReadText(JsonObj: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if not JsonObj.Get(PropertyName, Token) then
            exit('');
        if not Token.IsValue() then
            exit('');
        exit(Token.AsValue().AsText());
    end;
}

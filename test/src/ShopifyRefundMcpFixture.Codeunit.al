namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Integration.Shopify;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using System.TestLibraries.Utilities;

/// <summary>
/// Issue #30: self-seeded fixture for MCP checks of Shopify.Refund.CreateCreditMemo. SeedFixture commits a shop,
/// order and four refunds; RemoveFixture deletes them again together with any credit memo that was created.
/// Run in this order, the two functions leave no data behind.
/// </summary>
codeunit 97402 "Shopify Refund MCP Fixture ori"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        ShopCodeTok: Label 'MCP30', Locked = true;

    /// <summary>Seeds shop MCP30 with a processed order (refund 940000011), an unprocessed order (refund 940000012), a refund with a line counted at order import (940000013) and one with a pending transaction (940000014).</summary>
    [Test]
    procedure A1SeedFixture()
    var
        Shop: Record "Shpfy Shop";
        Customer: Record Customer;
        GLAccount: Record "G/L Account";
        LibrarySales: Codeunit "Library - Sales";
    begin
        RemoveAll();
        LibrarySales.CreateCustomer(Customer);
        Shop.Init();
        Shop.Code := ShopCodeTok;
        Shop.Insert();
        Shop."Return and Refund Process" := Shop."Return and Refund Process"::"Auto Create Credit Memo";
        // An existing posting account is reused: the fixture creates no G/L account, so none has to be deleted.
        GLAccount.SetRange("Account Type", GLAccount."Account Type"::Posting);
        GLAccount.SetRange("Direct Posting", true);
        GLAccount.SetRange(Blocked, false);
        GLAccount.SetFilter("Gen. Prod. Posting Group", '<>%1', '');
        GLAccount.FindFirst();
        Shop."Refund Account" := GLAccount."No.";
        Shop.Modify();
        SeedRefund(940000011, 930000011, Customer."No.", true);
        SeedRefund(940000012, 930000012, Customer."No.", false);
        SeedRefund(940000013, 930000013, Customer."No.", true);
        SeedRefund(940000014, 930000014, Customer."No.", true);
        SeedNotReady(940000013, 940000014);
        Commit();
        Assert.IsTrue(Shop.Get(ShopCodeTok), 'Fixture shop exists.');
    end;

    /// <summary>Removes everything A1SeedFixture and the MCP calls created.</summary>
    [Test]
    procedure A2RemoveFixture()
    var
        Shop: Record "Shpfy Shop";
    begin
        RemoveAll();
        Assert.IsFalse(Shop.Get(ShopCodeTok), 'Fixture shop is removed.');
    end;

    local procedure SeedRefund(RefundId: BigInteger; OrderId: BigInteger; CustomerNo: Code[20]; OrderProcessed: Boolean)
    var
        OrderHeader: Record "Shpfy Order Header";
        RefundHeader: Record "Shpfy Refund Header";
    begin
        OrderHeader.Init();
        OrderHeader."Shopify Order Id" := OrderId;
        OrderHeader."Shop Code" := ShopCodeTok;
        OrderHeader."Shopify Order No." := 'MCP30-' + Format(OrderId, 0, 9);
        OrderHeader."Sell-to Customer No." := CustomerNo;
        OrderHeader."Bill-to Customer No." := CustomerNo;
        OrderHeader.Processed := OrderProcessed;
        OrderHeader."Processed Currency Handling" := "Shpfy Currency Handling"::"Shop Currency";
        OrderHeader.Insert();
        RefundHeader.Init();
        RefundHeader."Refund Id" := RefundId;
        RefundHeader."Order Id" := OrderId;
        RefundHeader."Shop Code" := ShopCodeTok;
        RefundHeader."Created At" := CurrentDateTime();
        RefundHeader."Total Refunded Amount" := 100;
        RefundHeader.Insert();
    end;

    local procedure SeedNotReady(CountedRefundId: BigInteger; PendingRefundId: BigInteger)
    var
        RefundLine: Record "Shpfy Refund Line";
        OrderTransaction: Record "Shpfy Order Transaction";
    begin
        RefundLine.Init();
        RefundLine."Refund Id" := CountedRefundId;
        RefundLine."Refund Line Id" := 950000011;
        RefundLine."Can Create Credit Memo" := false;
        RefundLine.Insert();
        OrderTransaction.Init();
        OrderTransaction."Shopify Transaction Id" := 960000011;
        OrderTransaction."Shopify Order Id" := 930000014;
        OrderTransaction."Refund Id" := PendingRefundId;
        OrderTransaction.Type := "Shpfy Transaction Type"::Refund;
        OrderTransaction.Status := "Shpfy Transaction Status"::Pending;
        OrderTransaction.Insert();
    end;

    local procedure RemoveAll()
    var
        Shop: Record "Shpfy Shop";
        OrderHeader: Record "Shpfy Order Header";
        RefundHeader: Record "Shpfy Refund Header";
        DocLink: Record "Shpfy Doc. Link To Doc.";
        SalesHeader: Record "Sales Header";
        Customer: Record Customer;
        RefundLine: Record "Shpfy Refund Line";
        OrderTransaction: Record "Shpfy Order Transaction";
        CustomerNo: Code[20];
    begin
        OrderHeader.SetRange("Shop Code", ShopCodeTok);
        if OrderHeader.FindFirst() then
            CustomerNo := OrderHeader."Sell-to Customer No.";
        DocLink.SetRange("Shopify Document Type", "Shpfy Shop Document Type"::"Shopify Shop Refund");
        DocLink.SetFilter("Shopify Document Id", '940000011..940000014');
        if DocLink.FindSet() then
            repeat
                if SalesHeader.Get(SalesHeader."Document Type"::"Credit Memo", DocLink."Document No.") then
                    SalesHeader.Delete(true);
            until DocLink.Next() = 0;
        DocLink.DeleteAll();
        RefundHeader.SetFilter("Refund Id", '940000011..940000014');
        RefundHeader.DeleteAll(true);
        RefundLine.SetFilter("Refund Id", '940000011..940000014');
        RefundLine.DeleteAll();
        OrderTransaction.SetFilter("Refund Id", '940000011..940000014');
        OrderTransaction.DeleteAll();
        OrderHeader.DeleteAll(true);
        if Shop.Get(ShopCodeTok) then
            Shop.Delete(true);
        if CustomerNo <> '' then
            if Customer.Get(CustomerNo) then
                Customer.Delete(true);
        Commit();
    end;
}

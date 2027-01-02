namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Foundation.NoSeries;
using Microsoft.Integration.Shopify;
using Microsoft.Sales.Customer;
using Microsoft.Sales.History;
using Microsoft.Sales.Receivables;
using System.TestLibraries.Utilities;

/// <summary>Issue #135: local data that the real report 30118 turns into journal lines. Every record has a reserved BIFT135 key; no provider call or credential.</summary>
codeunit 97564 "Shpfy Suggest Real Fixture ori"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;
    TestPermissions = Disabled;
    Permissions = tabledata "Cust. Ledger Entry" = rimd,
                  tabledata "Detailed Cust. Ledg. Entry" = rimd,
                  tabledata "Sales Invoice Header" = rimd;

    /// <summary>Seeds the fixture for message checks from outside the test session.</summary>
    [Test]
    procedure A1SeedFixture()
    begin
        Seed();
    end;

    /// <summary>Removes the fixture and proves that nothing remains.</summary>
    [Test]
    procedure A2RemoveFixture()
    var
        Assert: Codeunit "Library Assert";
    begin
        Remove();
        Assert.AreEqual(0, CountRemaining(), 'The fixture is removed.');
    end;

    /// <summary>Seeds the shop, three paid orders with open invoices, two templates and the batches, and commits.</summary>
    procedure Seed()
    var
        Shop: Record "Shpfy Shop";
        Customer: Record Customer;
    begin
        Remove();
        Shop.Init();
        Shop.Code := KeyTok();
        Shop.Enabled := true;
        Shop.Insert();
        Customer.Init();
        Customer."No." := KeyTok();
        Customer.Name := 'Bifrost test customer';
        Customer.Insert();
        InsertNoSeries();
        InsertOrder(1, 'CARD135');
        InsertOrder(2, 'CARD135');
        InsertOrder(3, 'OTHER135');
        InsertTemplate(KeyTok(), Page::"Cash Receipt Journal");
        InsertTemplate(OtherPageTemplateTok(), 0);
        InsertBatches(KeyTok());
        InsertBatches(OtherPageTemplateTok());
        Commit();
    end;

    /// <summary>Removes the second eligible template, so the company has only its own ones.</summary>
    procedure RemoveOwnTemplate()
    var
        Batch: Record "Gen. Journal Batch";
        JnlTemplate: Record "Gen. Journal Template";
    begin
        Batch.SetRange("Journal Template Name", KeyTok());
        Batch.DeleteAll();
        if JnlTemplate.Get(KeyTok()) then
            JnlTemplate.Delete();
        Commit();
    end;

    /// <summary>Adds a batch without and a batch with a number series to a template.</summary>
    /// <param name="TemplateName">The template.</param>
    procedure InsertBatches(TemplateName: Code[10])
    begin
        InsertBatch(TemplateName, KeyTok(), '');
        InsertBatch(TemplateName, SeriesBatchTok(), KeyTok());
        Commit();
    end;

    /// <summary>Deletes the Shopify order of transaction 3, so the report fails on it.</summary>
    procedure BreakThirdOrder()
    var
        OrderHeader: Record "Shpfy Order Header";
    begin
        OrderHeader.SetRange("Shopify Order Id", GetId(3));
        OrderHeader.DeleteAll();
        Commit();
    end;

    /// <summary>Moves a transaction to a second enabled shop.</summary>
    /// <param name="Index">1 to 3.</param>
    procedure MoveToOtherShop(Index: Integer)
    var
        Shop: Record "Shpfy Shop";
        Transaction: Record "Shpfy Order Transaction";
    begin
        Shop.Init();
        Shop.Code := OtherShopTok();
        Shop.Enabled := true;
        Shop.Insert();
        Transaction.Get(GetId(Index));
        Transaction.Shop := OtherShopTok();
        Transaction.Modify();
        Commit();
    end;

    /// <summary>Changes the creation time of a transaction.</summary>
    /// <param name="Index">1 to 3.</param>
    /// <param name="CreatedAt">The new time.</param>
    procedure SetCreatedAt(Index: Integer; CreatedAt: DateTime)
    var
        Transaction: Record "Shpfy Order Transaction";
    begin
        Transaction.Get(GetId(Index));
        Transaction."Created At" := CreatedAt;
        Transaction.Modify();
        Commit();
    end;

    /// <summary>Removes only records with the reserved keys, and commits.</summary>
    procedure Remove()
    var
        Shop: Record "Shpfy Shop";
        Transaction: Record "Shpfy Order Transaction";
        OrderHeader: Record "Shpfy Order Header";
        Invoice: Record "Sales Invoice Header";
        Ledger: Record "Cust. Ledger Entry";
        DetailedLedger: Record "Detailed Cust. Ledg. Entry";
        Customer: Record Customer;
        Lines: Record "Gen. Journal Line";
        Batch: Record "Gen. Journal Batch";
        JnlTemplate: Record "Gen. Journal Template";
        NoSeries: Record "No. Series";
        NoSeriesLine: Record "No. Series Line";
    begin
        Lines.SetFilter("Journal Batch Name", '%1|%2', KeyTok(), SeriesBatchTok());
        Lines.DeleteAll();
        Batch.SetFilter(Name, '%1|%2', KeyTok(), SeriesBatchTok());
        Batch.DeleteAll();
        JnlTemplate.SetFilter(Name, '%1|%2', KeyTok(), OtherPageTemplateTok());
        JnlTemplate.DeleteAll();
        Transaction.SetFilter(Shop, '%1|%2', KeyTok(), OtherShopTok());
        Transaction.DeleteAll();
        OrderHeader.SetRange("Shop Code", KeyTok());
        OrderHeader.DeleteAll();
        DetailedLedger.SetRange("Customer No.", KeyTok());
        DetailedLedger.DeleteAll();
        Ledger.SetRange("Customer No.", KeyTok());
        Ledger.DeleteAll();
        Invoice.SetRange("Sell-to Customer No.", KeyTok());
        Invoice.DeleteAll();
        Customer.SetRange("No.", KeyTok());
        Customer.DeleteAll();
        NoSeriesLine.SetRange("Series Code", KeyTok());
        NoSeriesLine.DeleteAll();
        NoSeries.SetRange(Code, KeyTok());
        NoSeries.DeleteAll();
        Shop.SetFilter(Code, '%1|%2', KeyTok(), OtherShopTok());
        Shop.DeleteAll();
        Commit();
    end;

    /// <summary>Counts the records that still carry a reserved key.</summary>
    /// <returns>The number of records.</returns>
    procedure CountRemaining(): Integer
    var
        Shop: Record "Shpfy Shop";
        Transaction: Record "Shpfy Order Transaction";
        OrderHeader: Record "Shpfy Order Header";
        Invoice: Record "Sales Invoice Header";
        Ledger: Record "Cust. Ledger Entry";
        DetailedLedger: Record "Detailed Cust. Ledg. Entry";
        Customer: Record Customer;
        Lines: Record "Gen. Journal Line";
        Batch: Record "Gen. Journal Batch";
        JnlTemplate: Record "Gen. Journal Template";
        NoSeries: Record "No. Series";
        NoSeriesLine: Record "No. Series Line";
    begin
        Shop.SetFilter(Code, '%1|%2', KeyTok(), OtherShopTok());
        Transaction.SetFilter(Shop, '%1|%2', KeyTok(), OtherShopTok());
        OrderHeader.SetRange("Shop Code", KeyTok());
        Invoice.SetRange("Sell-to Customer No.", KeyTok());
        Ledger.SetRange("Customer No.", KeyTok());
        DetailedLedger.SetRange("Customer No.", KeyTok());
        Customer.SetRange("No.", KeyTok());
        Lines.SetFilter("Journal Batch Name", '%1|%2', KeyTok(), SeriesBatchTok());
        Batch.SetFilter(Name, '%1|%2', KeyTok(), SeriesBatchTok());
        JnlTemplate.SetFilter(Name, '%1|%2', KeyTok(), OtherPageTemplateTok());
        NoSeries.SetRange(Code, KeyTok());
        NoSeriesLine.SetRange("Series Code", KeyTok());
        exit(Shop.Count() + Transaction.Count() + OrderHeader.Count() + Invoice.Count() + Ledger.Count() + DetailedLedger.Count() +
            Customer.Count() + Lines.Count() + Batch.Count() + JnlTemplate.Count() + NoSeries.Count() + NoSeriesLine.Count());
    end;

    /// <summary>The reserved key of the shop, customer, number series, eligible template and plain batch.</summary>
    /// <returns>The key.</returns>
    procedure KeyTok(): Code[10]
    begin
        exit('BIFT135');
    end;

    /// <summary>The batch with a number series.</summary>
    /// <returns>The batch name.</returns>
    procedure SeriesBatchTok(): Code[10]
    begin
        exit('BIFT135NS');
    end;

    /// <summary>The Cash Receipts template that is not tied to the Cash Receipt Journal page.</summary>
    /// <returns>The template name.</returns>
    procedure OtherPageTemplateTok(): Code[10]
    begin
        exit('BIFT135PG');
    end;

    /// <summary>The second shop.</summary>
    /// <returns>The shop code.</returns>
    procedure OtherShopTok(): Code[10]
    begin
        exit('BIFT135B');
    end;

    /// <summary>The Shopify order and transaction ID of a seeded order.</summary>
    /// <param name="Index">1 to 3.</param>
    /// <returns>The ID.</returns>
    procedure GetId(Index: Integer): Integer
    begin
        exit(13500000 + Index);
    end;

    local procedure InsertNoSeries()
    var
        NoSeries: Record "No. Series";
        NoSeriesLine: Record "No. Series Line";
    begin
        NoSeries.Init();
        NoSeries.Code := KeyTok();
        NoSeries."Default Nos." := true;
        NoSeries."Manual Nos." := true;
        NoSeries.Insert();
        NoSeriesLine.Init();
        NoSeriesLine."Series Code" := KeyTok();
        NoSeriesLine."Line No." := 10000;
        NoSeriesLine."Starting No." := 'NS135-001';
        NoSeriesLine."Increment-by No." := 1;
        NoSeriesLine.Open := true;
        NoSeriesLine.Insert();
    end;

    local procedure InsertTemplate(TemplateName: Code[10]; PageId: Integer)
    var
        JnlTemplate: Record "Gen. Journal Template";
    begin
        JnlTemplate.Init();
        JnlTemplate.Name := TemplateName;
        JnlTemplate.Type := JnlTemplate.Type::"Cash Receipts";
        JnlTemplate."Page ID" := PageId;
        JnlTemplate.Insert();
    end;

    local procedure InsertBatch(TemplateName: Code[10]; BatchName: Code[10]; NoSeriesCode: Code[20])
    var
        Batch: Record "Gen. Journal Batch";
    begin
        Batch.Init();
        Batch."Journal Template Name" := TemplateName;
        Batch.Name := BatchName;
        Batch."No. Series" := NoSeriesCode;
        Batch.Insert();
    end;

    local procedure InsertOrder(Index: Integer; Gateway: Text[30])
    var
        OrderHeader: Record "Shpfy Order Header";
        Transaction: Record "Shpfy Order Transaction";
        Invoice: Record "Sales Invoice Header";
        Ledger: Record "Cust. Ledger Entry";
        DetailedLedger: Record "Detailed Cust. Ledg. Entry";
        InvoiceNo: Code[20];
    begin
        InvoiceNo := KeyTok() + '-' + Format(Index, 0, 9);
        OrderHeader.Init();
        OrderHeader."Shopify Order Id" := GetId(Index);
        OrderHeader."Shopify Order No." := '#B135-' + Format(Index, 0, 9);
        OrderHeader."Shop Code" := KeyTok();
        OrderHeader.Processed := true;
        OrderHeader.Insert();
        Transaction.Init();
        Transaction."Shopify Transaction Id" := GetId(Index);
        Transaction."Shopify Order Id" := GetId(Index);
        Transaction.Shop := KeyTok();
        Transaction.Type := Transaction.Type::Sale;
        Transaction.Status := Transaction.Status::Success;
        Transaction.Gateway := Gateway;
        Transaction."Created At" := CreateDateTime(20261125D, 120000T);
        Transaction.Amount := 10 * Index;
        Transaction.Insert();
        Invoice.Init();
        Invoice."No." := InvoiceNo;
        Invoice."Sell-to Customer No." := KeyTok();
        Invoice."Bill-to Customer No." := KeyTok();
        Invoice."Posting Date" := 20261101D;
        Invoice."Shpfy Order Id" := GetId(Index);
        Invoice."Cust. Ledger Entry No." := GetId(Index);
        Invoice.Insert();
        Ledger.Init();
        Ledger."Entry No." := GetId(Index);
        Ledger."Customer No." := KeyTok();
        Ledger."Posting Date" := 20261101D;
        Ledger."Due Date" := 20261101D;
        Ledger."Document Type" := Ledger."Document Type"::Invoice;
        Ledger."Document No." := InvoiceNo;
        Ledger.Open := true;
        Ledger.Positive := true;
        Ledger.Insert();
        DetailedLedger.Init();
        DetailedLedger."Entry No." := GetId(Index);
        DetailedLedger."Cust. Ledger Entry No." := GetId(Index);
        DetailedLedger."Customer No." := KeyTok();
        DetailedLedger."Posting Date" := 20261101D;
        DetailedLedger."Entry Type" := DetailedLedger."Entry Type"::"Initial Entry";
        DetailedLedger."Document Type" := DetailedLedger."Document Type"::Invoice;
        DetailedLedger."Document No." := InvoiceNo;
        DetailedLedger.Amount := 10 * Index;
        DetailedLedger."Amount (LCY)" := 10 * Index;
        DetailedLedger."Ledger Entry Amount" := true;
        DetailedLedger.Insert();
    end;
}

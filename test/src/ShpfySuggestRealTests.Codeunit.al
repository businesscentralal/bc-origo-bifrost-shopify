namespace Origo.Bifrost.Shopify.Test;

using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Foundation.NoSeries;
using Microsoft.Integration.Shopify;
using Origo.Bifrost;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Issue #135: Shopify.Transaction.SuggestPayments with the real report 30118 and local data. The stand-in acts only on template BIFT34 and stays out.</summary>
codeunit 97563 "Shpfy Suggest Real Tests ori"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        Fixture: Codeunit "Shpfy Suggest Real Fixture ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";

    /// <summary>AC1: a company with exactly one eligible template gets the lines in that template and the named batch.</summary>
    [Test]
    procedure OnlyTemplateGetsTheLines()
    var
        JnlTemplate: Record "Gen. Journal Template";
        Response: JsonObject;
    begin
        Fixture.Seed();
        Fixture.RemoveOwnTemplate();
        JnlTemplate.SetRange("Page ID", Page::"Cash Receipt Journal");
        JnlTemplate.SetRange(Type, JnlTemplate.Type::"Cash Receipts");
        Assert.AreEqual(1, JnlTemplate.Count(), 'This test needs a company with exactly one Cash Receipts template on the Cash Receipt Journal page.');
        JnlTemplate.FindFirst();
        Fixture.InsertBatches(JnlTemplate.Name);
        Response := ExecuteRaw(BuildRequest(JnlTemplate.Name, Fixture.KeyTok(), 'CARD135', 2, ''));
        AssertCreated(Response, 2);
        Assert.AreEqual(JnlTemplate.Name, ReadText(Response, 'journalTemplateName'), 'Template in the answer.');
        AssertLinesOnlyIn(JnlTemplate.Name, Fixture.KeyTok(), 2);
        Fixture.Remove();
    end;

    /// <summary>AC1: with several eligible templates the lines go to the named one, with the right customer, amount and invoice.</summary>
    [Test]
    procedure NamedTemplateOfSeveralGetsTheLines()
    var
        JnlTemplate: Record "Gen. Journal Template";
        Line: Record "Gen. Journal Line";
    begin
        Fixture.Seed();
        JnlTemplate.SetRange("Page ID", Page::"Cash Receipt Journal");
        JnlTemplate.SetRange(Type, JnlTemplate.Type::"Cash Receipts");
        Assert.IsTrue(JnlTemplate.Count() > 1, 'Several eligible templates.');
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 2, '')), 2);
        AssertLinesOnlyIn(Fixture.KeyTok(), Fixture.KeyTok(), 2);
        FindLine(Line, 2);
        Assert.AreEqual(Fixture.KeyTok(), Line."Account No.", 'Customer.');
        Assert.AreEqual(-20, Line.Amount, 'Amount.');
        Assert.AreEqual('BIFT135-2', Line."Applies-to Doc. No.", 'Invoice.');
        Fixture.Remove();
    end;

    /// <summary>AC1: a Cash Receipts template on another page is refused before the run, in English.</summary>
    [Test]
    procedure TemplateOnOtherPageIsRefused()
    begin
        CheckOtherPage(1033, 'Journal template BIFT135PG does not use the Cash Receipt Journal page.', 'Choose a journal template that uses the Cash Receipt Journal page (Page ID 255), then call again.');
    end;

    /// <summary>AC1: a Cash Receipts template on another page is refused before the run, in Icelandic.</summary>
    [Test]
    procedure TemplateOnOtherPageIsRefusedIcelandic()
    begin
        CheckOtherPage(1039, 'Sniðmát færslubókar BIFT135PG notar ekki síðuna Inngreiðslubók.', 'Veldu sniðmát færslubókar sem notar síðuna Inngreiðslubók (síðukenni 255) og kallaðu aftur.');
    end;

    /// <summary>AC2: postingDate is the posting date of every line.</summary>
    [Test]
    procedure PostingDateIsUsed()
    var
        Line: Record "Gen. Journal Line";
    begin
        Fixture.Seed();
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), '', 3, '')), 3);
        Line.SetRange("Journal Batch Name", Fixture.KeyTok());
        Line.SetRange("Posting Date", 20261126D);
        Assert.AreEqual(3, Line.Count(), 'Lines on the requested date.');
        Fixture.Remove();
    end;

    /// <summary>AC2: startingDocumentNo goes on every new line, also when the batch has a series, and an older line keeps its number.</summary>
    [Test]
    procedure StartingDocumentNoOnEveryLine()
    var
        Line: Record "Gen. Journal Line";
    begin
        Fixture.Seed();
        Line.Init();
        Line."Journal Template Name" := Fixture.KeyTok();
        Line."Journal Batch Name" := Fixture.SeriesBatchTok();
        Line."Line No." := 10000;
        Line."Document No." := 'OLD-1';
        Line.Insert();
        Commit();
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.SeriesBatchTok(), 'CARD135', 2, ',"startingDocumentNo":"ZZ-099"')), 2);
        AssertDocumentNos('ZZ-099', 'ZZ-099');
        Line.Get(Fixture.KeyTok(), Fixture.SeriesBatchTok(), 10000);
        Assert.AreEqual('OLD-1', Line."Document No.", 'The older line is unchanged.');
        Fixture.Remove();
    end;

    /// <summary>AC2: startingDocumentNo with newDocNoPerLine counts up from line to line in a batch without a series.</summary>
    [Test]
    procedure StartingDocumentNoCountsUp()
    begin
        CheckDocumentNos(Fixture.KeyTok(), ',"startingDocumentNo":"ZZ-099","newDocNoPerLine":true', 'ZZ-099', 'ZZ-100');
    end;

    /// <summary>AC2: without startingDocumentNo every line gets the next number of the series.</summary>
    [Test]
    procedure SeriesNumberOnEveryLine()
    begin
        CheckDocumentNos(Fixture.SeriesBatchTok(), ',"newDocNoPerLine":false', 'NS135-001', 'NS135-001');
    end;

    /// <summary>AC2: newDocNoPerLine counts up from the series, and the series itself is not used up.</summary>
    [Test]
    procedure SeriesNumberCountsUp()
    begin
        CheckDocumentNos(Fixture.SeriesBatchTok(), ',"newDocNoPerLine":true', 'NS135-001', 'NS135-002');
    end;

    /// <summary>AC2: an empty startingDocumentNo counts as not sent, and a batch without a series gives no numbers.</summary>
    [Test]
    procedure NoSeriesAndNoStartGivesNoNumber()
    begin
        CheckDocumentNos(Fixture.KeyTok(), ',"startingDocumentNo":"","newDocNoPerLine":true', '', '');
    end;

    /// <summary>AC2: gateway selects one gateway, and without it all gateways are used.</summary>
    [Test]
    procedure GatewaySelectsTransactions()
    var
        Line: Record "Gen. Journal Line";
    begin
        Fixture.Seed();
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'OTHER135', 1, '')), 1);
        FindLine(Line, 3);
        Assert.IsTrue(Line.Description.Contains('OTHER135'), 'Gateway in the description: ' + Line.Description);
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), '', 2, '')), 2);
        AssertLinesOnlyIn(Fixture.KeyTok(), Fixture.KeyTok(), 3);
        Fixture.Remove();
    end;

    /// <summary>The report gets only the counted transactions: one that already has a journal line is not suggested again.</summary>
    [Test]
    procedure RepeatedRunAddsNoDuplicate()
    begin
        Fixture.Seed();
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 2, '')), 2);
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 0, '')), 0);
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), '', 1, '')), 1);
        AssertLinesOnlyIn(Fixture.KeyTok(), Fixture.KeyTok(), 3);
        Fixture.Remove();
    end;

    /// <summary>The report gets only the transactions of the requested shop.</summary>
    [Test]
    procedure OtherShopIsNotSuggested()
    var
        Line: Record "Gen. Journal Line";
    begin
        Fixture.Seed();
        Fixture.MoveToOtherShop(2);
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 1, '')), 1);
        FindLine(Line, 1);
        Fixture.Remove();
    end;

    /// <summary>The report gets only the transactions within the Created At bounds.</summary>
    [Test]
    procedure CreatedAtBoundsAreUsed()
    var
        Line: Record "Gen. Journal Line";
    begin
        Fixture.Seed();
        Fixture.SetCreatedAt(2, CreateDateTime(20261120D, 120000T));
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 1, ',"createdAtTo":"2026-11-22T00:00:00Z"')), 1);
        FindLine(Line, 2);
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 1, ',"createdAtFrom":"2026-11-22T00:00:00Z"')), 1);
        FindLine(Line, 1);
        Fixture.Remove();
    end;

    /// <summary>AC2: orderNoInDescription shows the order number, and without it the order ID is shown.</summary>
    [Test]
    procedure OrderNoInDescription()
    begin
        CheckDescription(',"orderNoInDescription":true', '#B135-1', '13500001');
        CheckDescription(',"orderNoInDescription":false', '13500001', '#B135-1');
        CheckDescription('', '13500001', '#B135-1');
    end;

    /// <summary>AC3: the answer has the error of Business Central and no parameter, in English.</summary>
    [Test]
    procedure FailureShowsTheCause()
    begin
        CheckFailure(1033, 'The Shopify payment suggestion failed: %1. Journal lines from this run were rolled back.', 'Fix the cause in Business Central, refresh the eligible count and call again.');
    end;

    /// <summary>AC3: the answer has the error of Business Central and no parameter, in Icelandic.</summary>
    [Test]
    procedure FailureShowsTheCauseIcelandic()
    begin
        CheckFailure(1039, 'Tillaga að Shopify greiðslum mistókst: %1. Færslur í bók úr þessari keyrslu voru afturkallaðar.', 'Lagaðu orsökina í Business Central, endurnýjaðu fjölda gildra færslna og kallaðu aftur.');
    end;

    /// <summary>AC2/AC3: a number that cannot count up within 20 characters fails after the report wrote its lines, and all are rolled back.</summary>
    [Test]
    procedure NumberWithoutRoomRollsBack()
    var
        Response: JsonObject;
    begin
        Fixture.Seed();
        Response := ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 2, ',"startingDocumentNo":"99999999999999999999","newDocNoPerLine":true'));
        AssertFailed(Response);
        Assert.IsTrue(ReadText(Response, 'error').Contains('100000000000000000000'), 'The number is named: ' + ReadText(Response, 'error'));
        AssertLinesOnlyIn(Fixture.KeyTok(), Fixture.KeyTok(), 0);
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 2, ',"startingDocumentNo":"99999999999999999999"')), 2);
        Fixture.Remove();
    end;

    /// <summary>AC4: the full role, without SUPER, runs the real report and sets the document numbers.</summary>
    [Test]
    procedure FullRoleRunsTheReport()
    var
        Response: JsonObject;
    begin
        Fixture.Seed();
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('D365 BUS FULL ACCESS');
        LowerPermissions.AddPermissionSet('Shpfy - Admin');
        LowerPermissions.AddPermissionSet('SHPFY DISPATCH ori');
        Response := ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 2, ',"startingDocumentNo":"ZZ-099","newDocNoPerLine":true'));
        LowerPermissions.StopLoggingNAVPermissions();
        AssertCreated(Response, 2);
        AssertDocumentNos('ZZ-099', 'ZZ-100');
        Fixture.Remove();
    end;

    local procedure CheckOtherPage(LanguageId: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        Line: Record "Gen. Journal Line";
        Response: JsonObject;
        LinesBefore: Integer;
    begin
        Fixture.Seed();
        LinesBefore := Line.Count();
        Response := ExecuteInLanguage(BuildRequest(Fixture.OtherPageTemplateTok(), Fixture.KeyTok(), 'CARD135', 2, ''), LanguageId);
        Assert.AreEqual('PreconditionFailed', ReadText(Response, 'code'), 'Refusal code.');
        Assert.AreEqual('journalTemplateName', ReadText(Response, 'parameter'), 'Refusal parameter.');
        Assert.AreEqual(ExpectedError, ReadText(Response, 'error'), 'Refusal text.');
        Assert.AreEqual(ExpectedNextStep, ReadText(Response, 'nextStep'), 'Next step.');
        Assert.AreEqual(LinesBefore, Line.Count(), 'No journal has new lines.');
        Fixture.Remove();
    end;

    local procedure CheckDocumentNos(BatchName: Code[10]; Extra: Text; FirstNo: Code[20]; SecondNo: Code[20])
    var
        NoSeriesLine: Record "No. Series Line";
    begin
        Fixture.Seed();
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), BatchName, 'CARD135', 2, Extra)), 2);
        AssertDocumentNos(FirstNo, SecondNo);
        NoSeriesLine.Get(Fixture.KeyTok(), 10000);
        Assert.AreEqual('', NoSeriesLine."Last No. Used", 'The series is not used up.');
        Fixture.Remove();
    end;

    local procedure CheckDescription(Extra: Text; Shown: Text; NotShown: Text)
    var
        Line: Record "Gen. Journal Line";
    begin
        Fixture.Seed();
        AssertCreated(ExecuteRaw(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), 'CARD135', 2, Extra)), 2);
        FindLine(Line, 1);
        Assert.IsTrue(Line.Description.Contains(Shown), 'Shown: ' + Line.Description);
        Assert.IsFalse(Line.Description.Contains(NotShown), 'Not shown: ' + Line.Description);
        Fixture.Remove();
    end;

    // The frame of a platform error can come in another language than the session, so the cause is checked by its table caption and key.
    local procedure CheckFailure(LanguageId: Integer; ErrorPattern: Text; ExpectedNextStep: Text)
    var
        OrderHeader: Record "Shpfy Order Header";
        Response: JsonObject;
        PreviousLanguage: Integer;
        ErrorText: Text;
        TableCaptionText: Text;
    begin
        Fixture.Seed();
        Fixture.BreakThirdOrder();
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        TableCaptionText := OrderHeader.TableCaption();
        GlobalLanguage(PreviousLanguage);
        Response := ExecuteInLanguage(BuildRequest(Fixture.KeyTok(), Fixture.KeyTok(), '', 3, ''), LanguageId);
        AssertFailed(Response);
        ErrorText := ReadText(Response, 'error');
        Assert.IsTrue(ErrorText.StartsWith(ErrorPattern.Split('%1').Get(1)), 'Start of the text: ' + ErrorText);
        Assert.IsTrue(ErrorText.EndsWith(ErrorPattern.Split('%1').Get(2)), 'End of the text: ' + ErrorText);
        Assert.IsTrue(ErrorText.Contains(TableCaptionText), 'The cause names the table: ' + ErrorText);
        Assert.IsTrue(ErrorText.Contains('13500003'), 'The cause names the order: ' + ErrorText);
        Assert.AreEqual(ExpectedNextStep, ReadText(Response, 'nextStep'), 'Next step.');
        AssertLinesOnlyIn(Fixture.KeyTok(), Fixture.KeyTok(), 0);
        Fixture.Remove();
    end;

    local procedure AssertFailed(Response: JsonObject)
    begin
        Assert.AreEqual('BusinessCentralError', ReadText(Response, 'code'), 'Failure code: ' + Format(Response));
        Assert.IsFalse(Response.Contains('parameter'), 'No parameter is named.');
        Assert.IsFalse(Response.Contains('expected'), 'No expected value is named.');
    end;

    local procedure AssertCreated(Response: JsonObject; Count: Integer)
    begin
        Assert.AreEqual('Success', ReadText(Response, 'status'), 'Answer: ' + Format(Response));
        Assert.AreEqual(Format(Count, 0, 9), ReadText(Response, 'journalLinesCreated'), 'Created lines.');
    end;

    local procedure AssertDocumentNos(FirstNo: Code[20]; SecondNo: Code[20])
    var
        Line: Record "Gen. Journal Line";
    begin
        FindLine(Line, 1);
        Assert.AreEqual(FirstNo, Line."Document No.", 'Document number of the first line.');
        FindLine(Line, 2);
        Assert.AreEqual(SecondNo, Line."Document No.", 'Document number of the second line.');
    end;

    local procedure AssertLinesOnlyIn(TemplateName: Code[10]; BatchName: Code[10]; Count: Integer)
    var
        Line: Record "Gen. Journal Line";
    begin
        Line.SetRange("Shpfy Transaction Id", Fixture.GetId(1), Fixture.GetId(3));
        Assert.AreEqual(Count, Line.Count(), 'Lines in all journals.');
        Line.SetRange("Journal Template Name", TemplateName);
        Line.SetRange("Journal Batch Name", BatchName);
        Assert.AreEqual(Count, Line.Count(), 'Lines in the named batch.');
    end;

    local procedure FindLine(var Line: Record "Gen. Journal Line"; Index: Integer)
    begin
        Line.Reset();
        Line.SetRange("Shpfy Transaction Id", Fixture.GetId(Index));
        Assert.AreEqual(1, Line.Count(), 'One line for the transaction.');
        Line.FindFirst();
    end;

    local procedure BuildRequest(TemplateName: Text; BatchName: Text; Gateway: Text; Count: Integer; Extra: Text): Text
    var
        GatewayPart: Text;
    begin
        if Gateway <> '' then
            GatewayPart := ',"gateway":"' + Gateway + '"';
        exit('{"journalTemplateName":"' + TemplateName + '","journalBatchName":"' + BatchName + '","postingDate":"2026-11-26","shopCode":"BIFT135","expectedCount":' + Format(Count, 0, 9) + GatewayPart + Extra + '}');
    end;

    local procedure ExecuteInLanguage(RequestText: Text; LanguageId: Integer) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseTempBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseStream: InStream;
        ContentType: Text[100];
        Version: Enum "Message Version ori";
        EmptyTaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Shopify.Transaction.SuggestPayments", Version, '', '', 'application/json', RequestContent, EmptyTaskId, LanguageId, MessageId, ResponseTempBlob, ContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseStream);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
    end;

    local procedure ExecuteRaw(RequestText: Text) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ContentType: Text[100];
        Version: Enum "Message Version ori";
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.Execute("Message Type ori"::"Shopify.Transaction.SuggestPayments", Version, '', '', 'application/json', RequestContent, ResponseContent, ContentType);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
    end;

    local procedure ReadText(Response: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if Response.Get(PropertyName, Token) then
            if Token.IsValue() then
                exit(Token.AsValue().AsText());
        exit('');
    end;
}

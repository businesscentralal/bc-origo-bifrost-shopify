namespace Origo.Bifrost.Shopify.Test;

/// <summary>Rollback-independent in-session record of what the MarkAsPaid connector stand-in did, keyed by fixture order.</summary>
codeunit 97598 "Shpfy MarkPaid Capture ori"
{
    SingleInstance = true;

    var
        EnteredOrders: List of [BigInteger];
        Outcomes: Dictionary of [BigInteger, Text];

    procedure Reset()
    begin
        Clear(EnteredOrders);
        Clear(Outcomes);
    end;

    procedure Entered(OrderId: BigInteger)
    begin
        EnteredOrders.Add(OrderId);
    end;

    procedure Completed(OrderId: BigInteger; OutcomeText: Text)
    begin
        Outcomes.Set(OrderId, OutcomeText);
    end;

    procedure EnteredCount(OrderId: BigInteger): Integer
    var
        Entry: BigInteger;
        Total: Integer;
    begin
        foreach Entry in EnteredOrders do
            if Entry = OrderId then
                Total += 1;
        exit(Total);
    end;

    procedure Outcome(OrderId: BigInteger): Text
    var
        Result: Text;
    begin
        if Outcomes.Get(OrderId, Result) then
            exit(Result);
        exit('');
    end;
}

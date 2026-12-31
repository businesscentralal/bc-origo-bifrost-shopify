namespace Origo.Bifrost.Shopify.Test;

/// <summary>Own-tenant test evidence of the exact-Read refusal branch; removed with the Tests app.</summary>
table 97587 "Shpfy Read Proof ori"
{
    Access = Internal;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            AutoIncrement = true;
        }
        field(2; Criterion; Code[10]) { }
        field(3; "Language Id"; Integer) { }
        field(4; Branch; Text[30]) { }
    }
    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}

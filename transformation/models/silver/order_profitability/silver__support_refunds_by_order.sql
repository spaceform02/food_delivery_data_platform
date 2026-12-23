-- Deduplicate support refunds, keep the most recent record using the created_at timestamp
WITH deduped_refunds AS (
    SELECT
        *
    FROM {{ref ('bronze_gsheets__support_refunds_disputes')}}
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY ticket_id
        ORDER BY created_at DESC) = 1
),


--remove the leading # in the order_id column
transfomed_refunds AS (
    SELECT
        --PK
        ticket_id,

        --FK
        TRIM(LEADING '#' FROM order_id) AS order_id,
        
        --Fact
        refund_amount,

        --Dimensions
        reason,
        status,
        created_at
    FROM deduped_refunds
)


SELECT
    *
FROM transfomed_refunds




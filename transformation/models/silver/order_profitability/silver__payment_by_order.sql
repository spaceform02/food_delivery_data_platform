-- Deduplicate payments to one row per payment_id.
-- Keep the most recently updated record.
-- If updated_at ties, keep the most recent created_at.
WITH deduped_payments AS (
    SELECT
        *
    FROM {{ref ('bronze_supabase__payments')}}
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY payment_id
        ORDER BY updated_at, created_at DESC) = 1
),

--filter to the latest payment attempt per order_id
--keep the most recent payment attempt_number, 
--if ties use updated_at and then created_at as tie breaker
recent_attempt AS (
    SELECT
        order_id,
        payment_id,
        payment_method,
        payment_status,
        currency,
        created_at,
        updated_at
    FROM deduped_payments
     QUALIFY ROW_NUMBER() OVER (
        PARTITION BY order_id
        ORDER BY attempt_number DESC,updated_at DESC, created_at DESC) = 1
),

--aggregate successful payment per order_id
aggregated AS (
    SELECT
        order_id,
        SUM(CASE WHEN payment_status = 'succeeded' THEN amount ELSE 0 END) AS amount_paid,
        COUNT(*)  AS total_attempt_count,
        COUNT(CASE WHEN payment_status ='failed' THEN 1 END) AS failed_attempt_count
    FROM deduped_payments   
    GROUP BY order_id
)


--Join both filtered latest payment and aggreagated successful payment
SELECT
    --PK
    a.order_id,
    r.payment_id,

    --fact
    a.amount_paid,
    a.total_attempt_count AS total_payment_attempts,
    a.failed_attempt_count,

    --dimension
    r.payment_method,
    r.payment_status,
    r.currency,
    r.created_at,
    r.updated_at
FROM aggregated AS a
LEFT JOIN recent_attempt AS r
    ON a.order_id = r.order_id
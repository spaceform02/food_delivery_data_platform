{{ config(severity = 'warn') }}

SELECT
    order_id,
    order_status,
    delivered_at,
    cancelled_at,
    CASE
        WHEN order_status = 'delivered' AND delivered_at IS NULL
            THEN 'delivered_missing_timestamp'
        WHEN order_status = 'cancelled' AND cancelled_at IS NULL
            THEN 'cancelled_missing_timestamp'
        WHEN delivered_at IS NOT NULL AND cancelled_at IS NOT NULL
            THEN 'both_delivered_and_cancelled_timestamps'
    END AS anomaly_type
FROM {{ ref('silver__orders_deduped') }}
WHERE
    (order_status = 'delivered' AND delivered_at IS NULL)
    OR (order_status = 'cancelled' AND cancelled_at IS NULL)
    OR (delivered_at IS NOT NULL AND cancelled_at IS NOT NULL)

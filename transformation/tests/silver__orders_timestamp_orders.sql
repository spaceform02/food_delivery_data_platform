{{ config(severity = 'warn') }}

SELECT
    order_id,
    placed_at,
    preparing_at,
    picked_up_at,
    delivered_at,
    cancelled_at
FROM {{ ref('silver__orders_deduped') }}
WHERE
    (preparing_at IS NOT NULL AND placed_at IS NOT NULL AND preparing_at < placed_at)
    OR (picked_up_at IS NOT NULL AND preparing_at IS NOT NULL AND picked_up_at < preparing_at)
    OR (picked_up_at IS NOT NULL AND placed_at IS NOT NULL AND picked_up_at < placed_at)
    OR (delivered_at IS NOT NULL AND picked_up_at IS NOT NULL AND delivered_at < picked_up_at)
    OR (delivered_at IS NOT NULL AND placed_at IS NOT NULL AND delivered_at < placed_at)
    OR (cancelled_at IS NOT NULL AND placed_at IS NOT NULL AND cancelled_at < placed_at)

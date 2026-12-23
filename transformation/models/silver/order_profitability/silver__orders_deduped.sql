-- Deduplicate orders to one row per order_id.
-- Keep the most recently updated record.
-- If updated_at ties, keep the earliest placed_at.

WITH deduped_orders AS (
    SELECT
        *
    FROM {{ref ('bronze_supabase__orders')}}
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY order_id
        ORDER BY updated_at DESC, placed_at ASC) = 1
),

--Rename columns to properly refect the business semantics

WITH renamed_column AS (
    SELECT 
     -- PK
        order_id,

        -- FKs
        user_id AS STRING,
        restaurant_id,
        courier_id,

        -- Order Facts
        subtotal_amount AS list_price,
        delivery_fee AS delivery_fee,
        discount_amount AS discount_amount,
        total_amount AS discounted_total,

        -- Order Dimensions
        CAST(delivery_latitude AS DOUBLE) AS delivery_latitude,
        CAST(delivery_longitude AS DOUBLE) AS delivery_longitude,
        TRIM(CAST(promo_code AS STRING)) AS promo_code,
        TRIM(CAST(order_status AS STRING)) AS order_status,
        CAST(placed_at AS TIMESTAMP) AS placed_at,
        CAST(preparing_at AS TIMESTAMP) AS preparing_at,
        CAST(picked_up_at AS TIMESTAMP) AS picked_up_at,
        CAST(delivered_at AS TIMESTAMP) AS delivered_at,
        CAST(cancelled_at AS TIMESTAMP) AS cancelled_at,
        CAST(updated_at AS TIMESTAMP) AS updated_at
FROM deduped_orders
)

SELECT 
    *
FROM renamed_column
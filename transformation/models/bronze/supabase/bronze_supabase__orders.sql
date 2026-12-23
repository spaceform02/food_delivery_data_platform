WITH source_data AS (
    SELECT *
    FROM {{ source('supabase', 'orders') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(order_id AS STRING)) AS order_id,

        -- FKs
        TRIM(CAST(user_id AS STRING)) AS user_id,
        TRIM(CAST(restaurant_id AS STRING)) AS restaurant_id,
        TRIM(CAST(courier_id AS STRING)) AS courier_id,

        -- Order Facts
        subtotal_amount AS subtotal_amount,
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
    FROM source_data
)

SELECT 
    *
FROM format_data
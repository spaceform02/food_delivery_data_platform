--  1 row per user_id
WITH orders AS (
    SELECT
        *
    FROM {{ ref('silver__orders_deduped') }}
),

users AS (
    SELECT 
        *
    FROM {{ref ('silver__user')}}
),


orders_stat AS (
    SELECT
        user_id,
        MIN(placed_at) AS first_order_at,
        MAX(placed_at) AS last_order_at,
        COUNT(DISTINCT CASE WHEN order_status != 'cancelled' THEN order_id END) AS lifetime_valid_orders,
        COUNT(DISTINCT CASE WHEN order_status = 'cancelled' THEN order_id END) AS lifetime_cancelled_orders
    FROM orders
    WHERE user_id IS NOT NULL
    GROUP BY user_id
),

joined AS (
    SELECT
        os.user_id,
        u.full_name,
        u.email,
        u.phone_number,
        os.first_order_at,
        os.last_order_at,
        os.lifetime_valid_orders,
        os.lifetime_cancelled_orders,
        u.account_status,
        u.signup_at,
        u.updated_at
    FROM order_stats AS os
    LEFT JOIN users AS u
        ON os.user_id = u.user_id
)


SELECT 
    *
FROM users
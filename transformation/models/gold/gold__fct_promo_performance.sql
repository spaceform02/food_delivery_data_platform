WITH orders AS (
    SELECT *
    FROM {{ ref('silver__orders_deduped') }}
),

restaurants AS (
    SELECT *
    FROM {{ ref('silver__restaurants_delay') }}
),

marketing_promo AS (
    SELECT *
    FROM {{ ref('bronze_gsheets__marketing_campaigns_promos') }}
),

--Filter for valid orders
-- 1. Valid, non-cancelled orders with normalized promo code and city
valid_orders AS (
    SELECT
        o.order_id,
        o.user_id,
        o.promo_code,
        o.placed_at,
        o.order_status,
        LOWER(re.city) AS city,

        -- Identify first successful order per user
        ROW_NUMBER() OVER (
            PARTITION BY o.user_id
            ORDER BY o.placed_at ASC, o.order_id ASC
        ) AS first_user_order,

        -- Total valid orders each user placed
        COUNT(o.order_id) OVER (
            PARTITION BY o.user_id
        ) AS user_total_orders
    FROM orders AS o
    LEFT JOIN restaurants AS re
        ON o.restaurant_id = re.restaurant_id
    WHERE o.order_status != 'cancelled'
),

--Join valid  orders to marketing promo
joined AS (
    SELECT
        v.*,
        m.campaign_promo_id
    FROM valid_orders AS v
    LEFT JOIN marketing_promo AS m
        ON LOWER(v.promo_code) = LOWER(m.promo_code)
       AND CAST(v.placed_at AS DATE) >= m.start_date
        AND CAST(v.placed_at AS DATE) <= m.end_date
        AND (
            LOWER(m.target_city) = 'all'
            OR LOWERm.target_city) = LOWER(re.city)
        
),

-- 3. For each (user_id, promo_code), identify the frst time they used that promo
--    and check how many orders they placed AFTER it.
promo_performance AS (
    SELECT
        promo_code,
        user_id,
        MIN(placed_at) AS first_promo_used_at,
        MIN(first_user_order) AS first_promo_order,
        COUNT(DISTINCT order_id) AS orders_using_this_promo,
        MAX(user_total_orders) AS user_total_orders,
        -- Flag if this promo was used on the user's very first order (true acquisition)
        CASE WHEN MIN(first_user_order) = 1 THEN TRUE ELSE FALSE END AS is_first_order_promo,
        -- Count subsequent orders placed AFTER their first use of this promo
        MAX(user_total_orders) - MIN(first_user_order) AS subsequent_orders_after_promo
    FROM joined
    WHERE promo_code IS NOT NULL
    GROUP BY
        promo_code,
        user_id
)

SELECT
    *
FROM promo_performance

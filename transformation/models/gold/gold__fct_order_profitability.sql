WITH orders AS (
    SELECT *
    FROM {{ ref('silver__orders_deduped') }}
),

payment AS (
    SELECT *
    FROM {{ ref('silver__payment_by_order') }}
),

refunds AS (
    SELECT *
    FROM {{ ref('silver__support_refunds_by_order') }}
),

commission AS (
    SELECT *
    FROM {{ ref('silver__restaurant_commission_by_orders') }}
),

courier AS (
    SELECT *
    FROM {{ ref('silver__courier_incentives_by_order') }}
),

marketing_promo AS (
    SELECT *
    FROM {{ ref('bronze_gsheets__marketing_campaigns_promos') }}
),

restaurants AS (
    SELECT *
    FROM {{ ref('silver__restaurants_delay') }}
),

--Join all upstream silver table
join_all AS (
    SELECT
        -- PK
        o.order_id AS order_id,

        -- FKs
        o.user_id AS user_id,
        o.restaurant_id AS restaurant_id,
        o.courier_id AS courier_id,
        p.payment_id AS payment_id,
        r.ticket_id AS ticket_id,
        c.contract_id AS contract_id,
        co.shift_id AS shift_id,
        m.campaign_promo_id AS campaign_promo_id,
        o.promo_code AS promo_code,

        -- Dimension attributes
        o.order_status AS order_status,
        p.payment_status AS payment_status,
        r.status AS refund_status,

        -- Facts
        o.list_price AS list_price,
        o.delivery_fee AS delivery_fee,
        o.discount_amount AS discount_amount,
        o.discounted_total AS discounted_total,
        p.amount_paid AS amount_paid,
        p.total_payment_attempts AS total_payment_attempts,
        p.failed_attempt_count AS failed_attempt_count,
        r.refund_amount AS refund_amount,
        c.commission_pct AS commission_pct,
        COALESCE(co.peak_bonus_per_order, 0) AS peak_bonus_per_order,

        -- Profitability metrics
        COALESCE(o.list_price, 0) + COALESCE(o.delivery_fee, 0) AS total_price,
        COALESCE(o.list_price, 0) * (COALESCE(c.commission_pct, 0) / 100.0) AS commission_amount,

        -- Promo discount eligibility and discount amount
        CASE
            WHEN m.campaign_promo_id IS NULL THEN FALSE
            WHEN LOWER(TRIM(m.target_city)) IN ('lisbon', 'coimbra')
                AND LOWER(TRIM(m.target_city)) != LOWER(TRIM(re.city)) THEN FALSE
            WHEN m.min_order_subtotal IS NULL THEN FALSE
            WHEN COALESCE(o.list_price, 0) >= m.min_order_subtotal THEN TRUE
            ELSE FALSE
        END AS is_promo_eligible,
        CASE
            WHEN m.campaign_promo_id IS NULL THEN 0
            WHEN LOWER(TRIM(m.target_city)) IN ('lisbon', 'coimbra')
                AND LOWER(TRIM(m.target_city)) != LOWER(TRIM(re.city)) THEN 0
            WHEN COALESCE(o.list_price, 0) < COALESCE(m.min_order_subtotal, 0) THEN 0
            WHEN m.discount_type = 'percentage' THEN
                COALESCE(o.list_price, 0) * (COALESCE(m.discount_value, 0) / 100.0)
            WHEN m.discount_type = 'fixed_amount' THEN
                COALESCE(m.discount_value, 0)
            ELSE 0
        END AS eligible_promo_discount_amount
    FROM orders AS o
    LEFT JOIN payment AS p
        ON o.order_id = p.order_id
    LEFT JOIN refunds AS r
        ON o.order_id = r.order_id
    LEFT JOIN commission AS c
        ON o.restaurant_id = c.restaurant_id
        AND o.placed_at >= c.effective_from
        AND o.placed_at <= c.effective_to
    LEFT JOIN courier AS co
        ON o.courier_id = co.courier_id
        AND o.picked_up_at >= co.shift_start_ts
        AND o.picked_up_at <= co.shift_end_ts
    LEFT JOIN restaurants AS re
        ON o.restaurant_id = re.restaurant_id
    LEFT JOIN marketing_promo AS m
        ON o.promo_code = m.promo_code
        AND CAST(o.placed_at AS DATE) >= m.start_date
        AND CAST(o.placed_at AS DATE) <= m.end_date
        AND (
            LOWER(TRIM(m.target_city)) = 'all'
            OR LOWER(TRIM(m.target_city)) = LOWER(TRIM(re.city))
        )
),

--Calculate discount variance and net contribution margin
profit_metrics AS (
    SELECT
        *,
        COALESCE(discount_amount, 0) - eligible_promo_discount_amount AS discount_variance,
        CASE
            WHEN COALESCE(refund_amount, 0) > 0
                OR refund_status IN ('approved', 'pending')
                OR order_status = 'cancelled'
                THEN NULL
            ELSE
                commission_amount
                + COALESCE(delivery_fee, 0)
                - COALESCE(discount_amount, 0)
                - peak_bonus_per_order
        END AS net_contribution_margin
    FROM join_all
)

SELECT *
FROM profit_metrics

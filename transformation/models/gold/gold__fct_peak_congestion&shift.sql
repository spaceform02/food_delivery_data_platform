WITH orders AS (
    SELECT 
        *
    FROM {{ ref('silver__orders_deduped') }}
),

restaurant AS (
    SELECT
        *
    FROM {{ref('silver__restaurants_delay')}}
),

courier AS (
    SELECT 
        *
    FROM {{ ref('silver__courier_incentives_by_order') }}
),



--Aggregate orders into hourly city-level demand and latency metrics.
orders_hourly AS (
    SELECT
        DATE_TRUNC('hour', o.placed_at) AS hour_ts,
        COALESCE(LOWER(re.city), 'unknown') AS city,

        --Fact
        COUNT(DISTINCT o.order_id) AS orders_placed_count,
        COUNT(DISTINCT CASE WHEN o.order_status = 'cancelled' THEN o.order_id END) AS cancelled_orders_count,
        COUNT(DISTINCT CASE WHEN o.order_status = 'delivered' THEN o.order_id END) AS delivered_orders_count,
        COUNT(DISTINCT CASE WHEN o.courier_id IS NULL AND o.order_status != 'cancelled' THEN o.order_id END) AS unassigned_orders_count,

        -- Average time from placement to pickup (observable handoff interval,
        -- NOT pure kitchen prep since there is no ready_at timestamp).
        ROUND(
            AVG(
                CASE
                    WHEN o.picked_up_at IS NOT NULL
                        AND o.placed_at IS NOT NULL
                        AND o.picked_up_at >= o.placed_at
                        THEN TIMESTAMPDIFF(SECOND, o.placed_at, o.picked_up_at) / 60.0
                END
            ), 2
        ) AS avg_placed_to_pickup_mins,

        -- Average courier transit time from pickup to delivery.
        ROUND(
            AVG(
                CASE
                    WHEN o.delivered_at IS NOT NULL
                        AND o.picked_up_at IS NOT NULL
                        AND o.delivered_at >= o.picked_up_at
                        THEN TIMESTAMPDIFF(SECOND, o.picked_up_at, o.delivered_at) / 60.0
                END
             ), 2
        ) AS avg_pickup_to_delivery_mins
    FROM orders AS o
    LEFT JOIN restaurant AS re
        ON o.restaurant_id = re.restaurant_id
    WHERE o.placed_at IS NOT NULL
    GROUP BY
        DATE_TRUNC('hour', o.placed_at),
        COALESCE(LOWER(re.city), 'unknown')
),

courier_shift AS (
    SELECT
        shift_id,
        courier_id,
        COALESCE(LOWER(city), 'unknown') AS city,
        DATE_TRUNC('hour', shift_start_ts) AS shift_start_hour,
        DATE_TRUNC('hour', shift_end_ts) AS shift_end_hour,
        shift_start_ts,
        shift_end_ts
    FROM courier
    WHERE shift_start_ts IS NOT NULL
      AND shift_end_ts IS NOT NULL
),


-- 3. Build an hourly spine from observed order hours so shifts can overlap hours.
--    Note: Hours with shifts but zero orders are still recovered via FULL OUTER JOIN
--    in `combined`, though hours outside the observed order range won't appear here.
hours_spine AS (
    SELECT DISTINCT hour_ts
    FROM orders_hourly
),
WITH orders AS (
    SELECT 
        *
    FROM {{ ref('silver__orders_deduped') }}
),

courier AS (
    SELECT 
        *
    FROM {{ ref('silver__courier_incentives_by_order') }}
),

restaurant AS (
    SELECT
        *
    FROM {{ref('silver__restaurants_delay')}}
),

driver AS (
    SELECT
        *
    FROM {{ref('silver__driver_gps_by_order')}}
),

--Join all upstream tables and select the required columns to answer the business question
joined_all AS (
    SELECT
    --PK
    o.order_id,

    --FK
    o.user_id,
    o.restaurant_id,
    o.courier_id,
    c.shift_id,

    --Timestamp
    o.placed_at,
    o.preparing_at,
    o.picked_up_at,
    o.delivered_at,
    o.cancelled_at,
    d.first_ping_at,
    d.last_ping_at,

    --Fact
    -- No order_ready_at: placed_to_pickup_mins = prep + courier-to-restaurant + wait, not prep alone.
    ROUND(TIMESTAMPDIFF(SECOND, o.placed_at, o.picked_up_at) / 60.0, 2) AS placed_to_pickup_mins,
    ROUND(TIMESTAMPDIFF(SECOND, o.picked_up_at, o.delivered_at) / 60.0, 2) AS pickup_to_delivery_mins,
    ROUND(TIMESTAMPDIFF(SECOND, o.placed_at, o.delivered_at) / 60.0, 2) AS total_delivery_mins,

    -- Assumption: GPS ping start point is unclear (order ready vs. picked up),
    -- so gps_span_minutes may not align exactly with pickup_to_delivery_mins.
    -- Treated as approximate courier transit time, not exact delivery duration.
    d.gps_distance_km AS courier_travelled_km,
    d.gps_span_minutes AS courier_transit_mins,

    d.gps_ping_count,
    d.max_ping_gap_seconds,
    d.ping_gaps_over_5m,
    d.distinct_courier_count,
    FROM orders AS r
    LEFT JOIN courier AS c
        ON o.courier_id = c.courier_id
        AND o.picked_up_at >= c.shift_start_ts
        AND o.picked_up_at <= c.shift_end_ts
    LEFT JOIN restaurant AS re
        ON o.restaurant_id = re.restaurant_id
    LEFT JOIN driver AS d
        ON o.order_id = d.order_id
)


SELECT
    *
FROM joined_all
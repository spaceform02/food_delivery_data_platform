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

--come back to this--

-- 3. Build an hourly spine from observed order hours so shifts can overlap hours.
--    Note: Hours with shifts but zero orders are still recovered via FULL OUTER JOIN
--    in `combined`, though hours outside the observed order range won't appear here.
hours_spine AS (
    SELECT DISTINCT hour_ts
    FROM orders_hourly
),


-- 4. Count distinct couriers and shifts active during each hour and city.
shifts_hourly AS (
    SELECT
        h.hour_ts,
        s.city,

        -- Unique couriers whose shift window overlaps this hour.
        COUNT(DISTINCT s.courier_id) AS active_couriers_on_shift,

        -- Unique shifts overlapping this hour (can exceed couriers if split shifts exist).
        COUNT(DISTINCT s.shift_id) AS active_shifts_count
    FROM hours_spine AS h
    INNER JOIN shifts AS s
        ON h.hour_ts >= DATE_TRUNC('hour', s.shift_start_ts)
       AND h.hour_ts <= DATE_TRUNC('hour', s.shift_end_ts)
    GROUP BY
        h.hour_ts,
        s.city
),


-- 5. Combine demand (orders_hourly) and supply (shifts_hourly) at (hour_ts, city).
--    FULL OUTER JOIN preserves demand-only hours (coverage gaps) and supply-only hours.
combined AS (
    SELECT
        -- Prefer demand timestamp/city, falling back to supply if no orders occurred.
        COALESCE(o.hour_ts, s.hour_ts) AS hour_ts,
        COALESCE(o.city, s.city) AS city,

        -- Zero-fill counts so downstream ratios/flags don't break on NULLs.
        COALESCE(o.orders_placed_count, 0) AS orders_placed_count,
        COALESCE(o.cancelled_orders_count, 0) AS cancelled_orders_count,
        COALESCE(o.delivered_orders_count, 0) AS delivered_orders_count,
        COALESCE(o.unassigned_orders_count, 0) AS unassigned_orders_count,
        COALESCE(s.active_couriers_on_shift, 0) AS active_couriers_on_shift,
        COALESCE(s.active_shifts_count, 0) AS active_shifts_count,

        -- Round average durations to 2 decimal places (NULL stays NULL if no valid pairs).
        ROUND(o.avg_placed_to_pickup_mins, 2) AS avg_placed_to_pickup_mins,
        ROUND(o.avg_pickup_to_delivery_mins, 2) AS avg_pickup_to_delivery_mins
    FROM orders_hourly AS o
    FULL OUTER JOIN shifts_hourly AS s
        ON o.hour_ts = s.hour_ts
       AND o.city = s.city
),


-- 6. Final Gold projection: derive congestion ratios, cancellation rate, gap flags,
--    and peak-hour indicators.
final AS (
    SELECT
        -- Grain keys
        hour_ts,
        city,

        -- Raw volume & supply measures
        orders_placed_count,
        cancelled_orders_count,
        delivered_orders_count,
        unassigned_orders_count,
        active_couriers_on_shift,
        active_shifts_count,

        -- Demand-per-courier workload ratio; NULL avoids divide-by-zero when supply = 0.
        CASE
            WHEN active_couriers_on_shift > 0
                THEN ROUND(CAST(orders_placed_count AS DOUBLE) / active_couriers_on_shift, 2)
            ELSE NULL
        END AS orders_per_active_courier,

        -- Share of placed orders that were cancelled (0.0 when no orders were placed).
        CASE
            WHEN orders_placed_count > 0
                THEN ROUND(CAST(cancelled_orders_count AS DOUBLE) / orders_placed_count, 4)
            ELSE 0.0
        END AS cancellation_rate,

        -- TRUE when orders arrived with zero active couriers overlapping that hour.
        CASE
            WHEN active_couriers_on_shift = 0 AND orders_placed_count > 0 THEN TRUE
            ELSE FALSE
        END AS has_shift_coverage_gap,

        -- Latency benchmarks
        avg_placed_to_pickup_mins,
        avg_pickup_to_delivery_mins,

        -- Business-defined lunch (12:00-14:59) and dinner (19:00-21:59) peak windows.
        CASE
            WHEN HOUR(hour_ts) BETWEEN 12 AND 14 OR HOUR(hour_ts) BETWEEN 19 AND 21 THEN TRUE
            ELSE FALSE
        END AS is_peak_hour
    FROM combined
)

SELECT *
FROM final
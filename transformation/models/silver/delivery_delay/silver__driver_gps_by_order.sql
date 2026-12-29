-- Deduplicate driver_pings to one row per ping_id.
--It also filter our records where ping_timestamp, order_id and courier_id is null or empty.
-- Keep the most recently updated record.
-- If ping_timestamp ties, keep the most recent received_at.

WITH deduped_driver AS (
    SELECT
        *
    FROM {{ ref('bronze_s3__driver_gps_pings') }}
    WHERE courier_id IS NOT NULL
        AND courier_id IS NOT NULL
        AND ping_timestamp IS NOT NULL
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY ping_id
        ORDER BY ping_timestamp DESC, received_at DESC
    ) = 1
), 

-- Add previous ping for each order to form legs (prev -> current).
pings_with_legs AS (
    SELECT
        *,
        LAG(ping_timestamp) OVER (PARTITION BY order_id ORDER BY ping_timestamp, ping_id) AS prev_ping_timestamp,
        LAG(latitude) OVER (PARTITION BY order_id ORDER BY ping_timestamp, ping_id) AS prev_latitude,
        LAG(longitude) OVER (PARTITION BY order_id ORDER BY ping_timestamp, ping_id) AS prev_longitude
    FROM deduped_driver
),


-- Calculate metrics for each leg; gap_seconds: time elapsed since previous ping and
-- leg_km: distance travelled since previous ping using Haversine formula
leg_metrics AS (
    SELECT
        order_id,
        courier_id,
        ping_timestamp,
        received_at,
        latitude,
        longitude,
        speed_kmh,
        heading_deg,
        accuracy_m,
        battery_pct,
        prev_ping_timestamp,
        CASE
            WHEN prev_ping_timestamp IS NULL THEN 0
            ELSE TIMESTAMPDIFF(SECOND, prev_ping_timestamp, ping_timestamp)
        END AS gap_seconds,
        CASE
            WHEN prev_latitude IS NULL OR prev_longitude IS NULL THEN 0.0
            ELSE 2 * 6371.0 * ASIN(
                SQRT(
                    POWER(SIN(RADIANS(latitude - prev_latitude) / 2), 2)
                    + COS(RADIANS(prev_latitude)) * COS(RADIANS(latitude))
                    * POWER(SIN(RADIANS(longitude - prev_longitude) / 2), 2)
                )
            )
        END AS leg_km
    FROM pings_with_legs
)


SELECT
    order_id,
    MIN(courier_id) AS primary_courier_id,
    COUNT(*) AS gps_ping_count,
    COUNT(DISTINCT courier_id) AS distinct_courier_count,
    MIN(ping_timestamp) AS first_ping_at,
    MAX(ping_timestamp) AS last_ping_at,
    MAX(received_at) AS last_received_at,
    ROUND(TIMESTAMPDIFF(SECOND, MIN(ping_timestamp), MAX(ping_timestamp)) / 60.0, 2) AS gps_span_minutes,
    ROUND(SUM(leg_km), 3) AS gps_distance_km,
    ROUND(AVG(speed_kmh), 2) AS avg_speed_kmh,
    MAX(speed_kmh) AS max_speed_kmh,
    MAX(gap_seconds) AS max_ping_gap_seconds,
    COUNT_IF(gap_seconds > 300) AS ping_gaps_over_5m,
    MIN(accuracy_m) AS best_accuracy_m,
    ROUND(AVG(accuracy_m), 1) AS avg_accuracy_m,
    MIN(battery_pct) AS min_battery_pct,
    ROUND(AVG(battery_pct), 2) AS avg_battery_pct
FROM leg_metrics
GROUP BY order_id

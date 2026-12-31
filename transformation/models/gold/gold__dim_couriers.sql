-- 1 row per courier_id
WITH courier AS (
    SELECT
      *
    FROM {{ ref('silver__courier_incentives_by_order') }}
),

dim_courier AS (
    SELECT
        courier_id,
        MAX(LOWER(TRIM(city))) AS home_city,
        MIN(shift_start_ts) AS first_shift_at,
        MAX(shift_end_ts) AS last_shift_at
    FROM courier
    WHERE courier_id IS NOT NULL
    GROUP BY courier_id
)

SELECT
    *
FROM dim_courier
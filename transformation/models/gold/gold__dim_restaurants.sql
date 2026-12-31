-- Grain: 1 row per restaurant_id
WITH restaurants AS (
    SELECT
        restaurant_id,
        restaurant_name,
        city,
        cuisine_type,
        avg_prep_time_mins,
        is_active
    FROM {{ ref('silver__restaurants_delay') }}
)

SELECT
    *
FROM restaurants

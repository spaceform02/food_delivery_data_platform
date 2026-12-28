-- Deduplicate restaurants to one row per restaurants_id.
-- Keep the most recently updated record.
-- If created_at ties, keep the most recent updated_at.

WITH restaurants AS (
    SELECT
        *
    FROM {{ ref('bronze_supabase__restaurants') }}  
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY restaurant_id
        ORDER BY created_at DESC, updated_at DESC  
    ) = 1
)

SELECT
    *
FROM restaurants

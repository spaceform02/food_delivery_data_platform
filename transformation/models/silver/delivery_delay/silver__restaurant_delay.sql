--
restaurants AS (
    SELECT
        restaurant_id,
        city
    FROM {{ ref('bronze_supabase__restaurants') }}  
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY restaurant_id
        ORDER BY created_at DESC, updated_at DESC  
    ) = 1
),
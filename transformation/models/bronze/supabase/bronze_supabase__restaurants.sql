WITH source_data AS (
    SELECT *
    FROM {{ source('supabase', 'restaurants') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(restaurant_id AS STRING)) AS restaurant_id,

        -- Restaurant Dimensions
        TRIM(CAST(restaurant_name AS STRING)) AS restaurant_name,
        TRIM(CAST(cuisine_type AS STRING)) AS cuisine_type,
        TRIM(CAST(city AS STRING)) AS city,
        TRIM(CAST(street_address AS STRING)) AS street_address,
        CAST(latitude AS DOUBLE) AS latitude,
        CAST(longitude AS DOUBLE) AS longitude,
        CAST(avg_prep_time_mins AS INT) AS avg_prep_time_mins,
        CAST(is_active AS BOOLEAN) AS is_active,
        CAST(created_at AS TIMESTAMP) AS created_at,
        CAST(updated_at AS TIMESTAMP) AS updated_at
    FROM source_data
)


SELECT 
    *
FROM format_data
WITH source_data AS (
    SELECT *
    FROM {{ source('supabase', 'couriers') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(courier_id AS STRING)) AS courier_id,

        -- Courier Dimensions
        TRIM(CAST(full_name AS STRING)) AS full_name,
        TRIM(CAST(phone_number AS STRING)) AS phone_number,
        TRIM(CAST(city AS STRING)) AS city,
        TRIM(CAST(vehicle_type AS STRING)) AS vehicle_type,
        CAST(created_at AS TIMESTAMP) AS created_at
    FROM source_data
)


SELECT 
    *
FROM format_data
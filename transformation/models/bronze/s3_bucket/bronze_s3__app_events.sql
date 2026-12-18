WITH source_data AS (
    SELECT *
    FROM {{ source('s3', 'app_events') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(event_id AS STRING)) AS event_id,
        TRIM(CAST(session_id AS STRING)) AS session_id,

        -- FKs
        TRIM(CAST(user_id AS STRING)) AS user_id,
        TRIM(CAST(order_id AS STRING)) AS order_id,
        TRIM(CAST(restaurant_id AS STRING)) AS restaurant_id,

        -- Event 
        TRIM(CAST(event_name AS STRING)) AS event_name,
        CAST(event_timestamp AS TIMESTAMP) AS event_timestamp,
        CAST(ingested_at AS TIMESTAMP) AS ingested_at,
        TRIM(CAST(promo_code AS STRING)) AS promo_code,
        TRIM(CAST(device_platform AS STRING)) AS device_platform,
        CAST(app_version AS STRING) AS app_version,
        TRIM(CAST(city AS STRING)) AS city,
        TRIM(CAST(event_properties AS STRING)) AS event_properties
    FROM source_data
)


SELECT 
    *
FROM format_data
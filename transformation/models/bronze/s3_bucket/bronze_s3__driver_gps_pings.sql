WITH source_data AS (
    SELECT *
    FROM {{ source('s3', 'driver_gps_pings') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(ping_id AS STRING)) AS ping_id,

        -- FKs
        TRIM(CAST(courier_id AS STRING)) AS courier_id,
        TRIM(CAST(order_id AS STRING)) AS order_id,

        -- Event Dimensions
        CAST(ping_timestamp AS TIMESTAMP) AS ping_timestamp,
        CAST(received_at AS TIMESTAMP) AS received_at,
        CAST(latitude AS DOUBLE) AS latitude,
        CAST(longitude AS DOUBLE) AS longitude,
        CAST(speed_kmh AS DOUBLE) AS speed_kmh,
        CAST(heading_deg AS DOUBLE) AS heading_deg,
        CAST(accuracy_m AS DOUBLE) AS accuracy_m,
        TRIM(CAST(courier_status AS STRING)) AS courier_status,
        CAST(battery_pct AS INT) AS battery_pct,
    FROM source_data
)

SELECT 
    *
FROM format_data
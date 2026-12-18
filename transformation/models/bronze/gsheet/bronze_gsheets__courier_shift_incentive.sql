WITH source_data AS (
    SELECT *
    FROM {{ source('gsheets', 'courier_shifts_incentives') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT 
       -- PK
        TRIM(CAST(shift_id AS STRING)) AS shift_id,
        TRIM(CAST(courier_id AS STRING)) AS courier_id,

        -- courier shift incentive facts
        CAST(base_hourly_rate AS INT) AS base_hourly_rate,
        CAST(peak_bonus_per_order AS DOUBLE) AS peak_bonus_per_order,

        -- courier shift incentive dimensions
        TRIM(CAST(city AS STRING)) AS city,
        TRIM(CAST(vehicle_type AS STRING)) AS vehicle_type,
        CAST(shift_start_ts AS TIMESTAMP) AS shift_start_ts,
        CAST(shift_end_ts AS TIMESTAMP) AS shift_end_ts,
    FROM source_data
)


SELECT 
    *
FROM format_data
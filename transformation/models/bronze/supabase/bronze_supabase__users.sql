WITH source_data AS (
    SELECT *
    FROM {{ source('supabase', 'users') }}
),


-- It trims and casts the data to the appropriate data types for each column. 
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(user_id AS STRING)) AS user_id,

        -- User Dimensions
        TRIM(CAST(full_name AS STRING)) AS full_name,
        TRIM(CAST(email AS STRING)) AS email,
        TRIM(CAST(phone_number AS STRING)) AS phone_number,
        TRIM(CAST(city AS STRING)) AS city,
        TRIM(CAST(account_status AS STRING)) AS account_status,
        CAST(signup_at AS TIMESTAMP) AS signup_at,
        CAST(updated_at AS TIMESTAMP) AS updated_at
    FROM source_data
)


SELECT 
    *
FROM format_data
WITH source_data AS (
    SELECT *
    FROM {{ source('gsheets', 'marketing_campaigns_promos') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT 
        -- PK
        TRIM(CAST(campaign_promo_id AS STRING)) AS campaign_promo_id,

        -- Fact
        CAST(discount_type AS STRING) AS discount_type,
        CAST(discount_value AS INT) AS discount_value,
        CAST(min_order_subtotal AS INT) AS min_order_subtotal,

        --Dimensions
        TRIM(CAST(campaign_name AS STRING)) AS campaign_name,
        TRIM(CAST(promo_code AS STRING)) AS promo_code,
        CAST(start_date AS DATE) AS start_date,
        CAST(end_date AS DATE) AS end_date,
        TRIM(CAST(target_city AS STRING)) AS target_city
    FROM source_data
)

SELECT
    *
FROM format_data
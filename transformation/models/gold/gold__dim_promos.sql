--  1 row per campaign_promo_id
WITH promo AS (
    SELECT
        campaign_promo_id,
        LOWER(TRIM(promo_code)) AS promo_code,
        LOWER(TRIM(discount_type)) AS discount_type,
        discount_value,
        LOWER(TRIM(target_city)) AS target_city,
        CAST(start_date AS DATE) AS start_date,
        CAST(end_date AS DATE) AS end_date
    FROM {{ ref('bronze_gsheets__marketing_campaigns_promos') }}
)

SELECT
    *
FROM promo
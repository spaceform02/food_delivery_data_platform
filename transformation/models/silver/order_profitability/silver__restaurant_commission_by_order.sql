-- Deduplicate by keeping the most recent record.
-- Uisng the effective_from timestamp
WITH deduped_restaurant_commission AS (
    SELECT
        *
    FROM {{ref ('bronze_gsheets__restaurant_commission_contracts')}}
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY contract_id
        ORDER BY effective_from DESC ) = 1
),

--removing the trailing # and adding and is_contract_effective column
transformed_restaurant_commission AS (
    SELECT
        contract_id,
        restaurant_id,
        commission_pct,
        onboarding_fee,
        REGEXP_REPLACE(restaurant_name, '\\s*#\\d+$', '') AS restaurant_name,
        effective_from,
        effective_to,
        CASE WHEN effective_to >= CURRENT_DATE() THEN TRUE ELSE FALSE END AS is_contract_effective
    FROM deduped_restaurant_commission
)


SELECT
    *
FROM transformed_restaurant_commission
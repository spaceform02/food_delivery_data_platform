-- Grain: 1 row per session_id
WITH app_events AS (
    SELECT
        session_id,
        MAX(city) AS city,
        MAX(device_platform) AS device_platform,
        MAX(app_version) AS app_version,
        MAX(promo_code) AS promo_code
    FROM {{ ref('silver__app_events_deduped') }}
    GROUP BY session_id
)


SELECT
    *
FROM app_events
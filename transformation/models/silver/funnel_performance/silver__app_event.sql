-- Deduplicate app events to one row per event_id.
-- Keep the most earliest record.
-- If event_timestamp, keep the recent ingestion_at.

WITH deduped_events AS (
    SELECT
        *
    FROM {{ref ('bronze_s3__app_events')}}
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY event_id
        ORDER BY event_timestamp ASC, ingestion_at DESC) = 1
),

app_event AS (
    SELECT
        event_id,
        session_id,
        user_id,
        restaurant_id,
        NULLIF(order_id, '') AS order_id,
        NULLIF(promo_code, '') AS promo_code,
        city,
        device_platform,
        app_version,
        event_name,
        event_timestamp,
        ingested_at,

        -- Extract typed fields from event_properties JSON/struct
        CAST(get_json_object(CAST(event_properties AS STRING), '$.cart_value') AS DOUBLE) AS cart_value,
        CAST(get_json_object(CAST(event_properties AS STRING), '$.item_count') AS INT) AS item_count
    FROM deduped_events
    WHERE event_id IS NOT NULL
    AND session_id IS NOT NULL
)

SELECT 
    *
FROM app_event
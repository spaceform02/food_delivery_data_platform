WITH events AS (
    SELECT
        *
    FROM {{ref('silver__app_event')}}
),

orders AS (
    SELECT
        *
    FROM {{ ref('silver__orders_deduped') }}
),

-- Make seession_id the grain of the table
WITH session_funnel AS (
    SELECT
        session_id,
        MAX(user_id) AS user_id,
        MAX(restaurant_id) AS restaurant_id,
        MAX(order_id) AS order_id,

        -- Session timing and activity volume
        MIN(event_timestamp) AS session_start_ts,
        MAX(event_timestamp) AS session_end_ts,
        COUNT(*) AS total_events,

        -- Peak cart values observed during session
        MAX(cart_value) AS max_cart_value,
        MAX(item_count) AS max_item_count,

        -- Funnel reach flags (1 = step reached, 0 = not reached)
        MAX(CASE WHEN event_name = 'app_opened' THEN 1 ELSE 0 END) AS reached_app_opened,
        MAX(CASE WHEN event_name = 'restaurant_viewed' THEN 1 ELSE 0 END) AS reached_restaurant_viewed,
        MAX(CASE WHEN event_name = 'item_added' THEN 1 ELSE 0 END) AS reached_item_added,
        MAX(CASE WHEN event_name = 'checkout_started' THEN 1 ELSE 0 END) AS reached_checkout_started,
        MAX(CASE WHEN event_name = 'order_placed' THEN 1 ELSE 0 END) AS reached_order_placed,

         -- First timestamp for key funnel steps (for duration calculations)
        MIN(CASE WHEN event_name = 'item_added' THEN event_timestamp END) AS first_item_added_ts,
        MIN(CASE WHEN event_name = 'checkout_started' THEN event_timestamp END) AS first_checkout_started_ts
    FROM events
    GROUP BY session_id
),

app_funnel AS (
    SELECT
    -- Keys
    sf.session_id,
    sf.user_id,
    sf.restaurant_id,
    sf.order_id,

    -- Timestamps & Measures
    sf.session_start_ts,
    sf.session_end_ts,
    ROUND(TIMESTAMPDIFF(SECOND, sf.session_start_ts, sf.session_end_ts) / 60.0, 2) AS session_duration_mins,
    ROUND(TIMESTAMPDIFF(SECOND, sf.first_item_added_ts, sf.first_checkout_started_ts) / 60.0, 2) AS cart_to_checkout_mins,
    sf.total_events,
    sf.max_cart_value,
    sf.max_item_count,

    -- Funnel Flags
    sf.reached_app_opened,
    sf.reached_restaurant_viewed,
    sf.reached_item_added,
    sf.reached_checkout_started,
    CASE
        WHEN sf.reached_order_placed = 1
             OR (o.order_id IS NOT NULL AND o.order_status != 'cancelled') THEN 1
        ELSE 0
    END AS reached_order_placed,

    -- Drop-off Outcome
    CASE
        WHEN sf.reached_order_placed = 1
             OR (o.order_id IS NOT NULL AND o.order_status != 'cancelled') THEN 'converted'
        WHEN sf.reached_checkout_started = 1 THEN 'dropped_at_checkout'
        WHEN sf.reached_item_added = 1 THEN 'dropped_at_cart'
        WHEN sf.reached_restaurant_viewed = 1 THEN 'dropped_at_restaurant_view'
        ELSE 'dropped_at_open'
    END AS funnel_outcome
FROM session_funnel AS sf
LEFT JOIN orders AS o
    ON sf.order_id = o.order_id
)

SELECT
    *
FROM app_funnel
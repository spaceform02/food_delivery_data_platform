-- Deduplicate users to one row per user_id.
-- Keep the most recent record.
-- If signup_at ties, keep the recent updated_at.

WITH deduped_users AS (
    SELECT
        *
    FROM {{ref ('bronze_supabase__users')}}
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY user_id
        ORDER BY signup_at DESC, updated_at DESC) = 1
)

SELECT
    *
FROM deduped_users
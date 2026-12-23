-- Deduplicate courier shift incentives to one shift_id per row.
-- Keep the most recent record.

WITH deduped_couriers AS (
    SELECT
        *
    FROM {{ref ('bronze_gsheets__courier_shifts_incentives')}}
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY shift_id
        ORDER BY shift_start_ts DESC) = 1
)

SELECT
   *
FROM deduped_couriers

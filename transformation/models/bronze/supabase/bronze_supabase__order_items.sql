WITH source_data AS (
    SELECT *
    FROM {{ source('supabase', 'order_items') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(order_item_id AS STRING)) AS order_item_id,

        -- FKs
        TRIM(CAST(order_id AS STRING)) AS order_id,
        

        -- Order Item Facts
        CAST(quantity AS INT) AS quantity,
        CAST(unit_price AS DOUBLE) AS unit_price,
        CAST(line_total AS DOUBLE) AS line_total,

        -- Order Item Dimensions
        TRIM(CAST(item_name AS STRING)) AS item_name,
        TRIM(CAST(item_category AS STRING)) AS item_category,
        CAST(created_at AS TIMESTAMP) AS created_at
    FROM source_data
)



SELECT 
    *
FROM format_data
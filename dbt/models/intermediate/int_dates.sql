WITH DateBounds AS (
    SELECT
        MIN(CAST((ts AT TIME ZONE 'UTC') AT TIME ZONE 'America/New_York' AS DATE)) AS min_date,
        MAX(CAST((ts AT TIME ZONE 'UTC') AT TIME ZONE 'America/New_York' AS DATE)) AS max_date
    FROM {{ ref('int_streams') }}
)

SELECT
    CAST(UNNEST(GENERATE_SERIES(min_date, max_date, INTERVAL 1 DAY)) AS DATE) AS date_day
FROM DateBounds
ORDER BY date_day

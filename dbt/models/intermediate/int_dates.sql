WITH DateBounds AS (
    SELECT
        MIN(CAST((ts AT TIME ZONE 'UTC') AT TIME ZONE 'America/New_York' AS DATE)) AS min_date,
        MAX(CAST((ts AT TIME ZONE 'UTC') AT TIME ZONE 'America/New_York' AS DATE)) AS max_date
    FROM {{ ref('int_streams') }}
),

DateSpine AS (
    SELECT
        CAST(UNNEST(GENERATE_SERIES(min_date, max_date, INTERVAL 1 DAY)) AS DATE) AS date_day
    FROM DateBounds
)

SELECT
    date_day,
    CAST(DATE_TRUNC('week', date_day) AS DATE) AS date_week,
    CAST(DATE_TRUNC('month', date_day) AS DATE) AS date_month,
    CAST(DATE_TRUNC('quarter', date_day) AS DATE) AS date_quarter,
    CAST(DATE_TRUNC('year', date_day) AS DATE) AS date_year
FROM DateSpine
ORDER BY date_day

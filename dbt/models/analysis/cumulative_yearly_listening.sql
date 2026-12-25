WITH streams_local AS (
    SELECT
        CAST((ts AT TIME ZONE 'UTC') AT TIME ZONE 'America/New_York' AS DATE) AS stream_date,
        ms_played
    FROM {{ ref('int_streams') }}
    WHERE ms_played > 30000 -- 30 seconds
),

daily_totals AS (
    SELECT
        EXTRACT(YEAR FROM stream_date)::INT AS stream_year,
        STRFTIME(stream_date, '%m-%d') AS month_day,
        SUM(ms_played) / 1000.0 / 60.0 AS daily_minutes
    FROM streams_local
    GROUP BY ALL
),

bounds AS (
    SELECT
        EXTRACT(YEAR FROM MAX(stream_date))::INT AS max_year,
        STRFTIME(MAX(stream_date), '%m-%d') AS max_month_day
    FROM streams_local
),

years AS (
    SELECT DISTINCT stream_year
    FROM daily_totals
),

dates AS (
    SELECT
        STRFTIME(
            UNNEST(GENERATE_SERIES(DATE '2000-01-01', DATE '2000-12-31', INTERVAL 1 DAY)),
            '%m-%d'
        ) AS month_day
),

spine AS (
    SELECT
        y.stream_year,
        d.month_day
    FROM years AS y
    CROSS JOIN dates AS d
    CROSS JOIN bounds AS b
    WHERE
        -- Stop the latest year at the most recent date in the data
        y.stream_year < b.max_year
        OR d.month_day <= b.max_month_day
),

cumulative AS (
    SELECT
        s.stream_year,
        s.month_day,
        SUM(COALESCE(dt.daily_minutes, 0)) OVER (
            PARTITION BY s.stream_year
            ORDER BY s.month_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_minutes
    FROM spine AS s
    LEFT JOIN daily_totals AS dt
        ON s.stream_year = dt.stream_year
        AND s.month_day = dt.month_day
)

PIVOT cumulative
ON stream_year
USING MAX(cumulative_minutes)
GROUP BY month_day
ORDER BY month_day
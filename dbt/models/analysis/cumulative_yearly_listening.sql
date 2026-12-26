WITH StreamsLocal AS (
    SELECT
        CAST((ts AT TIME ZONE 'UTC') AT TIME ZONE 'America/New_York' AS DATE) AS stream_date,
        ms_played
    FROM {{ ref('int_streams') }}
    WHERE ms_played > 30000 -- 30 seconds
),

DailyTotals AS (
    SELECT
        EXTRACT(YEAR FROM stream_date)::INT AS stream_year,
        STRFTIME(stream_date, '%m-%d') AS month_day,
        SUM(ms_played) / 1000.0 / 60.0 AS daily_minutes
    FROM StreamsLocal
    GROUP BY ALL
),

Bounds AS (
    SELECT
        EXTRACT(YEAR FROM MAX(stream_date))::INT AS max_year,
        STRFTIME(MAX(stream_date), '%m-%d') AS max_month_day
    FROM StreamsLocal
),

Years AS (
    SELECT DISTINCT stream_year
    FROM DailyTotals
),

Dates AS (
    SELECT
        STRFTIME(
            UNNEST(GENERATE_SERIES(DATE '2000-01-01', DATE '2000-12-31', INTERVAL 1 DAY)),
            '%m-%d'
        ) AS month_day
),

Spine AS (
    SELECT
        y.stream_year,
        d.month_day
    FROM Years AS y
    CROSS JOIN Dates AS d
    CROSS JOIN Bounds AS b
    WHERE
        -- Stop the latest year at the most recent date in the data
        y.stream_year < b.max_year
        OR d.month_day <= b.max_month_day
),

Cumulative AS (
    SELECT
        s.stream_year,
        s.month_day,
        SUM(COALESCE(dt.daily_minutes, 0)) OVER (
            PARTITION BY s.stream_year
            ORDER BY s.month_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_minutes
    FROM Spine AS s
    LEFT JOIN DailyTotals AS dt
        ON s.stream_year = dt.stream_year
        AND s.month_day = dt.month_day
)

PIVOT Cumulative
ON stream_year
USING MAX(cumulative_minutes)
GROUP BY month_day
ORDER BY month_day
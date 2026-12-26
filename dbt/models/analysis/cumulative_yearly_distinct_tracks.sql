WITH StreamsLocal AS (
    SELECT
        CAST((ts AT TIME ZONE 'UTC') AT TIME ZONE 'America/New_York' AS DATE)
            AS stream_date,
        spotify_track_uri
    FROM {{ ref('int_streams') }}
    WHERE
        ms_played > 30000 -- 30 seconds
        AND spotify_track_uri IS NOT NULL
),

FirstPlaysPerYear AS (
    SELECT
        EXTRACT(YEAR FROM stream_date)::INT AS stream_year,
        spotify_track_uri,
        MIN(stream_date) AS first_stream_date
    FROM StreamsLocal
    GROUP BY ALL
),

DailyNewTracks AS (
    SELECT
        stream_year,
        STRFTIME(first_stream_date, '%m-%d') AS month_day,
        COUNT(*) AS new_track_count
    FROM FirstPlaysPerYear
    GROUP BY ALL
),

Bounds AS (
    SELECT
        EXTRACT(YEAR FROM MAX(stream_date))::INT AS max_year,
        STRFTIME(MAX(stream_date), '%m-%d') AS max_month_day
    FROM StreamsLocal
),

years AS (
    SELECT DISTINCT stream_year
    FROM DailyNewTracks
),

Dates AS (
    SELECT
        STRFTIME(
            UNNEST(
                GENERATE_SERIES(
                    DATE '2000-01-01', DATE '2000-12-31', INTERVAL 1 DAY
                )
            ),
            '%m-%d'
        ) AS month_day
),

Spine AS (
    SELECT
        y.stream_year,
        d.month_day
    FROM years AS y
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
        SUM(COALESCE(dnt.new_track_count, 0)) OVER (
            PARTITION BY s.stream_year
            ORDER BY s.month_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_distinct_tracks
    FROM Spine AS s
    LEFT JOIN DailyNewTracks AS dnt
        ON
            s.stream_year = dnt.stream_year
            AND s.month_day = dnt.month_day
)

PIVOT Cumulative
ON stream_year
USING MAX(cumulative_distinct_tracks)
GROUP BY month_day
ORDER BY month_day

WITH StreamsLocal AS (
    SELECT
        CAST((ts AT TIME ZONE 'UTC') AT TIME ZONE 'America/New_York' AS DATE) AS stream_date,
        ms_played,
        spotify_track_uri
    FROM {{ ref('int_streams') }}
    WHERE ms_played > 30000 -- 30 seconds
),

DailyTotals AS (
    SELECT
        stream_date,
        COUNT(*) AS daily_streams,
        SUM(ms_played) / 1000.0 / 60.0 AS daily_minutes,
        COUNT(DISTINCT spotify_track_uri) AS daily_distinct_tracks
    FROM StreamsLocal
    GROUP BY ALL
),

FirstPlaysPerYear AS (
    SELECT
        EXTRACT(YEAR FROM stream_date)::INT AS stream_year,
        spotify_track_uri,
        MIN(stream_date) AS first_stream_date
    FROM StreamsLocal
    WHERE spotify_track_uri IS NOT NULL
    GROUP BY ALL
),

DailyNewTracks AS (
    SELECT
        first_stream_date AS stream_date,
        COUNT(*) AS daily_new_ytd_tracks
    FROM FirstPlaysPerYear
    GROUP BY ALL
),

DailyCumulative AS (
    SELECT
        d.date_day,
        d.date_week,
        d.date_month,
        d.date_quarter,
        d.date_year,
        COALESCE(dt.daily_streams, 0) AS daily_streams,
        SUM(COALESCE(dt.daily_streams, 0)) OVER (
            PARTITION BY d.date_year
            ORDER BY d.date_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS ytd_streams,
        COALESCE(dt.daily_minutes, 0.0) AS daily_minutes,
        SUM(COALESCE(dt.daily_minutes, 0.0)) OVER (
            PARTITION BY d.date_year
            ORDER BY d.date_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS ytd_minutes,
        COALESCE(dt.daily_distinct_tracks, 0) AS daily_distinct_tracks,
        COALESCE(dnt.daily_new_ytd_tracks, 0) AS daily_new_ytd_tracks,
        SUM(COALESCE(dnt.daily_new_ytd_tracks, 0)) OVER (
            PARTITION BY d.date_year
            ORDER BY d.date_day
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS ytd_distinct_tracks
    FROM {{ ref('int_dates') }} AS d
    LEFT JOIN DailyTotals AS dt
        ON d.date_day = dt.stream_date
    LEFT JOIN DailyNewTracks AS dnt
        ON d.date_day = dnt.stream_date
)

SELECT
    curr.date_day,
    curr.date_week,
    curr.date_month,
    curr.date_quarter,
    curr.date_year,

    -- Current day & YTD metrics
    curr.daily_streams,
    curr.ytd_streams,
    curr.daily_minutes,
    curr.ytd_minutes,
    curr.daily_distinct_tracks,
    curr.daily_new_ytd_tracks,
    curr.ytd_distinct_tracks,

    -- Previous day comparisons
    prev_day.daily_streams AS prev_day_streams,
    prev_day.daily_minutes AS prev_day_minutes,
    prev_day.daily_distinct_tracks AS prev_day_distinct_tracks,

    -- Previous week comparisons (same day of week, 7 days prior)
    prev_week.daily_streams AS prev_week_streams,
    prev_week.daily_minutes AS prev_week_minutes,
    prev_week.daily_distinct_tracks AS prev_week_distinct_tracks,

    -- Previous month comparisons
    prev_month.daily_streams AS prev_month_streams,
    prev_month.ytd_streams AS prev_month_ytd_streams,
    prev_month.daily_minutes AS prev_month_minutes,
    prev_month.ytd_minutes AS prev_month_ytd_minutes,
    prev_month.daily_distinct_tracks AS prev_month_distinct_tracks,
    prev_month.ytd_distinct_tracks AS prev_month_ytd_distinct_tracks,

    -- Previous year comparisons
    -- On Feb 29, prior-year daily metrics are NULL (no Feb 29 in prior year, avoiding double-counting Feb 28),
    -- while prior-year YTD carries forward from Feb 28 so cumulative curves remain continuous.
    CASE
        WHEN STRFTIME(curr.date_day, '%m-%d') = '02-29' THEN NULL
        ELSE prev_year.daily_streams
    END AS prev_year_streams,
    prev_year.ytd_streams AS prev_year_ytd_streams,
    CASE
        WHEN STRFTIME(curr.date_day, '%m-%d') = '02-29' THEN NULL
        ELSE prev_year.daily_minutes
    END AS prev_year_minutes,
    prev_year.ytd_minutes AS prev_year_ytd_minutes,
    CASE
        WHEN STRFTIME(curr.date_day, '%m-%d') = '02-29' THEN NULL
        ELSE prev_year.daily_distinct_tracks
    END AS prev_year_distinct_tracks,
    prev_year.ytd_distinct_tracks AS prev_year_ytd_distinct_tracks
FROM DailyCumulative AS curr
LEFT JOIN DailyCumulative AS prev_day
    ON CAST(curr.date_day - INTERVAL 1 DAY AS DATE) = prev_day.date_day
LEFT JOIN DailyCumulative AS prev_week
    ON CAST(curr.date_day - INTERVAL 7 DAY AS DATE) = prev_week.date_day
LEFT JOIN DailyCumulative AS prev_month
    ON CAST(curr.date_day - INTERVAL 1 MONTH AS DATE) = prev_month.date_day
LEFT JOIN DailyCumulative AS prev_year
    ON CAST(curr.date_day - INTERVAL 1 YEAR AS DATE) = prev_year.date_day
ORDER BY curr.date_day

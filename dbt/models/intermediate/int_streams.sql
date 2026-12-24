WITH AudioStreams AS (
    SELECT
        *,
        'audio' AS stream_type
    FROM {{ ref('stg_audio_streams') }}
),

VideoStreams AS (
    SELECT
        *,
        'video' AS stream_type
    FROM {{ ref('stg_video_streams') }}
),

CombinedStreams AS (
    SELECT * FROM AudioStreams
    UNION ALL
    SELECT * FROM VideoStreams
)

SELECT
    * REPLACE (
        {{ map_stream_reason('reason_start') }} AS reason_start,
        {{ map_stream_reason('reason_end') }} AS reason_end
    )
FROM CombinedStreams

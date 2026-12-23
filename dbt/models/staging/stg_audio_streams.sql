SELECT *
FROM
    READ_JSON_AUTO(
        '../data/raw/Streaming_History_Audio_*.json',
        union_by_name = true
    )

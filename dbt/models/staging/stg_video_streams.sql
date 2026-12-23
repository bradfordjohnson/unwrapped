SELECT *
FROM
    READ_JSON_AUTO(
        '../data/raw/Streaming_History_Video_*.json',
        union_by_name = true
    )

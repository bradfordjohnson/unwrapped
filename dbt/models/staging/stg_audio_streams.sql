SELECT
    * REPLACE (
        CAST(master_metadata_track_name AS VARCHAR) AS master_metadata_track_name,
        CAST(master_metadata_album_artist_name AS VARCHAR) AS master_metadata_album_artist_name,
        CAST(master_metadata_album_album_name AS VARCHAR) AS master_metadata_album_album_name,
        CAST(spotify_track_uri AS VARCHAR) AS spotify_track_uri,
        CAST(episode_name AS VARCHAR) AS episode_name,
        CAST(episode_show_name AS VARCHAR) AS episode_show_name,
        CAST(spotify_episode_uri AS VARCHAR) AS spotify_episode_uri,
        CAST(audiobook_title AS VARCHAR) AS audiobook_title,
        CAST(audiobook_uri AS VARCHAR) AS audiobook_uri,
        CAST(audiobook_chapter_uri AS VARCHAR) AS audiobook_chapter_uri,
        CAST(audiobook_chapter_title AS VARCHAR) AS audiobook_chapter_title
    )
FROM
    READ_JSON_AUTO(
        '../data/raw/Streaming_History_Audio_*.json',
        union_by_name = true
    )

WITH RawMedia AS (
    SELECT
        master_metadata_track_name,
        master_metadata_album_artist_name,
        master_metadata_album_album_name,
        spotify_track_uri,
        episode_name,
        episode_show_name,
        spotify_episode_uri,
        audiobook_title,
        audiobook_uri,
        audiobook_chapter_uri,
        audiobook_chapter_title
    FROM {{ ref('int_streams') }}
    GROUP BY ALL
)

SELECT
    *,
    CASE
        WHEN spotify_track_uri IS NOT NULL THEN 'track'
        WHEN spotify_episode_uri IS NOT NULL THEN 'episode'
        WHEN audiobook_chapter_uri IS NOT NULL OR audiobook_uri IS NOT NULL THEN 'audiobook'
        ELSE 'unknown'
    END AS content_type,
    -- Single unified fingerprint across tracks, episodes, and audiobooks
    {{ obscure_uuid("COALESCE(spotify_track_uri, spotify_episode_uri, audiobook_chapter_uri, audiobook_uri)") }} AS obscured_content_id,
    -- Track / Album / Artist level fingerprints
    {{ obscure_uuid("spotify_track_uri") }} AS obscured_track_id,
    {{ obscure_uuid("NULLIF(CONCAT_WS('|', master_metadata_album_artist_name, master_metadata_album_album_name), '')") }} AS obscured_album_id,
    {{ obscure_uuid("master_metadata_album_artist_name") }} AS obscured_artist_id,
    -- Episode / Show level fingerprints
    {{ obscure_uuid("spotify_episode_uri") }} AS obscured_episode_id,
    {{ obscure_uuid("episode_show_name") }} AS obscured_show_id,
    -- Audiobook level fingerprints
    {{ obscure_uuid("audiobook_uri") }} AS obscured_audiobook_id,
    {{ obscure_uuid("audiobook_chapter_uri") }} AS obscured_audiobook_chapter_id
FROM RawMedia

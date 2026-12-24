SELECT
    int_streams.* EXCLUDE (
        ip_addr,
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
    ),
    ip_mappings.obscured_ip_address,
    ip_mappings.is_ipv4,
    ip_mappings.is_ipv6,
    media_mappings.content_type,
    media_mappings.obscured_content_id,
    media_mappings.obscured_track_id,
    media_mappings.obscured_album_id,
    media_mappings.obscured_artist_id,
    media_mappings.obscured_episode_id,
    media_mappings.obscured_show_id,
    media_mappings.obscured_audiobook_id,
    media_mappings.obscured_audiobook_chapter_id
FROM {{ ref('int_streams') }} AS int_streams
LEFT JOIN {{ ref('int_ip_address_mappings') }} AS ip_mappings
    ON int_streams.ip_addr = ip_mappings.ip_addr
LEFT JOIN {{ ref('int_media_mappings') }} AS media_mappings
    ON int_streams.spotify_track_uri IS NOT DISTINCT FROM media_mappings.spotify_track_uri
    AND int_streams.spotify_episode_uri IS NOT DISTINCT FROM media_mappings.spotify_episode_uri
    AND int_streams.audiobook_chapter_uri IS NOT DISTINCT FROM media_mappings.audiobook_chapter_uri
    AND int_streams.audiobook_uri IS NOT DISTINCT FROM media_mappings.audiobook_uri

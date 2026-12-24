{% macro map_stream_reason(column_name) -%}
    CASE {{ column_name }}
        WHEN 'appload' THEN 'APP_LOAD'
        WHEN 'clickrow' THEN 'CLICK_ROW'
        WHEN 'playbtn' THEN 'PLAY_BUTTON'
        WHEN 'trackdone' THEN 'TRACK_DONE'
        WHEN 'switched-to-video' THEN 'SWITCHED_TO_VIDEO'
        WHEN 'switched-to-audio' THEN 'SWITCHED_TO_AUDIO'
        WHEN 'endplay' THEN 'END_PLAY'
        WHEN 'fwdbtn' THEN 'FORWARD_BUTTON'
        WHEN 'backbtn' THEN 'BACK_BUTTON'
        WHEN 'trackerror' THEN 'TRACK_ERROR'
        WHEN 'remote' THEN 'REMOTE'
        WHEN 'logout' THEN 'LOGOUT'
        WHEN 'unexpected-exit-while-paused' THEN 'UNEXPECTED_EXIT_WHILE_PAUSED'
        WHEN 'unexpected-exit' THEN 'UNEXPECTED_EXIT'
        WHEN 'unknown' THEN 'UNKNOWN'
        WHEN NULL THEN NULL
        ELSE 'UNKNOWN'
    END
{%- endmacro %}

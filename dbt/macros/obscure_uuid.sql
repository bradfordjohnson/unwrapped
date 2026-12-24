{% macro obscure_uuid(expr) -%}
    CASE
        WHEN ({{ expr }}) IS NULL THEN NULL
        ELSE CAST(
            SUBSTR(SHA256((SELECT salt_value FROM {{ ref('salt') }}) || CAST({{ expr }} AS VARCHAR)), 1, 8) || '-' ||
            SUBSTR(SHA256((SELECT salt_value FROM {{ ref('salt') }}) || CAST({{ expr }} AS VARCHAR)), 9, 4) || '-' ||
            SUBSTR(SHA256((SELECT salt_value FROM {{ ref('salt') }}) || CAST({{ expr }} AS VARCHAR)), 13, 4) || '-' ||
            SUBSTR(SHA256((SELECT salt_value FROM {{ ref('salt') }}) || CAST({{ expr }} AS VARCHAR)), 17, 4) || '-' ||
            SUBSTR(SHA256((SELECT salt_value FROM {{ ref('salt') }}) || CAST({{ expr }} AS VARCHAR)), 21, 12)
            AS UUID
        )
    END
{%- endmacro %}

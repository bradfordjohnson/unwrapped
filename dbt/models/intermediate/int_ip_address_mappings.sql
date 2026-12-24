WITH RawIpAddresses AS (
    SELECT ip_addr
    FROM {{ ref('int_streams') }}
    WHERE ip_addr IS NOT NULL
    GROUP BY ALL
)

SELECT
    ip_addr,
    {{ obscure_uuid('ip_addr') }} AS obscured_ip_address,
    REGEXP_MATCHES(ip_addr, '^(\d{1,3}\.){3}\d{1,3}$') AS is_ipv4,
    CONTAINS(ip_addr, ':') AS is_ipv6
FROM RawIpAddresses

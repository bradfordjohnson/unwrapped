# Unwrapped

## Purpose

This repository analyzes personal Spotify Extended Streaming History data. Use this project to:

- Analyze raw Spotify streaming records in DuckDB with dbt.
- Compare raw streaming data against yearly Spotify Wrapped results.
- Replicate Spotify Wrapped logic and test metric rules.
- Find new listening insights beyond Spotify Wrapped.
- Prepare a clean data model for future Spotify API data.

## Data Flow

The dbt pipeline transforms raw JSON files into an anonymized DuckDB table.

1. **Raw Files (`data/raw/`)**
   - Put `Streaming_History_Audio_*.json` and `Streaming_History_Video_*.json` in `data/raw/`.

2. **Staging Views (`dbt/models/staging/`)**
   - `stg_audio_streams` reads all audio JSON files with `READ_JSON_AUTO`.
   - `stg_video_streams` reads all video JSON files with `READ_JSON_AUTO`.
   - Both views cast all 11 media and URI columns to `VARCHAR`. This prevents type errors when a column is all `NULL` in one file set.

3. **Intermediate Views (`dbt/models/intermediate/`)**
   - `int_streams` combines audio and video streams with `UNION ALL` and adds `stream_type` (`audio` or `video`). It also converts `reason_start` and `reason_end` to clear `UPPER_CASE_WITH_UNDERSCORE` values with the `map_stream_reason` macro.
   - `int_ip_address_mappings` maps each distinct `ip_addr` to a salted `UUID` (`obscured_ip_address`) with the `obscure_uuid` macro. It also adds `is_ipv4` and `is_ipv6` flags.
   - `int_media_mappings` maps distinct track, episode, and audiobook metadata to `content_type` (`track`, `episode`, `audiobook`, or `unknown`) and salted `UUID` values (`obscured_content_id`, track/album/artist IDs, episode/show IDs, and audiobook IDs).
   - `int_dates` scaffolds a daily date spine from the earliest to latest local stream date (`America/New_York`) with week, month, quarter, and year start dates.

4. **Mart Table (`dbt/models/marts/`)**
   - `streams` materializes as a DuckDB table.
   - It joins `int_streams` with `int_ip_address_mappings` and `int_media_mappings`.
   - It removes raw `ip_addr` and raw media columns and keeps the obscured `UUID` columns.

5. **Analysis Models (`dbt/models/analysis/`)**
   - `daily_metrics_comparison` aggregates daily and year-to-date streams, listening minutes, and distinct tracks (for streams with `ms_played > 30000` in `America/New_York` time), joined with previous day, week, month, and year comparisons.

6. **Visualizations (`viz/`)**
   - `viz/unwrapped.qmd` is an interactive Quarto + Observable JS report powered by aggregated daily metrics in `viz/daily_metrics_comparison.csv`, exploring yearly listening pace past the mid-November Wrapped cutoff, daily activity heatmaps, and discovery vs. replay.

## Repository Structure

- `data/raw/` — Raw Spotify JSON files (local only; ignored by Git).
- `data/unwrapped.duckdb` — Local DuckDB database file (ignored by Git).
- `dbt/models/staging/` — Staging views that read raw JSON files.
- `dbt/models/intermediate/` — Combined streams and anonymization mapping views.
- `dbt/models/marts/` — Final anonymized `streams` table.
- `dbt/models/analysis/` — Analysis models such as `daily_metrics_comparison.sql` (local ad-hoc song queries are ignored by Git).
- `dbt/macros/` — Reusable dbt macros (`obscure_uuid`, `map_stream_reason`).
- `dbt/seeds/salt.csv` — Local salt value for `SHA256` hashing (ignored by Git).
- `viz/` — Quarto visualization (`unwrapped.qmd`) and aggregated daily metrics export (`daily_metrics_comparison.csv`).

## Assumptions

- **Spotify Export Format**: Raw files match the Spotify Extended Streaming History JSON schema.
- **Mutually Exclusive Media Fields**: Track fields (`master_metadata_*`, `spotify_track_uri`) and episode fields (`episode_*`, `spotify_episode_uri`) do not appear in the same row.
- **Future Audiobook Support**: Current exports can contain no audiobook rows. The pipeline keeps audiobook columns and mappings for future data.
- **Single Salt Value**: `dbt/seeds/salt.csv` contains one `salt_value` row. If you change the salt, all obscured `UUID` values change.
- **Local Privacy**: Raw data, DuckDB files, `salt.csv`, and ad-hoc song queries stay local via `.gitignore`. Only daily aggregated counts (`viz/daily_metrics_comparison.csv`) are committed for visualization.
- **Wrapped Logic Differences**: Yearly Spotify Wrapped numbers depend on date windows, time zones, and play duration rules (for example, `ms_played > 30000`). Analysis queries test these assumptions against raw data.

## Setup and Usage

1. Put your downloaded Spotify JSON files in `data/raw/`.

2. Make `dbt/seeds/salt.csv` once with one random hex salt value:

```bash
{
  echo "salt_value"
  openssl rand -hex 32
} > dbt/seeds/salt.csv
```

3. Go to the `dbt/` directory:

```bash
cd dbt
```

4. Seed `salt.csv`, build all models, and run all data tests:

```bash
dbt build
```

5. *(Optional)* Preview the interactive Quarto report from the repo root:

```bash
quarto preview viz/unwrapped.qmd
```

## Future Work

- Replicate yearly Spotify Wrapped metrics and compare them with official results.
- Add more analysis models for listening habits, skips, and session patterns.
- Connect Spotify Web API data (for example, artist genres, track lengths, or audio features) to enrich `streams`.

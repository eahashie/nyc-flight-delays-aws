-- 01_create_tables.sql
-- Run each statement on its own in the Athena query editor (us-east-2).

-- 1. A database to hold the table
CREATE DATABASE IF NOT EXISTS nyc_flights;

-- 2. A table that points at the Parquet files in S3.
--    No data is copied: Athena reads the files where they sit.
CREATE EXTERNAL TABLE IF NOT EXISTS nyc_flights.flights_weather (
  tailnum         STRING,
  carrier         STRING,
  origin          STRING,
  year            INT,
  day             INT,
  hour            INT,
  dep_time        INT,
  sched_dep_time  INT,
  dep_delay       INT,
  arr_time        INT,
  sched_arr_time  INT,
  arr_delay       INT,
  flight          INT,
  dest            STRING,
  air_time        INT,
  distance        INT,
  minute          INT,
  is_cancelled    BOOLEAN,
  temp_f          DOUBLE,
  wind_mph        DOUBLE,
  gust_mph        DOUBLE,
  precip_in       DOUBLE,
  visibility_mi   DOUBLE,
  weather_flag    STRING,
  airline_name    STRING,
  plane_year      INT,
  seats           INT
)
PARTITIONED BY (month INT)
STORED AS PARQUET
LOCATION 's3://eunice-nyc-flights-2023/processed/';

-- 3. Tell Athena about the month=1 ... month=12 folders
MSCK REPAIR TABLE nyc_flights.flights_weather;

-- 4. Check: should return 435352
SELECT COUNT(*) AS total_flights
FROM nyc_flights.flights_weather;

-- 5. Check: rows per weather flag (bad 59977, clear 357042, unknown 18333)
SELECT weather_flag, COUNT(*) AS flights
FROM nyc_flights.flights_weather
GROUP BY weather_flag
ORDER BY weather_flag;

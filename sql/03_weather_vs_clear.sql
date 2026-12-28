-- 03_weather_vs_clear.sql
-- How much worse are delays in bad weather? Unknown-weather hours left out.

-- A. Overall
SELECT
  weather_flag,
  COUNT(*)                                                     AS flights,
  ROUND(AVG(dep_delay), 1)                                     AS avg_dep_delay_min,
  approx_percentile(dep_delay, 0.5)                            AS median_dep_delay_min,
  ROUND(100.0 * AVG(CASE WHEN dep_delay >= 15 THEN 1 ELSE 0 END), 1) AS pct_late_15min
FROM nyc_flights.flights_weather
WHERE NOT is_cancelled
  AND weather_flag IN ('clear', 'bad')
GROUP BY weather_flag;

-- B. By airline: clear-weather delay is what the airline owns,
--    the extra in bad weather is the weather's share
SELECT
  airline_name,
  ROUND(AVG(CASE WHEN weather_flag = 'clear' THEN dep_delay END), 1) AS clear_avg_delay,
  ROUND(AVG(CASE WHEN weather_flag = 'bad'   THEN dep_delay END), 1) AS bad_avg_delay,
  ROUND(AVG(CASE WHEN weather_flag = 'bad'   THEN dep_delay END)
      - AVG(CASE WHEN weather_flag = 'clear' THEN dep_delay END), 1) AS weather_extra_min
FROM nyc_flights.flights_weather
WHERE NOT is_cancelled
GROUP BY airline_name
HAVING COUNT(*) >= 1000
ORDER BY clear_avg_delay DESC;

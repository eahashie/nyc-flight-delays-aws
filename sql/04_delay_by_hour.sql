-- 04_delay_by_hour.sql
-- When in the day do delays build up? Split by weather.
SELECT
  hour AS sched_dep_hour,
  weather_flag,
  COUNT(*)                                                     AS flights,
  ROUND(AVG(dep_delay), 1)                                     AS avg_dep_delay_min,
  ROUND(100.0 * AVG(CASE WHEN dep_delay >= 15 THEN 1 ELSE 0 END), 1) AS pct_late_15min
FROM nyc_flights.flights_weather
WHERE NOT is_cancelled
  AND weather_flag IN ('clear', 'bad')
GROUP BY hour, weather_flag
ORDER BY hour, weather_flag;

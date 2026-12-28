-- 05_delay_by_airport.sql
-- JFK vs LaGuardia vs Newark, in clear and bad weather.
SELECT
  origin,
  weather_flag,
  COUNT(*)                                                     AS flights,
  ROUND(AVG(dep_delay), 1)                                     AS avg_dep_delay_min,
  ROUND(100.0 * AVG(CASE WHEN dep_delay >= 15 THEN 1 ELSE 0 END), 1) AS pct_late_15min
FROM nyc_flights.flights_weather
WHERE NOT is_cancelled
  AND weather_flag IN ('clear', 'bad')
GROUP BY origin, weather_flag
ORDER BY origin, weather_flag;

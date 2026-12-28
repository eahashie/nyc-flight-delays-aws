-- 02_delay_by_airline.sql
-- Which airlines run late? Cancelled flights are counted on their own.
SELECT
  airline_name,
  COUNT(*)                                                     AS flights,
  ROUND(100.0 * AVG(CASE WHEN is_cancelled THEN 1 ELSE 0 END), 1) AS pct_cancelled,
  ROUND(AVG(dep_delay), 1)                                     AS avg_dep_delay_min,
  approx_percentile(dep_delay, 0.5)                            AS median_dep_delay_min,
  ROUND(100.0 * AVG(CASE WHEN dep_delay >= 15 THEN 1 ELSE 0 END), 1) AS pct_late_15min
FROM nyc_flights.flights_weather
GROUP BY airline_name
HAVING COUNT(*) >= 1000          -- skip airlines with only a handful of flights
ORDER BY avg_dep_delay_min DESC;

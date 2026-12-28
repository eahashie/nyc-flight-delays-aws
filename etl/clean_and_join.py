"""
Clean the raw nycflights23 CSVs and join each flight to the weather
at its origin airport in its scheduled departure hour.

Input:  a folder with flights.csv, weather.csv, planes.csv, airlines.csv
Output: a Parquet table, one folder per month, ready for Athena

Run:  python etl/clean_and_join.py data/raw data/processed
"""

import sys
from pyspark.sql import SparkSession, functions as F

RAW = sys.argv[1] if len(sys.argv) > 1 else "data/raw"
OUT = sys.argv[2] if len(sys.argv) > 2 else "data/processed"

# Bad weather rules (written in the README too)
LOW_VISIBILITY_MILES = 3
HIGH_WIND_MPH = 25

spark = SparkSession.builder.appName("nyc-flight-delays").getOrCreate()


def read(name):
    # R's write.csv writes missing values as NA
    return spark.read.csv(f"{RAW}/{name}.csv", header=True,
                          inferSchema=True, nullValue="NA")


flights = read("flights")
weather = read("weather")
planes = read("planes")
airlines = read("airlines")

# Flights: flag cancellations (no actual departure time)
flights = (flights
           .withColumn("is_cancelled", F.col("dep_time").isNull())
           .drop("time_hour"))  # midnight values lost their time in the CSV

# Weather: one row per airport per hour. Join on the hour columns,
# not time_hour, and average any duplicate readings.
key = ["origin", "year", "month", "day", "hour"]
weather = (weather
           .groupBy(key)
           .agg(F.avg("temp").alias("temp_f"),
                F.avg("wind_speed").alias("wind_mph"),
                F.avg("wind_gust").alias("gust_mph"),
                F.avg("precip").alias("precip_in"),
                F.avg("visib").alias("visibility_mi")))

# Clear / bad / unknown. Unknown = wind or visibility missing.
weather = weather.withColumn(
    "weather_flag",
    F.when(F.col("wind_mph").isNull() | F.col("visibility_mi").isNull(), "unknown")
     .when((F.col("visibility_mi") < LOW_VISIBILITY_MILES)
           | (F.col("wind_mph") >= HIGH_WIND_MPH)
           | (F.col("precip_in") > 0), "bad")
     .otherwise("clear"))

# Planes and airlines: keep only what the analysis needs
planes = planes.select("tailnum", F.col("year").alias("plane_year"), "seats")
airlines = airlines.withColumnRenamed("name", "airline_name")

joined = (flights
          .join(weather, on=key, how="left")
          .join(airlines, on="carrier", how="left")
          .join(planes, on="tailnum", how="left")
          .withColumn("weather_flag", F.coalesce("weather_flag", F.lit("unknown"))))

(joined.write
       .mode("overwrite")
       .partitionBy("month")
       .parquet(OUT))

# Quick check printed at the end of the run
print("rows written:", joined.count())
joined.groupBy("weather_flag").count().orderBy("weather_flag").show()

spark.stop()

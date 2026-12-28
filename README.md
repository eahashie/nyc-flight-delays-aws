# NYC flight delays: weather or the airline?

When a flight out of New York leaves late, how much of that is the weather, and how much is something the airline controls?

I used public data on every flight out of JFK, LaGuardia and Newark in 2023 (435,352 flights), matched each one to the weather at its airport that hour, and analyzed it on AWS.

## What I found

![Delay by airline, clear vs. bad weather](figures/fig1_airline_clear_vs_weather.png)

- The airline matters more than the weather. On clear days, average delays range from 2 minutes (Republic) to 34 minutes (Frontier). Bad weather adds 6 to 17 minutes on top of that.
- Delays build up during the day. In clear weather, 6am flights leave about 3 minutes late on average, and evening flights about 20. Bad weather roughly doubles the evening number.
- LaGuardia has the shortest delays in clear weather (9 minutes vs. 14 at JFK and Newark), but in bad weather all three airports are around 22.
- The regression backs this up. Hour, month, airport and airline explain about 3x more of the variation in delays than weather does (adjusted R² of 0.052 vs. 0.017). Adding weather on top barely changes it (0.055).

So for an airline, because weather is not within their control, the delays it can do something about are mostly in its own operations and evening schedule.

![Delay by hour](figures/fig2_delay_by_hour.png)

![Delay by airport](figures/fig3_delay_by_airport.png)

## How it works

![Architecture](figures/architecture.png)

1. **Raw data to S3.** I exported the nycflights23 tables (flights, weather, planes, airlines) to CSV and uploaded them to a private S3 bucket.
2. **Clean and join with PySpark** (`etl/clean_and_join.py`). Flags cancelled flights, matches each flight to that hour's weather at its airport, labels the weather as clear, bad or unknown, and writes Parquet files split by month. I ran this in Google Colab to keep it free. On a real team I'd run the same script on AWS Glue or EMR.
3. **Parquet back to S3**, in a `processed/` folder.
4. **Query with Athena** (`sql/`). An external table sits on top of the Parquet files, and I wrote SQL to compare delays by airline, hour, airport and weather.
5. **Analyze in Python** (`notebooks/analysis.ipynb`). Three regressions and the charts above.

I checked the row count at each step. Athena first came back about 19,000 rows short, which led me to a July file that hadn't uploaded.

**How I defined bad weather:** visibility under 3 miles, wind 25 mph or more, or any rain or snow in that hour. Hours missing wind or visibility data are labeled unknown and left out of the comparisons.

## Tools

AWS S3, Amazon Athena, PySpark, SQL, Python (pandas, statsmodels, matplotlib), Jupyter

## Repo layout

```
etl/          PySpark cleaning and join script
sql/          Athena table setup and analysis queries
results/      Query output from Athena (CSV)
notebooks/    Regressions and charts
figures/      Charts and architecture diagram
```

## How to run it

1. Get the nycflights23 data (CRAN package `nycflights23`) and export the tables to CSV in `data/raw/`.
2. `pip install -r requirements.txt`
3. `python etl/clean_and_join.py data/raw data/processed`
4. Upload `data/processed/` to S3 and run the files in `sql/` in Athena, in order. Update the S3 path in `01_create_tables.sql` to your bucket. Athena runs one statement at a time.
5. Save the query results to `results/` and run `notebooks/analysis.ipynb`.

## Limitations

- Most of the delay isn't explained by weather or schedule. The models' R² is low, which makes sense since a lot of delay comes from things this data doesn't have, like late incoming planes, crew issues and air traffic control.
- Frontier only had about 1,300 flights, so its number is less reliable than the bigger airlines'.
- Weather is measured hourly at the airport, so a storm that hits mid-hour or somewhere along the route won't show up.

## Credits

Data: [nycflights23](https://cran.r-project.org/package=nycflights23) (CC0).

Built on skills from my Georgetown MSBA programming course, using public data. I used Claude as a coding assistant.

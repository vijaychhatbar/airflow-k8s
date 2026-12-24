"""A small, independent program. It knows nothing about Airflow."""
import platform
import sys

import duckdb

orders = int(sys.argv[1])

print(f"Python {platform.python_version()}, DuckDB {duckdb.__version__}")
print(f"Creating a report for {orders} orders")

report = duckdb.sql(f"""
    SELECT 'store ' || (i % 3 + 1) AS store,
           count(*) AS orders,
           sum(i % 50) AS revenue
    FROM range({orders}) AS t(i)
    GROUP BY store
    ORDER BY store
""").fetchall()

for store, count, revenue in report:
    print(f"{store}: {count} orders, {revenue} EUR")

print("Report finished")

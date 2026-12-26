"""Always fails. Run it to check that failure messages reach Slack."""

from datetime import datetime, timedelta

from airflow.sdk import dag, task


@dag(
    dag_id="fail_demo",
    schedule=None,
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["lab"],
)
def fail_demo():
    @task(retries=1, retry_delay=timedelta(seconds=30))
    def break_on_purpose():
        raise ValueError("This task fails on purpose")

    break_on_purpose()

    @task(retries=0)
    def use_too_much_memory():
        print(len(b"x" * (3 * 1024**3)))

    use_too_much_memory()


fail_demo()

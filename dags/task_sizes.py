import time
from datetime import datetime

from airflow.sdk import dag, task
from pod_sizes import LARGE


@dag(
    dag_id="task_sizes",
    schedule=None,
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["lab"],
)
def task_sizes():
    @task
    def normal_task():
        time.sleep(60)

    @task(executor_config=LARGE)
    def big_task():
        time.sleep(60)

    normal_task()
    big_task()


task_sizes()

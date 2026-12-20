import socket
import time
from datetime import datetime

from airflow.sdk import dag, task


@dag(
    dag_id="hello_k8s",
    schedule=None,
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["lab"],
)
def hello_k8s():
    @task
    def say_hello():
        print(f"Hello from pod {socket.gethostname()}", flush=True)

    @task
    def slow_counter():
        for i in range(1, 25):
            print(f"Still working: step {i}/24", flush=True)
            time.sleep(5)

    say_hello() >> slow_counter()


hello_k8s()

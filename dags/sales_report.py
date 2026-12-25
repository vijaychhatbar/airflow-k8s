from datetime import datetime, timedelta

from airflow.providers.cncf.kubernetes.operators.pod import KubernetesPodOperator
from airflow.sdk import dag
from kubernetes.client import models as k8s


@dag(
    dag_id="sales_report",
    schedule=None,
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["lab"],
)
def sales_report():
    KubernetesPodOperator(
        task_id="create_report",
        retries=3,
        retry_delay=timedelta(minutes=2),
        name="sales-report-job",
        namespace="airflow-tasks",
        image="sales-report:0.1.0",
        arguments=["5000"],
        in_cluster=True,
        container_resources=k8s.V1ResourceRequirements(
            requests={"cpu": "100m", "memory": "128Mi"},
            limits={"cpu": "500m", "memory": "512Mi"},
        ),
    )


sales_report()

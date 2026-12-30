"""Rules for every DAG. Applied with: task airflow

Helm reads this file too, so do not use double curly braces here.
"""

import json
from urllib.parse import quote
from zoneinfo import ZoneInfo

GRAFANA_URL = "https://grafana.home.chhatbar.net"


def loki_url(dag_id, task_id, dag_run):
    """Link to Grafana, with the search for the logs of one task already filled in."""
    from airflow.providers.cncf.kubernetes import kubernetes_helper_functions as k8s

    # Pod name = DAG and task name (54 characters at most) + 8 random characters
    pod = k8s.create_unique_id(dag_id, task_id, max_length=54, unique=False)
    query = {
        "refId": "A",
        "datasource": {"type": "loki", "uid": "loki"},
        "expr": '{namespace="airflow-tasks", pod=~"' + pod + '-[a-z0-9]+"}',
    }
    # Grafana wants the time in milliseconds. One minute extra on both sides.
    start = int(dag_run.start_date.timestamp() - 60) * 1000
    end = int(dag_run.end_date.timestamp() + 60) * 1000
    pane = {"datasource": "loki", "queries": [query], "range": {"from": str(start), "to": str(end)}}
    panes = quote(json.dumps({"logs": pane}), safe="")
    return f"{GRAFANA_URL}/explore?schemaVersion=1&orgId=1&panes={panes}"


def slack_on_dag_failure(context):
    """Tell Slack that a DAG run failed. One message per run."""
    from airflow.configuration import conf
    from airflow.providers.slack.hooks.slack_webhook import SlackWebhookHook

    dag_id = context["dag"].dag_id
    run_id = context["run_id"]
    run_url = f"{conf.get('api', 'base_url').rstrip('/')}/dags/{dag_id}/runs/{quote(run_id)}"
    lines = [f":red_circle: *DAG failed: {dag_id}*", f"Run ID: {run_id}"]

    dag_run = context.get("dag_run")
    has_times = dag_run and dag_run.start_date and dag_run.end_date
    if has_times:
        started = dag_run.start_date.astimezone(ZoneInfo("Europe/Berlin"))
        seconds = round((dag_run.end_date - dag_run.start_date).total_seconds())
        lines.append(f"Started: {started:%Y-%m-%d %H:%M:%S}, ran for {seconds} seconds")

    ti = context.get("ti")
    if ti:
        states = ti.get_task_states(dag_id=dag_id, run_ids=[run_id])[run_id]
        failed = [task_id for task_id, state in states.items() if state == "failed"]
        if failed:
            lines.append("Failed tasks:")
            for task_id in failed:
                known = task_id in context["dag"].task_dict
                line = f"• <{run_url}/tasks/{task_id}|{task_id}>" if known else f"• {task_id}"
                if has_times:
                    line += f" (<{loki_url(dag_id, task_id, dag_run)}|all logs in Loki>)"
                lines.append(line)
        else:
            lines.append(f"Reason: {context.get('reason')}")

    SlackWebhookHook(slack_webhook_conn_id="slack_alerts").send(text="\n".join([*lines, f"<{run_url}|Open run>"]))


def dag_policy(dag):
    """Airflow calls this for every DAG."""
    existing = dag.on_failure_callback or []
    if not isinstance(existing, list):
        existing = [existing]
    dag.on_failure_callback = [*existing, slack_on_dag_failure]
    # Without this flag - the scheduler does not know that there is something to call
    dag.has_on_failure_callback = True

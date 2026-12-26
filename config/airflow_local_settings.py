"""Rules for every DAG. Applied with: task airflow

Helm reads this file too, so do not use double curly braces here.
"""

from urllib.parse import quote
from zoneinfo import ZoneInfo


def slack_on_dag_failure(context):
    """Tell Slack that a DAG run failed. One message per run."""
    from airflow.configuration import conf
    from airflow.providers.slack.hooks.slack_webhook import SlackWebhookHook

    dag_id = context["dag"].dag_id
    run_id = context["run_id"]
    run_url = f"{conf.get('api', 'base_url').rstrip('/')}/dags/{dag_id}/runs/{quote(run_id)}"
    lines = [f":red_circle: *DAG failed: {dag_id}*", f"Run ID: {run_id}"]

    dag_run = context.get("dag_run")
    if dag_run and dag_run.start_date and dag_run.end_date:
        started = dag_run.start_date.astimezone(ZoneInfo("Europe/Berlin"))
        seconds = round((dag_run.end_date - dag_run.start_date).total_seconds())
        lines.append(f"Started: {started:%Y-%m-%d %H:%M:%S}, ran for {seconds} seconds")

    ti = context.get("ti")
    if ti:
        states = ti.get_task_states(dag_id=dag_id, run_ids=[run_id])[run_id]
        failed = [task_id for task_id, state in states.items() if state == "failed"]
        if failed:
            lines.append("Failed tasks (click for the log):")
            for task_id in failed:
                known = task_id in context["dag"].task_dict
                lines.append(f"• <{run_url}/tasks/{task_id}|{task_id}>" if known else f"• {task_id}")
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

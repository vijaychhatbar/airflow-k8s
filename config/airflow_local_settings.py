"""Rules for every task of every DAG. Applied with: task airflow

Helm reads this file too, so do not use double curly braces here.
"""

import html


def slack_on_failure(context):
    """Tell Slack that a task failed after its last attempt."""
    from airflow.providers.slack.hooks.slack_webhook import SlackWebhookHook

    ti = context["ti"]
    error = html.escape(str(context.get("exception") or "No details. Was the pod killed, e.g. out of memory?")[:300], quote=False)
    SlackWebhookHook(slack_webhook_conn_id="slack_alerts").send(
        text=f":red_circle: *{ti.dag_id}* failed, mate\n"
        f"Task: {ti.task_id}, attempt {ti.try_number}\n"
        f"Error: {error}\n"
        f"<{ti.log_url}|Open log>"
    )


def task_policy(task):
    """Airflow calls this for every task of every DAG."""
    task.on_failure_callback = [*task.on_failure_callback, slack_on_failure]

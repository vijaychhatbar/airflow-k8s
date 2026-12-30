# Airflow on Kubernetes

Apache Airflow on Kubernetes the production way, on a single homelab server:
KubernetesExecutor, S3 remote logging, git-sync and more, step by step.

## What it sets up

- **Apache Airflow 3** with the **KubernetesExecutor**. Every task runs in its own pod
- **DAGs from this repo** via git-sync. A push to `main` reaches Airflow within a few minutes
- **Remote task logs** in an S3-compatible bucket (SeaweedFS in our case), so logs survive after task pods are deleted
- **Secrets** created from a local, git-ignored `.env` file, never stored in git
- **Static Airflow keys** (Fernet, API secret, JWT), so upgrades don't restart Airflow
- **Tests and lint** run inside the same Airflow image the cluster uses
- **Alerts in Slack** when a DAG fails (with links to the logs), a pod keeps crashing or a component is down (Prometheus, Alertmanager)
- **One command** to build or update everything (`task up`)

```mermaid
flowchart LR
    git[("GitHub repo<br/>dags/")]
    subgraph ns["namespace: airflow"]
        sched["Scheduler"]
        api["API server (UI)"]
        dagp["DAG processor"]
        trig["Triggerer"]
        pg[("PostgreSQL<br/>metadata DB")]
        s3[("SeaweedFS<br/>S3 bucket: airflow-logs")]
    end
    subgraph tasks["namespace: airflow-tasks (quota)"]
        task["Task pods<br/>(one per task)"]
    end

    git -- "git-sync" --> dagp
    git -- "git-sync" --> trig
    git -- "git-sync" --> task
    sched -- "starts" --> task
    task -- "reports status" --> api
    task -- "uploads log when done" --> s3
    api -- "reads finished logs" --> s3
    sched --> pg
    api --> pg
    dagp --> pg
    trig --> pg
    subgraph mon["namespace: monitoring"]
        prom["Prometheus"] --> am["Alertmanager"]
    end
    prom -- "watches" --> ns
    prom -- "watches" --> tasks
    am -- "alerts" --> slack["Slack"]
```

## Quick start

Needs a Kubernetes cluster, `kubectl`, Helm, Docker, [Task](https://taskfile.dev), `openssl`,
a Slack webhook and a domain at Cloudflare. Save `SLACK_WEBHOOK_URL` and `CLOUDFLARE_API_TOKEN` in `.env`,
and replace `home.chhatbar.net` in `helm/`, `config/` and `certificates/` with your own domain.

```bash
task up          # build or update everything
task status      # check the pods
task lint test   # check DAGs before pushing
task down        # remove Airflow, monitoring stays
```

UI: https://airflow.home.chhatbar.net (user `admin`, password: `AIRFLOW_ADMIN_PASSWORD` in `.env`). The name must point to your server, for example through a local DNS server.

## Roadmap

- [x] Reproducible setup: Taskfile, own SeaweedFS chart, pinned versions, secrets from `.env`, static keys
- [x] DAG deployment with git-sync, DAG tests and linting
- [x] Task pods in a separate namespace with resource limits and quotas
- [ ] Postgres operator with backups and a restore drill
- [x] Platform monitoring with alerts in Slack
- [x] Slack message for every failed DAG run
- [x] Grafana dashboards, one for Airflow and many for Kubernetes
- [x] Central logs with Loki, including killed pods
- [ ] High availability
- [x] Own names in the home network with Traefik, no port-forward
- [x] Strong admin password from `.env`
- [x] HTTPS with certificates from Let's Encrypt, renewed by cert-manager
- [ ] Network policies
- [ ] Upgrade procedure and drill
- [ ] CI/CD with GitHub Actions, optionally GitOps
- [ ] Optional: single sign-on (SSO)

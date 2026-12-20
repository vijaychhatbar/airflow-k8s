# Airflow on Kubernetes

Apache Airflow on Kubernetes the production way, on a single homelab server:
KubernetesExecutor, S3 remote logging, git-sync and more, step by step.

## What it sets up

- **Apache Airflow 3** with the **KubernetesExecutor**. Every task runs in its own pod
- **Remote task logs** in an S3-compatible bucket (SeaweedFS in our case), so logs survive after task pods are deleted
- **Secrets** created from a local, git-ignored `.env` file, never stored in git
- **Static Airflow keys** (Fernet, API secret, JWT), so upgrades don't restart Airflow
- **One command** to build, update or remove everything (`task up` / `task down`)


```mermaid
flowchart LR
    subgraph ns["namespace: airflow"]
        sched["Scheduler"]
        api["API server (UI)"]
        dagp["DAG processor"]
        trig["Triggerer"]
        pg[("PostgreSQL<br/>metadata DB")]
        task["Task pods<br/>(one per task)"]
        s3[("SeaweedFS<br/>S3 bucket: airflow-logs")]
    end

    sched -- "starts" --> task
    task -- "reports status" --> api
    task -- "uploads log when done" --> s3
    api -- "reads finished logs" --> s3
    sched --> pg
    api --> pg
    dagp --> pg
    trig --> pg
```

## Quick start

Needs a Kubernetes cluster,  `kubectl`,  `Helm`, [Task](https://taskfile.dev) and `openssl`.

```bash
task up       # build or update everything
task status   # check the pods
task down     # remove everything
```

UI: `kubectl port-forward svc/airflow-api-server 8080:8080 -n airflow`, then http://localhost:8080 (admin / admin).

## Roadmap

- [x] Reproducible setup: Taskfile, own SeaweedFS chart, pinned versions, secrets from `.env`, static keys
- [ ] DAG deployment with git-sync, DAG tests and linting
- [ ] Task pods in a separate namespace with resource limits and quotas
- [ ] Postgres operator with backups and a restore drill
- [ ] High availability, monitoring and alerting
- [ ] Real login, HTTPS and network policies
- [ ] Upgrade procedure and drill
- [ ] CI/CD with GitHub Actions, optionally GitOps



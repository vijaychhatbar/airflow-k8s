# Pinned. Change only together with helm/airflow-values.yaml.
ARG AIRFLOW_VERSION=3.2.2


FROM apache/airflow:${AIRFLOW_VERSION} AS airflow
ARG AIRFLOW_VERSION

COPY --chown=airflow:root pyproject.toml /opt/project/

RUN cd /opt/project \
 && PY=$(python -c 'import sys; print(f"{sys.version_info[0]}.{sys.version_info[1]}")') \
 && uv pip install --python /home/airflow/.local/bin/python \
      "apache-airflow==${AIRFLOW_VERSION}" -r pyproject.toml \
      --constraint "https://raw.githubusercontent.com/apache/airflow/constraints-${AIRFLOW_VERSION}/constraints-${PY}.txt"

FROM airflow AS test
ARG AIRFLOW_VERSION

RUN cd /opt/project \
 && PY=$(python -c 'import sys; print(f"{sys.version_info[0]}.{sys.version_info[1]}")') \
 && uv pip install --python /home/airflow/.local/bin/python \
      "apache-airflow==${AIRFLOW_VERSION}" --group dev \
      --constraint "https://raw.githubusercontent.com/apache/airflow/constraints-${AIRFLOW_VERSION}/constraints-${PY}.txt"

WORKDIR /opt/project

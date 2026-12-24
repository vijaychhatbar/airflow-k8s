FROM python:3.12-slim
RUN pip install --no-cache-dir duckdb==1.4.1
COPY main.py /app/main.py
USER 1000
ENTRYPOINT ["python", "/app/main.py"]

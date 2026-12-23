"""Shared pod sizes. Tasks without a size get the default from the Helm values."""
from kubernetes.client import models as k8s


def pod_size(cpu, memory, max_cpu, max_memory):
    resources = k8s.V1ResourceRequirements(
        requests={"cpu": cpu, "memory": memory},
        limits={"cpu": max_cpu, "memory": max_memory},
    )
    container = k8s.V1Container(name="base", resources=resources)
    return {"pod_override": k8s.V1Pod(spec=k8s.V1PodSpec(containers=[container]))}


LARGE = pod_size(cpu="500m", memory="1Gi", max_cpu="2", max_memory="3Gi")

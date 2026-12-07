package k8s.lib

import rego.v1

# Kinds that own a Pod template.
workload_kinds := {"Deployment", "StatefulSet", "DaemonSet", "ReplicaSet", "Job"}

# pod_spec returns the PodSpec for any kind that carries one. It is
# undefined for kinds with no PodSpec, so rules that use it simply
# do not fire for those kinds.
pod_spec := spec if {
	input.kind == "CronJob"
	spec := input.spec.jobTemplate.spec.template.spec
} else := spec if {
	input.kind == "Pod"
	spec := input.spec
} else := spec if {
	input.kind in workload_kinds
	spec := input.spec.template.spec
}

# pod_template_labels returns the labels on the Pod template, when the
# kind has one.
pod_template_labels := labels if {
	input.kind == "CronJob"
	labels := input.spec.jobTemplate.spec.template.metadata.labels
} else := labels if {
	input.kind in workload_kinds
	labels := input.spec.template.metadata.labels
}

# containers is every container in the PodSpec, including init containers.
containers contains container if {
	some container in pod_spec.containers
}

containers contains container if {
	some container in object.get(pod_spec, "initContainers", [])
}

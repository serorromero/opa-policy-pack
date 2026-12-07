package k8s.requiredlabels

import rego.v1

import data.k8s.lib

# Kinds this policy applies to.
kinds := {"Deployment", "StatefulSet", "DaemonSet", "Job", "CronJob", "Service", "ConfigMap"}

# Every workload must be labelled so ownership, cost allocation, and
# environment routing can be answered from the object itself.
required := {"app", "team", "environment"}

# The resource itself must carry every required label.
deny contains msg if {
	input.kind in kinds
	some label in required
	not input.metadata.labels[label]
	msg := sprintf("%s %q is missing required label %q", [input.kind, object.get(input.metadata, "name", "?"), label])
}

# Workload Pod templates must carry the same labels, so selectors and
# pod-level tooling see them too.
deny contains msg if {
	some label in required
	labels := lib.pod_template_labels
	not labels[label]
	msg := sprintf("%s %q Pod template is missing required label %q", [input.kind, object.get(input.metadata, "name", "?"), label])
}

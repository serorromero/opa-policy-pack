package k8s.resourcelimits

import rego.v1

import data.k8s.lib

# Without requests the scheduler cannot place the Pod reliably; without
# limits one container can starve its neighbours. Both are required
# for CPU and memory on every container, including init containers.
deny contains msg if {
	some container in lib.containers
	not container.resources.requests.cpu
	msg := sprintf("container %q is missing a CPU request", [container.name])
}

deny contains msg if {
	some container in lib.containers
	not container.resources.requests.memory
	msg := sprintf("container %q is missing a memory request", [container.name])
}

deny contains msg if {
	some container in lib.containers
	not container.resources.limits.cpu
	msg := sprintf("container %q is missing a CPU limit", [container.name])
}

deny contains msg if {
	some container in lib.containers
	not container.resources.limits.memory
	msg := sprintf("container %q is missing a memory limit", [container.name])
}

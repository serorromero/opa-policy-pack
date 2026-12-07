package k8s.denyprivileged

import rego.v1

import data.k8s.lib

# Privileged containers, privilege escalation, running as root, and
# host namespaces all break the isolation the Pod boundary is supposed
# to provide. Deny them all.
deny contains msg if {
	some container in lib.containers
	container.securityContext.privileged == true
	msg := sprintf("container %q must not run privileged", [container.name])
}

deny contains msg if {
	some container in lib.containers
	container.securityContext.allowPrivilegeEscalation == true
	msg := sprintf("container %q must set allowPrivilegeEscalation to false", [container.name])
}

deny contains msg if {
	some container in lib.containers
	container.securityContext.runAsUser == 0
	msg := sprintf("container %q must not run as root (runAsUser 0)", [container.name])
}

deny contains msg if {
	lib.pod_spec.hostNetwork == true
	msg := "workload must not use hostNetwork"
}

deny contains msg if {
	lib.pod_spec.hostPID == true
	msg := "workload must not use hostPID"
}

deny contains msg if {
	lib.pod_spec.hostIPC == true
	msg := "workload must not use hostIPC"
}

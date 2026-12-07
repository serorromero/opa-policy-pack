package k8s.denyprivileged_test

import rego.v1

import data.k8s.denyprivileged

deployment_with_spec(spec) := obj if {
	obj := {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "web"},
		"spec": {"template": {"spec": spec}},
	}
}

safe_spec := {"containers": [{
	"name": "web",
	"image": "nginx:1.27.4",
	"securityContext": {"allowPrivilegeEscalation": false, "runAsUser": 1000, "runAsNonRoot": true, "capabilities": {"drop": ["ALL"]}},
}]}

test_safe_container_passes if {
	count(denyprivileged.deny) == 0 with input as deployment_with_spec(safe_spec)
}

test_privileged_denied if {
	denied := denyprivileged.deny with input as deployment_with_spec({"containers": [{
		"name": "web",
		"image": "nginx:1.27.4",
		"securityContext": {"privileged": true},
	}]})
	count(denied) == 1
	some msg in denied
	contains(msg, "privileged")
}

test_allow_privilege_escalation_denied if {
	count(denyprivileged.deny) == 1 with input as deployment_with_spec({"containers": [{
		"name": "web",
		"image": "nginx:1.27.4",
		"securityContext": {"allowPrivilegeEscalation": true},
	}]})
}

test_run_as_root_denied if {
	count(denyprivileged.deny) == 1 with input as deployment_with_spec({"containers": [{
		"name": "web",
		"image": "nginx:1.27.4",
		"securityContext": {"runAsUser": 0},
	}]})
}

test_host_network_denied if {
	denied := denyprivileged.deny with input as deployment_with_spec({
		"hostNetwork": true,
		"containers": [{"name": "web", "image": "nginx:1.27.4"}],
	})
	count(denied) == 1
	some msg in denied
	contains(msg, "hostNetwork")
}

test_host_pid_and_ipc_denied if {
	count(denyprivileged.deny) == 2 with input as deployment_with_spec({
		"hostPID": true,
		"hostIPC": true,
		"containers": [{"name": "web", "image": "nginx:1.27.4"}],
	})
}

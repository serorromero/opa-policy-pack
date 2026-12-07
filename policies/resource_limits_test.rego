package k8s.resourcelimits_test

import rego.v1

import data.k8s.resourcelimits

deployment_with_resources(resources) := obj if {
	obj := {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "web"},
		"spec": {"template": {"spec": {"containers": [{"name": "web", "image": "nginx:1.27.4", "resources": resources}]}}},
	}
}

full_resources := {
	"requests": {"cpu": "100m", "memory": "128Mi"},
	"limits": {"cpu": "500m", "memory": "512Mi"},
}

test_full_resources_pass if {
	count(resourcelimits.deny) == 0 with input as deployment_with_resources(full_resources)
}

test_no_resources_denied_four_times if {
	# One denial per missing field: CPU request, memory request,
	# CPU limit, memory limit.
	count(resourcelimits.deny) == 4 with input as deployment_with_resources({})
}

test_requests_only_denied_twice if {
	denied := resourcelimits.deny with input as deployment_with_resources({"requests": {"cpu": "100m", "memory": "128Mi"}})
	count(denied) == 2
	some msg in denied
	contains(msg, "limit")
}

test_missing_cpu_request_denied_once if {
	denied := resourcelimits.deny with input as deployment_with_resources({
		"requests": {"memory": "128Mi"},
		"limits": {"cpu": "500m", "memory": "512Mi"},
	})
	count(denied) == 1
	some msg in denied
	contains(msg, "CPU request")
}

test_init_container_checked_too if {
	denied := resourcelimits.deny with input as {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "web"},
		"spec": {"template": {"spec": {
			"containers": [{"name": "web", "image": "nginx:1.27.4", "resources": full_resources}],
			"initContainers": [{"name": "setup", "image": "busybox:1.36", "resources": {}}],
		}}},
	}
	count(denied) == 4
	some msg in denied
	contains(msg, "setup")
}

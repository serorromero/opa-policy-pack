package k8s.blocklatest_test

import rego.v1

import data.k8s.blocklatest

deployment_with_image(image) := obj if {
	obj := {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "web"},
		"spec": {"template": {"spec": {"containers": [{"name": "web", "image": image}]}}},
	}
}

test_pinned_version_passes if {
	count(blocklatest.deny) == 0 with input as deployment_with_image("nginx:1.27.4")
}

test_latest_tag_denied if {
	denied := blocklatest.deny with input as deployment_with_image("nginx:latest")
	count(denied) == 1
	some msg in denied
	contains(msg, "nginx:latest")
}

test_untagged_image_denied if {
	# No tag means the registry serves :latest.
	count(blocklatest.deny) == 1 with input as deployment_with_image("nginx")
}

test_registry_untagged_image_denied if {
	count(blocklatest.deny) == 1 with input as deployment_with_image("registry.example.com/team/web")
}

test_digest_pinned_image_passes if {
	# A digest is immutable, so no tag is fine.
	count(blocklatest.deny) == 0 with input as deployment_with_image("nginx@sha256:86e701616c5a8c1c34a5b6a58a8c1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f")
}

test_init_container_checked_too if {
	denied := blocklatest.deny with input as {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "web"},
		"spec": {"template": {"spec": {
			"containers": [{"name": "web", "image": "nginx:1.27.4"}],
			"initContainers": [{"name": "setup", "image": "busybox:latest"}],
		}}},
	}
	count(denied) == 1
	some msg in denied
	contains(msg, "setup")
}

test_cronjob_checked_too if {
	count(blocklatest.deny) == 1 with input as {
		"apiVersion": "batch/v1",
		"kind": "CronJob",
		"metadata": {"name": "nightly"},
		"spec": {"jobTemplate": {"spec": {"template": {"spec": {"containers": [{"name": "job", "image": "alpine"}]}}}}},
	}
}

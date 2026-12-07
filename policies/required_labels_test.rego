package k8s.requiredlabels_test

import rego.v1

import data.k8s.requiredlabels

# A fully labelled Deployment passes: resource labels and Pod template
# labels both carry app, team, and environment.
test_fully_labelled_passes if {
	count(requiredlabels.deny) == 0 with input as {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "web", "labels": {"app": "web", "team": "platform", "environment": "staging"}},
		"spec": {"template": {
			"metadata": {"labels": {"app": "web", "team": "platform", "environment": "staging"}},
			"spec": {"containers": [{"name": "web", "image": "nginx:1.27"}]},
		}},
	}
}

# Missing one resource label is denied once.
test_missing_resource_label_denied if {
	denied := requiredlabels.deny with input as {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "web", "labels": {"app": "web", "team": "platform"}},
		"spec": {"template": {
			"metadata": {"labels": {"app": "web", "team": "platform", "environment": "staging"}},
			"spec": {"containers": [{"name": "web", "image": "nginx:1.27"}]},
		}},
	}
	count(denied) == 1
	some msg in denied
	contains(msg, "environment")
}

# A Pod template missing a label is denied even when the resource itself
# is fully labelled.
test_missing_template_label_denied if {
	denied := requiredlabels.deny with input as {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "web", "labels": {"app": "web", "team": "platform", "environment": "staging"}},
		"spec": {"template": {
			"metadata": {"labels": {"app": "web", "team": "platform"}},
			"spec": {"containers": [{"name": "web", "image": "nginx:1.27"}]},
		}},
	}
	count(denied) == 1
	some msg in denied
	contains(msg, "Pod template")
	contains(msg, "environment")
}

# A Service with no labels at all is denied once per missing label.
test_unlabelled_service_denied if {
	denied := requiredlabels.deny with input as {
		"apiVersion": "v1",
		"kind": "Service",
		"metadata": {"name": "web"},
		"spec": {"selector": {"app": "web"}},
	}
	count(denied) == 3
}

# Kinds outside the policy scope (for example a Namespace) are ignored.
test_out_of_scope_kind_passes if {
	count(requiredlabels.deny) == 0 with input as {
		"apiVersion": "v1",
		"kind": "Namespace",
		"metadata": {"name": "team-a"},
	}
}

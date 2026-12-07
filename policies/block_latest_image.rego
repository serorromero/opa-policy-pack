package k8s.blocklatest

import rego.v1

import data.k8s.lib

# An untagged image (or :latest) is a moving target: two deploys of the
# same manifest can run different code, and a rollback cannot say what
# it is rolling back to. Pin a version, or pin a digest.
deny contains msg if {
	some container in lib.containers
	is_latest(container.image)
	msg := sprintf("container %q uses image %q with the :latest tag (or no tag); pin a specific version", [container.name, container.image])
}

is_latest(image) if {
	endswith(image, ":latest")
}

# No tag at all means the registry serves :latest. A digest-pinned
# image (name@sha256:...) has no tag either, but is immutable, so it
# is allowed.
is_latest(image) if {
	not has_tag(image)
	not contains(image, "@")
}

has_tag(image) if {
	parts := split(image, "/")
	last := parts[count(parts) - 1]
	contains(last, ":")
}

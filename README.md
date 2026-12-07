# opa-policy-pack

> **Portfolio demonstration project.** This is not affiliated with any employer and contains no employer code or data. It was built to showcase policy as code with OPA and Gatekeeper: the guardrails a platform team puts around what can run in a cluster.

Four OPA policies that enforce the basics every Kubernetes workload should meet — required labels, no `:latest` images, resource requests and limits, and no privileged containers — written once in Rego and shipped two ways: as plain OPA policies for CI (via conftest) and as Gatekeeper ConstraintTemplates for in-cluster admission control.

## What it demonstrates

- **Policy as code with OPA (Rego v1)** — four policies in `policies/`, sharing a small library (`lib.rego`) that extracts the PodSpec and container list from Deployments, StatefulSets, DaemonSets, Jobs, CronJobs, and Pods, including init containers.
- **Unit-tested policies** — 23 `opa test` cases in `policies/*_test.rego` cover the allow and deny paths of every rule, including edge cases such as digest-pinned images (allowed) and untagged images (denied, because the registry serves `:latest`).
- **Shift-left in CI with conftest** — the same policies run against example manifests in CI: the good example must pass and each bad example must be rejected, so a policy regression fails the build before anything reaches a cluster.
- **In-cluster enforcement with Gatekeeper** — each policy has a matching ConstraintTemplate and Constraint under `gatekeeper/`, so the same rules that gate a pull request also gate `kubectl apply`. The template Rego is extracted and type-checked in CI just like the plain policies.
- **Honesty checks in CI** — `tests/validate.py` verifies every YAML file parses, every ConstraintTemplate has a matching Constraint, and no employer name or sensitive wording appears anywhere in the repo.

## The policies

| Policy | Package | What it enforces |
| ------ | ------- | ---------------- |
| Required labels | `k8s.requiredlabels` | Workloads, Services, and ConfigMaps carry `app`, `team`, and `environment` labels, on the resource and on the Pod template |
| Block `:latest` | `k8s.blocklatest` | No container image uses `:latest` or no tag; digest-pinned images (`name@sha256:...`) are allowed |
| Resource limits | `k8s.resourcelimits` | Every container (including init containers) sets CPU and memory requests and limits |
| Deny privileged | `k8s.denyprivileged` | No privileged containers, no `allowPrivilegeEscalation`, no `runAsUser: 0`, no `hostNetwork`/`hostPID`/`hostIPC` |

## Quickstart

Requires [OPA](https://www.openpolicyagent.org/docs/latest/#running-opa) v1.23+ and [conftest](https://www.open-policy-agent.github.io/conftest/) v0.71+.

```bash
# Run every offline check: format, types, unit tests, examples, honesty
make check

# Run just the Rego unit tests
make test

# Evaluate a manifest against the policies yourself
conftest test --all-namespaces --policy policies examples/good/deployment.yaml   # passes
conftest test --all-namespaces --policy policies examples/bad/latest-image.yaml  # fails, with the violation
```

## Enforce it in a cluster

Install [Gatekeeper](https://open-policy-agent.github.io/gatekeeper/) (>= 3.19, which runs OPA v1 Rego), then apply the templates and constraints:

```bash
make install
kubectl get k8srequiredlabels,k8sblocklatestimage,k8srequireresourcelimits,k8sdenyprivileged -A
```

Try it: `kubectl apply -f examples/bad/latest-image.yaml` is rejected at admission, while `examples/good/deployment.yaml` applies cleanly. `make violations` lists current violation counts per constraint.

To change the required labels, edit the `labels` list in `gatekeeper/constraints/required-labels.yaml` — the policy itself needs no change.

## Layout

```
policies/                  OPA policies (Rego v1) and their unit tests
examples/good/             A manifest that passes every policy
examples/bad/              One manifest per policy, each violating exactly that policy
gatekeeper/templates/      ConstraintTemplate per policy (same rules, admission-time)
gatekeeper/constraints/    Constraint per template, with match scope and parameters
tests/validate.py          YAML validity, honesty rules, template/constraint pairing
scripts/check-examples.sh  conftest pass/fail checks over the examples
.github/workflows/ci.yml  opa fmt/check/test, Gatekeeper Rego check, validate.py, conftest
```

---
title: "Directly Apply Manifests"
description: "Apply an environment directly to a Kubernetes cluster with nixidy apply, as an alternative to a GitOps controller like Argo CD."
nav:
  section: user-guide
  order: 110
---

## How it works

When you run `nixidy apply`, it builds a nix package that contains all your Kubernetes manifests. These manifests are grouped into three categories and applied in the following order:

1.  **Custom Resource Definitions (CRDs)**: CRDs are applied first to ensure that any custom resources are known to the cluster before the manifests that use them are applied.
2.  **Namespaces**: Namespaces are applied next to ensure that all required namespaces exist before any namespaced resources are created.
3.  **Other manifests**: All other manifests, such as Deployments, Services, and ConfigMaps, are applied last.

It uses `kubectl apply --prune` to apply the manifests. The `--prune` flag is used to remove any resources from the cluster that are no longer defined in your nixidy configuration. Specific labels are added to all resources to make pruning safe and effective.

Empty categories are skipped. If you remove the last manifest from a category, any remaining resources in that category must be cleaned up manually.

If you use [Post-processing](./postprocessing.md), any post-processing rules run here too, so `nixidy apply` deploys the same manifests as `nixidy switch`. Each object is streamed through its post-process command before being applied.

/// warning
A post-processor command's output must be a valid Kubernetes manifest for `nixidy apply` to deploy it; a post-processor whose output only a GitOps controller can consume is `switch`-only. See [Post-processing](./postprocessing.md) for details.
///

## Usage

To apply the manifests for a specific environment, you can run:

```sh
nixidy apply .#dev
```

This will build the manifests for the `dev` environment and apply them to the currently configured Kubernetes cluster.

/// note
Make sure to set `#!nix createNamespace = true;` in all nixidy applications using namespaces that do not already exist in your Kubernetes cluster.
///

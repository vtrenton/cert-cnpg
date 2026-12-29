# cert-cnpg

CloudNativePG: the Postgres for Teleport (cluster state and audit log) and Keycloak.

| Path | What | Applied by |
|---|---|---|
| `cluster/` | The `cert-cnpg` EKS cluster, its backup role, and its registration with Argo CD on the hub | OpenTofu |
| `deploy/` | Operator, Postgres cluster and backups (coming next) | Argo CD |

## Install

```sh
cd cluster && tofu init && tofu apply
aws eks update-kubeconfig --name cert-cnpg --region us-east-1
```

Then install the AWS Load Balancer Controller and the EBS CSI driver by hand,
with `CLUSTER=cert-cnpg`: see "Manual installs" in the cert-infra README.
`update-kubeconfig` switches kubectl to this cluster; check with
`kubectl config current-context` before running Helm.

## Switch off

1. `tofu apply -var argo_managed=false`, then wait until the `cert-cnpg-*`
   Applications on the hub are gone.
2. `tofu apply -var enabled=false`.

The backups are in a bucket owned by cert-infra/bootstrap, so they survive this.
EBS volumes with the `Retain` policy survive too, and keep costing money until deleted.

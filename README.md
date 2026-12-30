# cert-cnpg

CloudNativePG: the Postgres for Teleport (cluster state and audit log) and Keycloak.

| Path | What | Applied by |
|---|---|---|
| `cluster/` | The `cert-cnpg` EKS cluster, its backup role, and its registration with Argo CD on the hub | OpenTofu |
| `deploy/` | The Postgres cluster `pg`, its databases, credentials and backups. The operator charts are listed in `cluster/argocd.tf` | Argo CD |

## Install

```sh
cd cluster && tofu init && tofu apply
aws eks update-kubeconfig --name cert-cnpg --region us-east-1
```

Argo CD on the hub installs everything inside the cluster.

## Postgres

`pg.cnpg.cert.internal:5432`, reachable only from the VPC, always the primary.

| User | Databases | Signs in with | Credentials in Secrets Manager |
|---|---|---|---|
| `teleport` | `teleport_backend`, `teleport_audit` | client certificate | `cert-teleport/postgres`: `cert`, `key`, `ca` |
| `keycloak` | `keycloak` | password over TLS | `cert-keycloak/postgres`: `username`, `password`, `ca` |

Certificates last a year and are renewed 60 days early. Clients read them at
startup, so they have to restart within those 60 days.

```sh
kubectl -n postgres get cluster,database,databaserole,backup,pushsecret,svc
```

## Switch off

1. `tofu apply -var argo_managed=false`, then wait until the only
   `cert-cnpg-*` Applications left on the hub are the two `aws-*` ones. They stay
   to clean up load balancers and volumes, and go away with the cluster.
2. `tofu apply -var argo_managed=false -var enabled=false`.

Or run the `cluster` workflow on GitHub with the action `switch-off`.

The backups are in a bucket owned by cert-infra/bootstrap, so they survive this.
EBS volumes with the `Retain` policy survive too, and keep costing money until deleted.

## Rebuild from backup

A new cluster starts **empty** unless you tell it to restore. Before switching
back on, change `deploy/cluster.yaml` and push:

1. Change `serverName: pg-1` to `pg-2` under `plugins`. A new cluster won't
   archive into a folder that already has another cluster's WAL.
2. Restore from the old folder by adding this to `spec`:

```yaml
bootstrap:
  recovery:
    source: old
externalClusters:
  - name: old
    plugin:
      name: barman-cloud.cloudnative-pg.io
      parameters:
        barmanObjectName: s3
        serverName: pg-1
```

Add one to both numbers on each later rebuild.

# Backups: base backups and WAL to S3, from the barman-cloud sidecar in the
# Postgres pods. The only role that belongs to this cluster alone.

data "aws_iam_policy_document" "pod_trust" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [local.cluster_arn]
    }
  }
}

resource "aws_iam_role" "backup" {
  name                 = "cert-cnpg-backup"
  path                 = local.bs.workload_role_path
  permissions_boundary = local.bs.workload_boundary_arn
  assume_role_policy   = data.aws_iam_policy_document.pod_trust.json
}

# Delete is for Barman's retention policy. The bucket is versioned, so deleted
# backups stay recoverable for 30 days.
data "aws_iam_policy_document" "backup" {
  statement {
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = ["arn:aws:s3:::${local.bs.cnpg_backups_bucket}"]
  }
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject", "s3:AbortMultipartUpload"]
    resources = ["arn:aws:s3:::${local.bs.cnpg_backups_bucket}/*"]
  }
}

resource "aws_iam_role_policy" "backup" {
  name   = "backup"
  role   = aws_iam_role.backup.id
  policy = data.aws_iam_policy_document.backup.json
}

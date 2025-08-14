module "eks" {
  count = local.eks_enabled ? 1 : 0

  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = local.eks_cluster_name
  cluster_version = "1.30"

  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = true

  vpc_id     = aws_vpc.vpc.id
  subnet_ids = aws_subnet.private[*].id

  manage_aws_auth_configmap = true

  aws_auth_roles = [
    {
      rolearn  = aws_iam_role.eks_admin[0].arn
      username = "eks-admin"
      groups   = ["system:masters"]
    },
  ]

  eks_managed_node_groups = {
    general = {
      name = "general"

      instance_types = ["t3.medium"]
      capacity_type  = "SPOT"

      min_size     = 1
      max_size     = 3
      desired_size = 2

      labels = {
        role = "general"
      }

      tags = merge(local.common_tags, {
        Name = "${local.eks_cluster_name}-general-nodegroup"
      })
    }

    workflow = {
      name = "workflow"

      instance_types = ["t3.large"]
      capacity_type  = "ON_DEMAND"

      min_size     = 0
      max_size     = 5
      desired_size = 1

      taints = [
        {
          key    = "workflow"
          value  = "true"
          effect = "NO_SCHEDULE"
        }
      ]

      labels = {
        role = "workflow"
      }

      tags = merge(local.common_tags, {
        Name = "${local.eks_cluster_name}-workflow-nodegroup"
      })
    }

    compute = {
      name = "compute"

      instance_types = ["c5.xlarge"]
      capacity_type  = "ON_DEMAND"

      min_size     = 0
      max_size     = 10
      desired_size = 0

      taints = [
        {
          key    = "compute"
          value  = "true"
          effect = "NO_SCHEDULE"
        }
      ]

      labels = {
        role = "compute"
      }

      tags = merge(local.common_tags, {
        Name = "${local.eks_cluster_name}-compute-nodegroup"
      })
    }
  }

  tags = local.common_tags
}
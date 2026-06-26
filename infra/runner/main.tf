provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "Terraform"
      Purpose   = "github-actions-runner"
    }
  }
}

# Latest Amazon Linux 2023 AMI from the public SSM parameter — no region-specific
# AMI ids to hard-code.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# Launch into the account's default VPC to keep this module self-contained.
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Outbound only. The runner long-polls GitHub for jobs; nothing needs to reach
# in, and management is via SSM Session Manager rather than SSH.
resource "aws_security_group" "runner" {
  name        = "${var.project}-sg"
  description = "Egress-only security group for the GitHub Actions runner"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Name = "${var.project}-sg"
  }
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.runner.id
  description       = "All outbound"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Instance role: SSM core gives Session Manager access (no SSH keys needed). The
# AWS deploy permissions come from the OIDC role the CD workflow assumes, not
# from this instance profile.
data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "runner" {
  name               = "${var.project}-role"
  assume_role_policy = data.aws_iam_policy_document.assume.json
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.runner.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "runner" {
  name = "${var.project}-profile"
  role = aws_iam_role.runner.name
}

resource "aws_instance" "runner" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.default.ids[0]
  vpc_security_group_ids      = [aws_security_group.runner.id]
  iam_instance_profile        = aws_iam_instance_profile.runner.name
  associate_public_ip_address = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # IMDSv2 only
  }

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    github_owner  = var.github_owner
    github_repo   = var.github_repo
    runner_token  = var.github_runner_token
    runner_name   = "${var.project}-1"
    runner_labels = var.runner_labels
  })

  tags = {
    Name = "${var.project}-1"
  }
}

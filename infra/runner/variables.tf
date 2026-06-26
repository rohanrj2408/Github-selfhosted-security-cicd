variable "aws_region" {
  description = "Region to launch the runner in."
  type        = string
  default     = "ap-south-1"
}

variable "project" {
  description = "Name prefix for the runner's resources."
  type        = string
  default     = "gha-runner"
}

variable "instance_type" {
  description = "EC2 instance type for the runner."
  type        = string
  default     = "t3.small"
}

variable "github_owner" {
  description = "GitHub user or org that owns the repository."
  type        = string
}

variable "github_repo" {
  description = "Repository name the runner registers against."
  type        = string
}

variable "github_runner_token" {
  description = <<-EOT
    A repo-level runner registration token. Get it from
    Settings > Actions > Runners > New self-hosted runner (it's in the
    ./config.sh command), or: gh api -X POST
    repos/<owner>/<repo>/actions/runners/registration-token --jq .token
    These tokens expire after ~1 hour, so apply soon after generating it.
  EOT
  type        = string
  sensitive   = true
}

variable "runner_labels" {
  description = "Comma-separated labels the workflows target."
  type        = string
  default     = "build,deploy"
}

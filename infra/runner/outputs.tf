output "runner_instance_id" {
  description = "EC2 instance id of the runner (use it for SSM Session Manager)."
  value       = aws_instance.runner.id
}

output "runner_public_ip" {
  description = "Public IP of the runner."
  value       = aws_instance.runner.public_ip
}

output "runner_name" {
  description = "Name the runner registers under in GitHub."
  value       = "${var.project}-1"
}

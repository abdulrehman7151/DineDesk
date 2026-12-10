output "public_ip" {
  description = "Public IP of the DevOps EC2 host — use it for SSH, Ansible and the demo URLs"
  value       = aws_instance.devops_host.public_ip
}

output "public_dns" {
  description = "Public DNS name of the EC2 host"
  value       = aws_instance.devops_host.public_dns
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.devops_host.id
}

output "ssh_command" {
  description = "SSH command (replace the key path with your downloaded .pem)"
  value       = "ssh -i <path-to-your-key>.pem ubuntu@${aws_instance.devops_host.public_ip}"
}

output "demo_urls" {
  description = "URLs to show in the demo once Ansible + Jenkins have run"
  value = {
    dinedesk_k8s = "http://${aws_instance.devops_host.public_ip}:30000"
    jenkins      = "http://${aws_instance.devops_host.public_ip}:8080"
    sonarqube    = "http://${aws_instance.devops_host.public_ip}:9000"
    prometheus   = "http://${aws_instance.devops_host.public_ip}:30091"  # K8s NodePort (host :9090 only if Prometheus runs on the host)
    grafana      = "http://${aws_instance.devops_host.public_ip}:30001"  # K8s NodePort
  }
}

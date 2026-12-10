output "public_ip" {
  description = "Public IP of the DevOps OCI instance — use it for SSH, Ansible and the demo URLs"
  value       = oci_core_instance.devops_host.public_ip
}

output "instance_id" {
  description = "OCID of the OCI instance"
  value       = oci_core_instance.devops_host.id
}

output "instance_name" {
  description = "Display name of the instance"
  value       = oci_core_instance.devops_host.display_name
}

output "ssh_command" {
  description = "SSH command (replace the key path with your downloaded private key)"
  value       = "ssh -i <path-to-your-key> ubuntu@${oci_core_instance.devops_host.public_ip}"
}

output "demo_urls" {
  description = "URLs to show in the demo once Ansible + Jenkins have run"
  value = {
    dinedesk_k8s = "http://${oci_core_instance.devops_host.public_ip}:30000"
    jenkins      = "http://${oci_core_instance.devops_host.public_ip}:8080"
    sonarqube    = "http://${oci_core_instance.devops_host.public_ip}:9000"
    prometheus   = "http://${oci_core_instance.devops_host.public_ip}:30091" # K8s NodePort (host :9090 only if Prometheus runs on the host)
    grafana      = "http://${oci_core_instance.devops_host.public_ip}:30001" # K8s NodePort
  }
}

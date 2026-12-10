variable "aws_region" {
  description = "AWS region for the EC2 host"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 size. m7i-flex.large (2 vCPU, 8 GB RAM) is the live host for this project — it fits Jenkins + SonarQube + Minikube together."
  type        = string
  default     = "m7i-flex.large"
}

variable "key_name" {
  description = "Name of an existing EC2 key pair in this region (create it in the AWS Console first; keep the .pem private)"
  type        = string
}

variable "project" {
  description = "Tag prefix for all resources"
  type        = string
  default     = "dinedesk-devops"
}

variable "my_ip" {
  description = "Your public IP in CIDR form for the SSH rule, e.g. 1.2.3.4/32. Use 0.0.0.0/0 only for a short demo."
  type        = string
  default     = "0.0.0.0/0"
}

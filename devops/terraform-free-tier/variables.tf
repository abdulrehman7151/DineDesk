variable "aws_region" {
  description = "AWS region for the EC2 host"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 size. FREE TIER: t3.micro (2 vCPU, 1 GB RAM) is the only size in this variant. 1 GB CANNOT run Jenkins + Minikube + SonarQube together — see docs/FREE-TIER.md for the sequential run order."
  type        = string
  default     = "t3.micro"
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

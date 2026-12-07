variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  description = "Name prefix for every resource"
  type        = string
  default     = "trend"
}

variable "cluster_name" {
  type    = string
  default = "devops-eks"
}

variable "admin_cidr" {
  description = "Your public IP in CIDR form (x.x.x.x/32). Only this address can SSH to Jenkins or open its UI."
  type        = string
}

variable "jenkins_instance_type" {
  type    = string
  default = "t3.small"
}

variable "node_instance_type" {
  description = "Worker node type. AWS Free plan accounts may only launch free-tier types (t3.small, c7i-flex.large, m7i-flex.large, ...)"
  type        = string
  default     = "m7i-flex.large"
}

variable "kubernetes_version" {
  type    = string
  default = "1.37"
}

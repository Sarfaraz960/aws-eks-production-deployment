variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Resource name prefix"
  type        = string
  default     = "eks-production-demo"
}

variable "cluster_version" {
  description = "EKS Kubernetes version supported in the selected region"
  type        = string
  default     = "1.32"
}

variable "instance_types" {
  description = "EC2 instance types for EKS workers"
  type        = list(string)
  default     = ["t3.medium"]
}

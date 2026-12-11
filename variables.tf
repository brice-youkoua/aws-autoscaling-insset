variable "aws_region" {
  type        = string
  description = "AWS Region"
  default = "us-east-1"
}

variable "app_name" {
  type        = string
  description = "Application Name"
  default     = "test-app"
}

variable "protocol" {
  type        = string
  description = "Protocol for the ALB"
  default     = "HTTP"
}


variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "image_id" {
  description = "AMI ID for the EC2 instances"
  type        = string
  default     = "ami-0d08e5efbb958eb01" #web-image-v1 ami-0d08e5efbb958eb01
}
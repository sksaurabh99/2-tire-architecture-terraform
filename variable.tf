variable "region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "us-west-2"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.0.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "availability_zone" {
  description = "Availability zone to create subnets in"
  type        = string
  default     = "us-west-2a"
}

variable "project_name" {
  description = "Project name used for tagging"
  type        = string
  default     = "demo"
}

variable "common_tags" {
  description = "Map of tags applied to all resources"
  type        = map(string)
  default     = {
    Environment = "dev"
    Owner       = "team"
  }
}

variable "allowed_cidr" {
  description = "CIDR block allowed for SSH access (admin)"
  type        = string
  default     = "0.0.0.0/0"
}

variable "app_port" {
  description = "Port the app tier listens on"
  type        = number
  default     = 8080
}

variable "instance_type" {
  description = "EC2 instance type for both tiers"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Name of an existing AWS key pair to allow SSH access"
  type        = string
  default     = ""
}
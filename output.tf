output "web_public_ip" {
    value       = aws_instance.web.public_ip
    description = "Public IP of the web tier instance"
}

output "web_instance_id" {
    value       = aws_instance.web.id
    description = "Instance ID of the web tier"
}

output "app_private_ip" {
    value       = aws_instance.app.private_ip
    description = "Private IP of the app tier instance"
}

output "vpc_id" {
    value       = aws_vpc.this.id
    description = "VPC ID"
}

output "s3_bucket_name" {
    value       = aws_s3_bucket.terraform_state.id
    description = "S3 bucket name for Terraform state"
}

output "s3_bucket_arn" {
    value       = aws_s3_bucket.terraform_state.arn
    description = "S3 bucket ARN for Terraform state"
}

output "s3_bucket_region" {
    value       = aws_s3_bucket.terraform_state.region
    description = "S3 bucket region"
}
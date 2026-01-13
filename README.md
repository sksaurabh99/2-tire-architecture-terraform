# Two-Tier AWS Infrastructure with Terraform

This Terraform project deploys a complete two-tier application architecture on AWS with a web tier (public) and an application tier (private), along with supporting networking, security, and state management components.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                        AWS Region                        │
├─────────────────────────────────────────────────────────┤
│  VPC (10.0.0.0/16)                                      │
│  ├─ Public Subnet (10.0.0.0/24)                         │
│  │  ├─ Web Tier EC2 (Nginx)                             │
│  │  └─ Internet Gateway                                 │
│  ├─ Private Subnet (10.0.1.0/24)                        │
│  │  └─ App Tier EC2 (Python HTTP Server)                │
│  └─ NAT Gateway (for outbound traffic from private)    │
│                                                          │
│  Security Groups:                                        │
│  ├─ web_sg: HTTP (80), SSH (22) from admin CIDR         │
│  └─ app_sg: App traffic (8080) from web_sg only         │
│                                                          │
│  S3 Bucket:                                              │
│  └─ Terraform state (versioned, encrypted, private)     │
└─────────────────────────────────────────────────────────┘
```

## Features

- **VPC with Public and Private Subnets**: Properly segmented network architecture
- **Internet Gateway**: For public subnet internet access
- **NAT Gateway**: Allows private subnet instances to access the internet securely
- **Security Groups**: Enforce least-privilege network access between tiers
- **Web Tier**: EC2 instance running Nginx in the public subnet
- **App Tier**: EC2 instance running a Python HTTP server in the private subnet
- **S3 Bucket**: Secure remote state storage for Terraform (versioned, encrypted, public access blocked)
- **Fully Tagged Resources**: All resources tagged with project name and environment
- **Local Backend**: Uses local filesystem for state (can be switched to S3)

## Prerequisites

### Required Software
- **Terraform**: v1.0+ ([Download](https://www.terraform.io/downloads.html))
- **AWS CLI**: v2+ ([Download](https://aws.amazon.com/cli/))
- **AWS Account**: With appropriate IAM permissions

### Required IAM Permissions
The AWS credentials used must have permissions for:
- EC2 (VPC, Subnet, Security Group, Instance, EIP, NAT Gateway)
- S3 (CreateBucket, PutObject, GetObject, PutBucketVersioning, PutEncryption, PutPublicAccessBlock)
- IAM (GetUser, GetAccount)

### AWS Credentials Setup
Set up AWS credentials using one of these methods:

**Environment Variables (PowerShell)**:
```powershell
$env:AWS_ACCESS_KEY_ID = "your_access_key"
$env:AWS_SECRET_ACCESS_KEY = "your_secret_key"
$env:AWS_DEFAULT_REGION = "us-west-2"
```

**AWS CLI Profile**:
```powershell
aws configure --profile myprofile
```

Then set the profile:
```powershell
$env:AWS_PROFILE = "myprofile"
```

**IAM Roles** (if running on EC2):
Attach an IAM role to your EC2 instance with necessary permissions.

## Project Structure

```
demo-test/
├── main.tf                    # Main infrastructure resources (VPC, EC2, S3)
├── variable.tf                # Input variables with defaults
├── output.tf                  # Output values (IPs, bucket names, etc.)
├── backend.local.tf           # Local backend configuration (can be switched to S3)
├── .terraform/                # Terraform state files and plugins
├── terraform.tfstate          # Local state file
├── terraform.tfstate.backup   # State backup
├── .terraform.lock.hcl        # Provider version lock file
└── README.md                  # This file
```

## Input Variables

Customize the deployment by modifying `variable.tf` or creating a `terraform.tfvars` file:

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `region` | string | us-west-2 | AWS region to deploy resources |
| `vpc_cidr` | string | 10.0.0.0/16 | CIDR block for VPC |
| `public_subnet_cidr` | string | 10.0.0.0/24 | CIDR block for public subnet |
| `private_subnet_cidr` | string | 10.0.1.0/24 | CIDR block for private subnet |
| `availability_zone` | string | us-west-2a | Availability zone for subnets |
| `project_name` | string | demo | Project name for resource naming and tags |
| `common_tags` | map(string) | {Environment: dev, Owner: team} | Tags applied to all resources |
| `allowed_cidr` | string | 0.0.0.0/0 | CIDR for SSH access to web tier (restrict to your IP) |
| `app_port` | number | 8080 | Port for app tier service |
| `instance_type` | string | t3.micro | EC2 instance type (eligible for free tier) |
| `key_name` | string | "" | AWS key pair name for SSH access (optional) |

## Outputs

After deployment, the following outputs are available:

```hcl
web_public_ip          # Public IP of the web tier EC2 instance
web_instance_id        # Instance ID of the web tier
app_private_ip         # Private IP of the app tier EC2 instance
vpc_id                 # VPC ID
s3_bucket_name         # S3 bucket name for Terraform state
s3_bucket_arn          # S3 bucket ARN
s3_bucket_region       # S3 bucket region
```

## Quick Start

### 1. Initialize Terraform

```powershell
cd C:\SAURABH_WORKSPACE\terraform\demo-test
terraform init
```

### 2. Create a Plan

```powershell
terraform plan -out=tfplan
```

Review the plan output to verify all resources to be created.

### 3. Apply the Configuration

```powershell
terraform apply tfplan
```

This will:
- Create the VPC with public and private subnets
- Set up Internet Gateway and NAT Gateway
- Create security groups for both tiers
- Launch EC2 instances with user data scripts
- Create and configure the S3 bucket for state storage
- Output resource details including IPs

### 4. Access the Web Tier

Once deployment completes, access the web server via the public IP:

```powershell
# Get the public IP
terraform output web_public_ip

# Open in browser or use curl
curl http://<web_public_ip>
```

Expected response: "demo - Web Tier - Served from ip-10-0-0-xxx.us-west-2.compute.internal"

## Usage Examples

### View Current Infrastructure

```powershell
terraform show
```

### Check State

```powershell
terraform state list
terraform state show aws_instance.web
```

### Update a Variable

Create `terraform.tfvars`:

```hcl
project_name       = "myapp"
allowed_cidr        = "203.0.113.5/32"  # Your IP
instance_type       = "t3.small"
key_name            = "my-key-pair"
```

Then apply:

```powershell
terraform plan -out=tfplan
terraform apply tfplan
```

### Destroy All Resources

```powershell
terraform destroy
```

## Security Considerations

### Current Configuration (For Testing/Development)

⚠️ **The default configuration allows SSH from anywhere (0.0.0.0/0)**. This is suitable for testing but NOT for production.

### Recommended for Production

1. **Restrict SSH Access**: Set `allowed_cidr` to your specific IP or VPN CIDR:
   ```hcl
   allowed_cidr = "203.0.113.5/32"
   ```

2. **Use SSH Key Pair**: Always set a `key_name` instead of leaving it empty:
   ```hcl
   key_name = "my-production-key"
   ```

3. **Enable S3 Encryption**: Uncomment the S3 backend block in `main.tf` to use encrypted remote state.

4. **Use Private Link / VPN**: Consider bastion hosts or VPN for accessing private resources.

5. **Enable VPC Flow Logs**: Add VPC Flow Logs for traffic monitoring.

6. **Review Security Group Rules**: Ensure each tier only has the minimum required permissions.

## Troubleshooting

### Error: "Unable to access object in S3 bucket" (403 Forbidden)

**Cause**: S3 backend is configured but the bucket doesn't exist or credentials lack access.

**Solution**: 
- Check that AWS credentials are configured correctly
- The S3 bucket is automatically created by this Terraform config in AWS
- If using the remote S3 backend, ensure the bucket exists before `terraform init`

### Error: "No valid credential sources found"

**Cause**: AWS credentials are not configured.

**Solution**:
```powershell
# Check if AWS CLI can access credentials
aws sts get-caller-identity

# If not, set environment variables
$env:AWS_ACCESS_KEY_ID = "your_key"
$env:AWS_SECRET_ACCESS_KEY = "your_secret"
```

### Error: "availability_zone is not available"

**Cause**: The specified AZ doesn't exist in your region.

**Solution**:
```powershell
# List available AZs
aws ec2 describe-availability-zones --region us-west-2

# Update in terraform.tfvars or variable.tf
availability_zone = "us-west-2b"
```

### EC2 Instances Not Getting Public IP (Web Tier)

**Cause**: `map_public_ip_on_launch` is not set or instance wasn't associated properly.

**Solution**: Reapply the configuration:
```powershell
terraform apply
```

## Cost Estimation

**Free Tier Eligible** (first 12 months with AWS Free Tier):
- 1 x t3.micro EC2 instance (750 hours/month)
- 1 x NAT Gateway ($32/month after free tier)
- S3 bucket storage (5 GB free)
- 1 x EIP ($0.005/hour unused)

**Estimated Monthly Cost** (without free tier):
- 2 x t3.micro: ~$7
- 1 x NAT Gateway: ~$32
- 1 x EIP (if unused): ~$3.60
- S3 Storage: Minimal (~$0.02)
- **Total: ~$42/month**

To minimize costs, destroy resources when not in use:
```powershell
terraform destroy
```

## Backend Configuration

### Local Backend (Current)

State is stored locally in `terraform.tfstate`. Good for development.

### S3 Remote Backend (Production)

To switch to S3 backend:

1. Edit `backend.local.tf` or remove it
2. Uncomment the S3 backend block in `main.tf`:
   ```hcl
   terraform {
     backend "s3" {
       bucket = "demo-terraform-state-<account-id>"
       key    = "terraform.tfstate"
       region = "us-west-2"
       encrypt = true
       dynamodb_table = "terraform-locks"
     }
   }
   ```

3. Run:
   ```powershell
   terraform init -migrate-state
   ```

## Best Practices Implemented

✅ Infrastructure as Code (IaC) - All infrastructure defined in code  
✅ Modular Design - Separate files for main, variables, outputs  
✅ Tagging Strategy - All resources tagged for billing and organization  
✅ Security Groups - Least-privilege network access  
✅ State Management - S3 bucket for secure state storage  
✅ Encryption - S3 bucket encryption enabled by default  
✅ Versioning - S3 bucket versioning for state backup  
✅ Documentation - Comprehensive README and code comments  

## Contributing

To modify this infrastructure:

1. Edit variables in `variable.tf` or create `terraform.tfvars`
2. Modify resources in `main.tf`
3. Run `terraform plan` to preview changes
4. Run `terraform apply` to deploy

## Support & Documentation

- [Terraform AWS Provider Docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS EC2 Documentation](https://docs.aws.amazon.com/ec2/)
- [Terraform CLI Docs](https://www.terraform.io/docs/cli/)

## License

This project is provided as-is for educational and development purposes.

## Authors

Created as a two-tier AWS infrastructure example with Terraform.

---

**Last Updated**: December 2025

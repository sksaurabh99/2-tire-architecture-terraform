/* Backend configuration moved to `backend.local.tf` for local testing.
   If you want to use the S3 backend again, restore the S3 block below
   and remove `backend.local.tf`. */

provider "aws" {
    region = var.region
}
#########################
# Networking / VPC
#########################

resource "aws_vpc" "this" {
    cidr_block           = var.vpc_cidr
    enable_dns_hostnames = true
    enable_dns_support   = true
    tags = merge(var.common_tags, { Name = "${var.project_name}-vpc" })
}

resource "aws_subnet" "public" {
    vpc_id                  = aws_vpc.this.id
    cidr_block              = var.public_subnet_cidr
    availability_zone       = var.availability_zone
    map_public_ip_on_launch = true
    tags = merge(var.common_tags, { Name = "${var.project_name}-public-subnet" })
}

resource "aws_subnet" "private" {
    vpc_id            = aws_vpc.this.id
    cidr_block        = var.private_subnet_cidr
    availability_zone = var.availability_zone
    tags = merge(var.common_tags, { Name = "${var.project_name}-private-subnet" })
}

resource "aws_internet_gateway" "igw" {
    vpc_id = aws_vpc.this.id
    tags = merge(var.common_tags, { Name = "${var.project_name}-igw" })
}

resource "aws_eip" "nat_eip" {
    tags = merge(var.common_tags, { Name = "${var.project_name}-nat-eip" })
}

resource "aws_nat_gateway" "nat" {
    allocation_id = aws_eip.nat_eip.id
    subnet_id     = aws_subnet.public.id
    tags = merge(var.common_tags, { Name = "${var.project_name}-nat" })

    depends_on = [aws_internet_gateway.igw]
}

resource "aws_route_table" "public_rt" {
    vpc_id = aws_vpc.this.id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.igw.id
    }
    tags = merge(var.common_tags, { Name = "${var.project_name}-public-rt" })
}

resource "aws_route_table_association" "public_assoc" {
    subnet_id      = aws_subnet.public.id
    route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table" "private_rt" {
    vpc_id = aws_vpc.this.id
    route {
        cidr_block     = "0.0.0.0/0"
        nat_gateway_id = aws_nat_gateway.nat.id
    }
    tags = merge(var.common_tags, { Name = "${var.project_name}-private-rt" })
}

resource "aws_route_table_association" "private_assoc" {
    subnet_id      = aws_subnet.private.id
    route_table_id = aws_route_table.private_rt.id
}

#########################
# Security groups
#########################

resource "aws_security_group" "web_sg" {
    name        = "${var.project_name}-web-sg"
    description = "Allow HTTP/HTTPS and SSH"
    vpc_id      = aws_vpc.this.id

    ingress {
        description      = "HTTP"
        from_port        = 80
        to_port          = 80
        protocol         = "tcp"
        cidr_blocks      = ["0.0.0.0/0"]
    }

    ingress {
        description = "SSH from admin"
        from_port   = 22
        to_port     = 22
        protocol    = "tcp"
        cidr_blocks = [var.allowed_cidr]
    }

    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }

    tags = merge(var.common_tags, { Name = "${var.project_name}-web-sg" })
}

resource "aws_security_group" "app_sg" {
    name        = "${var.project_name}-app-sg"
    description = "Allow traffic from web tier only"
    vpc_id      = aws_vpc.this.id

    ingress {
        description      = "App from Web"
        from_port        = var.app_port
        to_port          = var.app_port
        protocol         = "tcp"
        security_groups  = [aws_security_group.web_sg.id]
    }

    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }

    tags = merge(var.common_tags, { Name = "${var.project_name}-app-sg" })
}

#########################
# Compute: web and app instances
#########################

data "aws_ami" "linux" {
    most_recent = true
    owners      = ["137112412989"] # Amazon
    filter {
        name   = "name"
        values = ["amzn2-ami-hvm-*-x86_64-gp2"]
    }
}

resource "aws_instance" "web" {
    ami                    = data.aws_ami.linux.id
    instance_type          = var.instance_type
    subnet_id              = aws_subnet.public.id
    vpc_security_group_ids = [aws_security_group.web_sg.id]
    key_name               = var.key_name
    associate_public_ip_address = true

    user_data = <<-EOF
                            #!/bin/bash
                            yum update -y
                            yum install -y nginx
                            systemctl enable nginx
                            cat > /usr/share/nginx/html/index.html <<-HTML
                            <html><body><h1>${var.project_name} - Web Tier</h1><p>Served from $(hostname -f)</p></body></html>
                            HTML
                            systemctl start nginx
                            EOF

    tags = merge(var.common_tags, { Name = "${var.project_name}-web" })
}

resource "aws_instance" "app" {
    ami                    = data.aws_ami.linux.id
    instance_type          = var.instance_type
    subnet_id              = aws_subnet.private.id
    vpc_security_group_ids = [aws_security_group.app_sg.id]
    key_name               = var.key_name
    associate_public_ip_address = false

    user_data = <<-EOF
                            #!/bin/bash
                            yum update -y
                            yum install -y python3
                    cat > /home/ec2-user/app.py <<PY
    from http.server import BaseHTTPRequestHandler, HTTPServer
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
        self.send_response(200)
        self.send_header('Content-type','text/html')
        self.end_headers()
        self.wfile.write(b"<html><body><h1>App Tier</h1></body></html>")

    if __name__ == '__main__':
        server = HTTPServer(('0.0.0.0', ${var.app_port}), Handler)
        server.serve_forever()
    PY
                    python3 /home/ec2-user/app.py &
                            EOF

    tags = merge(var.common_tags, { Name = "${var.project_name}-app" })
}

data "aws_caller_identity" "current" {}

#########################
# S3 Bucket for Terraform State
#########################

resource "aws_s3_bucket" "terraform_state" {
    bucket = "${var.project_name}-terraform-state-${data.aws_caller_identity.current.account_id}"
    tags   = merge(var.common_tags, { Name = "${var.project_name}-state-bucket" })
}

resource "aws_s3_bucket_versioning" "terraform_state" {
    bucket = aws_s3_bucket.terraform_state.id
    versioning_configuration {
        status = "Enabled"
    }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
    bucket = aws_s3_bucket.terraform_state.id

    rule {
        apply_server_side_encryption_by_default {
            sse_algorithm = "AES256"
        }
    }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
    bucket = aws_s3_bucket.terraform_state.id

    block_public_acls       = true
    block_public_policy     = true
    ignore_public_acls      = true
    restrict_public_buckets = true
}


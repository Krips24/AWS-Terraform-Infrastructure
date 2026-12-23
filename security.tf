
# Security Group

resource "aws_default_security_group" "main" {
  vpc_id = aws_vpc.main.id

  # Empty ingress and egress rules.
  # Terraform will remove the default security group's rules.

  tags = {
    Name = "${var.project_name}-default-sg-restricted"
  }
}

resource "aws_security_group" "ec2_ssm" {
  name        = "${var.project_name}-ec2-ssm-sg"
  description = "Secure access for EC2 through AWS Systems Manager"
  vpc_id      = aws_vpc.main.id

  # No inbound rules: no direct SSH or public application access.

  egress {
    description = "Allow HTTPS outbound for Systems Manager"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ec2-ssm-sg"
  }
}

# IAM Role trusted by EC2
resource "aws_iam_role" "ec2_ssm" {
  name = "${var.project_name}-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Name = "${var.project_name}-ec2-ssm-role"
  }
}

# Permissions required for Systems Manager managed instances
resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ec2_ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance Profile attaches the IAM role to EC2
resource "aws_iam_instance_profile" "ec2_ssm" {
  name = "${var.project_name}-ec2-ssm-profile"
  role = aws_iam_role.ec2_ssm.name
}

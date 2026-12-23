
# Find the latest Amazon Linux 2023 x86_64 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

# EC2 instance
resource "aws_instance" "main" {
  #checkov:skip=CKV_AWS_135:T3 instances are EBS-optimized by default; explicitly setting this attribute causes unnecessary instance replacement.
  #checkov:skip=CKV_AWS_88:Public IP retained for SSM connectivity without NAT Gateway or paid VPC endpoints. No inbound security-group rules are permitted.
  #checkov:skip=CKV_AWS_126:Basic monitoring is sufficient for this low-cost lab instance. Detailed monitoring incurs additional CloudWatch charges.
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"
  monitoring    = false

  subnet_id                   = aws_subnet.public["ap-south-1a"].id
  vpc_security_group_ids      = [aws_security_group.ec2_ssm.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2_ssm.name
  associate_public_ip_address = true

  # Require IMDSv2
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # Encrypted root volume
  root_block_device {
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  # Ensure SSM permissions are attached before EC2 creation
  depends_on = [
    aws_iam_role_policy_attachment.ssm_core
  ]

  tags = {
    Name = "${var.project_name}-ec2"
    Tier = "Compute"
  }
}

output "vpc_id" {
  description = "Created VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

output "availability_zones" {
  description = "Selected Availability Zones"
  value       = local.availability_zones
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value = {
    for az, subnet in aws_subnet.public :
    az => subnet.id
  }
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value = {
    for az, subnet in aws_subnet.private :
    az => subnet.id
  }
}

output "ec2_security_group_id" {
  description = "Security Group ID for EC2"
  value       = aws_security_group.ec2_ssm.id
}

output "ec2_iam_role_arn" {
  description = "IAM Role ARN for EC2"
  value       = aws_iam_role.ec2_ssm.arn
}

output "ec2_instance_profile_name" {
  description = "Instance Profile name for EC2"
  value       = aws_iam_instance_profile.ec2_ssm.name
}

output "vpc_flow_log_id" {
  description = "VPC Flow Log ID"
  value       = aws_flow_log.main.id
}

output "vpc_flow_log_group" {
  description = "CloudWatch Log Group for VPC Flow Logs"
  value       = aws_cloudwatch_log_group.vpc_flow_logs.name
}

# EC2 Outputs
output "ec2_instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.main.id
}

output "ec2_public_ip" {
  description = "EC2 public IPv4 address"
  value       = aws_instance.main.public_ip
}

output "ec2_private_ip" {
  description = "EC2 private IPv4 address"
  value       = aws_instance.main.private_ip
}

output "ec2_ami_id" {
  description = "Amazon Linux 2023 AMI ID"
  value       = data.aws_ami.amazon_linux.id
}

# Security Decisions

## 1. EC2 Access

- Instance: Amazon Linux 2023 (`t3.micro`)
- Access method: AWS Systems Manager Session Manager
- SSH inbound access: Disabled
- Security Group ingress: No inbound rules
- Outbound access: HTTPS (TCP 443)
- Instance IAM role: AmazonSSMManagedInstanceCore
- Metadata service: IMDSv2 required

## 2. Storage Encryption

- EC2 root volume: 30 GB gp3, encrypted
- Delete on termination: Enabled
- CloudWatch Logs: AWS-owned default encryption
- Customer-managed KMS key: Not configured
- Reason: Minimize recurring costs and operational overhead.
- Trade-off: No customer-managed key policies or independent key revocation.

## 3. Network Security

- VPC: Dedicated project VPC
- Availability Zones: ap-south-1a and ap-south-1b
- Public subnet automatic public IP assignment: Disabled
- EC2 public IPv4: Explicitly associated
- Default Security Group: Ingress and egress rules removed
- Private subnets: No NAT Gateway configured

## 4. VPC Flow Logs

- Traffic capture: ALL
- Destination: CloudWatch Logs
- Retention: 365 days
- Cost consideration: Monitor ingestion and storage charges.

## 5. Terraform State Security

- Backend: Amazon S3
- Encryption: AES-256
- Versioning: Enabled
- Public access: Fully blocked
- State locking: Native S3 lockfile
- State files and backups: Excluded from Git

## 6. Cost and Operational Trade-offs

This is a personal learning environment.

- Avoid unnecessary always-on infrastructure.
- Monitor EC2, EBS, public IPv4 and CloudWatch costs.
- Review resources before cleanup.
- Keep AWS credentials and state files out of source control.
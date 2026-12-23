# Security Decisions

## CloudWatch Logs Encryption

- Service: Amazon CloudWatch Logs
- Encryption: AWS-owned encryption keys (default encryption at rest).
- Customer-managed KMS key: Not configured.
- Reason: Minimize recurring costs and operational overhead for this personal learning environment.
- Trade-off: No customer-managed key policies, independent key rotation controls, or customer-managed key revocation.

## Security Group Attachment

- Security Group: `aws-infrastructure-ec2-ssm-sg`
- Current status: Created but not attached.
- Reason: EC2 compute layer has not yet been deployed.
- Resolution: Attach the Security Group to the EC2 instance in the compute stage.

## Log Retention

- CloudWatch Flow Logs retention: 365 days.
- Cost consideration: Monitor ingestion and storage charges.
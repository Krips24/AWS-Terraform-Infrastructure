# AWS Infrastructure as Code with Terraform

A hands-on AWS infrastructure engineering project focused on secure, repeatable, and cost-conscious cloud infrastructure provisioning using Terraform.

This project provisions a multi-AZ VPC, public and private subnets, an EC2 instance, secure access through AWS Systems Manager, VPC Flow Logs, and remote Terraform state management using Amazon S3.

## Project objectives

- Provision AWS infrastructure using Infrastructure as Code.
- Build a secure and segmented VPC architecture.
- Apply least-privilege IAM and network security controls.
- Access EC2 without exposing SSH.
- Centralize network traffic logging.
- Manage Terraform state remotely with S3 versioning and locking.
- Prepare the infrastructure for automated CI/CD.

## Architecture

```mermaid
flowchart TB
    Internet((Internet))

    subgraph AWS["AWS Account - ap-south-1"]
        subgraph VPC["VPC - 10.0.0.0/16"]
            IGW[Internet Gateway]

            subgraph AZ1["Availability Zone ap-south-1a"]
                PUB1[Public Subnet]
                PRIV1[Private Subnet]
                EC2[EC2 - Amazon Linux 2023]
            end

            subgraph AZ2["Availability Zone ap-south-1b"]
                PUB2[Public Subnet]
                PRIV2[Private Subnet]
            end

            SG[Security Group - No Inbound Rules]
            IAM[IAM Instance Profile]
            SSM[AWS Systems Manager]
            FL[VPC Flow Logs]
            CW[CloudWatch Log Group]
        end

        S3[(S3 Terraform State)]
    end

    Internet --> IGW
    IGW --> PUB1
    IGW --> PUB2
    PUB1 --> EC2
    EC2 --- SG
    EC2 --- IAM
    EC2 --> SSM
    VPC --> FL
    FL --> CW
    Terraform[Terraform CLI] --> S3
```

## Infrastructure components

| Component          | Implementation                   |
| ------------------ | -------------------------------- |
| AWS Region         | Mumbai (`ap-south-1`)            |
| VPC CIDR           | `10.0.0.0/16`                    |
| Availability Zones | Two                              |
| Public subnets     | Two                              |
| Private subnets    | Two                              |
| Internet Gateway   | One                              |
| Compute            | Amazon Linux 2023, `t3.micro`    |
| Root storage       | 30 GB encrypted gp3              |
| Instance access    | AWS Systems Manager              |
| Security Group     | No inbound rules; HTTPS outbound |
| Instance metadata  | IMDSv2 required                  |
| Network monitoring | VPC Flow Logs                    |
| Log destination    | CloudWatch Logs                  |
| Log retention      | 365 days                         |
| Terraform backend  | Amazon S3                        |
| State locking      | Native S3 lockfile               |

## Security implementation

### Network security

- Separate public and private subnets across two Availability Zones.
- Automatic public IP assignment disabled on public subnets.
- No inbound SSH access to EC2.
- Restricted default VPC security group.
- Private subnets have no NAT Gateway or internet route.

### Identity and access

- Dedicated EC2 IAM role.
- `AmazonSSMManagedInstanceCore` attached to the instance role.
- Session Manager used for administrative access.

### Compute security

- Encrypted EBS root volume.
- IMDSv2 enforced.
- No SSH key pair required for Session Manager access.

### State security

- S3 remote backend.
- S3 versioning enabled.
- AES-256 server-side encryption.
- S3 public access fully blocked.
- Native state locking with `use_lockfile = true`.

See [SECURITY-DECISIONS.md](SECURITY-DECISIONS.md) for implementation details and trade-offs.

## Repository structure

```text
aws-terraform-infrastructure/
├── .gitignore
├── .terraform.lock.hcl
├── backend.tf
├── ec2.tf
├── flow-logs.tf
├── main.tf
├── outputs.tf
├── provider.tf
├── security.tf
├── variables.tf
├── versions.tf
├── SECURITY-DECISIONS.md
└── README.md
```

## Prerequisites

- AWS account with appropriately scoped IAM permissions.
- AWS CLI v2.
- Terraform CLI (version 1.5 or later).
- Git.
- Checkov.
- Session Manager plugin for local Session Manager access.

## Deployment

### Clone the repository

```bash
git clone https://github.com/Krips24/AWS-Terraform-Infrastructure.git
cd AWS-Terraform-Infrastructure
```

### Configure AWS authentication

```bash
aws login --remote --region ap-south-1
aws sts get-caller-identity
```

### Initialize Terraform

```bash
terraform init
```

### Format and validate

```bash
terraform fmt -check -recursive
terraform validate
```

### Run a security scan

```bash
checkov -d . --framework terraform
```

### Review the infrastructure plan

```bash
terraform plan
```

Deploy only after reviewing the plan:

```bash
terraform apply
```

**Important:** The current backend configuration references the author's S3 state bucket. Anyone reusing this repository must configure their own S3 backend bucket before running `terraform init`. Never use another person's state bucket.

## Accessing EC2 through Session Manager

Retrieve the instance ID:

```bash
terraform output ec2_instance_id
```

Connect:

```bash
aws ssm start-session --target <INSTANCE_ID>
```

No inbound SSH rule is required.

## Terraform remote state

Terraform state is stored remotely in Amazon S3.

- Region: `ap-south-1`
- Encryption: Enabled
- Versioning: Enabled
- Public access: Blocked
- State locking: `use_lockfile = true`

The backend bucket is created and secured separately from the infrastructure managed by this Terraform configuration.

Never commit Terraform state files, credentials, or secret values to source control.

## Cost considerations

This is a personal learning environment, not a zero-cost deployment.

Potential billable resources include:

- EC2 instance runtime.
- 30 GB gp3 EBS volume.
- Public IPv4 address.
- VPC Flow Logs ingestion.
- CloudWatch Logs storage and retention.
- S3 storage and requests.

The architecture intentionally avoids a NAT Gateway to reduce recurring costs.

Monitor AWS billing and remove resources when they are no longer needed.

## Validation and testing

Completed validation during development includes:

- Terraform formatting and validation.
- Successful infrastructure deployment.
- Terraform plan reporting no infrastructure changes.
- EC2 instance running successfully.
- Session Manager registration and connection.
- S3 remote state initialization and verification.
- Checkov security scanning during development.

## Roadmap

- [x] Multi-AZ VPC and subnet architecture
- [x] Internet Gateway and route tables
- [x] Security Groups and IAM roles
- [x] EC2 provisioning
- [x] Systems Manager access
- [x] VPC Flow Logs
- [x] S3 remote state and locking
- [x] GitHub repository
- [ ] GitHub Actions CI/CD
- [ ] AWS OIDC authentication
- [ ] Automated Terraform plan on pull requests
- [ ] Automated security checks
- [ ] Infrastructure testing and failure scenarios
- [ ] Final architecture and cost documentation

## Author

**Krapansh Shrivastava**

Full Stack Developer | DevOps Engineer | AWS Cloud Enthusiast

- GitHub: [https://github.com/Krips24](https://github.com/Krips24)
- LinkedIn: [https://www.linkedin.com/in/krapanshshrivastava/](https://www.linkedin.com/in/krapanshshrivastava/)
- Portfolio: [https://krapansh-portfolio.vercel.app/](https://krapansh-portfolio.vercel.app/)

---

Built as a practical AWS Cloud Engineering portfolio project.

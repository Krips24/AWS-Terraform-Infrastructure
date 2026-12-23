# AWS Infrastructure on Terraform

\<p align="center">
&#x20; \<strong>Secure. Repeatable. Cost-conscious.\</strong>
&#x20; \<br/>
&#x20; Infrastructure as Code on Amazon Web Services, built with Terraform.
&#x20; \<br/>\<br/>
&#x20; \<img src="[https://img.shields.io/badge/AWS-ap--south--1-FF9900?logo=amazonaws&logoColor=white](https://img.shields.io/badge/AWS-ap--south--1-FF9900?logo=amazonaws\&logoColor=white)" />
&#x20; \<img src="[https://img.shields.io/badge/Terraform-1.16-7B42BC?logo=terraform&logoColor=white](https://img.shields.io/badge/Terraform-1.16-7B42BC?logo=terraform\&logoColor=white)" />
&#x20; \<img src="[https://img.shields.io/badge/OS-Amazon%20Linux%202023-232F3E?logo=amazonaws](https://img.shields.io/badge/OS-Amazon%20Linux%202023-232F3E?logo=amazonaws)" />
&#x20; \<img src="[https://img.shields.io/badge/Status-In%20Progress-blue](https://img.shields.io/badge/Status-In%20Progress-blue)" />
\</p>

---

A personal cloud engineering project focused on designing and provisioning secure AWS infrastructure using Terraform.

The goal is simple: build infrastructure that is **reproducible, secure, observable and maintainable** — not just resources that work.

## At a glance

|                    |                                      |
| :----------------- | :----------------------------------- |
| **Cloud provider** | AWS                                  |
| **Region**         | Mumbai (`ap-south-1`)                |
| **Networking**     | VPC, 2 AZs, 4 subnets                |
| **Compute**        | EC2 · Amazon Linux 2023 · `t3.micro` |
| **Access**         | AWS Systems Manager                  |
| **Monitoring**     | VPC Flow Logs · CloudWatch           |
| **Infrastructure** | Terraform                            |
| **Remote state**   | S3 · Versioning · Native locking     |

## Architecture

The infrastructure is split into a network layer, compute layer and AWS management services.

```mermaid
%%{init: {'theme':'base','themeVariables':{'primaryColor':'#EAF2FF','primaryTextColor':'#172B4D','primaryBorderColor':'#5276A7','lineColor':'#718096','secondaryColor':'#E9F7F1','tertiaryColor':'#F3F4F6','fontFamily':'Arial'}}}%%
flowchart TB

    Internet(("Internet"))

    subgraph AWS["AWS ACCOUNT · ap-south-1"]
        direction TB

        subgraph NETWORK["NETWORK · VPC 10.0.0.0/16"]
            direction TB
            IGW["Internet Gateway"]

            subgraph AZ1["Availability Zone · ap-south-1a"]
                direction LR
                PUB1["Public subnet"]
                EC2["EC2 · t3.micro<br/>Amazon Linux 2023"]
                PRIV1["Private subnet"]
                PUB1 --> EC2
            end

            subgraph AZ2["Availability Zone · ap-south-1b"]
                direction LR
                PUB2["Public subnet"]
                PRIV2["Private subnet"]
            end

            IGW --> PUB1
            IGW --> PUB2
        end

        subgraph SECURITY["COMPUTE SECURITY"]
            direction LR
            SG["Security Group<br/>No inbound · HTTPS outbound"]
            ROLE["IAM Instance Profile"]
            SSM["Systems Manager<br/>Session Manager"]
        end

        subgraph OBSERVABILITY["OBSERVABILITY"]
            direction LR
            FLOW["VPC Flow Logs"]
            CW["CloudWatch Log Group<br/>365-day retention"]
            FLOW --> CW
        end

        subgraph STATE["TERRAFORM STATE"]
            direction LR
            TF["Terraform CLI"]
            S3[("Amazon S3<br/>Encrypted · Versioned · Locked")]
            TF --> S3
        end

        EC2 -.-> SG
        EC2 -.-> ROLE
        EC2 -->|"HTTPS · 443"| SSM
        NETWORK -.-> FLOW
    end

    Internet --> IGW

    classDef network fill:#EAF2FF,stroke:#5276A7,color:#172B4D,stroke-width:1.5px;
    classDef compute fill:#DCEAFE,stroke:#2563EB,color:#172B4D,stroke-width:2px;
    classDef security fill:#E9F7F1,stroke:#299764,color:#174D35;
    classDef monitoring fill:#FFF4DF,stroke:#D69E36,color:#62430D;
    classDef state fill:#F1EAFE,stroke:#8762C5,color:#40276B;

    class IGW,PUB1,PUB2,PRIV1,PRIV2 network;
    class EC2 compute;
    class SG,ROLE,SSM security;
    class FLOW,CW monitoring;
    class TF,S3 state;
```

\<sub>Note: EC2 runs in the public subnet with an explicitly associated public IPv4 address. The security group has no inbound rules. Private subnets have no NAT Gateway or internet route. Terraform state is stored outside the VPC in S3.\</sub>

## What has been implemented

| Area               | Implementation                                    |
| ------------------ | ------------------------------------------------- |
| VPC                | Custom `10.0.0.0/16` network                      |
| Subnetting         | Public and private subnets across two AZs         |
| Routing            | Internet Gateway and separate route tables        |
| Compute            | Amazon Linux 2023 EC2 instance                    |
| Remote access      | Session Manager, no SSH ingress                   |
| IAM                | Dedicated EC2 role and instance profile           |
| Security           | IMDSv2, encrypted EBS, restricted security groups |
| Traffic monitoring | VPC Flow Logs to CloudWatch                       |
| State management   | S3 backend with versioning and native locking     |

## Security decisions

A few deliberate choices shape this architecture:

- **No SSH exposure:** administrative access through Systems Manager.
- **Least privilege:** dedicated IAM roles rather than broad permissions.
- **IMDSv2:** token-based instance metadata access is required.
- **Encrypted storage:** encrypted gp3 root volume.
- **Network visibility:** VPC Flow Logs capture all traffic.
- **Protected state:** remote S3 state with versioning, encryption and locking.
- **Cost awareness:** no NAT Gateway or unnecessary always-on networking services.

See [SECURITY-DECISIONS.md](SECURITY-DECISIONS.md) for the reasoning and trade-offs.

## Repository layout

```text
.
├── backend.tf          # S3 remote state configuration
├── ec2.tf              # EC2 instance and AMI lookup
├── flow-logs.tf        # VPC Flow Logs and CloudWatch
├── main.tf             # VPC, subnets and routing
├── outputs.tf          # Infrastructure outputs
├── provider.tf         # AWS provider and default tags
├── security.tf         # IAM roles and security groups
├── variables.tf        # Configurable inputs
├── versions.tf         # Terraform and provider versions
├── SECURITY-DECISIONS.md
└── README.md
```

## Getting started

**Requirements:** Terraform, AWS CLI v2, Git, Checkov and the Session Manager plugin.

### 1. Clone

```bash
git clone https://github.com/Krips24/AWS-Terraform-Infrastructure.git
cd AWS-Terraform-Infrastructure
```

### 2. Authenticate

```bash
aws login --remote --region ap-south-1
aws sts get-caller-identity
```

### 3. Initialize and validate

```bash
terraform init
terraform fmt -check -recursive
terraform validate
```

### 4. Security scan

```bash
checkov -d . --framework terraform
```

### 5. Review and deploy

```bash
terraform plan
terraform apply
```

Always review the plan before applying changes.

**Backend note:** the current backend configuration points to the author's S3 bucket. Configure your own S3 bucket before initializing a copy of this project. Never use another person's Terraform state bucket.

### Connect to EC2

```bash
terraform output ec2_instance_id
aws ssm start-session --target <INSTANCE_ID>
```

No SSH key or inbound SSH rule is required.

## Cost awareness

This is a learning environment, not a zero-cost deployment.

Potential charges include:

- EC2 instance runtime
- EBS storage
- Public IPv4 address
- CloudWatch Logs ingestion and retention
- S3 storage and requests

The infrastructure avoids a NAT Gateway to reduce recurring costs. Resources and billing should be monitored, and unused infrastructure should be removed.

## About

**Krapansh Shrivastava**
Full Stack Developer · DevOps Engineer · AWS Cloud

[GitHub](https://github.com/Krips24) · [LinkedIn](https://www.linkedin.com/in/krapanshshrivastava/) · [Portfolio](https://krapansh-portfolio.vercel.app/)

---

\<p align="center">
&#x20; \<sub>Built to learn, engineer and document real-world AWS infrastructure practices.\</sub>
\</p>

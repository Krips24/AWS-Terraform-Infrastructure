<h1 align="center">☁️ AWS Infrastructure as Code with Terraform</h1>

<p align="center">
  <strong>A private, monitored corner of the cloud, built entirely from code.</strong><br>
  No clicking through dashboards. No open SSH door. Every piece is written down, reviewable and repeatable.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Cloud-AWS_Mumbai-FF9900?style=for-the-badge" alt="AWS Mumbai">
  <img src="https://img.shields.io/badge/Terraform-1.16-7B42BC?style=for-the-badge&logo=terraform&logoColor=white" alt="Terraform 1.16">
  <img src="https://img.shields.io/badge/SSH_Ports_Open-0-16A34A?style=for-the-badge" alt="Zero open SSH ports">
  <img src="https://img.shields.io/badge/Remote_State-S3-569A31?style=for-the-badge&logo=amazons3&logoColor=white" alt="S3 Remote State">
  <img src="https://img.shields.io/badge/AWS_OIDC-GitHub_Actions-2088FF?style=for-the-badge&logo=githubactions&logoColor=white" alt="GitHub Actions OIDC">
  <img src="https://img.shields.io/badge/KMS-Encryption-CC0000?style=for-the-badge" alt="KMS Encryption">
  <img src="https://img.shields.io/badge/Scanned_with-Checkov-4B32C3?style=for-the-badge" alt="Checkov">
</p>

<p align="center">
  <a href="#-the-30-second-story">The story</a> ·
  <a href="#️-the-big-picture">Architecture</a> ·
  <a href="#-security">Security</a> ·
  <a href="#️-from-code-to-cloud">Workflow</a> ·
  <a href="#-run-it-yourself">Run it</a>
</p>

---

## 🎬 The 30-second story

**New to the cloud?** Think of this project as constructing a secure office building, where the blueprint *is* the builder.

```mermaid
flowchart LR
    A["📝 I write a<br/>blueprint"] --> B["🤖 A robot builder<br/>reads it"]
    B --> C["🏢 A secure building<br/>appears in the cloud"]
    C --> D["📹 Cameras record<br/>who comes and goes"]

    classDef a fill:#dbeafe,stroke:#2563eb,color:#1e3a8a,stroke-width:2px
    classDef b fill:#ede9fe,stroke:#7c3aed,color:#4c1d95,stroke-width:2px
    classDef c fill:#dcfce7,stroke:#16a34a,color:#14532d,stroke-width:2px
    classDef d fill:#fef3c7,stroke:#d97706,color:#78350f,stroke-width:2px
    class A a
    class B b
    class C c
    class D d
```

| In plain English | In AWS language |
|:--|:--|
| 📝 The blueprint | Terraform code |
| 🏙️ Your own fenced plot of land | VPC (Virtual Private Cloud) |
| 🏘️ Two separate neighbourhoods (only one has a computer in it today) | Availability Zones |
| 🚪 Rooms facing the street, and rooms at the back | Public and private subnets |
| 💻 The computer doing the work | EC2 instance |
| 💂 The guard at the door | Security Group |
| 🪪 The staff ID card | IAM role |
| 📞 An intercom, so the front door never has to open | Systems Manager |
| 📹 The visitor log | VPC Flow Logs and CloudWatch |
| 🗄️ The locked cabinet holding the building records | S3 remote state |

---

## 🏗️ The big picture

<p align="center">
  <img src="docs/architecture.svg" alt="AWS architecture and GitHub Actions workflow" width="100%">
</p>

> **Availability:** the network spans two Availability Zones for architectural separation. The current compute deployment uses one EC2 instance and does not provide application-level high availability.

> **Private subnets:** they have no internet route or NAT Gateway. They retain local VPC connectivity.

---

## 🔐 Security

### The front door stays shut

Most servers are managed over SSH, which means leaving a port open for people to knock on. Here, **the server calls out, and nobody can call in.**

```mermaid
sequenceDiagram
    autonumber
    actor Admin as 👨‍💻 Admin
    participant SSM as 📞 Systems Manager
    participant EC2 as 💻 EC2 Server

    EC2->>SSM: SSM Agent calls out over HTTPS (443) via the Internet Gateway
    Admin->>SSM: Signs in and asks for a session
    SSM->>SSM: Checks IAM permissions
    SSM-->>EC2: Passes the request down the open line
    EC2-->>Admin: Secure terminal, relayed through SSM
    Note over Admin,EC2: No SSH keys. No port 22. No inbound rules.
```

### What gets through?

```mermaid
flowchart LR
    BAD(["🕵️ Stranger on<br/>the internet"])
    SG{"💂 Security Group"}
    EC2["💻 EC2 Server"]
    OUT["📞 AWS services"]

    BAD -->|"❌ any inbound request"| SG
    EC2 -->|"✅ HTTPS 443 only"| SG
    SG -->|"allowed out"| OUT

    classDef bad fill:#fee2e2,stroke:#dc2626,color:#7f1d1d,stroke-width:2px
    classDef guard fill:#fef3c7,stroke:#d97706,color:#78350f,stroke-width:2px
    classDef good fill:#dcfce7,stroke:#16a34a,color:#14532d,stroke-width:2px
    class BAD bad
    class SG guard
    class EC2,OUT good
```

### Layers of protection

```mermaid
flowchart TB
    subgraph L1["🧱 Layer 1 · Network: no inbound access"]
        subgraph L2["🪪 Layer 2 · Identity: dedicated IAM role"]
            subgraph L3["🛡️ Layer 3 · Instance: IMDSv2 required"]
                DATA[("🔐 Layer 4 · Data<br/>Encrypted gp3 disk")]
            end
        end
    end

    classDef core fill:#dcfce7,stroke:#16a34a,color:#14532d,stroke-width:3px
    class DATA core
```

| Control | What is set up | Why it matters |
|:--|:--|:--|
| Server access | Session Manager | No SSH keys to lose or leak |
| Security Group | No ingress, egress on 443 only | Nothing can start a connection to the server |
| IAM | Dedicated EC2 role | The server has its own identity, with no stored access keys |
| Metadata | IMDSv2 required | Makes credential theft much harder |
| Disk | Encrypted gp3 volume | Data is unreadable at rest |
| Traffic records | Flow Logs for all traffic, kept 365 days | Each log is retained for up to 365 days |
| Log encryption | Customer-managed KMS key | Control over who can decrypt the logs |
| Terraform state | Encrypted, versioned, locked | Protected, recoverable, one change at a time |

📄 Trade-offs and reasoning: [SECURITY-DECISIONS.md](SECURITY-DECISIONS.md)

### Nothing happens unrecorded

```mermaid
flowchart LR
    T["🚦 Network traffic"] --> F["📹 VPC Flow Logs<br/>accepted and rejected"]
    F --> C["📊 CloudWatch Logs"]
    C --> R["🗓️ Kept for<br/>365 days"]

    classDef m fill:#fef3c7,stroke:#d97706,color:#78350f,stroke-width:2px
    class T,F,C,R m
```

### 🔑 Encryption at the logging layer

VPC Flow Logs are delivered to CloudWatch Logs, where a customer-managed AWS KMS key protects log data at rest.

```mermaid
flowchart LR
    VPC["🏙️ VPC traffic"] --> FLOW["📹 VPC Flow Logs"]
    FLOW --> CW["📊 CloudWatch Logs"]
    CW <-->|"Encrypt / Decrypt"| KMS["🔑 AWS KMS key"]
    CW --> RET["🗓️ 365-day retention"]

    classDef network fill:#dbeafe,stroke:#2563eb,color:#1e3a8a
    classDef security fill:#ede9fe,stroke:#7c3aed,color:#4c1d95
    classDef storage fill:#fef3c7,stroke:#d97706,color:#78350f
    class VPC,FLOW network
    class KMS security
    class CW,RET storage
```

| Control | Implementation |
|:--|:--|
| Encryption | Customer-managed AWS KMS key |
| Key type | Symmetric encryption |
| Key rotation | Enabled, automatic annual rotation |
| Key policy | CloudWatch Logs service principal with log-group-specific encryption context |
| Log retention | 365 days |
| Region | `ap-south-1` |

The key is managed through Terraform, with a 30-day deletion waiting period to reduce the risk of accidental permanent deletion. It must stay enabled for CloudWatch Logs to decrypt the data it protects.

---

## ⚙️ From code to cloud

Every change is checked and reviewed **before** it touches AWS.

```mermaid
flowchart LR
    A["📝 Write"] --> B["📦 init"]
    B --> C["🧹 fmt and<br/>validate"]
    C --> D["🔍 Checkov<br/>security scan"]
    D --> E["📋 plan"]
    E --> F{"👀 Looks right?"}
    F -->|"No"| A
    F -->|"Yes"| G["🚀 apply"]
    G --> H["☁️ Live"]

    classDef code fill:#dbeafe,stroke:#2563eb,color:#1e3a8a,stroke-width:2px
    classDef check fill:#fef3c7,stroke:#d97706,color:#78350f,stroke-width:2px
    classDef ship fill:#dcfce7,stroke:#16a34a,color:#14532d,stroke-width:2px
    class A,B code
    class C,D,E,F check
    class G,H ship
```

### Where the "memory" lives

Terraform keeps a record of what it has built, called **state**. It is stored in S3, not on a laptop.

```mermaid
flowchart LR
    CODE["📝 Code<br/>what I want"] --> TF{"🤖 Terraform<br/>compares"}
    STATE[("🗄️ S3 state<br/>what it built")] <--> TF
    REAL["☁️ AWS<br/>what exists"] <--> TF
    TF --> PLAN["📋 Plan<br/>only the difference"]

    classDef x fill:#ede9fe,stroke:#7c3aed,color:#4c1d95,stroke-width:2px
    class CODE,TF,STATE,REAL,PLAN x
```

### 🔐 GitHub Actions: passwordless AWS authentication

GitHub Actions authenticates with AWS IAM using OpenID Connect (OIDC). No long-lived AWS access keys are stored in GitHub secrets.

```mermaid
sequenceDiagram
    autonumber
    actor Dev as 👨‍💻 Developer
    participant GH as 📦 GitHub Actions
    participant OIDC as 🔐 GitHub OIDC
    participant IAM as 🪪 AWS IAM and STS
    participant TF as 🤖 Terraform
    participant AWS as ☁️ AWS

    Dev->>GH: Push to main
    GH->>OIDC: Request identity token
    OIDC-->>GH: Signed OIDC token
    GH->>IAM: Assume role with web identity
    IAM->>IAM: Validate repository and branch trust
    IAM-->>GH: Temporary AWS credentials
    GH->>TF: Initialize and plan
    TF->>AWS: Read state and current resources
    TF-->>GH: Terraform plan result
```

On every push to `main`, the workflow runs formatting and validation checks, a Checkov security scan, OIDC authentication, S3 backend initialization and a Terraform plan. The IAM trust policy is restricted to that branch.

> **Deployment policy:** GitHub Actions only validates and plans. Changes are applied manually after reviewing the plan.

---

## 🧰 Toolbox

| Area | Tools |
|:--|:--|
| Infrastructure as Code | Terraform 1.16 |
| Compute and networking | Amazon EC2, Amazon VPC, Internet Gateway, Route Tables |
| Access and identity | AWS IAM, Instance Profiles, AWS Systems Manager |
| Observability | VPC Flow Logs, Amazon CloudWatch Logs |
| Encryption | AWS KMS, encrypted EBS, S3 encryption |
| Remote state | Amazon S3, versioning, native state locking |
| CI/CD | GitHub Actions |
| Authentication | GitHub OIDC, AWS STS |
| Security scanning | Checkov |
| Version control | Git, GitHub |

<details>
<summary><strong>📁 Project structure</strong></summary>

```text
.
├── .github/
│   └── workflows/
│       └── terraform.yml       # Terraform CI/CD pipeline
├── docs/
│   └── architecture.svg        # Architecture diagram
├── backend.tf                  # S3 remote state configuration
├── provider.tf                 # AWS provider settings and default tags
├── versions.tf                 # Terraform and provider constraints
├── variables.tf                # Configurable inputs
├── main.tf                     # VPC, subnets and route tables
├── security.tf                 # Security groups and EC2 IAM access
├── ec2.tf                      # EC2 instance configuration
├── flow-logs.tf                # VPC Flow Logs, CloudWatch and KMS
├── outputs.tf                  # Infrastructure outputs
├── .terraform.lock.hcl         # Locked provider versions
├── .gitignore
├── SECURITY-DECISIONS.md       # Security decisions and trade-offs
└── README.md
```

</details>

---

## 📊 Implementation summary

The infrastructure has been deployed and verified in AWS Mumbai (`ap-south-1`).

| Component | Implementation | Status |
|:--|:--|:--|
| VPC | `10.0.0.0/16` | Deployed |
| Availability Zones | 2 | Deployed |
| Public subnets | 2 | Deployed |
| Private subnets | 2 | Deployed |
| EC2 | `t3.micro`, Amazon Linux 2023 | Running |
| SSH access | No inbound SSH rules | Verified |
| Session Manager | Secure remote access | Verified |
| EBS | Encrypted gp3 volume | Deployed |
| VPC Flow Logs | All traffic | Active |
| CloudWatch Logs | 365-day retention | Verified |
| KMS | Customer-managed key and rotation | Verified |
| Terraform state | S3 remote backend with locking | Verified |
| GitHub Actions | OIDC authentication and Terraform plan | Passed |

**Validation:** formatting and validation completed, Checkov scanning integrated, GitHub Actions validation and security jobs passed, OIDC role assumption tested, remote state migrated, and the final plan reported no infrastructure changes.

> **Architecture note:** this is a learning project, not a highly available application deployment. Only the network spans two Availability Zones.

---

## 🚀 Run it yourself

**You need:** AWS CLI v2, Terraform, Git, Checkov and the Session Manager plugin.

> [!IMPORTANT]
> `backend.tf` points to the author's S3 bucket. Change it to your own bucket **before** running `terraform init`.

```bash
# 1. Clone
git clone https://github.com/Krips24/AWS-Terraform-Infrastructure.git
cd AWS-Terraform-Infrastructure

# 2. Sign in to AWS
aws login --remote --region ap-south-1
aws sts get-caller-identity

# 3. Check
terraform init
terraform fmt -check -recursive
terraform validate
checkov -d . --framework terraform

# 4. Review, then deploy
terraform plan
terraform apply
```

**Connect to the server:**

```bash
aws ssm start-session \
  --target "$(terraform output -raw ec2_instance_id)" \
  --region ap-south-1
```

---

## 💰 Cost and resource management

| Resource | Cost consideration |
|:--|:--|
| EC2 `t3.micro` | Instance runtime charges may apply |
| EBS gp3, 30 GB | Storage charges may apply |
| Public IPv4 | Hourly charges may apply |
| CloudWatch Logs and Flow Logs | Ingestion and storage charges may apply |
| Customer-managed KMS key | Monthly key charge and request charges may apply |
| S3 remote state | Storage and request charges may apply |
| NAT Gateway | Not deployed, so no hourly or data-processing charges |

> [!WARNING]
> AWS services are not necessarily free, even with a free-tier account or promotional credits. Check current pricing and your billing dashboard.

### Cleanup

`terraform destroy` also removes the Flow Log group and schedules the KMS key for deletion, so export any logs you need first.

```bash
terraform destroy
```

This destroys resources managed by the root configuration. The separately created S3 backend bucket and its state files are not automatically deleted. Afterwards, check for remaining resources, KMS keys pending deletion, log groups, S3 buckets and billing charges.

---

<p align="center">
  <strong>Krapansh Shrivastava</strong><br>
  Full Stack Developer · Cloud and DevOps · AWS Certified Solutions Architect – Associate
  <br><br>
  <a href="https://github.com/Krips24">GitHub</a> ·
  <a href="https://www.linkedin.com/in/krapanshshrivastava/">LinkedIn</a> ·
  <a href="https://krapansh-portfolio.vercel.app/">Portfolio</a>
</p>
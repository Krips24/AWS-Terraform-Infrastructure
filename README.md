<h1 align="center">☁️ AWS Infrastructure as Code with Terraform</h1>

<p align="center">
  <strong>A private, monitored corner of the cloud, built entirely from code.</strong><br>
  No clicking through dashboards. No open SSH door. Every piece is written down, reviewable and repeatable.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Cloud-AWS_Mumbai-FF9900?style=for-the-badge" alt="AWS Mumbai">
  <img src="https://img.shields.io/badge/Terraform-1.16-7B42BC?style=for-the-badge&logo=terraform&logoColor=white" alt="Terraform 1.16">
  <img src="https://img.shields.io/badge/SSH_Ports_Open-0-16A34A?style=for-the-badge" alt="Zero open SSH ports">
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

```mermaid
flowchart TB
    ADMIN(["👨‍💻 Administrator"])

    subgraph AWS["☁️ AWS · Mumbai · ap-south-1"]
        SSM["📞 AWS Systems Manager<br/>service endpoints"]

        subgraph VPC["🏙️ VPC · 10.0.0.0/16"]
            IGW{{"🚪 Internet Gateway"}}

            subgraph AZA["Availability Zone A · ap-south-1a"]
                subgraph PUB1["🟢 Public subnet"]
                    EC2["💻 EC2 t3.micro<br/>Amazon Linux 2023"]
                end
                PRIV1["🔒 Private subnet"]
            end

            subgraph AZB["Availability Zone B · ap-south-1b"]
                PUB2["🟢 Public subnet"]
                PRIV2["🔒 Private subnet"]
            end
        end

        CW["📊 CloudWatch Logs"]
        S3[("🗄️ S3<br/>Terraform state")]
    end

    ADMIN -->|"authenticates and<br/>requests a session"| SSM
    EC2 -->|"SSM Agent<br/>outbound HTTPS 443"| IGW
    IGW -->|"HTTPS 443"| SSM
    VPC -.->|"flow logs"| CW
    ADMIN -->|"runs Terraform"| S3

    classDef person fill:#dbeafe,stroke:#2563eb,color:#1e3a8a,stroke-width:2px
    classDef compute fill:#ffedd5,stroke:#ea580c,color:#7c2d12,stroke-width:3px
    classDef public fill:#dcfce7,stroke:#16a34a,color:#14532d
    classDef private fill:#e2e8f0,stroke:#475569,color:#0f172a
    classDef service fill:#ede9fe,stroke:#7c3aed,color:#4c1d95

    class ADMIN person
    class EC2 compute
    class PUB2,IGW public
    class PRIV1,PRIV2 private
    class SSM,CW,S3 service
```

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
| Traffic records | Flow Logs for all traffic, kept 365 days | A year of history to investigate |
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

---

## 🧰 Toolbox

| Area | Tools |
|:--|:--|
| Infrastructure as Code | Terraform |
| Compute and network | Amazon EC2, Amazon VPC |
| Access and identity | AWS IAM, AWS Systems Manager |
| Observability | VPC Flow Logs, Amazon CloudWatch |
| Storage | Amazon S3 |
| Security scanning | Checkov |

<details>
<summary><strong>📁 Project structure</strong></summary>

```text
.
├── backend.tf              # Where state is stored
├── provider.tf             # AWS provider settings
├── versions.tf             # Version constraints
├── variables.tf            # Inputs
├── main.tf                 # Core infrastructure
├── security.tf             # Security rules
├── ec2.tf                  # Server
├── flow-logs.tf            # Network monitoring
├── outputs.tf              # Useful values after deploy
├── .terraform.lock.hcl     # Locked provider versions
├── .gitignore
├── SECURITY-DECISIONS.md
└── README.md
```

</details>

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

## 💰 Cost

> [!WARNING]
> This is a learning environment, **not** a free one. EC2, EBS, public IPv4, CloudWatch Logs and S3 may all be charged.

Skipping the NAT Gateway avoids its hourly charge. When you are done, clean up:

```bash
terraform destroy
```

This destroys resources managed by the Terraform configuration. The separately created S3 backend bucket and its state files are not automatically removed.

Then check the AWS billing console for anything left over.

---

<p align="center">
  <strong>Krapansh Shrivastava</strong><br>
  Full Stack Developer · Cloud and DevOps · AWS Certified Solutions Architect – Associate
  <br><br>
  <a href="https://github.com/Krips24">GitHub</a> ·
  <a href="https://www.linkedin.com/in/krapanshshrivastava/">LinkedIn</a> ·
  <a href="https://krapansh-portfolio.vercel.app/">Portfolio</a>
</p>
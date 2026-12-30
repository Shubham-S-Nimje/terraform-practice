# Day 08: Terraform Backend (Remote State in S3)

**Author:** Shubham Nimje

## What I learned today

- What a Terraform backend is
- Why the state file should be stored in S3 instead of on my laptop
- How state locking works (`.tflock` file)
- How to configure an S3 backend and move the state into S3

---

## 1. The problem with local state

Until Day 07, `terraform.tfstate` was created **on my laptop**, inside each day's folder. That causes problems:

| Problem | Example |
|---|---|
| **Team cannot share it** | A teammate runs Terraform on their laptop. Their state is empty, so Terraform tries to create everything again. |
| **Easy to lose** | Laptop crashes or folder is deleted, and Terraform no longer knows what it created. |
| **Two people at once** | Two people run `apply` at the same time and corrupt the state. |
| **Contains secrets** | The state stores real values (IPs, IDs, even passwords from Vault on Day 06), so it must never go to GitHub. |

## 2. What is a backend?

A **backend** decides **where Terraform keeps the state file**.

- **Local backend** (default): `terraform.tfstate` in the current folder.
- **S3 backend**: `terraform.tfstate` stored in an **Amazon S3 bucket**.

> A Terraform S3 backend stores `terraform.tfstate` remotely in Amazon S3 so teams can share state safely, and it can handle state locking natively with S3 lockfiles.

```
 Developer A ──┐
               ├──▶  S3 bucket: shubham-terraform-backend-day08
 Developer B ──┘        └── day08/terraform.tfstate
                        └── day08/terraform.tfstate.tflock  (only while someone runs apply)
```

Everyone reads and writes the **same** state in S3, so everyone sees the same infrastructure.

## 3. How state locking works

1. Developer A runs `terraform apply`.
2. Terraform acquires the state lock (creates a `.tflock` file in S3).
3. Developer B runs `terraform apply`.
4. Terraform sees that the state is already locked.
5. Developer B must wait, or gets a lock error.
6. Developer A's apply finishes.
7. Terraform releases the lock (deletes the `.tflock` file).
8. Developer B can now go ahead.

For the S3 backend, the lock is a **`.tflock` file**, turned on with `use_lockfile = true`.

> Older tutorials use a DynamoDB table for locking. Since Terraform 1.10 that is not needed: `use_lockfile = true` locks with a file in the same S3 bucket.

---

## 4. Project structure

```
Day 08 - S3 Backend/
├── backend-bucket/        ← Step 1: creates the S3 bucket (normal local state)
│   ├── provider.tf
│   └── main.tf
├── provider.tf            ← Step 2: the real project
├── backend.tf             ← tells Terraform to keep its state in S3
├── main.tf
└── modules/
    └── ec2/
        ├── inputs.tf
        └── main.tf
```

**Why a separate `backend-bucket` folder?** The bucket must **already exist** before `terraform init` can use it as a backend. A project cannot create the bucket that stores its own state, so the bucket is created first from a separate folder.

### backend-bucket/main.tf

```hcl
resource "aws_s3_bucket" "shubham_backend" {
  bucket = "shubham-terraform-backend-day08"
}
```

### backend.tf

```hcl
terraform {
  backend "s3" {
    bucket       = "shubham-terraform-backend-day08"
    key          = "day08/terraform.tfstate"
    region       = "ap-south-1"
    use_lockfile = true
  }
}
```

| Setting | Meaning |
|---|---|
| `bucket` | S3 bucket where the state is stored (must already exist) |
| `key` | Path of the state file inside the bucket. Each project uses a different key, so one bucket can hold the state of many projects. |
| `region` | Region of the bucket |
| `use_lockfile` | Turn on state locking with a `.tflock` file |

> Variables (`var.x`) **cannot** be used inside the `backend` block. Values must be written directly.

### main.tf and modules/ec2

Same as earlier days: one EC2 instance through a module, just to have something in the state.

```hcl
module "my_ec2" {
  source = "./modules/ec2"
}
```

```hcl
resource "aws_instance" "shubham_vm" {
  ami           = var.ami
  instance_type = var.instance_type

  tags = {
    Name = "Backend-Demo-Server"
  }
}
```

---

## 5. Steps

### Step 1: create the backend bucket

```sh
cd "Day 08 - S3 Backend/backend-bucket"
terraform init
terraform apply
```

Check the S3 console: bucket **shubham-terraform-backend-day08** exists and is empty.

### Step 2: init the project with the S3 backend

```sh
cd ..
terraform init
```

The output shows:

```
Initializing the backend...
Successfully configured the backend "s3"! Terraform will automatically
use this backend unless the backend configuration changes.
```

### Step 3: apply

```sh
terraform apply
```

### Step 4: check where the state is

- In the project folder there is **no `terraform.tfstate` file**.
- In S3: open the bucket and see **`day08/terraform.tfstate`**.
- Terraform still knows everything:
  ```sh
  terraform state list
  ```

### Step 5: see the lock

Run `terraform apply` and, **while it waits** at `Enter a value:`, refresh the S3 bucket. A **`day08/terraform.tfstate.tflock`** file is there. Type `no`, refresh again, and the lock file is gone.

To see a lock error, open a second terminal in the same folder and run `terraform plan` while the first one still waits:

```
Error: Error acquiring the state lock
```

### Step 6: clean up (order matters)

```sh
# 1. Destroy the project first (it needs the state in S3)
terraform destroy

# 2. Then delete the bucket
cd backend-bucket
terraform destroy
```

A bucket that still contains files cannot be deleted. If the bucket destroy fails, empty the bucket in the S3 console first, then run `terraform destroy` again.

---

## 6. Moving an existing local state to S3

If a project already has a local `terraform.tfstate`, add `backend.tf` and run:

```sh
terraform init -migrate-state
```

Terraform asks:

```
Do you want to copy existing state to the new backend?
  Enter a value: yes
```

The state is copied to S3. After checking it in S3, the local `terraform.tfstate` can be deleted.

---

## 7. Good practices

- **Turn on bucket versioning** for the backend bucket in real projects, so an older state can be restored if the state gets corrupted.
- **Keep the bucket private.** The state contains real values.
- Use a **different `key`** for every project or environment, for example `dev/terraform.tfstate` and `prod/terraform.tfstate`.
- Run `terraform init` again whenever the `backend` block changes.

---

## Quick revision

- Backend = where Terraform keeps its state. Default is local, S3 is remote.
- Remote state lets a team share one state and keeps it safe.
- `backend "s3" { bucket, key, region, use_lockfile = true }` goes inside the `terraform { }` block.
- The bucket must exist before `terraform init`.
- Locking: a `.tflock` file in S3 stops two `apply` runs at the same time.
- Existing local state is moved with `terraform init -migrate-state`.

# Assignment 3 • Terraform practice on Azure

This lab uses Azure equivalents for the three AWS services in the brief.

| AWS service | Azure resource | Verification |
|---|---|---|
| EC2 | Ubuntu Linux VM | VM power state is Running |
| RDS for MySQL | MySQL Flexible Server | Server state is Ready |
| S3 | Blob container in a storage account | lab-files exists and has private access |

The VM has a private address. MySQL uses a delegated subnet and a private DNS zone linked to the same network. The storage account disables anonymous access. No application or sample data is required.

## Deploy in Azure Cloud Shell (Bash)

Use persistent storage. Open this directory in a fresh clone. Use Terraform 1.11 or later. Check your active subscription and choose a region allowed for both VM and MySQL sizes.

```bash
az account show --query '{Subscription:name,Status:state}' -o table
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
# Use this when Compute, Network, Storage and DBforMySQL are already registered.
export ARM_RESOURCE_PROVIDER_REGISTRATIONS=none
umask 077
mkdir -p ~/.ssh
test -f ~/.ssh/terraform-lab || ssh-keygen -q -t rsa -b 3072 -N '' -C terraform-lab -f ~/.ssh/terraform-lab
read -rp "Allowed region code: " region
if [ ! -e terraform.tfvars ]; then
  printf 'location = "%s"\nsuffix = "%s"\nmysql_password = "Aa9!%s"\n' "$region" "$(openssl rand -hex 4)" "$(openssl rand -hex 16)" > terraform.tfvars
fi
terraform fmt terraform.tfvars
terraform init
terraform fmt -check
terraform validate
terraform plan -out=lab.tfplan
```

Review the plan. Applying it starts billable resources. Run the next commands only for the intended subscription.

```bash
terraform apply lab.tfplan
terraform output lab_resources
```

## Verify and retain evidence

Save the configuration, plan summary, completed apply with outputs and the Azure resource status views. Keep account identifiers outside the frame. Each deployment has its own suffix. Check the matching names in the portal.

Keep the state, saved plan, credentials and SSH keys private. State and plan files can contain passwords. Retain this folder for management. The resources continue consuming credits after Cloud Shell closes.

## After verification

Only when the resources are no longer needed, reopen the same directory, set ARM_SUBSCRIPTION_ID for the original subscription, run `terraform plan -destroy` and check the scope before running `terraform destroy`. Leave unrelated resource groups and Cloud Shell storage intact.

## Lab deployment settings

For the Southeast Asia deployment, use the size override below before planning. The original B1s size was unavailable in this region. Capacity may differ for another subscription.

```bash
export TF_VAR_vm_size=Standard_B2ats_v2
```

This variable can also be set in the private terraform.tfvars file. Use only one setting for the VM size. A new deployment needs its own state, credentials and unique suffix.

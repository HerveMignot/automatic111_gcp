# Deploying Automatic 111 and Stable Diffusion

## Prepare your credentials

Create a credentials file `deploy.json` from the account or service account to be used for creating the project and move it to `terraform/_auth/` folder.

## Initialize GCP project

A script is available to initialize the GCP project hosting the deployment.

Run:
``
./init_gcp.sh <PROJECT_ID> <ORGANIZATION> <LOCATION> <BILLING_ACCOUNT_ID>
``
to get the project created, if needed, and set up accordingly and

## Run Terraform

In this script:

- Replace "path/to/your/service-account-key.json" with the path to your GCP service account key JSON file.
- Replace "your-project-id" with your GCP project ID.
- You can customize the region and zone by changing the region parameter.
- The VM is created with the machine type "n1-highmem-2" and a boot disk based on the Debian 10 image.
- It's attached to the default network, and it has an NVIDIA T4 GPU as a guest accelerator.
- The metadata_startup_script installs the CUDA Toolkit to make the GPU accessible for GPU computing tasks.
- Tags are added to the VM for firewall rule associations if needed.

Make sure to initialize and apply this Terraform configuration using `terraform init` and `terraform apply` after replacing the placeholders with your actual values.
Additionally, ensure that you have the required permissions and quota to create NVIDIA T4 GPU-enabled VMs in your GCP project.

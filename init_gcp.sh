#!/bin/bash

PROJECT_ID=$1
ORGANIZATION=$2
LOCATION=$3
BILLING_ACCOUNT_ID=$4

if [[ $# -ne 4 ]] ; then
    echo "Usage: $0 PROJECT_ID ORGANIZATION LOCATION BILLING_ACCOUNT_ID"
    exit 1
fi

echo "$0 project(PROJECT_ID=$PROJECT_ID, ORGANIZATION=$ORGANIZATION, LOCATION=$LOCATION, BILLING_ACCOUNT_ID=$BILLING_ACCOUNT_ID)"

set -e

#CHECK IF PROJECT EXIST
PROJECT=$(gcloud projects list --filter $PROJECT_ID)

if [[ -n $PROJECT ]] ; then
    echo "The project $PROJECT_ID already exists"
else
#INIT PROJECT
    echo creating project $PROJECT_ID
    gcloud projects create $PROJECT_ID --organization=$ORGANIZATION
fi

echo set current project to $PROJECT_ID
gcloud config set project $PROJECT_ID

#ENABLE BILLING
BILLING_ACCOUNT=$(gcloud beta billing projects describe $PROJECT_ID)
if [[ "$BILLING_ACCOUNT" == *"billingEnabled: false"* ]] ; then
    echo enabling billing on project $PROJECT_ID
    gcloud beta billing projects link $PROJECT_ID --billing-account $BILLING_ACCOUNT_ID
else
  echo "billing is already enabled for $PROJECT_ID"
  echo billing information are: $BILLING_ACCOUNT
fi

#CREATE TERRAFORM SERVICE ACCOUNT
echo "check if the terraform service account exists"
TERRAFORM_SERVICE_ACCOUNT=$(gcloud iam service-accounts list --filter="email:terraform@$PROJECT_ID.iam.gserviceaccount.com")

if [[ -z $TERRAFORM_SERVICE_ACCOUNT ]] ; then
    echo creating Terraform service account
    gcloud iam service-accounts create terraform --display-name "Terraform service account" --description="Use for infrastructure deployment with Terraform (Iac)"

    # Get IAM keys for the Terraform service account
    echo get service account keys...
    gcloud iam service-accounts keys create ./terraform/_auth/$PROJECT_ID-terraform.json --iam-account terraform@$PROJECT_ID.iam.gserviceaccount.com

    #ENSURE THAT THE SERVICE ACCOUNT HAS THE NECESSARY CREDENTIALS...
    
    echo add IAM policy bindings...

    # To view the GCP Project
    echo add roles/viewer to view the GCP Project...
    gcloud projects add-iam-policy-binding $PROJECT_ID --member serviceAccount:terraform@$PROJECT_ID.iam.gserviceaccount.com --role roles/viewer

    # To edit the project
    echo add roles/editor to edit the GCP Project...
    gcloud projects add-iam-policy-binding $PROJECT_ID --member serviceAccount:terraform@$PROJECT_ID.iam.gserviceaccount.com --role roles/editor
    
    # To manage Cloud Storage
    echo add roles/storage.admin to manage Cloud Storage...
    gcloud projects add-iam-policy-binding $PROJECT_ID --member serviceAccount:terraform@$PROJECT_ID.iam.gserviceaccount.com --role roles/storage.admin
    
    # To manage IAM on the project
    echo add roles/resourcemanager.projectIamAdmin to manage IAM on the project
    gcloud projects add-iam-policy-binding $PROJECT_ID --member serviceAccount:terraform@$PROJECT_ID.iam.gserviceaccount.com --role roles/resourcemanager.projectIamAdmin
    
    # To manage service accounts
    echo add roles/iam.serviceAccountAdmin to manage service accounts
    gcloud projects add-iam-policy-binding $PROJECT_ID --member serviceAccount:terraform@$PROJECT_ID.iam.gserviceaccount.com --role roles/iam.serviceAccountAdmin
    
    # To create and manage ressources with service account
    echo add roles/iam.serviceAccountUser to create and manage ressources with service accounts
    gcloud projects add-iam-policy-binding $PROJECT_ID --member serviceAccount:terraform@$PROJECT_ID.iam.gserviceaccount.com --role roles/iam.serviceAccountUser 
    
    # To create and manage AI platform
    echo add roles/aiplatform.admin to create and manage AI platform
    gcloud projects add-iam-policy-binding $PROJECT_ID --member serviceAccount:terraform@$PROJECT_ID.iam.gserviceaccount.com --role roles/aiplatform.admin

else
    echo the terraform service account already exists
fi

#ACTIVATE APIs...
echo enabling APIs...

echo enabling Cloud Resource Manager API...
gcloud services enable cloudresourcemanager.googleapis.com

echo enabling Cloud Billing API...
gcloud services enable cloudbilling.googleapis.com

echo enabling IAM management API...
gcloud services enable iam.googleapis.com

echo enabling Cloud Cloud Storage management API...
gcloud services enable storage.googleapis.com

echo enabling Service Usage API...
gcloud services enable serviceusage.googleapis.com

echo enabling AI Platform Management API...
gcloud services enable aiplatform.googleapis.com

echo "enabling compute API (needs billing account)"
gcloud services enable compute.googleapis.com

echo End of API activation!


#CREATE A BUCKET TO STORE TERRAFORM DEPLOYNENT STATE
TERRAFORM_BUCKET=$(gcloud storage buckets --project $PROJECT_ID list --filter terraform)

if [[ -n $TERRAFORM_BUCKET ]] ; then
    echo the Terraform state bucket already exists
else
    echo creating Terraform state bucket
    echo this operation this operation depends on the billing capacity
    gcloud storage buckets create gs://$PROJECT_ID-terraform-state --project=$PROJECT_ID --default-storage-class=STANDARD --location=$LOCATION --uniform-bucket-level-access --public-access-prevention
fi

echo This is the end for minimal requirements

# Creating VM image
# echo Launch packer to generate the VM image
cd packer
packer build -var "project_id=$PROJECT_ID" -var "credentials=../terraform/_auth/$PROJECT_ID-terraform.json" smart-data-hub-linux.json

echo "That's all folks!"

set +e

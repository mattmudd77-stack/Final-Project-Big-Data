# Musillion
Run npm install then npm run dev. Open http://localhost:3000. Beta: 14 curated questions, UTC daily rotation, browser-local results. Set GAME_SECRET to a long random secret before deployment. Signed sessions are replayable; no competitive leaderboard until persistent server-side sessions are implemented. Verify question bank and rarity scores before launch.



# Cloud final project: Musillion

Musillion is an existing Next.js/React music trivia game. The browser calls a Node.js API to validate answers, manage signed sessions and assign rarity points. The runtime reads bundled JSON; the SQLite database and Python scripts support offline question-bank development, not a required hosted database.

## Architecture

Azure App Service runs the Node.js app from a source ZIP. The hypothetical AWS design uses ECS Fargate behind an Application Load Balancer; GCP uses Cloud Run. AWS and GCP run the same Docker image built from the source. All three use a consistent GAME_SECRET environment variable to sign sessions. No persistent leaderboard is implemented; signed tokens can be replayed.

## Local test

Node.js 22 or compatible newer version: run `npm ci`, `npm run build`, then `npm start`. Open http://localhost:3000. Test selecting a genre, submitting answers, and moving to the next question.

## Azure deployment (required)

Prerequisites: Terraform >= 1.6, Azure CLI, an active Azure for Students subscription, Node.js and zip. Review subscription limits and costs before applying. F1 is the default free App Service plan; availability and quotas vary by region. If F1 is unavailable, use another supported region or document the restriction before choosing a paid plan.

From the project root:

```bash
az login
az account show
./scripts/package_azure.sh
export TF_VAR_subscription_id="$(az account show --query id -o tsv)"
export TF_VAR_game_secret="$(openssl rand -hex 32)"
cd terraform/azure
terraform init
terraform fmt
terraform validate
terraform plan -out=azure.tfplan
terraform apply azure.tfplan
terraform output -raw url
```

Azure's build service installs dependencies and runs the Next.js build from the ZIP; the web app starts with npm start. Check the public URL and test an API-backed round. If the build fails, inspect App Service deployment logs; check supported Node runtime, quota, dependencies and Oryx build output. Record actual results and screenshots; do not claim deployment if it failed. Azure for Students could not be made operational during this project. The exact error was not recorded. I therefore completed the infrastructure code without applying it or switching to a paid subscription.

After verification and screenshots, run `terraform destroy` from terraform/azure with the same variables and state. Verify the resource group is removed. Do not destroy unrelated resources.

## AWS alternative (written only; do not deploy for this assignment)

The AWS configuration creates an ECS cluster, Fargate task/service, load balancer, security groups, execution role and logs. It assumes a default VPC with public subnets in at least two availability zones and a published container image accessible by the execution role. The example uses HTTP for simplicity; production would use HTTPS with ACM and private tasks. Fargate and the load balancer may incur charges.

If deploying hypothetically, build/push a Linux amd64 image to ECR and set TF_VAR_image_uri to that image, set TF_VAR_game_secret, authenticate AWS CLI, and run terraform init/validate/plan/apply from terraform/aws. ECR repository creation and image publication are prerequisites outside this configuration.

## GCP alternative (written only; do not deploy for this assignment)

Cloud Run serves the container over managed HTTPS and scales to zero. It assumes a billing-enabled GCP project, credentials, permission to enable the Run API and a published Artifact Registry image readable by Cloud Run. Public invoker access may be blocked by organization policy.

Hypothetically build/push a Linux amd64 image to Artifact Registry; set TF_VAR_project_id, TF_VAR_image_uri and TF_VAR_game_secret, authenticate application-default credentials, and run terraform init/validate/plan/apply from terraform/gcp.

Shared container build (requires Docker):
```bash
docker build --platform linux/amd64 -t musillion:local .
docker run --rm -p 3000:3000 -e GAME_SECRET="$(openssl rand -hex 32)" musillion:local
```

## Security, limitations and AI assistance

Secrets are injected rather than committed. Terraform state and plan files can still contain secrets and must be protected; use a secured remote backend for production. The game source and existing question data are retained. AI assisted with infrastructure design, Terraform, packaging and documentation; the student should review the architecture, run the commands and record the actual outcomes. AWS/GCP are intentionally not deployed. Provider schemas and cloud access must be verified before deployment.

## Submission status

- Application source: present.
- Azure configuration and source packaging: present; deployment blocked because I was unable to get my Azure for Students subscription working. No cloud resources were created.
- AWS/GCP configurations: written, not deployed.
- Terraform CLI installed; all three configurations pass terraform fmt -check (HCL parsing and formatting). Full provider-schema validation and deployment were not performed.
- Container image build: not verified; Docker not installed at initial inspection.
- Additional class-specific rules: not supplied beyond the assignment prompt; verify against course materials.

## Final deployment reflection

I attempted to access Azure using my university student account, but I was unable to get the Azure for Students subscription working. I used AI to help translate the same Next.js application into three cloud infrastructure designs and to understand how compute, networking, environment variables and deployment differ across providers. The local production build succeeded. Terraform configuration files were formatted and checked locally, but provider-level validation, container testing and cloud deployment remain unverified. I did not create AWS or GCP resources or incur cloud charges through these deployment steps.

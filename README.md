# Musillion – Cloud Application Final Project

**Group members:** Matt Mudd and Drew Cox

## Application

Musillion is a music trivia game built using Next.js and React. Players answer questions across different music genres and earn points based on the rarity of their answers. AI was used to support building the application and preparing the Terraform configurations.

## Application screenshots

Screenshots from the application running locally.

### Home screen
![Musillion home screen](screenshots/home.jpg)

### Gameplay
![Timed music trivia question](screenshots/gameplay.jpg)

### Answer and scoring
![Correct answer and rarity points](screenshots/scoring.jpg)

## Run locally

```bash
npm ci
npm run dev
```

Open http://localhost:3000 to play. The application uses a local JSON question bank.

## Terraform

| Cloud provider | Configuration | Hosting service | Deployment status |
| --- | --- | --- | --- |
| Azure | [main.tf](terraform/azure/main.tf) | Azure App Service | Not deployed |
| AWS | [main.tf](terraform/aws/main.tf) | ECS Fargate | Written only |
| GCP | [main.tf](terraform/gcp/main.tf) | Cloud Run | Written only |

Each configuration describes how the same application could be hosted on a different cloud provider.

## Azure deployment

I attempted to use my Azure for Students account but was unable to get the subscription working. The Azure Terraform configuration is included, but I did not deploy the application.

With an active subscription, the intended deployment steps are:

```bash
az login
./scripts/package_azure.sh
export TF_VAR_subscription_id="$(az account show --query id -o tsv)"
export TF_VAR_game_secret="$(openssl rand -hex 32)"
cd terraform/azure
terraform init
terraform validate
terraform plan
terraform apply
```

The Azure configuration uses the free F1 App Service plan where available. After testing, `terraform destroy` would remove the resources.

## AWS and GCP

The AWS and GCP configurations were written but not deployed, as required by the assignment. Both use the included Dockerfile and would require a container image published to an accessible registry. AWS also assumes a default VPC with public subnets; GCP requires a project with billing and Cloud Run enabled. The `GAME_SECRET` variable is supplied at deployment rather than stored in the repository.

## Testing

The application passed its local production build, and all three Terraform configurations passed formatting and syntax checks. Full provider validation and cloud deployment were not performed. No cloud resources were created.

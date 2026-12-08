# Written only: no AWS infrastructure has been deployed.
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 6.0" }
  }
}
variable "region" {
  type    = string
  default = "us-east-1"
}
variable "image_uri" {
  type        = string
  description = "Existing accessible ECR or public container image URI."
}
variable "game_secret" {
  type      = string
  sensitive = true
}
provider "aws" { region = var.region }
# Use a default VPC for this classroom design; it must have public subnets.
data "aws_vpc" "default" { default = true }
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}
resource "aws_security_group" "lb" {
  name_prefix = "musillion-lb-"
  vpc_id      = data.aws_vpc.default.id
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_security_group" "task" {
  name_prefix = "musillion-task-"
  vpc_id      = data.aws_vpc.default.id
  ingress {
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.lb.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_lb" "game" {
  name               = "musillion"
  load_balancer_type = "application"
  security_groups    = [aws_security_group.lb.id]
  subnets            = data.aws_subnets.default.ids
}
resource "aws_lb_target_group" "game" {
  name        = "musillion"
  port        = 3000
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = data.aws_vpc.default.id
  health_check { path = "/" }
}
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.game.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.game.arn
  }
}
resource "aws_ecs_cluster" "game" { name = "musillion" }
resource "aws_iam_role" "execution" {
  name = "musillion-ecs-execution"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "sts:AssumeRole", Principal = { Service = "ecs-tasks.amazonaws.com" } }]
  })
}
resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}
resource "aws_cloudwatch_log_group" "game" {
  name              = "/ecs/musillion"
  retention_in_days = 7
}
resource "aws_ecs_task_definition" "game" {
  family                   = "musillion"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 512
  memory                   = 1024
  execution_role_arn       = aws_iam_role.execution.arn
  container_definitions = jsonencode([{
    name         = "musillion"
    image        = var.image_uri
    essential    = true
    portMappings = [{ containerPort = 3000, protocol = "tcp" }]
    environment  = [{ name = "GAME_SECRET", value = var.game_secret }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.game.name
        awslogs-region        = var.region
        awslogs-stream-prefix = "game"
      }
    }
  }])
}
resource "aws_ecs_service" "game" {
  name                              = "musillion"
  cluster                           = aws_ecs_cluster.game.id
  task_definition                   = aws_ecs_task_definition.game.arn
  desired_count                     = 1
  launch_type                       = "FARGATE"
  health_check_grace_period_seconds = 60
  network_configuration {
    subnets          = data.aws_subnets.default.ids
    security_groups  = [aws_security_group.task.id]
    assign_public_ip = true
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.game.arn
    container_name   = "musillion"
    container_port   = 3000
  }
  depends_on = [aws_lb_listener.http, aws_iam_role_policy_attachment.execution]
}
output "url" { value = "http://${aws_lb.game.dns_name}" }

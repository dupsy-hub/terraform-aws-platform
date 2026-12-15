# ecs-service

A container service on ECS Fargate behind an application load balancer: no
servers to patch or size, tasks in private subnets, logs in CloudWatch.

```text
            Internet
               │  HTTP 80 (or HTTPS 443 with a certificate)
       ┌───────┴────────┐
       │ Load balancer  │  public subnets, drops malformed headers
       └───────┬────────┘
               │  container port only (security group to security group)
   ┌───────────┴────────────┐
   │  ECS service (Fargate) │  private subnets, 2 to 4 tasks,
   │  ┌──────┐   ┌──────┐   │  adds tasks above 50% CPU,
   │  │ task │   │ task │   │  rolls back failed deployments
   │  └──────┘   └──────┘   │
   └───────────┬────────────┘
               │  HTTPS out through NAT: image pulls, logs
               ▼
        CloudWatch log group (yours, or one from the observability module)
```

## What it does

- Tasks run on Fargate in private subnets with no public IPs; only the load
  balancer can reach them, and only on the container port.
- The only way out is HTTPS through the NAT gateway, for pulling the image and
  sending logs.
- Two IAM roles keep duties apart: the execution role lets ECS pull the image
  and write logs, and the task role is what the app's own code runs as. The
  task role starts with no permissions.
- Container logs go to CloudWatch, either to a log group this module creates
  or to an existing one, such as an encrypted log group from the
  observability module.
- The deployment circuit breaker stops a release whose tasks keep failing and
  rolls back to the last working version automatically.
- Target tracking scaling keeps average CPU near `target_cpu_percent`.
- Container Insights adds CPU, memory and network metrics per task.
- With `certificate_arn`, the load balancer serves HTTPS (TLS 1.2 and 1.3)
  and redirects HTTP to it.
- Optional alarms for server errors (HTTP 5xx) and unhealthy tasks.

## Known behaviour

When the cluster is deleted, Container Insights sends its last metrics a
few seconds later. If its log group is already gone, AWS re-creates
`/aws/ecs/containerinsights/<name>/performance` outside Terraform. It is
empty, keeps data for 1 day and costs nothing, but it is left behind. Delete
it with `aws logs delete-log-group`, or set `container_insights = false` if
you do not need the metrics.

## Usage

```hcl
module "ecs_service" {
  source = "github.com/dupsy-hub/terraform-aws-platform//modules/ecs-service?ref=v1.0.0"

  name               = "demo"
  vpc_id             = module.vpc.vpc_id
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids

  container_image = "public.ecr.aws/nginx/nginx:stable-alpine"
  container_port  = 80

  create_log_group = false
  log_group_name   = module.observability.log_group_names["app"]

  create_alarms   = true
  alarm_topic_arn = module.observability.alarm_topic_arn
}
```

## Accepted security findings

Trivy flags three rules in this module. Each is a deliberate choice, marked
with a `#trivy:ignore` comment and a reason in `main.tf`:

| Finding | Why it is accepted |
| --- | --- |
| AWS-0053 load balancer exposed to the internet | It serves a public website. Tasks stay in private subnets. |
| AWS-0054 plain HTTP | Only when no `certificate_arn` is given, for demos without a domain. |
| AWS-0104 unrestricted egress | Tasks need HTTPS out through the NAT gateway to pull images and send logs. |

## Cost

In us-east-1: each task with 0.25 vCPU and 0.5 GB is about US$0.012 an hour,
and the load balancer about US$0.0225 an hour plus usage. The vpc module's
NAT gateway adds about US$0.045 an hour.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| aws | >= 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | >= 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_appautoscaling_policy.cpu](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appautoscaling_policy) | resource |
| [aws_appautoscaling_target.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/appautoscaling_target) | resource |
| [aws_cloudwatch_log_group.container_insights](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_log_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_metric_alarm.server_errors](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.unhealthy_tasks](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_ecs_cluster.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_cluster) | resource |
| [aws_ecs_cluster_capacity_providers.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_cluster_capacity_providers) | resource |
| [aws_ecs_service.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service) | resource |
| [aws_ecs_task_definition.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_task_definition) | resource |
| [aws_iam_role.execution](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.task](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.execution](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_lb.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb) | resource |
| [aws_lb_listener.http_forward](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_listener.http_redirect](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_listener.https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_target_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_target_group) | resource |
| [aws_security_group.alb](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_security_group.tasks](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_vpc_security_group_egress_rule.alb_to_tasks](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_egress_rule.tasks_https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.alb_http](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.alb_https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.tasks_from_alb](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_iam_policy_document.tasks_assume](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource, for example "demo". | `string` | n/a | yes |
| private\_subnet\_ids | Subnets for the containers. They need outbound internet through a NAT gateway to pull images and send logs. | `list(string)` | n/a | yes |
| public\_subnet\_ids | Subnets for the load balancer. At least 2, in different availability zones. | `list(string)` | n/a | yes |
| vpc\_id | ID of the VPC to deploy into. | `string` | n/a | yes |
| alarm\_topic\_arn | SNS topic the alarms notify, for example the observability module's alarm\_topic\_arn. | `string` | `null` | no |
| allowed\_cidr\_blocks | IPv4 ranges allowed to reach the load balancer. The default is the whole internet, as for a public website. | `list(string)` | <pre>[<br/>  "0.0.0.0/0"<br/>]</pre> | no |
| certificate\_arn | ACM certificate ARN. When set, the load balancer serves HTTPS on 443 and redirects HTTP to it. When null, it serves plain HTTP (fine for demos, not for production). | `string` | `null` | no |
| container\_image | Container image to run, ideally pinned to a version or digest. | `string` | `"public.ecr.aws/nginx/nginx:stable-alpine"` | no |
| container\_insights | Turn on CloudWatch Container Insights for the cluster (CPU, memory and network metrics per task). Adds a small CloudWatch cost. | `bool` | `true` | no |
| container\_port | Port the container listens on. | `number` | `80` | no |
| cpu | CPU units for each task (1024 = 1 vCPU). Must be a Fargate-supported value. | `number` | `256` | no |
| create\_alarms | Create alarms for server errors and unhealthy containers. Needs alarm\_topic\_arn. | `bool` | `false` | no |
| create\_log\_group | Create a log group for the container. Set false to send logs to an existing one in log\_group\_name, such as one from the observability module. | `bool` | `true` | no |
| desired\_count | Containers (tasks) to start with. Scaling then adjusts it between min\_count and max\_count. | `number` | `2` | no |
| environment | Plain environment variables for the container. Do not put secrets here. | `map(string)` | `{}` | no |
| health\_check\_path | Path the load balancer requests to decide if a container is healthy. | `string` | `"/"` | no |
| log\_group\_name | Existing log group for the container logs, used when create\_log\_group is false. | `string` | `null` | no |
| log\_retention\_days | Retention for the log groups this module creates (container logs and Container Insights). | `number` | `30` | no |
| max\_count | Most tasks to run. | `number` | `4` | no |
| memory | Memory for each task, in MiB. Must suit the chosen cpu on Fargate (for 256 CPU: 512, 1024 or 2048). | `number` | `512` | no |
| min\_count | Fewest tasks to run. | `number` | `2` | no |
| tags | Extra tags to add to every resource. | `map(string)` | `{}` | no |
| target\_cpu\_percent | Average CPU the service aims for: it adds tasks above this and removes them below it. | `number` | `50` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| alb\_arn | ARN of the load balancer. |
| alb\_dns\_name | DNS name of the load balancer. Open http://<this> in a browser, or point your domain at it. |
| alb\_zone\_id | Hosted zone ID of the load balancer, for a Route 53 alias record. |
| cluster\_name | Name of the ECS cluster. |
| log\_group\_name | Log group the container writes to. |
| service\_name | Name of the ECS service. |
| task\_role\_name | IAM role the app's code runs as. Attach policies here when the app needs AWS access. |
| task\_security\_group\_id | Security group of the containers, for allowing them into a database or cache. |
<!-- END_TF_DOCS -->

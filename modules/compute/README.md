# compute

Servers in private subnets behind an application load balancer, kept at the
right count by an auto scaling group.

```text
            Internet
               │  HTTP 80 (or HTTPS 443 with a certificate)
       ┌───────┴────────┐
       │ Load balancer  │  public subnets, drops malformed headers
       └───────┬────────┘
               │  app port only (security group to security group)
   ┌───────────┴────────────┐
   │  Auto scaling group     │  private subnets, 2 to 4 servers,
   │  ┌──────┐   ┌──────┐   │  adds servers above 50% CPU,
   │  │ EC2  │   │ EC2  │   │  replaces unhealthy ones
   │  └──────┘   └──────┘   │
   └───────────┬────────────┘
               │  HTTPS/HTTP out through NAT (updates, AWS APIs)
```

## What it does

- Servers run in private subnets; only the load balancer can reach them, and
  only on the app port.
- No SSH and no key pairs: servers are managed through AWS Systems Manager
  Session Manager.
- IMDSv2 is required, which blocks metadata theft through request forgery.
- Root disks are encrypted gp3 volumes.
- The auto scaling group replaces servers that fail load balancer health
  checks, and rolls out new launch template versions gradually.
- Target tracking scaling keeps average CPU near `target_cpu_percent`.
- With `certificate_arn`, the load balancer serves HTTPS (TLS 1.2 and 1.3)
  and redirects HTTP to it.
- Optional alarms for server errors (HTTP 5xx) and unhealthy servers, sent to
  an SNS topic such as the observability module's.

## Usage

```hcl
module "compute" {
  source = "github.com/dupsy-hub/terraform-aws-platform//modules/compute?ref=v1.0.0"

  name               = "demo"
  vpc_id             = module.vpc.vpc_id
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids

  create_alarms   = true
  alarm_topic_arn = module.observability.alarm_topic_arn
}
```

## Accepted security findings

Trivy flags four rules in this module. Each is a deliberate choice, marked
with a `#trivy:ignore` comment and a reason in `main.tf`:

| Finding | Why it is accepted |
| --- | --- |
| AWS-0053 load balancer exposed to the internet | It serves a public website. Servers stay in private subnets. |
| AWS-0054 plain HTTP | Only when no `certificate_arn` is given, for demos without a domain. |
| AWS-0104 unrestricted egress (2 rules) | Servers need ports 443 and 80 out through the NAT gateway for updates and AWS APIs. |

## Cost

In us-east-1: the load balancer is about US$0.0225 an hour plus usage, and
each t3.micro is about US$0.0104 an hour. The vpc module's NAT gateway adds
about US$0.045 an hour.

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
| [aws_autoscaling_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_group) | resource |
| [aws_autoscaling_policy.cpu](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_policy) | resource |
| [aws_cloudwatch_metric_alarm.server_errors](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_cloudwatch_metric_alarm.unhealthy_servers](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_metric_alarm) | resource |
| [aws_iam_instance_profile.servers](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_instance_profile) | resource |
| [aws_iam_role.servers](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.servers_ssm](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_launch_template.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/launch_template) | resource |
| [aws_lb.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb) | resource |
| [aws_lb_listener.http_forward](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_listener.http_redirect](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_listener.https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_target_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_target_group) | resource |
| [aws_security_group.alb](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_security_group.servers](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_vpc_security_group_egress_rule.alb_to_servers](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_egress_rule.servers_http](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_egress_rule.servers_https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.alb_http](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.alb_https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.servers_from_alb](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_iam_policy_document.servers_assume](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_ssm_parameter.al2023](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ssm_parameter) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource, for example "demo". | `string` | n/a | yes |
| private\_subnet\_ids | Subnets for the servers. They need outbound internet through a NAT gateway to install packages. | `list(string)` | n/a | yes |
| public\_subnet\_ids | Subnets for the load balancer. At least 2, in different availability zones. | `list(string)` | n/a | yes |
| vpc\_id | ID of the VPC to deploy into. | `string` | n/a | yes |
| alarm\_topic\_arn | SNS topic the alarms notify, for example the observability module's alarm\_topic\_arn. | `string` | `null` | no |
| allowed\_cidr\_blocks | IPv4 ranges allowed to reach the load balancer. The default is the whole internet, as for a public website. | `list(string)` | <pre>[<br/>  "0.0.0.0/0"<br/>]</pre> | no |
| ami\_id | AMI for the servers. Leave null to use the latest Amazon Linux 2023. | `string` | `null` | no |
| app\_port | Port the application listens on inside each server. | `number` | `80` | no |
| certificate\_arn | ACM certificate ARN. When set, the load balancer serves HTTPS on 443 and redirects HTTP to it. When null, it serves plain HTTP (fine for demos, not for production). | `string` | `null` | no |
| create\_alarms | Create alarms for server errors and unhealthy servers. Needs alarm\_topic\_arn. | `bool` | `false` | no |
| desired\_capacity | Servers to start with. Scaling then adjusts it between min\_size and max\_size. | `number` | `2` | no |
| health\_check\_path | Path the load balancer requests to decide if a server is healthy. | `string` | `"/"` | no |
| instance\_type | EC2 instance type for the servers. | `string` | `"t3.micro"` | no |
| max\_size | Most servers to run. | `number` | `4` | no |
| min\_size | Fewest servers to run. | `number` | `2` | no |
| root\_volume\_size\_gb | Size of each server's encrypted root disk, in GiB. | `number` | `20` | no |
| tags | Extra tags to add to every resource. | `map(string)` | `{}` | no |
| target\_cpu\_percent | Average CPU the auto scaling group aims for: it adds servers above this and removes them below it. | `number` | `50` | no |
| user\_data | Script run when each server first boots. Leave null for a demo web page served by nginx. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| alb\_arn | ARN of the load balancer. |
| alb\_dns\_name | DNS name of the load balancer. Open http://<this> in a browser, or point your domain at it. |
| alb\_zone\_id | Hosted zone ID of the load balancer, for a Route 53 alias record. |
| autoscaling\_group\_name | Name of the auto scaling group. |
| server\_role\_name | IAM role the servers use. Attach extra policies here when the app needs AWS access. |
| server\_security\_group\_id | Security group of the servers, for allowing them into a database or cache. |
| target\_group\_arn | ARN of the target group the servers register in. |
<!-- END_TF_DOCS -->

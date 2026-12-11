# vpc

A VPC spread across 2 or 3 availability zones, with public and private
subnets, NAT gateways and VPC flow logs.

```text
                         Internet
                            │
                   ┌────────┴─────────┐
                   │ Internet gateway │
                   └────────┬─────────┘
          ┌─────────────────┼─────────────────┐
   ┌──────┴──────┐                     ┌──────┴──────┐
   │ Public  AZ a│  NAT gateway        │ Public  AZ b│  NAT gateway
   └──────┬──────┘                     └──────┬──────┘   (one shared if
   ┌──────┴──────┐                     ┌──────┴──────┐   single_nat_gateway)
   │ Private AZ a│                     │ Private AZ b│
   └─────────────┘                     └─────────────┘
        flow logs ──▶ CloudWatch log group (retention set)
```

## What it does

- Public subnets route to the internet gateway. They do not give out public
  IPs by default; put load balancers here.
- Private subnets reach the internet only through a NAT gateway; put servers
  and containers here.
- The default security group is locked down with no rules, so nothing uses it
  by accident.
- Subnets carry the Kubernetes load balancer tags, so the VPC also works for
  EKS.
- Flow logs record traffic to a CloudWatch log group, written by a role that
  only this account can use.

## Usage

```hcl
module "vpc" {
  source = "github.com/dupsy-hub/terraform-aws-platform//modules/vpc?ref=v1.0.0"

  name               = "demo"
  cidr_block         = "10.0.0.0/16"
  single_nat_gateway = true # cheaper for test environments
}
```

## Cost

NAT gateways are the main cost: about US$0.045 an hour each in us-east-1,
plus data processing. Use `single_nat_gateway = true` outside production, or
`enable_nat_gateway = false` if private subnets need no internet access.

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
| [aws_cloudwatch_log_group.flow_logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_default_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group) | resource |
| [aws_eip.nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip) | resource |
| [aws_flow_log.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/flow_log) | resource |
| [aws_iam_role.flow_logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.flow_logs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_internet_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway) | resource |
| [aws_nat_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/nat_gateway) | resource |
| [aws_route.private_nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route.public_internet](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route_table.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table_association.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_route_table_association.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_subnet.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_subnet.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |
| [aws_availability_zones.available](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/availability_zones) | data source |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.flow_logs_assume](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.flow_logs_write](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource, for example "demo". | `string` | n/a | yes |
| az\_count | How many availability zones to spread subnets across. | `number` | `2` | no |
| cidr\_block | IPv4 address range for the VPC. | `string` | `"10.0.0.0/16"` | no |
| enable\_flow\_logs | Send VPC flow logs to a CloudWatch log group. | `bool` | `true` | no |
| enable\_nat\_gateway | Create NAT gateways so private subnets can reach the internet. | `bool` | `true` | no |
| flow\_log\_kms\_key\_arn | Optional KMS key ARN to encrypt the flow log group. Leave null to use CloudWatch's default encryption. | `string` | `null` | no |
| flow\_log\_retention\_days | How many days to keep flow logs. | `number` | `30` | no |
| flow\_log\_traffic\_type | Which traffic to log: ACCEPT, REJECT or ALL. | `string` | `"ALL"` | no |
| single\_nat\_gateway | Use one shared NAT gateway instead of one per zone. Cheaper, but private subnets lose internet access if that zone fails. Good for test environments. | `bool` | `false` | no |
| subnet\_newbits | Bits added to the VPC prefix for each subnet. With a /16 VPC, 4 gives /20 subnets (4,091 usable addresses each). | `number` | `4` | no |
| tags | Extra tags to add to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| azs | Availability zones the subnets are in, in order. |
| flow\_log\_group\_name | Name of the CloudWatch log group holding flow logs, or null when flow logs are off. |
| nat\_public\_ips | Public IPs of the NAT gateways. Outbound traffic from private subnets comes from these addresses. |
| private\_route\_table\_ids | IDs of the private route tables, for adding VPC endpoints or peering routes. |
| private\_subnet\_ids | IDs of the private subnets, one per zone, in the same order as azs. |
| public\_subnet\_ids | IDs of the public subnets, one per zone, in the same order as azs. |
| vpc\_cidr\_block | IPv4 range of the VPC. |
| vpc\_id | ID of the VPC. |
<!-- END_TF_DOCS -->

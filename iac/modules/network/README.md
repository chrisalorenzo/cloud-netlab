# network module

Reusable AWS VPC building block: VPC, public + private subnets across AZs, an internet gateway, a public route table, VPC flow logs to CloudWatch Logs, and a baseline (deny-inbound, narrow default egress) security group.

Written as a module, not copy-pasted HCL, so `environments/dev` (and a future `environments/prod`) consume the same code with different inputs. That's the "reusable module design" the role asks for and the thing my Proxmox homelab IaC didn't yet demonstrate.

## Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `name` | string | (none) | Name prefix for all resources |
| `vpc_cidr` | string | `10.30.0.0/16` | VPC CIDR |
| `azs` | list(string) | `["us-east-1a","us-east-1b"]` | AZs to spread across |
| `public_subnet_cidrs` | list(string) | two /24s | Public subnet CIDRs (one per AZ) |
| `private_subnet_cidrs` | list(string) | two /24s | Private subnet CIDRs (one per AZ) |
| `map_public_ip_on_launch` | bool | `false` | Auto-assign public IPv4 on launch in public subnets |
| `baseline_egress_rules` | list(object) | TCP 443 to `vpc_cidr` | Outbound rules for the baseline security group |
| `enable_flow_logs` | bool | `true` | Send VPC flow logs to CloudWatch Logs |
| `flow_log_traffic_type` | string | `"ALL"` | VPC traffic type to log (`ACCEPT`, `REJECT`, `ALL`) |
| `flow_log_retention_days` | number | `30` | CloudWatch log group retention in days |
| `flow_log_kms_key_id` | string | `null` | Optional KMS key ARN for the flow logs log group |
| `tags` | map(string) | `{}` | Tags applied to everything |

## Outputs

`vpc_id`, `vpc_cidr`, `public_subnet_ids`, `private_subnet_ids`, `baseline_security_group_id`, `flow_log_id`, `flow_log_group_name`.

## Homelab mapping

The AWS resources are defined in code and have not been applied. The home network uses a UniFi UDM Pro and USW-24-PoE with a flat LAN; VLAN segmentation and inter-VLAN firewall policy remain planned.

| AWS concept | Home-network counterpart | Home status |
| --- | --- | --- |
| VPC | Network behind the edge firewall | Current flat LAN |
| Internet gateway | WAN uplink through the UDM Pro | Current network baseline |
| Public subnet | DMZ VLAN | Planned segmentation |
| Private subnet | Internal VLANs | Planned segmentation |
| Public route table | Default route out the WAN | Current flat-network routing |
| Baseline security group | Segmented firewall policy | Planned policy work |

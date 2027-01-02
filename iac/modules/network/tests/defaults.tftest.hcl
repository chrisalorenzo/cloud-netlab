mock_provider "aws" {
  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:us-east-1:123456789012:log-group:/aws/vpc/test-net-flow-logs"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/test-net-vpc-flow-logs"
    }
  }
}

variables {
  name = "test-net"
}

run "safe_defaults" {
  command = plan

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == false])
    error_message = "Public subnets must not auto-assign public IPs by default."
  }

  assert {
    condition     = length(aws_security_group.baseline.egress) == 1
    error_message = "Baseline security group should have one narrow default egress rule."
  }

  assert {
    condition     = !anytrue([for r in aws_security_group.baseline.egress : contains(r.cidr_blocks, "0.0.0.0/0")])
    error_message = "Baseline security group must not allow 0.0.0.0/0 egress by default."
  }

  assert {
    condition     = alltrue([for r in aws_security_group.baseline.egress : length(r.cidr_blocks) == 1 && r.cidr_blocks[0] == "10.30.0.0/16" && r.protocol == "tcp" && r.from_port == 443 && r.to_port == 443])
    error_message = "Default baseline egress must be scoped to TCP 443 within the VPC CIDR."
  }

  assert {
    condition     = length(aws_flow_log.this) == 1 && aws_flow_log.this[0].traffic_type == "ALL" && aws_flow_log.this[0].log_destination_type == "cloud-watch-logs"
    error_message = "VPC flow logs must be enabled to CloudWatch Logs by default."
  }

  assert {
    condition     = length(aws_cloudwatch_log_group.flow_logs) == 1 && aws_cloudwatch_log_group.flow_logs[0].retention_in_days == 30
    error_message = "VPC flow log CloudWatch log group must default to 30 days retention."
  }

  assert {
    condition     = length(aws_iam_role.flow_logs) == 1 && length(aws_iam_role_policy.flow_logs) == 1
    error_message = "VPC flow logs must create a dedicated IAM role and policy by default."
  }

  assert {
    condition     = !anytrue([for stmt in jsondecode(aws_iam_role_policy.flow_logs[0].policy).Statement : stmt.Resource == "*"])
    error_message = "VPC flow log IAM policy must scope resources to the log group ARN, not '*'."
  }
}

run "opt_in_overrides" {
  command = plan

  variables {
    map_public_ip_on_launch = true
    enable_flow_logs        = false
    baseline_egress_rules = [
      {
        description = "Allow DNS within VPC"
        from_port   = 53
        to_port     = 53
        protocol    = "udp"
        cidr_blocks = ["10.30.0.0/16"]
      }
    ]
  }

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == true])
    error_message = "Public subnets should honor map_public_ip_on_launch = true."
  }

  assert {
    condition     = length(aws_flow_log.this) == 0 && length(aws_cloudwatch_log_group.flow_logs) == 0 && length(aws_iam_role.flow_logs) == 0
    error_message = "Disabling flow logs should omit flow log, log group, and IAM resources."
  }

  assert {
    condition     = length(aws_security_group.baseline.egress) == 1 && one(aws_security_group.baseline.egress).from_port == 53
    error_message = "Baseline security group should honor custom baseline_egress_rules."
  }
}

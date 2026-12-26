# Diagrams

The VPC drawing is a hand-written SVG. The drift check uses a short Mermaid flow.

| Diagram | Description |
|---|---|
| [`network` module + drift check](vpc-module.md) | VPC / subnets / IGW / routing / baseline SG, and a Python CLI that compares supplied expected and actual YAML snapshots without AWS API calls |

# Default Transit Gateway Architecture

```text
                                       [ Internet ]
                                             | (SSH)
                                             v
+-----------------------------------------------------------------------------------+
|  AWS Cloud                                                                        |
|                                                                                   |
|  +-----------------------------------+                                            |
|  | VPC A (10.0.0.0/16)               |                                            |
|  |                                   |                                            |
|  |  [Public Subnet]                  |                                            |
|  |    +-------------------------+    |                                            |
|  |    | ec2: vpc-a-bastion      |    |                                            |
|  |    +-------------------------+    |                                            |
|  |              | (SSH)              |                                            |
|  |              v                    |                                            |
|  |  [Private Subnet]                 |          +--------------------------+      |
|  |    +-------------------------+    |          | Transit Gateway          |      |
|  |    | ec2: vpc-a-app          |    |          | (tgw-default)            |      |
|  |    | Route: 30.0.0.0/8 -> TGW|======(Att)====|                          |      |
|  |    +-------------------------+    |          | - Default Association: ON|      |
|  +-----------------------------------+          | - Default Propagation: ON|      |
|                                                 +--------------------------+      |
|                                                    ||                  ||         |
|  +-----------------------------------+             ||                  ||         |
|  | VPC B (20.0.0.0/16)               |             ||                  ||         |
|  |                                   |             ||                  ||         |
|  |  [Private Subnet]                 |             ||                  ||         |
|  |    +-------------------------+    |             ||                  ||         |
|  |    | (No EC2 deployed)       |======(Att)=======++                  ||         |
|  |    +-------------------------+    |                                 ||         |
|  +-----------------------------------+                                 ||         |
|                                                                        ||         |
|  +-----------------------------------+                                 ||         |
|  | VPC C (30.0.0.0/16)               |                                 ||         |
|  |                                   |                                 ||         |
|  |  [Private Subnet]                 |                                 ||         |
|  |    +-------------------------+    |                                 ||         |
|  |    | ec2: vpc-c-app          |======(Att)===========================++         |
|  |    | Route: 10.0.0.0/8 -> TGW|    |                                            |
|  |    +-------------------------+    |                                            |
|  +-----------------------------------+                                            |
|                                                                                   |
+-----------------------------------------------------------------------------------+

Legend:
======(Att)====== : Transit Gateway VPC Attachment
```

## Architecture Summary
* **VPC A (10.0.0.0/16)**: Contains a Bastion host in the public subnet for external SSH access. An internal app instance is deployed in the private subnet. Traffic to `30.0.0.0/8` is routed via the Transit Gateway.
* **VPC B (20.0.0.0/16)**: Fully configured networking and attached to the Transit Gateway, but no EC2 instances are currently deployed.
* **VPC C (30.0.0.0/16)**: Contains an app instance in its private subnet. Traffic to `10.0.0.0/8` is routed via the Transit Gateway.
* **Transit Gateway (`tgw-default`)**: Interconnects all three VPCs via attachments on their private subnets, with default route propagation and association enabled.
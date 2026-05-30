# Restricted Transit Gateway Architecture

```text
                                       [ Internet ]
                                             | (SSH)
                                             v
+-----------------------------------------------------------------------------------+
|  AWS Cloud                                                                        |
|                                                                                   |
|  +-----------------------------------+                                            |
|  | VPC A (10.0.0.0/16)               |                                            |
|  |                                   |          +--------------------------+      |
|  |  [Public Subnet]                  |          | Transit Gateway          |      |
|  |    +-------------------------+    |          | (tgw-default)            |      |
|  |    | ec2: vpc-a-bastion      |    |          |                          |      |
|  |    +-------------------------+    |          | Default Association: OFF |      |
|  |              | (SSH)              |          | Default Propagation: OFF |      |
|  |              v                    |          +--------------------------+      |
|  |  [Private Subnet]                 |                      ||                    |
|  |    +-------------------------+    |   +------------------------------------+   |
|  |    | ec2: vpc-a-app          |    |   | TGW Route Table A (Att A)          |   |
|  |    | Route: 30.0.0.0/8 -> TGW|=======>| - Propagates to: VPC C             |   |
|  |    +-------------------------+    |   +------------------------------------+   |
|  +-----------------------------------+                      ||                    |
|                                                             ||                    |
|  +-----------------------------------+   +------------------------------------+   |
|  | VPC B (20.0.0.0/16)               |   | TGW Route Table B (Att B)          |   |
|  |                                   |   | - Propagates to: VPC C             |   |
|  |  [Private Subnet]                 |   +------------------------------------+   |
|  |    +-------------------------+    |                      ||                    |
|  |    | (No EC2 deployed)       |===========================++                    |
|  |    +-------------------------+    |                                            |
|  +-----------------------------------+                                            |
|                                                                                   |
|  +-----------------------------------+   +------------------------------------+   |
|  | VPC C (30.0.0.0/16)               |   | TGW Route Table C (Att C)          |   |
|  |                                   |   | - Propagates to: VPC A             |   |
|  |  [Private Subnet]                 |   | - Propagates to: VPC B             |   |
|  |    +-------------------------+    |   +------------------------------------+   |
|  |    | ec2: vpc-c-app          |    |                      ||                    |
|  |    | Route: 10.0.0.0/8 -> TGW|===========================++                    |
|  |    +-------------------------+    |                                            |
|  +-----------------------------------+                                            |
|                                                                                   |
+-----------------------------------------------------------------------------------+

Legend:
======> : VPC attached to TGW with a specific custom TGW Route Table
```

## Architecture Summary
* **VPC A (10.0.0.0/16)**:
  * Traffic bound for `30.0.0.0/8` (VPC C) goes to the Transit Gateway.
  * Attached to **TGW Route Table A**, which propagates routes only to **VPC C**.
* **VPC B (20.0.0.0/16)**:
  * Attached to **TGW Route Table B**, which propagates routes only to **VPC C**.
  * No instances currently deployed.
* **VPC C (30.0.0.0/16)**:
  * Traffic bound for `10.0.0.0/8` (VPC A) goes to the Transit Gateway.
  * Attached to **TGW Route Table C**, which propagates routes to both **VPC A** and **VPC B**.
* **Transit Gateway (`tgw-default`)**:
  * Default route propagation and association are disabled.
  * Isolation is achieved by placing each VPC attachment into its own specific custom TGW Route table and explicitly defining who it can propagate to.
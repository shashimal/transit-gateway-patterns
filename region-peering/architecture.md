# Multi-Region Transit Gateway Peering Architecture

This document describes the network architecture and routing flow for the Transit Gateway (TGW) peering setup between `ap-southeast-1` and `ap-southeast-2`.

## Network Diagram

### Text-Based Diagram
```text
                                        [ Internet ]
                                              | (SSH)
                                              v
+-------------------------------------------------------------------------------------------------------+
|  AWS Cloud                                                                                            |
|                                                                                                       |
|  ==================== [ Region: ap-southeast-1 ] ====================                                 |
|                                                                                                       |
|  +-------------------------------------+                                                              |
|  | VPC A (10.1.0.0/16)                 |                                                              |
|  |                                     |            +----------------------------+                    |
|  |  [Public Subnet]                    |            | Transit Gateway A (tgw-a)  |                    |
|  |    +---------------------------+    |            |                            |                    |
|  |    | ec2: vpc-a-bastion        |    |            | Custom Route Table:        |                    |
|  |    +---------------------------+    |            |   - Assoc/Prop: VPC A      |                    |
|  |              | (SSH)                |            |   - Static Route:          |                    |
|  |              v                      |            |     10.2.0.0/16 -> Peering |                    |
|  |  [Private Subnet]                   |            +----------------------------+                    |
|  |    +---------------------------+    |                          ||                                  |
|  |    | ec2: vpc-a-app            |    |                          || (VPC Attachment)                 |
|  |    | Route: 10.2.0.0/16 -> TGW |===============================+                                   |
|  |    +---------------------------+    |                                                              |
|  +-------------------------------------+                                                              |
|                                                                                                       |
|                                                     ||                                                |
|                                                     || (TGW Peering Connection)                       |
|                                                     v                                                 |
|                                                                                                       |
|  ==================== [ Region: ap-southeast-2 ] ====================                                 |
|                                                                                                       |
|  +-------------------------------------+                                                              |
|  | VPC B (10.2.0.0/16)                 |                                                              |
|  |                                     |            +----------------------------+                    |
|  |  [Private Subnet]                   |            | Transit Gateway B (tgw-b)  |                    |
|  |    +---------------------------+    |            |                            |                    |
|  |    | ec2: vpc-b-app            |    |            | Custom Route Table:        |                    |
|  |    | Route: 10.1.0.0/16 -> TGW |================   - Assoc/Prop: VPC B      |                    |
|  |    +---------------------------+    |    (VPC)   |   - Static Route:          |                    |
|  +-------------------------------------+  Attach.   |     10.1.0.0/16 -> Peering |                    |
|                                                     +----------------------------+                    |
|                                                                                                       |
+-------------------------------------------------------------------------------------------------------+
```

### Mermaid Diagram
```mermaid
graph TD
    subgraph ap-southeast-1 [Region: ap-southeast-1]
        subgraph vpc_a [VPC A - 10.1.0.0/16]
            bastion[Bastion Host <br> Public Subnet]
            ec2_a[Private EC2 A <br> Private Subnet]
        end
        tgw_a[Transit Gateway A]
    end

    subgraph ap-southeast-2 [Region: ap-southeast-2]
        subgraph vpc_b [VPC B - 10.2.0.0/16]
            ec2_b[Private EC2 B <br> Private Subnet]
        end
        tgw_b[Transit Gateway B]
    end

    %% Access path
    Internet((Internet)) -->|SSH| bastion
    bastion -->|SSH| ec2_a

    %% Peering path
    ec2_a <-->|VPC A Attach| tgw_a
    tgw_a <-->|TGW Peering| tgw_b
    tgw_b <-->|VPC B Attach| ec2_b
```

---

## Architectural Details

### 1. VPC Layouts
- **VPC A (ap-southeast-1)**:
  - CIDR block: `10.1.0.0/16`.
  - Public Subnets: Hosts the Bastion instance which acts as a secure SSH jump-box.
  - Private Subnets: Hosts the private instance (`vpc-a-app`) from which we perform the ping test.
- **VPC B (ap-southeast-2)**:
  - CIDR block: `10.2.0.0/16`.
  - Private Subnets: Hosts the private instance (`vpc-b-app`) which receives the ping.

### 2. Transit Gateway Layouts
- **TGW A (ap-southeast-1)**:
  - Custom TGW Route Table (`tgw-a-rt`) is associated with the VPC A attachment **AND** the TGW Peering attachment.
  - Subnet route table propagates the local VPC A CIDR (`10.1.0.0/16`).
  - Contains a static route: `10.2.0.0/16` -> TGW Peering Attachment.
- **TGW B (ap-southeast-2)**:
  - Custom TGW Route Table (`tgw-b-rt`) is associated with the VPC B attachment **AND** the TGW Peering attachment.
  - Subnet route table propagates the local VPC B CIDR (`10.2.0.0/16`).
  - Contains a static route: `10.1.0.0/16` -> TGW Peering Attachment.

> [!IMPORTANT]
> Because default route table association is disabled (`enable_default_route_table_association = false`) on both Transit Gateways, the cross-region TGW Peering attachment itself must be explicitly associated with each region's custom TGW Route Table (`tgw-a-rt` and `tgw-b-rt`). Without this association, traffic arriving at a TGW from the peering connection cannot be routed to its local VPC attachment, causing 100% packet loss.


### 3. Packet Routing Flow (Ping Test)
1. **ICMP Request**:
   - Sent from `vpc-a-app` (`10.1.11.X`) targeting `vpc-b-app` (`10.2.11.Y`).
   - Private route table in VPC A routes `10.2.0.0/16` to **TGW A**.
   - TGW A looks up its route table and forwards the packet to the **Peering Connection**.
   - The packet traverses the AWS cross-region backbone to **TGW B**.
   - TGW B looks up its route table and forwards the packet to the **VPC B Attachment**.
   - The packet is received by `vpc-b-app`.

2. **ICMP Reply**:
   - Sent from `vpc-b-app` (`10.2.11.Y`) targeting `vpc-a-app` (`10.1.11.X`).
   - Private route table in VPC B routes `10.1.0.0/16` to **TGW B**.
   - TGW B looks up its route table and forwards the packet to the **Peering Connection**.
   - The packet traverses the AWS cross-region backbone back to **TGW A**.
   - TGW A looks up its route table and forwards the packet to the **VPC A Attachment**.
   - The reply packet is received by `vpc-a-app`.

# Centralized egress architecture: all internet-bound traffic from spoke VPCs (vpc_a, vpc_b)
# is routed through the egress VPC, which owns the NAT gateway and internet gateway.
# Two TGW route tables enforce traffic separation:
#   - spoke_vpc_route_table : associated with spokes; default route sends traffic to egress VPC.
#                             A 10.0.0.0/8 blackhole prevents spoke-to-spoke routing via TGW.
#   - egress_vpc_route_table: associated with egress VPC; spoke CIDR routes are learned via
#                             propagation so return traffic can reach the correct spoke.

locals {
  common_tags = {
    Environment = "dev"
    Terraform   = "true"
  }

  spoke_vpc_keys = toset(["vpc_a", "vpc_b"])
}

module "tgw" {
  source  = "terraform-aws-modules/transit-gateway/aws"
  version = "~>3.2"

  name = "egress-tgw"

  create_tgw_routes                      = false
  enable_default_route_table_propagation = false
  enable_default_route_table_association = false
  share_tgw                              = false

  vpc_attachments = {
    vpc_a = {
      vpc_id                          = module.vpc_a.vpc_id
      subnet_ids                      = module.vpc_a.private_subnets
      transit_gateway_attachment_name = "vpc-a-attachment"
    }
    vpc_b = {
      vpc_id                          = module.vpc_b.vpc_id
      subnet_ids                      = module.vpc_b.private_subnets
      transit_gateway_attachment_name = "vpc-b-attachment"
    }
    vpc_egress = {
      vpc_id                          = module.egress_vpc.vpc_id
      subnet_ids                      = module.egress_vpc.private_subnets
      transit_gateway_attachment_name = "egress-vpc-attachment"
    }
  }

  tags = local.common_tags
}

resource "aws_ec2_transit_gateway_route_table" "spoke_vpc_route_table" {
  transit_gateway_id = module.tgw.ec2_transit_gateway_id

  tags = merge(local.common_tags, {
    Name = "spoke vpc route table"
  })
}

resource "aws_ec2_transit_gateway_route" "spoke_vpc_blackhole_rfc1918" {
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spoke_vpc_route_table.id
  destination_cidr_block         = "10.0.0.0/8"
  blackhole                      = true
  depends_on                     = [module.tgw]
}

resource "aws_ec2_transit_gateway_route" "spoke_vpc_to_internet" {
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spoke_vpc_route_table.id
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_egress"].id
}

resource "aws_ec2_transit_gateway_route_table_association" "spoke_attachment" {
  for_each = local.spoke_vpc_keys

  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spoke_vpc_route_table.id
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment[each.key].id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "vpc_egress_attachment_propagation" {
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_egress"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spoke_vpc_route_table.id
}

resource "aws_ec2_transit_gateway_route_table" "egress_vpc_route_table" {
  transit_gateway_id = module.tgw.ec2_transit_gateway_id

  tags = merge(local.common_tags, {
    Name = "egress vpc route table"
  })
}

resource "aws_ec2_transit_gateway_route_table_association" "vpc_egress_attachment_association" {
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.egress_vpc_route_table.id
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_egress"].id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "spoke_attachment_propagation" {
  for_each = local.spoke_vpc_keys

  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.egress_vpc_route_table.id
}
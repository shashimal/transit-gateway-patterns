# Transit Gateway A in ap-southeast-1
module "tgw_a" {
  source  = "terraform-aws-modules/transit-gateway/aws"
  version = "~> 3.2"

  name = "tgw-a"

  create_tgw_routes                      = false
  enable_default_route_table_association = false
  enable_default_route_table_propagation = false
  share_tgw                              = false

  vpc_attachments = {
    vpc_a = {
      vpc_id     = module.vpc_a.vpc_id
      subnet_ids = module.vpc_a.private_subnets
    }
  }

  tags = {
    Name = "tgw-a"
  }
}

# Transit Gateway B in ap-southeast-2
module "tgw_b" {
  source  = "terraform-aws-modules/transit-gateway/aws"
  version = "~> 3.2"
  providers = {
    aws = aws.ap-southeast-2
  }

  name = "tgw-b"

  create_tgw_routes                      = false
  enable_default_route_table_association = false
  enable_default_route_table_propagation = false
  share_tgw                              = false

  vpc_attachments = {
    vpc_b = {
      vpc_id     = module.vpc_b.vpc_id
      subnet_ids = module.vpc_b.private_subnets
    }
  }

  tags = {
    Name = "tgw-b"
  }
}

############## Create TGW Peering Connection ###################
################################################################

# Create TGW Peering Connection (Requestor: TGW A in ap-southeast-1)
resource "aws_ec2_transit_gateway_peering_attachment" "peering" {
  peer_region             = "ap-southeast-2"
  peer_transit_gateway_id = module.tgw_b.ec2_transit_gateway_id
  transit_gateway_id      = module.tgw_a.ec2_transit_gateway_id
  tags = {
    Name = "tgw-peering-a-to-b"
  }
}

# Accept TGW Peering Connection (Accepter: TGW B in ap-southeast-2)
resource "aws_ec2_transit_gateway_peering_attachment_accepter" "accepter" {
  provider                      = aws.ap-southeast-2
  transit_gateway_attachment_id = aws_ec2_transit_gateway_peering_attachment.peering.id
  tags = {
    Name = "tgw-peering-accepter"
  }
}

############## VPC A TGW Route Tables and Associations ###################
################################################################

# Custom TGW Route Table for VPC A in TGW A
resource "aws_ec2_transit_gateway_route_table" "tgw_a_rt" {
  transit_gateway_id = module.tgw_a.ec2_transit_gateway_id
  tags = {
    Name = "tgw-a-rt"
  }
}

# Associate VPC A attachment with TGW A route table
resource "aws_ec2_transit_gateway_route_table_association" "tgw_a_assoc" {
  transit_gateway_attachment_id  = module.tgw_a.ec2_transit_gateway_vpc_attachment["vpc_a"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.tgw_a_rt.id
}

# # Propagate VPC A route to TGW A route table
resource "aws_ec2_transit_gateway_route_table_propagation" "tgw_a_prop" {
  transit_gateway_attachment_id  = module.tgw_a.ec2_transit_gateway_vpc_attachment["vpc_a"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.tgw_a_rt.id
}

# # Route VPC B's CIDR (10.2.0.0/16) to the Peering connection
resource "aws_ec2_transit_gateway_route" "tgw_a_to_peering" {
  destination_cidr_block         = "10.2.0.0/16"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment.peering.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.tgw_a_rt.id

  depends_on = [
    aws_ec2_transit_gateway_peering_attachment_accepter.accepter
  ]
}

# # Associate the peering attachment with TGW A route table in ap-southeast-1
resource "aws_ec2_transit_gateway_route_table_association" "tgw_a_peering_assoc" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment.peering.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.tgw_a_rt.id

  depends_on = [
    aws_ec2_transit_gateway_peering_attachment_accepter.accepter
  ]
}


############## VPC B TGW Route Tables and Associations ###################
################################################################

#Custom TGW Route Table for VPC B in TGW B
resource "aws_ec2_transit_gateway_route_table" "tgw_b_rt" {
  provider           = aws.ap-southeast-2
  transit_gateway_id = module.tgw_b.ec2_transit_gateway_id
  tags = {
    Name = "tgw-b-rt"
  }
}

# Associate VPC B attachment with TGW B route table
resource "aws_ec2_transit_gateway_route_table_association" "tgw_b_assoc" {
  provider                       = aws.ap-southeast-2
  transit_gateway_attachment_id  = module.tgw_b.ec2_transit_gateway_vpc_attachment["vpc_b"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.tgw_b_rt.id
}

# # Propagate VPC B route to TGW B route table
resource "aws_ec2_transit_gateway_route_table_propagation" "tgw_b_prop" {
  provider                       = aws.ap-southeast-2
  transit_gateway_attachment_id  = module.tgw_b.ec2_transit_gateway_vpc_attachment["vpc_b"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.tgw_b_rt.id
}
#
# # Route VPC A's CIDR (10.1.0.0/16) to the Peering connection
resource "aws_ec2_transit_gateway_route" "tgw_b_to_peering" {
  provider                       = aws.ap-southeast-2
  destination_cidr_block         = "10.1.0.0/16"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment.peering.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.tgw_b_rt.id

  depends_on = [
    aws_ec2_transit_gateway_peering_attachment_accepter.accepter
  ]
}

# Associate the peering attachment with TGW B route table in ap-southeast-2
resource "aws_ec2_transit_gateway_route_table_association" "tgw_b_peering_assoc" {
  provider                       = aws.ap-southeast-2
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment.peering.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.tgw_b_rt.id

  depends_on = [
    aws_ec2_transit_gateway_peering_attachment_accepter.accepter
  ]
}


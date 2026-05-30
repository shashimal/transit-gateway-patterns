module "tgw" {
  source  = "terraform-aws-modules/transit-gateway/aws"
  version = "~>3.2"

  name = "tgw-default"

  create_tgw_routes                      = false
  enable_default_route_table_association = false
  enable_default_route_table_propagation = false
  share_tgw                              = false

  tags = {
    Name = "tgw-default"
  }

  vpc_attachments = {
    vpc_a = {
      vpc_id     = module.vpc_a.vpc_id
      subnet_ids = module.vpc_a.private_subnets
    }
    vpc_b = {
      vpc_id     = module.vpc_b.vpc_id
      subnet_ids = module.vpc_b.private_subnets
    }
    vpc_c = {
      vpc_id     = module.vpc_c.vpc_id
      subnet_ids = module.vpc_c.private_subnets
    }
  }
}

#VPC-A tgw route table and route propagation
resource "aws_ec2_transit_gateway_route_table" "att_a_route_table" {
  transit_gateway_id = module.tgw.ec2_transit_gateway_id
  tags = {
    Name = "tgw-att-a-route-table"
  }
}
resource "aws_ec2_transit_gateway_route_table_association" "att_a_association" {
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_a"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.att_a_route_table.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "att_a_to_att_c_propagation" {
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_c"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.att_a_route_table.id
}

#VPC-B  tgw route table and route propagation
resource "aws_ec2_transit_gateway_route_table" "att_b_route_table" {
  transit_gateway_id = module.tgw.ec2_transit_gateway_id
  tags = {
    Name = "tgw-att-b-route-table"
  }
}

resource "aws_ec2_transit_gateway_route_table_association" "att_b_association" {
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_b"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.att_b_route_table.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "att_b_to_att_c_propagation" {
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_c"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.att_b_route_table.id
}

#VPC-C  tgw route table and route propagation
resource "aws_ec2_transit_gateway_route_table" "att_c_route_table" {
  transit_gateway_id = module.tgw.ec2_transit_gateway_id
  tags = {
    Name = "tgw-att-c-route-table"
  }
}
resource "aws_ec2_transit_gateway_route_table_association" "att_c_association" {
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_c"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.att_c_route_table.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "att_c_to_att_a_propagation" {
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_a"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.att_c_route_table.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "att_c_to_att_b_propagation" {
  transit_gateway_attachment_id  = module.tgw.ec2_transit_gateway_vpc_attachment["vpc_b"].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.att_c_route_table.id
}
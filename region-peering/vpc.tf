data "aws_availability_zones" "available_a" {
  state = "available"
}

data "aws_availability_zones" "available_b" {
  provider = aws.ap-southeast-2
  state    = "available"
}

# VPC A in ap-southeast-1
module "vpc_a" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = "vpc-a"
  cidr = "10.1.0.0/16"
  azs  = [data.aws_availability_zones.available_a.names[0], data.aws_availability_zones.available_a.names[1]]

  private_subnets = ["10.1.11.0/24", "10.1.12.0/24"]
  public_subnets  = ["10.1.1.0/24", "10.1.2.0/24"]

  private_subnet_names = ["vpcA-private-subnet-1", "vpcA-private-subnet-2"]
  public_subnet_names  = ["vpcA-public-subnet-1", "vpcA-public-subnet-2"]

  enable_dns_hostnames = true
  enable_dns_support   = true

  enable_nat_gateway = true
  single_nat_gateway = true
}

# VPC B in ap-southeast-2
module "vpc_b" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"
  providers = {
    aws = aws.ap-southeast-2
  }

  name = "vpc-b"
  cidr = "10.2.0.0/16"
  azs  = [data.aws_availability_zones.available_b.names[0], data.aws_availability_zones.available_b.names[1]]

  private_subnets = ["10.2.11.0/24", "10.2.12.0/24"]
  public_subnets  = ["10.2.1.0/24", "10.2.2.0/24"]

  private_subnet_names = ["vpcB-private-subnet-1", "vpcB-private-subnet-2"]
  public_subnet_names  = ["vpcB-public-subnet-1", "vpcB-public-subnet-2"]

  enable_dns_hostnames = true
  enable_dns_support   = true

  enable_nat_gateway = true
  single_nat_gateway = true
}

# VPC A routing to TGW A (destination VPC B)
resource "aws_route" "vpc_a_to_tgw" {
  count                  = length(module.vpc_a.private_route_table_ids)
  route_table_id         = module.vpc_a.private_route_table_ids[count.index]
  destination_cidr_block = "10.2.0.0/16"
  transit_gateway_id     = module.tgw_a.ec2_transit_gateway_id
}

# VPC B routing to TGW B (destination VPC A)
resource "aws_route" "vpc_b_to_tgw" {
  provider               = aws.ap-southeast-2
  count                  = length(module.vpc_b.private_route_table_ids)
  route_table_id         = module.vpc_b.private_route_table_ids[count.index]
  destination_cidr_block = "10.1.0.0/16"
  transit_gateway_id     = module.tgw_b.ec2_transit_gateway_id
}

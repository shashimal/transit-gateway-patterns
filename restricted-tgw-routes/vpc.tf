locals {
  vpc_a_cidr                = "10.0.0.0/16"
  vpc_a_public_subnet_cidr  = ["10.0.1.0/24", "10.0.2.0/24"]
  vpc_a_private_subnet_cidr = ["10.0.11.0/24", "10.0.12.0/24"]

  vpc_b_cidr                = "20.0.0.0/16"
  vpc_b_public_subnet_cidr  = ["20.0.1.0/24", "20.0.2.0/24"]
  vpc_b_private_subnet_cidr = ["20.0.11.0/24", "20.0.12.0/24"]

  vpc_c_cidr                = "30.0.0.0/16"
  vpc_c_public_subnet_cidr  = ["30.0.1.0/24", "30.0.2.0/24"]
  vpc_c_private_subnet_cidr = ["30.0.11.0/24", "30.0.12.0/24"]
}


module "vpc_a" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = "vpc-a"

  azs             = [data.aws_availability_zones.available.names[0], data.aws_availability_zones.available.names[1]]
  cidr            = local.vpc_a_cidr
  private_subnets = local.vpc_a_private_subnet_cidr
  public_subnets  = local.vpc_a_public_subnet_cidr

  private_subnet_names = ["vpcA-app-subnet-1", "vpcA-app-subnet-2"]
  public_subnet_names  = ["vpcA-public-subnet-1", "vpcA-public-subnet-2"]

  enable_dns_hostnames = true
  enable_dns_support   = true

  enable_nat_gateway = true
  single_nat_gateway = true

}

module "vpc_b" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = "vpc-b"

  azs             = [data.aws_availability_zones.available.names[0], data.aws_availability_zones.available.names[1]]
  cidr            = local.vpc_b_cidr
  public_subnets  = local.vpc_b_public_subnet_cidr
  private_subnets = local.vpc_b_private_subnet_cidr

  private_subnet_names = ["vpcB-app-subnet-1", "vpcB-app-subnet-2"]
  public_subnet_names  = ["vpcB-public-subnet-1", "vpcB-public-subnet-2"]

  enable_dns_hostnames = true
  enable_dns_support   = true
  single_nat_gateway   = true
}

module "vpc_c" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = "vpc-c"

  azs             = [data.aws_availability_zones.available.names[0], data.aws_availability_zones.available.names[1]]
  cidr            = local.vpc_c_cidr
  public_subnets  = local.vpc_c_public_subnet_cidr
  private_subnets = local.vpc_c_private_subnet_cidr

  private_subnet_names = ["vpcC-app-subnet-1", "vpcC-app-subnet-2"]
  public_subnet_names  = ["vpcC-public-subnet-1", "vpcC-public-subnet-2"]

  enable_dns_hostnames = true
  enable_dns_support   = true
  single_nat_gateway   = true
}


# #VPC A to VPC C
resource "aws_route" "vpc_a_to_vpc_c" {
  route_table_id         = module.vpc_a.private_route_table_ids[0]
  destination_cidr_block = "30.0.0.0/8"
  transit_gateway_id     = module.tgw.ec2_transit_gateway_id
  depends_on             = [module.tgw]
}

#VPC C to VPC A
resource "aws_route" "vpc_c_to_vpc_a" {
  route_table_id         = module.vpc_c.private_route_table_ids[0]
  destination_cidr_block = "10.0.0.0/8"
  transit_gateway_id     = module.tgw.ec2_transit_gateway_id
  depends_on             = [module.tgw]
}
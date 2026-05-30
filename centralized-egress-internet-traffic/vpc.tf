locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  spoke_vpcs = {
    vpc_a = {
      name                 = "vpc-a"
      cidr                 = "10.1.0.0/16"
      private_subnets      = ["10.1.11.0/24", "10.1.12.0/24"]
      public_subnets       = ["10.1.1.0/24", "10.1.2.0/24"]
      private_subnet_names = ["vpc-a-private-subnet-1", "vpc-a-private-subnet-2"]
      public_subnet_names  = ["vpc-a-public-subnet-1", "vpc-a-public-subnet-2"]
    }
    vpc_b = {
      name                 = "vpc-b"
      cidr                 = "10.2.0.0/16"
      private_subnets      = ["10.2.11.0/24", "10.2.12.0/24"]
      public_subnets       = []
      private_subnet_names = ["vpc-b-private-subnet-1", "vpc-b-private-subnet-2"]
      public_subnet_names  = []
    }
  }

  egress_vpc_name             = "egress-vpc"
  egress_vpc_cidr             = "10.3.0.0/16"
  egress_public_subnet_cidrs  = ["10.3.1.0/24", "10.3.2.0/24"]
  egress_private_subnet_cidrs = ["10.3.11.0/24", "10.3.12.0/24"]

  spoke_route_table_ids = {
    vpc_a = module.vpc_a.private_route_table_ids[0]
    vpc_b = module.vpc_b.private_route_table_ids[0]
  }
}

module "vpc_a" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = local.spoke_vpcs.vpc_a.name
  cidr = local.spoke_vpcs.vpc_a.cidr
  azs  = local.azs

  private_subnets      = local.spoke_vpcs.vpc_a.private_subnets
  public_subnets       = local.spoke_vpcs.vpc_a.public_subnets
  private_subnet_names = local.spoke_vpcs.vpc_a.private_subnet_names
  public_subnet_names  = local.spoke_vpcs.vpc_a.public_subnet_names

  enable_dns_hostnames = true
  enable_dns_support   = true
  enable_nat_gateway   = false

  tags = local.common_tags
}

module "vpc_b" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = local.spoke_vpcs.vpc_b.name
  cidr = local.spoke_vpcs.vpc_b.cidr
  azs  = local.azs

  private_subnets      = local.spoke_vpcs.vpc_b.private_subnets
  private_subnet_names = local.spoke_vpcs.vpc_b.private_subnet_names

  enable_dns_hostnames = true
  enable_dns_support   = true
  enable_nat_gateway   = false
  create_igw           = false

  tags = local.common_tags
}

module "egress_vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.6"

  name = local.egress_vpc_name
  cidr = local.egress_vpc_cidr
  azs  = local.azs

  private_subnets      = local.egress_private_subnet_cidrs
  public_subnets       = local.egress_public_subnet_cidrs
  private_subnet_names = ["egress-private-subnet-1", "egress-private-subnet-2"]
  public_subnet_names  = ["egress-public-subnet-1", "egress-public-subnet-2"]

  enable_dns_hostnames = true
  enable_dns_support   = true
  enable_nat_gateway   = true
  single_nat_gateway   = true

  tags = local.common_tags
}

# Default route in each spoke VPC's private route table points to the TGW,
# sending all internet-bound traffic to the egress VPC.
resource "aws_route" "spoke_internet" {
  for_each = local.spoke_route_table_ids

  route_table_id         = each.value
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = module.tgw.ec2_transit_gateway_id
  depends_on             = [module.tgw]
}
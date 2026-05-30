module "tgw" {
  source  = "terraform-aws-modules/transit-gateway/aws"
  version = "~>3.2"

  name = "tgw-default"


  enable_default_route_table_association = true
  enable_default_route_table_propagation = true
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
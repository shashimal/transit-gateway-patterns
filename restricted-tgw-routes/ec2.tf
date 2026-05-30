locals {
  key_name = "New-SG"
}
module "ec2_bastion" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 6.4"

  name                        = "vpc-a-bastion"
  instance_type               = "t2.micro"
  subnet_id                   = module.vpc_a.public_subnets[0]
  associate_public_ip_address = true
  key_name                    = "New-SG"
  security_group_vpc_id       = module.vpc_a.vpc_id

  security_group_ingress_rules = {
    ssh = {
      ip_protocol = "tcp"
      from_port   = 22
      to_port     = 22
      cidr_ipv4   = "0.0.0.0/0"
      description = "SSH from internet"
    }
    icmp = {
      ip_protocol = "icmp"
      from_port   = -1
      to_port     = -1
      cidr_ipv4   = "10.0.0.0/8"
      description = "ICMP from all VPCs"
    }

  }
}

module "ec2_vpc_a_app" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 6.4"

  name                  = "vpc-a-app"
  subnet_id             = module.vpc_a.private_subnets[0]
  key_name              = "New-SG"
  security_group_vpc_id = module.vpc_a.vpc_id

  security_group_ingress_rules = {
    ssh = {
      ip_protocol = "tcp"
      from_port   = 22
      to_port     = 22
      cidr_ipv4   = module.vpc_a.vpc_cidr_block
      description = "SSH from VPC A bastion"
    }
    icmp = {
      ip_protocol = "icmp"
      from_port   = -1
      to_port     = -1
      cidr_ipv4   = "10.0.0.0/8"
      description = "ICMP from all VPCs"
    }
    icmp2 = {
      ip_protocol = "icmp"
      from_port   = -1
      to_port     = -1
      cidr_ipv4   = "30.0.0.0/8"
      description = "ICMP from all VPCs"
    }
  }
}

module "ec2_c_app" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 6.4"

  name                  = "vpc-c-app"
  subnet_id             = module.vpc_c.private_subnets[0]
  key_name              = "New-SG"
  security_group_vpc_id = module.vpc_c.vpc_id

  security_group_ingress_rules = {
    ssh = {
      ip_protocol = "tcp"
      from_port   = 22
      to_port     = 22
      cidr_ipv4   = "10.0.0.0/8"
      description = "SSH via TGW from VPC A"
    }
    icmp = {
      ip_protocol = "icmp"
      from_port   = -1
      to_port     = -1
      cidr_ipv4   = "10.0.0.0/8"
      description = "ICMP from all VPCs"
    }
    icmp2 = {
      ip_protocol = "icmp"
      from_port   = -1
      to_port     = -1
      cidr_ipv4   = "20.0.0.0/8"
      description = "ICMP from all VPCs"
    }
    icmp3 = {
      ip_protocol = "icmp"
      from_port   = -1
      to_port     = -1
      cidr_ipv4   = "30.0.0.0/8"
      description = "ICMP from all VPCs"
    }
  }
}

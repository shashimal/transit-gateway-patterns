# Bastion Host in VPC A (ap-southeast-1)
module "ec2_bastion" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 6.4"

  name                        = "vpc-a-bastion"
  instance_type               = "t2.micro"
  subnet_id                   = module.vpc_a.public_subnets[0]
  associate_public_ip_address = true
  key_name                    = aws_key_pair.key_a.key_name
  security_group_vpc_id       = module.vpc_a.vpc_id

  security_group_ingress_rules = {
    ssh = {
      ip_protocol = "tcp"
      from_port   = 22
      to_port     = 22
      cidr_ipv4   = "0.0.0.0/0"
      description = "SSH from internet"
    }
  }
}

# Private EC2 Instance in VPC A (ap-southeast-1)
module "ec2_vpc_a_app" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 6.4"

  name                  = "vpc-a-app"
  instance_type         = "t2.micro"
  subnet_id             = module.vpc_a.private_subnets[0]
  key_name              = aws_key_pair.key_a.key_name
  security_group_vpc_id = module.vpc_a.vpc_id

  security_group_ingress_rules = {
    ssh = {
      ip_protocol = "tcp"
      from_port   = 22
      to_port     = 22
      cidr_ipv4   = module.vpc_a.vpc_cidr_block
      description = "SSH from VPC A Bastion"
    }
    icmp = {
      ip_protocol = "icmp"
      from_port   = -1
      to_port     = -1
      cidr_ipv4   = "10.2.0.0/16"
      description = "ICMP from VPC B"
    }
  }
}

# Private EC2 Instance in VPC B (ap-southeast-2)
module "ec2_vpc_b_app" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 6.4"
  providers = {
    aws = aws.ap-southeast-2
  }

  name                  = "vpc-b-app"
  instance_type         = "t2.micro"
  subnet_id             = module.vpc_b.private_subnets[0]
  key_name              = aws_key_pair.key_b.key_name
  security_group_vpc_id = module.vpc_b.vpc_id

  security_group_ingress_rules = {
    ssh = {
      ip_protocol = "tcp"
      from_port   = 22
      to_port     = 22
      cidr_ipv4   = "10.1.0.0/16"
      description = "SSH from VPC A"
    }
    icmp = {
      ip_protocol = "icmp"
      from_port   = -1
      to_port     = -1
      cidr_ipv4   = "10.1.0.0/16"
      description = "ICMP from VPC A"
    }
  }
}

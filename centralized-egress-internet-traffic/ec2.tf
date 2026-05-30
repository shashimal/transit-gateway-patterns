# SSH key pair - private key is written to tgw-lab-key.pem in the module directory
resource "tls_private_key" "ec2" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "ec2" {
  key_name   = "tgw-lab-key"
  public_key = tls_private_key.ec2.public_key_openssh
  tags       = local.common_tags
}

resource "local_sensitive_file" "ec2_private_key" {
  content         = tls_private_key.ec2.private_key_pem
  filename        = "${path.module}/tgw-lab-key.pem"
  file_permission = "0600"
}

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# IAM role granting SSM access to all instances.
# This is the only way to connect to vpc-b private instances since the TGW
# blackhole (10.0.0.0/8) prevents SSH from the bastion crossing spoke VPCs.
# SSM traffic exits through the centralized egress NAT gateway.
resource "aws_iam_role" "ec2_ssm" {
  name = "ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "ec2_ssm" {
  role       = aws_iam_role.ec2_ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ec2_ssm" {
  name = "ec2-ssm-profile"
  role = aws_iam_role.ec2_ssm.name
  tags = local.common_tags
}

# ── Security groups ────────────────────────────────────────────────────────────

resource "aws_security_group" "bastion" {
  name        = "bastion-sg"
  description = "Allow SSH inbound from internet, all outbound"
  vpc_id      = module.vpc_a.vpc_id

  ingress {
    description = "SSH from internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "bastion-sg" })
}

resource "aws_security_group" "private_vpc_a" {
  name        = "private-vpc-a-sg"
  description = "Allow SSH and ICMP from bastion only"
  vpc_id      = module.vpc_a.vpc_id

  ingress {
    description     = "SSH from bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  ingress {
    description     = "ICMP from bastion"
    from_port       = -1
    to_port         = -1
    protocol        = "icmp"
    security_groups = [aws_security_group.bastion.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "private-vpc-a-sg" })
}

# vpc-b sits behind the TGW blackhole so SSH from the bastion is not reachable.
# Connect via SSM: aws ssm start-session --target <instance-id>
resource "aws_security_group" "private_vpc_b" {
  name        = "private-vpc-b-sg"
  description = "Allow all outbound; no inbound SSH (use SSM)"
  vpc_id      = module.vpc_b.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, { Name = "private-vpc-b-sg" })
}

# ── Instances ──────────────────────────────────────────────────────────────────

resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.micro"
  subnet_id                   = module.vpc_a.public_subnets[0]
  vpc_security_group_ids      = [aws_security_group.bastion.id]
  key_name                    = aws_key_pair.ec2.key_name
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.ec2_ssm.name

  tags = merge(local.common_tags, { Name = "bastion" })
}

resource "aws_instance" "private_vpc_a" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = module.vpc_a.private_subnets[0]
  vpc_security_group_ids = [aws_security_group.private_vpc_a.id]
  key_name               = aws_key_pair.ec2.key_name
  iam_instance_profile   = aws_iam_instance_profile.ec2_ssm.name

  tags = merge(local.common_tags, { Name = "private-vpc-a" })
}

resource "aws_instance" "private_vpc_b" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = module.vpc_b.private_subnets[0]
  vpc_security_group_ids = [aws_security_group.private_vpc_b.id]
  key_name               = aws_key_pair.ec2.key_name
  iam_instance_profile   = aws_iam_instance_profile.ec2_ssm.name

  tags = merge(local.common_tags, { Name = "private-vpc-b" })
}
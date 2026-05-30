# Generate a TLS Private Key for SSH access
resource "tls_private_key" "peering_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Key Pair in ap-southeast-1 (VPC A)
resource "aws_key_pair" "key_a" {
  key_name   = "peering-key"
  public_key = tls_private_key.peering_key.public_key_openssh
}

# Key Pair in ap-southeast-2 (VPC B)
resource "aws_key_pair" "key_b" {
  provider   = aws.ap-southeast-2
  key_name   = "peering-key"
  public_key = tls_private_key.peering_key.public_key_openssh
}

# Save private key to a local PEM file with 0400 permissions
resource "local_file" "private_key" {
  content         = tls_private_key.peering_key.private_key_pem
  filename        = "${path.module}/peering-key.pem"
  file_permission = "0400"
}

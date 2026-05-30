output "bastion_public_ip" {
  description = "Public IP address of the Bastion host in VPC A"
  value       = module.ec2_bastion.public_ip
}

output "vpc_a_private_ip" {
  description = "Private IP address of the EC2 instance in VPC A"
  value       = module.ec2_vpc_a_app.private_ip
}

output "vpc_b_private_ip" {
  description = "Private IP address of the EC2 instance in VPC B"
  value       = module.ec2_vpc_b_app.private_ip
}

output "ssh_command" {
  description = "Command to SSH into Bastion and forward SSH agent"
  value       = "ssh-add peering-key.pem && ssh -A ec2-user@${module.ec2_bastion.public_ip}"
}

output "ping_command" {
  description = "Command to run from VPC A Private instance to ping VPC B Private instance"
  value       = "ping -c 4 ${module.ec2_vpc_b_app.private_ip}"
}

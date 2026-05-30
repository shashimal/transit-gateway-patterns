output "ssh_key_path" {
  description = "Path to the private key file"
  value       = local_sensitive_file.ec2_private_key.filename
}

output "ssh_to_bastion" {
  description = "Command to SSH into the bastion host"
  value       = "ssh -i tgw-lab-key.pem ec2-user@${aws_instance.bastion.public_ip}"
}

output "ssh_to_private_vpc_a" {
  description = "Run this from the bastion to reach the vpc-a private instance"
  value       = "ssh -i tgw-lab-key.pem ec2-user@${aws_instance.private_vpc_a.private_ip}"
}

output "ssm_to_private_vpc_b" {
  description = "Connect to vpc-b private instance via SSM (SSH from bastion is blocked by TGW blackhole)"
  value       = "aws ssm start-session --target ${aws_instance.private_vpc_b.id} --region ap-southeast-1"
}

output "copy_key_to_bastion" {
  description = "Copy the private key to the bastion before jumping to vpc-a private"
  value       = "scp -i tgw-lab-key.pem tgw-lab-key.pem ec2-user@${aws_instance.bastion.public_ip}:~/.ssh/"
}

output "test_internet_egress" {
  description = "Run on any private instance to verify traffic exits via the egress VPC NAT"
  value       = "curl -s checkip.amazonaws.com"
}

output "flow_logs_log_group" {
  description = "CloudWatch log group for egress VPC flow logs"
  value       = aws_cloudwatch_log_group.egress_vpc_flow_logs.name
}

output "flow_logs_insights_url" {
  description = "CloudWatch Logs Insights console URL for the egress VPC flow log group"
  value       = "https://ap-southeast-1.console.aws.amazon.com/cloudwatch/home?region=ap-southeast-1#logsV2:logs-insights$3FqueryDetail$3D~(end~0~start~-3600~timeType~'RELATIVE~unit~'seconds~editorString~'fields*20*40timestamp*2c*20srcAddr*2c*20dstAddr*2c*20action*2c*20bytes*0a*7c*20sort*20*40timestamp*20desc*0a*7c*20limit*20100~queryId~''~source~(~'${aws_cloudwatch_log_group.egress_vpc_flow_logs.name}))"
}
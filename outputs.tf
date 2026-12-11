
output "discovery" {
  value = module.discovery
}

output "alb_dns_name" {
  description = "DNS name of the ALB (registered in the Backstage catalog)"
  value       = aws_lb.alb.dns_name
}

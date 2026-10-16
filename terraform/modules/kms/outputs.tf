output "key_arn" {
  value       = aws_kms_key.main.arn
  description = "The Amazon Resource Name (ARN) of the customer managed key"
}

output "key_id" {
  value       = aws_kms_key.main.key_id
  description = "The globally unique identifier for the key"
}

output "alias_arn" {
  value       = aws_kms_alias.main.arn
  description = "The ARN of the KMS key alias"
}

output "alias_name" {
  value       = aws_kms_alias.main.name
  description = "The display name of the KMS key alias"
}

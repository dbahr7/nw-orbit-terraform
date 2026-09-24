output "bucket_name" {
  value       = aws_s3_bucket.main.id
  description = "S3 bucket storing CloudTrail management events"
}

output "cloudtrail_arn" {
  value       = aws_cloudtrail.main.arn
  description = "ARN of the CloudTrail resource"
}

output "bucket_name" {
  value       = aws_s3_bucket.bucket.id
  description = "Name of the bucket."

  # Force consumers of bucket_name to wait for the bucket policy to be
  # applied before they can read the value. Matters when consumers (e.g.,
  # ALB access_logs, CloudFront origin) require the bucket policy to be
  # in place at consume-time — AWS validates such permissions synchronously
  # at the consumer's creation/modification time.
  depends_on = [aws_s3_bucket_policy.policy]
}

output "bucket_arn" {
  value       = aws_s3_bucket.bucket.arn
  description = "ARN of the bucket."
}

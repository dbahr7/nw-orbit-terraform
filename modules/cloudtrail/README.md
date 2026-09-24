# cloudtrail module

Provisions a trail that tracks management events. This covers audit-critical events such as IAM changes, resource lifecycle, and console logins.

To monitor S3 buckets, specify their ARNs in the `data_event_bucket_arns` variable. Data-event volume can be high on busy buckets and can incur cost — scope carefully.

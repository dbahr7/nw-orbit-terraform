module "s3_bucket_alb_logs" {
  source               = "../s3_bucket"
  bucket_name          = "${var.application}-${var.environment}-alb-logs"
  lb_access_log_bucket = true
  versioning           = "Disabled"
}

# Lifecycle: ALB access logs are for incident response, not long-term audit.
# Expire after 90 days. No Glacier IR transition (Glacier IR has a 90-day
# minimum storage duration, so transitioning at 90d and expiring at 90d
# would save nothing). The s3_bucket module does not yet support lifecycle
# rules — declared inline here; consider adding to the module if a second
# use case emerges.
resource "aws_s3_bucket_lifecycle_configuration" "alb_logs" {
  bucket = module.s3_bucket_alb_logs.bucket_name

  rule {
    id     = "alb-logs-expire-90d"
    status = "Enabled"

    # An empty `filter` attribute matches all objects
    filter {}

    expiration {
      days = 90
    }
  }
}

resource "aws_lb" "web" {
  name               = "${var.application}-web"
  idle_timeout       = 300
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = data.aws_subnets.public.ids

  drop_invalid_header_fields = true
  enable_deletion_protection = true

  access_logs {
    bucket  = module.s3_bucket_alb_logs.bucket_name
    enabled = true
  }
}

resource "aws_lb_listener" "web_443" {
  load_balancer_arn = aws_lb.web.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-3-FIPS-2023-04"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}

resource "aws_lb_listener" "web_80" {
  load_balancer_arn = aws_lb.web.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

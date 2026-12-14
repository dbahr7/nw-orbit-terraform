# =============================================================================
# Canary certificate for myorbit.example.com. Superseded by the actual certificate.
#
# Delete this after cutover is complete and stable.
# =============================================================================

data "aws_lb" "web_alb_for_canary" {
  name = "${local.application}-web"
}

data "aws_lb_listener" "web_alb_443_for_canary" {
  load_balancer_arn = data.aws_lb.web_alb_for_canary.arn
  port              = 443
}

resource "aws_acm_certificate" "myorbit_canary" {
  domain_name       = "canary.myorbit.example.com"
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "canary.myorbit.example.com"
  }
}

resource "aws_lb_listener_certificate" "myorbit_canary" {
  listener_arn    = data.aws_lb_listener.web_alb_443_for_canary.arn
  certificate_arn = aws_acm_certificate.myorbit_canary.arn
}

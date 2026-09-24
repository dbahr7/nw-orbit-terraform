# =============================================================================
# orbitos.example.com is an alternative domain that the Orbit web app is available under.
#
# orbitos.example.com and www.orbitos.example.com serve the identical nw-orbit-web ECS service that
# orbitplatform.example.com serves. Not a redirect: both domains are first-class names for
# one application.
#
# ---------- Why there is no listener rule or target group here ----------------
# The nw-orbit-web ECS service is the target of the load balancer's default rule,
# which catches every request that no other rule matches. So orbitos
# hostnames need NO rule and NO target group — pointing Cloudflare at the
# nw-orbit-web ALB is sufficient.
#
# =============================================================================

data "aws_lb" "web_alb_for_orbitos" {
  name = "${local.application}-web"
}

data "aws_lb_listener" "web_alb_443_for_orbitos" {
  load_balancer_arn = data.aws_lb.web_alb_for_orbitos.arn
  port              = 443
}

resource "aws_acm_certificate" "apex_orbitos" {
  domain_name               = "orbitos.example.com"
  subject_alternative_names = ["*.orbitos.example.com"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "orbitos.example.com"
  }
}

resource "aws_lb_listener_certificate" "apex_orbitos" {
  listener_arn    = data.aws_lb_listener.web_alb_443_for_orbitos.arn
  certificate_arn = aws_acm_certificate.apex_orbitos.arn
}

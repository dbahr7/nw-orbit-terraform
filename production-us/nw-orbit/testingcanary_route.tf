# =============================================================================
# TEMPORARY — target removal ~2026-09-19
#
# Interim routing to support pre-cutover testing of the prod-us orbit site.
#
# This file adds one ALB listener rule that routes requests for that
# hostname to the existing session ECS target group (created by the
# nw_orbit_ecs module — same target group the "real" session.orbitplatform.example.com
# rule already points at).
#
# The related SocketIOAddress SSM parameter override is set on the
# nw_orbit_ecs module call in main.tf (`socket_io_address = "..."`).
#
# CLEANUP after cutover:
#   1. Delete this entire file
#   2. Remove the `socket_io_address = ...` line from the nw_orbit_ecs module
#      call in main.tf
#   3. `terraform apply` — the listener rule and the SSM parameter override
#      both go away
# =============================================================================

data "aws_lb" "web_alb_for_testingcanary" {
  name = "${local.application}-web"
}

data "aws_lb_listener" "web_alb_443_for_testingcanary" {
  load_balancer_arn = data.aws_lb.web_alb_for_testingcanary.arn
  port              = 443
}

data "aws_lb_target_group" "session_for_testingcanary" {
  name = "${local.application}-session"
}

resource "aws_lb_listener_rule" "testingcanary_session" {
  listener_arn = data.aws_lb_listener.web_alb_443_for_testingcanary.arn
  priority     = 2 # session's real rule is priority 1; keep them adjacent

  action {
    type             = "forward"
    target_group_arn = data.aws_lb_target_group.session_for_testingcanary.arn
  }

  condition {
    host_header {
      values = ["testingcanary.orbitplatform.example.com"]
    }
  }

  tags = {
    Name       = "testingcanary-session-temp"
    lifecycle  = "temporary"
    cleanup_by = "2026-09-25"
  }
}

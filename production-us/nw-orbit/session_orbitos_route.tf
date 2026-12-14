data "aws_lb_target_group" "session_for_orbitos" {
  name = "${local.application}-session"
}

resource "aws_lb_listener_rule" "session_orbitos" {
  listener_arn = data.aws_lb_listener.web_alb_443_for_orbitos.arn
  priority     = 3 # 1 = session.orbitplatform.example.com, 2 = testingcanary

  action {
    type             = "forward"
    target_group_arn = data.aws_lb_target_group.session_for_orbitos.arn
  }

  condition {
    host_header {
      values = ["session.orbitos.example.com"]
    }
  }

  tags = {
    Name = "session-orbitos"
  }
}

# 查找已存在的 dev.jinpingdemo.xyz hosted zone
data "aws_route53_zone" "demo_zone" {
  name         = "demo.jinpingdemo.xyz"
  private_zone = false
}

# Point domain to ALB
resource "aws_route53_record" "app_alias" {
  zone_id = data.aws_route53_zone.demo_zone.zone_id
  name    = "demo.jinpingdemo.xyz"
  type    = "A"

  alias {
    name                   = aws_lb.webapp_lb.dns_name
    zone_id                = aws_lb.webapp_lb.zone_id
    evaluate_target_health = true
  }
}
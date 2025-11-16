resource "aws_sns_topic" "user_signup" {
  name = "user-signup-topic"
}

# Allow your webapp role to publish
resource "aws_sns_topic_policy" "sns_policy" {
  arn    = aws_sns_topic.user_signup.arn
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid      = "AllowWebAppPublish",
        Effect   = "Allow",
        Action   = "sns:Publish",
        Principal = {
          AWS = var.webapp_role_arn
        },
        Resource = aws_sns_topic.user_signup.arn
      }
    ]
  })
}

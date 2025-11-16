resource "aws_lambda_function" "email_sender" {
  function_name = "email-sender-lambda"
  runtime       = "java17"
  handler       = "com.lambda.email.EmailSenderLambda::handleRequest"
  role          = aws_iam_role.lambda_role.arn

filename = "${path.module}/../serverless/build/libs/email-lambda.jar"
source_code_hash = filebase64sha256("${path.module}/../serverless/build/libs/email-lambda.jar")

  environment {
    variables = {
      SES_FROM         = "no-reply@jinpingdemo.xyz"
      VERIFY_BASE_URL  = "https://demo.jinpingdemo.xyz/validateEmail"
    }
  }
}

# SNS → Lambda
resource "aws_sns_topic_subscription" "sns_to_lambda" {
  topic_arn = aws_sns_topic.user_signup.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.email_sender.arn
}

# Allow SNS to invoke Lambda
resource "aws_lambda_permission" "allow_sns_invoke" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.email_sender.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.user_signup.arn
}

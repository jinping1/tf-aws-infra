resource "aws_secretsmanager_secret" "db_password_secret" {
  name       = "csye6225-db-password"
  kms_key_id = aws_kms_key.secrets.arn   # 使用自定义 secrets key
}

resource "aws_secretsmanager_secret_version" "db_password_version" {
  secret_id     = aws_secretsmanager_secret.db_password_secret.id
  secret_string = random_password.db_password.result
}
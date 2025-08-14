resource "aws_db_subnet_group" "default" {
  count = local.rds_enabled ? 1 : 0

  name       = "${var.project_name}-${local.env_type}-db-subnet-group"
  subnet_ids = aws_subnet.private[*].id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${local.env_type}-db-subnet-group"
  })
}

resource "aws_db_parameter_group" "default" {
  count = local.rds_enabled ? 1 : 0

  family = "postgres15"
  name   = "${var.project_name}-${local.env_type}-db-params"

  parameter {
    name  = "log_statement"
    value = "all"
  }

  tags = local.common_tags
}

resource "aws_db_instance" "default" {
  count = local.rds_enabled ? 1 : 0

  identifier = "${var.project_name}-${local.env_type}-db"

  allocated_storage     = 20
  max_allocated_storage = 100
  storage_type          = "gp2"
  storage_encrypted     = true

  engine         = "postgres"
  engine_version = "15.7"
  instance_class = local.is_production ? "db.t3.medium" : "db.t3.micro"

  db_name  = "appdb"
  username = "dbadmin"
  password = var.secrets.database_password

  vpc_security_group_ids = [aws_security_group.rds_sg[0].id]
  db_subnet_group_name   = aws_db_subnet_group.default[0].name
  parameter_group_name   = aws_db_parameter_group.default[0].name

  backup_retention_period = local.is_production ? 7 : 1
  backup_window          = "03:00-04:00"
  maintenance_window     = "sun:04:00-sun:05:00"

  skip_final_snapshot       = !local.is_production
  final_snapshot_identifier = local.is_production ? "${var.project_name}-${local.env_type}-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}" : null

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${local.env_type}-database"
  })
}
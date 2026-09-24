# web app env vars
# figure out better place to put this later
resource "aws_ssm_parameter" "CONNECTIONSTRINGS_Membership" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_Membership"
  type  = "SecureString"
  value = "Data Source=${aws_db_instance.mssql.address};user=${var.db_username};password=${data.aws_ssm_parameter.db_password.value};database=orbitcore;enlist=false;"
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_OrbitCore_Membership" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_OrbitCore_Membership"
  type  = "SecureString"
  value = "Data Source=${aws_db_instance.mssql.address};user=${var.db_username};password=${data.aws_ssm_parameter.db_password.value};database=orbitcore;enlist=false;"
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_OrbitCore_Projects" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_OrbitCore_Projects"
  type  = "SecureString"
  value = "Data Source=${aws_db_instance.mssql.address};user=${var.db_username};password=${data.aws_ssm_parameter.db_password.value};database=orbitcore;enlist=false;"
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_orbitcoreEntities" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_orbitcoreEntities"
  type  = "SecureString"
  value = "data source=${aws_db_instance.mssql.address};initial catalog=orbitcore;persist security info=True;user id=${var.db_username};password=${data.aws_ssm_parameter.db_password.value};multipleactiveresultsets=True;application name=EntityFramework"
}

resource "aws_ssm_parameter" "CONNECTIONSTRINGS_orbitcoreMembershipEntities" {
  name  = "${var.parameter_store_prefix}CONNECTIONSTRINGS_orbitcoreMembershipEntities"
  type  = "SecureString"
  value = "data source=${aws_db_instance.mssql.address};initial catalog=orbitcore;persist security info=True;user id=${var.db_username};password=${data.aws_ssm_parameter.db_password.value};multipleactiveresultsets=True;application name=EntityFramework"
}
######################

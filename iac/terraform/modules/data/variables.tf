variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "allowed_cidr" {
  type = string
}

variable "backup_retention" {
  type = number
}

variable "storage_encrypted" {
  type = bool
}

variable "tags" {
  type = map(string)
}

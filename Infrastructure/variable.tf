variable "region" {
  type    = string
  default = "eu-north-1"
}

variable "profile" {
  type    = string
  default = "personal"
}

variable "name" {
  type    = string
  default = "cdebite raw bucket"
}

variable "environment" {
  type    = string
  default = "cdebite dev"
}

variable "layer" {
  type    = string
  default = "raw"
}

variable "managed_by" {
  type    = string
  default = "Babaunde John"
}

/*variable "databricks_external_id" {
  type    = string
  default = "7dbf35de-e445-4082-b1fa-74a3957c9319"
}*/
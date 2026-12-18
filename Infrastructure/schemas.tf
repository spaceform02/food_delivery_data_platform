# This schema is used for development and is intended for use in a development environment.
resource "databricks_schema" "raw_dev" {
  catalog_name  = data.databricks_catalog.cdebite_dev.id
  name          = "raw"
  comment       = "This development schema is for raw data."
  force_destroy = true
}


resource "databricks_schema" "bronze_dev" {
  catalog_name  = data.databricks_catalog.cdebite_dev.id
  name          = "bronze"
  comment       = "This development schema is the staging area for raw data."
  force_destroy = true
}

resource "databricks_schema" "silver_dev" {
  catalog_name  = data.databricks_catalog.cdebite_dev.id
  name          = "silver"
  comment       = "This development schema is the intermediate area for processed data."
  force_destroy = true
}


resource "databricks_schema" "gold_dev" {
  catalog_name  = data.databricks_catalog.cdebite_dev.id
  name          = "gold"
  comment       = "This development schema is the final area for business logic."
  force_destroy = true
}



# This schema is used for production and is intended for use in a production environment.
resource "databricks_schema" "raw_prod" {
  catalog_name  = data.databricks_catalog.cdebite_prod.id
  name          = "raw"
  comment       = "This production schema is for raw data."
  force_destroy = true
}


resource "databricks_schema" "bronze_prod" {
  catalog_name  = data.databricks_catalog.cdebite_prod.id
  name          = "bronze"
  comment       = "This production schema is the staging area for raw data."
  force_destroy = true
}

resource "databricks_schema" "silver_prod" {
  catalog_name  = data.databricks_catalog.cdebite_prod.id
  name          = "silver"
  comment       = "This production schema is the intermediate area for processed data."
  force_destroy = true
}


resource "databricks_schema" "gold_prod" {
  catalog_name  = data.databricks_catalog.cdebite_prod.id
  name          = "gold"
  comment       = "This production schema is the final area for business logic."
  force_destroy = true
}
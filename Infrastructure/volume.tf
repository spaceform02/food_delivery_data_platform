#This provision a manage volume in databricks to receive and simulate data from cdebite S3 raw bucket.
#This is not production grade but it is a workaround because my free tier databricks account 
#doesnt not support external volumes (locations). In a production grade environment, the external volume 
#should be used to receive data from the cdebite raw bucket. 

resource "databricks_volume" "development_volume" {
  name         = "dev_volume"
  catalog_name = data.databricks_catalog.cdebite_dev.name
  schema_name  = databricks_schema.raw_dev.name
  volume_type  = "MANAGED"
  comment      = "The simulated data from cdebite raw bucket will be stored in this volume."
}


resource "databricks_volume" "production_volume" {
  name         = "prod_volume"
  catalog_name = data.databricks_catalog.cdebite_prod.name
  schema_name  = databricks_schema.raw_prod.name
  volume_type  = "MANAGED"
  comment      = "The simulated data from cdebites S3 raw bucket will be stored in this volume."
}
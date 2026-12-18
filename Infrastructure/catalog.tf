#This catalog could not be provision via terraform because my free tier dabaricks account disaallows it. 
#So it was created manually via the databricks UI.

#This catalog is used for development and is intended for use in a development environment. 
data "databricks_catalog" "cdebite_dev" {
  name = "cdebite_dev"
}


#This catalog is used for production and is intended for use in a production environment.
data "databricks_catalog" "cdebite_prod" {
  name = "cdebite_prod"
}


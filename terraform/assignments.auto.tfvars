# Test cleanup removes datasets and their contents.
delete_dataset_contents_on_destroy = true

bq_reservation = {
  name                = "central-dr"
  location            = "europe-west4" # Netherlands (primary)
  secondary_location  = "europe-west1" # Belgium (secondary)
  autoscale_max_slots = 50
}

# One entry per project that runs jobs on the central reservation.
bq_consumers = {
  dataflow_test = {
    project_id            = "dataflow-test-290e"
    service_account_email = "dataflow@dataflow-test-290e.iam.gserviceaccount.com"
    # Dataset IDs are suffixed with _dr (raw_data becomes raw_data_dr).
    datasets = [
      { project_id = "gcp-data-management-e0e9", dataset_id = "raw_data" }
    ]
  }
}

# Regular datasets are not replicated or attached to the reservation.
bq_non_dr_datasets = [
  {
    project_id = "gcp-data-management-e0e9"
    dataset_id = "raw_data"
    location   = "europe-west4"
    service_accounts = [
      {
        email = "dataflow@dataflow-test-290e.iam.gserviceaccount.com"
        role  = "roles/bigquery.dataEditor"
      }
    ]
  }
]

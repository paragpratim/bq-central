resource "google_bigquery_dataset" "dr" {
  for_each = local.replicated_datasets

  project                    = each.value[0].project_id
  dataset_id                 = each.value[0].dataset_id
  location                   = var.bq_reservation.location
  delete_contents_on_destroy = var.delete_dataset_contents_on_destroy

  lifecycle {
    ignore_changes = [location]
  }
}

locals {
  non_dr_dataset_map = {
    for d in var.bq_non_dr_datasets :
    "${d.project_id}.${d.dataset_id}" => d
  }

  non_dr_dataset_grants = {
    for grant in flatten([
      for d in var.bq_non_dr_datasets : [
        for sa in d.service_accounts : {
          key        = "${d.project_id}.${d.dataset_id}|${sa.email}"
          project_id = d.project_id
          dataset_id = d.dataset_id
          member     = "serviceAccount:${sa.email}"
          role       = sa.role
        }
      ]
      ]) : grant.key => {
      project_id = grant.project_id
      dataset_id = grant.dataset_id
      member     = grant.member
      role       = grant.role
    }
  }
}

resource "google_bigquery_dataset" "non_dr" {
  for_each = local.non_dr_dataset_map

  project                    = each.value.project_id
  dataset_id                 = each.value.dataset_id
  location                   = each.value.location
  delete_contents_on_destroy = var.delete_dataset_contents_on_destroy
}

resource "google_bigquery_dataset_iam_member" "non_dr" {
  for_each = local.non_dr_dataset_grants

  project    = google_bigquery_dataset.non_dr["${each.value.project_id}.${each.value.dataset_id}"].project
  dataset_id = google_bigquery_dataset.non_dr["${each.value.project_id}.${each.value.dataset_id}"].dataset_id
  role       = each.value.role
  member     = each.value.member
}

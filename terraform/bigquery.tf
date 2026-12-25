resource "google_bigquery_dataset" "telemetry_dataset" {
  dataset_id                  = var.bigquery_dataset_id
  friendly_name               = "Telemetry Data Warehouse"
  description                 = "Dataset containing streaming telemetry and error logs"
  location                    = var.region
  default_table_expiration_ms = null

  labels = {
    environment = "production"
    managed_by  = "terraform"
  }
}

resource "google_bigquery_table" "telemetry_table_optimized" {
  dataset_id          = google_bigquery_dataset.telemetry_dataset.dataset_id
  table_id            = "telemetry_events_optimized"
  deletion_protection = true

  time_partitioning {
    type  = "DAY"
    field = "timestamp"
  }

  clustering = ["device_type"]

  schema = jsonencode([
    {
      name = "timestamp"
      type = "TIMESTAMP"
    },
    {
      name = "user_id"
      type = "STRING"
    },
    {
      name = "session_id"
      type = "STRING"
    },
    {
      name = "event_type"
      type = "STRING"
    },
    {
      name = "coordinate_x"
      type = "FLOAT"
    },
    {
      name = "coordinate_y"
      type = "FLOAT"
    },
    {
      name = "coordinate_z"
      type = "FLOAT"
    },
    {
      name = "device_type"
      type = "STRING"
    }
  ])
}